import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:ffi/ffi.dart';

import '../../domain/chat/prompt_builder.dart';
import '../../domain/chat/thinking_parser.dart';
import 'llama_bindings.dart';

/// Entry point for the long-lived inference isolate.
///
/// The isolate owns every llama.cpp pointer. The UI isolate only receives a
/// numeric engine address so it can call `mm_cancel` from another thread while
/// generation is blocking the worker.
void llamaWorkerMain(SendPort mainSend) {
  final inbox = ReceivePort();
  mainSend.send(inbox.sendPort);
  final runtime = _WorkerRuntime(mainSend);
  inbox.listen((raw) {
    if (raw is! Map) return;
    final message = Map<String, dynamic>.from(raw);
    runtime.handle(message).catchError((Object error, StackTrace stack) {
      final type = message['cmd'] == 'load' ? 'loadResult' : 'done';
      mainSend.send({
        'type': type,
        'requestId': message['requestId'],
        'ok': false,
        'error': 'Worker error: $error',
        'finishReason': 'error',
        'errorKind': 'engine',
      });
    });
  });
}

class _WorkerRuntime {
  _WorkerRuntime(this._mainSend);

  final SendPort _mainSend;
  LlamaBindings? _bindings;
  Pointer<Void>? _model;
  Pointer<Void>? _engine;
  int _nCtx = 0;

  Future<void> handle(Map<String, dynamic> message) async {
    switch (message['cmd']) {
      case 'load':
        _handleLoad(message);
      case 'generate':
        _handleGenerate(message);
      case 'unload':
        _handleUnload(message);
      case 'shutdown':
        _handleUnload(message);
      default:
        _mainSend.send({
          'type': 'error',
          'error': 'Unknown worker command: ${message['cmd']}',
        });
    }
  }

  LlamaBindings _ensureBindings() {
    final existing = _bindings;
    if (existing != null) return existing;
    final b = LlamaBindings.open();
    b.backendInit();
    _bindings = b;
    return b;
  }

  void _freeEngineAndModel() {
    final b = _bindings;
    if (b != null) {
      final e = _engine;
      if (e != null) {
        b.engineFree(e);
      }
      final m = _model;
      if (m != null) {
        b.modelFree(m);
      }
    }
    _engine = null;
    _model = null;
    _nCtx = 0;
  }

  void _handleLoad(Map<String, dynamic> message) {
    final requestId = message['requestId'];
    final path = message['path'] as String? ?? '';
    final nCtxRequested = (message['nCtx'] as num?)?.toInt() ?? 2048;
    final nBatchRequested = (message['nBatch'] as num?)?.toInt() ?? 256;
    final nThreads = (message['nThreads'] as num?)?.toInt() ?? 2;
    final started = DateTime.now();

    Pointer<Utf8> errPtr = nullptr;
    Pointer<Utf8> pathPtr = nullptr;
    try {
      final b = _ensureBindings();
      _freeEngineAndModel();

      errPtr = calloc<Uint8>(512).cast<Utf8>();
      pathPtr = path.toNativeUtf8();

      // load_mode 1 = mmap. Weights stay backed by the file and are paged in
      // on demand, which avoids doubling resident memory during load.
      final model = b.modelLoad(pathPtr, 0, 1, errPtr, 512);
      if (model == nullptr) {
        _mainSend.send({
          'type': 'loadResult',
          'requestId': requestId,
          'ok': false,
          'errorKind': 'load',
          'error': readNativeError(errPtr, 512).isNotEmpty
              ? readNativeError(errPtr, 512)
              : 'Could not load GGUF model (unsupported architecture, corrupt file, or not enough memory)',
        });
        return;
      }

      final nBatch = nBatchRequested.clamp(32, math.max(32, nCtxRequested)).toInt();
      Pointer<Void>? engine;
      String? engineError;
      // Try automatic flash attention first, then fall back to disabled.
      for (final flash in const [-1, 0]) {
        final created = b.engineCreate(
          model,
          nCtxRequested,
          nBatch,
          nThreads,
          nThreads,
          flash,
          errPtr,
          512,
        );
        if (created != nullptr) {
          engine = created;
          break;
        }
        engineError = readNativeError(errPtr, 512);
      }
      if (engine == null) {
        b.modelFree(model);
        _mainSend.send({
          'type': 'loadResult',
          'requestId': requestId,
          'ok': false,
          'errorKind': 'context',
          'error': engineError == null || engineError.isEmpty
              ? 'Could not create inference context (not enough memory for this context size)'
              : engineError,
        });
        return;
      }

      _model = model;
      _engine = engine;
      _nCtx = b.engineNCtx(engine);
      final elapsed = DateTime.now().difference(started).inMilliseconds;
      _mainSend.send({
        'type': 'loadResult',
        'requestId': requestId,
        'ok': true,
        'engineAddress': engine.address,
        'contextTokens': _nCtx,
        'description': b.modelDesc(model).toDartString(),
        'chatTemplate': b.modelChatTemplate(model).toDartString(),
        'contextTrain': b.modelNCtxTrain(model),
        'parameters': b.modelNParams(model),
        'modelSizeBytes': b.modelSize(model),
        'loadTimeMs': elapsed,
        'gpuOffload': b.gpuOffloadSupported() == 1,
      });
    } catch (e) {
      _freeEngineAndModel();
      _mainSend.send({
        'type': 'loadResult',
        'requestId': requestId,
        'ok': false,
        'errorKind': 'engine',
        'error': 'Could not load native inference engine: $e',
      });
    } finally {
      if (errPtr != nullptr) calloc.free(errPtr);
      if (pathPtr != nullptr) calloc.free(pathPtr);
    }
  }

  void _handleUnload(Map<String, dynamic> message) {
    _freeEngineAndModel();
    _mainSend.send({
      'type': 'unloadResult',
      'requestId': message['requestId'],
      'ok': true,
    });
  }

  void _handleGenerate(Map<String, dynamic> message) {
    final requestId = message['requestId'];
    final b = _bindings;
    final model = _model;
    final engine = _engine;
    if (b == null || model == null || engine == null) {
      _sendError(requestId, 'No model is loaded. Load a model first.');
      return;
    }

    final rawMessages = (message['messages'] as List<dynamic>? ?? const []);
    final baseMessages = rawMessages
        .whereType<List<dynamic>>()
        .map((m) => <String>[
          m.isNotEmpty ? '${m[0]}' : 'user',
          m.length > 1 ? '${m[1]}' : '',
        ])
        .toList();
    final params = Map<String, dynamic>.from(
      message['params'] as Map? ?? const {},
    );
    final maxTokens = (params['maxTokens'] as num?)?.toInt() ?? 512;
    final temperature = (params['temperature'] as num?)?.toDouble() ?? 0.7;
    final topP = (params['topP'] as num?)?.toDouble() ?? 0.9;
    final topK = (params['topK'] as num?)?.toInt() ?? 40;
    final minP = (params['minP'] as num?)?.toDouble() ?? 0.05;
    final repeatPenalty = (params['repeatPenalty'] as num?)?.toDouble() ?? 1.1;
    final repeatLastN = (params['repeatLastN'] as num?)?.toInt() ?? 64;
    final seed = (params['seed'] as num?)?.toInt() ?? 0;
    final modelFamily = (message['modelFamily'] as String? ?? '').trim();
    final familyLower = modelFamily.toLowerCase();
    final disableThinking =
        message['disableThinking'] == true || isThinkingModelFamily(modelFamily);

    List<List<String>> buildAttemptMessages({required bool rescueMode}) {
      final copy = baseMessages.map((m) => <String>[m[0], m[1]]).toList();
      if (copy.isEmpty) return copy;

      if (rescueMode) {
        // Rescue pass after an empty `<think> </think>` or exhausted reasoning
        // turn: omit `/no_think` (which confuses tiny quantized Qwen3 models
        // into emitting EOG right after `</think>`) and instruct direct plain
        // output in the system turn.
        const directive =
            'Important: Answer the user\'s question directly in plain text right away. '
            'Do not emit <think> or </think> tags.';
        if (copy.first[0] == 'system') {
          copy[0] = ['system', '${copy.first[1]}\n\n$directive'];
        } else {
          copy.insert(0, ['system', directive]);
        }
        return copy;
      }

      if (disableThinking) {
        if (familyLower == 'smollm3') {
          // SmolLM3 controls thinking via `/no_think` in the system prompt.
          if (copy.first[0] == 'system') {
            if (!copy.first[1].toLowerCase().contains('/no_think')) {
              copy[0] = ['system', '/no_think\n${copy.first[1]}'];
            }
          } else {
            copy.insert(0, ['system', '/no_think']);
          }
        } else if (familyLower == 'qwen3') {
          // Qwen3 non-thinking soft switch.
          final last = copy.length - 1;
          if (copy[last][0] == 'user' &&
              !copy[last][1].toLowerCase().contains('/no_think')) {
            copy[last] = [copy[last][0], '${copy[last][1]}\n/no_think'];
          }
        }
      }
      return copy;
    }

    Pointer<Utf8> errPtr = calloc<Uint8>(512).cast<Utf8>();
    try {
      final maxAttempts = disableThinking ? 2 : 1;
      var totalPromptTokens = 0;
      var totalGeneratedTokens = 0;
      var totalElapsedMs = 0;
      var finalFinishReason = 'error';
      String? finalError;
      String? finalReasoning;
      var trimmedTurns = 0;

      for (var attemptIdx = 0; attemptIdx < maxAttempts; attemptIdx++) {
        final rescueMode = attemptIdx > 0;
        var messages = buildAttemptMessages(rescueMode: rescueMode);

        // Tune sampling on thinking families for non-thinking mode so min_p /
        // repeat_penalty don't suppress tokens immediately after `</think>`.
        final effTemp = rescueMode
            ? math.max(temperature, 0.75)
            : temperature;
        final effTopP = disableThinking && !rescueMode
            ? math.min(topP, 0.85)
            : topP;
        final effTopK = disableThinking && !rescueMode && topK > 0
            ? math.min(topK, 20)
            : topK;
        final effMinP = disableThinking || rescueMode ? 0.0 : minP;
        final effRepeatPenalty = rescueMode ? 1.0 : repeatPenalty;
        final effSeed = rescueMode ? (seed + 9973) & 0x7fffffff : seed;

        // Tokenize with the model's own template, trimming oldest turns if needed.
        List<int>? tokens;
        String? tokenizeError;
        var attemptTrimmed = 0;
        for (var trimAttempt = 0; trimAttempt < 12; trimAttempt++) {
          if (messages.isEmpty) {
            tokenizeError = 'Prompt is empty';
            break;
          }
          final sized = _tokenize(b, model, messages, nullptr, 0, errPtr);
          if (sized == -1) {
            final msg = readNativeError(errPtr, 512);
            tokenizeError = msg.isEmpty ? 'Could not format the chat prompt' : msg;
            break;
          }
          final needed = sized < 0 ? -sized : sized;
          if (needed <= 0) {
            tokenizeError = 'The prompt produced no tokens';
            break;
          }
          final buffer = calloc<Int32>(needed);
          var count = _tokenize(b, model, messages, buffer, needed, errPtr);
          if (count < 0) {
            final retryNeeded = -count;
            if (retryNeeded > needed && retryNeeded < 4 * needed + 1024) {
              calloc.free(buffer);
              final bigger = calloc<Int32>(retryNeeded);
              count = _tokenize(b, model, messages, bigger, retryNeeded, errPtr);
              if (count > 0) {
                tokens = [for (var i = 0; i < count; i++) bigger[i]];
              } else {
                final msg = readNativeError(errPtr, 512);
                tokenizeError = msg.isEmpty ? 'Could not tokenize the prompt' : msg;
              }
              calloc.free(bigger);
            } else {
              final msg = readNativeError(errPtr, 512);
              tokenizeError = msg.isEmpty ? 'Could not tokenize the prompt' : msg;
              calloc.free(buffer);
            }
          } else {
            tokens = [for (var i = 0; i < count; i++) buffer[i]];
            calloc.free(buffer);
          }

          if (tokens == null) break;

          final nPromptNow = tokens.length;
          final room = _nCtx - nPromptNow;
          // Reserve enough room for a useful answer while keeping multi-turn
          // history intact (up to 1/4 of context, capped at 128..maxTokens).
          final desiredRoom = math.min(maxTokens, math.max(128, _nCtx ~/ 4));
          if (room >= desiredRoom) {
            break;
          }
          tokens = null;
          if (!trimOldestPromptTurn(messages)) {
            tokenizeError =
                'This conversation is too long for the model\'s context window. Start a new chat or raise context length.';
            break;
          }
          attemptTrimmed++;
        }
        trimmedTurns = math.max(trimmedTurns, attemptTrimmed);

        if (tokens == null || tokens.isEmpty) {
          if (rescueMode) {
            break;
          }
          _sendError(
            requestId,
            tokenizeError ?? 'Prompt does not fit in the context window',
          );
          return;
        }
        final nPrompt = tokens.length;
        final maxNew = math.min(maxTokens, _nCtx - nPrompt);
        if (maxNew <= 0) {
          if (rescueMode) break;
          _sendError(requestId, 'Prompt fills the entire context window.');
          return;
        }

        final promptPtr = calloc<Int32>(nPrompt);
        final outPrompt = calloc<Int32>();
        final outGenerated = calloc<Int32>();

        final rawBuffer = StringBuffer();
        var emittedAnswerLen = 0;
        var emittedThinkingLen = 0;
        var lastThinkingActive = false;
        var sawAngleBracket = false;
        var lastEmitMs = 0;

        void emitFiltered({required bool complete}) {
          final currentRaw = rawBuffer.toString();
          // O(1) fast path for direct-answer models that never emit `<think>`.
          if (!sawAngleBracket && !currentRaw.contains('<')) {
            if (currentRaw.length > emittedAnswerLen) {
              final delta = currentRaw.substring(emittedAnswerLen);
              emittedAnswerLen = currentRaw.length;
              if (delta.isNotEmpty) {
                _mainSend.send({
                  'type': 'token',
                  'requestId': requestId,
                  'text': delta,
                });
              }
            }
            return;
          }
          sawAngleBracket = true;
          final parsed = parseThinkingResponse(
            currentRaw,
            isComplete: complete,
          );
          if (parsed.thinking.length != emittedThinkingLen ||
              parsed.isInsideThinking != lastThinkingActive) {
            emittedThinkingLen = parsed.thinking.length;
            lastThinkingActive = parsed.isInsideThinking;
            if (parsed.hasThinking || parsed.isInsideThinking) {
              _mainSend.send({
                'type': 'thinking',
                'requestId': requestId,
                'text': parsed.thinking,
                'active': !complete && parsed.isInsideThinking,
              });
            }
          }
          if (parsed.answer.length > emittedAnswerLen) {
            final delta = parsed.answer.substring(emittedAnswerLen);
            emittedAnswerLen = parsed.answer.length;
            if (delta.isNotEmpty) {
              _mainSend.send({
                'type': 'token',
                'requestId': requestId,
                'text': delta,
              });
            }
          }
        }

        final sink = _ForwardStringSink((text) {
          if (text.isEmpty) return;
          rawBuffer.write(text);
          if (text.contains('<') || text.contains('>')) {
            sawAngleBracket = true;
          }
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          if (!sawAngleBracket || nowMs - lastEmitMs >= 24) {
            lastEmitMs = nowMs;
            emitFiltered(complete: false);
          }
        });
        final byteSink = utf8.decoder.startChunkedConversion(
          StringConversionSink.fromStringSink(sink),
        );

        final callback = NativeCallable<PieceCallbackNative>.isolateLocal((
          Pointer<Uint8> piece,
          int len,
          int tokenId,
          Pointer<Void> userData,
        ) {
          if (len > 0 && piece != nullptr) {
            byteSink.add(piece.asTypedList(len));
          }
          return 1;
        }, exceptionalReturn: 0);

        int rc;
        int elapsedMs;
        try {
          for (var i = 0; i < nPrompt; i++) {
            promptPtr[i] = tokens[i];
          }
          final started = DateTime.now();
          rc = b.generate(
            engine,
            promptPtr,
            nPrompt,
            maxNew,
            effTemp,
            effTopP,
            effTopK,
            effMinP,
            effRepeatPenalty,
            repeatLastN,
            effSeed,
            callback.nativeFunction,
            nullptr,
            outPrompt,
            outGenerated,
            errPtr,
            512,
          );
          elapsedMs = DateTime.now().difference(started).inMilliseconds;
        } finally {
          callback.close();
          byteSink.close();
          calloc.free(promptPtr);
        }

        emitFiltered(complete: true);
        final finalParsed = parseThinkingResponse(
          rawBuffer.toString(),
          isComplete: true,
        );

        totalPromptTokens = outPrompt.value;
        totalGeneratedTokens += outGenerated.value;
        totalElapsedMs += elapsedMs;
        calloc.free(outPrompt);
        calloc.free(outGenerated);

        if (rc == 0) {
          finalFinishReason = 'eog';
          finalError = null;
        } else if (rc == 1) {
          finalFinishReason = 'stopped';
          finalError = null;
        } else if (rc == 2) {
          finalFinishReason = 'length';
          finalError = null;
        } else {
          finalFinishReason = 'error';
          final native = readNativeError(errPtr, 512);
          finalError = native.isNotEmpty
              ? native
              : switch (rc) {
                  -1 => 'An inference is already running on this engine',
                  -2 => 'Prompt is empty or does not fit in the context window',
                  -4 => 'Could not initialize the sampler',
                  _ => 'Model evaluation failed (out of memory or incompatible model)',
                };
        }

        if (finalParsed.hasThinking) {
          finalReasoning = finalParsed.thinking;
        }

        // Stop retrying if user cancelled, error happened, or we got real text.
        if (finalFinishReason == 'stopped' ||
            finalFinishReason == 'error' ||
            finalParsed.hasAnswer) {
          break;
        }

        // If the model emitted only `<think> </think>` or spent the whole token
        // budget thinking, attempt a rescue pass when allowed.
        if (attemptIdx + 1 < maxAttempts) {
          continue;
        }

        // Exhausted retries without any visible answer.
        if (finalParsed.sawThinkTag) {
          finalFinishReason = 'thinking_exhausted';
        }
      }

      _mainSend.send({
        'type': 'done',
        'requestId': requestId,
        'finishReason': finalFinishReason,
        'promptTokens': totalPromptTokens,
        'generatedTokens': totalGeneratedTokens,
        'elapsedMs': totalElapsedMs,
        'error': finalError,
        'reasoning': finalReasoning,
        'trimmedTurns': trimmedTurns,
      });
    } catch (e) {
      _sendError(requestId, 'Generation failed: $e');
    } finally {
      if (errPtr != nullptr) calloc.free(errPtr);
    }
  }

  void _sendError(dynamic requestId, String message) {
    _mainSend.send({
      'type': 'done',
      'requestId': requestId,
      'finishReason': 'error',
      'promptTokens': 0,
      'generatedTokens': 0,
      'elapsedMs': 0,
      'error': message,
    });
  }

  int _tokenize(
    LlamaBindings b,
    Pointer<Void> model,
    List<List<String>> messages,
    Pointer<Int32>? outTokens,
    int maxTokens,
    Pointer<Utf8> errPtr,
  ) {
    final n = messages.length;
    final roles = calloc<Pointer<Utf8>>(n);
    final contents = calloc<Pointer<Utf8>>(n);
    try {
      for (var i = 0; i < n; i++) {
        roles[i] = messages[i][0].toNativeUtf8();
        contents[i] = messages[i][1].toNativeUtf8();
      }
      return b.tokenizeChat(
        model,
        nullptr,
        1,
        roles,
        contents,
        n,
        outTokens ?? nullptr,
        maxTokens,
        errPtr,
        512,
      );
    } finally {
      for (var i = 0; i < n; i++) {
        if (roles[i] != nullptr) calloc.free(roles[i]);
        if (contents[i] != nullptr) calloc.free(contents[i]);
      }
      calloc.free(roles);
      calloc.free(contents);
    }
  }

}

class _ForwardStringSink implements StringSink {
  _ForwardStringSink(this._onText);

  final void Function(String text) _onText;

  @override
  void write(Object? object) {
    final text = '$object';
    if (text.isNotEmpty) _onText(text);
  }

  @override
  void writeAll(Iterable<dynamic> objects, [String separator = '']) {
    var first = true;
    for (final object in objects) {
      if (!first && separator.isNotEmpty) _onText(separator);
      write(object);
      first = false;
    }
  }

  @override
  void writeCharCode(int charCode) => write(String.fromCharCode(charCode));

  @override
  void writeln([Object? object = '']) => write('$object\n');
}
