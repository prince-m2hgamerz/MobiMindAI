import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../data/downloads/download_manager.dart';
import '../../domain/models/chat_models.dart';
import '../../domain/models/device_profile.dart';
import '../../domain/models/memory_estimator.dart';
import '../../domain/models/model_info.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/model_ui.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/filter_pill.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/model_widgets.dart';

enum _SortMode {
  bestFit('Best fit'),
  smallest('Smallest first'),
  alphabetical('A – Z');

  const _SortMode(this.label);
  final String label;
}

/// Tab 3 — the verified catalog of GGUF models with device-fit estimates,
/// search, filters and one-tap downloads.
class ModelDiscoveryScreen extends ConsumerStatefulWidget {
  const ModelDiscoveryScreen({super.key});

  @override
  ConsumerState<ModelDiscoveryScreen> createState() =>
      _ModelDiscoveryScreenState();
}

class _ModelDiscoveryScreenState extends ConsumerState<ModelDiscoveryScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  ModelCategory? _category;
  bool _compatibleOnly = false;
  _SortMode _sort = _SortMode.bestFit;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _download(ModelInfo model) async {
    try {
      await ref.read(environmentProvider).downloadManager.enqueue(model.id);
      if (!mounted) return;
      showAppSnack(
        context,
        'Downloading ${model.name}. Follow progress in Downloads.',
      );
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
      if (!mounted) return;
      showAppSnack(context, 'Resuming ${model.name}.');
    } on DownloadException catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnack(
        context,
        'Could not resume the download. Open Downloads for details.',
        isError: true,
      );
    }
  }

  int _rank(FitLevel fit) => switch (fit) {
    FitLevel.recommended => 0,
    FitLevel.possible => 1,
    FitLevel.notRecommended => 2,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final catalog = ref.watch(catalogProvider);
    final device = ref.watch(deviceProfileProvider);
    final settings = ref.watch(settingsProvider);
    final installed =
        ref.watch(installedModelsProvider).value ?? const <InstalledModel>[];
    final tasks = ref.watch(downloadTasksProvider).value ?? const <DownloadTask>[];
    final installedIds = installed.map((m) => m.id).toSet();
    final taskById = {for (final t in tasks) t.modelId: t};
    final activeDownloads = tasks
        .where((t) => t.status == DownloadStatus.queued || t.status == DownloadStatus.downloading || t.status == DownloadStatus.verifying)
        .length;

    final estimates = <String, MemoryEstimate>{
      for (final m in catalog.models)
        m.id: MemoryEstimator.estimate(
          m,
          device,
          contextPreference: settings.contextLength,
        ),
    };
    var recommendedCount = 0;
    var possibleCount = 0;
    var notRecommendedCount = 0;
    for (final e in estimates.values) {
      switch (e.fit) {
        case FitLevel.recommended:
          recommendedCount++;
        case FitLevel.possible:
          possibleCount++;
        case FitLevel.notRecommended:
          notRecommendedCount++;
      }
    }

    final query = _query.trim().toLowerCase();
    final filtered = catalog.models.where((m) {
      if (_category != null && m.category != _category) return false;
      if (_compatibleOnly) {
        final fit = estimates[m.id]!.fit;
        if (fit == FitLevel.notRecommended) return false;
      }
      if (query.isEmpty) return true;
      return m.name.toLowerCase().contains(query) ||
          m.family.toLowerCase().contains(query) ||
          m.developer.toLowerCase().contains(query) ||
          m.quantization.toLowerCase().contains(query) ||
          plainQuantLabel(m.quantization).toLowerCase().contains(query) ||
          m.languages.any((l) => l.toLowerCase().contains(query)) ||
          (query.contains('hindi') && supportsMultilingualWell(m)) ||
          m.capabilities.any((c) => c.toLowerCase().contains(query));
    }).toList();

    // Group quantizations under one card per base model.
    final groupedMap = <String, List<ModelInfo>>{};
    for (final m in filtered) {
      groupedMap.putIfAbsent(m.name, () => []).add(m);
    }
    final groups = groupedMap.values.toList();
    FitLevel bestFitIn(List<ModelInfo> list) {
      var best = FitLevel.notRecommended;
      for (final m in list) {
        final f = estimates[m.id]!.fit;
        if (_rank(f) < _rank(best)) best = f;
      }
      return best;
    }

    groups.sort((a, b) {
      final repA = defaultVariantFor(a);
      final repB = defaultVariantFor(b);
      switch (_sort) {
        case _SortMode.bestFit:
          final byFit = _rank(bestFitIn(a)).compareTo(_rank(bestFitIn(b)));
          if (byFit != 0) return byFit;
          final byQuality = modelQualityScore(repB).compareTo(
            modelQualityScore(repA),
          );
          if (byQuality != 0) return byQuality;
          return repA.downloadSizeBytes.compareTo(repB.downloadSizeBytes);
        case _SortMode.smallest:
          final minA = a.map((m) => m.downloadSizeBytes).reduce((x, y) => x < y ? x : y);
          final minB = b.map((m) => m.downloadSizeBytes).reduce((x, y) => x < y ? x : y);
          return minA.compareTo(minB);
        case _SortMode.alphabetical:
          return repA.name.toLowerCase().compareTo(repB.name.toLowerCase());
      }
    });

    final hasFilters =
        query.isNotEmpty || _category != null || _compatibleOnly;

    final pad = pagePadding(context);
    final sidePad = pad.horizontal / 2;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            await ref.read(deviceProfileProvider.notifier).refresh();
          },
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(sidePad, 18, sidePad, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'AI Models',
                                      style: context.texts.displaySmall
                                          ?.copyWith(fontSize: 30),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      'Verified GGUF models. Download once, then run offline.',
                                      style: context.texts.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              GlassIconButton(
                                icon: Icons.inventory_2_outlined,
                                tooltip: 'Installed models',
                                size: 42,
                                iconSize: 20,
                                badge: installed.length,
                                badgeColor: colors.success,
                                onTap: () => context.push('/installed'),
                              ),
                              const SizedBox(width: 8),
                              GlassIconButton(
                                icon: Icons.download_rounded,
                                tooltip: 'Downloads',
                                size: 42,
                                iconSize: 20,
                                badge: activeDownloads,
                                badgeColor: colors.accent,
                                onTap: () => context.push('/downloads'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _DeviceStrip(
                            device: device,
                            recommended: recommendedCount,
                            possible: possibleCount,
                            notRecommended: notRecommendedCount,
                            onTap: () => context.push('/compatibility'),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _search,
                            onChanged: (value) =>
                                setState(() => _query = value),
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: context.glassFillStrong,
                              hintText: 'Search models, families or skills',
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 20,
                              ),
                              suffixIcon: _query.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Clear search',
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                      ),
                                      onPressed: () {
                                        _search.clear();
                                        setState(() => _query = '');
                                      },
                                    ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                borderSide: BorderSide(
                                  color: context.glassRimBright,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                borderSide: BorderSide(
                                  color: context.glassRimBright,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                borderSide: BorderSide(
                                  color: colors.accent,
                                  width: 1.4,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            clipBehavior: Clip.none,
                            child: Row(
                              children: [
                                FilterPill(
                                  label: 'All',
                                  selected: _category == null,
                                  onTap: () => setState(() => _category = null),
                                ),
                                for (final category
                                    in ModelCategory.values) ...[
                                  const SizedBox(width: 8),
                                  FilterPill(
                                    label: category.label,
                                    icon: categoryIcon(category),
                                    selected: _category == category,
                                    onTap: () => setState(
                                      () => _category = _category == category
                                          ? null
                                          : category,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              FilterPill(
                                label: 'Runs on my device',
                                icon: Icons.phone_android_rounded,
                                selected: _compatibleOnly,
                                onTap: () => setState(
                                  () => _compatibleOnly = !_compatibleOnly,
                                ),
                              ),
                              const Spacer(),
                              PopupMenuButton<_SortMode>(
                                tooltip: 'Sort models',
                                initialValue: _sort,
                                onSelected: (mode) =>
                                    setState(() => _sort = mode),
                                itemBuilder: (context) => [
                                  for (final mode in _SortMode.values)
                                    PopupMenuItem(
                                      value: mode,
                                      child: Row(
                                        children: [
                                          Icon(
                                            mode == _sort
                                                ? Icons.check_rounded
                                                : Icons.sort_rounded,
                                            size: 17,
                                            color: mode == _sort
                                                ? colors.accent
                                                : colors.inkSecondary,
                                          ),
                                          const SizedBox(width: 10),
                                          Text(mode.label),
                                        ],
                                      ),
                                    ),
                                ],
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.sort_rounded,
                                        size: 16,
                                        color: colors.inkSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _sort.label,
                                        style: context.texts.labelMedium
                                            ?.copyWith(color: colors.ink),
                                      ),
                                      Icon(
                                        Icons.expand_more_rounded,
                                        size: 18,
                                        color: colors.inkSecondary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                '${groups.length} ${pluralize(groups.length, 'model')}',
                                style: context.texts.labelSmall?.copyWith(
                                  color: colors.inkTertiary,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              if (_category != null) ...[
                                const SizedBox(width: 8),
                                Text(
                                  '· ${_category!.label} (${_category!.parameterRange})',
                                  style: context.texts.labelSmall?.copyWith(
                                    color: colors.inkTertiary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                  if (groups.isEmpty)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(sidePad, 12, sidePad, 0),
                      sliver: SliverToBoxAdapter(
                        child: EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'No models match',
                          message: query.isNotEmpty
                              ? 'Nothing in the verified catalog matches “${_query.trim()}”. Try a family name like “Qwen” or “Llama”.'
                              : 'No models match the current filters. Clear them to see the full catalog.',
                          compact: true,
                          actionLabel: hasFilters ? 'Clear filters' : null,
                          onAction: hasFilters
                              ? () {
                                  _search.clear();
                                  setState(() {
                                    _query = '';
                                    _category = null;
                                    _compatibleOnly = false;
                                  });
                                }
                              : null,
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: sidePad),
                      sliver: SliverList.builder(
                        itemCount: groups.length,
                        addRepaintBoundaries: true,
                        itemBuilder: (context, index) {
                          final variants = groups[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ModelGroupCard(
                              key: ValueKey(variants.first.name),
                              variants: variants,
                              estimates: estimates,
                              installedIds: installedIds,
                              taskById: taskById,
                              onOpenDetails: (m) => context.push('/models/${m.id}'),
                              onDownload: _download,
                              onResume: _resume,
                            ),
                          );
                        },
                      ),
                    ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      sidePad,
                      4,
                      sidePad,
                      AppSpacing.tabBarClearance,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.verified_outlined,
                            size: 14,
                            color: colors.inkTertiary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Catalog verified ${catalog.generatedAt.isEmpty ? 'at build time' : 'on ${catalog.generatedAt}'} · '
                              'Downloads from huggingface.co only',
                              textAlign: TextAlign.center,
                              style: context.texts.labelSmall?.copyWith(
                                color: colors.inkTertiary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _DeviceStrip extends StatelessWidget {
  const _DeviceStrip({
    required this.device,
    required this.recommended,
    required this.possible,
    required this.notRecommended,
    required this.onTap,
  });

  final DeviceProfile device;
  final int recommended;
  final int possible;
  final int notRecommended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final supported = device.platformSupported && device.totalRamBytes > 0;
    final summary = supported
        ? '${device.model} · ${formatBytes(device.totalRamBytes)} RAM · '
              '${formatBytes(device.freeStorageBytes)} free'
        : 'Device memory could not be read on this platform';
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
      semanticLabel: 'Device compatibility. $summary',
      child: Row(
        children: [
          IconTile(
            icon: supported ? Icons.phone_android_rounded : Icons.help_outline_rounded,
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  supported ? 'Recommended for your device' : 'Device check',
                  style: context.texts.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.bodySmall,
                ),
                if (supported) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      PillTag(
                        label: '$recommended run well',
                        dense: true,
                        background: colors.successSoft,
                        foreground: colors.success,
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      PillTag(
                        label: '$possible may run',
                        dense: true,
                        background: colors.warningSoft,
                        foreground: colors.warning,
                        icon: Icons.info_outline_rounded,
                      ),
                      if (notRecommended > 0)
                        PillTag(
                          label: '$notRecommended too heavy',
                          dense: true,
                          background: colors.dangerSoft,
                          foreground: colors.danger,
                          icon: Icons.warning_amber_rounded,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            size: 22,
            color: colors.inkTertiary,
          ),
        ],
      ),
    );
  }
}
