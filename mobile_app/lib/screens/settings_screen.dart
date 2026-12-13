// Pantalla dedicada de Ajustes y Apariencia para Kinetik Agent.
// Permite cambiar entre Modo Claro, Oscuro o Sistema, elegir paleta de acento,
// editar instrucciones globales y consultar diagnósticos en vivo del motor Rust.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/agent_models.dart';
import '../providers/app_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final diagnostics = ref.read(rustBridgeProvider).getDiagnostics();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajustes y Motor'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          Text('Apariencia', style: textTheme.titleMedium),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tema de la interfaz', style: textTheme.labelLarge),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(LucideIcons.sun, size: 16),
                        label: Text('Claro'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(LucideIcons.moon, size: 16),
                        label: Text('Oscuro'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(LucideIcons.smartphone, size: 16),
                        label: Text('Sistema'),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (values) {
                      ref
                          .read(settingsProvider.notifier)
                          .setThemeMode(values.first);
                    },
                  ),
                  const SizedBox(height: 16),
                  Text('Paleta de color', style: textTheme.labelLarge),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AccentPalette.values.map((pal) {
                      final selected = pal == settings.accentPalette;
                      return ChoiceChip(
                        avatar: CircleAvatar(
                          backgroundColor: _swatchColor(pal),
                          radius: 8,
                        ),
                        label: Text(pal.label),
                        selected: selected,
                        onSelected: (_) => ref
                            .read(settingsProvider.notifier)
                            .setAccentPalette(pal),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          Text('Comportamiento del Agente', style: textTheme.titleMedium),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Mostrar panel de razonamiento'),
                  subtitle: const Text(
                    'Despliega los pasos internos cuando el modelo emite pensamiento.',
                  ),
                  value: settings.showReasoningPanel,
                  onChanged: (v) => ref
                      .read(settingsProvider.notifier)
                      .setShowReasoningPanel(v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Auto-scroll en streaming'),
                  subtitle: const Text(
                    'Desplaza la vista automáticamente conforme llegan nuevos tokens.',
                  ),
                  value: settings.autoScrollOnStream,
                  onChanged: (v) => ref
                      .read(settingsProvider.notifier)
                      .setAutoScrollOnStream(v),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(LucideIcons.terminal),
                  title: const Text('Instrucciones globales personalizadas'),
                  subtitle: Text(
                    settings.customSystemPrompt.trim().isEmpty
                        ? 'Sin instrucciones extra configuradas'
                        : settings.customSystemPrompt,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(LucideIcons.pencil, size: 18),
                  onTap: () => _openSystemPromptDialog(
                    context,
                    ref,
                    settings.customSystemPrompt,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text('Diagnóstico Nativo Rust', style: textTheme.titleMedium),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.cpu, color: scheme.primary, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        'Motor Nativo v${diagnostics.engineVersion}',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _diagRow(context, 'Arquitectura CPU', diagnostics.targetArch),
                  _diagRow(context, 'Sistema operativo', diagnostics.targetOs),
                  _diagRow(context, 'Capa TLS / Red', diagnostics.tlsBackend),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          Card(
            color: scheme.errorContainer.withValues(alpha: 0.28),
            child: ListTile(
              leading: Icon(LucideIcons.trash2, color: scheme.error),
              title: Text(
                'Limpiar historial de conversaciones',
                style: TextStyle(
                  color: scheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: const Text('Elimina todos los chats guardados en el teléfono.'),
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('¿Borrar todas las sesiones?'),
                    content: const Text(
                      'Tus API Keys en la Bóveda no se verán afectadas.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Cancelar'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Borrar todo'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref.read(sessionsProvider.notifier).clearAllSessions();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Historial limpiado')),
                    );
                  }
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Color _swatchColor(AccentPalette pal) {
    switch (pal) {
      case AccentPalette.cobalt:
        return const Color(0xFF2563EB);
      case AccentPalette.emerald:
        return const Color(0xFF059669);
      case AccentPalette.amber:
        return const Color(0xFFD97706);
    }
  }

  Widget _diagRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }

  Future<void> _openSystemPromptDialog(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final controller = TextEditingController(text: current);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Instrucciones Globales'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Ej. Responde siempre en español técnico y conciso…',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              ref
                  .read(settingsProvider.notifier)
                  .setCustomSystemPrompt(controller.text);
              Navigator.of(ctx).pop();
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controller.dispose();
  }
}
