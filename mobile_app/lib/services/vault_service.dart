// Servicio de almacenamiento seguro y persistencia local para Kinetik Agent.
// Usa flutter_secure_storage (Android Keystore RSA OAEP + AES-GCM) exclusivamente
// para las API Keys del usuario, y SharedPreferencesAsync para metadatos, sesiones y ajustes.

import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/agent_models.dart';

class VaultService {
  static const String _profilesKey = 'kinetik_provider_profiles_v1';
  static const String _activeProfileKey = 'kinetik_active_profile_v1';
  static const String _sessionsKey = 'kinetik_chat_sessions_v1';
  static const String _activeSessionKey = 'kinetik_active_session_v1';
  static const String _settingsKey = 'kinetik_app_settings_v1';
  static const String _secretPrefix = 'kinetik_api_secret_';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(),
  );

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  Future<void> saveApiKey(String profileId, String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      await _secureStorage.delete(key: '$_secretPrefix$profileId');
      return;
    }
    await _secureStorage.write(
      key: '$_secretPrefix$profileId',
      value: trimmed,
    );
  }

  Future<String?> readApiKey(String profileId) async {
    return _secureStorage.read(key: '$_secretPrefix$profileId');
  }

  Future<void> deleteApiKey(String profileId) async {
    await _secureStorage.delete(key: '$_secretPrefix$profileId');
  }

  Future<List<ProviderProfile>> loadProviderProfiles() async {
    final raw = await _prefs.getString(_profilesKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(ProviderProfile.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveProviderProfiles(List<ProviderProfile> profiles) async {
    final encoded = jsonEncode(profiles.map((p) => p.toJson()).toList());
    await _prefs.setString(_profilesKey, encoded);
  }

  Future<String?> loadActiveProfileId() async {
    return _prefs.getString(_activeProfileKey);
  }

  Future<void> saveActiveProfileId(String? id) async {
    if (id == null) {
      await _prefs.remove(_activeProfileKey);
    } else {
      await _prefs.setString(_activeProfileKey, id);
    }
  }

  Future<List<ChatSession>> loadSessions() async {
    final raw = await _prefs.getString(_sessionsKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(ChatSession.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSessions(List<ChatSession> sessions) async {
    final encoded = jsonEncode(sessions.map((s) => s.toJson()).toList());
    await _prefs.setString(_sessionsKey, encoded);
  }

  Future<String?> loadActiveSessionId() async {
    return _prefs.getString(_activeSessionKey);
  }

  Future<void> saveActiveSessionId(String? id) async {
    if (id == null) {
      await _prefs.remove(_activeSessionKey);
    } else {
      await _prefs.setString(_activeSessionKey, id);
    }
  }

  Future<AppSettings> loadSettings() async {
    final raw = await _prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) {
      return const AppSettings();
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return AppSettings.fromJson(map);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }
}
