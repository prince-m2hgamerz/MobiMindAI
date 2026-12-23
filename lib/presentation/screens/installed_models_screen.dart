import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/model_management.dart';
import '../../application/providers.dart';
import '../../domain/models/chat_models.dart';
import '../../domain/models/device_profile.dart';
import '../../domain/models/memory_estimator.dart';
import '../../domain/models/model_info.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/model_widgets.dart';

/// Models actually present on this device: choose the active one, inspect
/// details, or delete files to free storage.
class InstalledModelsScreen extends ConsumerStatefulWidget {
  const InstalledModelsScreen({super.key});

  @override
  ConsumerState<InstalledModelsScreen> createState() =>
      _InstalledModelsScreenState();
}

class _InstalledModelsScreenState extends ConsumerState<InstalledModelsScreen> {
  String? _busyId;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/models');
    }
  }

  Future<void> _select(InstalledModel model) async {
    try {
      await ref.read(modelManagementProvider).selectModel(model.id);
      if (!mounted) return;
      showAppSnack(context, '${model.name} is now the active model.');
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, 'Could not change the active model.', isError: true);
    }
  }

  Future<void> _delete(InstalledModel model) async {
    if (_busyId != null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this model?',
      message:
          '${model.displayName} (${formatBytes(model.sizeBytes)}) will be removed from this device '
          'and its file deleted. Conversations that used it stay in your history, but you will '
          'need another installed model to continue them.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busyId = model.id);
    final error = await ref
        .read(modelManagementProvider)
        .deleteInstalled(model);
    if (!mounted) return;
    setState(() => _busyId = null);
    if (error != null) {
      showAppSnack(context, error, isError: true);
    } else {
      showAppSnack(context, '${model.name} deleted. Storage freed.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final installedAsync = ref.watch(installedModelsProvider);
    final installed = installedAsync.value ?? const <InstalledModel>[];
    final settings = ref.watch(settingsProvider);
    final catalog = ref.watch(catalogProvider);
    final device = ref.watch(deviceProfileProvider);
    final engine = ref.read(environmentProvider).engine;

    final activeId = installed.any((m) => m.id == settings.selectedModelId)
        ? settings.selectedModelId
        : installed.firstOrNull?.id;
    final totalBytes = installed.fold<int>(0, (sum, m) => sum + m.sizeBytes);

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
        title: const Text('Installed models'),
        actions: [
          GlassIconButton(
            icon: Icons.download_rounded,
            tooltip: 'Downloads',
            size: 40,
            iconSize: 20,
            onTap: () => context.push('/downloads'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: LiquidGlassBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: installedAsync.isLoading && installed.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : installed.isEmpty
                  ? EmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: 'No models installed yet',
                      message:
                          'Download a verified GGUF model once and it stays on this device. '
                          'After that, MobiMind works with no internet connection.',
                      actionLabel: 'Browse models',
                      onAction: () => context.go('/models'),
                      secondaryActionLabel: 'Check device compatibility',
                      onSecondaryAction: () => context.push('/compatibility'),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                    children: [
                      _SummaryCard(
                        count: installed.length,
                        totalBytes: totalBytes,
                        device: device,
                        loadedModelId: engine.loaded?.modelId,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Text(
                            '${installed.length} ${pluralize(installed.length, 'model')} on this device',
                            style: context.texts.labelMedium?.copyWith(
                              color: colors.inkTertiary,
                            ),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => context.go('/models'),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Get more'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final model in installed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _InstalledCard(
                            model: model,
                            info: catalog.models.firstWhereOrNull(
                              (m) => m.id == model.id,
                            ),
                            device: device,
                            settingsContext: settings.contextLength,
                            isActive: model.id == activeId,
                            isBusy: _busyId == model.id,
                            onSelect: () => _select(model),
                            onDelete: () => _delete(model),
                            onDetails: () => context.push('/models/${model.id}'),
                          ),
                        ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 14,
                            color: colors.inkTertiary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Only one model is loaded into memory at a time. Switching models '
                              'unloads the previous one; your chat history is not affected.',
                              style: context.texts.labelSmall?.copyWith(
                                color: colors.inkTertiary,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.count,
    required this.totalBytes,
    required this.device,
    required this.loadedModelId,
  });

  final int count;
  final int totalBytes;
  final DeviceProfile device;
  final String? loadedModelId;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final showStorage =
        device.platformSupported && device.freeStorageBytes > 0;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconTile(icon: Icons.sd_storage_outlined, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$count ${pluralize(count, 'model')} · ${formatBytes(totalBytes)}',
                      style: context.texts.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      showStorage
                          ? '${formatBytes(device.freeStorageBytes)} free of ${formatBytes(device.totalStorageBytes)} on this device'
                          : 'Storage information is not available on this platform',
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (loadedModelId != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: colors.successSoft,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.memory_rounded,
                    size: 16,
                    color: colors.success,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'A model is loaded in memory and ready to chat.',
                      style: context.texts.bodySmall?.copyWith(
                        color: colors.ink,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InstalledCard extends StatelessWidget {
  const _InstalledCard({
    required this.model,
    required this.info,
    required this.device,
    required this.settingsContext,
    required this.isActive,
    required this.isBusy,
    required this.onSelect,
    required this.onDelete,
    required this.onDetails,
  });

  final InstalledModel model;
  final ModelInfo? info;
  final DeviceProfile device;
  final int? settingsContext;
  final bool isActive;
  final bool isBusy;
  final VoidCallback onSelect;
  final VoidCallback onDelete;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final estimate = info == null
        ? null
        : MemoryEstimator.estimate(
            info!,
            device,
            contextPreference: settingsContext,
          );

    return AppCard(
      padding: const EdgeInsets.all(14),
      borderColor: isActive ? colors.accent.withValues(alpha: 0.6) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ModelMonogram(family: model.family, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            model.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.titleMedium?.copyWith(
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (isActive) ...[
                          const SizedBox(width: 8),
                          PillTag(
                            label: 'Active',
                            icon: Icons.check_circle_rounded,
                            dense: true,
                            background: colors.accentSoft,
                            foreground: colors.accentStrong,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${model.family} · ${model.quantization} · ${formatBytes(model.sizeBytes)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (estimate != null) FitBadge(fit: estimate.fit),
              PillTag(
                label: '${formatContext(model.contextLength)} context',
                icon: Icons.notes_rounded,
                dense: true,
                background: Colors.transparent,
                borderColor: colors.border,
                foreground: colors.inkSecondary,
              ),
              if (estimate != null)
                PillTag(
                  label: '≈ ${formatBytes(estimate.requiredRamBytes)} RAM',
                  icon: Icons.memory_rounded,
                  dense: true,
                  background: Colors.transparent,
                  borderColor: colors.border,
                  foreground: colors.inkSecondary,
                ),
              PillTag(
                label: 'Verified',
                icon: Icons.verified_rounded,
                dense: true,
                background: colors.successSoft,
                foreground: colors.success,
              ),
            ],
          ),
          if (estimate != null) ...[
            const SizedBox(height: 8),
            Text(
              'Estimated at ${formatContext(estimate.contextTokens)} context tokens on this device. '
              'Installed ${formatDate(model.installedAt)}.',
              style: context.texts.labelSmall?.copyWith(
                color: colors.inkTertiary,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (info != null)
                TextButton.icon(
                  onPressed: onDetails,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: const Icon(Icons.article_outlined, size: 17),
                  label: const Text('Details'),
                ),
              const Spacer(),
              if (!isActive)
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onSelect,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    textStyle: TextStyle(
                      fontFamily: AppTheme.fontSans,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                  label: const Text('Use this model'),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.offline_bolt_rounded,
                        size: 16,
                        color: colors.success,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Ready for new chats',
                        style: context.texts.labelSmall?.copyWith(
                          color: colors.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Delete ${model.name}',
                onPressed: isBusy ? null : onDelete,
                icon: isBusy
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: colors.danger,
                        ),
                      )
                    : Icon(Icons.delete_outline_rounded, color: colors.danger),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
