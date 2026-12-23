import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/chat_controller.dart';
import '../../application/providers.dart';
import '../../domain/models/chat_models.dart';
import '../../domain/models/model_info.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/model_widgets.dart';

/// Tab 2 — every saved conversation, grouped by recency, with search,
/// rename, delete and clear-all.
class ChatHistoryScreen extends ConsumerStatefulWidget {
  const ChatHistoryScreen({super.key});

  @override
  ConsumerState<ChatHistoryScreen> createState() => _ChatHistoryScreenState();
}

class _ChatHistoryScreenState extends ConsumerState<ChatHistoryScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _rename(Conversation conversation) async {
    final title = await showTextInputDialog(
      context,
      title: 'Rename chat',
      initialValue: conversation.title,
      label: 'Chat title',
      confirmLabel: 'Rename',
      maxLength: 80,
    );
    if (title == null || title.trim().isEmpty || !mounted) return;
    await ref
        .read(chatProvider.notifier)
        .renameConversation(conversation.id, title);
  }

  Future<void> _delete(Conversation conversation) async {
    final settings = ref.read(settingsProvider);
    final user = ref.read(authUserProvider);
    final syncOn =
        settings.syncEnabled && user != null && settings.syncUid == user.uid;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this chat?',
      message: syncOn
          ? '“${conversation.title}” will be removed from this device and from your synced account.'
          : '“${conversation.title}” and its messages will be removed from this device. This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    await ref.read(chatProvider.notifier).deleteConversation(conversation.id);
    if (!mounted) return;
    showAppSnack(context, 'Chat deleted.');
  }

  Future<void> _clearAll(int count) async {
    final settings = ref.read(settingsProvider);
    final user = ref.read(authUserProvider);
    final syncOn =
        settings.syncEnabled && user != null && settings.syncUid == user.uid;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete all chats?',
      message:
          'This removes all $count ${pluralize(count, 'conversation')} from this device'
          '${syncOn ? ' and from your synced account' : ''}. Installed models and settings stay as they are.',
      confirmLabel: 'Delete all',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    final deleted = await ref
        .read(chatProvider.notifier)
        .deleteAllConversations();
    if (!mounted) return;
    showAppSnack(
      context,
      'Deleted $deleted ${pluralize(deleted, 'conversation')}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final conversationsAsync = ref.watch(conversationsProvider);
    final conversations = conversationsAsync.value ?? const <Conversation>[];
    final settings = ref.watch(settingsProvider);
    final user = ref.watch(authUserProvider);
    final syncOn =
        settings.syncEnabled && user != null && settings.syncUid == user.uid;
    final installed =
        ref.watch(installedModelsProvider).value ??
        const <InstalledModel>[];
    final catalog = ref.watch(catalogProvider);

    final query = _query.trim().toLowerCase();
    final filtered = query.isEmpty
        ? conversations
        : conversations
              .where((c) => c.title.toLowerCase().contains(query))
              .toList(growable: false);
    final groups = _groupByDate(filtered);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    pagePadding(context).horizontal / 2,
                    18,
                    pagePadding(context).horizontal / 2,
                    0,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Chat history',
                              style: context.texts.displaySmall?.copyWith(
                                fontSize: 31,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              syncOn
                                  ? 'Saved on your phone and backed up to your account.'
                                  : 'Saved automatically on your phone. Sign in anytime to back up.',
                              style: context.texts.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 4, right: 6),
                        child: GlassIconButton(
                          icon: Icons.edit_square,
                          tooltip: 'New chat',
                          size: 38,
                          iconSize: 18,
                          onTap: () => context.go('/chat'),
                        ),
                      ),
                      if (conversations.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Material(
                            color: colors.dangerSoft.withValues(alpha: 0.72),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              side: BorderSide(
                                color: colors.danger.withValues(alpha: 0.25),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _clearAll(conversations.length),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.delete_sweep_outlined,
                                      size: 16,
                                      color: colors.danger,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Clear all',
                                      style: context.texts.labelMedium
                                          ?.copyWith(
                                            color: colors.danger,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    pagePadding(context).horizontal / 2,
                    14,
                    pagePadding(context).horizontal / 2,
                    8,
                  ),
                  child: TextField(
                    controller: _search,
                    onChanged: (value) => setState(() => _query = value),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: context.glassFillStrong,
                      hintText: 'Search chats',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _search.clear();
                                setState(() => _query = '');
                              },
                            ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        borderSide: BorderSide(color: context.glassRimBright),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        borderSide: BorderSide(color: context.glassRimBright),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        borderSide: BorderSide(color: colors.accent, width: 1.4),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: conversationsAsync.isLoading && conversations.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : conversations.isEmpty
                      ? EmptyState(
                          icon: Icons.history_rounded,
                          title: 'No conversations yet',
                          message:
                              'Once you ask your first question, your chats will appear here — '
                              'ready to revisit even with no connection.',
                          actionLabel: 'Start a chat',
                          onAction: () => context.go('/chat'),
                        )
                      : filtered.isEmpty
                      ? EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'No chats found',
                          message:
                              'Nothing matches “${_query.trim()}”. Try a different word or clear the search.',
                          compact: true,
                          actionLabel: 'Clear search',
                          onAction: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        )
                      : ListView(
                          padding: EdgeInsets.fromLTRB(
                            pagePadding(context).horizontal / 2,
                            4,
                            pagePadding(context).horizontal / 2,
                            AppSpacing.tabBarClearance,
                          ),
                          children: [
                            for (final group in groups) ...[
                              Padding(
                                padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                                child: Row(
                                  children: [
                                    Text(
                                      group.label.toUpperCase(),
                                      style: context.texts.labelSmall?.copyWith(
                                        letterSpacing: 1.1,
                                        fontWeight: FontWeight.w600,
                                        color: colors.inkTertiary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${group.items.length}',
                                      style: context.texts.labelSmall?.copyWith(
                                        color: colors.inkTertiary,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Divider(color: colors.border),
                                    ),
                                  ],
                                ),
                              ),
                              AppCard(
                                padding: EdgeInsets.zero,
                                child: Column(
                                  children: [
                                    for (var i = 0; i < group.items.length; i++) ...[
                                      _HistoryRow(
                                        conversation: group.items[i],
                                        installed: installed,
                                        catalog: catalog,
                                        onTap: () => context.push(
                                          '/chat/${group.items[i].id}',
                                        ),
                                        onRename: () => _rename(group.items[i]),
                                        onDelete: () => _delete(group.items[i]),
                                      ),
                                      if (i != group.items.length - 1)
                                        Divider(
                                          height: 1,
                                          indent: 68,
                                          color: colors.border.withValues(
                                            alpha: 0.72,
                                          ),
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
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

  static List<({String label, List<Conversation> items})> _groupByDate(
    List<Conversation> items,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final weekAgo = today.subtract(const Duration(days: 7));
    final buckets = <String, List<Conversation>>{
      'Today': [],
      'Yesterday': [],
      'Previous 7 days': [],
      'Older': [],
    };
    for (final item in items) {
      final date = DateTime.fromMillisecondsSinceEpoch(item.updatedAt);
      final day = DateTime(date.year, date.month, date.day);
      if (!day.isBefore(today)) {
        buckets['Today']!.add(item);
      } else if (day == yesterday) {
        buckets['Yesterday']!.add(item);
      } else if (day.isAfter(weekAgo)) {
        buckets['Previous 7 days']!.add(item);
      } else {
        buckets['Older']!.add(item);
      }
    }
    return [
      for (final entry in buckets.entries)
        if (entry.value.isNotEmpty) (label: entry.key, items: entry.value),
    ];
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.conversation,
    required this.installed,
    required this.catalog,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
  });

  final Conversation conversation;
  final List<InstalledModel> installed;
  final ModelCatalog catalog;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final installedMatch = installed.firstWhereOrNull(
      (m) => m.id == conversation.modelId,
    );
    final info = catalog.models.firstWhereOrNull(
      (m) => m.id == conversation.modelId,
    );
    final family = installedMatch?.family ?? info?.family ?? 'AI';
    final name = installedMatch?.name ?? info?.name ?? 'Local model';
    final available = installedMatch != null;
    final when = formatConversationTime(conversation.updatedAt);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
        child: Row(
          children: [
            ModelMonogram(family: family, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleSmall?.copyWith(fontSize: 14.5),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (!available) ...[
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 13,
                          color: colors.warning,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          available
                              ? '$name · $when'
                              : '$name · not installed · $when',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.bodySmall?.copyWith(
                            color: available
                                ? colors.inkSecondary
                                : colors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Chat options',
              icon: Icon(
                Icons.more_vert_rounded,
                size: 20,
                color: colors.inkTertiary,
              ),
              onSelected: (value) {
                if (value == 'rename') onRename();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'rename',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Rename'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: colors.danger,
                      ),
                      const SizedBox(width: 10),
                      Text('Delete', style: TextStyle(color: colors.danger)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
