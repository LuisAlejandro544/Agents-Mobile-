// Pruebas unitarias en Dart para validar serialización, enmascarado de API Keys
// y presets de modos del agente sin depender de widgets ni del motor nativo.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinetik_agent/models/agent_models.dart';

void main() {
  test('ProviderProfile maskSecret oculta la clave conservando extremos', () {
    expect(ProviderProfile.maskSecret('sk-1234567890abcd'), 'sk-1••••abcd');
    expect(ProviderProfile.maskSecret('short'), '••••rt');
    expect(ProviderProfile.maskSecret('   '), '');
  });

  test('ChatSession serializa y deserializa mensajes y persona', () {
    final now = DateTime.utc(2026, 12, 13, 12, 0);
    final session = ChatSession(
      id: 's1',
      title: 'Prueba Arquitectura',
      personaId: 'architect',
      updatedAt: now,
      messages: [
        ChatMessage(
          id: 'm1',
          role: 'user',
          content: 'Diseña un sistema modular',
          createdAt: now,
        ),
        ChatMessage(
          id: 'm2',
          role: 'assistant',
          content: 'Propuesta modular completa',
          thoughts: 'Evaluando capas...',
          elapsedMs: 1250,
          approxTokens: 42,
          createdAt: now,
        ),
      ],
    );

    final restored = ChatSession.fromJson(session.toJson());
    expect(restored.id, 's1');
    expect(restored.personaId, 'architect');
    expect(restored.messages.length, 2);
    expect(restored.messages[1].thoughts, 'Evaluando capas...');
    expect(restored.messages[1].elapsedMs, 1250);
  });

  test('AppSettings conserva themeMode y accentPalette en JSON', () {
    const settings = AppSettings(
      themeMode: ThemeMode.dark,
      accentPalette: AccentPalette.emerald,
      showReasoningPanel: false,
      autoScrollOnStream: true,
      customSystemPrompt: 'Sé directo.',
    );

    final restored = AppSettings.fromJson(settings.toJson());
    expect(restored.themeMode, ThemeMode.dark);
    expect(restored.accentPalette, AccentPalette.emerald);
    expect(restored.showReasoningPanel, false);
    expect(restored.customSystemPrompt, 'Sé directo.');
  });
}
