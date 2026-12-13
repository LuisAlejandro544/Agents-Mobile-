// Widget modular para renderizar cada mensaje del chat (usuario o agente IA).
// Incluye tarjetas diferenciadas, indicador de fase del motor Rust en tiempo real,
// panel colapsable de razonamiento y renderizado Markdown fluido durante el streaming.

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/agent_models.dart';

class MessageCard extends StatefulWidget {
  final ChatMessage message;
  final bool showReasoningPanel;

  const MessageCard({
    super.key,
    required this.message,
    required this.showReasoningPanel,
  });

  @override
  State<MessageCard> createState() => _MessageCardState();
}

class _MessageCardState extends State<MessageCard> {
  bool _thoughtsExpanded = false;

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    if (msg.role == 'user') {
      return _buildUserBubble(context, msg);
    }
    return _buildAssistantCard(context, msg);
  }

  Widget _buildUserBubble(BuildContext context, ChatMessage msg) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.84,
        ),
        margin: const EdgeInsets.only(bottom: 14, left: 32),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: scheme.primary,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(6),
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: scheme.primary.withValues(alpha: 0.22),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SelectableText(
          msg.content,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: scheme.onPrimary,
              ),
        ),
      ),
    );
  }

  Widget _buildAssistantCard(BuildContext context, ChatMessage msg) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final bool hasThoughts =
        widget.showReasoningPanel && msg.thoughts.trim().isNotEmpty;

    final String markdownSource = msg.isStreaming && msg.content.isNotEmpty
        ? '${msg.content} ▍'
        : msg.content;

    return Container(
      margin: const EdgeInsets.only(bottom: 16, right: 10),
      decoration: BoxDecoration(
        color: msg.isError
            ? scheme.errorContainer.withValues(alpha: 0.35)
            : scheme.surfaceContainerLow,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(20),
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
        border: Border.all(
          color: msg.isError ? scheme.error : scheme.outlineVariant,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabecera de identidad del agente y estado en streaming
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: msg.isError
                        ? scheme.error.withValues(alpha: 0.15)
                        : scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    msg.isError ? LucideIcons.triangleAlert : LucideIcons.bot,
                    size: 16,
                    color: msg.isError ? scheme.error : scheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        msg.isError ? 'Error del Motor' : 'Kinetik Agent',
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: msg.isError ? scheme.error : scheme.onSurface,
                        ),
                      ),
                      if (msg.isStreaming && msg.phaseLabel != null)
                        Text(
                          '${msg.phaseLabel}${msg.phaseDetail != null ? ' · ${msg.phaseDetail}' : ''}',
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.secondary,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                if (msg.isStreaming)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: scheme.secondary,
                    ),
                  )
                else if (msg.content.trim().isNotEmpty)
                  IconButton(
                    tooltip: 'Copiar respuesta',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      LucideIcons.copy,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: msg.content));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Respuesta copiada al portapapeles'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
              ],
            ),

            // Bloque colapsable de razonamiento cuando el modelo envía pensamiento
            if (hasThoughts) ...[
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () =>
                    setState(() => _thoughtsExpanded = !_thoughtsExpanded),
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            LucideIcons.sparkles,
                            size: 14,
                            color: scheme.tertiary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Proceso de razonamiento',
                              style: textTheme.labelMedium?.copyWith(
                                color: scheme.tertiary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Icon(
                            _thoughtsExpanded
                                ? LucideIcons.chevronUp
                                : LucideIcons.chevronDown,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                      if (_thoughtsExpanded) ...[
                        const SizedBox(height: 8),
                        SelectableText(
                          msg.thoughts,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 10),

            // Cuerpo principal de la respuesta en Markdown o estado inicial de espera
            if (msg.content.isEmpty && msg.isStreaming)
              Row(
                children: [
                  Text(
                    'Esperando primeros tokens en streaming…',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              )
            else
              MarkdownBody(
                data: markdownSource,
                selectable: true,
                styleSheet: MarkdownStyleSheet(
                  p: textTheme.bodyLarge,
                  h1: textTheme.headlineSmall,
                  h2: textTheme.titleLarge,
                  h3: textTheme.titleMedium,
                  strong: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  em: textTheme.bodyLarge?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                  a: textTheme.bodyLarge?.copyWith(
                    color: scheme.primary,
                    decoration: TextDecoration.underline,
                  ),
                  listBullet: textTheme.bodyLarge?.copyWith(
                    color: scheme.primary,
                  ),
                  code: GoogleFonts.jetBrainsMono(
                    fontSize: 13,
                    backgroundColor: scheme.surfaceContainerHigh,
                    color: scheme.primary,
                  ),
                  codeblockPadding: const EdgeInsets.all(12),
                  codeblockDecoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  blockquote: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  blockquotePadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  blockquoteDecoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    border: Border(
                      left: BorderSide(color: scheme.primary, width: 3),
                    ),
                  ),
                  horizontalRuleDecoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(width: 1, color: scheme.outlineVariant),
                    ),
                  ),
                ),
              ),

            // Pie con métricas de ejecución o aviso de cancelación
            if (!msg.isStreaming &&
                (msg.wasCancelled ||
                    msg.elapsedMs != null ||
                    msg.approxTokens != null)) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                children: [
                  if (msg.wasCancelled)
                    Text(
                      'Streaming detenido',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.tertiary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (msg.elapsedMs != null)
                    Text(
                      '${(msg.elapsedMs! / 1000).toStringAsFixed(2)} s',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  if (msg.approxTokens != null && msg.approxTokens! > 0)
                    Text(
                      '~${msg.approxTokens} tokens',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
