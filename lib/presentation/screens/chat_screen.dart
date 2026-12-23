import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../application/chat_controller.dart';
import '../../application/providers.dart';
import '../../data/safety/content_report_service.dart';
import '../../domain/models/chat_models.dart';
import '../theme/app_theme.dart';
import '../widgets/chat_message.dart';
import '../widgets/common.dart';
import '../widgets/composer.dart';
import '../widgets/dialogs.dart';
import '../widgets/liquid_glass.dart';

/// Full-screen conversation with real on-device streaming generation.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _composer = TextEditingController();
  final FocusNode _composerFocus = FocusNode();
  ChatController? _chat;
  bool _followTail = true;
  bool _showScrollDown = false;

  String get _id => widget.conversationId;

  @override
  void initState() {
    super.initState();
    _chat = ref.read(chatProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final chat = _chat;
      if (chat == null) return;
      await chat.openConversation(_id);
      if (!mounted) return;
      _followTail = true;
      _scheduleScroll(animate: false);
    });
  }

  @override
  void dispose() {
    final chat = _chat;
    if (chat != null) {
      // Leaving the chat stops any in-flight reply; partial text is kept.
      unawaited(chat.detachConversation(_id));
    }
    _scroll.dispose();
    _composer.dispose();
    _composerFocus.dispose();
    super.dispose();
  }

  void _scheduleScroll({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_followTail || !_scroll.hasClients) return;
      final target = _scroll.position.maxScrollExtent;
      final delta = (target - _scroll.position.pixels).abs();
      if (delta < 2) return;
      if (animate && delta > 80) {
        _scroll.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      } else {
        _scroll.jumpTo(target);
      }
      if (_showScrollDown && mounted) {
        setState(() => _showScrollDown = false);
      }
    });
  }

  void _scrollToBottom() {
    _followTail = true;
    _scheduleScroll(animate: true);
  }

  Future<void> _send(String text) async {
    final chat = _chat;
    if (chat == null) return;
    _followTail = true;
    _composer.clear();
    _scheduleScroll(animate: true);
    await chat.sendMessage(text);
    if (!mounted) return;
    final state = ref.read(chatProvider);
    if (state.error != null && state.conversationId == _id) {
      final message = state.error!;
      chat.clearError();
      if (_composer.text.isEmpty && !state.isGenerating) {
        _composer.text = text;
      }
      showAppSnack(context, message, isError: true);
    }
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    showAppSnack(context, 'Copied to clipboard');
  }

  Future<void> _edit(ChatMessage message) async {
    final chat = _chat;
    if (chat == null) return;
    final result = await showTextInputDialog(
      context,
      title: 'Edit message',
      message:
          'Your reply will be regenerated from this message. Later messages in this chat will be replaced.',
      initialValue: message.content,
      label: 'Message',
      confirmLabel: 'Save & resend',
      maxLines: 6,
    );
    if (result == null || !mounted) return;
    _followTail = true;
    await chat.editAndResend(message.id, result);
    _scheduleScroll(animate: true);
  }

  Future<void> _regenerate() async {
    final chat = _chat;
    if (chat == null) return;
    _followTail = true;
    await chat.regenerateLast();
    _scheduleScroll(animate: true);
  }

  Future<void> _reportMessage(
    ChatMessage message,
    List<ChatMessage> allMessages,
    String modelId,
    String modelName,
  ) async {
    String? promptText;
    final idx = allMessages.indexWhere((m) => m.id == message.id);
    if (idx > 0) {
      for (var i = idx - 1; i >= 0; i--) {
        if (allMessages[i].role == MessageRole.user) {
          promptText = allMessages[i].content;
          break;
        }
      }
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ReportResponseSheet(
        modelId: modelId,
        modelName: modelName,
        responseText: message.content,
        userPromptText: promptText,
      ),
    );
  }

  Future<void> _rename() async {
    final chat = _chat;
    final conversation = ref.read(chatProvider).conversation;
    if (chat == null || conversation == null) return;
    final title = await showTextInputDialog(
      context,
      title: 'Rename chat',
      initialValue: conversation.title,
      label: 'Chat title',
      confirmLabel: 'Rename',
      maxLength: 80,
    );
    if (title == null || title.trim().isEmpty || !mounted) return;
    await chat.renameConversation(conversation.id, title);
  }

  Future<void> _delete() async {
    final chat = _chat;
    final conversation = ref.read(chatProvider).conversation;
    if (chat == null || conversation == null) return;
    final settings = ref.read(settingsProvider);
    final user = ref.read(authUserProvider);
    final syncOn =
        settings.syncEnabled && user != null && settings.syncUid == user.uid;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this chat?',
      message: syncOn
          ? 'This removes the conversation and its messages from this device and from your synced account.'
          : 'This removes the conversation and its messages from this device. This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed != true || !mounted) return;
    await chat.deleteConversation(conversation.id);
    if (!mounted) return;
    context.go('/chat');
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/chat');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = ref.watch(chatProvider);
    final device = ref.watch(deviceProfileProvider);
    final installed =
        ref.watch(installedModelsProvider).value ??
        const <InstalledModel>[];
    final catalog = ref.watch(catalogProvider);

    final viewing = state.conversationId == _id;
    final conversation = viewing ? state.conversation : null;
    final messages = viewing ? state.displayMessages : const <ChatMessage>[];
    final generating = viewing && state.isGenerating;
    final loadingModel = viewing && state.isLoadingModel;
    final isThinking = viewing && state.isThinking;
    final transientError = viewing ? state.error : null;
    final lastStats = viewing ? state.lastStats : null;

    ref.listen<ChatState>(chatProvider, (previous, next) {
      if (next.conversationId != _id) return;
      final switchedIn =
          previous == null || previous.conversationId != next.conversationId;
      if (switchedIn) {
        _followTail = true;
        _scheduleScroll(animate: false);
        return;
      }
      final messageCountChanged =
          previous.messages.length != next.messages.length ||
          previous.isGenerating != next.isGenerating;
      final streamGrew =
          previous.streamingText.length != next.streamingText.length;
      if (messageCountChanged) {
        _scheduleScroll(animate: true);
      } else if (streamGrew && next.isGenerating) {
        _scheduleScroll(animate: false);
      }
    });

    final installedModel = conversation == null
        ? null
        : installed.firstWhereOrNull((m) => m.id == conversation.modelId);
    final modelInfo = conversation == null
        ? null
        : catalog.models.firstWhereOrNull((m) => m.id == conversation.modelId);
    final modelName =
        installedModel?.name ?? modelInfo?.name ?? 'Local model';
    final modelQuant =
        installedModel?.quantization ?? modelInfo?.quantization ?? '';

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        toolbarHeight: 68,
        leadingWidth: 58,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back',
              size: 40,
              iconSize: 20,
              onTap: _goBack,
            ),
          ),
        ),
        centerTitle: true,
        titleSpacing: 8,
        title: GlassSurface(
          radius: AppRadius.pill,
          blur: 20,
          showShadow: true,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                conversation?.title ?? 'Chat',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.titleSmall?.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 1),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: installedModel != null
                          ? colors.success
                          : colors.warning,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      installedModel != null
                          ? '$modelName $modelQuant · On-device'
                          : '$modelName · Not installed',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.labelSmall?.copyWith(fontSize: 10.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          GlassIconButton(
            icon: Icons.add_comment_outlined,
            tooltip: 'New chat',
            size: 40,
            iconSize: 19,
            onTap: () => context.go('/chat'),
          ),
          const SizedBox(width: 6),
          PopupMenuButton<String>(
            tooltip: 'Chat options',
            onSelected: (value) {
              if (value == 'rename') _rename();
              if (value == 'delete') _delete();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'rename',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Rename chat'),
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
                    Text('Delete chat', style: TextStyle(color: colors.danger)),
                  ],
                ),
              ),
            ],
            child: GlassSurface(
              circle: true,
              blur: 18,
              showShadow: true,
              child: SizedBox.square(
                dimension: 40,
                child: Icon(
                  Icons.more_horiz_rounded,
                  size: 20,
                  color: colors.ink,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: LiquidGlassBackdrop(
        child: Column(
          children: [
            SizedBox(height: MediaQuery.paddingOf(context).top + 68),
            if (device.isOverheating && conversation != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: const InfoBanner(
                      tone: BannerTone.warning,
                      icon: Icons.thermostat_rounded,
                      message:
                          'Phone is warm — fewer CPU threads and reduced blur are active to keep it cool.',
                    ),
                  ),
                ),
              ),
            if (transientError != null && conversation != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: InfoBanner(
                      tone: BannerTone.warning,
                      message: transientError,
                      onDismiss: () => _chat?.clearError(),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _buildBody(
                context,
                state,
                conversation,
                messages,
                generating,
                loadingModel,
                isThinking,
                lastStats,
                modelName,
              ),
            ),
            if (conversation != null)
              _buildComposer(
                context,
                installedModel,
                modelName,
                modelQuant,
                generating,
                loadingModel,
                isThinking,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ChatState state,
    Conversation? conversation,
    List<ChatMessage> messages,
    bool generating,
    bool loadingModel,
    bool isThinking,
    String? lastStats,
    String modelName,
  ) {
    if (conversation == null) {
      if (state.error != null) {
        return EmptyState(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'This chat isn’t available',
          message: state.error!,
          actionLabel: 'Start a new chat',
          onAction: () => context.go('/chat'),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    if (messages.isEmpty) {
      return EmptyState(
        icon: Icons.forum_outlined,
        title: 'Say something to begin',
        message:
            'Your messages and replies are saved in this chat as you go. '
            'Everything runs locally on this device.',
        compact: true,
      );
    }

    final horizontal = pagePadding(context).horizontal / 2 + 4;
    return Stack(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollUpdateNotification) {
                  final after = notification.metrics.extentAfter;
                  final farFromBottom = after > 160;
                  if (farFromBottom) {
                    _followTail = false;
                  } else if (after < 48) {
                    _followTail = true;
                  }
                  if (farFromBottom != _showScrollDown && mounted) {
                    setState(() => _showScrollDown = farFromBottom);
                  }
                }
                return false;
              },
              child: ListView.builder(
                controller: _scroll,
                addRepaintBoundaries: true,
                padding: EdgeInsets.fromLTRB(horizontal, 14, horizontal, 28),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  final isLast = index == messages.length - 1;
                  return ChatMessageTile(
                    key: ValueKey(message.id),
                    message: message,
                    isLast: isLast,
                    isGenerating: generating,
                    isLoadingModel: loadingModel,
                    isThinking: isThinking,
                    lastStats: isLast ? lastStats : null,
                    onCopy: () => _copy(message.content),
                    onEdit: () => _edit(message),
                    onRegenerate: _regenerate,
                    onReport:
                        message.role == MessageRole.assistant &&
                                !message.isStreaming &&
                                !message.isError
                            ? () => _reportMessage(
                                  message,
                                  messages,
                                  conversation.modelId,
                                  modelName,
                                )
                            : null,
                  );
                },
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 12,
          left: 0,
          right: 0,
          child: Center(
            child: IgnorePointer(
              ignoring: !_showScrollDown,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: _showScrollDown ? 1 : 0,
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 180),
                  scale: _showScrollDown ? 1 : 0.85,
                  child: GlassIconButton(
                    icon: Icons.arrow_downward_rounded,
                    tooltip: 'Scroll to latest',
                    size: 40,
                    iconSize: 19,
                    onTap: _scrollToBottom,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildComposer(
    BuildContext context,
    InstalledModel? installedModel,
    String modelName,
    String modelQuant,
    bool generating,
    bool loadingModel,
    bool isThinking,
  ) {
    final colors = context.colors;
    const horizontal = 14.0;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colors.background.withValues(alpha: 0.0),
            colors.background.withValues(alpha: 0.72),
            colors.background.withValues(alpha: 0.96),
          ],
          stops: const [0.0, 0.35, 1.0],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(horizontal, 8, horizontal, 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (installedModel == null) ...[
                    InfoBanner(
                      tone: BannerTone.warning,
                      message:
                          'The model used by this chat is not installed on this device. '
                          'Install it again to continue, or start a new chat with another model.',
                      actionLabel: 'Installed models',
                      onAction: () => context.push('/installed'),
                    ),
                    const SizedBox(height: 10),
                  ],
                  ChatComposer(
                    controller: _composer,
                    focusNode: _composerFocus,
                    hintText: installedModel == null
                        ? 'Install a model to keep chatting…'
                        : 'Reply to MobiMind…',
                    enabled: installedModel != null,
                    minLines: 1,
                    maxLines: 5,
                    isGenerating: generating && installedModel != null,
                    onSend: _send,
                    onStop: () {
                      _chat?.stopGeneration();
                    },
                    padding: const EdgeInsets.fromLTRB(18, 12, 10, 10),
                    helperText: installedModel == null
                        ? null
                        : loadingModel
                        ? 'Loading $modelName into memory…'
                        : isThinking
                        ? 'Reasoning on-device · Tap stop to cancel'
                        : generating
                        ? 'Generating on-device · Tap stop to cancel'
                        : 'AI can make mistakes · On-device',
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

class _ReportResponseSheet extends ConsumerStatefulWidget {
  const _ReportResponseSheet({
    required this.modelId,
    required this.modelName,
    required this.responseText,
    this.userPromptText,
  });

  final String modelId;
  final String modelName;
  final String responseText;
  final String? userPromptText;

  @override
  ConsumerState<_ReportResponseSheet> createState() =>
      _ReportResponseSheetState();
}

class _ReportResponseSheetState extends ConsumerState<_ReportResponseSheet> {
  String _reason = kContentReportReasons.first;
  final TextEditingController _note = TextEditingController();
  bool _includeExcerpt = true;
  bool _submitting = false;
  ReportSubmitResult? _result;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    final env = ref.read(environmentProvider);
    final user = ref.read(authUserProvider);
    final service =
        env.contentReportService ?? ContentReportService(db: env.db);
    final result = await service.submit(
      reason: _reason,
      note: _note.text,
      modelId: widget.modelId,
      modelName: widget.modelName,
      includeExcerpt: _includeExcerpt,
      responseText: widget.responseText,
      userPromptText: widget.userPromptText,
      appVersion: env.versionLabel,
      uid: user?.uid,
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _result = result;
    });
  }

  Future<void> _share(ContentReport report) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: report.toShareText(),
          subject: 'MobiMind AI Content Report',
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showAppSnack(context, 'Sharing is not available right now.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final result = _result;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 16, 10),
              child: Row(
                children: [
                  Icon(Icons.flag_outlined, color: colors.accent, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      result == null ? 'Report AI response' : 'Report received',
                      style: context.texts.headlineSmall,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: colors.border),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                child: result != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InfoBanner(
                            tone: BannerTone.success,
                            icon: Icons.check_circle_outline_rounded,
                            message: result.uploadedToCloud
                                ? 'Thank you. Your report was submitted to the MobiMind team.'
                                : 'Saved on this device and queued to send automatically once online.',
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Report ID: ${result.report.id}',
                            style: context.texts.labelSmall?.copyWith(
                              fontFamily: AppTheme.fontMono,
                              color: colors.inkTertiary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: () => _share(result.report),
                            icon: const Icon(Icons.ios_share_rounded, size: 18),
                            label: const Text('Share a copy'),
                          ),
                          const SizedBox(height: 10),
                          FilledButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Done'),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Why are you reporting this reply from ${widget.modelName}?',
                            style: context.texts.bodyMedium?.copyWith(
                              color: colors.inkSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          RadioGroup<String>(
                            groupValue: _reason,
                            onChanged: (value) {
                              if (!_submitting && value != null) {
                                setState(() => _reason = value);
                              }
                            },
                            child: Column(
                              children: [
                                for (final reason in kContentReportReasons)
                                  RadioListTile<String>(
                                    value: reason,
                                    enabled: !_submitting,
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    activeColor: colors.accent,
                                    title: Text(
                                      reason,
                                      style: context.texts.bodyMedium,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _note,
                            maxLines: 3,
                            maxLength: 500,
                            enabled: !_submitting,
                            decoration: const InputDecoration(
                              labelText: 'Additional details (optional)',
                              hintText: 'Describe what went wrong…',
                            ),
                          ),
                          const SizedBox(height: 4),
                          CheckboxListTile(
                            value: _includeExcerpt,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: colors.accent,
                            title: Text(
                              'Include the flagged reply snippet',
                              style: context.texts.bodySmall?.copyWith(
                                color: colors.ink,
                              ),
                            ),
                            subtitle: Text(
                              'Only the short snippet and reason are sent — never your full chat history.',
                              style: context.texts.labelSmall?.copyWith(
                                color: colors.inkTertiary,
                              ),
                            ),
                            onChanged: _submitting
                                ? null
                                : (v) => setState(
                                      () => _includeExcerpt = v ?? true,
                                    ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: _submitting ? null : _submit,
                            icon: _submitting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded, size: 18),
                            label: Text(
                              _submitting ? 'Sending report…' : 'Submit report',
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
