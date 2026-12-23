import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../application/model_management.dart';
import '../../application/providers.dart';
import '../../data/downloads/download_manager.dart';
import '../../domain/models/chat_models.dart';
import '../../domain/models/device_profile.dart';
import '../../domain/models/memory_estimator.dart';
import '../../domain/models/model_info.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/links.dart';
import '../utils/model_ui.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/model_widgets.dart';

/// Full details for one catalog model: fit estimate, specifications, license
/// and the download / use / delete controls.
class ModelDetailsScreen extends ConsumerStatefulWidget {
  const ModelDetailsScreen({super.key, required this.modelId});

  final String modelId;

  @override
  ConsumerState<ModelDetailsScreen> createState() => _ModelDetailsScreenState();
}

class _ModelDetailsScreenState extends ConsumerState<ModelDetailsScreen> {
  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/models');
    }
  }

  Future<void> _download(ModelInfo model) async {
    if (!model.isSafeCatalogUrl) {
      showAppSnack(
        context,
        'This model entry does not use an approved download host.',
        isError: true,
      );
      return;
    }
    try {
      await ref.read(environmentProvider).downloadManager.enqueue(model.id);
    } on DownloadException catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnack(
        context,
        'Could not start the download. Please try again.',
        isError: true,
      );
    }
  }

  Future<void> _resume(ModelInfo model) async {
    try {
      await ref.read(environmentProvider).downloadManager.resume(model.id);
    } on DownloadException catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, 'Could not resume the download.', isError: true);
    }
  }

  Future<void> _pause(ModelInfo model) async {
    await ref.read(environmentProvider).downloadManager.pause(model.id);
  }

  Future<void> _cancel(ModelInfo model) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Cancel download?',
      message:
          'The partial file for ${model.displayName} will be deleted. You can download it again later.',
      confirmLabel: 'Cancel download',
      cancelLabel: 'Keep downloading',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    await ref.read(environmentProvider).downloadManager.cancel(model.id);
    if (!mounted) return;
    showAppSnack(context, 'Download cancelled.');
  }

  Future<void> _delete(ModelInfo model, InstalledModel installed) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this model?',
      message:
          '${model.displayName} (${formatBytes(installed.sizeBytes)}) will be removed from this device. '
          'Chats that used it stay in your history, but you will need an installed model to continue them.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    final error = await ref
        .read(modelManagementProvider)
        .deleteInstalled(installed);
    if (!mounted) return;
    if (error != null) {
      showAppSnack(context, error, isError: true);
    } else {
      showAppSnack(context, 'Model deleted. Storage freed.');
    }
  }

  Future<void> _use(ModelInfo model, {required bool alreadyActive}) async {
    if (!alreadyActive) {
      await ref.read(modelManagementProvider).selectModel(model.id);
    }
    if (!mounted) return;
    context.go('/chat');
    showAppSnack(
      context,
      alreadyActive
          ? '${model.name} is your active model.'
          : '${model.name} is now your active model.',
    );
  }

  Future<void> _openUrl(String url) async {
    final ok = await openExternalUrl(url);
    if (!ok && mounted) {
      showAppSnack(context, 'Could not open this link.', isError: true);
    }
  }

  Future<void> _share(ModelInfo model) async {
    final text =
        '${model.displayName} — ${formatBytes(model.downloadSizeBytes)} GGUF model for MobiMind AI.\n'
        '${model.description}\n'
        'Source: ${model.repoUrl}\n'
        'License: ${model.licenseSummary}';
    try {
      await SharePlus.instance.share(
        ShareParams(text: text, subject: model.displayName),
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, 'Sharing is not available right now.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final catalog = ref.watch(catalogProvider);
    final model = catalog.models.firstWhereOrNull(
      (m) => m.id == widget.modelId,
    );

    if (model == null) {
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
          title: const Text('Model details'),
        ),
        body: LiquidGlassBackdrop(
          child: SafeArea(
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Model not found',
              message:
                  'This model is not part of the verified catalog in this version of MobiMind.',
              actionLabel: 'Browse models',
              onAction: () => context.go('/models'),
            ),
          ),
        ),
      );
    }

    final device = ref.watch(deviceProfileProvider);
    final settings = ref.watch(settingsProvider);
    final installed =
        ref.watch(installedModelsProvider).value ??
        const <InstalledModel>[];
    final tasks =
        ref.watch(downloadTasksProvider).value ?? const <DownloadTask>[];
    final installedModel = installed.firstWhereOrNull(
      (m) => m.id == model.id,
    );
    final task = tasks.firstWhereOrNull((t) => t.modelId == model.id);
    final estimate = MemoryEstimator.estimate(
      model,
      device,
      contextPreference: settings.contextLength,
    );
    final activeId =
        installed.firstWhereOrNull((m) => m.id == settings.selectedModelId)?.id ??
        installed.firstOrNull?.id;
    final isActive = installedModel != null && activeId == model.id;

    final advisory = modelAdvisory(model);

    return Scaffold(
      extendBody: true,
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
        title: const Text('Model details'),
        actions: [
          GlassIconButton(
            icon: Icons.ios_share_rounded,
            tooltip: 'Share model',
            size: 40,
            iconSize: 19,
            onTap: () => _share(model),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: LiquidGlassBackdrop(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.paddingOf(context).top + 68,
            20,
            128 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HeroCard(model: model),
                  if (advisory != null) ...[
                    const SizedBox(height: 14),
                    InfoBanner(
                      tone: model.quantization.toUpperCase() == 'Q2_K'
                          ? BannerTone.warning
                          : BannerTone.info,
                      icon: model.quantization.toUpperCase() == 'Q2_K'
                          ? Icons.warning_amber_rounded
                          : Icons.psychology_outlined,
                      message: advisory,
                    ),
                  ],
                  const SizedBox(height: 14),
                  _FitCard(
                    model: model,
                    device: device,
                    estimate: estimate,
                    autoContext: settings.contextLength == null,
                  ),
                  const SizedBox(height: 14),
                  _SpecsCard(model: model, onOpenUrl: _openUrl),
                  if (model.capabilities.isNotEmpty ||
                      model.languages.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _TagsCard(model: model),
                  ],
                  const SizedBox(height: 14),
                  _LicenseNotice(model: model, onOpenUrl: _openUrl),
                  if (task?.status == DownloadStatus.completed &&
                      installedModel == null) ...[
                    const SizedBox(height: 12),
                    const InfoBanner(
                      tone: BannerTone.info,
                      message:
                          'A previous download finished, but the model is not in your installed list. Tap download to fetch it again.',
                    ),
                  ],
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(
        context,
        model,
        installedModel,
        task,
        isActive,
        colors,
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    ModelInfo model,
    InstalledModel? installedModel,
    DownloadTask? task,
    bool isActive,
    AppColors colors,
  ) {
    final children = <Widget>[];

    if (installedModel != null) {
      children.add(
        Row(
          children: [
            OutlinedButton.icon(
              onPressed: () => _delete(model, installedModel),
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.danger,
                side: BorderSide(color: colors.danger.withValues(alpha: 0.4)),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
              label: const Text('Delete'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _use(model, alreadyActive: isActive),
                icon: Icon(
                  isActive
                      ? Icons.chat_bubble_outline_rounded
                      : Icons.auto_awesome_rounded,
                  size: 18,
                ),
                label: Text(isActive ? 'Open chat' : 'Use this model'),
              ),
            ),
          ],
        ),
      );
    } else {
      final status = task?.status;
      final isVerifying = status == DownloadStatus.verifying;
      final isActiveDownload =
          status == DownloadStatus.queued ||
          status == DownloadStatus.downloading ||
          isVerifying;
      final isPausedOrFailed =
          status == DownloadStatus.paused ||
          status == DownloadStatus.failed ||
          status == DownloadStatus.cancelled;

      if (isActiveDownload || isPausedOrFailed || task != null) {
        final progress = task?.progress ?? 0;
        final showBar =
            isActiveDownload ||
            (task != null && task.receivedBytes > 0);
        final (label, fg, bg) = downloadStatusVisual(
          status ?? DownloadStatus.paused,
          colors,
        );
        children.add(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: context.texts.labelMedium?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${(progress * 100).clamp(0, 100).round()}% · '
                      '${formatBytes(task?.receivedBytes ?? 0)} of ${formatBytes(task?.totalBytes ?? model.downloadSizeBytes)}'
                      '${task?.speedBytesPerSec != null && isActiveDownload ? ' · ${formatSpeedEta(task!.speedBytesPerSec, task.etaSeconds)}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall,
                    ),
                  ),
                ],
              ),
              if (showBar) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: isVerifying
                        ? null
                        : progress <= 0
                        ? null
                        : progress.clamp(0.0, 1.0).toDouble(),
                    minHeight: 6,
                    backgroundColor: colors.surfaceAlt,
                  ),
                ),
              ],
              if (task?.error != null && task!.status != DownloadStatus.downloading) ...[
                const SizedBox(height: 8),
                Text(
                  task.error!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.danger,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 10),
            ],
          ),
        );
      }

      if (task == null ||
          status == DownloadStatus.completed ||
          status == DownloadStatus.cancelled) {
        children.add(
          FilledButton.icon(
            onPressed: () => _download(model),
            icon: const Icon(Icons.download_rounded, size: 19),
            label: Text('Download · ${formatBytes(model.downloadSizeBytes)}'),
          ),
        );
      } else if (isActiveDownload) {
        children.add(
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isVerifying ? null : () => _pause(model),
                  icon: const Icon(Icons.pause_rounded, size: 19),
                  label: Text(isVerifying ? 'Verifying…' : 'Pause'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _cancel(model),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.danger,
                    side: BorderSide(
                      color: colors.danger.withValues(alpha: 0.4),
                    ),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Cancel'),
                ),
              ),
            ],
          ),
        );
      } else {
        children.add(
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _resume(model),
                  icon: Icon(
                    status == DownloadStatus.failed
                        ? Icons.refresh_rounded
                        : Icons.play_arrow_rounded,
                    size: 19,
                  ),
                  label: Text(
                    status == DownloadStatus.failed
                        ? 'Retry download'
                        : 'Resume download',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () => _cancel(model),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.danger,
                  side: BorderSide(color: colors.danger.withValues(alpha: 0.4)),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
      }
    }

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14,
        0,
        14,
        bottomInset > 0 ? bottomInset + 6 : 14,
      ),
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: GlassSurface(
            radius: 26,
            blur: 26,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            tintColor: context.isDark
                ? const Color(0xFF1A1A20).withValues(alpha: 0.78)
                : const Color(0xFFFFFFFF).withValues(alpha: 0.80),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.model});

  final ModelInfo model;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = familyColor(model.family, dark: context.isDark);
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ModelMonogram(family: model.family, size: 62, radius: 19),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.name,
                      style: context.texts.headlineSmall?.copyWith(
                        fontFamily: AppTheme.fontSerif,
                        fontSize: 23,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${model.developer} · ${model.parameterLabel} parameters',
                      style: context.texts.bodySmall?.copyWith(
                        color: colors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        PillTag(
                          label: plainQuantLabel(model.quantization),
                          dense: true,
                          background: accent.withValues(alpha: 0.13),
                          foreground: accent,
                        ),
                        PillTag(
                          label: model.category.label,
                          icon: categoryIcon(model.category),
                          dense: true,
                        ),
                        PillTag(
                          label: formatBytes(model.downloadSizeBytes),
                          icon: Icons.download_rounded,
                          dense: true,
                        ),
                        if (isThinkingFamily(model.family))
                          PillTag(
                            label: 'Reasoning',
                            icon: Icons.psychology_outlined,
                            dense: true,
                            background: colors.accentSoft,
                            foreground: colors.accentStrong,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            model.description,
            style: context.texts.bodyMedium?.copyWith(
              height: 1.6,
              color: colors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FitCard extends StatelessWidget {
  const _FitCard({
    required this.model,
    required this.device,
    required this.estimate,
    required this.autoContext,
  });

  final ModelInfo model;
  final DeviceProfile device;
  final MemoryEstimate estimate;
  final bool autoContext;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final supported = device.platformSupported && device.totalRamBytes > 0;
    final (fitFg, fitBg) = fitColors(estimate.fit, colors);
    final ratio = estimate.safeBudgetBytes > 0
        ? (estimate.requiredRamBytes / estimate.safeBudgetBytes)
              .clamp(0.0, 1.0)
              .toDouble()
        : 0.0;

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'On your device',
                  style: context.texts.titleLarge,
                ),
              ),
              if (supported) FitBadge(fit: estimate.fit, dense: false),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            supported
                ? 'Estimated for ${device.model} with ${formatBytes(device.availableRamBytes)} of ${formatBytes(device.totalRamBytes)} RAM currently available.'
                : 'This platform does not expose memory information, so MobiMind cannot estimate how the model will run here.',
            style: context.texts.bodySmall,
          ),
          if (supported) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: StatBlock(
                    label: 'Weights',
                    value: formatBytes(estimate.weightsBytes),
                  ),
                ),
                Expanded(
                  child: StatBlock(
                    label: 'KV cache · ${formatContext(estimate.contextTokens)} ctx',
                    value: formatBytes(estimate.kvCacheBytes),
                  ),
                ),
                Expanded(
                  child: StatBlock(
                    label: 'Compute overhead',
                    value: formatBytes(estimate.scratchBytes),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 7,
                color: fitFg,
                backgroundColor: fitBg,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Estimated peak ≈ ${formatBytes(estimate.requiredRamBytes)}',
                    style: context.texts.labelMedium?.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  'Safe budget ${formatBytes(estimate.safeBudgetBytes)}',
                  style: context.texts.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: fitBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    switch (estimate.fit) {
                      FitLevel.recommended => Icons.check_circle_outline_rounded,
                      FitLevel.possible => Icons.info_outline_rounded,
                      FitLevel.notRecommended => Icons.warning_amber_rounded,
                    },
                    size: 18,
                    color: fitFg,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      '${estimate.fit.label}: ${estimate.fit.description}',
                      style: context.texts.bodySmall?.copyWith(
                        color: colors.ink,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.tune_rounded, size: 15, color: colors.inkTertiary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Planned context: ${formatCount(estimate.contextTokens)} tokens '
                    '(${autoContext ? 'automatic' : 'capped in Settings'}; model supports ${formatContext(model.contextLength)}).',
                    style: context.texts.labelSmall?.copyWith(
                      color: colors.inkSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'This is an estimate, not a guarantee. Real memory use grows with conversation length '
            'and varies with other apps, thermal state and GPU drivers.',
            style: context.texts.labelSmall?.copyWith(
              color: colors.inkTertiary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecsCard extends StatefulWidget {
  const _SpecsCard({required this.model, required this.onOpenUrl});

  final ModelInfo model;
  final Future<void> Function(String url) onOpenUrl;

  @override
  State<_SpecsCard> createState() => _SpecsCardState();
}

class _SpecsCardState extends State<_SpecsCard> {
  bool _showAdvanced = false;

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final onOpenUrl = widget.onOpenUrl;
    final colors = context.colors;
    final params = model.parameters > 0
        ? '${model.parameterLabel} (${formatCount(model.parameters)})'
        : model.parameterLabel;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Overview & details', style: context.texts.titleLarge),
          const SizedBox(height: 8),
          DetailRow(
            label: 'Quality tier',
            value: plainQuantLabel(model.quantization),
          ),
          DetailRow(
            label: 'Download size',
            value: formatBytes(model.downloadSizeBytes),
          ),
          DetailRow(
            label: 'Memory window',
            value: '${formatContext(model.contextLength)} tokens',
          ),
          DetailRow(label: 'Family', value: model.family),
          DetailRow(label: 'License', value: model.licenseSummary),
          if (model.licenseUrl.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => onOpenUrl(model.licenseUrl),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text('Read the full license'),
                ),
              ),
            ),
          const Divider(height: 16),
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            onTap: () => setState(() => _showAdvanced = !_showAdvanced),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Advanced technical details',
                      style: context.texts.titleSmall,
                    ),
                  ),
                  Icon(
                    _showAdvanced
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: colors.inkSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (_showAdvanced) ...[
            const SizedBox(height: 6),
            DetailRow(label: 'Parameters', value: params),
            DetailRow(label: 'Quantization', value: model.quantization),
            DetailRow(
              label: 'Exact download bytes',
              value: '${formatCount(model.downloadSizeBytes)} bytes',
            ),
            DetailRow(label: 'Architecture', value: model.architecture),
            DetailRow(
              label: 'KV cache',
              value: '${formatBytes(model.kvBytesPerToken)} per token',
            ),
            DetailRow(label: 'Repository', value: model.repoId, monospace: true, selectable: true),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => onOpenUrl(model.repoUrl),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 15),
                label: const Text('View source on Hugging Face'),
              ),
            ),
            DetailRow(label: 'File', value: model.fileName, monospace: true, selectable: true),
            DetailRow(label: 'SHA-256', value: model.sha256, monospace: true, selectable: true),
            DetailRow(
              label: 'Catalog verified',
              value: model.verifiedAt.isEmpty ? 'At build time' : model.verifiedAt,
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'Downloads come only from huggingface.co over HTTPS and are checked against SHA-256 before the model is installed.',
            style: context.texts.labelSmall?.copyWith(
              color: colors.inkTertiary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _TagsCard extends StatelessWidget {
  const _TagsCard({required this.model});

  final ModelInfo model;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (model.capabilities.isNotEmpty) ...[
            Text('Capabilities', style: context.texts.titleLarge),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in model.capabilities)
                  PillTag(label: c, icon: Icons.auto_awesome_rounded, dense: false),
              ],
            ),
          ],
          if (model.capabilities.isNotEmpty && model.languages.isNotEmpty)
            const SizedBox(height: 16),
          if (model.languages.isNotEmpty) ...[
            Text('Languages', style: context.texts.titleLarge),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final l in model.languages)
                  PillTag(label: l, icon: Icons.translate_rounded, dense: false),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              languageGuidance(model),
              style: context.texts.bodySmall?.copyWith(height: 1.45),
            ),
          ],
        ],
      ),
    );
  }
}

class _LicenseNotice extends StatelessWidget {
  const _LicenseNotice({required this.model, required this.onOpenUrl});

  final ModelInfo model;
  final Future<void> Function(String url) onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceAlt.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.gavel_rounded,
              size: 18,
              color: colors.inkSecondary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Licensed by ${model.developer} under ${model.licenseName}. '
                  'MobiMind AI is not affiliated with or endorsed by the model’s developer. '
                  'Outputs come from a small on-device model and may be inaccurate — verify important information.',
                  style: context.texts.bodySmall?.copyWith(height: 1.5),
                ),
                if (model.licenseUrl.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: TextButton(
                      onPressed: () => onOpenUrl(model.licenseUrl),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: const Size(0, 36),
                      ),
                      child: const Text('License terms'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
