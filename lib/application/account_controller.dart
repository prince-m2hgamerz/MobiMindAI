import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth/auth_service.dart';
import 'environment.dart';
import 'providers.dart';
import 'sync_controller.dart';

class AccountState {
  const AccountState({this.busy = false, this.error, this.notice});

  final bool busy;
  final String? error;
  final String? notice;
}

final accountProvider = NotifierProvider<AccountController, AccountState>(
  AccountController.new,
);

/// Orchestrates account + sync toggles, sign-out and full account deletion.
class AccountController extends Notifier<AccountState> {
  @override
  AccountState build() => const AccountState();

  AppEnvironment get _env => ref.read(environmentProvider);

  void clearMessages() {
    if (state.busy) return;
    state = const AccountState();
  }

  Future<void> _run(Future<String?> Function() action) async {
    if (state.busy) return;
    state = const AccountState(busy: true);
    try {
      final notice = await action();
      if (notice == null) {
        state = const AccountState();
      } else {
        state = AccountState(notice: notice);
      }
    } on AuthException catch (e) {
      state = AccountState(error: e.message);
    } catch (e) {
      state = AccountState(error: _friendly(e));
    }
  }

  /// Turns on cloud sync for the signed-in account and performs a first sync.
  Future<void> enableSync() async {
    final env = _env;
    final user = env.authService.currentUser;
    if (user == null) {
      state = const AccountState(error: 'Sign in to enable cloud sync.');
      return;
    }
    if (state.busy) return;
    state = const AccountState(busy: true);
    try {
      await ref.read(settingsProvider.notifier).enableSync(user.uid);
      await ref.read(syncProvider.notifier).syncNow(userInitiated: true);
      final syncState = ref.read(syncProvider);
      if (syncState.lastError != null) {
        state = AccountState(error: syncState.lastError);
      } else {
        final result = syncState.lastResult;
        state = AccountState(
          notice: result == null
              ? 'Cloud sync is on.'
              : 'Cloud sync is on. Synced ${result.totalChanges} change${result.totalChanges == 1 ? '' : 's'}.',
        );
      }
    } catch (e) {
      state = AccountState(error: _friendly(e));
    }
  }

  Future<void> disableSync() async {
    if (state.busy) return;
    state = const AccountState(busy: true);
    await ref.read(settingsProvider.notifier).disableSync();
    ref.read(syncProvider.notifier).clearError();
    state = const AccountState(
      notice: 'Cloud sync is off. Your chats stay on this device.',
    );
  }

  Future<void> syncNow() async {
    await ref.read(syncProvider.notifier).syncNow(userInitiated: true);
    final syncState = ref.read(syncProvider);
    if (syncState.lastError != null) {
      state = AccountState(error: syncState.lastError);
    } else {
      final result = syncState.lastResult;
      state = AccountState(
        notice: result == null
            ? 'Everything is up to date.'
            : 'Synced: ${result.pushedConversations + result.pushedMessages} sent, '
                  '${result.pulledConversations + result.pulledMessages} received.',
      );
    }
  }

  Future<void> signOut() async {
    await _run(() async {
      await _env.authService.signOut();
      // Clear the sync watermark too so a different account signing in next
      // always pulls its full cloud chat history.
      await ref.read(settingsProvider.notifier).clearSyncState();
      ref.invalidate(syncProvider);
      return 'Signed out. Your local chats remain on this device.';
    });
  }

  Future<void> updateDisplayName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      state = const AccountState(error: 'Enter a display name.');
      return;
    }
    await _run(() async {
      await _env.authService.updateDisplayName(trimmed);
      return 'Profile updated.';
    });
    ref.read(authUserProvider.notifier).refresh();
  }

  Future<void> sendPasswordReset() async {
    final email = _env.authService.currentUser?.email;
    if (email == null || email.isEmpty) {
      state = const AccountState(
        error: 'This account has no email address.',
      );
      return;
    }
    await _run(() async {
      await _env.authService.sendPasswordReset(email);
      return 'Password reset email sent to $email.';
    });
  }

  /// Deletes cloud data, the Firebase Auth user, then local chats and sync
  /// settings. If any remote step fails, local data is left untouched.
  Future<void> deleteAccount() async {
    if (state.busy) return;
    final env = _env;
    final user = env.authService.currentUser;
    if (user == null) {
      state = const AccountState(error: 'You are not signed in.');
      return;
    }
    state = const AccountState(busy: true);
    try {
      await env.syncService.deleteRemoteData(user.uid);
    } catch (e) {
      state = AccountState(
        error:
            'Could not delete your cloud data, so nothing was removed. '
            'Check your connection and try again. (${_friendly(e)})',
      );
      return;
    }
    try {
      await env.authService.deleteAuthAccount();
    } on AuthException catch (e) {
      state = AccountState(error: e.message);
      return;
    } catch (e) {
      state = AccountState(error: _friendly(e));
      return;
    }
    try {
      await env.db.wipeChatData();
      await ref.read(settingsProvider.notifier).clearSyncState();
      ref.invalidate(syncProvider);
      state = const AccountState(
        notice: 'Your account and synced chats were deleted from this device and the cloud.',
      );
    } catch (e) {
      state = AccountState(
        error:
            'Your account was deleted, but local chats could not be cleared (${_friendly(e)}). '
            'You can clear local data by reinstalling the app.',
      );
    }
  }

  String _friendly(Object error) {
    if (error is AuthException) return error.message;
    final text = error.toString().replaceAll('\n', ' ').trim();
    if (text.length > 220) return '${text.substring(0, 220)}…';
    return text.isEmpty ? 'Something went wrong. Please try again.' : text;
  }
}
