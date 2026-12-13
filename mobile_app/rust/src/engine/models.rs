// Modelos de dominio internos del motor Rust para Kinetik Agent.
// Define formatos de API soportados, turnos de conversación, eventos de streaming
// y resultados de pruebas de conectividad sin acoplarse directamente a la capa FFI.

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ProviderFormat {
    OpenAiCompatible,
    GeminiCompatible,
    AnthropicCompatible,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ConversationTurn {
    pub role: String,
    pub content: String,
}

#[derive(Debug, Clone)]
pub struct StreamJobConfig {
    pub request_id: String,
    pub format: ProviderFormat,
    pub base_url: String,
    pub api_key: String,
    pub model: String,
    pub system_prompt: String,
    pub messages: Vec<ConversationTurn>,
    pub temperature: f64,
    pub max_tokens: u32,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum StreamOutputEvent {
    Phase {
        label: String,
        detail: String,
    },
    ThoughtDelta {
        text: String,
    },
    TextDelta {
        text: String,
    },
    Completed {
        elapsed_ms: u64,
        approx_tokens: u32,
    },
    Cancelled,
    Error {
        message: String,
    },
}

#[derive(Debug, Clone)]
pub struct ProbeOutcome {
    pub success: bool,
    pub status_code: u16,
    pub latency_ms: u64,
    pub summary: String,
}
