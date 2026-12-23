import 'dart:ffi';

import 'package:ffi/ffi.dart';

/// Native callback invoked by llama.cpp for every generated token piece.
typedef PieceCallbackNative =
    Int32 Function(Pointer<Uint8> piece, Int32 len, Int32 tokenId, Pointer<Void> userData);

/// Dart-side signature matching [PieceCallbackNative].
typedef PieceCallbackDart =
    int Function(Pointer<Uint8> piece, int len, int tokenId, Pointer<Void> userData);

// ---------------------------------------------------------------------------
// Native typedefs for the exported C ABI of libmobimind_llama.so.
// ---------------------------------------------------------------------------

typedef _VoidVoidNative = Void Function();
typedef _VoidVoidDart = void Function();

typedef _IntVoidNative = Int32 Function();
typedef _IntVoidDart = int Function();

typedef _PtrCharVoidNative = Pointer<Utf8> Function();
typedef _PtrCharVoidDart = Pointer<Utf8> Function();

typedef _ModelLoadNative =
    Pointer<Void> Function(
      Pointer<Utf8> path,
      Int32 nGpuLayers,
      Int32 loadMode,
      Pointer<Utf8> err,
      Int32 errLen,
    );
typedef _ModelLoadDart =
    Pointer<Void> Function(
      Pointer<Utf8> path,
      int nGpuLayers,
      int loadMode,
      Pointer<Utf8> err,
      int errLen,
    );

typedef _PtrVoidNative = Void Function(Pointer<Void> ptr);
typedef _PtrVoidDart = void Function(Pointer<Void> ptr);

typedef _ModelPtrCharNative = Pointer<Utf8> Function(Pointer<Void> model);
typedef _ModelPtrCharDart = Pointer<Utf8> Function(Pointer<Void> model);

typedef _ModelIntNative = Int32 Function(Pointer<Void> model);
typedef _ModelIntDart = int Function(Pointer<Void> model);

typedef _ModelLongNative = Int64 Function(Pointer<Void> model);
typedef _ModelLongDart = int Function(Pointer<Void> model);

typedef _EngineCreateNative =
    Pointer<Void> Function(
      Pointer<Void> model,
      Int32 nCtx,
      Int32 nBatch,
      Int32 nThreads,
      Int32 nThreadsBatch,
      Int32 flashAttn,
      Pointer<Utf8> err,
      Int32 errLen,
    );
typedef _EngineCreateDart =
    Pointer<Void> Function(
      Pointer<Void> model,
      int nCtx,
      int nBatch,
      int nThreads,
      int nThreadsBatch,
      int flashAttn,
      Pointer<Utf8> err,
      int errLen,
    );

typedef _EngineIntNative = Int32 Function(Pointer<Void> engine);
typedef _EngineIntDart = int Function(Pointer<Void> engine);

typedef _TokenizeChatNative =
    Int32 Function(
      Pointer<Void> model,
      Pointer<Utf8> templateOverride,
      Int32 addAssoc,
      Pointer<Pointer<Utf8>> roles,
      Pointer<Pointer<Utf8>> contents,
      Int32 nMsgs,
      Pointer<Int32> outTokens,
      Int32 maxTokens,
      Pointer<Utf8> err,
      Int32 errLen,
    );
typedef _TokenizeChatDart =
    int Function(
      Pointer<Void> model,
      Pointer<Utf8> templateOverride,
      int addAssoc,
      Pointer<Pointer<Utf8>> roles,
      Pointer<Pointer<Utf8>> contents,
      int nMsgs,
      Pointer<Int32> outTokens,
      int maxTokens,
      Pointer<Utf8> err,
      int errLen,
    );

typedef _TokenCountNative =
    Int32 Function(Pointer<Void> model, Pointer<Utf8> text, Int32 addSpecial);
typedef _TokenCountDart =
    int Function(Pointer<Void> model, Pointer<Utf8> text, int addSpecial);

typedef _GenerateNative =
    Int32 Function(
      Pointer<Void> engine,
      Pointer<Int32> promptTokens,
      Int32 nPrompt,
      Int32 maxTokens,
      Float temperature,
      Float topP,
      Int32 topK,
      Float minP,
      Float repeatPenalty,
      Int32 repeatLastN,
      Int32 seed,
      Pointer<NativeFunction<PieceCallbackNative>> callback,
      Pointer<Void> userData,
      Pointer<Int32> outPromptTokens,
      Pointer<Int32> outGeneratedTokens,
      Pointer<Utf8> err,
      Int32 errLen,
    );
typedef _GenerateDart =
    int Function(
      Pointer<Void> engine,
      Pointer<Int32> promptTokens,
      int nPrompt,
      int maxTokens,
      double temperature,
      double topP,
      int topK,
      double minP,
      double repeatPenalty,
      int repeatLastN,
      int seed,
      Pointer<NativeFunction<PieceCallbackNative>> callback,
      Pointer<Void> userData,
      Pointer<Int32> outPromptTokens,
      Pointer<Int32> outGeneratedTokens,
      Pointer<Utf8> err,
      int errLen,
    );

/// Dart FFI bindings for the MobiMind llama.cpp shim.
class LlamaBindings {
  LlamaBindings(DynamicLibrary lib)
    : backendInit = lib.lookupFunction<_VoidVoidNative, _VoidVoidDart>(
        'mm_backend_init',
      ),
      backendFree = lib.lookupFunction<_VoidVoidNative, _VoidVoidDart>(
        'mm_backend_free',
      ),
      version = lib.lookupFunction<_PtrCharVoidNative, _PtrCharVoidDart>(
        'mm_version',
      ),
      gpuOffloadSupported = lib.lookupFunction<_IntVoidNative, _IntVoidDart>(
        'mm_gpu_offload_supported',
      ),
      modelLoad = lib.lookupFunction<_ModelLoadNative, _ModelLoadDart>(
        'mm_model_load',
      ),
      modelFree = lib.lookupFunction<_PtrVoidNative, _PtrVoidDart>(
        'mm_model_free',
      ),
      modelDesc = lib.lookupFunction<_ModelPtrCharNative, _ModelPtrCharDart>(
        'mm_model_desc',
      ),
      modelChatTemplate = lib
          .lookupFunction<_ModelPtrCharNative, _ModelPtrCharDart>(
            'mm_model_chat_template',
          ),
      modelNCtxTrain = lib.lookupFunction<_ModelIntNative, _ModelIntDart>(
        'mm_model_n_ctx_train',
      ),
      modelNParams = lib.lookupFunction<_ModelLongNative, _ModelLongDart>(
        'mm_model_n_params',
      ),
      modelSize = lib.lookupFunction<_ModelLongNative, _ModelLongDart>(
        'mm_model_size',
      ),
      modelNEmbd = lib.lookupFunction<_ModelIntNative, _ModelIntDart>(
        'mm_model_n_embd',
      ),
      modelNLayer = lib.lookupFunction<_ModelIntNative, _ModelIntDart>(
        'mm_model_n_layer',
      ),
      modelNHead = lib.lookupFunction<_ModelIntNative, _ModelIntDart>(
        'mm_model_n_head',
      ),
      modelNHeadKv = lib.lookupFunction<_ModelIntNative, _ModelIntDart>(
        'mm_model_n_head_kv',
      ),
      modelNVocab = lib.lookupFunction<_ModelIntNative, _ModelIntDart>(
        'mm_model_n_vocab',
      ),
      engineCreate = lib.lookupFunction<_EngineCreateNative, _EngineCreateDart>(
        'mm_engine_create',
      ),
      engineFree = lib.lookupFunction<_PtrVoidNative, _PtrVoidDart>(
        'mm_engine_free',
      ),
      engineNCtx = lib.lookupFunction<_EngineIntNative, _EngineIntDart>(
        'mm_engine_n_ctx',
      ),
      engineNBatch = lib.lookupFunction<_EngineIntNative, _EngineIntDart>(
        'mm_engine_n_batch',
      ),
      engineIsBusy = lib.lookupFunction<_EngineIntNative, _EngineIntDart>(
        'mm_engine_is_busy',
      ),
      cancel = lib.lookupFunction<_PtrVoidNative, _PtrVoidDart>('mm_cancel'),
      tokenizeChat = lib.lookupFunction<_TokenizeChatNative, _TokenizeChatDart>(
        'mm_tokenize_chat',
      ),
      tokenCount = lib.lookupFunction<_TokenCountNative, _TokenCountDart>(
        'mm_token_count',
      ),
      generate = lib.lookupFunction<_GenerateNative, _GenerateDart>(
        'mm_generate',
      );

  static const String libraryName = 'libmobimind_llama.so';

  static LlamaBindings open() => LlamaBindings(DynamicLibrary.open(libraryName));

  final void Function() backendInit;
  final void Function() backendFree;
  final Pointer<Utf8> Function() version;
  final int Function() gpuOffloadSupported;

  final Pointer<Void> Function(
    Pointer<Utf8> path,
    int nGpuLayers,
    int loadMode,
    Pointer<Utf8> err,
    int errLen,
  )
  modelLoad;
  final void Function(Pointer<Void> model) modelFree;
  final Pointer<Utf8> Function(Pointer<Void> model) modelDesc;
  final Pointer<Utf8> Function(Pointer<Void> model) modelChatTemplate;
  final int Function(Pointer<Void> model) modelNCtxTrain;
  final int Function(Pointer<Void> model) modelNParams;
  final int Function(Pointer<Void> model) modelSize;
  final int Function(Pointer<Void> model) modelNEmbd;
  final int Function(Pointer<Void> model) modelNLayer;
  final int Function(Pointer<Void> model) modelNHead;
  final int Function(Pointer<Void> model) modelNHeadKv;
  final int Function(Pointer<Void> model) modelNVocab;

  final Pointer<Void> Function(
    Pointer<Void> model,
    int nCtx,
    int nBatch,
    int nThreads,
    int nThreadsBatch,
    int flashAttn,
    Pointer<Utf8> err,
    int errLen,
  )
  engineCreate;
  final void Function(Pointer<Void> engine) engineFree;
  final int Function(Pointer<Void> engine) engineNCtx;
  final int Function(Pointer<Void> engine) engineNBatch;
  final int Function(Pointer<Void> engine) engineIsBusy;
  final void Function(Pointer<Void> engine) cancel;

  final int Function(
    Pointer<Void> model,
    Pointer<Utf8> templateOverride,
    int addAssoc,
    Pointer<Pointer<Utf8>> roles,
    Pointer<Pointer<Utf8>> contents,
    int nMsgs,
    Pointer<Int32> outTokens,
    int maxTokens,
    Pointer<Utf8> err,
    int errLen,
  )
  tokenizeChat;

  final int Function(
    Pointer<Void> model,
    Pointer<Utf8> text,
    int addSpecial,
  )
  tokenCount;

  final int Function(
    Pointer<Void> engine,
    Pointer<Int32> promptTokens,
    int nPrompt,
    int maxTokens,
    double temperature,
    double topP,
    int topK,
    double minP,
    double repeatPenalty,
    int repeatLastN,
    int seed,
    Pointer<NativeFunction<PieceCallbackNative>> callback,
    Pointer<Void> userData,
    Pointer<Int32> outPromptTokens,
    Pointer<Int32> outGeneratedTokens,
    Pointer<Utf8> err,
    int errLen,
  )
  generate;
}

/// Small helper to read a NUL-terminated native error buffer.
String readNativeError(Pointer<Utf8> buffer, int length) {
  if (buffer == nullptr || length <= 0) return '';
  try {
    return buffer.toDartString();
  } catch (_) {
    return '';
  }
}
