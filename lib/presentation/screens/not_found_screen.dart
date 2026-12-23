import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/liquid_glass.dart';

/// Route error fallback for unknown locations.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key, required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Page not found'),
      ),
      body: LiquidGlassBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: GlassSurface(
                  radius: AppRadius.xl,
                  blur: 22,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 22,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      EmptyState(
                        icon: Icons.explore_off_rounded,
                        title: 'We couldn’t find that page',
                        message:
                            'The link “$location” doesn’t match anything in MobiMind. '
                            'It may have been removed, or the address may be mistyped.',
                        actionLabel: 'Go to New Chat',
                        onAction: () => context.go('/chat'),
                        secondaryActionLabel: 'Open Settings',
                        onSecondaryAction: () => context.go('/settings'),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Your chats and models are unaffected.',
                        textAlign: TextAlign.center,
                        style: context.texts.labelSmall?.copyWith(
                          color: context.colors.inkTertiary,
                        ),
                      ),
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
