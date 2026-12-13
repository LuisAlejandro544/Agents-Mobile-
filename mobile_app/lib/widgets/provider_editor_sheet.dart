// Hoja modal (BottomSheet) para crear o editar perfiles de API Key y modelo.
// Permite elegir el formato de API, configurar URL base, modelo, temperatura,
// probar la conexión directamente desde el motor Rust y guardar la clave cifrada.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/agent_models.dart';
import '../providers/app_providers.dart';

class ProviderEditorSheet extends ConsumerStatefulWidget {
  final ProviderProfile? initialProfile;

  const ProviderEditorSheet({super.key, this.initialProfile});

  @override
  ConsumerState<ProviderEditorSheet> createState() =>
      _ProviderEditorSheetState();
}

class _ProviderEditorSheetState extends ConsumerState<ProviderEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late ProviderPresetFormat _format;
  late TextEditingController _nameController;
  late TextEditingController _baseUrlController;
  late TextEditingController _modelController;
  late TextEditingController _apiKeyController;
  late double _temperature;
  late int _maxTokens;

  bool _obscureKey = true;
  bool _isSaving = false;
  bool _isTesting = false;
  String? _testStatusMessage;
  bool? _testSucceeded;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProfile;
    _format = p?.format ?? ProviderPresetFormat.openAiCompatible;
    _nameController = TextEditingController(text: p?.name ?? '');
    _baseUrlController = TextEditingController(
      text: p?.baseUrl ?? _format.defaultBaseUrl,
    );
    _modelController = TextEditingController(
      text: p?.model ?? _format.defaultModel,
    );
    _apiKeyController = TextEditingController();
    _temperature = p?.temperature ?? 0.6;
    _maxTokens = p?.maxTokens ?? 2048;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _baseUrlController.dispose();
    _modelController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  void _onFormatChanged(ProviderPresetFormat next) {
    setState(() {
      final prevDefaultUrl = _format.defaultBaseUrl;
      final prevDefaultModel = _format.defaultModel;
      _format = next;
      if (_baseUrlController.text.trim().isEmpty ||
          _baseUrlController.text.trim() == prevDefaultUrl) {
        _baseUrlController.text = next.defaultBaseUrl;
      }
      if (_modelController.text.trim().isEmpty ||
          _modelController.text.trim() == prevDefaultModel) {
        _modelController.text = next.defaultModel;
      }
    });
  }

  Future<void> _runRustProbe() async {
    setState(() {
      _isTesting = true;
      _testStatusMessage = null;
      _testSucceeded = null;
    });

    final tempProfile = ProviderProfile(
      id: widget.initialProfile?.id ?? 'temp',
      name: _nameController.text,
      format: _format,
      baseUrl: _baseUrlController.text,
      model: _modelController.text,
    );

    final res = await ref.read(vaultProvider.notifier).testProfileConnection(
          tempProfile,
          overrideApiKey: _apiKeyController.text,
        );

    if (!mounted) return;
    setState(() {
      _isTesting = false;
      _testSucceeded = res.success;
      _testStatusMessage = res.summary;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final hasExistingKey = widget.initialProfile?.hasKey ?? false;
    if (!hasExistingKey && _apiKeyController.text.trim().isEmpty) {
      setState(() {
        _testSucceeded = false;
        _testStatusMessage = 'Debes ingresar tu API Key para guardar este perfil.';
      });
      return;
    }

    setState(() => _isSaving = true);
    await ref.read(vaultProvider.notifier).upsertProfile(
          existingId: widget.initialProfile?.id,
          name: _nameController.text,
          format: _format,
          baseUrl: _baseUrlController.text,
          model: _modelController.text,
          temperature: _temperature,
          maxTokens: _maxTokens,
          newApiKey: _apiKeyController.text,
          activateAfterSave: true,
        );

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outline,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.initialProfile == null
                    ? 'Nuevo Proveedor de IA'
                    : 'Editar Proveedor',
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                'Tu clave se cifra localmente en Android Keystore y nunca sale salvo hacia el endpoint que configures.',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),

              Text('Protocolo de API', style: textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ProviderPresetFormat.values.map((fmt) {
                  final selected = fmt == _format;
                  return ChoiceChip(
                    label: Text(fmt.displayName),
                    selected: selected,
                    onSelected: (_) => _onFormatChanged(fmt),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del perfil',
                  hintText: 'Ej. Mi clave principal',
                  prefixIcon: Icon(LucideIcons.tag),
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _apiKeyController,
                obscureText: _obscureKey,
                decoration: InputDecoration(
                  labelText: (widget.initialProfile?.hasKey ?? false)
                      ? 'Nueva API Key (dejar vacío para conservar actual)'
                      : 'API Key',
                  hintText: 'Pega aquí tu clave secreta',
                  prefixIcon: const Icon(LucideIcons.keyRound),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureKey ? LucideIcons.eye : LucideIcons.eyeOff,
                    ),
                    onPressed: () => setState(() => _obscureKey = !_obscureKey),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _baseUrlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'URL Base del endpoint',
                  prefixIcon: Icon(LucideIcons.globe),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'La URL base es obligatoria';
                  }
                  if (!v.trim().startsWith('http')) {
                    return 'Debe iniciar con https:// o http://';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _modelController,
                decoration: const InputDecoration(
                  labelText: 'Identificador del modelo',
                  prefixIcon: Icon(LucideIcons.cpu),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Especifica el nombre del modelo';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Temperatura: ${_temperature.toStringAsFixed(2)}',
                    style: textTheme.labelLarge,
                  ),
                  Text(
                    'Máx. tokens: $_maxTokens',
                    style: textTheme.labelLarge,
                  ),
                ],
              ),
              Slider(
                value: _temperature,
                min: 0.0,
                max: 1.5,
                divisions: 15,
                onChanged: (v) => setState(() => _temperature = v),
              ),
              Slider(
                value: _maxTokens.toDouble(),
                min: 512,
                max: 8192,
                divisions: 15,
                onChanged: (v) => setState(() => _maxTokens = v.round()),
              ),

              if (_testStatusMessage != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (_testSucceeded ?? false)
                        ? scheme.secondaryContainer
                        : scheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _testStatusMessage!,
                    style: textTheme.bodySmall?.copyWith(
                      color: (_testSucceeded ?? false)
                          ? scheme.onSecondaryContainer
                          : scheme.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isTesting ? null : _runRustProbe,
                      icon: _isTesting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(LucideIcons.wifi),
                      label: const Text('Probar TLS'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _isSaving ? null : _save,
                      icon: const Icon(LucideIcons.shieldCheck),
                      label: const Text('Guardar y Activar'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
