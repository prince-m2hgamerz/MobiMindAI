import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/chat_controller.dart';
import '../../application/draft_provider.dart';
import '../../application/model_management.dart';
import '../../application/providers.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/chat_models.dart';
import '../../domain/models/device_profile.dart';
import '../../domain/models/memory_estimator.dart';
import '../../domain/models/model_info.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/model_ui.dart';
import '../widgets/brand_mark.dart';
import '../widgets/common.dart';
import '../widgets/composer.dart';
import '../widgets/dialogs.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/model_widgets.dart';

/// Tab 1 — the New Chat hero: pick a local model, type a prompt, and start a
/// real on-device conversation.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _sending = false;
  ProviderSubscription<String>? _draftSub;
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  )..forward();
  late final Animation<double> _fadeIn = CurvedAnimation(
    parent: _entrance,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _slideUp = Tween<Offset>(
    begin: const Offset(0, 0.035),
    end: Offset.zero,
  ).animate(_fadeIn);

  @override
  void initState() {
    super.initState();
    // Prompts chosen in Discover land here.
    _draftSub = ref.listenManual<String>(draftPromptProvider, (_, next) {
      if (next.isEmpty) return;
      final text = ref.read(draftPromptProvider.notifier).consume();
      if (text.isNotEmpty) _applyDraft(text);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final draft = ref.read(draftPromptProvider.notifier).consume();
      if (draft.isNotEmpty) _applyDraft(draft);
    });
  }

  @override
  void dispose() {
    _draftSub?.close();
    _entrance.dispose();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _applyDraft(String text) {
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _focusNode.requestFocus();
  }

  Future<void> _send(String text) async {
    if (_sending) return;
    setState(() => _sending = true);
    final notifier = ref.read(chatProvider.notifier);
    final id = await notifier.createAndSend(text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (id != null) {
      _controller.clear();
      context.push('/chat/$id');
    } else {
      final error =
          ref.read(chatProvider).error ?? 'Could not start the chat.';
      notifier.clearError();
      showAppSnack(context, error, isError: true);
    }
  }

  Future<void> _openPicker() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _ModelPickerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    final settings = ref.watch(settingsProvider);
    final installed =
        ref.watch(installedModelsProvider).value ??
        const <InstalledModel>[];
    final catalog = ref.watch(catalogProvider);
    final device = ref.watch(deviceProfileProvider);
    final user = ref.watch(authUserProvider);
    final syncOn =
        settings.syncEnabled &&
        user != null &&
        settings.syncUid == user.uid;

    InstalledModel? active;
    if (installed.isNotEmpty) {
      active =
          installed.firstWhereOrNull((m) => m.id == settings.selectedModelId) ??
          installed.first;
    }
    final ModelInfo? activeInfo = active == null
        ? null
        : catalog.models.firstWhereOrNull((m) => m.id == active!.id);
    final activeFit = activeInfo == null
        ? null
        : MemoryEstimator.estimate(
            activeInfo,
            device,
            contextPreference: settings.contextLength,
          );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 780),
                  child: Padding(
                    padding: pagePadding(context, vertical: 6).copyWith(
                      bottom: AppSpacing.tabBarClearance,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              if (active != null)
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: _SelectedModelChip(
                                      installed: active,
                                      fit: activeFit,
                                      onTap: _openPicker,
                                    ),
                                  ),
                                )
                              else
                                const BrandWordmark(
                                  badgeSize: 32,
                                  fontSize: 20,
                                ),
                              if (active == null) const Spacer(),
                              const SizedBox(width: 12),
                              _AccountButton(user: user),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (active != null) ...[
                          const Spacer(flex: 2),
                          FadeTransition(
                            opacity: _fadeIn,
                            child: SlideTransition(
                              position: _slideUp,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Center(
                                    child: BrandMark(
                                      size: 48,
                                      markColor: colors.accent,
                                      sparkColor: colors.amber,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    _greetingTitle(user),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: texts.displayMedium?.copyWith(
                                      fontSize: 34,
                                      height: 1.14,
                                      letterSpacing: -0.9,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'What can I help you figure out today?',
                                    textAlign: TextAlign.center,
                                    style: texts.bodyMedium?.copyWith(
                                      color: colors.inkSecondary,
                                      fontSize: 15,
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 28),
                                  ChatComposer(
                                    controller: _controller,
                                    focusNode: _focusNode,
                                    hintText: 'Ask MobiMind anything…',
                                    minLines: 2,
                                    maxLines: 7,
                                    helperText: 'Private · On-device',
                                    onSend: _send,
                                  ),
                                  if (_sending) ...[
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Starting your chat…',
                                          style: texts.labelSmall,
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 18),
                                  _SuggestionChips(onPick: _applyDraft),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(flex: 3),
                          const SizedBox(height: 18),
                          _HomeFooter(syncOn: syncOn),
                        ] else ...[
                          const Spacer(flex: 1),
                          FadeTransition(
                            opacity: _fadeIn,
                            child: SlideTransition(
                              position: _slideUp,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Center(
                                    child: BrandMark(
                                      size: 50,
                                      markColor: colors.accent,
                                      sparkColor: colors.amber,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _greeting(),
                                    textAlign: TextAlign.center,
                                    style: texts.labelSmall?.copyWith(
                                      letterSpacing: 1.8,
                                      fontWeight: FontWeight.w600,
                                      color: colors.accentStrong,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Your own AI.\nRight on this phone.',
                                    textAlign: TextAlign.center,
                                    style: texts.displayMedium?.copyWith(
                                      fontSize: 34,
                                      height: 1.12,
                                      letterSpacing: -0.9,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Download one model, then chat anywhere — on a plane, '
                                    'on a hike, or with mobile data off.',
                                    textAlign: TextAlign.center,
                                    style: texts.bodyMedium?.copyWith(
                                      color: colors.inkSecondary,
                                      height: 1.5,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  _FirstModelCard(
                                    device: device,
                                    settings: settings,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(flex: 2),
                          const SizedBox(height: 16),
                          const _HomeFooter(syncOn: false),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 5) return 'GOOD NIGHT';
    if (hour < 12) return 'GOOD MORNING';
    if (hour < 17) return 'GOOD AFTERNOON';
    return 'GOOD EVENING';
  }

  static String _greetingTitle(AppUser? user) {
    final hour = DateTime.now().hour;
    final base = hour < 5
        ? 'Quiet night ahead'
        : hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    final raw = user?.displayName?.trim() ?? '';
    if (raw.isEmpty) return base;
    final first = raw.split(RegExp(r'\s+')).first;
    if (first.isEmpty || first.contains('@')) return base;
    return '$base, $first';
  }
}

class _AccountButton extends StatelessWidget {
  const _AccountButton({required this.user});

  final AppUser? user;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Tooltip(
      message: user == null ? 'Account' : 'Account · ${user!.bestName}',
      child: Semantics(
        button: true,
        label: 'Account',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => context.push('/account'),
          child: user == null
              ? GlassIconButton(
                  icon: Icons.person_outline_rounded,
                  tooltip: 'Account',
                  size: 40,
                  iconSize: 19,
                  iconColor: colors.inkSecondary,
                  onTap: () => context.push('/account'),
                )
              : DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: context.glassRimBright, width: 1.4),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: context.isDark ? 0.3 : 0.08,
                        ),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: UserAvatar(
                    initials: user!.initials,
                    photoUrl: user!.photoUrl,
                    size: 40,
                  ),
                ),
        ),
      ),
    );
  }
}

class _SelectedModelChip extends StatelessWidget {
  const _SelectedModelChip({
    required this.installed,
    required this.fit,
    required this.onTap,
  });

  final InstalledModel installed;
  final MemoryEstimate? fit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surfaceAlt,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: colors.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  installed.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.labelMedium?.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (installed.quantization.isNotEmpty) ...[
                const SizedBox(width: 5),
                Text(
                  plainQuantLabel(installed.quantization),
                  style: context.texts.labelSmall?.copyWith(
                    fontSize: 11,
                    color: colors.inkSecondary,
                  ),
                ),
              ],
              const SizedBox(width: 2),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: colors.inkSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuggestionChips extends StatelessWidget {
  const _SuggestionChips({required this.onPick});

  final ValueChanged<String> onPick;

  static const _items = [
    (
      icon: Icons.lightbulb_outline_rounded,
      label: 'Explain a concept',
      prompt:
          'Explain how neural networks learn, in simple terms a beginner can follow.',
    ),
    (
      icon: Icons.edit_outlined,
      label: 'Draft an email',
      prompt:
          'Draft a polite, concise email asking a client to move our meeting to next week.',
    ),
    (
      icon: Icons.code_rounded,
      label: 'Debug some code',
      prompt:
          'Help me debug a piece of code. I will paste it next and describe what I expected versus what happened.',
    ),
    (
      icon: Icons.schedule_rounded,
      label: 'Plan my week',
      prompt:
          'Help me plan a balanced week. Ask me three questions about my priorities first, then suggest a simple schedule.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final useGrid = constraints.maxWidth >= 320;
        if (!useGrid) {
          return Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in _items)
                GlassCard(
                  radius: AppRadius.pill,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  onTap: () => onPick(item.prompt),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.icon, size: 16, color: colors.accentStrong),
                      const SizedBox(width: 7),
                      Text(
                        item.label,
                        style: context.texts.labelMedium?.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        }

        Widget tile(({IconData icon, String label, String prompt}) item) {
          return GlassCard(
            radius: AppRadius.pill,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            onTap: () => onPick(item.prompt),
            child: Row(
              children: [
                Icon(item.icon, size: 17, color: colors.accentStrong),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelLarge?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: colors.ink,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
            Row(
              children: [
                Expanded(child: tile(_items[0])),
                const SizedBox(width: 10),
                Expanded(child: tile(_items[1])),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: tile(_items[2])),
                const SizedBox(width: 10),
                Expanded(child: tile(_items[3])),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _HomeFooter extends StatelessWidget {
  const _HomeFooter({required this.syncOn});

  final bool syncOn;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          syncOn ? Icons.cloud_done_rounded : Icons.lock_outline_rounded,
          size: 14,
          color: colors.inkTertiary,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            syncOn
                ? 'Conversations stay on this device and sync to your account.'
                : 'Conversations stay on this device. No account required.',
            textAlign: TextAlign.center,
            style: context.texts.labelSmall?.copyWith(
              color: colors.inkTertiary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shown on Home while no model is installed: recommends verified models that
/// fit this device and links straight to their details.
class _FirstModelCard extends ConsumerWidget {
  const _FirstModelCard({required this.device, required this.settings});

  final DeviceProfile device;
  final AppSettings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final catalog = ref.watch(catalogProvider);
    final ranked = catalog.models
        .map(
          (m) => (
            model: m,
            estimate: MemoryEstimator.estimate(
              m,
              device,
              contextPreference: settings.contextLength,
            ),
          ),
        )
        .toList();
    int rank(FitLevel fit) => switch (fit) {
      FitLevel.recommended => 0,
      FitLevel.possible => 1,
      FitLevel.notRecommended => 2,
    };
    ranked.sort((a, b) {
      final byFit = rank(a.estimate.fit).compareTo(rank(b.estimate.fit));
      if (byFit != 0) return byFit;
      final byQuality = modelQualityScore(b.model).compareTo(
        modelQualityScore(a.model),
      );
      if (byQuality != 0) return byQuality;
      return a.model.downloadSizeBytes.compareTo(b.model.downloadSizeBytes);
    });
    // Pick distinct base models so both recommendations offer a real choice.
    List<({ModelInfo model, MemoryEstimate estimate})> distinctTop(
      Iterable<({ModelInfo model, MemoryEstimate estimate})> source,
    ) {
      final seen = <String>{};
      final out = <({ModelInfo model, MemoryEstimate estimate})>[];
      for (final item in source) {
        if (seen.add(item.model.name)) {
          out.add(item);
          if (out.length == 2) break;
        }
      }
      return out;
    }

    final recommended = distinctTop(
      ranked.where((r) => r.estimate.fit == FitLevel.recommended),
    );
    final picks = recommended.isNotEmpty ? recommended : distinctTop(ranked);

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconTile(icon: Icons.auto_awesome_rounded, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Start with your first model',
                      style: context.texts.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'One download unlocks offline chat. These fit your device best:',
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < picks.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _PickRow(
              model: picks[i].model,
              estimate: picks[i].estimate,
              onTap: () => context.push('/models/${picks[i].model.id}'),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Estimated memory use only — not a guarantee of speed.',
                  style: context.texts.labelSmall?.copyWith(
                    color: colors.inkTertiary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/models'),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Browse all'),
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

class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.model,
    required this.estimate,
    required this.onTap,
  });

  final ModelInfo model;
  final MemoryEstimate estimate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surfaceAlt.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(AppRadius.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
          child: Row(
            children: [
              ModelMonogram(family: model.family, size: 40),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${plainQuantLabel(model.quantization)} · ${formatBytes(model.downloadSizeBytes)} · '
                      '${model.parameterLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    FitBadge(fit: estimate.fit),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: colors.inkTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet listing installed models with fit estimates and quick links.
class _ModelPickerSheet extends ConsumerWidget {
  const _ModelPickerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final settings = ref.watch(settingsProvider);
    final installed =
        ref.watch(installedModelsProvider).value ??
        const <InstalledModel>[];
    final catalog = ref.watch(catalogProvider);
    final device = ref.watch(deviceProfileProvider);
    final activeId =
        installed.firstWhereOrNull((m) => m.id == settings.selectedModelId)?.id ??
        (installed.isEmpty ? null : installed.first.id);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Choose a model', style: context.texts.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'The model loads on your next message. Your chat history stays intact.',
            style: context.texts.bodySmall,
          ),
          const SizedBox(height: 14),
          if (installed.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'No models installed yet.',
                style: context.texts.bodyMedium,
              ),
            )
          else
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final model in installed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _PickerRow(
                          installed: model,
                          selected: model.id == activeId,
                          info: catalog.models.firstWhereOrNull(
                            (m) => m.id == model.id,
                          ),
                          device: device,
                          settings: settings,
                          onTap: () async {
                            await ref
                                .read(modelManagementProvider)
                                .selectModel(model.id);
                            if (!context.mounted) return;
                            Navigator.of(context).pop();
                            showAppSnack(
                              context,
                              '${model.name} is now the active model.',
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.push('/installed');
                  },
                  child: const Text('Installed models'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    if (context.canPop()) context.pop();
                    context.go('/models');
                  },
                  child: const Text('Browse models'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Tap “Installed models” to remove a model and free up storage.',
              textAlign: TextAlign.center,
              style: context.texts.labelSmall?.copyWith(
                color: colors.inkTertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.installed,
    required this.selected,
    required this.info,
    required this.device,
    required this.settings,
    required this.onTap,
  });

  final InstalledModel installed;
  final bool selected;
  final ModelInfo? info;
  final DeviceProfile device;
  final AppSettings settings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fit = info == null
        ? null
        : MemoryEstimator.estimate(
            info!,
            device,
            contextPreference: settings.contextLength,
          ).fit;
    return Material(
      color: selected ? colors.accentSoft.withValues(alpha: 0.6) : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: selected ? colors.accent : colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ModelMonogram(family: installed.family, size: 40),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      installed.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${installed.quantization} · ${formatBytes(installed.sizeBytes)}'
                      '${fit == null ? '' : ' · ${fit.label}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 22,
                color: selected ? colors.accent : colors.borderStrong,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
