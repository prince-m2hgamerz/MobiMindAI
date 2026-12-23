import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/models/chat_models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/filter_pill.dart';
import '../widgets/liquid_glass.dart';

/// Tab 5 — app preferences: appearance, generation parameters, system prompt,
/// shortcuts to models/storage, account and legal pages.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _editSystemPrompt(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    final result = await showTextInputDialog(
      context,
      title: 'System prompt',
      message:
          'Sent to the model at the start of every new chat to set its tone and behavior. '
          'It is saved on this device only.',
      initialValue: settings.systemPrompt,
      label: 'Instructions for the model',
      confirmLabel: 'Save',
      maxLines: 5,
      allowEmpty: true,
      helperText: 'Leave empty to restore the default prompt.',
    );
    if (result == null) return;
    await ref.read(settingsProvider.notifier).setSystemPrompt(result);
    if (!context.mounted) return;
    showAppSnack(
      context,
      result.trim().isEmpty
          ? 'System prompt reset to the default.'
          : 'System prompt saved.',
    );
  }

  Future<void> _openGenerationSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _GenerationSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final settings = ref.watch(settingsProvider);
    final user = ref.watch(authUserProvider);
    final env = ref.watch(environmentProvider);
    final installed =
        ref.watch(installedModelsProvider).value ?? const <InstalledModel>[];
    final tasks =
        ref.watch(downloadTasksProvider).value ?? const <DownloadTask>[];
    final activeDownloads = tasks.where((t) => t.status.isActive).length;
    final installedBytes = installed.fold<int>(0, (s, m) => s + m.sizeBytes);
    final syncOn =
        settings.syncEnabled && user != null && settings.syncUid == user.uid;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.tabBarClearance),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Padding(
                padding: pagePadding(context, vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Settings',
                            style: context.texts.displaySmall?.copyWith(
                              fontSize: 34,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Settings stay on this device. Chats stay local unless you turn on cloud backup.',
                            style: context.texts.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Profile summary card (Apple/ChatGPT Settings rhythm)
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: _SettingsRow(
                        icon: user == null
                            ? Icons.person_outline_rounded
                            : Icons.account_circle_outlined,
                        title: user == null ? 'Offline guest' : user.bestName,
                        subtitle: user == null
                            ? 'Optional account · tap to sign in and back up chats'
                            : '${user.email ?? user.providerLabel} · '
                                  'Cloud backup ${syncOn ? 'on' : 'off'}',
                        onTap: () => context.push('/account'),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // -----------------------------------------------------
                    // Appearance
                    // -----------------------------------------------------
                    const SectionTitle(
                      title: 'Appearance',
                      eyebrow: true,
                      padding: EdgeInsets.only(left: 4),
                    ),
                    const SizedBox(height: 8),
                    AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const IconTile(
                                icon: Icons.palette_outlined,
                                size: 38,
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Theme',
                                      style: context.texts.titleSmall,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Liquid glass by day, obsidian by night.',
                                      style: context.texts.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          GlassSegmentedControl<AppThemePreference>(
                            values: AppThemePreference.values,
                            selected: settings.theme,
                            iconBuilder: (pref) => switch (pref) {
                              AppThemePreference.system =>
                                Icons.brightness_auto_rounded,
                              AppThemePreference.light =>
                                Icons.light_mode_outlined,
                              AppThemePreference.dark =>
                                Icons.dark_mode_outlined,
                            },
                            labelBuilder: (pref) => pref.label,
                            onChanged: (pref) => ref
                                .read(settingsProvider.notifier)
                                .setTheme(pref),
                          ),
                          const SizedBox(height: 12),
                          Divider(height: 1, color: colors.border),
                          Material(
                            type: MaterialType.transparency,
                            child: SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              value: settings.reduceTransparency,
                              activeThumbColor: colors.accent,
                              title: Text(
                                'Reduce transparency',
                                style: context.texts.titleSmall,
                              ),
                              subtitle: Text(
                                'Disable blur effects for clearer contrast and cooler performance.',
                                style: context.texts.bodySmall,
                              ),
                              onChanged: (value) => ref
                                  .read(settingsProvider.notifier)
                                  .setReduceTransparency(value),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // -----------------------------------------------------
                    // Generation
                    // -----------------------------------------------------
                    const SectionTitle(
                      title: 'Generation',
                      eyebrow: true,
                      padding: EdgeInsets.only(left: 4),
                    ),
                    const SizedBox(height: 8),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _SettingsRow(
                            icon: Icons.tune_rounded,
                            title: 'Answer style & length',
                            subtitle: _friendlyGenerationSummary(settings),
                            onTap: () => _openGenerationSheet(context),
                          ),
                          Divider(height: 1, indent: 62, color: colors.border),
                          _SettingsRow(
                            icon: Icons.notes_rounded,
                            title: 'System prompt',
                            subtitle: settings.systemPrompt,
                            maxSubtitleLines: 2,
                            onTap: () => _editSystemPrompt(context, ref),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // -----------------------------------------------------
                    // Models & storage
                    // -----------------------------------------------------
                    const SectionTitle(
                      title: 'Models & storage',
                      eyebrow: true,
                      padding: EdgeInsets.only(left: 4),
                    ),
                    const SizedBox(height: 8),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _SettingsRow(
                            icon: Icons.inventory_2_outlined,
                            title: 'Installed models',
                            subtitle: installed.isEmpty
                                ? 'None installed yet'
                                : '${installed.length} ${pluralize(installed.length, 'model')} · ${formatBytes(installedBytes)}',
                            trailing: installed.isEmpty
                                ? null
                                : Icon(
                                    Icons.chevron_right_rounded,
                                    color: colors.inkTertiary,
                                  ),
                            onTap: () => context.push('/installed'),
                          ),
                          Divider(height: 1, indent: 62, color: colors.border),
                          _SettingsRow(
                            icon: Icons.download_rounded,
                            title: 'Downloads',
                            subtitle: activeDownloads > 0
                                ? '$activeDownloads ${pluralize(activeDownloads, 'download')} in progress'
                                : 'Download queue and history',
                            trailing: activeDownloads > 0
                                ? PillTag(
                                    label: '$activeDownloads active',
                                    dense: true,
                                    background: colors.accentSoft,
                                    foreground: colors.accentStrong,
                                  )
                                : Icon(
                                    Icons.chevron_right_rounded,
                                    color: colors.inkTertiary,
                                  ),
                            onTap: () => context.push('/downloads'),
                          ),
                          Divider(height: 1, indent: 62, color: colors.border),
                          _SettingsRow(
                            icon: Icons.phone_android_rounded,
                            title: 'Device compatibility',
                            subtitle: 'RAM tier, memory budget and model fit estimates',
                            onTap: () => context.push('/compatibility'),
                          ),
                          Divider(height: 1, indent: 62, color: colors.border),
                          Padding(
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
                                  'Download on Wi-Fi only',
                                  style: context.texts.titleSmall,
                                ),
                                subtitle: Text(
                                  'Protect mobile data when fetching large model files.',
                                  style: context.texts.bodySmall,
                                ),
                                onChanged: (value) => ref
                                    .read(settingsProvider.notifier)
                                    .setWifiOnlyDownloads(value),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // -----------------------------------------------------
                    // Privacy & about
                    // -----------------------------------------------------
                    const SectionTitle(
                      title: 'Privacy & about',
                      eyebrow: true,
                      padding: EdgeInsets.only(left: 4),
                    ),
                    const SizedBox(height: 8),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _SettingsRow(
                            icon: Icons.privacy_tip_outlined,
                            title: 'Privacy policy',
                            subtitle: 'What stays on your device and what syncs',
                            onTap: () => context.push('/privacy'),
                          ),
                          Divider(height: 1, indent: 62, color: colors.border),
                          _SettingsRow(
                            icon: Icons.info_outline_rounded,
                            title: 'About MobiMind AI',
                            subtitle: 'Version ${env.versionLabel} · licenses & limitations',
                            onTap: () => context.push('/about'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 13,
                          color: colors.inkTertiary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            syncOn
                                ? 'No analytics · No ads · Cloud backup active'
                                : 'No analytics · No ads · Chats stay on this device',
                            textAlign: TextAlign.center,
                            style: context.texts.labelSmall?.copyWith(
                              color: colors.inkTertiary,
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
      ),
    );
  }

  static String _friendlyGenerationSummary(AppSettings s) {
    final style = s.temperature <= 0.45
        ? 'Focused'
        : s.temperature >= 0.95
        ? 'Creative'
        : 'Balanced';
    final length = s.maxTokens <= 300
        ? 'Short answers'
        : s.maxTokens >= 850
        ? 'Detailed answers'
        : 'Medium answers';
    final mem = s.contextLength == null || s.contextLength! <= 0
        ? 'Auto memory'
        : '${formatContext(s.contextLength!)} memory';
    return '$style · $length · $mem';
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.maxSubtitleLines = 1,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final int maxSubtitleLines;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
        child: Row(
          children: [
            IconTile(icon: icon, size: 38),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.texts.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: maxSubtitleLines,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            trailing ??
                Icon(
                  Icons.chevron_right_rounded,
                  size: 21,
                  color: colors.inkTertiary,
                ),
          ],
        ),
      ),
    );
  }
}

/// Staged editor for sampling parameters, seed and context cap. Values are
/// applied only when the user taps Save.
class _GenerationSheet extends ConsumerStatefulWidget {
  const _GenerationSheet();

  @override
  ConsumerState<_GenerationSheet> createState() => _GenerationSheetState();
}

class _GenerationSheetState extends ConsumerState<_GenerationSheet> {
  late double _temperature;
  late double _topP;
  late int _topK;
  late double _minP;
  late double _repeatPenalty;
  late int _repeatLastN;
  late int _maxTokens;
  int? _contextLength;
  late final TextEditingController _seedController;
  String? _seedError;
  bool _showAdvanced = false;

  static const List<int?> _contextOptions = [
    null,
    512,
    1024,
    2048,
    4096,
    8192,
  ];

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    _temperature = s.temperature;
    _topP = s.topP;
    _topK = s.topK;
    _minP = s.minP;
    _repeatPenalty = s.repeatPenalty;
    _repeatLastN = s.repeatLastN;
    _maxTokens = s.maxTokens;
    _contextLength = s.contextLength;
    _seedController = TextEditingController(text: '${s.seed}');
  }

  @override
  void dispose() {
    _seedController.dispose();
    super.dispose();
  }

  void _reset() {
    const d = GenerationParams();
    setState(() {
      _temperature = d.temperature;
      _topP = d.topP;
      _topK = d.topK;
      _minP = d.minP;
      _repeatPenalty = d.repeatPenalty;
      _repeatLastN = d.repeatLastN;
      _maxTokens = d.maxTokens;
      _contextLength = null;
      _seedError = null;
      _seedController.text = '${d.seed}';
    });
  }

  Future<void> _save() async {
    final rawSeed = _seedController.text.trim();
    final seed = rawSeed.isEmpty ? -1 : int.tryParse(rawSeed);
    if (seed == null || seed < -1) {
      setState(() {
        _seedError = 'Enter -1 for a random seed, or a whole number from 0 up.';
      });
      return;
    }
    setState(() => _seedError = null);
    await ref
        .read(settingsProvider.notifier)
        .setGenerationParams(
          temperature: _temperature,
          topP: _topP,
          topK: _topK,
          minP: _minP,
          repeatPenalty: _repeatPenalty,
          repeatLastN: _repeatLastN,
          maxTokens: _maxTokens,
          seed: seed,
          contextLength: _contextLength,
          clearContextLength: _contextLength == null,
        );
    if (!mounted) return;
    Navigator.of(context).pop();
    showAppSnack(context, 'Generation settings saved.');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: screenHeight * 0.88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 12, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Generation settings',
                          style: context.texts.headlineSmall,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Applies to replies from your next message.',
                          style: context.texts.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _reset,
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: colors.border),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Answer style',
                      style: context.texts.titleSmall,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Pick how direct or imaginative replies should feel.',
                      style: context.texts.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilterPill(
                          label: 'Focused',
                          icon: Icons.gps_fixed_rounded,
                          selected: _temperature <= 0.45,
                          onTap: () => setState(() {
                            _temperature = 0.3;
                            _topP = 0.85;
                            _topK = 25;
                          }),
                        ),
                        FilterPill(
                          label: 'Balanced',
                          icon: Icons.balance_rounded,
                          selected: _temperature > 0.45 && _temperature < 0.95,
                          onTap: () => setState(() {
                            _temperature = 0.7;
                            _topP = 0.9;
                            _topK = 40;
                          }),
                        ),
                        FilterPill(
                          label: 'Creative',
                          icon: Icons.auto_awesome_rounded,
                          selected: _temperature >= 0.95,
                          onTap: () => setState(() {
                            _temperature = 1.05;
                            _topP = 0.95;
                            _topK = 64;
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Answer length',
                      style: context.texts.titleSmall,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Shorter replies finish faster on phones.',
                      style: context.texts.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilterPill(
                          label: 'Short',
                          selected: _maxTokens <= 300,
                          onTap: () => setState(() => _maxTokens = 256),
                        ),
                        FilterPill(
                          label: 'Medium',
                          selected: _maxTokens > 300 && _maxTokens < 850,
                          onTap: () => setState(() => _maxTokens = 512),
                        ),
                        FilterPill(
                          label: 'Long',
                          selected: _maxTokens >= 850,
                          onTap: () => setState(() => _maxTokens = 1024),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      onTap: () =>
                          setState(() => _showAdvanced = !_showAdvanced),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceAlt.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: colors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Advanced tuning (optional)',
                                    style: context.texts.titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Fine-tune sliders, memory cap, and seed.',
                                    style: context.texts.labelSmall,
                                  ),
                                ],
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
                      const SizedBox(height: 16),
                      _SliderRow(
                        label: 'Temperature',
                        valueText: _temperature.toStringAsFixed(2),
                        helper:
                            'Higher values make replies more varied; lower values make them more focused.',
                        value: _temperature,
                        min: 0,
                        max: 2,
                        divisions: 40,
                        onChanged: (v) =>
                            setState(() => _temperature = _round2(v)),
                      ),
                      _SliderRow(
                        label: 'Top-P',
                        valueText: _topP.toStringAsFixed(2),
                        helper:
                            'Nucleus sampling: only considers the most likely tokens up to this cumulative probability.',
                        value: _topP,
                        min: 0.05,
                        max: 1,
                        divisions: 19,
                        onChanged: (v) => setState(() => _topP = _round2(v)),
                      ),
                      _SliderRow(
                        label: 'Top-K',
                        valueText: '$_topK',
                        helper:
                            'Limits each step to the K most likely tokens. 0 disables the limit.',
                        value: _topK.toDouble(),
                        min: 0,
                        max: 200,
                        divisions: 40,
                        onChanged: (v) => setState(() => _topK = v.round()),
                      ),
                      _SliderRow(
                        label: 'Min-P',
                        valueText: _minP.toStringAsFixed(2),
                        helper:
                            'Discards tokens that are too unlikely relative to the top choice. 0 disables it.',
                        value: _minP,
                        min: 0,
                        max: 0.5,
                        divisions: 50,
                        onChanged: (v) => setState(() => _minP = _round2(v)),
                      ),
                      _SliderRow(
                        label: 'Repeat penalty',
                        valueText: _repeatPenalty.toStringAsFixed(2),
                        helper:
                            'Penalizes tokens that already appeared recently to reduce repetition. 1.00 is off.',
                        value: _repeatPenalty,
                        min: 1,
                        max: 1.5,
                        divisions: 50,
                        onChanged: (v) =>
                            setState(() => _repeatPenalty = _round2(v)),
                      ),
                      _SliderRow(
                        label: 'Repeat window',
                        valueText: _repeatLastN == 0
                            ? 'Off'
                            : '$_repeatLastN tokens',
                        helper:
                            'How many recent tokens the repeat penalty looks back over.',
                        value: _repeatLastN.toDouble(),
                        min: 0,
                        max: 1024,
                        divisions: 16,
                        onChanged: (v) =>
                            setState(() => _repeatLastN = v.round()),
                      ),
                      _SliderRow(
                        label: 'Max response tokens',
                        valueText: formatCount(_maxTokens),
                        helper:
                            'Upper bound on the length of one reply. Longer replies take more time.',
                        value: _maxTokens.toDouble(),
                        min: 64,
                        max: 2048,
                        divisions: 31,
                        onChanged: (v) => setState(() => _maxTokens = v.round()),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Context length cap',
                        style: context.texts.titleSmall,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Automatic picks the largest memory window that fits safely on your phone.',
                        style: context.texts.bodySmall?.copyWith(height: 1.45),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final option in _contextOptions)
                            FilterPill(
                              label: option == null
                                  ? 'Automatic'
                                  : formatContext(option),
                              selected: _contextLength == option,
                              onTap: () =>
                                  setState(() => _contextLength = option),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _seedController,
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'^-?\d*')),
                        ],
                        onChanged: (_) {
                          if (_seedError != null) {
                            setState(() => _seedError = null);
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'Seed',
                          helperText:
                              'Use -1 for fresh variety each time. A fixed number gives repeatable replies.',
                          helperMaxLines: 3,
                          errorText: _seedError,
                          prefixIcon: const Icon(Icons.tag_rounded, size: 19),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colors.border)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _save,
                      child: const Text('Save settings'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static double _round2(double value) => (value * 100).round() / 100;
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.helper,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final String helper;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: context.texts.titleSmall),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  valueText,
                  style: TextStyle(
                    fontFamily: AppTheme.fontMono,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: colors.accentStrong,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
            semanticFormatterCallback: (v) => '$label $valueText',
          ),
          Text(
            helper,
            style: context.texts.labelSmall?.copyWith(
              color: colors.inkSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
