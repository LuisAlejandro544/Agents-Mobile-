// Capa puente FFI (flutter_rust_bridge) entre Flutter y el motor Rust.
// Expone tipos de datos simples y funciones asíncronas con StreamSink
// para ejecutar streaming SSE, cancelar peticiones y verificar API Keys.

use crate::engine::cancellation::cancel_stream;
use crate::engine::models::{
    ConversationTurn, ProbeOutcome, ProviderFormat, StreamJobConfig, StreamOutputEvent,
};
use crate::engine::provider_adapter::{execute_streaming_chat, probe_endpoint};
use crate::frb_generated::StreamSink;
use flutter_rust_bridge::frb;

#[derive(Debug, Clone, Copy)]
pub enum ApiFormat {
    OpenAiCompatible,
    GeminiCompatible,
    AnthropicCompatible,
}

impl From<ApiFormat> for ProviderFormat {
    fn from(value: ApiFormat) -> Self {
        match value {
            ApiFormat::OpenAiCompatible => ProviderFormat::OpenAiCompatible,
            ApiFormat::GeminiCompatible => ProviderFormat::GeminiCompatible,
            ApiFormat::AnthropicCompatible => ProviderFormat::AnthropicCompatible,
        }
    }
}

#[derive(Debug, Clone)]
pub struct ChatMessageInput {
    pub role: String,
    pub content: String,
}

#[derive(Debug, Clone)]
pub struct AgentRequestConfig {
    pub request_id: String,
    pub api_format: ApiFormat,
    pub base_url: String,
    pub api_key: String,
    pub model: String,
    pub system_prompt: String,
    pub messages: Vec<ChatMessageInput>,
    pub temperature: f64,
    pub max_tokens: u32,
}

#[derive(Debug, Clone, Copy)]
pub enum AgentEventKind {
    Phase,
    ThoughtDelta,
    TextDelta,
    Completed,
    Cancelled,
    Error,
}

#[derive(Debug, Clone)]
pub struct AgentEvent {
    pub kind: AgentEventKind,
    pub label: String,
    pub detail: String,
    pub text: String,
    pub elapsed_ms: u32,
    pub approx_tokens: u32,
}

impl From<StreamOutputEvent> for AgentEvent {
    fn from(value: StreamOutputEvent) -> Self {
        match value {
            StreamOutputEvent::Phase { label, detail } => AgentEvent {
                kind: AgentEventKind::Phase,
                label,
                detail,
                text: String::new(),
                elapsed_ms: 0,
                approx_tokens: 0,
            },
            StreamOutputEvent::ThoughtDelta { text } => AgentEvent {
                kind: AgentEventKind::ThoughtDelta,
                label: String::new(),
                detail: String::new(),
                text,
                elapsed_ms: 0,
                approx_tokens: 0,
            },
            StreamOutputEvent::TextDelta { text } => AgentEvent {
                kind: AgentEventKind::TextDelta,
                label: String::new(),
                detail: String::new(),
                text,
                elapsed_ms: 0,
                approx_tokens: 0,
            },
            StreamOutputEvent::Completed {
                elapsed_ms,
                approx_tokens,
            } => AgentEvent {
                kind: AgentEventKind::Completed,
                label: String::new(),
                detail: String::new(),
                text: String::new(),
                elapsed_ms: elapsed_ms.min(u32::MAX as u64) as u32,
                approx_tokens,
            },
            StreamOutputEvent::Cancelled => AgentEvent {
                kind: AgentEventKind::Cancelled,
                label: String::new(),
                detail: String::new(),
                text: String::new(),
                elapsed_ms: 0,
                approx_tokens: 0,
            },
            StreamOutputEvent::Error { message } => AgentEvent {
                kind: AgentEventKind::Error,
                label: String::new(),
                detail: String::new(),
                text: message,
                elapsed_ms: 0,
                approx_tokens: 0,
            },
        }
    }
}

#[derive(Debug, Clone)]
pub struct ConnectionTestResult {
    pub success: bool,
    pub status_code: u16,
    pub latency_ms: u32,
    pub summary: String,
}

impl From<ProbeOutcome> for ConnectionTestResult {
    fn from(value: ProbeOutcome) -> Self {
        ConnectionTestResult {
            success: value.success,
            status_code: value.status_code,
            latency_ms: value.latency_ms.min(u32::MAX as u64) as u32,
            summary: value.summary,
        }
    }
}

#[derive(Debug, Clone)]
pub struct EngineDiagnostics {
    pub engine_version: String,
    pub target_arch: String,
    pub target_os: String,
    pub tls_backend: String,
}

#[frb(init)]
pub fn init_rust_engine() {
    flutter_rust_bridge::setup_default_user_utils();
}

#[frb(sync)]
pub fn get_engine_diagnostics() -> EngineDiagnostics {
    EngineDiagnostics {
        engine_version: env!("CARGO_PKG_VERSION").to_string(),
        target_arch: std::env::consts::ARCH.to_string(),
        target_os: std::env::consts::OS.to_string(),
        tls_backend: "rustls + ring + webpki-roots".to_string(),
    }
}

pub async fn stream_agent_chat(
    sink: StreamSink<AgentEvent>,
    config: AgentRequestConfig,
) -> Result<(), String> {
    let job = StreamJobConfig {
        request_id: config.request_id,
        format: config.api_format.into(),
        base_url: config.base_url,
        api_key: config.api_key,
        model: config.model,
        system_prompt: config.system_prompt,
        messages: config
            .messages
            .into_iter()
            .map(|m| ConversationTurn {
                role: m.role,
                content: m.content,
            })
            .collect(),
        temperature: config.temperature,
        max_tokens: config.max_tokens,
    };

    execute_streaming_chat(job, |event| {
        let _ = sink.add(event.into());
    })
    .await;

    Ok(())
}

#[frb(sync)]
pub fn cancel_agent_stream(request_id: String) -> bool {
    cancel_stream(&request_id)
}

pub async fn test_provider_connection(
    api_format: ApiFormat,
    base_url: String,
    api_key: String,
    model: String,
) -> ConnectionTestResult {
    probe_endpoint(api_format.into(), base_url, api_key, model)
        .await
        .into()
}
