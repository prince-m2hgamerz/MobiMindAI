import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/inference/llama_engine_service.dart';
import '../data/local/app_database.dart';
import '../data/local/db_mappers.dart';
import '../domain/chat/prompt_builder.dart';
import '../domain/chat/safety_filter.dart';
import '../domain/chat/thinking_parser.dart';
import '../domain/models/app_settings.dart';
import '../domain/models/chat_models.dart';
import '../domain/models/memory_estimator.dart';
import '../domain/models/model_info.dart';
import 'environment.dart';
import 'providers.dart';
import 'sync_controller.dart';

/// Synthetic message id used only while an assistant reply is streaming.
const String kStreamingMessageId = '__streaming__';

class ChatState {
  const ChatState({
    this.conversationId,
    this.conversation,
    this.messages = const [],
    this.streamingText = '',
    this.isThinking = false,
    this.isGenerating = false,
    this.isLoadingModel = false,
    this.error,
    this.lastStats,
  });

  final String? conversationId;
  final Conversation? conversation;

  /// Persisted, non-deleted messages for [conversationId].
  final List<ChatMessage> messages;
  final String streamingText;
  final bool isThinking;
  final bool isGenerating;
  final bool isLoadingModel;

  /// Transient, user-visible error (shown as a dismissible banner / snackbar).
  final String? error;

  /// Short generation stats for the most recent reply, e.g. "42 tokens · 6.1 tok/s".
  final String? lastStats;

  bool get hasConversation => conversationId != null && conversation != null;

  /// Persisted messages plus an in-progress assistant bubble when generating.
  List<ChatMessage> get displayMessages {
    if (!isGenerating) return messages;
    return [
      ...messages,
      ChatMessage(
        id: kStreamingMessageId,
        conversationId: conversationId ?? '',
        role: MessageRole.assistant,
        content: streamingText,
        createdAt: 0,
        updatedAt: 0,
        isStreaming: true,
      ),
    ];
  }

  ChatState copyWith({
    String? conversationId,
    Conversation? conversation,
    List<ChatMessage>? messages,
    String? streamingText,
    bool? isThinking,
    bool? isGenerating,
    bool? isLoadingModel,
    String? error,
    bool clearError = false,
    String? lastStats,
    bool clearStats = false,
  }) {
    return ChatState(
      conversationId: conversationId ?? this.conversationId,
      conversation: conversation ?? this.conversation,
      messages: messages ?? this.messages,
      streamingText: streamingText ?? this.streamingText,
      isThinking: isThinking ?? this.isThinking,
      isGenerating: isGenerating ?? this.isGenerating,
      isLoadingModel: isLoadingModel ?? this.isLoadingModel,
      error: clearError ? null : (error ?? this.error),
      lastStats: clearStats ? null : (lastStats ?? this.lastStats),
    );
  }
}

final chatProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);

/// Owns the active conversation, persists every message, and streams real
/// on-device generations from [LlamaEngineService].
class ChatController extends Notifier<ChatState> {
  static const _uuid = Uuid();

  StreamSubscription<List<MessageRow>>? _messageSub;
  int _openToken = 0;
  bool _initialized = false;
  bool _disposed = false;
  String? _generatingConversationId;
  StringBuffer _streamBuffer = StringBuffer();
  Timer? _streamFlushTimer;

  @override
  ChatState build() {
    if (!_initialized) {
      _initialized = true;
      ref.onDispose(() {
        _disposed = true;
        _streamFlushTimer?.cancel();
        _messageSub?.cancel();
      });
    }
    return const ChatState();
  }

  AppEnvironment get _env => ref.read(environmentProvider);

  void _updateViewing(String conversationId, ChatState Function(ChatState) fn) {
    if (_disposed || state.conversationId != conversationId) return;
    state = fn(state);
  }

  void _setError(String message) {
    if (_disposed) return;
    state = state.copyWith(error: message);
  }

  int _now() => DateTime.now().millisecondsSinceEpoch;

  // -------------------------------------------------------------------------
  // Conversation lifecycle
  // -------------------------------------------------------------------------

  /// Loads [id] and subscribes to its persisted messages.
  Future<void> openConversation(String id, {bool force = false}) async {
    if (_disposed) return;
    if (!force && state.conversationId == id && state.conversation != null) {
      return;
    }
    final env = _env;
    final token = ++_openToken;
    await _messageSub?.cancel();
    _messageSub = null;

    final row = await env.db.getConversation(id);
    final messageRows = row == null
        ? const <MessageRow>[]
        : await env.db.getActiveMessages(id);
    if (_disposed || token != _openToken) return;

    if (row == null) {
      state = const ChatState(
        error: 'This conversation is no longer available.',
      );
      return;
    }

    final generatingHere = _generatingConversationId == id;
    final loaded = env.engine.loaded;
    final expectedCtx = _expectedContext(env, row.modelId);
    final needsLoad =
        generatingHere &&
        (loaded == null ||
            loaded.modelId != row.modelId ||
            loaded.contextTokens != expectedCtx);

    _messageSub = env.db.watchMessages(id).listen((rows) {
      if (_disposed || state.conversationId != id) return;
      state = state.copyWith(
        messages: rows.map((r) => r.toDomain()).toList(growable: false),
      );
    });

    state = ChatState(
      conversationId: id,
      conversation: row.toDomain(),
      messages: messageRows.map((r) => r.toDomain()).toList(growable: false),
      isGenerating: generatingHere,
      isLoadingModel: needsLoad,
      streamingText: generatingHere ? _streamBuffer.toString() : '',
    );
  }

  /// Stops viewing [id]. Any in-flight reply for it is cancelled, while the
  /// partial text already produced is still persisted by the running worker.
  Future<void> detachConversation(String id) async {
    if (_disposed || state.conversationId != id) return;
    _openToken++;
    final sub = _messageSub;
    _messageSub = null;
    await sub?.cancel();
    if (_generatingConversationId == id) {
      unawaited(_env.engine.cancelGeneration());
    }
    if (_disposed) return;
    state = const ChatState();
  }

  int? _expectedContext(AppEnvironment env, String modelId) {
    final info = env.catalog.models
        .where((m) => m.id == modelId)
        .firstOrNull;
    if (info == null) return null;
    final settings = ref.read(settingsProvider);
    return MemoryEstimator.chooseRuntimeContext(
      info,
      ref.read(deviceProfileProvider),
      contextPreference: settings.contextLength,
    );
  }

  /// Picks the selected installed model, falling back to the most recently
  /// installed one when nothing valid is selected.
  Future<(InstalledModel, ModelInfo)?> _resolveSelectedModel(
    AppEnvironment env,
    AppSettings settings,
  ) async {
    final rows = await env.db.getInstalledModels();
    if (rows.isEmpty) return null;
    InstalledModelRow? chosen;
    for (final row in rows) {
      if (row.id == settings.selectedModelId) {
        chosen = row;
        break;
      }
    }
    chosen ??= rows.first;
    ModelInfo? info;
    for (final model in env.catalog.models) {
      if (model.id == chosen.id) {
        info = model;
        break;
      }
    }
    if (info == null) return null;
    if (settings.selectedModelId != chosen.id) {
      await ref.read(settingsProvider.notifier).selectModel(chosen.id);
    }
    return (chosen.toDomain(), info);
  }

  Future<int> _nextCreatedAt(String conversationId, int nowMs) async {
    final rows = await _env.db.getActiveMessages(conversationId);
    if (rows.isEmpty) return nowMs;
    final last = rows.last.createdAt;
    return nowMs > last ? nowMs : last + 1;
  }

  Future<void> _insertAssistant({
    required String conversationId,
    required String modelId,
    required String content,
    required bool isError,
    int? tokenCount,
  }) async {
    final env = _env;
    final now = _now();
    final createdAt = await _nextCreatedAt(conversationId, now);
    await env.db.upsertMessage(
      MessagesCompanion.insert(
        id: _uuid.v4(),
        conversationId: conversationId,
        role: MessageRole.assistant.wireName,
        content: content,
        modelId: Value(modelId),
        tokenCount: Value(tokenCount),
        createdAt: createdAt,
        updatedAt: createdAt,
        isError: Value(isError),
      ),
    );
    await env.db.touchConversation(conversationId, createdAt);
  }

  // -------------------------------------------------------------------------
  // Public actions
  // -------------------------------------------------------------------------

  /// Creates a new conversation with the selected model, stores [text] and
  /// starts generating. Returns the new conversation id, or null on failure
  /// (with [ChatState.error] populated).
  Future<String?> createAndSend(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _disposed) return null;
    if (_generatingConversationId != null) {
      _setError('Please wait for the current response to finish first.');
      return null;
    }
    final env = _env;
    final settings = ref.read(settingsProvider);
    final resolved = await _resolveSelectedModel(env, settings);
    if (resolved == null) {
      _setError(
        'No AI model is installed yet. Open AI Models and download a model to start chatting.',
      );
      return null;
    }
    final (model, _) = resolved;
    final now = _now();
    final conversationId = _uuid.v4();
    final userId = _uuid.v4();
    await env.db.upsertConversation(
      ConversationsCompanion.insert(
        id: conversationId,
        title: makeConversationTitle(trimmed),
        modelId: model.id,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await env.db.upsertMessage(
      MessagesCompanion.insert(
        id: userId,
        conversationId: conversationId,
        role: MessageRole.user.wireName,
        content: trimmed,
        modelId: Value(model.id),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await openConversation(conversationId, force: true);
    unawaited(_runGeneration(conversationId));
    return conversationId;
  }

  /// Appends a user message to the active conversation and generates a reply.
  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    final conversationId = state.conversationId;
    final conversation = state.conversation;
    if (trimmed.isEmpty || conversationId == null || conversation == null) {
      return;
    }
    if (_generatingConversationId != null) {
      _setError('Please wait for the current response to finish first.');
      return;
    }
    final env = _env;
    final now = _now();
    final createdAt = await _nextCreatedAt(conversationId, now);
    await env.db.upsertMessage(
      MessagesCompanion.insert(
        id: _uuid.v4(),
        conversationId: conversationId,
        role: MessageRole.user.wireName,
        content: trimmed,
        modelId: Value(conversation.modelId),
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
    );
    await env.db.touchConversation(conversationId, createdAt);
    if (_disposed || state.conversationId != conversationId) return;
    ref.read(syncProvider.notifier).scheduleSync();
    state = state.copyWith(clearError: true);
    unawaited(_runGeneration(conversationId));
  }

  /// Cancels the in-flight reply. Partial text is kept and saved.
  Future<void> stopGeneration() async {
    await _env.engine.cancelGeneration();
  }

  /// Removes trailing assistant/error replies and regenerates the last answer.
  Future<void> regenerateLast() async {
    final conversationId = state.conversationId;
    if (conversationId == null) return;
    if (_generatingConversationId != null) {
      _setError('Please wait for the current response to finish first.');
      return;
    }
    final env = _env;
    final rows = await env.db.getActiveMessages(conversationId);
    final toDelete = <String>[];
    for (var i = rows.length - 1; i >= 0; i--) {
      final row = rows[i];
      final isUser = row.role == MessageRole.user.wireName && !row.isError;
      if (isUser) break;
      toDelete.add(row.id);
    }
    if (toDelete.isNotEmpty) {
      final now = _now();
      await env.db.softDeleteMessages(toDelete, now);
      await env.db.touchConversation(conversationId, now);
    }
    final remaining = await env.db.getActiveMessages(conversationId);
    if (remaining.isEmpty ||
        remaining.last.role != MessageRole.user.wireName ||
        remaining.last.isError) {
      _setError('There is no user message to regenerate from.');
      return;
    }
    if (_disposed || state.conversationId != conversationId) return;
    ref.read(syncProvider.notifier).scheduleSync();
    state = state.copyWith(clearError: true);
    unawaited(_runGeneration(conversationId));
  }

  /// Replaces a user message with [newText] and regenerates everything after it.
  Future<void> editAndResend(String messageId, String newText) async {
    final trimmed = newText.trim();
    final conversationId = state.conversationId;
    if (trimmed.isEmpty || conversationId == null) return;
    if (_generatingConversationId != null) {
      _setError('Please wait for the current response to finish first.');
      return;
    }
    ChatMessage? target;
    for (final m in state.messages) {
      if (m.id == messageId) {
        target = m;
        break;
      }
    }
    if (target == null || target.role != MessageRole.user) return;

    final env = _env;
    final now = _now();
    await env.db.softDeleteMessagesFrom(conversationId, target.createdAt, now);
    await env.db.upsertMessage(
      MessagesCompanion.insert(
        id: target.id,
        conversationId: conversationId,
        role: MessageRole.user.wireName,
        content: trimmed,
        modelId: Value(target.modelId),
        createdAt: target.createdAt,
        updatedAt: now,
        isError: const Value(false),
      ),
    );
    await env.db.touchConversation(conversationId, now);
    if (_disposed || state.conversationId != conversationId) return;
    ref.read(syncProvider.notifier).scheduleSync();
    state = state.copyWith(clearError: true);
    unawaited(_runGeneration(conversationId));
  }

  void clearError() {
    if (_disposed || state.error == null) return;
    state = state.copyWith(clearError: true);
  }

  Future<void> renameConversation(String conversationId, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final now = _now();
    await _env.db.renameConversation(conversationId, trimmed, now);
    ref.read(syncProvider.notifier).scheduleSync();
    if (!_disposed &&
        state.conversationId == conversationId &&
        state.conversation != null) {
      final current = state.conversation!;
      state = state.copyWith(
        conversation: Conversation(
          id: current.id,
          title: trimmed,
          modelId: current.modelId,
          systemPrompt: current.systemPrompt,
          createdAt: current.createdAt,
          updatedAt: now,
        ),
      );
    }
  }

  Future<void> deleteConversation(String conversationId) async {
    final env = _env;
    if (_generatingConversationId == conversationId) {
      await env.engine.cancelGeneration();
    }
    if (state.conversationId == conversationId) {
      await detachConversation(conversationId);
    }
    await env.db.softDeleteConversation(conversationId, _now());
    ref.read(syncProvider.notifier).scheduleSync();
  }

  Future<int> deleteAllConversations() async {
    final env = _env;
    if (_generatingConversationId != null) {
      await env.engine.cancelGeneration();
    }
    if (state.conversationId != null) {
      await detachConversation(state.conversationId!);
    }
    final count = await env.db.softDeleteAllConversations(_now());
    if (count > 0) ref.read(syncProvider.notifier).scheduleSync();
    return count;
  }

  // -------------------------------------------------------------------------
  // Generation
  // -------------------------------------------------------------------------

  Future<void> _runGeneration(String conversationId) async {
    if (_generatingConversationId != null || _disposed) return;
    final env = _env;
    final settings = ref.read(settingsProvider);
    final device = ref.read(deviceProfileProvider);

    final conversationRow = await env.db.getConversationAny(conversationId);
    if (conversationRow == null) return;
    final installedRow = await env.db.getInstalledModel(
      conversationRow.modelId,
    );
    ModelInfo? info;
    for (final model in env.catalog.models) {
      if (model.id == conversationRow.modelId) {
        info = model;
        break;
      }
    }

    if (installedRow == null || info == null) {
      await _insertAssistant(
        conversationId: conversationId,
        modelId: conversationRow.modelId,
        content:
            'The model used by this chat is no longer installed. '
            'Install it again from Installed Models, or start a new chat with another model.',
        isError: true,
      );
      if (state.conversationId == conversationId) {
        final rows = await env.db.getActiveMessages(conversationId);
        _updateViewing(
          conversationId,
          (s) => s.copyWith(
            messages: rows.map((r) => r.toDomain()).toList(growable: false),
            isGenerating: false,
          ),
        );
      }
      return;
    }

    final installed = installedRow.toDomain();
    final loaded = env.engine.loaded;
    final expectedCtx = MemoryEstimator.chooseRuntimeContext(
      info,
      device,
      contextPreference: settings.contextLength,
    );
    final needsLoad =
        loaded == null ||
        loaded.modelId != installed.id ||
        loaded.contextTokens != expectedCtx;

    _generatingConversationId = conversationId;
    _streamBuffer = StringBuffer();
    _updateViewing(
      conversationId,
      (s) => s.copyWith(
        isGenerating: true,
        isLoadingModel: needsLoad,
        streamingText: '',
        clearError: true,
        clearStats: true,
      ),
    );

    var finishedNormally = false;
    try {
      final historyRows = await env.db.getActiveMessages(conversationId);
      final latestUserText = historyRows
          .lastWhere(
            (r) => r.role == MessageRole.user.wireName && !r.isError,
            orElse: () => historyRows.last,
          )
          .content;
      final inputSafety = SafetyFilter.checkInput(latestUserText);
      if (!inputSafety.allowed) {
        await _insertAssistant(
          conversationId: conversationId,
          modelId: installed.id,
          content:
              inputSafety.refusalMessage ??
              'I can’t help with that request.',
          isError: false,
        );
        finishedNormally = true;
        await _finishGeneration(conversationId);
        return;
      }

      await env.engine.ensureLoaded(
        model: installed,
        info: info,
        device: device,
        contextPreference: settings.contextLength,
      );

      final prompt = buildChatPrompt(
        systemPrompt: settings.systemPrompt,
        history: historyRows.map((r) => r.toDomain()),
      );
      final hasUser = prompt.any((m) => m['role'] == 'user');
      if (!hasUser) {
        throw EngineException('There is no message to respond to.');
      }

      final stream = env.engine.generate(
        messages: prompt,
        params: settings.generationParams,
        modelFamily: info.family,
      );

      GenerationDoneEvent? done;
      void flushStream() {
        _streamFlushTimer?.cancel();
        _streamFlushTimer = null;
        if (_disposed) return;
        _updateViewing(
          conversationId,
          (s) => s.copyWith(
            streamingText: _streamBuffer.toString(),
            isThinking: false,
            isLoadingModel: false,
          ),
        );
      }

      await for (final event in stream) {
        if (_disposed) break;
        if (event is GenerationThinkingEvent) {
          _streamFlushTimer?.cancel();
          _streamFlushTimer = null;
          _updateViewing(
            conversationId,
            (s) => s.copyWith(
              isThinking: event.isActive,
              isLoadingModel: false,
            ),
          );
        } else if (event is GenerationTokenEvent) {
          final wasEmpty = _streamBuffer.isEmpty;
          _streamBuffer.write(event.text);
          // Show the very first visible chunk immediately, then batch UI
          // updates at ~20 Hz so Markdown parsing never causes jank.
          if (wasEmpty) {
            flushStream();
          } else {
            _streamFlushTimer ??= Timer(
              const Duration(milliseconds: 48),
              flushStream,
            );
          }
        } else if (event is GenerationDoneEvent) {
          done = event;
        }
      }
      _streamFlushTimer?.cancel();
      _streamFlushTimer = null;

      final fullText = stripThinkingBlocks(_streamBuffer.toString());
      if (done == null) {
        throw EngineException('Generation ended unexpectedly. Please try again.');
      }

      if (done.isError) {
        await _insertAssistant(
          conversationId: conversationId,
          modelId: installed.id,
          content: done.error ?? 'Generation failed on this device.',
          isError: true,
        );
        finishedNormally = true;
        await _finishGeneration(conversationId);
        return;
      }

      final stats = _formatStats(done);
      if (fullText.trim().isEmpty) {
        finishedNormally = true;
        final isThinkingModel = isThinkingModelFamily(info.family);
        if (done.finishReason == 'thinking_exhausted') {
          await _insertAssistant(
            conversationId: conversationId,
            modelId: installed.id,
            content:
                '${installed.name} finished inside a reasoning block without '
                'producing a final answer. Try raising Max response tokens in '
                'Settings → Generation, or switch to a direct-answer model '
                'such as Qwen2.5, Gemma 3, Llama 3.2, or SmolLM2.',
            isError: true,
          );
          await _finishGeneration(conversationId, stats: stats);
          return;
        }
        await _finishGeneration(
          conversationId,
          stats: stats,
          transientError: done.finishReason == 'stopped'
              ? 'Generation stopped before any text was produced.'
              : isThinkingModel
              ? '${installed.name} returned only an empty reasoning block. '
                    'Try regenerating, raising Max response tokens, or using '
                    'a direct-answer model (Qwen2.5, Gemma 3, or Llama 3.2).'
              : 'The model returned an empty response. Try again or adjust the generation settings.',
        );
        return;
      }

      final outputSafety = SafetyFilter.checkOutput(fullText);
      final safeText = outputSafety.allowed
          ? fullText
          : (outputSafety.refusalMessage ??
                'This reply was blocked by MobiMind’s on-device safety filter.');
      if (done.generatedTokens >= 8 && done.tokensPerSecond > 0) {
        unawaited(
          ref.read(settingsProvider.notifier).recordMeasuredTps(
                done.tokensPerSecond,
              ),
        );
      }

      await _insertAssistant(
        conversationId: conversationId,
        modelId: installed.id,
        content: safeText,
        isError: false,
        tokenCount: done.generatedTokens > 0 ? done.generatedTokens : null,
      );
      finishedNormally = true;
      await _finishGeneration(conversationId, stats: stats);
    } catch (e) {
      final message = e is EngineException
          ? e.message
          : 'Generation failed: $e';
      var persisted = false;
      try {
        await _insertAssistant(
          conversationId: conversationId,
          modelId: installed.id,
          content: message,
          isError: true,
        );
        persisted = true;
      } catch (_) {
        // If persisting the error fails, still surface it transiently below.
      }
      finishedNormally = true;
      await _finishGeneration(
        conversationId,
        transientError: persisted ? null : message,
      );
    } finally {
      if (!finishedNormally) {
        _streamFlushTimer?.cancel();
        _streamFlushTimer = null;
        if (_generatingConversationId == conversationId) {
          _generatingConversationId = null;
        }
        _streamBuffer = StringBuffer();
        _updateViewing(
          conversationId,
          (s) => s.copyWith(
            isGenerating: false,
            isThinking: false,
            isLoadingModel: false,
            streamingText: '',
          ),
        );
      }
    }
  }

  String? _formatStats(GenerationDoneEvent done) {
    if (done.generatedTokens <= 0) return null;
    final trimNote = done.trimmedTurns > 0
        ? ' · ${done.trimmedTurns} older ${done.trimmedTurns == 1 ? 'turn' : 'turns'} trimmed'
        : '';
    if (done.elapsedMs <= 0) return '${done.generatedTokens} tokens$trimNote';
    final tps = done.tokensPerSecond;
    return '${done.generatedTokens} tokens · ${tps.toStringAsFixed(1)} tok/s$trimNote';
  }

  Future<void> _finishGeneration(
    String conversationId, {
    String? stats,
    String? transientError,
  }) async {
    if (_generatingConversationId == conversationId) {
      _generatingConversationId = null;
    }
    _streamBuffer = StringBuffer();
    if (_disposed || state.conversationId != conversationId) return;
    List<ChatMessage> messages = state.messages;
    try {
      final rows = await _env.db.getActiveMessages(conversationId);
      messages = rows.map((r) => r.toDomain()).toList(growable: false);
    } catch (_) {
      // Keep the messages we already have if the refresh fails.
    }
    if (_disposed || state.conversationId != conversationId) return;
    ref.read(syncProvider.notifier).scheduleSync();
    state = state.copyWith(
      messages: messages,
      isGenerating: false,
      isThinking: false,
      isLoadingModel: false,
      streamingText: '',
      lastStats: stats,
      clearStats: stats == null,
      error: transientError,
      clearError: transientError == null,
    );
  }
}
