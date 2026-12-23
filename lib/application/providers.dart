import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/downloads/download_manager.dart';
import '../data/local/db_mappers.dart';
import '../domain/models/app_settings.dart';
import '../domain/models/app_user.dart';
import '../domain/models/chat_models.dart';
import '../domain/models/device_profile.dart';
import '../domain/models/model_info.dart';
import 'environment.dart';

/// Overridden in `main()` (and in tests) with the bootstrapped environment.
final environmentProvider = Provider<AppEnvironment>((ref) {
  throw StateError(
    'environmentProvider must be overridden with an AppEnvironment. '
    'Bootstrap the app through MobiMindBootstrap.',
  );
});

// ---------------------------------------------------------------------------
// Settings
// ---------------------------------------------------------------------------

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(environmentProvider).initialSettings;

  AppEnvironment get _env => ref.read(environmentProvider);

  Future<void> _apply(AppSettings next) async {
    state = next;
    await _env.settingsRepository.save(next);
  }

  Future<void> update(AppSettings Function(AppSettings current) transform) {
    return _apply(transform(state));
  }

  Future<void> setTheme(AppThemePreference theme) =>
      update((s) => s.copyWith(theme: theme));

  Future<void> completeOnboarding() =>
      update((s) => s.copyWith(onboardingComplete: true));

  Future<void> selectModel(String? modelId) => update(
    (s) => modelId == null
        ? s.copyWith(clearSelectedModelId: true)
        : s.copyWith(selectedModelId: modelId),
  );

  Future<void> setSystemPrompt(String prompt) {
    final trimmed = prompt.trim();
    return update(
      (s) => s.copyWith(
        systemPrompt: trimmed.isEmpty ? AppSettings.defaultSystemPrompt : trimmed,
      ),
    );
  }

  Future<void> setGenerationParams({
    double? temperature,
    double? topP,
    int? topK,
    double? minP,
    double? repeatPenalty,
    int? repeatLastN,
    int? maxTokens,
    int? seed,
    int? contextLength,
    bool clearContextLength = false,
  }) {
    return update(
      (s) => s.copyWith(
        temperature: temperature,
        topP: topP,
        topK: topK,
        minP: minP,
        repeatPenalty: repeatPenalty,
        repeatLastN: repeatLastN,
        maxTokens: maxTokens,
        seed: seed,
        contextLength: contextLength,
        clearContextLength: clearContextLength,
      ),
    );
  }

  Future<void> resetGenerationParams() {
    const defaults = GenerationParams();
    return update(
      (s) => s.copyWith(
        temperature: defaults.temperature,
        topP: defaults.topP,
        topK: defaults.topK,
        minP: defaults.minP,
        repeatPenalty: defaults.repeatPenalty,
        repeatLastN: defaults.repeatLastN,
        maxTokens: defaults.maxTokens,
        seed: defaults.seed,
        clearContextLength: true,
      ),
    );
  }

  Future<void> enableSync(String uid) => update(
    (s) => s.copyWith(
      syncEnabled: true,
      syncUid: uid,
      // Reset the pull watermark whenever a different account connects on this
      // device so none of the new user's older cloud chats are skipped.
      lastPulledAt: s.syncUid == uid ? s.lastPulledAt : 0,
    ),
  );

  Future<void> disableSync() =>
      update((s) => s.copyWith(syncEnabled: false));

  Future<void> setLastPulledAt(int value) =>
      update((s) => s.copyWith(lastPulledAt: value));

  Future<void> setWifiOnlyDownloads(bool value) =>
      update((s) => s.copyWith(wifiOnlyDownloads: value));

  Future<void> setReduceTransparency(bool value) =>
      update((s) => s.copyWith(reduceTransparency: value));

  Future<void> recordMeasuredTps(double tps) {
    if (!tps.isFinite || tps <= 0) return Future.value();
    return update((s) => s.copyWith(lastMeasuredTps: tps));
  }

  Future<void> clearSyncState() => update(
    (s) => s.copyWith(
      syncEnabled: false,
      clearSyncUid: true,
      lastPulledAt: 0,
    ),
  );
}

// ---------------------------------------------------------------------------
// Device, catalog, installed models, downloads, conversations, auth
// ---------------------------------------------------------------------------

final deviceProfileProvider =
    NotifierProvider<DeviceController, DeviceProfile>(DeviceController.new);

class DeviceController extends Notifier<DeviceProfile> {
  @override
  DeviceProfile build() => ref.watch(environmentProvider).initialDeviceProfile;

  /// Re-reads real memory, storage and thermal state from the platform.
  Future<void> refresh() async {
    final env = ref.read(environmentProvider);
    state = await env.deviceService.readProfile();
  }
}

final catalogProvider = Provider<ModelCatalog>(
  (ref) => ref.watch(environmentProvider).catalog,
);

final installedModelsProvider = StreamProvider<List<InstalledModel>>((ref) {
  final db = ref.watch(environmentProvider).db;
  return db.watchInstalledModels().map(
    (rows) => rows.map((r) => r.toDomain()).toList(growable: false),
  );
});

final downloadTasksProvider = StreamProvider<List<DownloadTask>>((ref) {
  final manager = ref.watch(environmentProvider).downloadManager;
  return _watchDownloadTasks(manager);
});

Stream<List<DownloadTask>> _watchDownloadTasks(DownloadManager manager) async* {
  yield manager.tasks;
  yield* manager.changes;
}

final conversationsProvider = StreamProvider<List<Conversation>>((ref) {
  final db = ref.watch(environmentProvider).db;
  return db.watchConversations().map(
    (rows) => rows.map((r) => r.toDomain()).toList(growable: false),
  );
});

final authUserProvider = NotifierProvider<AuthUserController, AppUser?>(
  AuthUserController.new,
);

/// Mirrors Firebase Auth state and lets callers refresh after profile edits
/// (Firebase does not emit an auth-state event for display-name changes).
class AuthUserController extends Notifier<AppUser?> {
  StreamSubscription<AppUser?>? _subscription;
  bool _disposed = false;

  @override
  AppUser? build() {
    final auth = ref.watch(environmentProvider).authService;
    _disposed = false;
    _subscription = auth.authStateChanges().listen((user) {
      if (!_disposed) state = user;
    });
    ref.onDispose(() {
      _disposed = true;
      _subscription?.cancel();
      _subscription = null;
    });
    return auth.currentUser;
  }

  void refresh() {
    if (_disposed) return;
    state = ref.read(environmentProvider).authService.currentUser;
  }
}
