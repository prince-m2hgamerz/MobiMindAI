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

/// Groups multiple quantizations of the same base model under a single card
/// with plain-language `Smaller` / `Balanced` / `Better` variant chips.
class ModelGroupCard extends StatefulWidget {
  const ModelGroupCard({
    super.key,
    required this.variants,
    required this.estimates,
    required this.installedIds,
    required this.taskById,
    required this.onOpenDetails,
    required this.onDownload,
    required this.onResume,
  });

  final List<ModelInfo> variants;
  final Map<String, MemoryEstimate> estimates;
  final Set<String> installedIds;
  final Map<String, DownloadTask> taskById;
  final ValueChanged<ModelInfo> onOpenDetails;
  final ValueChanged<ModelInfo> onDownload;
  final ValueChanged<ModelInfo> onResume;

  @override
  State<ModelGroupCard> createState() => _ModelGroupCardState();
}

class _ModelGroupCardState extends State<ModelGroupCard> {
  late String _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = _pickInitial().id;
  }

  @override
  void didUpdateWidget(covariant ModelGroupCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.variants.any((m) => m.id == _selectedId)) {
      _selectedId = _pickInitial().id;
    }
  }

  ModelInfo _pickInitial() {
    // Prefer an already-installed or actively downloading variant first.
    for (final m in widget.variants) {
      if (widget.installedIds.contains(m.id)) return m;
    }
    for (final m in widget.variants) {
      final t = widget.taskById[m.id];
      if (t != null && t.status.isActive) return m;
    }
    return defaultVariantFor(widget.variants);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sorted = [...widget.variants]
      ..sort((a, b) => quantRank(a.quantization).compareTo(quantRank(b.quantization)));
    final selected = sorted.firstWhere(
      (m) => m.id == _selectedId,
      orElse: () => sorted.first,
    );
    final fit = widget.estimates[selected.id]?.fit;
    final installed = widget.installedIds.contains(selected.id);
    final task = widget.taskById[selected.id];
    final isActive = task != null && task.status.isActive;
    final hasPartial =
        task != null &&
        (task.status == DownloadStatus.paused ||
            task.status == DownloadStatus.failed) &&
        task.receivedBytes > 0;
    final showBar = task != null && (isActive || hasPartial);
    final (statusLabel, statusFg, _) = task == null
        ? ('', colors.inkSecondary, colors.surfaceAlt)
        : downloadStatusVisual(task.status, colors);

    // Ensure duplicate plain labels (rare) still distinguish nicely with size.
    final labelCounts = <String, int>{};
    for (final v in sorted) {
      final lbl = plainQuantLabel(v.quantization);
      labelCounts[lbl] = (labelCounts[lbl] ?? 0) + 1;
    }

    return AppCard(
      onTap: () => widget.onOpenDetails(selected),
      padding: const EdgeInsets.all(15),
      semanticLabel: '${selected.name}, ${fit?.label ?? ''}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ModelMonogram(family: selected.family, size: 48),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selected.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleMedium?.copyWith(height: 1.22),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${selected.parameterLabel} · ${formatBytes(selected.downloadSizeBytes)} · '
                      '${formatContext(selected.contextLength)} ctx',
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
              _trailing(context, selected, installed, task),
            ],
          ),
          if (sorted.length > 1) ...[
            const SizedBox(height: 11),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final v in sorted)
                  _VariantChip(
                    label: (labelCounts[plainQuantLabel(v.quantization)] ?? 0) > 1
                        ? '${plainQuantLabel(v.quantization)} · ${formatBytes(v.downloadSizeBytes)}'
                        : plainQuantLabel(v.quantization),
                    selected: v.id == selected.id,
                    installed: widget.installedIds.contains(v.id),
                    onTap: () => setState(() => _selectedId = v.id),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (fit != null) FitBadge(fit: fit),
              PillTag(
                label: selected.category.label,
                dense: true,
                background: colors.surfaceAlt.withValues(alpha: 0.72),
                borderColor: colors.border.withValues(alpha: 0.7),
                foreground: colors.inkSecondary,
              ),
              if (supportsMultilingualWell(selected))
                PillTag(
                  label: 'Hindi & multilingual',
                  icon: Icons.translate_rounded,
                  dense: true,
                  background: colors.surfaceAlt.withValues(alpha: 0.72),
                  borderColor: colors.border.withValues(alpha: 0.7),
                  foreground: colors.inkSecondary,
                ),
              if (isThinkingFamily(selected.family))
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

  Widget _trailing(
    BuildContext context,
    ModelInfo model,
    bool installed,
    DownloadTask? task,
  ) {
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
        onTap: () => widget.onDownload(model),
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
          onTap: () => widget.onResume(model),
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
          onTap: () => widget.onDownload(model),
          filled: true,
        );
    }
  }
}

class _VariantChip extends StatelessWidget {
  const _VariantChip({
    required this.label,
    required this.selected,
    required this.installed,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool installed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: selected ? colors.accentSoft : colors.surfaceAlt.withValues(alpha: 0.72),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(
          color: selected ? colors.accent.withValues(alpha: 0.65) : colors.border,
          width: selected ? 1.1 : 0.85,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5.5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (installed) ...[
                Icon(Icons.check_rounded, size: 13, color: colors.success),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: context.texts.labelSmall?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? colors.accentStrong : colors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
