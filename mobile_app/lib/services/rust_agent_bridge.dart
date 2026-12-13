// Puente de servicio entre la lógica Flutter y el motor nativo en Rust.
// Inicializa RustLib, traduce modelos Dart a DTOs FFI y expone el stream SSE,
// cancelación instantánea, pruebas de conectividad y diagnóstico de arquitectura.

import '../models/agent_models.dart';
import '../src/rust/api/agent_api.dart' as rust_api;
import '../src/rust/frb_generated.dart';

class RustAgentBridge {
  static bool _initialized = false;

  static Future<void> ensureInitialized() async {
    if (_initialized) return;
    await RustLib.init();
    _initialized = true;
  }

  rust_api.ApiFormat _mapFormat(ProviderPresetFormat format) {
    switch (format) {
      case ProviderPresetFormat.openAiCompatible:
        return rust_api.ApiFormat.openAiCompatible;
      case ProviderPresetFormat.geminiCompatible:
        return rust_api.ApiFormat.geminiCompatible;
      case ProviderPresetFormat.anthropicCompatible:
        return rust_api.ApiFormat.anthropicCompatible;
    }
  }

  Stream<rust_api.AgentEvent> streamChat({
    required String requestId,
    required ProviderProfile profile,
    required String apiKey,
    required String systemPrompt,
    required List<ChatMessage> history,
  }) {
    final config = rust_api.AgentRequestConfig(
      requestId: requestId,
      apiFormat: _mapFormat(profile.format),
      baseUrl: profile.baseUrl,
      apiKey: apiKey,
      model: profile.model,
      systemPrompt: systemPrompt,
      messages: history
          .where((m) => !m.isError && m.content.trim().isNotEmpty)
          .map(
            (m) => rust_api.ChatMessageInput(
              role: m.role,
              content: m.content,
            ),
          )
          .toList(),
      temperature: profile.temperature,
      maxTokens: profile.maxTokens,
    );

    return rust_api.streamAgentChat(config: config);
  }

  bool cancelStream(String requestId) {
    return rust_api.cancelAgentStream(requestId: requestId);
  }

  Future<rust_api.ConnectionTestResult> testConnection({
    required ProviderPresetFormat format,
    required String baseUrl,
    required String apiKey,
    required String model,
  }) {
    return rust_api.testProviderConnection(
      apiFormat: _mapFormat(format),
      baseUrl: baseUrl,
      apiKey: apiKey,
      model: model,
    );
  }

  rust_api.EngineDiagnostics getDiagnostics() {
    return rust_api.getEngineDiagnostics();
  }
}
