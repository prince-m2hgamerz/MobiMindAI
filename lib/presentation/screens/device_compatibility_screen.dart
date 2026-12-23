import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../domain/models/chat_models.dart';
import '../../domain/models/device_profile.dart';
import '../../domain/models/memory_estimator.dart';
import '../../domain/models/model_info.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/model_ui.dart';
import '../widgets/common.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/model_widgets.dart';

/// Explains what MobiMind knows about this device and lists which verified
/// models fit its memory budget. Everything here is an estimate.
class DeviceCompatibilityScreen extends ConsumerStatefulWidget {
  const DeviceCompatibilityScreen({super.key});

  @override
  ConsumerState<DeviceCompatibilityScreen> createState() =>
      _DeviceCompatibilityScreenState();
}

class _DeviceCompatibilityScreenState
    extends ConsumerState<DeviceCompatibilityScreen> {
  bool _refreshing = false;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/models');
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await ref.read(deviceProfileProvider.notifier).refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not refresh device information.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final device = ref.watch(deviceProfileProvider);
    final settings = ref.watch(settingsProvider);
    final catalog = ref.watch(catalogProvider);
    final installed =
        ref.watch(installedModelsProvider).value ?? const <InstalledModel>[];
    final installedIds = installed.map((m) => m.id).toSet();

    final supported = device.platformSupported && device.totalRamBytes > 0;
    final estimated = <({ModelInfo model, MemoryEstimate estimate})>[
      for (final m in catalog.models)
        (
          model: m,
          estimate: MemoryEstimator.estimate(
            m,
            device,
            contextPreference: settings.contextLength,
          ),
        ),
    ];

    final recommended =
        estimated
            .where((e) => e.estimate.fit == FitLevel.recommended)
            .toList()
          ..sort(
            (a, b) => b.model.parameters.compareTo(a.model.parameters),
          );
    final possible =
        estimated
            .where((e) => e.estimate.fit == FitLevel.possible)
            .toList()
          ..sort(
            (a, b) => b.model.parameters.compareTo(a.model.parameters),
          );
    final notRecommended =
        estimated
            .where((e) => e.estimate.fit == FitLevel.notRecommended)
            .toList()
          ..sort(
            (a, b) => b.model.parameters.compareTo(a.model.parameters),
          );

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
        title: const Text('Device compatibility'),
        actions: [
          _refreshing
              ? const Padding(
                  padding: EdgeInsets.only(right: 18),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                  ),
                )
              : GlassIconButton(
                  icon: Icons.refresh_rounded,
                  tooltip: 'Refresh device info',
                  size: 40,
                  iconSize: 20,
                  onTap: _refresh,
                ),
          const SizedBox(width: 12),
        ],
      ),
      body: LiquidGlassBackdrop(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                pagePadding(context).horizontal / 2,
                10,
                pagePadding(context).horizontal / 2,
                32,
              ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DeviceCard(
                      device: device,
                      lastMeasuredTps: settings.lastMeasuredTps,
                    ),
                    const SizedBox(height: 14),
                    if (device.isOverheating)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 14),
                        child: InfoBanner(
                          tone: BannerTone.warning,
                          icon: Icons.thermostat_rounded,
                          message:
                              'Android reports thermal throttling right now. MobiMind automatically '
                              'caps CPU threads at 2 and disables blur effects to help your phone cool down.',
                        ),
                      ),
                    if (!supported)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: InfoBanner(
                          tone: BannerTone.warning,
                          message:
                              'MobiMind could not read this device’s memory on this platform, so it '
                              'cannot estimate which models will run. On Android, try tapping refresh. '
                              'You can still browse the full catalog.',
                          actionLabel: 'Browse models',
                          onAction: () => context.go('/models'),
                        ),
                      )
                    else ...[
                      _BudgetCard(device: device),
                      const SizedBox(height: 20),
                      _FitSection(
                        title: 'Recommended for this device',
                        subtitle:
                            '${recommended.length} ${pluralize(recommended.length, 'model')} fits the comfortable memory budget.',
                        icon: Icons.check_circle_outline_rounded,
                        tone: colors.success,
                        emptyText:
                            'No catalog model fits the comfortable budget right now. Close other apps and refresh, or try a smaller model below.',
                        items: recommended,
                        installedIds: installedIds,
                      ),
                      const SizedBox(height: 20),
                      _FitSection(
                        title: 'May run',
                        subtitle:
                            '${possible.length} ${pluralize(possible.length, 'model')} fits only tightly. Expect slower replies and higher risk of the system closing the app.',
                        icon: Icons.info_outline_rounded,
                        tone: colors.warning,
                        emptyText: 'Nothing lands in the tight-fit range on this device.',
                        items: possible,
                        installedIds: installedIds,
                      ),
                      if (notRecommended.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _FitSection(
                          title: 'Not recommended',
                          subtitle:
                              '${notRecommended.length} ${pluralize(notRecommended.length, 'model')} exceeds this device’s memory budget and may crash or be killed by Android.',
                          icon: Icons.warning_amber_rounded,
                          tone: colors.danger,
                          emptyText: '',
                          items: notRecommended,
                          installedIds: installedIds,
                          collapsedByDefault: true,
                        ),
                      ],
                    ],
                    const SizedBox(height: 22),
                    const _MethodologyCard(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.device, this.lastMeasuredTps});

  final DeviceProfile device;
  final double? lastMeasuredTps;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final supported = device.platformSupported;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconTile(icon: Icons.phone_android_rounded, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      supported
                          ? '${device.manufacturer} ${device.model}'
                          : 'Device info unavailable',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      supported
                          ? '${device.androidVersionLabel} · ${device.ramTier.label} RAM tier · ${device.ramTier.description}'
                          : 'Memory details are read from Android only in this build.',
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (supported) ...[
            const SizedBox(height: 14),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatBlock(
                    label: 'Total RAM',
                    value: formatBytes(device.totalRamBytes),
                  ),
                ),
                Expanded(
                  child: StatBlock(
                    label: 'Available now',
                    value: formatBytes(device.availableRamBytes),
                  ),
                ),
                Expanded(
                  child: StatBlock(
                    label: 'Free storage',
                    value: formatBytes(device.freeStorageBytes),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            DetailRow(
              label: 'RAM tier',
              value: '${device.ramTier.label} — ${device.ramTier.description}',
            ),
            if (!device.is64BitArm)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InfoBanner(
                  tone: BannerTone.warning,
                  message:
                      'This device is not using 64-bit ARM (${device.abi}). '
                      'The arm64-v8a native library is the production target; x86_64 is included for emulators.',
                ),
              ),
            if (device.lowRamDevice)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InfoBanner(
                  tone: BannerTone.warning,
                  message:
                      'Android flags this as a low-RAM device. Start with an Ultra Lightweight model.',
                ),
              ),
            DetailRow(
              label: 'Processor',
              value:
                  '${device.cpuCores} ${pluralize(device.cpuCores, 'core')} · '
                  '${device.recommendedThreads} inference ${pluralize(device.recommendedThreads, 'thread')}',
            ),
            DetailRow(
              label: 'Chipset',
              value: device.socModel == 'Unknown' ? 'Not reported' : device.socModel,
            ),
            DetailRow(label: 'ABI', value: device.abiList.join(', ').isEmpty ? device.abi : device.abiList.join(', ')),
            DetailRow(label: 'Thermal status', value: device.thermalLabel),
            DetailRow(
              label: 'Measured speed',
              value: lastMeasuredTps != null
                  ? '${lastMeasuredTps!.toStringAsFixed(1)} tokens/sec (from your latest chat reply)'
                  : 'Not measured yet — updates after your first chat reply',
            ),
            if (device.glEsVersion != null && device.glEsVersion!.isNotEmpty)
              DetailRow(label: 'OpenGL ES', value: device.glEsVersion!),
          ],
        ],
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.device});

  final DeviceProfile device;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('How much RAM a model may use', style: context.texts.titleMedium),
          const SizedBox(height: 4),
          Text(
            'MobiMind estimates a safe budget from currently available and total RAM, '
            'so Android and other apps keep enough memory to stay responsive.',
            style: context.texts.bodySmall,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatBlock(
                  label: 'Safe budget (runs well)',
                  value: formatBytes(device.safeBudgetBytes),
                ),
              ),
              Expanded(
                child: StatBlock(
                  label: 'Tight limit (may run)',
                  value: formatBytes(device.tightBudgetBytes),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: device.totalRamBytes > 0
                  ? (device.safeBudgetBytes / device.totalRamBytes)
                        .clamp(0.0, 1.0)
                        .toDouble()
                  : 0,
              minHeight: 7,
              color: colors.success,
              backgroundColor: colors.surfaceAlt,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            device.totalRamBytes > 0
                ? 'Safe budget is ${((device.safeBudgetBytes / device.totalRamBytes) * 100).round()}% of total physical RAM.'
                : '',
            style: context.texts.labelSmall?.copyWith(
              color: colors.inkTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FitSection extends StatefulWidget {
  const _FitSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tone,
    required this.emptyText,
    required this.items,
    required this.installedIds,
    this.collapsedByDefault = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color tone;
  final String emptyText;
  final List<({ModelInfo model, MemoryEstimate estimate})> items;
  final Set<String> installedIds;
  final bool collapsedByDefault;

  @override
  State<_FitSection> createState() => _FitSectionState();
}

class _FitSectionState extends State<_FitSection> {
  late bool _expanded = !widget.collapsedByDefault;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(widget.icon, size: 19, color: widget.tone),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.title} (${widget.items.length})',
                        style: context.texts.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(widget.subtitle, style: context.texts.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 22,
                    color: colors.inkTertiary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (widget.items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              widget.emptyText,
              style: context.texts.bodySmall?.copyWith(
                color: colors.inkSecondary,
              ),
            ),
          )
        else if (_expanded)
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < widget.items.length; i++) ...[
                  _FitRow(
                    item: widget.items[i],
                    installed: widget.installedIds.contains(
                      widget.items[i].model.id,
                    ),
                    onTap: () => context.push(
                      '/models/${widget.items[i].model.id}',
                    ),
                  ),
                  if (i != widget.items.length - 1)
                    Divider(height: 1, indent: 66, color: colors.border),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _FitRow extends StatelessWidget {
  const _FitRow({
    required this.item,
    required this.installed,
    required this.onTap,
  });

  final ({ModelInfo model, MemoryEstimate estimate}) item;
  final bool installed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final model = item.model;
    final estimate = item.estimate;
    final (fg, _) = fitColors(estimate.fit, colors);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            ModelMonogram(family: model.family, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    model.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleSmall?.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${model.quantization} · ${formatBytes(model.downloadSizeBytes)} · '
                    '≈ ${formatBytes(estimate.requiredRamBytes)} RAM at ${formatContext(estimate.contextTokens)} ctx',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodySmall?.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            if (installed) ...[
              const SizedBox(width: 6),
              Icon(Icons.check_circle_rounded, size: 17, color: colors.success),
            ],
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  model.parameterLabel,
                  style: context.texts.labelSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: colors.inkTertiary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MethodologyCard extends StatelessWidget {
  const _MethodologyCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colors.surfaceAlt.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calculate_outlined,
                size: 18,
                color: colors.inkSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                'How the estimate works',
                style: context.texts.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            'Required memory = model file size (weights) + KV cache for the chosen context '
            'length + compute buffers (at least 64 MB or 12% of the weights).\n\n'
            '• Runs well — fits within the safe budget.\n'
            '• May run — fits only within a tighter ceiling; close other apps.\n'
            '• Not recommended — exceeds both budgets and may be killed by the system.\n\n'
            'These figures are estimates, not guarantees. Real memory use varies with '
            'conversation length, other apps, Android background limits, thermal throttling '
            'and model architecture. Inference in this build runs on the CPU only.',
            style: context.texts.bodySmall?.copyWith(
              color: colors.inkSecondary,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}
