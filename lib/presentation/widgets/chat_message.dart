import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/chat/thinking_parser.dart';
import '../../domain/models/chat_models.dart';
import '../theme/app_theme.dart';
import 'brand_mark.dart';
import 'common.dart';
import 'liquid_glass.dart';
import 'markdown_view.dart';

/// One persisted (or streaming) message in the chat timeline.
///
/// Combines Apple iOS Liquid Glass user bubbles with crisp editorial serif
/// assistant prose anchored by the MobiMind crest. Legacy empty `<think>`
/// tags are automatically sanitized before rendering.
class ChatMessageTile extends StatelessWidget {
  const ChatMessageTile({
    super.key,
    required this.message,
    required this.isLast,
    required this.isGenerating,
    required this.isLoadingModel,
    this.isThinking = false,
    required this.lastStats,
    required this.onCopy,
    required this.onEdit,
    required this.onRegenerate,
    this.onReport,
  });

  final ChatMessage message;
  final bool isLast;
  final bool isGenerating;
  final bool isLoadingModel;
  final bool isThinking;
  final String? lastStats;
  final VoidCallback onCopy;
  final VoidCallback onEdit;
  final VoidCallback onRegenerate;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final child = message.role == MessageRole.user
        ? _buildUser(context)
        : _buildAssistant(context);
    return RepaintBoundary(child: child);
  }

  Widget _buildUser(BuildContext context) {
    final colors = context.colors;
    final isDark = context.isDark;
    final maxBubble = math.min(580.0, MediaQuery.sizeOf(context).width * 0.84);
    if (message.isError) return _buildError(context);
    const bubbleRadius = BorderRadius.only(
      topLeft: Radius.circular(20),
      topRight: Radius.circular(20),
      bottomLeft: Radius.circular(20),
      bottomRight: Radius.circular(6),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxBubble),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: bubbleRadius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? [
                          const Color(0xFF282830).withValues(alpha: 0.96),
                          const Color(0xFF202026).withValues(alpha: 0.96),
                        ]
                      : [
                          const Color(0xFFFFFFFF).withValues(alpha: 0.96),
                          const Color(0xFFECECF1).withValues(alpha: 0.96),
                        ],
                ),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.11)
                      : Colors.black.withValues(alpha: 0.055),
                  width: 0.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.032),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                child: SelectionArea(
                  child: Text(
                    message.content,
                    style: context.texts.bodyLarge?.copyWith(
                      fontSize: 15.2,
                      height: 1.46,
                      letterSpacing: -0.05,
                      color: colors.userBubbleText,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _IconAction(
                icon: Icons.content_copy_rounded,
                tooltip: 'Copy message',
                onTap: onCopy,
              ),
              if (!isGenerating)
                _IconAction(
                  icon: Icons.edit_outlined,
                  tooltip: 'Edit and resend',
                  onTap: onEdit,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: GlassCard(
        color: colors.dangerSoft.withValues(alpha: context.isDark ? 0.55 : 0.88),
        borderColor: colors.danger.withValues(alpha: 0.28),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.error_outline_rounded,
                    size: 19,
                    color: colors.danger,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reply not completed',
                        style: context.texts.titleSmall?.copyWith(
                          color: colors.danger,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        message.content,
                        style: context.texts.bodyMedium?.copyWith(
                          color: colors.ink,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (isLast && !isGenerating)
              Padding(
                padding: const EdgeInsets.only(left: 26, top: 6),
                child: _SmallAction(
                  icon: Icons.replay_rounded,
                  label: 'Try again',
                  tooltip: 'Regenerate reply',
                  onTap: onRegenerate,
                  emphasize: true,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAssistant(BuildContext context) {
    final colors = context.colors;
    if (message.isError) return _buildError(context);

    final isStreaming = message.isStreaming;
    final parsed = parseThinkingResponse(
      message.content,
      isComplete: !isStreaming,
    );
    final content = parsed.answer;
    final showEmptyLegacyNotice =
        !isStreaming && content.isEmpty && parsed.sawThinkTag;
    final showDots =
        isStreaming && (content.isEmpty || isLoadingModel || isThinking);
    final showCursor = isStreaming && content.isNotEmpty && !isThinking;

    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BrandMark(
                size: 20,
                markColor: colors.accent,
                sparkColor: colors.amber,
              ),
              const SizedBox(width: 8),
              Text(
                isLoadingModel
                    ? 'MobiMind · Loading model'
                    : isThinking
                    ? 'MobiMind · Reasoning'
                    : 'MobiMind',
                style: context.texts.labelMedium?.copyWith(
                  fontSize: 12.5,
                  color: colors.inkSecondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.05,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          if (content.isNotEmpty)
            MarkdownView(
              data: content,
              selectable: !isStreaming,
              isStreaming: isStreaming,
              baseStyle: TextStyle(
                fontFamily: AppTheme.fontSerif,
                fontSize: 16.0,
                fontWeight: FontWeight.w400,
                height: 1.68,
                letterSpacing: -0.08,
                color: colors.ink,
              ),
            ),
          if (showEmptyLegacyNotice)
            Text(
              'No answer was returned by this reasoning model. Tap regenerate '
              'to try again, or switch to Qwen2.5, Gemma 3, or Llama 3.2.',
              style: context.texts.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: colors.inkSecondary,
              ),
            ),
          if (showDots)
            Padding(
              padding: EdgeInsets.only(top: content.isEmpty ? 2 : 10, bottom: 2),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceAlt.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: context.glassRimBright, width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TypingDots(size: 5.5, color: colors.accent),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        isLoadingModel
                            ? 'Loading model into memory…'
                            : isThinking
                            ? 'Reasoning on this device…'
                            : 'Thinking on this device…',
                        style: TextStyle(
                          fontFamily: AppTheme.fontSans,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: colors.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (showCursor)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: TypingDots(
                size: 4.5,
                color: colors.accent.withValues(alpha: 0.85),
              ),
            ),
          if (!isStreaming && !message.isError) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (content.isNotEmpty)
                  _IconAction(
                    icon: Icons.content_copy_rounded,
                    tooltip: 'Copy reply',
                    onTap: () => onCopy(),
                  ),
                if (isLast && !isGenerating)
                  _IconAction(
                    icon: Icons.replay_rounded,
                    tooltip: 'Regenerate reply',
                    onTap: onRegenerate,
                  ),
                if (onReport != null)
                  _IconAction(
                    icon: Icons.flag_outlined,
                    tooltip: 'Report response',
                    onTap: onReport!,
                  ),
                if (isLast &&
                    !isGenerating &&
                    lastStats != null &&
                    lastStats!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      lastStats!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(
                        fontFamily: AppTheme.fontMono,
                        fontSize: 11,
                        color: colors.inkTertiary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(icon, size: 15.5, color: colors.inkTertiary),
          ),
        ),
      ),
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.emphasize = false,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fg = emphasize ? colors.danger : colors.inkSecondary;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14.5, color: fg),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: AppTheme.fontSans,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: fg,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
