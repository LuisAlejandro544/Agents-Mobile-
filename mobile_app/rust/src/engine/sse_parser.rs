// Parser puro de eventos SSE (Server-Sent Events) para múltiples proveedores de IA.
// Extrae fragmentos de texto final y fragmentos de razonamiento ("thought"/"reasoning")
// de payloads JSON en streaming sin mantener estado global ni efectos secundarios.

use crate::engine::models::ProviderFormat;
use serde_json::Value;

#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct ParsedSseFrame {
    pub thought_chunks: Vec<String>,
    pub text_chunks: Vec<String>,
    pub is_done: bool,
    pub error_message: Option<String>,
}

pub fn parse_sse_payload(
    format: ProviderFormat,
    event_name: &str,
    data: &str,
) -> ParsedSseFrame {
    let trimmed = data.trim();
    if trimmed.is_empty() {
        return ParsedSseFrame::default();
    }

    if trimmed == "[DONE]" || event_name == "message_stop" {
        return ParsedSseFrame {
            is_done: true,
            ..Default::default()
        };
    }

    let Ok(json) = serde_json::from_str::<Value>(trimmed) else {
        return ParsedSseFrame::default();
    };

    if let Some(err) = extract_embedded_error(&json) {
        return ParsedSseFrame {
            error_message: Some(err),
            ..Default::default()
        };
    }

    match format {
        ProviderFormat::OpenAiCompatible => parse_openai_frame(&json),
        ProviderFormat::GeminiCompatible => parse_gemini_frame(&json),
        ProviderFormat::AnthropicCompatible => parse_anthropic_frame(event_name, &json),
    }
}

fn extract_embedded_error(json: &Value) -> Option<String> {
    if let Some(err_obj) = json.get("error") {
        if let Some(msg) = err_obj.get("message").and_then(|v| v.as_str()) {
            return Some(msg.to_string());
        }
        return Some(err_obj.to_string());
    }
    None
}

fn parse_openai_frame(json: &Value) -> ParsedSseFrame {
    let mut frame = ParsedSseFrame::default();
    let Some(choices) = json.get("choices").and_then(|v| v.as_array()) else {
        return frame;
    };

    for choice in choices {
        if let Some(delta) = choice.get("delta") {
            if let Some(reasoning) = delta
                .get("reasoning_content")
                .or_else(|| delta.get("reasoning"))
                .and_then(|v| v.as_str())
            {
                if !reasoning.is_empty() {
                    frame.thought_chunks.push(reasoning.to_string());
                }
            }
            if let Some(content) = delta.get("content").and_then(|v| v.as_str()) {
                if !content.is_empty() {
                    frame.text_chunks.push(content.to_string());
                }
            }
        }
    }
    frame
}

fn parse_gemini_frame(json: &Value) -> ParsedSseFrame {
    let mut frame = ParsedSseFrame::default();
    let Some(candidates) = json.get("candidates").and_then(|v| v.as_array()) else {
        return frame;
    };

    for candidate in candidates {
        let Some(parts) = candidate
            .get("content")
            .and_then(|c| c.get("parts"))
            .and_then(|p| p.as_array())
        else {
            continue;
        };

        for part in parts {
            let is_thought = part
                .get("thought")
                .and_then(|v| v.as_bool())
                .unwrap_or(false);
            if let Some(text) = part.get("text").and_then(|v| v.as_str()) {
                if !text.is_empty() {
                    if is_thought {
                        frame.thought_chunks.push(text.to_string());
                    } else {
                        frame.text_chunks.push(text.to_string());
                    }
                }
            }
        }
    }
    frame
}

fn parse_anthropic_frame(event_name: &str, json: &Value) -> ParsedSseFrame {
    let mut frame = ParsedSseFrame::default();
    let kind = json
        .get("type")
        .and_then(|v| v.as_str())
        .unwrap_or(event_name);

    if kind == "message_stop" {
        frame.is_done = true;
        return frame;
    }

    if kind == "content_block_delta" {
        if let Some(delta) = json.get("delta") {
            let delta_type = delta.get("type").and_then(|v| v.as_str()).unwrap_or("");
            if delta_type == "thinking_delta" {
                if let Some(thinking) = delta.get("thinking").and_then(|v| v.as_str()) {
                    if !thinking.is_empty() {
                        frame.thought_chunks.push(thinking.to_string());
                    }
                }
            } else if let Some(text) = delta.get("text").and_then(|v| v.as_str()) {
                if !text.is_empty() {
                    frame.text_chunks.push(text.to_string());
                }
            }
        }
    }

    frame
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_openai_delta_and_reasoning() {
        let payload = r#"{"choices":[{"delta":{"reasoning_content":"Analizando...","content":"Hola"}}]}"#;
        let parsed = parse_sse_payload(ProviderFormat::OpenAiCompatible, "message", payload);
        assert_eq!(parsed.thought_chunks, vec!["Analizando...".to_string()]);
        assert_eq!(parsed.text_chunks, vec!["Hola".to_string()]);
        assert!(!parsed.is_done);
    }

    #[test]
    fn parses_openai_done_sentinel() {
        let parsed = parse_sse_payload(ProviderFormat::OpenAiCompatible, "message", "[DONE]");
        assert!(parsed.is_done);
    }

    #[test]
    fn parses_gemini_thought_and_text_parts() {
        let payload = r#"{"candidates":[{"content":{"parts":[{"text":"Paso 1","thought":true},{"text":"Respuesta final"}]}}]}"#;
        let parsed = parse_sse_payload(ProviderFormat::GeminiCompatible, "message", payload);
        assert_eq!(parsed.thought_chunks, vec!["Paso 1".to_string()]);
        assert_eq!(parsed.text_chunks, vec!["Respuesta final".to_string()]);
    }

    #[test]
    fn parses_anthropic_thinking_and_text_deltas() {
        let thinking = r#"{"type":"content_block_delta","delta":{"type":"thinking_delta","thinking":"Razonando"}}"#;
        let p1 = parse_sse_payload(ProviderFormat::AnthropicCompatible, "content_block_delta", thinking);
        assert_eq!(p1.thought_chunks, vec!["Razonando".to_string()]);

        let text = r#"{"type":"content_block_delta","delta":{"type":"text_delta","text":"Listo"}}"#;
        let p2 = parse_sse_payload(ProviderFormat::AnthropicCompatible, "content_block_delta", text);
        assert_eq!(p2.text_chunks, vec!["Listo".to_string()]);

        let stop = parse_sse_payload(ProviderFormat::AnthropicCompatible, "message_stop", r#"{"type":"message_stop"}"#);
        assert!(stop.is_done);
    }

    #[test]
    fn extracts_api_error_message() {
        let err = r#"{"error":{"message":"Invalid API key provided"}}"#;
        let parsed = parse_sse_payload(ProviderFormat::OpenAiCompatible, "message", err);
        assert_eq!(parsed.error_message.as_deref(), Some("Invalid API key provided"));
    }
}
