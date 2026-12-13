// Pantalla principal de conversación agéntica en streaming.
// Muestra barra superior con selector rápido de proveedor, vista de mensajes en tiempo real,
// tarjeta guía cuando el hilo está vacío y compositor táctil con selector de modo de agente.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/agent_models.dart';
import '../providers/app_providers.dart';
import '../widgets/message_card.dart';
import '../widgets/persona_picker_sheet.dart';
import '../widgets/provider_editor_sheet.dart';

class AgentChatScreen extends ConsumerStatefulWidget {
  const AgentChatScreen({super.key});

  @override
  ConsumerState<AgentChatScreen> createState() => _AgentChatScreenState();
}

class _AgentChatScreenState extends ConsumerState<AgentChatScreen> {
  final TextEditingController _promptController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  int _lastObservedLen = 0;

  @override
  void dispose() {
    _promptController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _submitPrompt([String? overrideText]) async {
    final text = overrideText ?? _promptController.text;
    if (text.trim().isEmpty) return;

    if (overrideText == null) {
      _promptController.clear();
    }

    final error = await ref.read(sessionsProvider.notifier).sendPrompt(text);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          action: SnackBarAction(
            label: 'Ir a Bóveda',
            onPressed: () => context.go('/vault'),
          ),
        ),
      );
    }
    _scrollToBottom();
  }

  void _openQuickProviderSwitcher(BuildContext context, VaultState vault) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Modelo y Proveedor Activo',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        context.go('/vault');
                      },
                      icon: const Icon(LucideIcons.keyRound, size: 16),
                      label: const Text('Bóveda'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...vault.profiles.map((p) {
                  final active = p.id == vault.activeProfile?.id;
                  return ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    selected: active,
                    selectedTileColor:
                        scheme.primaryContainer.withValues(alpha: 0.45),
                    leading: Icon(
                      p.hasKey ? LucideIcons.shieldCheck : LucideIcons.triangleAlert,
                      color: p.hasKey ? scheme.secondary : scheme.tertiary,
                    ),
                    title: Text(p.name),
                    subtitle: Text('${p.model} · ${p.format.displayName}'),
                    trailing: active
                        ? Icon(LucideIcons.check, color: scheme.primary)
                        : null,
                    onTap: () {
                      ref.read(vaultProvider.notifier).selectProfile(p.id);
                      Navigator.of(ctx).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessionsState = ref.watch(sessionsProvider);
    final vaultState = ref.watch(vaultProvider);
    final settings = ref.watch(settingsProvider);

    final session = sessionsState.activeSession;
    final activeProfile = vaultState.activeProfile;
    final persona = AgentPersona.byId(session?.personaId ?? 'general');
    final messages = session?.messages ?? const <ChatMessage>[];
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (settings.autoScrollOnStream && sessionsState.isStreaming) {
      final totalChars = messages.fold<int>(
        0,
        (acc, m) => acc + m.content.length + m.thoughts.length,
      );
      if (totalChars != _lastObservedLen) {
        _lastObservedLen = totalChars;
        _scrollToBottom();
      }
    }

    final bool missingKey =
        !vaultState.isLoading && (activeProfile == null || !activeProfile.hasKey);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openQuickProviderSwitcher(context, vaultState),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: missingKey ? scheme.tertiary : scheme.secondary,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activeProfile?.name ?? 'Sin proveedor',
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        activeProfile?.model ?? 'Configura tu API Key',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  LucideIcons.chevronDown,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Nueva conversación',
            icon: const Icon(LucideIcons.plus),
            onPressed: () =>
                ref.read(sessionsProvider.notifier).createNewSession(),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          if (missingKey)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.tertiaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: scheme.tertiary.withValues(alpha: 0.6)),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.keyRound, color: scheme.tertiary, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Falta tu API Key personal',
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Agrega tu clave para activar el streaming desde el motor Rust.',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => ProviderEditorSheet(
                          initialProfile: activeProfile,
                        ),
                      );
                    },
                    child: const Text('Agregar'),
                  ),
                ],
              ),
            ),

          Expanded(
            child: messages.isEmpty
                ? _buildWelcomeWorkspace(context, persona, activeProfile)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      return MessageCard(
                        key: ValueKey(messages[index].id),
                        message: messages[index],
                        showReasoningPanel: settings.showReasoningPanel,
                      );
                    },
                  ),
          ),

          // Compositor inferior ergonómico para móvil
          _buildComposer(
            context,
            persona: persona,
            isStreaming: sessionsState.isStreaming,
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeWorkspace(
    BuildContext context,
    AgentPersona persona,
    ProviderProfile? profile,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  scheme.primaryContainer.withValues(alpha: 0.72),
                  scheme.secondaryContainer.withValues(alpha: 0.45),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        LucideIcons.bot,
                        color: scheme.onPrimary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            persona.name,
                            style: textTheme.titleLarge,
                          ),
                          Text(
                            persona.subtitle,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _infoBadge(
                      context,
                      icon: LucideIcons.zap,
                      text: 'Streaming SSE Nativo',
                    ),
                    _infoBadge(
                      context,
                      icon: LucideIcons.shieldCheck,
                      text: 'Motor Rust + TLS',
                    ),
                    if (profile != null)
                      _infoBadge(
                        context,
                        icon: LucideIcons.cpu,
                        text: profile.model,
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Text(
            'Sugerencias rápidas',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          ...persona.starterPrompts.map((prompt) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _submitPrompt(prompt),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.sparkles,
                        size: 18,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          prompt,
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Icon(
                        LucideIcons.arrowRight,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _infoBadge(
    BuildContext context, {
    required IconData icon,
    required String text,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: scheme.primary),
          const SizedBox(width: 6),
          Text(
            text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildComposer(
    BuildContext context, {
    required AgentPersona persona,
    required bool isStreaming,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  showModalBottomSheet<void>(
                    context: context,
                    builder: (_) => PersonaPickerSheet(
                      selectedPersonaId: persona.id,
                      onSelected: (selected) {
                        ref
                            .read(sessionsProvider.notifier)
                            .setSessionPersona(selected.id);
                      },
                    ),
                  );
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.slidersHorizontal,
                        size: 14,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        persona.name,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: scheme.primary,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => context.go('/sessions'),
                icon: const Icon(LucideIcons.messageSquare, size: 14),
                label: const Text('Sesiones'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _promptController,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    hintText: 'Escribe una tarea o pregunta para el agente…',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                width: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor:
                        isStreaming ? scheme.error : scheme.primary,
                    foregroundColor:
                        isStreaming ? scheme.onError : scheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: isStreaming
                      ? () => ref.read(sessionsProvider.notifier).stopStreaming()
                      : () => _submitPrompt(),
                  child: Icon(
                    isStreaming
                        ? LucideIcons.square
                        : LucideIcons.sendHorizontal,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
