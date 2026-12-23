import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import '../../domain/models/app_settings.dart';
import '../../domain/models/chat_models.dart';
import '../../domain/models/device_profile.dart';
import '../../domain/models/memory_estimator.dart';
import '../../domain/models/model_info.dart';
import 'llama_bindings.dart';
import 'llama_worker.dart';

class EngineException implements Exception {
  EngineException(this.message, {this.kind = 'engine'});

  final String message;
  final String kind;

  @override
  String toString() => message;
}

sealed class GenerationEvent {
  const GenerationEvent();
}

class GenerationTokenEvent extends GenerationEvent {
  const GenerationTokenEvent(this.text);
  final String text;
}

/// Emitted with sanitized reasoning text parsed from `<think>...</think>`
/// blocks while the model is thinking. Never mixed into the visible answer.
class GenerationThinkingEvent extends GenerationEvent {
  const GenerationThinkingEvent({
    required this.text,
    required this.isActive,
  });
  final String text;
  final bool isActive;
}

class GenerationDoneEvent extends GenerationEvent {
  const GenerationDoneEvent({
    required this.finishReason,
    required this.promptTokens,
    required this.generatedTokens,
    required this.elapsedMs,
    this.error,
    this.reasoning,
    this.trimmedTurns = 0,
  });

  /// One of: eog, stopped, length, thinking_exhausted, error.
  final String finishReason;
  final int promptTokens;
  final int generatedTokens;
  final int elapsedMs;
  final String? error;
  final String? reasoning;
  final int trimmedTurns;

  bool get isError => finishReason == 'error';

  double get tokensPerSecond {
    if (elapsedMs <= 0 || generatedTokens <= 0) return 0;
    return generatedTokens * 1000 / elapsedMs;
  }
}

class LoadedModelState {
  const LoadedModelState({
    required this.modelId,
    required this.name,
    required this.contextTokens,
    required this.description,
    required this.chatTemplate,
    required this.loadTimeMs,
    required this.gpuOffloadAvailable,
    required this.engineAddress,
  });

  final String modelId;
  final String name;
  final int contextTokens;
  final String description;
  final String chatTemplate;
  final int loadTimeMs;
  final bool gpuOffloadAvailable;
  final int engineAddress;
}

/// Manages the llama.cpp worker isolate and exposes a single-generation API.
class LlamaEngineService {
  ReceivePort? _inbox;
  StreamSubscription<dynamic>? _inboxSub;
  Isolate? _isolate;
  SendPort? _worker;
  Completer<SendPort>? _workerCompleter;
  Future<void>? _workerStart;

  Completer<Map<String, dynamic>>? _pendingLoad;
  Completer<void>? _pendingUnload;

  StreamController<GenerationEvent>? _generationController;
  String? _activeRequestId;
  LoadedModelState? _loaded;
  bool _generating = false;
  bool _disposed = false;
  int _counter = 0;

  void Function(Pointer<Void>)? _cancelFn;

  LoadedModelState? get loaded => _loaded;
  bool get isGenerating => _generating;

  Future<void> _ensureWorker() {
    if (_worker != null) return Future.value();
    final existing = _workerStart;
    if (existing != null) return existing;
    final start = _startWorker();
    _workerStart = start;
    return start.whenComplete(() {
      if (identical(_workerStart, start)) _workerStart = null;
    });
  }

  Future<void> _startWorker() async {
    if (_disposed) throw EngineException('Inference engine is disposed');
    _inbox = ReceivePort();
    _workerCompleter = Completer<SendPort>();
    _inboxSub = _inbox!.listen(_onWorkerMessage);
    try {
      _isolate = await Isolate.spawn(
        llamaWorkerMain,
        _inbox!.sendPort,
        debugName: 'mobimind-llama',
      );
      _worker = await _workerCompleter!.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw EngineException(
          'The inference worker did not start in time.',
        ),
      );
    } catch (e) {
      await _teardownWorker();
      if (e is EngineException) rethrow;
      throw EngineException(
        'On-device inference is not available in this build. '
        'The native llama.cpp library could not be loaded ($e).',
      );
    }
  }

  void _onWorkerMessage(dynamic raw) {
    if (raw is SendPort) {
      final completer = _workerCompleter;
      if (completer != null && !completer.isCompleted) completer.complete(raw);
      return;
    }
    if (raw is! Map) return;
    final message = Map<String, dynamic>.from(raw);
    final type = message['type'] as String?;
    switch (type) {
      case 'loadResult':
        final pending = _pendingLoad;
        _pendingLoad = null;
        if (pending != null && !pending.isCompleted) pending.complete(message);
      case 'unloadResult':
        final pending = _pendingUnload;
        _pendingUnload = null;
        if (pending != null && !pending.isCompleted) pending.complete();
      case 'token':
        if (message['requestId'] == _activeRequestId) {
          final controller = _generationController;
          final text = message['text'] as String? ?? '';
          if (controller != null && !controller.isClosed && text.isNotEmpty) {
            controller.add(GenerationTokenEvent(text));
          }
        }
      case 'thinking':
        if (message['requestId'] == _activeRequestId) {
          final controller = _generationController;
          if (controller != null && !controller.isClosed) {
            controller.add(
              GenerationThinkingEvent(
                text: message['text'] as String? ?? '',
                isActive: message['active'] == true,
              ),
            );
          }
        }
      case 'done':
        if (message['requestId'] == _activeRequestId) {
          _finishGeneration(message);
        }
      case 'error':
        final controller = _generationController;
        if (controller != null && !controller.isClosed) {
          controller.add(
            GenerationDoneEvent(
              finishReason: 'error',
              promptTokens: 0,
              generatedTokens: 0,
              elapsedMs: 0,
              error: message['error'] as String? ?? 'Inference worker error',
            ),
          );
          controller.close();
        }
        _generating = false;
        _activeRequestId = null;
    }
  }

  void _finishGeneration(Map<String, dynamic> message) {
    final controller = _generationController;
    final event = GenerationDoneEvent(
      finishReason: message['finishReason'] as String? ?? 'error',
      promptTokens: (message['promptTokens'] as num?)?.toInt() ?? 0,
      generatedTokens: (message['generatedTokens'] as num?)?.toInt() ?? 0,
      elapsedMs: (message['elapsedMs'] as num?)?.toInt() ?? 0,
      error: message['error'] as String?,
      reasoning: message['reasoning'] as String?,
      trimmedTurns: (message['trimmedTurns'] as num?)?.toInt() ?? 0,
    );
    if (controller != null && !controller.isClosed) {
      controller.add(event);
      controller.close();
    }
    _generationController = null;
    _activeRequestId = null;
    _generating = false;
  }

  /// Loads [model] if it is not already loaded with the same context size.
  Future<LoadedModelState> ensureLoaded({
    required InstalledModel model,
    required ModelInfo info,
    required DeviceProfile device,
    int? contextPreference,
    int? explicitContextTokens,
  }) async {
    if (_disposed) throw EngineException('Inference engine is disposed');
    if (_generating) {
      throw EngineException(
        'Stop the current response before switching models.',
        kind: 'busy',
      );
    }
    final contextTokens = explicitContextTokens != null
        ? explicitContextTokens.clamp(512, info.contextLength)
        : MemoryEstimator.chooseRuntimeContext(
            info,
            device,
            contextPreference: contextPreference,
          );

    final current = _loaded;
    if (current != null &&
        current.modelId == model.id &&
        current.contextTokens == contextTokens) {
      return current;
    }

    final file = File(model.localPath);
    if (!await file.exists()) {
      _loaded = null;
      throw EngineException(
        'The model file for ${model.name} is missing. Remove it from Installed Models and download it again.',
        kind: 'missing_file',
      );
    }

    await _ensureWorker();

    if (_loaded != null) {
      await _unloadInternal();
    }

    final requestId = 'load-${++_counter}';
    final pending = Completer<Map<String, dynamic>>();
    _pendingLoad = pending;
    const twoGib = 2 * 1024 * 1024 * 1024;
    final preferredBatch = device.safeBudgetBytes >= twoGib && !device.isOverheating
        ? 512
        : 256;
    final nBatch = contextTokens < preferredBatch ? contextTokens : preferredBatch;
    _worker!.send({
      'cmd': 'load',
      'requestId': requestId,
      'path': model.localPath,
      'nCtx': contextTokens,
      'nBatch': nBatch,
      'nThreads': device.recommendedThreads,
    });

    Map<String, dynamic> result;
    try {
      result = await pending.future.timeout(const Duration(minutes: 4));
    } on TimeoutException {
      if (identical(_pendingLoad, pending)) _pendingLoad = null;
      throw EngineException(
        'Loading ${model.name} timed out. The model may be too large for the available memory.',
        kind: 'timeout',
      );
    }

    if (result['ok'] != true) {
      final kind = result['errorKind'] as String? ?? 'load';
      final rawError = result['error'] as String?;
      throw EngineException(
        rawError != null && rawError.isNotEmpty
            ? rawError
            : 'Could not load ${model.name} on this device.',
        kind: kind,
      );
    }

    final state = LoadedModelState(
      modelId: model.id,
      name: model.displayName,
      contextTokens: (result['contextTokens'] as num?)?.toInt() ?? contextTokens,
      description: result['description'] as String? ?? '',
      chatTemplate: result['chatTemplate'] as String? ?? '',
      loadTimeMs: (result['loadTimeMs'] as num?)?.toInt() ?? 0,
      gpuOffloadAvailable: result['gpuOffload'] == true,
      engineAddress: (result['engineAddress'] as num).toInt(),
    );
    _loaded = state;
    return state;
  }

  /// Starts streaming generation. The returned stream emits token events and
  /// exactly one final [GenerationDoneEvent].
  Stream<GenerationEvent> generate({
    required List<Map<String, String>> messages,
    required GenerationParams params,
    required String modelFamily,
  }) {
    if (_disposed) throw EngineException('Inference engine is disposed');
    if (_loaded == null || _worker == null) {
      throw EngineException('No model is loaded.', kind: 'not_loaded');
    }
    if (_generating) {
      throw EngineException(
        'A response is already being generated.',
        kind: 'busy',
      );
    }
    final requestId = 'gen-${++_counter}';
    final controller = StreamController<GenerationEvent>();
    _generationController = controller;
    _activeRequestId = requestId;
    _generating = true;

    final requestMessages = messages
        .map((m) => [m['role'] ?? 'user', m['content'] ?? ''])
        .toList(growable: false);

    _worker!.send({
      'cmd': 'generate',
      'requestId': requestId,
      'messages': requestMessages,
      'params': {
        'maxTokens': params.maxTokens,
        'temperature': params.temperature,
        'topP': params.topP,
        'topK': params.topK,
        'minP': params.minP,
        'repeatPenalty': params.repeatPenalty,
        'repeatLastN': params.repeatLastN,
        'seed': params.resolveSeed(),
      },
      'disableThinking':
          modelFamily.trim().toLowerCase() == 'qwen3' ||
          modelFamily.trim().toLowerCase() == 'smollm3',
      'modelFamily': modelFamily,
    });
    return controller.stream;
  }

  /// Thread-safe cancellation: calls into the native atomic flag while the
  /// worker isolate is blocked inside llama.cpp.
  Future<void> cancelGeneration() async {
    if (!_generating) return;
    final address = _loaded?.engineAddress;
    if (address == null) return;
    try {
      _cancelFn ??= _lookupCancel();
      _cancelFn?.call(Pointer<Void>.fromAddress(address));
    } catch (_) {
      // If the control lookup fails, the worker still completes naturally.
    }
  }

  void Function(Pointer<Void>)? _lookupCancel() {
    final lib = DynamicLibrary.open(LlamaBindings.libraryName);
    return lib.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
      'mm_cancel',
    );
  }

  Future<void> _unloadInternal() async {
    final worker = _worker;
    if (worker == null) {
      _loaded = null;
      return;
    }
    final pending = Completer<void>();
    _pendingUnload = pending;
    worker.send({'cmd': 'unload', 'requestId': 'unload-${++_counter}'});
    try {
      await pending.future.timeout(const Duration(seconds: 20));
    } on TimeoutException {
      // Recreate the worker if it does not acknowledge unload.
      await _teardownWorker();
    }
    _loaded = null;
  }

  /// Unloads the active model. Throws if a generation is still running.
  Future<void> unload() async {
    if (_generating) {
      throw EngineException(
        'Stop the current response before unloading the model.',
        kind: 'busy',
      );
    }
    if (_loaded == null && _worker == null) return;
    await _unloadInternal();
  }

  Future<void> _teardownWorker() async {
    await _inboxSub?.cancel();
    _inboxSub = null;
    _inbox?.close();
    _inbox = null;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _worker = null;
    final load = _pendingLoad;
    _pendingLoad = null;
    if (load != null && !load.isCompleted) {
      load.complete({
        'ok': false,
        'error': 'Inference worker stopped.',
        'errorKind': 'worker',
      });
    }
    final unload = _pendingUnload;
    _pendingUnload = null;
    if (unload != null && !unload.isCompleted) unload.complete();
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await cancelGeneration();
    final controller = _generationController;
    _generationController = null;
    if (controller != null && !controller.isClosed) {
      await controller.close();
    }
    await _teardownWorker();
    _loaded = null;
    _generating = false;
    _activeRequestId = null;
  }
}
