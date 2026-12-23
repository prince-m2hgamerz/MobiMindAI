import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/account_controller.dart';
import '../../application/providers.dart';
import '../../application/sync_controller.dart';
import '../../domain/models/app_user.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/liquid_glass.dart';

/// Account, optional cloud sync and data controls. Every feature here is
/// optional; offline chat never depends on it.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  Future<void> _editName(AppUser user) async {
    final name = await showTextInputDialog(
      context,
      title: 'Display name',
      message: 'Shown on this device and saved to your account profile.',
      initialValue: user.displayName ?? '',
      label: 'Display name',
      confirmLabel: 'Save',
      maxLength: 60,
    );
    if (name == null || !mounted) return;
    await ref.read(accountProvider.notifier).updateDisplayName(name);
  }

  Future<void> _signOut() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message:
          'Your chats remain on this device. Cloud sync will be turned off until you sign in again.',
      confirmLabel: 'Sign out',
      cancelLabel: 'Stay signed in',
    );
    if (confirmed != true || !mounted) return;
    await ref.read(accountProvider.notifier).signOut();
    if (!mounted) return;
    if (ref.read(accountProvider).error == null) {
      _back();
    }
  }

  Future<void> _resetPassword() async {
    await ref.read(accountProvider.notifier).sendPasswordReset();
  }

  Future<void> _deleteAccount(AppUser user) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete account permanently?',
      message:
          'This permanently deletes:\n\n'
          '• Your MobiMind account (${user.email ?? user.bestName})\n'
          '• All conversations and messages synced to the cloud\n'
          '• All conversations stored on this device\n\n'
          'Downloaded models stay in local storage. This cannot be undone.',
      confirmLabel: 'Delete everything',
      cancelLabel: 'Keep my account',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(accountProvider.notifier).deleteAccount();
    if (!mounted) return;
    final state = ref.read(accountProvider);
    if (state.error == null) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Account deleted. Local chats were cleared.'),
        ),
      );
      context.go('/chat');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final env = ref.watch(environmentProvider);
    final user = ref.watch(authUserProvider);
    final account = ref.watch(accountProvider);
    final settings = ref.watch(settingsProvider);
    final sync = ref.watch(syncProvider);
    final busy = account.busy;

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
              onTap: _back,
            ),
          ),
        ),
        title: const Text('Account'),
      ),
      body: LiquidGlassBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (account.error != null) ...[
                    InfoBanner(
                      tone: BannerTone.danger,
                      message: account.error!,
                      onDismiss: busy
                          ? null
                          : () => ref.read(accountProvider.notifier).clearMessages(),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (account.notice != null) ...[
                    InfoBanner(
                      tone: BannerTone.success,
                      message: account.notice!,
                      onDismiss: busy
                          ? null
                          : () => ref.read(accountProvider.notifier).clearMessages(),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (!env.accountsAvailable)
                    _AccountsUnavailable(
                      warning: env.firebaseWarning,
                      onBack: _back,
                    )
                  else if (user == null)
                    _SignedOutView(
                      busy: busy,
                      onSignIn: () => context.push('/sign-in'),
                      onContinueOffline: _back,
                    )
                  else ...[
                    _ProfileCard(
                      user: user,
                      busy: busy,
                      onEditName: () => _editName(user),
                    ),
                    const SizedBox(height: 14),
                    _SyncCard(
                      user: user,
                      syncOn:
                          settings.syncEnabled && settings.syncUid == user.uid,
                      busy: busy,
                      sync: sync,
                      lastSyncedAt: sync.lastSyncedAt,
                      onEnable: () =>
                          ref.read(accountProvider.notifier).enableSync(),
                      onDisable: () =>
                          ref.read(accountProvider.notifier).disableSync(),
                      onSyncNow: () =>
                          ref.read(accountProvider.notifier).syncNow(),
                      onDismissSyncError: () =>
                          ref.read(syncProvider.notifier).clearError(),
                    ),
                    const SizedBox(height: 14),
                    if (user.providerIds.contains('password') ||
                        (user.providerIds.isEmpty && user.email != null))
                      AppCard(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        child: Row(
                          children: [
                            const IconTile(
                              icon: Icons.lock_reset_rounded,
                              size: 38,
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Password',
                                    style: context.texts.titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Send a password reset email to ${user.email ?? 'your address'}.',
                                    style: context.texts.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: busy ? null : _resetPassword,
                              child: const Text('Send'),
                            ),
                          ],
                        ),
                      ),
                    if (user.providerIds.contains('password') ||
                        (user.providerIds.isEmpty && user.email != null))
                      const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: busy ? null : _signOut,
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: Text(busy ? 'Working…' : 'Sign out'),
                    ),
                    const SizedBox(height: 22),
                    _DangerCard(
                      busy: busy,
                      onDelete: () => _deleteAccount(user),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: colors.inkTertiary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Your account is only used for optional cloud backup. Prompts are '
                            'always answered locally on this device. Synced chats are encrypted in '
                            'transit and at rest by Google Cloud, not end-to-end encrypted.',
                            style: context.texts.labelSmall?.copyWith(
                              color: colors.inkTertiary,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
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

class _AccountsUnavailable extends StatelessWidget {
  const _AccountsUnavailable({required this.warning, required this.onBack});

  final String? warning;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              const IconTile(
                icon: Icons.cloud_off_rounded,
                size: 58,
                radius: 18,
              ),
              const SizedBox(height: 14),
              Text(
                'Accounts are unavailable in this build',
                textAlign: TextAlign.center,
                style: context.texts.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Firebase sign-in could not start on this device, so account and cloud sync features '
                'are turned off. Offline chat, models and history work normally.',
                textAlign: TextAlign.center,
                style: context.texts.bodyMedium?.copyWith(
                  color: context.colors.inkSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        if (warning != null) ...[
          const SizedBox(height: 12),
          InfoBanner(tone: BannerTone.warning, message: warning!),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: onBack,
          child: const Text('Back to chat'),
        ),
      ],
    );
  }
}

class _SignedOutView extends StatelessWidget {
  const _SignedOutView({
    required this.busy,
    required this.onSignIn,
    required this.onContinueOffline,
  });

  final bool busy;
  final VoidCallback onSignIn;
  final VoidCallback onContinueOffline;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget point(IconData icon, String title, String body) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconTile(icon: icon, size: 36),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.texts.titleSmall),
                  const SizedBox(height: 2),
                  Text(body, style: context.texts.bodySmall?.copyWith(height: 1.45)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person_outline_rounded,
                size: 36,
                color: colors.accentStrong,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Chat privately.\nSync only if you want.',
            textAlign: TextAlign.center,
            style: context.texts.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'An account is completely optional. It only adds backup of your conversations '
            'across your own devices.',
            textAlign: TextAlign.center,
            style: context.texts.bodyMedium?.copyWith(
              color: colors.inkSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          point(
            Icons.offline_bolt_rounded,
            'No account needed to chat',
            'Models, prompts and history work fully offline on this device.',
          ),
          point(
            Icons.sync_rounded,
            'Optional cloud sync',
            'When you sign in, conversations sync to a private Firestore space only your account can read.',
          ),
          point(
            Icons.delete_sweep_outlined,
            'Delete anytime',
            'Delete your account in the app to remove cloud data, the account and local chats.',
          ),
          const SizedBox(height: 6),
          FilledButton.icon(
            onPressed: busy ? null : onSignIn,
            icon: const Icon(Icons.login_rounded, size: 18),
            label: const Text('Sign in or create an account'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: busy ? null : onContinueOffline,
            style: TextButton.styleFrom(foregroundColor: colors.inkSecondary),
            child: const Text('Continue without an account'),
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.user,
    required this.busy,
    required this.onEditName,
  });

  final AppUser user;
  final bool busy;
  final VoidCallback onEditName;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          UserAvatar(
            initials: user.initials,
            photoUrl: user.photoUrl,
            size: 58,
            useSerif: true,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.bestName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.titleLarge,
                ),
                if (user.email != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    user.email!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodySmall,
                  ),
                ],
                const SizedBox(height: 8),
                PillTag(
                  label: user.providerLabel,
                  icon: Icons.verified_user_outlined,
                  dense: true,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Edit display name',
            onPressed: busy ? null : onEditName,
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
        ],
      ),
    );
  }
}

class _SyncCard extends StatelessWidget {
  const _SyncCard({
    required this.user,
    required this.syncOn,
    required this.busy,
    required this.sync,
    required this.lastSyncedAt,
    required this.onEnable,
    required this.onDisable,
    required this.onSyncNow,
    required this.onDismissSyncError,
  });

  final AppUser user;
  final bool syncOn;
  final bool busy;
  final SyncState sync;
  final DateTime? lastSyncedAt;
  final VoidCallback onEnable;
  final VoidCallback onDisable;
  final VoidCallback onSyncNow;
  final VoidCallback onDismissSyncError;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final result = sync.lastResult;
    final working = busy || sync.isSyncing;
    return AppCard(
      padding: const EdgeInsets.all(16),
      borderColor: syncOn ? colors.accent.withValues(alpha: 0.45) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconTile(
                icon: syncOn ? Icons.cloud_done_rounded : Icons.cloud_outlined,
                size: 42,
                background: syncOn ? colors.successSoft : null,
                foreground: syncOn ? colors.success : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cloud sync', style: context.texts.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      syncOn
                          ? 'On · syncing chats for ${user.email ?? user.bestName}'
                          : 'Off · chats stay on this device only',
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                value: syncOn,
                onChanged: working
                    ? null
                    : (value) => value ? onEnable() : onDisable(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Sync copies your conversations and messages to a private Firestore area tied to your '
            'account and restricted to you (encrypted in transit and at rest, not end-to-end '
            'encrypted). Conflicts are resolved by newest edit. Installed models and settings stay '
            'on this device.',
            style: context.texts.bodySmall?.copyWith(height: 1.5),
          ),
          if (sync.lastError != null) ...[
            const SizedBox(height: 12),
            InfoBanner(
              tone: BannerTone.danger,
              message: sync.lastError!,
              onDismiss: onDismissSyncError,
            ),
          ],
          if (syncOn) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: colors.surfaceAlt.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (sync.isSyncing) ...[
                        const SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Syncing conversations…',
                            style: context.texts.labelMedium?.copyWith(
                              color: colors.ink,
                            ),
                          ),
                        ),
                      ] else ...[
                        Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: colors.inkTertiary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            lastSyncedAt == null
                                ? (result == null
                                      ? 'Not synced yet'
                                      : 'Last sync finished.')
                                : 'Last synced ${formatClockTime(lastSyncedAt!.millisecondsSinceEpoch)} · '
                                      '${formatConversationTime(lastSyncedAt!.millisecondsSinceEpoch)}',
                            style: context.texts.labelMedium?.copyWith(
                              color: colors.ink,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (result != null && !sync.isSyncing) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Sent ${result.pushedConversations} ${_plural(result.pushedConversations, 'chat')} and '
                      '${result.pushedMessages} ${_plural(result.pushedMessages, 'message')} · '
                      'Received ${result.pulledConversations} ${_plural(result.pulledConversations, 'chat')} and '
                      '${result.pulledMessages} ${_plural(result.pulledMessages, 'message')}',
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.inkSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: working ? null : onSyncNow,
              icon: const Icon(Icons.sync_rounded, size: 18),
              label: Text(sync.isSyncing ? 'Syncing…' : 'Sync now'),
            ),
          ] else ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: working ? null : onEnable,
              icon: working && !sync.isSyncing && !syncOn
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload_outlined, size: 18),
              label: Text(
                working
                    ? 'Turning on sync…'
                    : 'Turn on cloud sync',
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _plural(int n, String word) => n == 1 ? word : '${word}s';
}

class _DangerCard extends StatelessWidget {
  const _DangerCard({required this.busy, required this.onDelete});

  final bool busy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.dangerSoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.danger.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Danger zone',
            style: context.texts.titleMedium?.copyWith(color: colors.danger),
          ),
          const SizedBox(height: 4),
          Text(
            'Deleting your account removes cloud data, the sign-in account and all local chats. '
            'Installed models stay on the device.',
            style: context.texts.bodySmall?.copyWith(height: 1.45),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy ? null : onDelete,
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.danger,
              side: BorderSide(color: colors.danger.withValues(alpha: 0.5)),
            ),
            icon: const Icon(Icons.delete_forever_outlined, size: 19),
            label: const Text('Delete account'),
          ),
        ],
      ),
    );
  }
}
