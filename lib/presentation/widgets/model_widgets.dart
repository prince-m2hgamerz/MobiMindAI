import 'package:material_ui/material_ui.dart';

import '../../domain/models/chat_models.dart';
import '../../domain/models/memory_estimator.dart';
import '../../domain/models/model_info.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/model_ui.dart';
import 'common.dart';

/// Family-colored monogram tile used for every model across the app.
class ModelMonogram extends StatelessWidget {
  const ModelMonogram({
    super.key,
    required this.family,
    this.size = 46,
    this.radius,
  });

  final String family;
  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final color = familyColor(family, dark: context.isDark);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: context.isDark ? 0.22 : 0.13),
        borderRadius: BorderRadius.circular(radius ?? size * 0.3),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        familyMonogram(family),
        style: TextStyle(
          fontFamily: AppTheme.fontSans,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
          color: color,
          height: 1,
        ),
      ),
    );
  }
}

/// Fit level pill with semantic colors and an icon.
class FitBadge extends StatelessWidget {
  const FitBadge({super.key, required this.fit, this.dense = true});

  final FitLevel fit;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = fitColors(fit, context.colors);
    final icon = switch (fit) {
      FitLevel.recommended => Icons.check_circle_outline_rounded,
      FitLevel.possible => Icons.info_outline_rounded,
      FitLevel.notRecommended => Icons.warning_amber_rounded,
    };
    return PillTag(
      label: fit.label,
      icon: icon,
      background: bg,
      foreground: fg,
      dense: dense,
    );
  }
}

/// Download status label + tint used on cards and detail screens.
(String, Color, Color) downloadStatusVisual(
  DownloadStatus status,
  AppColors c,
) {
  return switch (status) {
    DownloadStatus.queued => ('Queued', c.inkSecondary, c.surfaceAlt),
    DownloadStatus.downloading => ('Downloading', c.accentStrong, c.accentSoft),
    DownloadStatus.verifying => ('Verifying', c.warning, c.warningSoft),
    DownloadStatus.paused => ('Paused', c.warning, c.warningSoft),
    DownloadStatus.failed => ('Failed', c.danger, c.dangerSoft),
    DownloadStatus.completed => ('Installed', c.success, c.successSoft),
    DownloadStatus.cancelled => ('Cancelled', c.inkSecondary, c.surfaceAlt),
  };
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: filled
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.alphaBlend(
                      Colors.white.withValues(alpha: 0.16),
                      colors.accent,
                    ),
                    colors.accent,
                  ],
                )
              : null,
          color: filled ? null : colors.surfaceAlt,
          boxShadow: filled
              ? [
                  BoxShadow(
                    color: colors.accent.withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 42,
              height: 42,
              child: Icon(
                icon,
                size: 20,
                color: filled ? colors.onAccent : colors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Catalog model card used in Discover/search/compatibility lists.
class ModelCard extends StatelessWidget {
  const ModelCard({
    super.key,
    required this.model,
    required this.fit,
    this.installed = false,
    this.task,
    this.onTap,
    this.onDownload,
    this.onResume,
    this.showFit = true,
  });

  final ModelInfo model;
  final FitLevel? fit;
  final bool installed;
  final DownloadTask? task;
  final VoidCallback? onTap;
  final VoidCallback? onDownload;
  final VoidCallback? onResume;
  final bool showFit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final task = this.task;
    final isActive = task != null && task.status.isActive;
    final hasPartial =
        task != null &&
        (task.status == DownloadStatus.paused ||
            task.status == DownloadStatus.failed) &&
        task.receivedBytes > 0;
    final showBar = task != null && (isActive || hasPartial);
    final (statusLabel, statusFg, statusBg) = task == null
        ? ('', colors.inkSecondary, colors.surfaceAlt)
        : downloadStatusVisual(task.status, colors);
    final meta =
        '${model.parameterLabel} · ${formatBytes(model.downloadSizeBytes)} · '
        '${formatContext(model.contextLength)} ctx';

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      semanticLabel: '${model.displayName}, ${fit?.label ?? ''}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ModelMonogram(family: model.family, size: 48),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleMedium?.copyWith(height: 1.22),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$meta · ${model.quantization}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall?.copyWith(
                        color: colors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _trailing(context, task, isActive),
            ],
          ),
          if (showFit && fit != null) ...[
            const SizedBox(height: 11),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FitBadge(fit: fit!),
                PillTag(
                  label: model.category.label,
                  dense: true,
                  background: colors.surfaceAlt.withValues(alpha: 0.72),
                  borderColor: colors.border.withValues(alpha: 0.7),
                  foreground: colors.inkSecondary,
                ),
                if (isThinkingFamily(model.family))
                  PillTag(
                    label: 'Reasoning',
                    icon: Icons.psychology_outlined,
                    dense: true,
                    background: colors.accentSoft,
                    foreground: colors.accentStrong,
                  ),
                if (installed)
                  PillTag(
                    label: 'Installed',
                    icon: Icons.check_rounded,
                    dense: true,
                    background: colors.successSoft,
                    foreground: colors.success,
                  ),
              ],
            ),
          ],
          if (showBar) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: task.status == DownloadStatus.verifying
                    ? null
                    : task.progress.clamp(0.02, 1.0).toDouble(),
                minHeight: 5,
                backgroundColor: colors.surfaceAlt,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: statusFg,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    task.status == DownloadStatus.downloading
                        ? '$statusLabel ${(task.progress * 100).round()}% · ${formatBytes(task.receivedBytes)} of ${formatBytes(task.totalBytes)}'
                        : '$statusLabel · ${(task.progress * 100).round()}% · ${formatBytes(task.receivedBytes)} of ${formatBytes(task.totalBytes)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelSmall?.copyWith(color: statusFg),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _trailing(BuildContext context, DownloadTask? task, bool isActive) {
    final colors = context.colors;
    if (installed) {
      return const Padding(
        padding: EdgeInsets.only(top: 4, right: 2),
        child: _StaticBadge(
          icon: Icons.check_circle_rounded,
          semanticLabel: 'Installed',
        ),
      );
    }
    if (task == null || task.status == DownloadStatus.cancelled) {
      return _RoundAction(
        icon: Icons.download_rounded,
        tooltip: 'Download ${model.name} (${formatBytes(model.downloadSizeBytes)})',
        onTap: onDownload,
        filled: true,
      );
    }
    switch (task.status) {
      case DownloadStatus.queued:
      case DownloadStatus.downloading:
      case DownloadStatus.verifying:
        return SizedBox(
          width: 42,
          height: 42,
          child: Center(
            child: SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                value: task.status == DownloadStatus.verifying
                    ? null
                    : (task.progress > 0 ? task.progress : null),
                strokeWidth: 3,
                backgroundColor: colors.surfaceAlt,
              ),
            ),
          ),
        );
      case DownloadStatus.paused:
      case DownloadStatus.failed:
        return _RoundAction(
          icon: task.status == DownloadStatus.failed
              ? Icons.refresh_rounded
              : Icons.play_arrow_rounded,
          tooltip: task.status == DownloadStatus.failed
              ? 'Retry download'
              : 'Resume download',
          onTap: onResume ?? onDownload,
          filled: true,
        );
      case DownloadStatus.completed:
        return const Padding(
          padding: EdgeInsets.only(top: 4, right: 2),
          child: _StaticBadge(
            icon: Icons.check_circle_rounded,
            semanticLabel: 'Installed',
          ),
        );
      case DownloadStatus.cancelled:
        return _RoundAction(
          icon: Icons.download_rounded,
          tooltip: 'Download ${model.name}',
          onTap: onDownload,
          filled: true,
        );
    }
  }
}

class _StaticBadge extends StatelessWidget {
  const _StaticBadge({required this.icon, required this.semanticLabel});

  final IconData icon;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: Icon(icon, color: context.colors.success, size: 26),
    );
  }
}
