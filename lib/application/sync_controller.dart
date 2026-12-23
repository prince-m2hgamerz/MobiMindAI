import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sync/sync_service.dart';
import '../domain/models/app_user.dart';
import 'environment.dart';
import 'providers.dart';

class SyncState {
  const SyncState({
    this.isSyncing = false,
    this.lastError,
    this.lastResult,
    this.lastSyncedAt,
  });

  final bool isSyncing;
  final String? lastError;
  final SyncResult? lastResult;
  final DateTime? lastSyncedAt;

  SyncState copyWith({
    bool? isSyncing,
    String? lastError,
    bool clearError = false,
    SyncResult? lastResult,
    DateTime? lastSyncedAt,
  }) {
    return SyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      lastError: clearError ? null : (lastError ?? this.lastError),
      lastResult: lastResult ?? this.lastResult,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

final syncProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);

/// Runs optional last-write-wins cloud sync for the signed-in account.
class SyncController extends Notifier<SyncState> {
  bool _started = false;
  bool _disposed = false;
  Timer? _debounceTimer;

  @override
  SyncState build() {
    if (!_started) {
      _started = true;
      ref.onDispose(() {
        _disposed = true;
        _debounceTimer?.cancel();
      });
      ref.listen(settingsProvider, (previous, next) {
        final prevEnabled = previous?.syncEnabled ?? false;
        if (next.syncEnabled && !prevEnabled) {
          final uid = next.syncUid;
          final current = _env.authService.currentUser;
          if (uid != null && current != null && uid == current.uid) {
            Future<void>.microtask(() => syncNow());
          }
        }
      });
      // Automatically pull/push cloud history on launch when the user is
      // signed in and has cloud backup enabled.
      Future<void>.microtask(() {
        if (_disposed) return;
        final settings = ref.read(settingsProvider);
        final user = _env.authService.currentUser;
        if (settings.syncEnabled &&
            user != null &&
            settings.syncUid == user.uid &&
            _env.syncService.isAvailable) {
          syncNow();
        }
      });
    }
    return const SyncState();
  }

  /// Schedules a quiet, debounced background sync after local chat changes.
  /// Does nothing when signed out, offline without sync enabled, or unavailable.
  void scheduleSync() {
    if (_disposed) return;
    final settings = ref.read(settingsProvider);
    final user = _env.authService.currentUser;
    if (user == null ||
        !settings.syncEnabled ||
        settings.syncUid != user.uid ||
        !_env.syncService.isAvailable) {
      return;
    }
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(seconds: 2), () {
      if (!_disposed) {
        unawaited(syncNow());
      }
    });
  }

  AppEnvironment get _env => ref.read(environmentProvider);

  Future<void> syncNow({bool userInitiated = false}) async {
    if (state.isSyncing) return;
    final env = _env;
    final settings = ref.read(settingsProvider);
    final AppUser? user = env.authService.currentUser;
    if (user == null) {
      if (userInitiated) {
        state = state.copyWith(lastError: 'Sign in to sync your chats.');
      }
      return;
    }
    if (!settings.syncEnabled || settings.syncUid != user.uid) {
      if (userInitiated) {
        state = state.copyWith(
          lastError: 'Turn on cloud sync for this account first.',
        );
      }
      return;
    }
    if (!env.syncService.isAvailable) {
      state = state.copyWith(
        lastError:
            'Cloud sync is unavailable because Firebase is not initialized on this device.',
      );
      return;
    }

    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      final result = await env.syncService.sync(
        user: user,
        lastPulledAt: settings.lastPulledAt,
      );
      final newest = math.max(
        settings.lastPulledAt,
        result.newestRemoteUpdatedAt,
      );
      if (newest != settings.lastPulledAt) {
        await ref.read(settingsProvider.notifier).setLastPulledAt(newest);
      }
      state = SyncState(
        isSyncing: false,
        lastResult: result,
        lastSyncedAt: DateTime.now(),
      );
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        lastError: _friendlyError(e),
      );
    }
  }

  void clearError() {
    if (state.lastError == null) return;
    state = SyncState(
      isSyncing: state.isSyncing,
      lastResult: state.lastResult,
      lastSyncedAt: state.lastSyncedAt,
    );
  }

  String _friendlyError(Object error) {
    final text = error.toString().replaceAll('\n', ' ').trim();
    if (text.length > 200) return '${text.substring(0, 200)}…';
    return text.isEmpty ? 'Sync failed. Please try again.' : text;
  }
}
