// Adaptador de proveedores de IA en Rust.
// Construye peticiones HTTP, ejecuta el streaming SSE con cancelación inmediata
// y realiza diagnósticos de conectividad y validez de API Key contra el endpoint configurado.

use crate::engine::cancellation::{register_stream, unregister_stream};
use crate::engine::http_client::get_http_client;
use crate::engine::models::{
    ProbeOutcome, ProviderFormat, StreamJobConfig, StreamOutputEvent,
};
use crate::engine::sse_parser::parse_sse_payload;
use eventsource_stream::Eventsource;
use futures::StreamExt;
use serde_json::{json, Value};
use std::time::{Duration, Instant};

pub fn build_stream_endpoint_url(
    format: ProviderFormat,
    base_url: &str,
    model: &str,
) -> String {
    let base = base_url.trim().trim_end_matches('/');
    match format {
        ProviderFormat::OpenAiCompatible => {
            if base.ends_with("/chat/completions") {
                base.to_string()
            } else if base.ends_with("/v1") {
                format!("{base}/chat/completions")
            } else {
                format!("{base}/v1/chat/completions")
            }
        }
        ProviderFormat::GeminiCompatible => {
            let clean_model = model.trim().trim_start_matches("models/");
            if base.contains("/v1beta") || base.contains("/v1") {
                format!("{base}/models/{clean_model}:streamGenerateContent?alt=sse")
            } else {
                format!("{base}/v1beta/models/{clean_model}:streamGenerateContent?alt=sse")
            }
        }
        ProviderFormat::AnthropicCompatible => {
            if base.ends_with("/messages") {
                base.to_string()
            } else if base.ends_with("/v1") {
                format!("{base}/messages")
            } else {
                format!("{base}/v1/messages")
            }
        }
    }
}

pub fn build_probe_url(
    format: ProviderFormat,
    base_url: &str,
    model: &str,
) -> String {
    let base = base_url.trim().trim_end_matches('/');
    match format {
        ProviderFormat::OpenAiCompatible => {
            if base.ends_with("/v1") {
                format!("{base}/models")
            } else if base.ends_with("/chat/completions") {
                base.trim_end_matches("/chat/completions").to_string() + "/models"
            } else {
                format!("{base}/v1/models")
            }
        }
        ProviderFormat::GeminiCompatible => {
            let clean_model = model.trim().trim_start_matches("models/");
            if base.contains("/v1beta") || base.contains("/v1") {
                format!("{base}/models/{clean_model}")
            } else {
                format!("{base}/v1beta/models/{clean_model}")
            }
        }
        ProviderFormat::AnthropicCompatible => {
            if base.ends_with("/v1") {
                format!("{base}/models")
            } else if base.ends_with("/messages") {
                base.trim_end_matches("/messages").to_string() + "/models"
            } else {
                format!("{base}/v1/models")
            }
        }
    }
}

pub fn build_request_body(config: &StreamJobConfig) -> Value {
    match config.format {
        ProviderFormat::OpenAiCompatible => {
            let mut msgs: Vec<Value> = Vec::new();
            if !config.system_prompt.trim().is_empty() {
                msgs.push(json!({
                    "role": "system",
                    "content": config.system_prompt.trim(),
                }));
            }
            for turn in &config.messages {
                msgs.push(json!({
                    "role": normalize_openai_role(&turn.role),
                    "content": turn.content,
                }));
            }
            json!({
                "model": config.model.trim(),
                "messages": msgs,
                "stream": true,
                "temperature": config.temperature,
                "max_tokens": config.max_tokens,
            })
        }
        ProviderFormat::GeminiCompatible => {
            let contents: Vec<Value> = config
                .messages
                .iter()
                .map(|turn| {
                    let role = if turn.role == "assistant" || turn.role == "model" {
                        "model"
                    } else {
                        "user"
                    };
                    json!({
                        "role": role,
                        "parts": [{ "text": turn.content }],
                    })
                })
                .collect();

            let mut body = json!({
                "contents": contents,
                "generationConfig": {
                    "temperature": config.temperature,
                    "maxOutputTokens": config.max_tokens,
                }
            });
            if !config.system_prompt.trim().is_empty() {
                body["systemInstruction"] = json!({
                    "parts": [{ "text": config.system_prompt.trim() }]
                });
            }
            body
        }
        ProviderFormat::AnthropicCompatible => {
            let msgs: Vec<Value> = config
                .messages
                .iter()
                .map(|turn| {
                    let role = if turn.role == "assistant" {
                        "assistant"
                    } else {
                        "user"
                    };
                    json!({
                        "role": role,
                        "content": turn.content,
                    })
                })
                .collect();

            let mut body = json!({
                "model": config.model.trim(),
                "messages": msgs,
                "stream": true,
                "max_tokens": config.max_tokens,
                "temperature": config.temperature,
            });
            if !config.system_prompt.trim().is_empty() {
                body["system"] = json!(config.system_prompt.trim());
            }
            body
        }
    }
}

fn normalize_openai_role(role: &str) -> &str {
    match role {
        "model" | "assistant" => "assistant",
        "system" => "system",
        _ => "user",
    }
}

fn apply_auth_headers(
    builder: reqwest::RequestBuilder,
    format: ProviderFormat,
    api_key: &str,
) -> reqwest::RequestBuilder {
    let key = api_key.trim();
    match format {
        ProviderFormat::OpenAiCompatible => builder.bearer_auth(key),
        ProviderFormat::GeminiCompatible => builder.header("x-goog-api-key", key),
        ProviderFormat::AnthropicCompatible => builder
            .header("x-api-key", key)
            .header("anthropic-version", "2023-06-01"),
    }
}

pub async fn execute_streaming_chat<F>(config: StreamJobConfig, mut emit: F)
where
    F: FnMut(StreamOutputEvent),
{
    if config.api_key.trim().is_empty() {
        emit(StreamOutputEvent::Error {
            message: "Falta la API Key. Configúrala en la pestaña Bóveda API.".to_string(),
        });
        return;
    }

    if config.base_url.trim().is_empty() || config.model.trim().is_empty() {
        emit(StreamOutputEvent::Error {
            message: "Debes indicar una URL base y un modelo válido en la Bóveda API.".to_string(),
        });
        return;
    }

    let started = Instant::now();
    let mut cancel_rx = register_stream(&config.request_id);

    emit(StreamOutputEvent::Phase {
        label: "Preparando contexto".to_string(),
        detail: format!("Empaquetando {} mensajes para {}", config.messages.len(), config.model),
    });

    let client = match get_http_client() {
        Ok(c) => c,
        Err(err) => {
            unregister_stream(&config.request_id);
            emit(StreamOutputEvent::Error {
                message: format!("No se pudo iniciar el motor HTTP Rust: {err}"),
            });
            return;
        }
    };

    let url = build_stream_endpoint_url(config.format, &config.base_url, &config.model);
    let body = build_request_body(&config);

    emit(StreamOutputEvent::Phase {
        label: "Conectando con el modelo".to_string(),
        detail: "Abriendo canal TLS + SSE en Rust".to_string(),
    });

    let req = apply_auth_headers(
        client
            .post(&url)
            .header("Accept", "text/event-stream")
            .header("Content-Type", "application/json"),
        config.format,
        &config.api_key,
    )
    .json(&body);

    let response = tokio::select! {
        _ = cancel_rx.changed() => {
            unregister_stream(&config.request_id);
            emit(StreamOutputEvent::Cancelled);
            return;
        }
        res = req.send() => {
            match res {
                Ok(resp) => resp,
                Err(err) => {
                    unregister_stream(&config.request_id);
                    emit(StreamOutputEvent::Error {
                        message: format!("Error de red al conectar: {err}"),
                    });
                    return;
                }
            }
        }
    };

    let status = response.status();
    if !status.is_success() {
        let raw_err = response.text().await.unwrap_or_default();
        unregister_stream(&config.request_id);
        let compact = extract_http_error_summary(status.as_u16(), &raw_err);
        emit(StreamOutputEvent::Error { message: compact });
        return;
    }

    emit(StreamOutputEvent::Phase {
        label: "Transmitiendo respuesta".to_string(),
        detail: "Streaming activo token por token".to_string(),
    });

    let mut stream = response.bytes_stream().eventsource();
    let mut char_count: usize = 0;

    loop {
        tokio::select! {
            _ = cancel_rx.changed() => {
                if *cancel_rx.borrow() {
                    unregister_stream(&config.request_id);
                    emit(StreamOutputEvent::Cancelled);
                    return;
                }
            }
            next_item = stream.next() => {
                match next_item {
                    Some(Ok(event)) => {
                        let parsed = parse_sse_payload(config.format, &event.event, &event.data);
                        if let Some(err_msg) = parsed.error_message {
                            unregister_stream(&config.request_id);
                            emit(StreamOutputEvent::Error { message: err_msg });
                            return;
                        }
                        for thought in parsed.thought_chunks {
                            char_count += thought.chars().count();
                            emit(StreamOutputEvent::ThoughtDelta { text: thought });
                        }
                        for text in parsed.text_chunks {
                            char_count += text.chars().count();
                            emit(StreamOutputEvent::TextDelta { text });
                        }
                        if parsed.is_done {
                            break;
                        }
                    }
                    Some(Err(err)) => {
                        unregister_stream(&config.request_id);
                        emit(StreamOutputEvent::Error {
                            message: format!("Interrupción en lectura SSE: {err}"),
                        });
                        return;
                    }
                    None => break,
                }
            }
        }
    }

    unregister_stream(&config.request_id);
    let elapsed_ms = started.elapsed().as_millis() as u64;
    let approx_tokens = ((char_count as f64) / 4.0).ceil() as u32;
    emit(StreamOutputEvent::Completed {
        elapsed_ms,
        approx_tokens,
    });
}

pub async fn probe_endpoint(
    format: ProviderFormat,
    base_url: String,
    api_key: String,
    model: String,
) -> ProbeOutcome {
    if api_key.trim().is_empty() {
        return ProbeOutcome {
            success: false,
            status_code: 0,
            latency_ms: 0,
            summary: "Ingresa una API Key antes de probar la conexión.".to_string(),
        };
    }

    let client = match get_http_client() {
        Ok(c) => c,
        Err(err) => {
            return ProbeOutcome {
                success: false,
                status_code: 0,
                latency_ms: 0,
                summary: format!("Fallo interno de cliente TLS: {err}"),
            };
        }
    };

    let url = build_probe_url(format, &base_url, &model);
    let started = Instant::now();
    let req = apply_auth_headers(
        client.get(&url).timeout(Duration::from_secs(15)),
        format,
        &api_key,
    );

    match req.send().await {
        Ok(resp) => {
            let status = resp.status().as_u16();
            let latency_ms = started.elapsed().as_millis() as u64;
            if resp.status().is_success() {
                ProbeOutcome {
                    success: true,
                    status_code: status,
                    latency_ms,
                    summary: format!("Conexión verificada (HTTP {status}) en {latency_ms} ms."),
                }
            } else {
                let body = resp.text().await.unwrap_or_default();
                ProbeOutcome {
                    success: false,
                    status_code: status,
                    latency_ms,
                    summary: extract_http_error_summary(status, &body),
                }
            }
        }
        Err(err) => ProbeOutcome {
            success: false,
            status_code: 0,
            latency_ms: started.elapsed().as_millis() as u64,
            summary: format!("No se pudo alcanzar el servidor: {err}"),
        },
    }
}

fn extract_http_error_summary(status: u16, raw_body: &str) -> String {
    if let Ok(json) = serde_json::from_str::<Value>(raw_body) {
        if let Some(msg) = json
            .get("error")
            .and_then(|e| e.get("message"))
            .and_then(|m| m.as_str())
        {
            return format!("HTTP {status}: {msg}");
        }
        if let Some(msg) = json.get("message").and_then(|m| m.as_str()) {
            return format!("HTTP {status}: {msg}");
        }
    }
    let trimmed = raw_body.trim();
    if trimmed.is_empty() {
        format!("Error HTTP {status} del proveedor.")
    } else {
        let preview: String = trimmed.chars().take(180).collect();
        format!("HTTP {status}: {preview}")
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::engine::models::ConversationTurn;

    #[test]
    fn builds_correct_urls_for_all_formats() {
        assert_eq!(
            build_stream_endpoint_url(
                ProviderFormat::OpenAiCompatible,
                "https://api.example.com",
                "model-a"
            ),
            "https://api.example.com/v1/chat/completions"
        );
        assert_eq!(
            build_stream_endpoint_url(
                ProviderFormat::OpenAiCompatible,
                "https://api.example.com/v1/",
                "model-a"
            ),
            "https://api.example.com/v1/chat/completions"
        );
        assert_eq!(
            build_stream_endpoint_url(
                ProviderFormat::GeminiCompatible,
                "https://generativelanguage.googleapis.com",
                "gemini-2.5-flash"
            ),
            "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:streamGenerateContent?alt=sse"
        );
        assert_eq!(
            build_stream_endpoint_url(
                ProviderFormat::AnthropicCompatible,
                "https://api.example.com",
                "claude-sonnet"
            ),
            "https://api.example.com/v1/messages"
        );
    }

    #[test]
    fn builds_valid_openai_payload() {
        let cfg = StreamJobConfig {
            request_id: "r1".into(),
            format: ProviderFormat::OpenAiCompatible,
            base_url: "https://api.example.com".into(),
            api_key: "sk-test".into(),
            model: "test-model".into(),
            system_prompt: "Eres un agente útil.".into(),
            messages: vec![ConversationTurn {
                role: "user".into(),
                content: "Hola".into(),
            }],
            temperature: 0.4,
            max_tokens: 2048,
        };
        let payload = build_request_body(&cfg);
        assert_eq!(payload["stream"], true);
        assert_eq!(payload["messages"][0]["role"], "system");
        assert_eq!(payload["messages"][1]["content"], "Hola");
    }
}
