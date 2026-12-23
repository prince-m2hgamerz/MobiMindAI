import 'dart:async';

import 'package:flutter/services.dart' show SystemChrome, SystemUiMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'application/environment.dart';
import 'application/providers.dart';
import 'domain/models/app_settings.dart';
import 'presentation/router/app_router.dart';
import 'presentation/screens/splash_screen.dart';
import 'presentation/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Android 15/16 edge-to-edge compliance (targetSdk 36).
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  runApp(const MobiMindBootstrap());
}

/// Builds the real [AppEnvironment] (database, catalog, device profile,
/// llama.cpp engine, optional Firebase) while the splash screen is visible,
/// then hands control to the routed app.
class MobiMindBootstrap extends StatefulWidget {
  const MobiMindBootstrap({super.key});

  @override
  State<MobiMindBootstrap> createState() => _MobiMindBootstrapState();
}

class _MobiMindBootstrapState extends State<MobiMindBootstrap> {
  Future<AppEnvironment>? _environmentFuture;
  String? _lastError;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _lastError = null;
    final future = buildEnvironment();
    _environmentFuture = future;
    future.then<void>(
      (_) {},
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _lastError = _short(error);
          _environmentFuture = null;
        });
      },
    );
  }

  void _retry() {
    setState(_start);
  }

  static String _short(Object error) {
    final text = error.toString().replaceAll('\n', ' ').trim();
    return text.length > 200 ? '${text.substring(0, 200)}…' : text;
  }

  @override
  Widget build(BuildContext context) {
    final future = _environmentFuture;
    return FutureBuilder<AppEnvironment>(
      future: future,
      builder: (context, snapshot) {
        final env = snapshot.data;
        if (env != null) {
          return ProviderScope(
            overrides: [environmentProvider.overrideWithValue(env)],
            child: const MobiMindApp(),
          );
        }
        return MaterialApp(
          title: 'MobiMind AI',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.system,
          home: _lastError == null
              ? const SplashScreen()
              : _StartupErrorScreen(message: _lastError!, onRetry: _retry),
        );
      },
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline_rounded, size: 44, color: colors.danger),
                  const SizedBox(height: 16),
                  Text(
                    'MobiMind could not start',
                    textAlign: TextAlign.center,
                    style: context.texts.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Local storage or device information could not be prepared. '
                    'Check that the device has free storage, then try again.',
                    textAlign: TextAlign.center,
                    style: context.texts.bodyMedium?.copyWith(color: colors.inkSecondary),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: context.texts.bodySmall?.copyWith(fontFamily: AppTheme.fontMono),
                  ),
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Try again'),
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

/// The themed, routed application. Expects [environmentProvider] to be
/// overridden (which [MobiMindBootstrap] does once bootstrapping finishes).
class MobiMindApp extends ConsumerWidget {
  const MobiMindApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(routerProvider);
    final themeMode = switch (settings.theme) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
    };

    return MaterialApp.router(
      title: 'MobiMind AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      scrollBehavior: const _IosScrollBehavior(),
      routerConfig: router,
      builder: (context, child) {
        final media = MediaQuery.maybeOf(context);
        if (media == null) return child ?? const SizedBox.shrink();
        // Respect accessibility text scaling while keeping layouts usable.
        final clamped = media.copyWith(
          textScaler: media.textScaler.clamp(
            minScaleFactor: 0.85,
            maxScaleFactor: 1.6,
          ),
        );
        return MediaQuery(data: clamped, child: child ?? const SizedBox.shrink());
      },
    );
  }
}

/// Global iOS-native elastic bounce scrolling for fluid Liquid Glass inertia.
class _IosScrollBehavior extends MaterialScrollBehavior {
  const _IosScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}
