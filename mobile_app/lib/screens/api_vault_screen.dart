// Pantalla dedicada de Bóveda API para gestionar claves del usuario y proveedores de IA.
// Almacena las API Keys cifradas en Android Keystore y permite probar la conexión TLS
// directamente usando el motor nativo Rust antes de chatear.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/agent_models.dart';
import '../providers/app_providers.dart';
import '../widgets/provider_editor_sheet.dart';

class ApiVaultScreen extends ConsumerStatefulWidget {
  const ApiVaultScreen({super.key});

  @override
  ConsumerState<ApiVaultScreen> createState() => _ApiVaultScreenState();
}

class _ApiVaultScreenState extends ConsumerState<ApiVaultScreen> {
  String? _testingProfileId;

  Future<void> _openEditor([ProviderProfile? profile]) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ProviderEditorSheet(initialProfile: profile),
    );
  }

  Future<void> _testProfile(ProviderProfile profile) async {
    setState(() => _testingProfileId = profile.id);
    final res = await ref.read(vaultProvider.notifier).testProfileConnection(profile);
    if (!mounted) return;
    setState(() => _testingProfileId = null);

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          icon: Icon(
            res.success ? LucideIcons.shieldCheck : LucideIcons.triangleAlert,
            color: res.success ? scheme.secondary : scheme.error,
            size: 32,
          ),
          title: Text(res.success ? 'Conexión Exitosa' : 'Error de Conexión'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(res.summary),
              const SizedBox(height: 10),
              Text(
                'Modelo: ${profile.model}\nLatencia: ${res.latencyMs} ms',
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vaultState = ref.watch(vaultProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bóveda de API Keys'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.tonalIcon(
              onPressed: () => _openEditor(),
              icon: const Icon(LucideIcons.plus, size: 16),
              label: const Text('Agregar'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  scheme.primaryContainer.withValues(alpha: 0.7),
                  scheme.secondaryContainer.withValues(alpha: 0.5),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    LucideIcons.shieldCheck,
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
                        'Almacenamiento Cifrado Local',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tus API Keys se guardan en Android Keystore y el tráfico HTTPS/SSE corre directo en Rust (rustls).',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          ...vaultState.profiles.map((profile) {
            final isActive = profile.id == vaultState.activeProfile?.id;
            final isTesting = _testingProfileId == profile.id;

            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              color: isActive
                  ? scheme.primaryContainer.withValues(alpha: 0.3)
                  : scheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: isActive ? scheme.primary : scheme.outlineVariant,
                  width: isActive ? 1.6 : 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      profile.name,
                                      style: textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (isActive) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: scheme.primary,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'Activo',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: scheme.onPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${profile.format.displayName} · ${profile.model}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Editar perfil',
                          icon: const Icon(LucideIcons.pencil, size: 18),
                          onPressed: () => _openEditor(profile),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            profile.hasKey
                                ? LucideIcons.keyRound
                                : LucideIcons.triangleAlert,
                            size: 15,
                            color: profile.hasKey
                                ? scheme.secondary
                                : scheme.tertiary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              profile.hasKey
                                  ? 'Clave guardada: ${profile.maskedKey}'
                                  : 'Sin API Key configurada todavía',
                              style: textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (!isActive)
                          FilledButton.tonalIcon(
                            onPressed: () => ref
                                .read(vaultProvider.notifier)
                                .selectProfile(profile.id),
                            icon: const Icon(LucideIcons.check, size: 16),
                            label: const Text('Activar'),
                          ),
                        OutlinedButton.icon(
                          onPressed: isTesting ? null : () => _testProfile(profile),
                          icon: isTesting
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(LucideIcons.wifi, size: 16),
                          label: const Text('Probar Rust'),
                        ),
                        if (vaultState.profiles.length > 1)
                          TextButton.icon(
                            onPressed: () => ref
                                .read(vaultProvider.notifier)
                                .deleteProfile(profile.id),
                            icon: Icon(
                              LucideIcons.trash2,
                              size: 16,
                              color: scheme.error,
                            ),
                            label: Text(
                              'Eliminar',
                              style: TextStyle(color: scheme.error),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(LucideIcons.plus),
        label: const Text('Nuevo Proveedor'),
      ),
    );
  }
}
