// Modelos de datos de dominio en Dart para Kinetik Agent.
// Representan perfiles de proveedores API, modos de agente (personas),
// mensajes en streaming, sesiones persistidas y preferencias de interfaz.

import 'package:material_ui/material_ui.dart';

enum ProviderPresetFormat {
  openAiCompatible,
  geminiCompatible,
  anthropicCompatible,
}

extension ProviderPresetFormatX on ProviderPresetFormat {
  String get displayName {
    switch (this) {
      case ProviderPresetFormat.openAiCompatible:
        return 'Compatible OpenAI / Local';
      case ProviderPresetFormat.geminiCompatible:
        return 'Formato Gemini API';
      case ProviderPresetFormat.anthropicCompatible:
        return 'Formato Mensajes v1';
    }
  }

  String get defaultBaseUrl {
    switch (this) {
      case ProviderPresetFormat.openAiCompatible:
        return 'https://api.openai.com/v1';
      case ProviderPresetFormat.geminiCompatible:
        return 'https://generativelanguage.googleapis.com';
      case ProviderPresetFormat.anthropicCompatible:
        return 'https://api.anthropic.com';
    }
  }

  String get defaultModel {
    switch (this) {
      case ProviderPresetFormat.openAiCompatible:
        return 'gpt-4o-mini';
      case ProviderPresetFormat.geminiCompatible:
        return 'gemini-2.5-flash';
      case ProviderPresetFormat.anthropicCompatible:
        return 'claude-sonnet-4-20250514';
    }
  }
}

enum AccentPalette {
  cobalt,
  emerald,
  amber,
}

extension AccentPaletteX on AccentPalette {
  String get label {
    switch (this) {
      case AccentPalette.cobalt:
        return 'Cobalto Eléctrico';
      case AccentPalette.emerald:
        return 'Esmeralda Profundo';
      case AccentPalette.amber:
        return 'Ámbar Ingeniería';
    }
  }
}

class AgentPersona {
  final String id;
  final String name;
  final String subtitle;
  final String systemPrompt;
  final List<String> starterPrompts;

  const AgentPersona({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.systemPrompt,
    required this.starterPrompts,
  });

  static const List<AgentPersona> presets = [
    AgentPersona(
      id: 'general',
      name: 'Agente General',
      subtitle: 'Razonamiento equilibrado y respuestas claras',
      systemPrompt:
          'Eres un agente de IA móvil de alto nivel. Responde con precisión, estructura clara en Markdown y pasos accionables.',
      starterPrompts: [
        'Resume un tema complejo en 5 puntos clave accionables',
        'Planifica mi jornada técnica de hoy por bloques de tiempo',
        'Explica cómo funciona el streaming SSE paso a paso',
        'Redacta una propuesta técnica clara y profesional',
      ],
    ),
    AgentPersona(
      id: 'architect',
      name: 'El Arquitecto',
      subtitle: 'Planificación técnica, stack y estructura modular',
      systemPrompt:
          'Actúa como un arquitecto de software senior. Entrega decisiones de diseño justificadas, estructura modular, modelo de datos y riesgos técnicos.',
      starterPrompts: [
        'Diseña la arquitectura de una app offline-first con sincronización',
        'Propón un modelo de datos escalable para gestión de tareas',
        'Compara estrategias de caché móvil y cuándo usar cada una',
        'Define módulos y fronteras limpias para un proyecto nuevo',
      ],
    ),
    AgentPersona(
      id: 'detective',
      name: 'El Detective',
      subtitle: 'Diagnóstico metódico de errores y causa raíz',
      systemPrompt:
          'Actúa como un debugger experto usando análisis metódico: 3 hipótesis ordenadas, causa raíz, solución concreta y prevención.',
      starterPrompts: [
        'Analiza por qué un stream HTTP puede quedarse colgado en móvil',
        'Diagnostica un error de concurrencia o condición de carrera',
        'Revisa una falla intermitente de red y sugiere prevención',
        'Ayúdame a depurar un error de deserialización JSON',
      ],
    ),
    AgentPersona(
      id: 'optimizer',
      name: 'El Optimizador',
      subtitle: 'Rendimiento, clean code y refactorización segura',
      systemPrompt:
          'Actúa como un ingeniero de rendimiento y código limpio. Mejora claridad, complejidad algorítmica y manejo de memoria sin romper el comportamiento.',
      starterPrompts: [
        'Optimiza un bucle pesado para reducir uso de CPU en móvil',
        'Refactoriza una función larga aplicando responsabilidad única',
        'Reduce asignaciones innecesarias de memoria en parsing de texto',
        'Mejora la fluidez de una lista larga con streaming en tiempo real',
      ],
    ),
  ];

  static AgentPersona byId(String id) {
    return presets.firstWhere(
      (p) => p.id == id,
      orElse: () => presets.first,
    );
  }
}

class ProviderProfile {
  final String id;
  final String name;
  final ProviderPresetFormat format;
  final String baseUrl;
  final String model;
  final double temperature;
  final int maxTokens;
  final bool hasKey;
  final String maskedKey;

  const ProviderProfile({
    required this.id,
    required this.name,
    required this.format,
    required this.baseUrl,
    required this.model,
    this.temperature = 0.6,
    this.maxTokens = 2048,
    this.hasKey = false,
    this.maskedKey = '',
  });

  ProviderProfile copyWith({
    String? id,
    String? name,
    ProviderPresetFormat? format,
    String? baseUrl,
    String? model,
    double? temperature,
    int? maxTokens,
    bool? hasKey,
    String? maskedKey,
  }) {
    return ProviderProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      format: format ?? this.format,
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      temperature: temperature ?? this.temperature,
      maxTokens: maxTokens ?? this.maxTokens,
      hasKey: hasKey ?? this.hasKey,
      maskedKey: maskedKey ?? this.maskedKey,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'format': format.name,
        'baseUrl': baseUrl,
        'model': model,
        'temperature': temperature,
        'maxTokens': maxTokens,
        'hasKey': hasKey,
        'maskedKey': maskedKey,
      };

  factory ProviderProfile.fromJson(Map<String, dynamic> json) {
    final formatName = json['format'] as String? ?? '';
    final format = ProviderPresetFormat.values.firstWhere(
      (e) => e.name == formatName,
      orElse: () => ProviderPresetFormat.openAiCompatible,
    );
    return ProviderProfile(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Proveedor',
      format: format,
      baseUrl: json['baseUrl'] as String? ?? format.defaultBaseUrl,
      model: json['model'] as String? ?? format.defaultModel,
      temperature: (json['temperature'] as num?)?.toDouble() ?? 0.6,
      maxTokens: (json['maxTokens'] as num?)?.toInt() ?? 2048,
      hasKey: json['hasKey'] as bool? ?? false,
      maskedKey: json['maskedKey'] as String? ?? '',
    );
  }

  static String maskSecret(String rawKey) {
    final trimmed = rawKey.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.length <= 8) return '••••${trimmed.substring(trimmed.length - 2)}';
    return '${trimmed.substring(0, 4)}••••${trimmed.substring(trimmed.length - 4)}';
  }
}

class ChatMessage {
  final String id;
  final String role;
  final String content;
  final String thoughts;
  final String? phaseLabel;
  final String? phaseDetail;
  final bool isStreaming;
  final bool isError;
  final bool wasCancelled;
  final int? elapsedMs;
  final int? approxTokens;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    this.thoughts = '',
    this.phaseLabel,
    this.phaseDetail,
    this.isStreaming = false,
    this.isError = false,
    this.wasCancelled = false,
    this.elapsedMs,
    this.approxTokens,
    required this.createdAt,
  });

  ChatMessage copyWith({
    String? id,
    String? role,
    String? content,
    String? thoughts,
    String? phaseLabel,
    String? phaseDetail,
    bool? isStreaming,
    bool? isError,
    bool? wasCancelled,
    int? elapsedMs,
    int? approxTokens,
    DateTime? createdAt,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      role: role ?? this.role,
      content: content ?? this.content,
      thoughts: thoughts ?? this.thoughts,
      phaseLabel: phaseLabel ?? this.phaseLabel,
      phaseDetail: phaseDetail ?? this.phaseDetail,
      isStreaming: isStreaming ?? this.isStreaming,
      isError: isError ?? this.isError,
      wasCancelled: wasCancelled ?? this.wasCancelled,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      approxTokens: approxTokens ?? this.approxTokens,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role,
        'content': content,
        'thoughts': thoughts,
        'isError': isError,
        'wasCancelled': wasCancelled,
        'elapsedMs': elapsedMs,
        'approxTokens': approxTokens,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      role: json['role'] as String? ?? 'user',
      content: json['content'] as String? ?? '',
      thoughts: json['thoughts'] as String? ?? '',
      isError: json['isError'] as bool? ?? false,
      wasCancelled: json['wasCancelled'] as bool? ?? false,
      elapsedMs: (json['elapsedMs'] as num?)?.toInt(),
      approxTokens: (json['approxTokens'] as num?)?.toInt(),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class ChatSession {
  final String id;
  final String title;
  final String personaId;
  final List<ChatMessage> messages;
  final DateTime updatedAt;

  const ChatSession({
    required this.id,
    required this.title,
    required this.personaId,
    required this.messages,
    required this.updatedAt,
  });

  ChatSession copyWith({
    String? id,
    String? title,
    String? personaId,
    List<ChatMessage>? messages,
    DateTime? updatedAt,
  }) {
    return ChatSession(
      id: id ?? this.id,
      title: title ?? this.title,
      personaId: personaId ?? this.personaId,
      messages: messages ?? this.messages,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'personaId': personaId,
        'messages': messages.map((m) => m.toJson()).toList(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    final rawMsgs = (json['messages'] as List<dynamic>? ?? []);
    return ChatSession(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Nueva conversación',
      personaId: json['personaId'] as String? ?? 'general',
      messages: rawMsgs
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class AppSettings {
  final ThemeMode themeMode;
  final AccentPalette accentPalette;
  final bool showReasoningPanel;
  final bool autoScrollOnStream;
  final String customSystemPrompt;

  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.accentPalette = AccentPalette.cobalt,
    this.showReasoningPanel = true,
    this.autoScrollOnStream = true,
    this.customSystemPrompt = '',
  });

  AppSettings copyWith({
    ThemeMode? themeMode,
    AccentPalette? accentPalette,
    bool? showReasoningPanel,
    bool? autoScrollOnStream,
    String? customSystemPrompt,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      accentPalette: accentPalette ?? this.accentPalette,
      showReasoningPanel: showReasoningPanel ?? this.showReasoningPanel,
      autoScrollOnStream: autoScrollOnStream ?? this.autoScrollOnStream,
      customSystemPrompt: customSystemPrompt ?? this.customSystemPrompt,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode.name,
        'accentPalette': accentPalette.name,
        'showReasoningPanel': showReasoningPanel,
        'autoScrollOnStream': autoScrollOnStream,
        'customSystemPrompt': customSystemPrompt,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final tmName = json['themeMode'] as String? ?? 'system';
    final palName = json['accentPalette'] as String? ?? 'cobalt';
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere(
        (e) => e.name == tmName,
        orElse: () => ThemeMode.system,
      ),
      accentPalette: AccentPalette.values.firstWhere(
        (e) => e.name == palName,
        orElse: () => AccentPalette.cobalt,
      ),
      showReasoningPanel: json['showReasoningPanel'] as bool? ?? true,
      autoScrollOnStream: json['autoScrollOnStream'] as bool? ?? true,
      customSystemPrompt: json['customSystemPrompt'] as String? ?? '',
    );
  }
}
