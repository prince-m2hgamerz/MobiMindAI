import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../data/downloads/download_manager.dart';
import '../../domain/models/chat_models.dart';
import '../../domain/models/model_info.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/model_widgets.dart';

/// Download manager: live progress, speed, pause/resume, retry and cancel for
/// every model download started on this device.
class DownloadManagerScreen extends ConsumerStatefulWidget {
  const DownloadManagerScreen({super.key});

  @override
  ConsumerState<DownloadManagerScreen> createState() =>
      _DownloadManagerScreenState();
}

class _DownloadManagerScreenState extends ConsumerState<DownloadManagerScreen> {
  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/models');
    }
  }

  Future<void> _guard(
    Future<void> Function() action, {
    String? success,
  }) async {
    try {
      await action();
      if (success != null && mounted) showAppSnack(context, success);
    } on DownloadException catch (e) {
      if (mounted) showAppSnack(context, e.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnack(
          context,
          'That action could not be completed. Please try again.',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final catalog = ref.watch(catalogProvider);
    final tasks = ref.watch(downloadTasksProvider).value ?? const <DownloadTask>[];
    final settings = ref.watch(settingsProvider);
    final manager = ref.read(environmentProvider).downloadManager;
    final finishedCount = tasks
        .where(
          (t) =>
              t.status == DownloadStatus.completed ||
              t.status == DownloadStatus.cancelled,
        )
        .length;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leadingWidth: 58,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back',
              size: 40,
              onTap: _back,
            ),
          ),
        ),
        title: const Text('Downloads'),
        actions: [
          if (finishedCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: GlassSurface(
                  radius: AppRadius.pill,
                  blur: 16,
                  showShadow: false,
                  onTap: () => _guard(manager.clearFinished),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 7,
                  ),
                  child: Text(
                    'Clear finished',
                    style: context.texts.labelMedium?.copyWith(
                      color: colors.accentStrong,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: LiquidGlassBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const InfoBanner(
                    tone: BannerTone.info,
                    icon: Icons.info_outline_rounded,
                    message:
                        'Downloads run while MobiMind is open. If Android closes the app, active '
                        'downloads pause — resume them here. Every file is checked against its '
                        'SHA-256 before it is installed.',
                  ),
                  const SizedBox(height: 10),
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
                    child: Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: const IconTile(
                          icon: Icons.wifi_rounded,
                          size: 38,
                        ),
                        value: settings.wifiOnlyDownloads,
                        activeThumbColor: colors.accent,
                        title: Text(
                          'Wi-Fi only',
                          style: context.texts.titleSmall,
                        ),
                        subtitle: Text(
                          'Wait for Wi-Fi or Ethernet before starting or resuming downloads.',
                          style: context.texts.bodySmall,
                        ),
                        onChanged: (value) => ref
                            .read(settingsProvider.notifier)
                            .setWifiOnlyDownloads(value),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (tasks.isEmpty)
                    EmptyState(
                      icon: Icons.download_rounded,
                      title: 'No downloads yet',
                      message:
                          'Pick a model from the verified catalog and download it once. After that, '
                          'you can chat offline whenever you like.',
                      actionLabel: 'Browse models',
                      onAction: () => context.go('/models'),
                    )
                  else ...[
                    Row(
                      children: [
                        Text(
                          '${tasks.length} ${pluralize(tasks.length, 'download')}',
                          style: context.texts.labelMedium?.copyWith(
                            color: colors.inkTertiary,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.offline_bolt_rounded,
                          size: 14,
                          color: colors.inkTertiary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Up to 2 downloads at once',
                          style: context.texts.labelSmall?.copyWith(
                            color: colors.inkTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final task in tasks)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _DownloadCard(
                          task: task,
                          model: catalog.models.firstWhereOrNull(
                            (m) => m.id == task.modelId,
                          ),
                          onPause: () => _guard(() => manager.pause(task.modelId)),
                          onResume: () => _guard(
                            () => manager.resume(task.modelId),
                            success: 'Resuming download…',
                          ),
                          onCancel: () async {
                            final confirmed = await showConfirmDialog(
                              context,
                              title: 'Cancel download?',
                              message:
                                  'The partial file will be deleted. You can download this model again later.',
                              confirmLabel: 'Cancel download',
                              cancelLabel: 'Keep downloading',
                              destructive: true,
                            );
                            if (confirmed != true || !mounted) return;
                            await _guard(
                              () => manager.cancel(task.modelId),
                              success: 'Download cancelled.',
                            );
                          },
                          onDetails: () => context.push('/models/${task.modelId}'),
                          onClear: () => _guard(() => manager.cancel(task.modelId)),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _DownloadCard extends StatelessWidget {
  const _DownloadCard({
    required this.task,
    required this.model,
    required this.onPause,
    required this.onResume,
    required this.onCancel,
    required this.onDetails,
    required this.onClear,
  });

  final DownloadTask task;
  final ModelInfo? model;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onCancel;
  final VoidCallback onDetails;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final status = task.status;
    final (statusLabel, fg, bg) = downloadStatusVisual(status, colors);
    final isActive =
        status == DownloadStatus.queued ||
        status == DownloadStatus.downloading ||
        status == DownloadStatus.verifying;
    final progress = (task.progress * 100).clamp(0, 100).round();
    final name = model?.name ?? task.modelId;
    final family = model?.family ?? 'AI';
    final sizeLine =
        '${formatBytes(task.receivedBytes)} of ${formatBytes(task.totalBytes)}';
    final speedLine = status == DownloadStatus.downloading
        ? formatSpeedEta(task.speedBytesPerSec, task.etaSeconds)
        : '';

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ModelMonogram(family: family, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      model == null
                          ? 'Model no longer in the catalog'
                          : '${model!.quantization} · ${formatBytes(model!.downloadSizeBytes)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PillTag(
                label: statusLabel,
                dense: true,
                background: bg,
                foreground: fg,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (status != DownloadStatus.completed &&
              status != DownloadStatus.cancelled) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: status == DownloadStatus.verifying
                    ? null
                    : progress <= 0
                    ? null
                    : task.progress.clamp(0.0, 1.0).toDouble(),
                minHeight: 6,
                backgroundColor: colors.surfaceAlt,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  status == DownloadStatus.queued && task.receivedBytes == 0
                      ? 'Waiting for a download slot…'
                      : '$progress% · $sizeLine',
                  style: context.texts.labelMedium?.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (speedLine.isNotEmpty)
                  Text(
                    speedLine,
                    style: context.texts.labelSmall?.copyWith(
                      color: colors.inkSecondary,
                    ),
                  ),
              ],
            ),
          ],
          if (status == DownloadStatus.verifying) ...[
            const SizedBox(height: 6),
            Text(
              'Checking the SHA-256 hash of the downloaded file. This can take a moment for large models.',
              style: context.texts.labelSmall?.copyWith(
                color: colors.inkSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (task.error != null && task.error!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: status == DownloadStatus.paused
                    ? colors.warningSoft
                    : colors.dangerSoft,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      status == DownloadStatus.paused
                          ? Icons.info_outline_rounded
                          : Icons.error_outline_rounded,
                      size: 16,
                      color: status == DownloadStatus.paused
                          ? colors.warning
                          : colors.danger,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      task.error!,
                      style: context.texts.bodySmall?.copyWith(
                        color: colors.ink,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (isActive && status != DownloadStatus.verifying)
                OutlinedButton.icon(
                  onPressed: onPause,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.pause_rounded, size: 18),
                  label: const Text('Pause'),
                )
              else if (status == DownloadStatus.paused ||
                  status == DownloadStatus.failed)
                FilledButton.icon(
                  onPressed: onResume,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  icon: Icon(
                    status == DownloadStatus.failed
                        ? Icons.refresh_rounded
                        : Icons.play_arrow_rounded,
                    size: 18,
                  ),
                  label: Text(
                    status == DownloadStatus.failed ? 'Retry' : 'Resume',
                  ),
                )
              else if (status == DownloadStatus.completed)
                PillTag(
                  label: 'Installed and verified',
                  icon: Icons.verified_rounded,
                  background: colors.successSoft,
                  foreground: colors.success,
                )
              else
                Text(
                  status == DownloadStatus.cancelled
                      ? 'Cancelled'
                      : 'Queued',
                  style: context.texts.labelMedium,
                ),
              if (status == DownloadStatus.queued ||
                  status == DownloadStatus.verifying ||
                  status == DownloadStatus.cancelled) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: status == DownloadStatus.cancelled
                      ? onClear
                      : onCancel,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    foregroundColor: colors.danger,
                    side: BorderSide(
                      color: colors.danger.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    status == DownloadStatus.cancelled ? 'Remove' : 'Cancel',
                  ),
                ),
              ],
              const Spacer(),
              TextButton(
                onPressed: onDetails,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Details'),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, size: 18),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
