import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/liquid_glass.dart';

/// Animated brand splash shown while the environment is being prepared.
///
/// Deliberately provider-free so it can render both before the
/// [ProviderScope] exists and as the `/` route.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    this.busy = true,
    this.statusText = 'Preparing your offline AI…',
  });

  final bool busy;
  final String statusText;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.72, curve: Curves.easeOutCubic),
  );

  late final Animation<double> _scale = Tween<double>(
    begin: 0.90,
    end: 1,
  ).animate(
    CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.85, curve: Curves.easeOutCubic),
    ),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    return Scaffold(
      body: LiquidGlassBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                const Spacer(flex: 3),
                FadeTransition(
                  opacity: _fade,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Column(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: colors.accent.withValues(
                                  alpha: context.isDark ? 0.32 : 0.24,
                                ),
                                blurRadius: 34,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: const BrandBadge(size: 92, radius: 26),
                        ),
                        const SizedBox(height: 30),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'MobiMind',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontSerif,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 42,
                                  letterSpacing: -1.1,
                                  height: 1.05,
                                  color: colors.ink,
                                ),
                              ),
                              TextSpan(
                                text: ' AI',
                                style: TextStyle(
                                  fontFamily: AppTheme.fontSans,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 19,
                                  letterSpacing: 2.8,
                                  color: colors.accent,
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Download your AI once.\nChat anywhere. No internet required.',
                          textAlign: TextAlign.center,
                          style: texts.bodyLarge?.copyWith(
                            color: colors.inkSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(flex: 4),
                FadeTransition(
                  opacity: _fade,
                  child: Column(
                    children: [
                      GlassSurface(
                        radius: AppRadius.pill,
                        blur: 18,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 11,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.busy) ...[
                              SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.1,
                                  color: colors.accent,
                                  backgroundColor: colors.border,
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Flexible(
                              child: Text(
                                widget.statusText,
                                textAlign: TextAlign.center,
                                style: texts.labelMedium?.copyWith(
                                  color: colors.ink,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 14,
                            color: colors.inkTertiary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '100% on-device  ·  Private by design',
                            style: texts.labelSmall?.copyWith(
                              color: colors.inkTertiary,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The `/` route: shows the splash briefly, then enters the app at the right
/// place (onboarding for new users, the chat tab for returning users).
class SplashRouteScreen extends ConsumerStatefulWidget {
  const SplashRouteScreen({super.key});

  @override
  ConsumerState<SplashRouteScreen> createState() => _SplashRouteScreenState();
}

class _SplashRouteScreenState extends ConsumerState<SplashRouteScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 900), _continue);
  }

  void _continue() {
    if (!mounted) return;
    final settings = ref.read(settingsProvider);
    context.go(settings.onboardingComplete ? '/chat' : '/onboarding');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SplashScreen();
}
