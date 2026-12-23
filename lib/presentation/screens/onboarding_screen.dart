import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../data/downloads/download_manager.dart';
import '../../domain/models/memory_estimator.dart';
import '../../domain/models/model_info.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/model_ui.dart';
import '../widgets/brand_mark.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/model_widgets.dart';

class _PageData {
  const _PageData({
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.art,
  });

  final String eyebrow;
  final String title;
  final String body;
  final Widget art;
}

/// First-run introduction to what MobiMind actually does — and what it needs
/// from the device.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  static const List<_PageData> _pages = [
    _PageData(
      eyebrow: 'Offline by default',
      title: 'Your own AI,\nright on your phone',
      body:
          'MobiMind runs open-source language models locally. No servers, no API keys, no signal bars required.',
      art: _OfflineArt(),
    ),
    _PageData(
      eyebrow: 'Honest recommendations',
      title: 'Choose a model\nthat fits your device',
      body:
          'We estimate memory use from your phone\'s real RAM and keep your context size inside a safe budget. Downloads come from allowlisted repositories and are verified with SHA-256.',
      art: _ModelsArt(),
    ),
    _PageData(
      eyebrow: 'You stay in control',
      title: 'Private conversations,\noptional sync',
      body:
          'Chats are stored on this device. Sign in only if you want to sync them across your own devices. No ads, no trackers, no push notifications.',
      art: _PrivacyArt(),
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(settingsProvider.notifier).completeOnboarding();
    if (!mounted) return;
    context.go('/sign-in');
  }

  ModelInfo? _pickRecommendedModel() {
    final catalog = ref.read(catalogProvider);
    final device = ref.read(deviceProfileProvider);
    if (catalog.models.isEmpty) return null;
    final candidates = catalog.models
        .where(
          (m) =>
              MemoryEstimator.estimate(m, device).fit == FitLevel.recommended,
        )
        .toList();
    final pool = candidates.isNotEmpty ? candidates : catalog.models.toList();
    pool.sort((a, b) {
      final byQuality = modelQualityScore(b).compareTo(modelQualityScore(a));
      if (byQuality != 0) return byQuality;
      return a.downloadSizeBytes.compareTo(b.downloadSizeBytes);
    });
    return pool.first;
  }

  Future<void> _downloadAndStart(ModelInfo model) async {
    try {
      await ref.read(environmentProvider).downloadManager.enqueue(model.id);
      await ref.read(settingsProvider.notifier).completeOnboarding();
      if (!mounted) return;
      context.go('/downloads');
    } on DownloadException catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnack(
        context,
        'Could not start the download right now. You can pick a model on the next screen.',
        isError: true,
      );
    }
  }

  void _next() {
    if (_index >= _pages.length - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final wide = MediaQuery.sizeOf(context).width >= 860;
    return Scaffold(
      body: LiquidGlassBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 6),
                child: Row(
                  children: [
                    const BrandWordmark(badgeSize: 32, fontSize: 19),
                    const Spacer(),
                    GlassSurface(
                      radius: AppRadius.pill,
                      blur: 16,
                      showShadow: false,
                      onTap: _finish,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 8,
                      ),
                      child: Text(
                        'Skip',
                        style: context.texts.labelLarge?.copyWith(
                          color: colors.inkSecondary,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: wide ? _buildWide(context) : _buildNarrow(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNarrow(BuildContext context) {
    final recommended = _pickRecommendedModel();
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) {
              final page = _pages[i];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 26),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: page.art,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    PillTag(
                      label: page.eyebrow,
                      background: context.colors.accentSoft,
                      foreground: context.colors.accentStrong,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      page.title,
                      textAlign: TextAlign.center,
                      style: context.texts.displaySmall,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      page.body,
                      textAlign: TextAlign.center,
                      style: context.texts.bodyLarge?.copyWith(
                        color: context.colors.inkSecondary,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_index == _pages.length - 1 && recommended != null) ...[
                OutlinedButton.icon(
                  onPressed: () => _downloadAndStart(recommended),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text(
                    'Download ${recommended.name} (${formatBytes(recommended.downloadSizeBytes)})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              GlassSurface(
                radius: 30,
                blur: 22,
                padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
                child: Row(
                  children: [
                    _Dots(index: _index, count: _pages.length),
                    const Spacer(),
                    FilledButton(
                      onPressed: _next,
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _index == _pages.length - 1 ? 'Get started' : 'Next',
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.arrow_forward_rounded, size: 18),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWide(BuildContext context) {
    final page = _pages[_index];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Row(
            children: [
              Expanded(
                flex: 6,
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _pages[i].art,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 48),
              Expanded(
                flex: 5,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PillTag(
                      label: page.eyebrow,
                      background: context.colors.accentSoft,
                      foreground: context.colors.accentStrong,
                    ),
                    const SizedBox(height: 18),
                    Text(page.title, style: context.texts.displayMedium),
                    const SizedBox(height: 16),
                    Text(
                      _pages[_index].body,
                      style: context.texts.bodyLarge?.copyWith(
                        color: context.colors.inkSecondary,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 36),
                    Row(
                      children: [
                        _Dots(index: _index, count: _pages.length),
                        const Spacer(),
                        FilledButton(
                          onPressed: _next,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _index == _pages.length - 1
                                    ? 'Get started'
                                    : 'Next',
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            margin: const EdgeInsets.only(right: 7),
            width: i == index ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == index ? colors.accent : colors.borderStrong,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
      ],
    );
  }
}

/// Shared round pastel backdrop for onboarding illustrations.
class _ArtBackdrop extends StatelessWidget {
  const _ArtBackdrop({required this.child, this.size = 290});

  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      width: size + 60,
      height: size + 30,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.accentSoft.withValues(alpha: 0.9),
                  colors.surfaceAlt.withValues(alpha: 0.7),
                ],
              ),
            ),
          ),
          Positioned(
            top: 26,
            right: 18,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.amber.withValues(alpha: 0.55),
              ),
            ),
          ),
          Positioned(
            bottom: 34,
            left: 10,
            child: Icon(
              Icons.auto_awesome_rounded,
              size: 26,
              color: colors.accent.withValues(alpha: 0.55),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _OfflineArt extends StatelessWidget {
  const _OfflineArt();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    return _ArtBackdrop(
      child: Container(
        width: 214,
        height: 294,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: BoxDecoration(
          color: context.glassFillStrong,
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: context.glassRimBright, width: 1.3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: context.isDark ? 0.45 : 0.10),
              blurRadius: 30,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        // The card scales its content down when accessibility text scaling or
        // fallback fonts make the message preview taller than 292 px.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: SizedBox(
            width: 184,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: colors.borderStrong,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const BrandBadge(size: 22),
                            const SizedBox(width: 7),
                            Text(
                              'MobiMind',
                              maxLines: 1,
                              style: texts.titleSmall?.copyWith(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colors.successSoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.wifi_off_rounded,
                            size: 11,
                            color: colors.success,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Offline',
                            style: TextStyle(
                              fontFamily: AppTheme.fontSans,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: colors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: colors.userBubble,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(14),
                        topRight: Radius.circular(14),
                        bottomLeft: Radius.circular(14),
                        bottomRight: Radius.circular(4),
                      ),
                    ),
                    child: Text(
                      'Explain gravity simply',
                      style: TextStyle(
                        fontFamily: AppTheme.fontSans,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: colors.userBubbleText,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BrandMark(size: 18),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Gravity pulls objects with mass toward each other. More mass means a stronger pull…',
                        style: TextStyle(
                          fontFamily: AppTheme.fontSans,
                          fontSize: 11,
                          color: colors.inkSecondary,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Message MobiMind…',
                          style: TextStyle(
                            fontFamily: AppTheme.fontSans,
                            fontSize: 11,
                            color: colors.inkTertiary,
                          ),
                        ),
                      ),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: colors.accent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_upward_rounded,
                          size: 14,
                          color: colors.onAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModelsArt extends StatelessWidget {
  const _ModelsArt();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget row({
      required String family,
      required String name,
      required String meta,
      required String fit,
      required bool good,
    }) {
      final fg = good ? colors.success : colors.warning;
      final bg = good ? colors.successSoft : colors.warningSoft;
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.glassFillStrong,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.glassRimBright, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: context.isDark ? 0.34 : 0.065),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            ModelMonogram(family: family, size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: context.texts.titleSmall?.copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    meta,
                    style: context.texts.labelSmall?.copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            ),
            PillTag(
              label: fit,
              dense: true,
              background: bg,
              foreground: fg,
            ),
          ],
        ),
      );
    }

    return _ArtBackdrop(
      size: 270,
      child: SizedBox(
        width: 286,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            row(
              family: 'SmolLM2',
              name: 'SmolLM2 135M · Q4_K_M',
              meta: '101 MB · 8K context',
              fit: 'Runs well',
              good: true,
            ),
            const SizedBox(height: 10),
            Transform.translate(
              offset: const Offset(10, 0),
              child: row(
                family: 'Qwen2.5',
                name: 'Qwen2.5 1.5B · Q4_K_M',
                meta: '1 GB · 32K context',
                fit: 'Runs well',
                good: true,
              ),
            ),
            const SizedBox(height: 10),
            Transform.translate(
              offset: const Offset(-8, 0),
              child: row(
                family: 'Gemma 2',
                name: 'Gemma 2 2B · Q4_K_M',
                meta: '1.6 GB · 8K context',
                fit: 'May run',
                good: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyArt extends StatelessWidget {
  const _PrivacyArt();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _ArtBackdrop(
      child: SizedBox(
        width: 250,
        height: 270,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 168,
              height: 168,
              decoration: BoxDecoration(
                color: colors.surfaceRaised,
                shape: BoxShape.circle,
                border: Border.all(color: colors.border, width: 1.4),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: context.isDark ? 0.35 : 0.08,
                    ),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                Icons.lock_rounded,
                size: 66,
                color: colors.accent,
              ),
            ),
            Positioned(
              top: 14,
              right: 4,
              child: _FloatingChip(
                icon: Icons.cloud_off_rounded,
                label: 'No cloud needed',
                color: colors.success,
                background: colors.successSoft,
              ),
            ),
            Positioned(
              bottom: 26,
              left: 0,
              child: _FloatingChip(
                icon: Icons.phone_android_rounded,
                label: 'Stays on device',
                color: colors.accentStrong,
                background: colors.accentSoft,
              ),
            ),
            Positioned(
              bottom: 0,
              right: 14,
              child: _FloatingChip(
                icon: Icons.shield_outlined,
                label: 'You choose sync',
                color: colors.warning,
                background: colors.warningSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingChip extends StatelessWidget {
  const _FloatingChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontSans,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
