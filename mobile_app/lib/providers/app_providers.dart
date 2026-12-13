// Proveedores de estado globales con Riverpod 3.x (patrón Notifier / NotifierProvider).
// Gestiona configuración visual, bóveda de API Keys, sesiones de conversación
// y el ciclo de vida completo de streaming desde Rust hacia la interfaz móvil.

import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/agent_models.dart';
import '../services/rust_agent_bridge.dart';
import '../services/vault_service.dart';
import '../src/rust/api/agent_api.dart' as rust_api;

const _uuid = Uuid();

final vaultServiceProvider = Provider<VaultService>((ref) => VaultService());
final rustBridgeProvider = Provider<RustAgentBridge>((ref) => RustAgentBridge());

// ---------------------------------------------------------------------------
// 1. Ajustes de apariencia y comportamiento del agente
// ---------------------------------------------------------------------------
class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    _hydrate();
    return const AppSettings();
  }

  Future<void> _hydrate() async {
    final loaded = await ref.read(vaultServiceProvider).loadSettings();
    state = loaded;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await ref.read(vaultServiceProvider).saveSettings(state);
  }

  Future<void> setAccentPalette(AccentPalette palette) async {
    state = state.copyWith(accentPalette: palette);
    await ref.read(vaultServiceProvider).saveSettings(state);
  }

  Future<void> setShowReasoningPanel(bool value) async {
    state = state.copyWith(showReasoningPanel: value);
    await ref.read(vaultServiceProvider).saveSettings(state);
  }

  Future<void> setAutoScrollOnStream(bool value) async {
    state = state.copyWith(autoScrollOnStream: value);
    await ref.read(vaultServiceProvider).saveSettings(state);
  }

  Future<void> setCustomSystemPrompt(String prompt) async {
    state = state.copyWith(customSystemPrompt: prompt);
    await ref.read(vaultServiceProvider).saveSettings(state);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

// ---------------------------------------------------------------------------
// 2. Bóveda de Proveedores y API Keys
// ---------------------------------------------------------------------------
class VaultState {
  final List<ProviderProfile> profiles;
  final String? activeProfileId;
  final bool isLoading;

  const VaultState({
    this.profiles = const [],
    this.activeProfileId,
    this.isLoading = true,
  });

  ProviderProfile? get activeProfile {
    if (profiles.isEmpty) return null;
    if (activeProfileId == null) return profiles.first;
    return profiles.firstWhere(
      (p) => p.id == activeProfileId,
      orElse: () => profiles.first,
    );
  }

  VaultState copyWith({
    List<ProviderProfile>? profiles,
    String? activeProfileId,
    bool? isLoading,
  }) {
    return VaultState(
      profiles: profiles ?? this.profiles,
      activeProfileId: activeProfileId ?? this.activeProfileId,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class VaultNotifier extends Notifier<VaultState> {
  @override
  VaultState build() {
    _hydrate();
    return const VaultState();
  }

  Future<void> _hydrate() async {
    final service = ref.read(vaultServiceProvider);
    var profiles = await service.loadProviderProfiles();
    var activeId = await service.loadActiveProfileId();

    if (profiles.isEmpty) {
      profiles = [
        ProviderProfile(
          id: _uuid.v4(),
          name: 'Perfil Principal',
          format: ProviderPresetFormat.openAiCompatible,
          baseUrl: ProviderPresetFormat.openAiCompatible.defaultBaseUrl,
          model: ProviderPresetFormat.openAiCompatible.defaultModel,
        ),
      ];
      activeId = profiles.first.id;
      await service.saveProviderProfiles(profiles);
      await service.saveActiveProfileId(activeId);
    }

    state = VaultState(
      profiles: profiles,
      activeProfileId: activeId ?? profiles.first.id,
      isLoading: false,
    );
  }

  Future<void> upsertProfile({
    String? existingId,
    required String name,
    required ProviderPresetFormat format,
    required String baseUrl,
    required String model,
    required double temperature,
    required int maxTokens,
    String? newApiKey,
    bool activateAfterSave = true,
  }) async {
    final service = ref.read(vaultServiceProvider);
    final id = existingId ?? _uuid.v4();
    final currentList = [...state.profiles];
    final idx = currentList.indexWhere((p) => p.id == id);

    bool hasKey = idx >= 0 ? currentList[idx].hasKey : false;
    String maskedKey = idx >= 0 ? currentList[idx].maskedKey : '';

    if (newApiKey != null && newApiKey.trim().isNotEmpty) {
      await service.saveApiKey(id, newApiKey);
      hasKey = true;
      maskedKey = ProviderProfile.maskSecret(newApiKey);
    }

    final updated = ProviderProfile(
      id: id,
      name: name.trim().isEmpty ? format.displayName : name.trim(),
      format: format,
      baseUrl: baseUrl.trim(),
      model: model.trim(),
      temperature: temperature,
      maxTokens: maxTokens,
      hasKey: hasKey,
      maskedKey: maskedKey,
    );

    if (idx >= 0) {
      currentList[idx] = updated;
    } else {
      currentList.insert(0, updated);
    }

    final nextActive = activateAfterSave ? id : (state.activeProfileId ?? id);
    state = state.copyWith(
      profiles: currentList,
      activeProfileId: nextActive,
    );

    await service.saveProviderProfiles(currentList);
    await service.saveActiveProfileId(nextActive);
  }

  Future<void> selectProfile(String profileId) async {
    state = state.copyWith(activeProfileId: profileId);
    await ref.read(vaultServiceProvider).saveActiveProfileId(profileId);
  }

  Future<void> deleteProfile(String profileId) async {
    final service = ref.read(vaultServiceProvider);
    await service.deleteApiKey(profileId);
    final remaining = state.profiles.where((p) => p.id != profileId).toList();
    String? nextActive = state.activeProfileId == profileId
        ? (remaining.isNotEmpty ? remaining.first.id : null)
        : state.activeProfileId;

    state = state.copyWith(
      profiles: remaining,
      activeProfileId: nextActive,
    );
    await service.saveProviderProfiles(remaining);
    await service.saveActiveProfileId(nextActive);
  }

  Future<String?> getDecryptedKey(String profileId) {
    return ref.read(vaultServiceProvider).readApiKey(profileId);
  }

  Future<rust_api.ConnectionTestResult> testProfileConnection(
    ProviderProfile profile, {
    String? overrideApiKey,
  }) async {
    final key = (overrideApiKey != null && overrideApiKey.trim().isNotEmpty)
        ? overrideApiKey.trim()
        : (await getDecryptedKey(profile.id) ?? '');
    return ref.read(rustBridgeProvider).testConnection(
          format: profile.format,
          baseUrl: profile.baseUrl,
          apiKey: key,
          model: profile.model,
        );
  }
}

final vaultProvider = NotifierProvider<VaultNotifier, VaultState>(
  VaultNotifier.new,
);

// ---------------------------------------------------------------------------
// 3. Sesiones de Chat y Motor de Streaming en Rust
// ---------------------------------------------------------------------------
class SessionsState {
  final List<ChatSession> sessions;
  final String activeSessionId;
  final String? activeRequestId;
  final bool isHydrating;

  const SessionsState({
    this.sessions = const [],
    this.activeSessionId = '',
    this.activeRequestId,
    this.isHydrating = true,
  });

  bool get isStreaming => activeRequestId != null;

  ChatSession? get activeSession {
    if (sessions.isEmpty) return null;
    return sessions.firstWhere(
      (s) => s.id == activeSessionId,
      orElse: () => sessions.first,
    );
  }

  SessionsState copyWith({
    List<ChatSession>? sessions,
    String? activeSessionId,
    String? activeRequestId,
    bool clearActiveRequest = false,
    bool? isHydrating,
  }) {
    return SessionsState(
      sessions: sessions ?? this.sessions,
      activeSessionId: activeSessionId ?? this.activeSessionId,
      activeRequestId:
          clearActiveRequest ? null : (activeRequestId ?? this.activeRequestId),
      isHydrating: isHydrating ?? this.isHydrating,
    );
  }
}

class SessionsNotifier extends Notifier<SessionsState> {
  StreamSubscription<rust_api.AgentEvent>? _streamSub;

  @override
  SessionsState build() {
    ref.onDispose(() {
      _streamSub?.cancel();
    });
    _hydrate();
    return const SessionsState();
  }

  Future<void> _hydrate() async {
    final service = ref.read(vaultServiceProvider);
    var sessions = await service.loadSessions();
    var activeId = await service.loadActiveSessionId();

    if (sessions.isEmpty) {
      final initial = ChatSession(
        id: _uuid.v4(),
        title: 'Nueva conversación',
        personaId: AgentPersona.presets.first.id,
        messages: const [],
        updatedAt: DateTime.now(),
      );
      sessions = [initial];
      activeId = initial.id;
      await service.saveSessions(sessions);
      await service.saveActiveSessionId(activeId);
    }

    state = SessionsState(
      sessions: sessions,
      activeSessionId: activeId ?? sessions.first.id,
      isHydrating: false,
    );
  }

  Future<void> createNewSession({String? personaId}) async {
    if (state.isStreaming) {
      stopStreaming();
    }
    final activePersona =
        personaId ?? state.activeSession?.personaId ?? 'general';
    final fresh = ChatSession(
      id: _uuid.v4(),
      title: 'Nueva conversación',
      personaId: activePersona,
      messages: const [],
      updatedAt: DateTime.now(),
    );
    final nextList = [fresh, ...state.sessions];
    state = state.copyWith(
      sessions: nextList,
      activeSessionId: fresh.id,
    );
    await _persist();
  }

  Future<void> selectSession(String sessionId) async {
    if (state.isStreaming) {
      stopStreaming();
    }
    state = state.copyWith(activeSessionId: sessionId);
    await ref.read(vaultServiceProvider).saveActiveSessionId(sessionId);
  }

  Future<void> deleteSession(String sessionId) async {
    if (state.activeSessionId == sessionId && state.isStreaming) {
      stopStreaming();
    }
    var remaining = state.sessions.where((s) => s.id != sessionId).toList();
    if (remaining.isEmpty) {
      remaining = [
        ChatSession(
          id: _uuid.v4(),
          title: 'Nueva conversación',
          personaId: 'general',
          messages: const [],
          updatedAt: DateTime.now(),
        ),
      ];
    }
    final nextActive = state.activeSessionId == sessionId
        ? remaining.first.id
        : state.activeSessionId;

    state = state.copyWith(
      sessions: remaining,
      activeSessionId: nextActive,
    );
    await _persist();
  }

  Future<void> clearAllSessions() async {
    if (state.isStreaming) stopStreaming();
    final fresh = ChatSession(
      id: _uuid.v4(),
      title: 'Nueva conversación',
      personaId: 'general',
      messages: const [],
      updatedAt: DateTime.now(),
    );
    state = state.copyWith(
      sessions: [fresh],
      activeSessionId: fresh.id,
    );
    await _persist();
  }

  Future<void> setSessionPersona(String personaId) async {
    final active = state.activeSession;
    if (active == null) return;
    _replaceSession(active.copyWith(personaId: personaId));
    await _persist();
  }

  Future<String?> sendPrompt(String rawPrompt) async {
    final prompt = rawPrompt.trim();
    if (prompt.isEmpty || state.isStreaming) return null;

    final vault = ref.read(vaultProvider);
    final profile = vault.activeProfile;
    if (profile == null || !profile.hasKey) {
      return 'Configura primero tu API Key en la pestaña Bóveda API.';
    }

    final apiKey =
        await ref.read(vaultProvider.notifier).getDecryptedKey(profile.id) ??
            '';
    if (apiKey.trim().isEmpty) {
      return 'No se encontró la API Key en el almacenamiento seguro.';
    }

    final session = state.activeSession;
    if (session == null) return null;

    final userMsg = ChatMessage(
      id: _uuid.v4(),
      role: 'user',
      content: prompt,
      createdAt: DateTime.now(),
    );

    final assistantId = _uuid.v4();
    final assistantMsg = ChatMessage(
      id: assistantId,
      role: 'assistant',
      content: '',
      phaseLabel: 'Iniciando agente',
      phaseDetail: 'Preparando flujo en Rust...',
      isStreaming: true,
      createdAt: DateTime.now(),
    );

    final nextTitle = session.messages.isEmpty
        ? (prompt.length > 42 ? '${prompt.substring(0, 42)}…' : prompt)
        : session.title;

    final updatedMessages = [...session.messages, userMsg, assistantMsg];
    final historyForRust = [...session.messages, userMsg];

    final requestId = _uuid.v4();
    _replaceSession(
      session.copyWith(
        title: nextTitle,
        messages: updatedMessages,
        updatedAt: DateTime.now(),
      ),
    );
    state = state.copyWith(activeRequestId: requestId);
    await _persist();

    final settings = ref.read(settingsProvider);
    final persona = AgentPersona.byId(session.personaId);
    final systemPrompt = settings.customSystemPrompt.trim().isNotEmpty
        ? '${persona.systemPrompt}\n\nInstrucciones adicionales del usuario:\n${settings.customSystemPrompt.trim()}'
        : persona.systemPrompt;

    await _streamSub?.cancel();
    final stream = ref.read(rustBridgeProvider).streamChat(
          requestId: requestId,
          profile: profile,
          apiKey: apiKey,
          systemPrompt: systemPrompt,
          history: historyForRust,
        );

    _streamSub = stream.listen(
      (event) {
        _handleRustEvent(session.id, assistantId, event);
      },
      onError: (Object err) {
        _finalizeAssistantWithError(
          session.id,
          assistantId,
          'Error en puente Rust/Flutter: $err',
        );
      },
      onDone: () {
        _ensureStreamClosed(session.id, assistantId);
      },
      cancelOnError: true,
    );

    return null;
  }

  void stopStreaming() {
    final reqId = state.activeRequestId;
    if (reqId != null) {
      ref.read(rustBridgeProvider).cancelStream(reqId);
    }
    _streamSub?.cancel();
    _streamSub = null;

    final session = state.activeSession;
    if (session != null) {
      final msgs = session.messages.map((m) {
        if (m.isStreaming) {
          return m.copyWith(
            isStreaming: false,
            wasCancelled: true,
            phaseLabel: 'Detenido por el usuario',
          );
        }
        return m;
      }).toList();
      _replaceSession(session.copyWith(messages: msgs, updatedAt: DateTime.now()));
    }
    state = state.copyWith(clearActiveRequest: true);
    unawaited(_persist());
  }

  void _handleRustEvent(
    String sessionId,
    String assistantId,
    rust_api.AgentEvent event,
  ) {
    final idx = state.sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final session = state.sessions[idx];
    final msgIdx = session.messages.indexWhere((m) => m.id == assistantId);
    if (msgIdx < 0) return;

    final current = session.messages[msgIdx];
    late ChatMessage updated;

    switch (event.kind) {
      case rust_api.AgentEventKind.phase:
        updated = current.copyWith(
          phaseLabel: event.label,
          phaseDetail: event.detail,
        );
        break;
      case rust_api.AgentEventKind.thoughtDelta:
        updated = current.copyWith(
          thoughts: current.thoughts + event.text,
        );
        break;
      case rust_api.AgentEventKind.textDelta:
        updated = current.copyWith(
          content: current.content + event.text,
        );
        break;
      case rust_api.AgentEventKind.completed:
        updated = current.copyWith(
          isStreaming: false,
          elapsedMs: event.elapsedMs,
          approxTokens: event.approxTokens,
          phaseLabel: 'Completado',
          phaseDetail: null,
        );
        state = state.copyWith(clearActiveRequest: true);
        unawaited(_persist());
        break;
      case rust_api.AgentEventKind.cancelled:
        updated = current.copyWith(
          isStreaming: false,
          wasCancelled: true,
          phaseLabel: 'Cancelado',
        );
        state = state.copyWith(clearActiveRequest: true);
        unawaited(_persist());
        break;
      case rust_api.AgentEventKind.error:
        updated = current.copyWith(
          isStreaming: false,
          isError: true,
          content: current.content.isEmpty
              ? event.text
              : '${current.content}\n\n[Error: ${event.text}]',
          phaseLabel: 'Error',
        );
        state = state.copyWith(clearActiveRequest: true);
        unawaited(_persist());
        break;
    }

    final nextMessages = [...session.messages];
    nextMessages[msgIdx] = updated;
    _replaceSession(
      session.copyWith(messages: nextMessages, updatedAt: DateTime.now()),
    );
  }

  void _finalizeAssistantWithError(
    String sessionId,
    String assistantId,
    String errorText,
  ) {
    final idx = state.sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final session = state.sessions[idx];
    final nextMessages = session.messages.map((m) {
      if (m.id == assistantId) {
        return m.copyWith(
          isStreaming: false,
          isError: true,
          content: m.content.isEmpty ? errorText : '${m.content}\n\n$errorText',
        );
      }
      return m;
    }).toList();
    _replaceSession(session.copyWith(messages: nextMessages));
    state = state.copyWith(clearActiveRequest: true);
    unawaited(_persist());
  }

  void _ensureStreamClosed(String sessionId, String assistantId) {
    if (!state.isStreaming) return;
    final idx = state.sessions.indexWhere((s) => s.id == sessionId);
    if (idx >= 0) {
      final session = state.sessions[idx];
      final nextMessages = session.messages.map((m) {
        if (m.id == assistantId && m.isStreaming) {
          return m.copyWith(isStreaming: false);
        }
        return m;
      }).toList();
      _replaceSession(session.copyWith(messages: nextMessages));
    }
    state = state.copyWith(clearActiveRequest: true);
    unawaited(_persist());
  }

  void _replaceSession(ChatSession updated) {
    final nextList = state.sessions
        .map((s) => s.id == updated.id ? updated : s)
        .toList();
    state = state.copyWith(sessions: nextList);
  }

  Future<void> _persist() async {
    final service = ref.read(vaultServiceProvider);
    await service.saveSessions(state.sessions);
    await service.saveActiveSessionId(state.activeSessionId);
  }
}

final sessionsProvider = NotifierProvider<SessionsNotifier, SessionsState>(
  SessionsNotifier.new,
);
