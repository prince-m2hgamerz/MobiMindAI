import 'package:flutter_test/flutter_test.dart';
import 'package:mobimind/data/local/app_database.dart';
import 'package:mobimind/data/local/db_mappers.dart';
import 'package:mobimind/domain/models/app_settings.dart';
import 'package:drift/native.dart';

void main() {
  group('AppSettings JSON', () {
    test('defaults match the documented generation defaults', () {
      const s = AppSettings();
      expect(s.theme, AppThemePreference.system);
      expect(s.onboardingComplete, isFalse);
      expect(s.selectedModelId, isNull);
      expect(s.temperature, 0.7);
      expect(s.topP, 0.9);
      expect(s.topK, 40);
      expect(s.minP, 0.05);
      expect(s.repeatPenalty, 1.1);
      expect(s.repeatLastN, 64);
      expect(s.maxTokens, 512);
      expect(s.seed, -1);
      expect(s.contextLength, isNull);
      expect(s.systemPrompt, AppSettings.defaultSystemPrompt);
      expect(s.syncEnabled, isFalse);
      expect(s.syncUid, isNull);
      expect(s.lastPulledAt, 0);
      expect(s.wifiOnlyDownloads, isFalse);
      expect(s.reduceTransparency, isFalse);
      expect(s.lastMeasuredTps, isNull);
    });

    test('round-trips through JSON without losing fields', () {
      final original = const AppSettings().copyWith(
        theme: AppThemePreference.dark,
        onboardingComplete: true,
        selectedModelId: 'smollm2-135m-instruct-q4-k-m',
        temperature: 1.15,
        topP: 0.8,
        topK: 64,
        minP: 0.1,
        repeatPenalty: 1.2,
        repeatLastN: 96,
        maxTokens: 1024,
        seed: 42,
        contextLength: 4096,
        systemPrompt: 'Custom prompt',
        syncEnabled: true,
        syncUid: 'uid-1',
        lastPulledAt: 1700000000000,
        wifiOnlyDownloads: true,
        reduceTransparency: true,
        lastMeasuredTps: 14.5,
      );
      final decoded = AppSettings.fromJson(original.toJson());

      expect(decoded.theme, AppThemePreference.dark);
      expect(decoded.onboardingComplete, isTrue);
      expect(decoded.selectedModelId, 'smollm2-135m-instruct-q4-k-m');
      expect(decoded.temperature, 1.15);
      expect(decoded.topP, 0.8);
      expect(decoded.topK, 64);
      expect(decoded.minP, 0.1);
      expect(decoded.repeatPenalty, 1.2);
      expect(decoded.repeatLastN, 96);
      expect(decoded.maxTokens, 1024);
      expect(decoded.seed, 42);
      expect(decoded.contextLength, 4096);
      expect(decoded.systemPrompt, 'Custom prompt');
      expect(decoded.syncEnabled, isTrue);
      expect(decoded.syncUid, 'uid-1');
      expect(decoded.lastPulledAt, 1700000000000);
      expect(decoded.wifiOnlyDownloads, isTrue);
      expect(decoded.reduceTransparency, isTrue);
      expect(decoded.lastMeasuredTps, 14.5);
    });

    test('fromJson clamps out-of-range values and falls back for bad types', () {
      final decoded = AppSettings.fromJson({
        'theme': 'neon',
        'onboardingComplete': 'yes',
        'temperature': 99,
        'topP': -1,
        'topK': 9999,
        'minP': 4,
        'repeatPenalty': 0.1,
        'repeatLastN': -7,
        'maxTokens': 5,
        'seed': 'abc',
        'contextLength': '4096',
        'systemPrompt': '   ',
        'syncEnabled': 1,
        'syncUid': 123,
        'lastPulledAt': 'yesterday',
      });

      expect(decoded.theme, AppThemePreference.system);
      expect(decoded.onboardingComplete, isFalse);
      expect(decoded.temperature, 2.0);
      expect(decoded.topP, 0.05);
      expect(decoded.topK, 200);
      expect(decoded.minP, 0.5);
      expect(decoded.repeatPenalty, 1.0);
      expect(decoded.repeatLastN, 0);
      expect(decoded.maxTokens, 64);
      expect(decoded.seed, -1);
      expect(decoded.contextLength, isNull);
      expect(decoded.systemPrompt, AppSettings.defaultSystemPrompt);
      expect(decoded.syncEnabled, isFalse);
      expect(decoded.syncUid, isNull);
      expect(decoded.lastPulledAt, 0);
    });

    test('fromJson clamps upper bounds too', () {
      final decoded = AppSettings.fromJson({
        'temperature': -5,
        'topP': 5,
        'topK': -20,
        'minP': -1,
        'repeatPenalty': 9,
        'repeatLastN': 5000,
        'maxTokens': 99999,
        'contextLength': 4096.0,
        'systemPrompt': '  Keep me  ',
      });
      expect(decoded.temperature, 0.0);
      expect(decoded.topP, 1.0);
      expect(decoded.topK, 0);
      expect(decoded.minP, 0.0);
      expect(decoded.repeatPenalty, 1.5);
      expect(decoded.repeatLastN, 2048);
      expect(decoded.maxTokens, 4096);
      expect(decoded.contextLength, 4096);
      expect(decoded.systemPrompt, 'Keep me');
    });

    test('fromJson on an empty map returns defaults', () {
      final decoded = AppSettings.fromJson(const {});
      expect(decoded.theme, AppThemePreference.system);
      expect(decoded.maxTokens, 512);
      expect(decoded.systemPrompt, AppSettings.defaultSystemPrompt);
    });

    test('copyWith clears optional fields explicitly', () {
      final base = const AppSettings().copyWith(
        selectedModelId: 'model-a',
        contextLength: 2048,
        syncUid: 'uid',
      );
      final cleared = base.copyWith(
        clearSelectedModelId: true,
        clearContextLength: true,
        clearSyncUid: true,
      );
      expect(cleared.selectedModelId, isNull);
      expect(cleared.contextLength, isNull);
      expect(cleared.syncUid, isNull);
      expect(cleared.theme, base.theme);
    });

    test('generationParams mirrors the settings and resolves seeds', () {
      final params = const AppSettings(
        temperature: 0.4,
        topP: 0.85,
        topK: 30,
        minP: 0.02,
        repeatPenalty: 1.05,
        repeatLastN: 32,
        maxTokens: 256,
        seed: 1234,
        contextLength: 1024,
      ).generationParams;

      expect(params.temperature, 0.4);
      expect(params.topP, 0.85);
      expect(params.topK, 30);
      expect(params.minP, 0.02);
      expect(params.repeatPenalty, 1.05);
      expect(params.repeatLastN, 32);
      expect(params.maxTokens, 256);
      expect(params.seed, 1234);
      expect(params.contextLength, 1024);
      expect(params.resolveSeed(), 1234);

      final randomParams = const GenerationParams();
      final seed = randomParams.resolveSeed();
      expect(seed, inInclusiveRange(0, (1 << 31) - 1));
    });

    test('theme preference keys map back to their values', () {
      expect(AppThemePreference.fromKey('light'), AppThemePreference.light);
      expect(AppThemePreference.fromKey('dark'), AppThemePreference.dark);
      expect(AppThemePreference.fromKey('system'), AppThemePreference.system);
      expect(AppThemePreference.fromKey('unknown'), AppThemePreference.system);
      expect(AppThemePreference.fromKey(null), AppThemePreference.system);
    });
  });

  group('SettingsRepository', () {
    late AppDatabase db;
    late SettingsRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = SettingsRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('returns defaults when nothing has been stored', () async {
      final loaded = await repo.load();
      expect(loaded.onboardingComplete, isFalse);
      expect(loaded.maxTokens, 512);
    });

    test('saves and reloads settings', () async {
      const original = AppSettings(
        onboardingComplete: true,
        theme: AppThemePreference.dark,
        maxTokens: 777,
      );
      await repo.save(original);
      final loaded = await repo.load();
      expect(loaded.onboardingComplete, isTrue);
      expect(loaded.theme, AppThemePreference.dark);
      expect(loaded.maxTokens, 777);
    });

    test('falls back to defaults for corrupt JSON', () async {
      await db.putSetting('app_settings_v1', '{not valid json');
      final loaded = await repo.load();
      expect(loaded.onboardingComplete, isFalse);
      expect(loaded.theme, AppThemePreference.system);

      await db.putSetting('app_settings_v1', '[1,2,3]');
      final notMap = await repo.load();
      expect(notMap.onboardingComplete, isFalse);
    });
  });
}
