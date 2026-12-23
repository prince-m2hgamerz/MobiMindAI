import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../domain/models/model_info.dart';
import '../theme/app_theme.dart';
import '../utils/links.dart';
import '../widgets/brand_mark.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/liquid_glass.dart';

/// App information, technical transparency, honest limitations and license
/// disclosures for MobiMind itself and every model in the catalog.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  static const String appVersionFallback = '1.0.0';
  static const String llamaCommit = 'b580dc116e822c85138c7dfcfc396ec60645cb23';

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final ok = await openExternalUrl(url);
    if (!ok && context.mounted) {
      showAppSnack(context, 'Could not open this link.', isError: true);
    }
  }

  void _showLicenses(BuildContext context, String versionLabel) {
    showLicensePage(
      context: context,
      applicationName: 'MobiMind AI',
      applicationVersion: 'Version $versionLabel',
      applicationIcon: const Padding(
        padding: EdgeInsets.all(8),
        child: BrandBadge(size: 56),
      ),
      applicationLegalese:
          '© 2026 M2H Web Solution. MobiMind AI is not affiliated with or '
          'endorsed by the developers of the bundled models.',
    );
  }

  Future<void> _showModelLicenses(
    BuildContext context,
    ModelCatalog catalog,
  ) {
    final groups = <String, List<ModelInfo>>{};
    for (final model in catalog.models) {
      groups.putIfAbsent(model.licenseSummary, () => []).add(model);
    }
    final sorted = groups.entries.toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final colors = sheetContext.colors;
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.86;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Model licenses',
                      style: sheetContext.texts.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Models are downloaded unmodified from their original repositories on Hugging Face '
                      'and remain under the licenses chosen by their publishers.',
                      style: sheetContext.texts.bodySmall,
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: colors.border),
              Flexible(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    for (final group in sorted)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AppCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      group.key,
                                      style: sheetContext.texts.titleSmall,
                                    ),
                                  ),
                                  PillTag(
                                    label:
                                        '${group.value.length} ${group.value.length == 1 ? 'model' : 'models'}',
                                    dense: true,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              for (final model in group.value)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${model.name} · ${model.developer}',
                                          style: sheetContext.texts.bodySmall
                                              ?.copyWith(
                                                color: colors.inkSecondary,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (group.value
                                  .any((m) => m.licenseUrl.isNotEmpty))
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton.icon(
                                    onPressed: () {
                                      final url = group.value.firstWhereOrNull(
                                        (m) => m.licenseUrl.isNotEmpty,
                                      )?.licenseUrl;
                                      if (url != null) {
                                        _openUrl(sheetContext, url);
                                      }
                                    },
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.open_in_new_rounded,
                                      size: 15,
                                    ),
                                    label: const Text('License terms'),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final env = ref.watch(environmentProvider);
    final catalog = ref.watch(catalogProvider);
    final version = env.versionLabel.isEmpty
        ? appVersionFallback
        : env.versionLabel;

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
              onTap: () => _back(context),
            ),
          ),
        ),
        title: const Text('About'),
      ),
      body: LiquidGlassBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Brand header
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                    child: Column(
                      children: [
                        const BrandBadge(size: 76, radius: 21),
                        const SizedBox(height: 16),
                        Text(
                          'MobiMind AI',
                          style: context.texts.displaySmall?.copyWith(
                            fontSize: 30,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Download your AI once. Chat anywhere. No internet required.',
                          textAlign: TextAlign.center,
                          style: context.texts.bodyMedium?.copyWith(
                            color: colors.inkSecondary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            PillTag(
                              label: 'Version $version',
                              icon: Icons.sell_outlined,
                              dense: true,
                            ),
                            const PillTag(
                              label: 'in.m2hwebsolution.mobimind',
                              dense: true,
                              icon: Icons.android_rounded,
                            ),
                            PillTag(
                              label:
                                  '${catalog.models.length} verified models',
                              dense: true,
                              icon: Icons.layers_outlined,
                              background: colors.successSoft,
                              foreground: colors.success,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Mission
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Private AI that runs on your phone',
                          style: context.texts.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'MobiMind AI runs open-source large language models directly on your '
                          'device using llama.cpp. You download a model file once, and from then '
                          'on every prompt is processed locally — on a plane, on a hike, or with '
                          'mobile data turned off.\n\n'
                          'There is no cloud AI fallback. If a model is not installed, MobiMind '
                          'asks you to download one instead of pretending to answer.',
                          style: context.texts.bodyMedium?.copyWith(
                            color: colors.inkSecondary,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Technical details
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Technical details', style: context.texts.titleLarge),
                        const SizedBox(height: 8),
                        const DetailRow(
                          label: 'Inference engine',
                          value: 'llama.cpp (vendored, unmodified)',
                        ),
                        const DetailRow(
                          label: 'Engine commit',
                          value: llamaCommit,
                          monospace: true,
                          selectable: true,
                        ),
                        const DetailRow(
                          label: 'Compute',
                          value:
                              'CPU only (Arm KleidiAI kernels on arm64-v8a). GPU / Vulkan offload is disabled.',
                        ),
                        const DetailRow(
                          label: 'Model format',
                          value:
                              'GGUF, Q2_K to Q8_0 quantization (verified catalog entries)',
                        ),
                        DetailRow(
                          label: 'Catalog updated',
                          value: catalog.generatedAt.isEmpty
                              ? 'At build time'
                              : catalog.generatedAt,
                        ),
                        const DetailRow(
                          label: 'Local storage',
                          value: 'SQLite via Drift (on-device only)',
                        ),
                        const DetailRow(
                          label: 'Optional accounts',
                          value: 'Firebase Auth + Cloud Firestore',
                        ),
                        const DetailRow(
                          label: 'Supported Android ABIs',
                          value: 'arm64-v8a (devices) · x86_64 (emulators)',
                        ),
                        const DetailRow(
                          label: 'Platform status',
                          value:
                              'Android: built and tested. iOS: code included, not yet built or verified.',
                        ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Honest limitations
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 19,
                              color: colors.warning,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Honest limitations',
                                style: context.texts.titleLarge,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const _Bullet(
                          'Small on-device models are less capable than large cloud models and can '
                          'produce incorrect or incomplete answers. Verify anything important.',
                        ),
                        const _Bullet(
                          'Inference runs on the CPU only, so replies are slower and the phone may '
                          'get warm during long responses.',
                        ),
                        const _Bullet(
                          'Model recommendations are memory estimates based on reported RAM and '
                          'context size — they are not guarantees of speed or stability.',
                        ),
                        const _Bullet(
                          'Downloads run in the foreground. If Android closes the app, active '
                          'downloads pause and can be resumed in Downloads.',
                        ),
                        const _Bullet(
                          'The iOS app target is included in the source but has not been compiled '
                          'or verified yet; this release targets Android.',
                        ),
                        const _Bullet(
                          'AI responses are generated locally and may be inaccurate or offensive. '
                          'An on-device safety filter screens severely harmful requests, and every '
                          'AI reply includes a flag button to report offensive or unsafe output '
                          'without leaving the app.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Licenses
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _AboutRow(
                          icon: Icons.description_outlined,
                          title: 'Open-source licenses',
                          subtitle:
                              'Flutter, Dart packages and other components bundled in the app',
                          onTap: () => _showLicenses(context, version),
                        ),
                        Divider(height: 1, indent: 62, color: colors.border),
                        _AboutRow(
                          icon: Icons.gavel_rounded,
                          title: 'Model licenses',
                          subtitle:
                              '${catalog.models.length} catalog models grouped by publisher license',
                          onTap: () => _showModelLicenses(context, catalog),
                        ),
                        Divider(height: 1, indent: 62, color: colors.border),
                        _AboutRow(
                          icon: Icons.code_rounded,
                          title: 'llama.cpp',
                          subtitle: 'MIT License · github.com/ggml-org/llama.cpp',
                          onTap: () => _openUrl(
                            context,
                            'https://github.com/ggml-org/llama.cpp',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Privacy & credits
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _AboutRow(
                          icon: Icons.privacy_tip_outlined,
                          title: 'Privacy policy',
                          subtitle: 'How MobiMind handles your data',
                          onTap: () => context.push('/privacy'),
                        ),
                        Divider(height: 1, indent: 62, color: colors.border),
                        _AboutRow(
                          icon: Icons.favorite_outline_rounded,
                          title: 'Credits',
                          subtitle:
                              'Open models by Qwen, Meta, Google, Hugging Face and others. '
                              'Built with Flutter and llama.cpp by M2H Web Solution.',
                          showChevron: false,
                          onTap: () {},
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '© 2026 M2H Web Solution · MobiMind AI',
                    textAlign: TextAlign.center,
                    style: context.texts.labelSmall?.copyWith(
                      color: colors.inkTertiary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Model names and trademarks belong to their respective owners.',
                    textAlign: TextAlign.center,
                    style: context.texts.labelSmall?.copyWith(
                      color: colors.inkTertiary,
                    ),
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
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: colors.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: context.texts.bodySmall?.copyWith(
                color: colors.inkSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showChevron = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final row = Padding(
      padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon: icon, size: 38),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.texts.titleSmall),
                const SizedBox(height: 2),
                Text(subtitle, style: context.texts.bodySmall),
              ],
            ),
          ),
          if (showChevron) ...[
            const SizedBox(width: 6),
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 21,
                color: colors.inkTertiary,
              ),
            ),
          ],
        ],
      ),
    );
    if (!showChevron) return row;
    return InkWell(onTap: onTap, child: row);
  }
}
