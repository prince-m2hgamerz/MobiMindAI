import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobimind/application/environment.dart';
import 'package:mobimind/application/providers.dart';
import 'package:mobimind/data/auth/auth_service.dart';
import 'package:mobimind/data/device/device_service.dart';
import 'package:mobimind/data/downloads/download_manager.dart';
import 'package:mobimind/data/inference/llama_engine_service.dart';
import 'package:mobimind/data/local/app_database.dart';
import 'package:mobimind/data/local/db_mappers.dart';
import 'package:mobimind/data/sync/sync_service.dart';
import 'package:mobimind/domain/models/app_settings.dart';
import 'package:mobimind/domain/models/model_info.dart';
import 'package:mobimind/main.dart';
import 'package:mobimind/presentation/router/app_router.dart';
import 'package:mobimind/presentation/screens/about_screen.dart';
import 'package:mobimind/presentation/screens/account_screen.dart';
import 'package:mobimind/presentation/screens/chat_history_screen.dart';
import 'package:mobimind/presentation/screens/chat_screen.dart';
import 'package:mobimind/presentation/screens/device_compatibility_screen.dart';
import 'package:mobimind/presentation/screens/discover_screen.dart';
import 'package:mobimind/presentation/screens/download_manager_screen.dart';
import 'package:mobimind/presentation/screens/home_screen.dart';
import 'package:mobimind/presentation/screens/installed_models_screen.dart';
import 'package:mobimind/presentation/screens/model_details_screen.dart';
import 'package:mobimind/presentation/screens/model_discovery_screen.dart';
import 'package:mobimind/presentation/screens/not_found_screen.dart';
import 'package:mobimind/presentation/screens/onboarding_screen.dart';
import 'package:mobimind/presentation/screens/privacy_policy_screen.dart';
import 'package:mobimind/presentation/screens/settings_screen.dart';
import 'package:mobimind/presentation/screens/sign_in_screen.dart';
import 'package:mobimind/presentation/screens/splash_screen.dart';

import 'helpers/fixtures.dart';

/// Pumps the real [MobiMindApp] wired to an [AppEnvironment] that uses an
/// in-memory database, a temporary model directory, the bundled catalog and
/// no Firebase (the offline-first configuration every device can run).
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  bool onboardingComplete = false,
  AppThemePreference theme = AppThemePreference.system,
}) async {
  // Real async work (in-memory database open, temp dir, asset read, queue
  // initialization) must run outside the fake-async zone that testWidgets
  // installs, otherwise the first await never completes.
  final container = await tester.runAsync(() async {
    final db = AppDatabase(NativeDatabase.memory());
    final settingsRepository = SettingsRepository(db);
    final tempDir = await Directory.systemTemp.createTemp('mobimind_widget_');
    final catalogJson = jsonDecode(
      await File('assets/catalog/models_catalog.json').readAsString(),
    ) as Map<String, dynamic>;
    final catalog = ModelCatalog.fromJson(catalogJson);
    final downloadManager = DownloadManager(
      db: db,
      catalog: catalog.models,
      rootDirectory: tempDir,
      freeStorageBytes: () async => 40 * kGiB,
    );
    await downloadManager.initialize();

    final settings = AppSettings(
      onboardingComplete: onboardingComplete,
      theme: theme,
    );
    final env = AppEnvironment(
      db: db,
      settingsRepository: settingsRepository,
      initialSettings: settings,
      deviceService: DeviceService(),
      initialDeviceProfile: testDevice(),
      catalog: catalog,
      engine: LlamaEngineService(),
      authService: AuthService(),
      syncService: SyncService(db: db),
      downloadManager: downloadManager,
      appDirectory: tempDir,
      firebaseWarning:
          'Optional account services could not start in this test build. '
          'Offline chat still works.',
      versionLabel: '1.0.0 (1)',
    );

    final container = ProviderContainer(
      overrides: [environmentProvider.overrideWithValue(env)],
    );
    addTearDown(() async {
      container.dispose();
      await downloadManager.dispose();
      await db.close();
      await deleteTempDirectory(tempDir);
    });
    return container;
  });

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container!,
      child: const MobiMindApp(),
    ),
  );
  return container;
}

ModelInfo _catalogModel(ProviderContainer container, String id) {
  return container
      .read(catalogProvider)
      .models
      .firstWhere((model) => model.id == id);
}

void main() {
  testWidgets('first run: splash → onboarding → sign-in → offline home',
      (tester) async {
    await pumpApp(tester);

    expect(find.byType(SplashRouteScreen), findsOneWidget);
    expect(find.textContaining('Download your AI once.'), findsOneWidget);

    // The splash route waits 900 ms before deciding where to go.
    await tester.pump(const Duration(milliseconds: 950));
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Your own AI,\nright on your phone'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Chat offline, your way.'), findsOneWidget);
    expect(find.textContaining('Optional account services'), findsOneWidget);
    // Without Firebase the email form and Google button are not offered.
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Continue offline'), findsOneWidget);

    await tester.tap(find.text('Continue offline'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Your own AI.\nRight on this phone.'), findsOneWidget);
    for (final tab in [
      'New Chat',
      'History',
      'Models',
      'Discover',
      'Settings',
    ]) {
      expect(find.text(tab), findsOneWidget, reason: 'missing tab $tab');
    }
  });

  testWidgets('returning user goes straight from splash to chat tab',
      (tester) async {
    await pumpApp(tester, onboardingComplete: true);

    expect(find.byType(SplashRouteScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 950));
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(SignInScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    // No model installed yet, so the empty state guides the first download.
    expect(find.text('Your own AI.\nRight on this phone.'), findsOneWidget);
    expect(find.textContaining('Browse all'), findsOneWidget);
  });

  testWidgets('bottom navigation switches between the five tabs',
      (tester) async {
    final container = await pumpApp(tester, onboardingComplete: true);
    container.read(routerProvider).go('/chat');
    await tester.pumpAndSettle();

    Future<void> tapTab(String label, Type screen) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(find.byType(screen), findsOneWidget);
    }

    await tapTab('History', ChatHistoryScreen);
    await tapTab('Models', ModelDiscoveryScreen);
    await tapTab('Discover', DiscoverScreen);
    await tapTab('Settings', SettingsScreen);
    await tapTab('New Chat', HomeScreen);
  });

  testWidgets('detail routes render real data and unknown routes fall back',
      (tester) async {
    final container = await pumpApp(tester, onboardingComplete: true);
    final router = container.read(routerProvider);
    router.go('/chat');
    await tester.pumpAndSettle();

    // Model details show catalog data (size is computed from real bytes).
    final model = _catalogModel(container, 'gemma-2-2b-it-q4-k-m');
    router.push('/models/${model.id}');
    await tester.pumpAndSettle();
    expect(find.byType(ModelDetailsScreen), findsOneWidget);
    expect(find.text('Model details'), findsOneWidget);
    expect(find.text(model.name), findsWidgets);
    expect(find.textContaining('Download ·'), findsOneWidget);

    router.push('/models/does-not-exist');
    await tester.pumpAndSettle();
    expect(find.text('Model not found'), findsOneWidget);

    // A chat id that is not in the database reports it plainly.
    router.push('/chat/does-not-exist');
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(
      find.text('This conversation is no longer available.'),
      findsOneWidget,
    );

    final staticRoutes = <String, Type>{
      '/chat': HomeScreen,
      '/history': ChatHistoryScreen,
      '/models': ModelDiscoveryScreen,
      '/discover': DiscoverScreen,
      '/settings': SettingsScreen,
      '/downloads': DownloadManagerScreen,
      '/installed': InstalledModelsScreen,
      '/compatibility': DeviceCompatibilityScreen,
      '/account': AccountScreen,
      '/about': AboutScreen,
      '/privacy': PrivacyPolicyScreen,
    };
    for (final entry in staticRoutes.entries) {
      router.go(entry.key);
      await tester.pumpAndSettle();
      expect(
        find.byType(entry.value),
        findsOneWidget,
        reason: '${entry.key} did not render ${entry.value}',
      );
    }

    router.go('/this/route/does/not/exist');
    await tester.pumpAndSettle();
    expect(find.byType(NotFoundScreen), findsOneWidget);
    expect(find.text('Page not found'), findsOneWidget);
    expect(find.textContaining('doesn’t match anything'), findsOneWidget);
  });

  testWidgets('theme preference switches the app between light and dark',
      (tester) async {
    final container = await pumpApp(
      tester,
      onboardingComplete: true,
      theme: AppThemePreference.light,
    );
    container.read(routerProvider).go('/settings');
    await tester.pumpAndSettle();

    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.light);

    await container
        .read(settingsProvider.notifier)
        .setTheme(AppThemePreference.dark);
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.dark);

    // The choice is persisted through the settings repository.
    final reloaded = await container.read(environmentProvider).db.getSetting(
          'app_settings_v1',
        );
    expect(reloaded, contains('"theme":"dark"'));
  });
}
