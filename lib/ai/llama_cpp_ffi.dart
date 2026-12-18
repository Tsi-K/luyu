/// Minimal, pinned FFI binding to llama.cpp's public C API.
///
/// ABI target: llama.cpp build `b13465` (public headers `include/llama.h`,
/// commit `42d85ab2d`). The struct layouts below mirror that header exactly;
/// [LlamaCppAbi.layoutVersion] and the native probe tests guard the pieces we
/// rely on. Do not upgrade the runtime DLLs without re-running the native
/// probes in `tools/ai_probe` and `docs/AI.md`.
///
/// This file is pure Dart (no Flutter) so it can be run both inside a Flutter
/// background isolate and from a standalone probe executable.
library;

import 'dart:convert';
import 'dart:ffi';
import 'dart:io' show File, Platform;
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

/// Thrown when llama.cpp reports a failure or returns an unusable handle.
class LlamaCppException implements Exception {
  const LlamaCppException(this.code, this.message, {this.details});

  final String code;
  final String message;
  final Object? details;

  @override
  String toString() =>
      'LlamaCppException($code): $message${details == null ? '' : ' — $details'}';
}

/// Thrown before decoding when prompt + requested output cannot fit.
class LlamaCppContextOverflowException extends LlamaCppException {
  const LlamaCppContextOverflowException({
    required this.promptTokens,
    required this.maxTokens,
    required this.contextSize,
  }) : super(
          'context_overflow',
          'prompt ($promptTokens) + max output ($maxTokens) exceeds context ($contextSize)',
        );

  final int promptTokens;
  final int maxTokens;
  final int contextSize;
}

/// ABI constants for the pinned build.
abstract final class LlamaCppAbi {
  static const String build = 'b13465';
  static const String abi = 'llama.cpp b13465 / llama.h / CPU';

  /// `llama_model_params` is 80 bytes on x64; `llama_context_params` is 176;
  /// `llama_batch` is 56 (int32 + pad + six pointers).
  static int get modelParamsSize => sizeOf<LlamaModelParams>();
  static int get contextParamsSize => sizeOf<LlamaContextParams>();
  static int get batchSize => sizeOf<LlamaBatch>();

  static Map<String, int> get layoutVersion => <String, int>{
        'build': int.tryParse(build.replaceFirst(RegExp(r'[^0-9]'), '')) ?? -1,
        'modelParams': modelParamsSize,
        'contextParams': contextParamsSize,
        'batch': batchSize,
      };
}

/// `struct llama_model_params` from llama.h b13465 (80 bytes on 64-bit).
final class LlamaModelParams extends Struct {
  external Pointer<Void> devices;
  external Pointer<Void> tensorBuftOverrides;
  @Int32()
  external int nGpuLayers;
  @Int32()
  external int splitMode;
  @Int32()
  external int loadMode;
  @Int32()
  external int lazyMode;
  @Int32()
  external int mainGpu;
  external Pointer<Void> tensorSplit;
  external Pointer<Void> progressCallback;
  external Pointer<Void> progressCallbackUserData;
  external Pointer<Void> kvOverrides;
  @Bool()
  external bool vocabOnly;
  @Bool()
  external bool checkTensors;
  @Bool()
  external bool useExtraBufts;
  @Bool()
  external bool noHost;
  @Bool()
  external bool noAlloc;
  @Bool()
  external bool loadMtp;
}

/// `struct llama_context_params` from llama.h b13465 (176 bytes on 64-bit).
///
/// Only the fields consumed by [LlamaCppSession] are written; everything else
/// keeps the value returned by `llama_context_default_params()`.
final class LlamaContextParams extends Struct {
  @Uint32()
  external int nCtx;
  @Uint32()
  external int nBatch;
  @Uint32()
  external int nUbatch;
  @Uint32()
  external int nSeqMax;
  @Uint32()
  external int nRsSeq;
  @Uint32()
  external int nOutputsMax;
  @Uint32()
  external int nOutputsMaxPerSeq;
  @Int32()
  external int nThreads;
  @Int32()
  external int nThreadsBatch;
  @Int32()
  external int ctxType;
  @Int32()
  external int ropeScalingType;
  @Int32()
  external int poolingType;
  @Int32()
  external int attentionType;
  @Int32()
  external int flashAttnType;
  @Float()
  external double ropeFreqBase;
  @Float()
  external double ropeFreqScale;
  @Float()
  external double yarnExtFactor;
  @Float()
  external double yarnAttnFactor;
  @Float()
  external double yarnBetaFast;
  @Float()
  external double yarnBetaSlow;
  @Uint32()
  external int yarnOrigCtx;
  external Pointer<Void> cbEval;
  external Pointer<Void> cbEvalUserData;
  @Int32()
  external int typeK;
  @Int32()
  external int typeV;
  @Size()
  external int moeCacheSize;
  @Float()
  external double moeCacheCpuShare;
  external Pointer<Void> abortCallback;
  external Pointer<Void> abortCallbackUserData;
  @Bool()
  external bool embeddings;
  @Bool()
  external bool offloadKqv;
  @Bool()
  external bool noPerf;
  @Bool()
  external bool opOffload;
  @Bool()
  external bool swaFull;
  @Bool()
  external bool kvUnified;
  external Pointer<Void> samplers;
  @Size()
  external int nSamplers;
  external Pointer<Void> ctxOther;
}

/// `struct llama_batch` from llama.h b13465 (56 bytes on 64-bit).
final class LlamaBatch extends Struct {
  @Int32()
  external int nTokens;
  external Pointer<Int32> token;
  external Pointer<Float> embd;
  external Pointer<Int32> pos;
  external Pointer<Int32> nSeqId;
  external Pointer<Pointer<Int32>> seqId;
  external Pointer<Int8> logits;
}

/// `struct llama_sampler_chain_params` from llama.h b13465.
final class LlamaSamplerChainParams extends Struct {
  @Bool()
  external bool noPerf;
}

/// One input message for the model's embedded chat template.
class LlamaChatInput {
  const LlamaChatInput({required this.role, required this.content});

  final String role;
  final String content;
}

/// Result of one generation pass. All timings are wall-clock on this device.
class LlamaCppGeneration {
  const LlamaCppGeneration({
    required this.text,
    required this.promptTokens,
    required this.completionTokens,
    required this.finishReason,
    required this.elapsedMs,
    required this.firstTokenMs,
  });

  final String text;
  final int promptTokens;
  final int completionTokens;

  /// `stop` (EOG), `length` (token cap), or `cancelled` (cancellation flag).
  final String finishReason;
  final int elapsedMs;
  final int firstTokenMs;

  bool get cancelled => finishReason == 'cancelled';
  bool get hitTokenLimit => finishReason == 'length';
}

typedef _LogCallbackNative = Void Function(
    Int32 level, Pointer<Char> text, Pointer<Void> userData);

/// Direct symbol table for the pinned llama.cpp runtime.
///
/// The symbols below are looked up eagerly so a missing/mismatched DLL fails
/// cleanly at load time with a [LlamaCppException], never at first token.
class LlamaCppBindings {
  LlamaCppBindings._(DynamicLibrary library, this.libraryPath)
      : backendInit = library.lookupFunction<Void Function(), void Function()>(
            'llama_backend_init'),
        backendFree = library.lookupFunction<Void Function(), void Function()>(
            'llama_backend_free'),
        logSet = library.lookupFunction<
            Void Function(
                Pointer<NativeFunction<_LogCallbackNative>>, Pointer<Void>),
            void Function(Pointer<NativeFunction<_LogCallbackNative>>,
                Pointer<Void>)>('llama_log_set'),
        modelDefaultParams = library.lookupFunction<LlamaModelParams Function(),
            LlamaModelParams Function()>('llama_model_default_params'),
        contextDefaultParams = library.lookupFunction<
            LlamaContextParams Function(),
            LlamaContextParams Function()>('llama_context_default_params'),
        samplerChainDefaultParams = library.lookupFunction<
            LlamaSamplerChainParams Function(),
            LlamaSamplerChainParams
                Function()>('llama_sampler_chain_default_params'),
        modelLoadFromFile = library.lookupFunction<
            Pointer<Void> Function(Pointer<Utf8>, LlamaModelParams),
            Pointer<Void> Function(
                Pointer<Utf8>, LlamaModelParams)>('llama_model_load_from_file'),
        modelFree = library.lookupFunction<Void Function(Pointer<Void>),
            void Function(Pointer<Void>)>('llama_model_free'),
        modelGetVocab = library.lookupFunction<
            Pointer<Void> Function(Pointer<Void>),
            Pointer<Void> Function(Pointer<Void>)>('llama_model_get_vocab'),
        modelNCtxTrain = library.lookupFunction<Int32 Function(Pointer<Void>),
            int Function(Pointer<Void>)>('llama_model_n_ctx_train'),
        modelNLayer = library.lookupFunction<Int32 Function(Pointer<Void>),
            int Function(Pointer<Void>)>('llama_model_n_layer'),
        modelNSize = library.lookupFunction<Uint64 Function(Pointer<Void>),
            int Function(Pointer<Void>)>('llama_model_size'),
        modelNParams = library.lookupFunction<Uint64 Function(Pointer<Void>),
            int Function(Pointer<Void>)>('llama_model_n_params'),
        modelChatTemplate = library.lookupFunction<
            Pointer<Char> Function(Pointer<Void>, Pointer<Char>),
            Pointer<Char> Function(
                Pointer<Void>, Pointer<Char>)>('llama_model_chat_template'),
        vocabNTokens = library.lookupFunction<Int32 Function(Pointer<Void>),
            int Function(Pointer<Void>)>('llama_vocab_n_tokens'),
        vocabIsEog = library.lookupFunction<Bool Function(Pointer<Void>, Int32),
            bool Function(Pointer<Void>, int)>('llama_vocab_is_eog'),
        initFromModel = library.lookupFunction<
            Pointer<Void> Function(Pointer<Void>, LlamaContextParams),
            Pointer<Void> Function(
                Pointer<Void>, LlamaContextParams)>('llama_init_from_model'),
        freeContext = library.lookupFunction<Void Function(Pointer<Void>),
            void Function(Pointer<Void>)>('llama_free'),
        nCtx = library.lookupFunction<Uint32 Function(Pointer<Void>),
            int Function(Pointer<Void>)>('llama_n_ctx'),
        getMemory = library.lookupFunction<
            Pointer<Void> Function(Pointer<Void>),
            Pointer<Void> Function(Pointer<Void>)>('llama_get_memory'),
        memoryClear = library.lookupFunction<Void Function(Pointer<Void>, Bool),
            void Function(Pointer<Void>, bool)>('llama_memory_clear'),
        tokenize = library.lookupFunction<
            Int32 Function(Pointer<Void>, Pointer<Char>, Int32, Pointer<Int32>,
                Int32, Bool, Bool),
            int Function(Pointer<Void>, Pointer<Char>, int, Pointer<Int32>, int,
                bool, bool)>('llama_tokenize'),
        tokenToPiece = library.lookupFunction<
            Int32 Function(
                Pointer<Void>, Int32, Pointer<Char>, Int32, Int32, Bool),
            int Function(Pointer<Void>, int, Pointer<Char>, int, int,
                bool)>('llama_token_to_piece'),
        chatApplyTemplate = library.lookupFunction<
            Int32 Function(Pointer<Utf8>, Pointer<LlamaChatMessage>, Size, Bool,
                Pointer<Char>, Int32),
            int Function(Pointer<Utf8>, Pointer<LlamaChatMessage>, int, bool,
                Pointer<Char>, int)>('llama_chat_apply_template'),
        decode = library.lookupFunction<
            Int32 Function(Pointer<Void>, LlamaBatch),
            int Function(Pointer<Void>, LlamaBatch)>('llama_decode'),
        samplerChainInit = library.lookupFunction<
            Pointer<Void> Function(LlamaSamplerChainParams),
            Pointer<Void> Function(
                LlamaSamplerChainParams)>('llama_sampler_chain_init'),
        samplerChainAdd = library.lookupFunction<
            Void Function(Pointer<Void>, Pointer<Void>),
            void Function(
                Pointer<Void>, Pointer<Void>)>('llama_sampler_chain_add'),
        samplerInitPenalties = library.lookupFunction<
            Pointer<Void> Function(Int32, Int32, Float, Float, Float),
            Pointer<Void> Function(int, int, double, double,
                double)>('llama_sampler_init_penalties'),
        samplerInitTopK = library.lookupFunction<Pointer<Void> Function(Int32),
            Pointer<Void> Function(int)>('llama_sampler_init_top_k'),
        samplerInitTopP = library.lookupFunction<
            Pointer<Void> Function(Float, Size),
            Pointer<Void> Function(double, int)>('llama_sampler_init_top_p'),
        samplerInitTemp = library.lookupFunction<Pointer<Void> Function(Float),
            Pointer<Void> Function(double)>('llama_sampler_init_temp'),
        samplerInitDist = library.lookupFunction<Pointer<Void> Function(Uint32),
            Pointer<Void> Function(int)>('llama_sampler_init_dist'),
        samplerSample = library.lookupFunction<
            Int32 Function(Pointer<Void>, Pointer<Void>, Int32),
            int Function(
                Pointer<Void>, Pointer<Void>, int)>('llama_sampler_sample'),
        samplerFree = library.lookupFunction<Void Function(Pointer<Void>),
            void Function(Pointer<Void>)>('llama_sampler_free');

  /// Opens [libraryPath] and resolves every symbol used by this binding.
  factory LlamaCppBindings.open(String libraryPath) {
    try {
      final DynamicLibrary library = DynamicLibrary.open(libraryPath);
      return LlamaCppBindings._(library, libraryPath);
    } on Object catch (e) {
      throw LlamaCppException('library_open_failed', '无法加载端侧推理运行时：$libraryPath',
          details: e);
    }
  }

  final String libraryPath;
  final void Function() backendInit;
  final void Function() backendFree;
  final void Function(
      Pointer<NativeFunction<_LogCallbackNative>>, Pointer<Void>) logSet;
  final LlamaModelParams Function() modelDefaultParams;
  final LlamaContextParams Function() contextDefaultParams;
  final LlamaSamplerChainParams Function() samplerChainDefaultParams;
  final Pointer<Void> Function(Pointer<Utf8>, LlamaModelParams)
      modelLoadFromFile;
  final void Function(Pointer<Void>) modelFree;
  final Pointer<Void> Function(Pointer<Void>) modelGetVocab;
  final int Function(Pointer<Void>) modelNCtxTrain;
  final int Function(Pointer<Void>) modelNLayer;
  final int Function(Pointer<Void>) modelNSize;
  final int Function(Pointer<Void>) modelNParams;
  final Pointer<Char> Function(Pointer<Void>, Pointer<Char>) modelChatTemplate;
  final int Function(Pointer<Void>) vocabNTokens;
  final bool Function(Pointer<Void>, int) vocabIsEog;
  final Pointer<Void> Function(Pointer<Void>, LlamaContextParams) initFromModel;
  final void Function(Pointer<Void>) freeContext;
  final int Function(Pointer<Void>) nCtx;
  final Pointer<Void> Function(Pointer<Void>) getMemory;
  final void Function(Pointer<Void>, bool) memoryClear;
  final int Function(
          Pointer<Void>, Pointer<Char>, int, Pointer<Int32>, int, bool, bool)
      tokenize;
  final int Function(Pointer<Void>, int, Pointer<Char>, int, int, bool)
      tokenToPiece;
  final int Function(Pointer<Utf8>, Pointer<LlamaChatMessage>, int, bool,
      Pointer<Char>, int) chatApplyTemplate;
  final int Function(Pointer<Void>, LlamaBatch) decode;
  final Pointer<Void> Function(LlamaSamplerChainParams) samplerChainInit;
  final void Function(Pointer<Void>, Pointer<Void>) samplerChainAdd;
  final Pointer<Void> Function(int, int, double, double, double)
      samplerInitPenalties;
  final Pointer<Void> Function(int) samplerInitTopK;
  final Pointer<Void> Function(double, int) samplerInitTopP;
  final Pointer<Void> Function(double) samplerInitTemp;
  final Pointer<Void> Function(int) samplerInitDist;
  final int Function(Pointer<Void>, Pointer<Void>, int) samplerSample;
  final void Function(Pointer<Void>) samplerFree;
}

/// `struct llama_chat_message` from llama.h b13465.
final class LlamaChatMessage extends Struct {
  external Pointer<Char> role;
  external Pointer<Char> content;
}

/// One loaded llama.cpp model + context, restricted to CPU inference.
///
/// Not thread-safe and intentionally synchronous: the production backend owns
/// it inside a dedicated worker isolate so the Flutter UI stays responsive and
/// cancellation can be signalled through a shared native flag.
class LlamaCppSession {
  LlamaCppSession._({
    required LlamaCppBindings bindings,
    required Pointer<Void> model,
    required Pointer<Void> context,
    required Pointer<Void> vocab,
    required NativeCallable<_LogCallbackNative> logCallback,
    required this.chatTemplate,
    required this.contextSize,
    required this.modelNCtxTrain,
    required this.modelLayers,
    required this.modelBytes,
    required this.modelParameters,
  })  : _bindings = bindings,
        _model = model,
        _context = context,
        _vocab = vocab,
        _logCallback = logCallback;

  final LlamaCppBindings _bindings;
  Pointer<Void> _model;
  Pointer<Void> _context;
  Pointer<Void> _vocab;
  final NativeCallable<_LogCallbackNative> _logCallback;

  /// Embedded GGUF chat template, or null when the model has none.
  final String? chatTemplate;
  final int contextSize;
  final int modelNCtxTrain;
  final int modelLayers;
  final int modelBytes;
  final int modelParameters;

  bool _disposed = false;
  bool _poisoned = false;

  String get libraryPath => _bindings.libraryPath;
  int get vocabSize => _bindings.vocabNTokens(_vocab);

  /// Loads [modelPath] with a CPU-only context of [contextSize] tokens.
  ///
  /// No network, no GPU backend and no model download happens here: the caller
  /// must have already downloaded and SHA-256 verified the file.
  static LlamaCppSession load({
    required String libraryPath,
    required String modelPath,
    int contextSize = 2048,
    int threads = 4,
    int batchSize = 512,
  }) {
    if (contextSize < 256) {
      throw ArgumentError.value(contextSize, 'contextSize', 'must be >= 256');
    }
    if (threads < 1 || threads > 32) {
      throw ArgumentError.value(threads, 'threads', 'must be 1..32');
    }
    if (batchSize < 64 || batchSize > contextSize) {
      throw ArgumentError.value(
          batchSize, 'batchSize', 'must be 64..contextSize');
    }
    final LlamaCppBindings bindings = LlamaCppBindings.open(libraryPath);
    final NativeCallable<_LogCallbackNative> logCallback =
        NativeCallable<_LogCallbackNative>.isolateLocal(
            (int level, Pointer<Char> text, Pointer<Void> userData) {});
    Pointer<Void>? model;
    Pointer<Void>? context;
    bool initialized = false;
    try {
      bindings.logSet(logCallback.nativeFunction, nullptr);
      _ensureNativeCpuBackends(libraryPath);
      bindings.backendInit();
      initialized = true;

      final LlamaModelParams modelParams = bindings.modelDefaultParams();
      modelParams.nGpuLayers = 0;
      modelParams.devices = nullptr;
      modelParams.mainGpu = 0;
      final Pointer<Utf8> modelPathNative = modelPath.toNativeUtf8();
      try {
        model = bindings.modelLoadFromFile(modelPathNative, modelParams);
      } finally {
        malloc.free(modelPathNative);
      }
      if (model == nullptr) {
        throw const LlamaCppException('model_load_failed', '模型加载失败');
      }

      final LlamaContextParams params = bindings.contextDefaultParams();
      params.nCtx = contextSize;
      params.nBatch = batchSize;
      params.nUbatch = batchSize;
      params.nSeqMax = 1;
      params.nThreads = threads;
      params.nThreadsBatch = threads;
      context = bindings.initFromModel(model, params);
      if (context == nullptr) {
        throw const LlamaCppException('context_create_failed', '推理上下文创建失败');
      }

      final Pointer<Void> vocab = bindings.modelGetVocab(model);
      if (vocab == nullptr) {
        throw const LlamaCppException('vocab_unavailable', '模型词表不可用');
      }
      final Pointer<Char> tmplPtr = bindings.modelChatTemplate(model, nullptr);
      final String? template =
          tmplPtr == nullptr ? null : tmplPtr.cast<Utf8>().toDartString();
      final int actualCtx = bindings.nCtx(context);
      return LlamaCppSession._(
        bindings: bindings,
        model: model,
        context: context,
        vocab: vocab,
        logCallback: logCallback,
        chatTemplate: template,
        contextSize: actualCtx,
        modelNCtxTrain: bindings.modelNCtxTrain(model),
        modelLayers: bindings.modelNLayer(model),
        modelBytes: bindings.modelNSize(model),
        modelParameters: bindings.modelNParams(model),
      );
    } on LlamaCppException {
      if (context != null && context != nullptr) {
        bindings.freeContext(context);
      }
      if (model != null && model != nullptr) {
        bindings.modelFree(model);
      }
      if (initialized) {
        bindings.backendFree();
      }
      logCallback.close();
      rethrow;
    } on Object catch (e) {
      if (context != null && context != nullptr) {
        bindings.freeContext(context);
      }
      if (model != null && model != nullptr) {
        bindings.modelFree(model);
      }
      if (initialized) {
        bindings.backendFree();
      }
      logCallback.close();
      throw LlamaCppException('model_load_exception', '模型加载异常', details: e);
    }
  }

  /// Applies the chat template embedded in the GGUF to [messages].
  String renderChat(List<LlamaChatInput> messages) {
    _ensureUsable();
    final String? template = chatTemplate;
    if (template == null || template.trim().isEmpty) {
      throw const LlamaCppException(
          'missing_chat_template', '该 GGUF 未内嵌可用的对话模板');
    }
    if (messages.isEmpty) {
      throw const LlamaCppException('empty_prompt', '对话消息为空');
    }
    final Pointer<LlamaChatMessage> nativeMessages =
        calloc<LlamaChatMessage>(messages.length);
    final List<Pointer<Utf8>> allocated = <Pointer<Utf8>>[];
    try {
      for (int i = 0; i < messages.length; i++) {
        final Pointer<Utf8> role = messages[i].role.toNativeUtf8();
        final Pointer<Utf8> content = messages[i].content.toNativeUtf8();
        allocated.add(role);
        allocated.add(content);
        nativeMessages[i].role = role.cast<Char>();
        nativeMessages[i].content = content.cast<Char>();
      }
      final Pointer<Utf8> templateNative = template.toNativeUtf8();
      allocated.add(templateNative);
      int capacity = 256;
      for (final LlamaChatInput m in messages) {
        capacity += (m.role.length + m.content.length) * 2;
      }
      Pointer<Char> buffer = calloc<Char>(capacity);
      int written = _bindings.chatApplyTemplate(templateNative, nativeMessages,
          messages.length, true, buffer, capacity);
      if (written > capacity) {
        calloc.free(buffer);
        buffer = calloc<Char>(written + 1);
        capacity = written + 1;
        written = _bindings.chatApplyTemplate(templateNative, nativeMessages,
            messages.length, true, buffer, capacity);
      }
      if (written <= 0) {
        calloc.free(buffer);
        throw const LlamaCppException('chat_template_failed', '模型内嵌对话模板无法应用');
      }
      try {
        return utf8.decode(buffer.cast<Uint8>().asTypedList(written));
      } finally {
        calloc.free(buffer);
      }
    } finally {
      for (final Pointer<Utf8> p in allocated) {
        malloc.free(p);
      }
      calloc.free(nativeMessages);
    }
  }

  /// Encodes [text] into vocabulary token IDs using the model tokenizer.
  List<int> tokenize(String text,
      {bool addSpecial = true, bool parseSpecial = true}) {
    _ensureUsable();
    final List<int> bytes = utf8.encode(text);
    final Pointer<Uint8> textPtr = calloc<Uint8>(bytes.length + 1);
    Pointer<Int32> tokensPtr = nullptr;
    try {
      textPtr.asTypedList(bytes.length).setAll(0, bytes);
      int needed = _bindings.tokenize(_vocab, textPtr.cast<Char>(),
          bytes.length, nullptr, 0, addSpecial, parseSpecial);
      if (needed < 0) {
        needed = -needed;
      }
      if (needed == 0) {
        return const <int>[];
      }
      tokensPtr = calloc<Int32>(needed + 8);
      final int actual = _bindings.tokenize(_vocab, textPtr.cast<Char>(),
          bytes.length, tokensPtr, needed + 8, addSpecial, parseSpecial);
      if (actual < 0) {
        throw LlamaCppException('tokenize_failed', '提示词分词失败',
            details: 'required=${-actual}');
      }
      return tokensPtr.asTypedList(actual).toList(growable: false);
    } finally {
      if (tokensPtr != nullptr) {
        calloc.free(tokensPtr);
      }
      calloc.free(textPtr);
    }
  }

  /// Runs one fresh, single-turn generation.
  ///
  /// [cancelFlagAddress] optionally points at an `int32` in process memory;
  /// any non-zero value requests cooperative cancellation, checked before
  /// prompt chunks and before every token. KV state and sampler state are
  /// cleared/rebuilt per call, so every request is independent and deterministic
  /// for a given [seed].
  LlamaCppGeneration generate({
    required List<LlamaChatInput> messages,
    int maxTokens = 96,
    double temperature = 0.7,
    int topK = 20,
    double topP = 0.8,
    double repeatPenalty = 1.05,
    int seed = 42,
    int? cancelFlagAddress,
  }) {
    _ensureUsable();
    if (maxTokens < 1 || maxTokens > 512) {
      throw RangeError.range(maxTokens, 1, 512, 'maxTokens');
    }
    if (!temperature.isFinite || temperature < 0 || temperature > 2) {
      throw ArgumentError.value(temperature, 'temperature', 'must be in 0..2');
    }
    if (topK < 0 || topK > 256) {
      throw RangeError.range(topK, 0, 256, 'topK');
    }
    if (!topP.isFinite || topP <= 0 || topP > 1) {
      throw ArgumentError.value(topP, 'topP', 'must be in (0, 1]');
    }
    if (!repeatPenalty.isFinite || repeatPenalty < 0.5 || repeatPenalty > 2) {
      throw ArgumentError.value(
          repeatPenalty, 'repeatPenalty', 'must be in 0.5..2');
    }

    final Stopwatch totalWatch = Stopwatch()..start();
    final String prompt = renderChat(messages);
    final List<int> promptIds =
        tokenize(prompt, addSpecial: true, parseSpecial: true);
    if (promptIds.isEmpty) {
      throw const LlamaCppException('empty_prompt_tokens', '提示词分词结果为空');
    }
    if (promptIds.length + maxTokens > contextSize) {
      throw LlamaCppContextOverflowException(
        promptTokens: promptIds.length,
        maxTokens: maxTokens,
        contextSize: contextSize,
      );
    }
    if (_isCancelled(cancelFlagAddress)) {
      return LlamaCppGeneration(
        text: '',
        promptTokens: promptIds.length,
        completionTokens: 0,
        finishReason: 'cancelled',
        elapsedMs: totalWatch.elapsedMilliseconds,
        firstTokenMs: 0,
      );
    }

    Pointer<Char> pieceBuffer = nullptr;
    int pieceBufferLength = 0;
    Pointer<Void> sampler = nullptr;
    try {
      final Pointer<Void> memory = _bindings.getMemory(_context);
      if (memory == nullptr) {
        throw const LlamaCppException('memory_unavailable', '上下文缓存不可用');
      }
      _bindings.memoryClear(memory, true);

      // Prompt prefill in bounded chunks; positions advance automatically.
      int offset = 0;
      while (offset < promptIds.length) {
        if (_isCancelled(cancelFlagAddress)) {
          return LlamaCppGeneration(
            text: '',
            promptTokens: promptIds.length,
            completionTokens: 0,
            finishReason: 'cancelled',
            elapsedMs: totalWatch.elapsedMilliseconds,
            firstTokenMs: 0,
          );
        }
        // 256-token chunks keep cancellation/timeout responsive even during a
        // long prefill; the worker checks the cancel flag between chunks.
        final int count = (promptIds.length - offset).clamp(1, 256).toInt();
        final int rc =
            _decodeTokens(promptIds.sublist(offset, offset + count), offset);
        if (rc != 0) {
          _poisoned = true;
          throw LlamaCppException(
              'prompt_decode_failed', '提示词解码失败（llama_decode=$rc）');
        }
        offset += count;
      }

      final LlamaSamplerChainParams chainParams =
          _bindings.samplerChainDefaultParams();
      chainParams.noPerf = true;
      sampler = _bindings.samplerChainInit(chainParams);
      if (sampler == nullptr) {
        throw const LlamaCppException('sampler_init_failed', '采样器初始化失败');
      }
      if (repeatPenalty > 1.0) {
        _bindings.samplerChainAdd(
            sampler,
            _bindings.samplerInitPenalties(
                vocabSize, 64, repeatPenalty, 0.0, 0.0));
      }
      if (topK > 0) {
        _bindings.samplerChainAdd(sampler, _bindings.samplerInitTopK(topK));
      }
      if (topP < 1.0) {
        _bindings.samplerChainAdd(sampler, _bindings.samplerInitTopP(topP, 1));
      }
      if (temperature > 0) {
        _bindings.samplerChainAdd(
            sampler, _bindings.samplerInitTemp(temperature));
      }
      _bindings.samplerChainAdd(
          sampler, _bindings.samplerInitDist(seed & 0xffffffff));

      // copy:true is required: the source is a reusable native token buffer,
      // not an immutable Dart byte list.
      final BytesBuilder bytes = BytesBuilder();
      int completionTokens = 0;
      int firstTokenMs = 0;
      String finishReason = 'length';
      while (completionTokens < maxTokens) {
        if (_isCancelled(cancelFlagAddress)) {
          finishReason = 'cancelled';
          break;
        }
        final int token = _bindings.samplerSample(sampler, _context, -1);
        if (_bindings.vocabIsEog(_vocab, token)) {
          finishReason = 'stop';
          break;
        }
        if (pieceBuffer == nullptr) {
          pieceBufferLength = 64;
          pieceBuffer = calloc<Char>(pieceBufferLength);
        }
        int pieceLength = _bindings.tokenToPiece(
            _vocab, token, pieceBuffer, pieceBufferLength, 0, false);
        if (pieceLength < 0) {
          calloc.free(pieceBuffer);
          pieceBufferLength = -pieceLength + 8;
          pieceBuffer = calloc<Char>(pieceBufferLength);
          pieceLength = _bindings.tokenToPiece(
              _vocab, token, pieceBuffer, pieceBufferLength, 0, false);
        }
        if (pieceLength < 0) {
          _poisoned = true;
          throw const LlamaCppException('detokenize_failed', '模型输出解码失败');
        }
        if (pieceLength > 0) {
          bytes.add(pieceBuffer.cast<Uint8>().asTypedList(pieceLength));
          if (completionTokens == 0) {
            firstTokenMs = totalWatch.elapsedMilliseconds;
          }
          completionTokens++;
        }
        if (completionTokens >= maxTokens) {
          finishReason = 'length';
          break;
        }
        // The sampled token becomes input for the next position. Positions are
        // passed explicitly (the old batch_get_one auto-position helper is no
        // longer used by upstream's own examples on this ABI).
        final int rc = _decodeTokens(
            <int>[token], promptIds.length + completionTokens - 1);
        if (rc != 0) {
          _poisoned = true;
          throw LlamaCppException(
              'token_decode_failed', '逐词解码失败（llama_decode=$rc）');
        }
      }
      totalWatch.stop();
      final String text = utf8.decode(bytes.takeBytes(), allowMalformed: true);
      return LlamaCppGeneration(
        text: text,
        promptTokens: promptIds.length,
        completionTokens: completionTokens,
        finishReason: finishReason,
        elapsedMs: totalWatch.elapsedMilliseconds,
        firstTokenMs: firstTokenMs,
      );
    } finally {
      if (sampler != nullptr) {
        _bindings.samplerFree(sampler);
      }
      if (pieceBuffer != nullptr) {
        calloc.free(pieceBuffer);
      }
    }
  }

  /// Decodes [tokens] at explicit positions starting at [nPast].
  ///
  /// Uses the classic `llama_batch` struct fields directly (still exported by
  /// b13465) instead of relying on auto-position helpers. Only the last token
  /// in the batch is asked for logits, which is all sampling needs.
  int _decodeTokens(List<int> tokens, int nPast) {
    final int n = tokens.length;
    final Pointer<Int32> tokenPtr = calloc<Int32>(n);
    final Pointer<Int32> posPtr = calloc<Int32>(n);
    final Pointer<Int32> seqCountPtr = calloc<Int32>(n);
    final Pointer<Int8> logitsPtr = calloc<Int8>(n);
    final Pointer<Pointer<Int32>> seqIdPtr = calloc<Pointer<Int32>>(n);
    final Pointer<Int32> seqZero = calloc<Int32>(1);
    final Pointer<LlamaBatch> batch = calloc<LlamaBatch>(1);
    try {
      for (int i = 0; i < n; i++) {
        tokenPtr[i] = tokens[i];
        posPtr[i] = nPast + i;
        seqCountPtr[i] = 1;
        seqIdPtr[i] = seqZero;
        logitsPtr[i] = 1;
      }
      batch.ref.nTokens = n;
      batch.ref.token = tokenPtr;
      batch.ref.embd = nullptr;
      batch.ref.pos = posPtr;
      batch.ref.nSeqId = seqCountPtr;
      batch.ref.seqId = seqIdPtr;
      batch.ref.logits = logitsPtr;
      return _bindings.decode(_context, batch.ref);
    } finally {
      calloc.free(batch);
      calloc.free(seqZero);
      calloc.free(seqIdPtr);
      calloc.free(logitsPtr);
      calloc.free(seqCountPtr);
      calloc.free(posPtr);
      calloc.free(tokenPtr);
    }
  }

  bool _isCancelled(int? address) {
    if (address == null) {
      return false;
    }
    return Pointer<Int32>.fromAddress(address).value != 0;
  }

  void _ensureUsable() {
    if (_disposed) {
      throw const LlamaCppException('disposed', '推理会话已释放');
    }
    if (_poisoned) {
      throw const LlamaCppException('session_unusable', '推理会话出错后不可再用，需要重新加载');
    }
  }

  /// Frees the context, model and backend. Safe to call more than once.
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _bindings.freeContext(_context);
    _bindings.modelFree(_model);
    _bindings.backendFree();
    _logCallback.close();
    _context = nullptr;
    _model = nullptr;
    _vocab = nullptr;
  }
}

/// CPU backends are separately loadable modules: `ggml-cpu-*.dll` on Windows
/// and `libggml-cpu-android_*.so` on Android. ggml's default search path
/// (executable directory / cwd) does not include an Android app's native
/// library directory, so Android explicitly asks ggml to scan it.
void _ensureNativeCpuBackends(String libraryPath) {
  if (Platform.isWindows) {
    _ensureWindowsCpuBackends(libraryPath);
  } else if (Platform.isAndroid) {
    _ensureAndroidCpuBackends();
  }
}

/// On Windows, when the runtime was injected from another directory
/// (tests/probes), ask ggml to scan that directory explicitly before the
/// first model load. The shipped app keeps the DLLs next to luyu.exe.
void _ensureWindowsCpuBackends(String libraryPath) {
  if (!Platform.isWindows) {
    return;
  }
  final File libraryFile = File(libraryPath);
  if (!libraryFile.isAbsolute) {
    return;
  }
  final String dir = libraryFile.parent.path;
  final File ggmlFile = File('$dir${Platform.pathSeparator}ggml.dll');
  if (!ggmlFile.existsSync()) {
    return;
  }
  try {
    final DynamicLibrary ggml = DynamicLibrary.open(ggmlFile.path);
    final int Function(Pointer<Utf8>) loadAll = ggml.lookupFunction<
        Size Function(Pointer<Utf8>),
        int Function(Pointer<Utf8>)>('ggml_backend_load_all_from_path');
    final Pointer<Utf8> dirPtr = dir.toNativeUtf8();
    try {
      loadAll(dirPtr);
    } finally {
      malloc.free(dirPtr);
    }
  } on Object {
    // Executable-directory auto-discovery remains the primary path for the
    // shipped app; failure here is reported later by model load diagnostics.
  }
}

void _ensureAndroidCpuBackends() {
  try {
    final String? dir = _androidNativeLibraryDirectory();
    if (dir == null || dir.isEmpty) {
      return;
    }
    // libggml.so is already loaded as a DT_NEEDED dependency of libllama.so;
    // opening by soname lets the Android linker resolve it in the app's
    // native-library namespace without hard-coding an install path.
    final DynamicLibrary ggml = DynamicLibrary.open('libggml.so');
    final int Function(Pointer<Utf8>) loadAll = ggml.lookupFunction<
        Size Function(Pointer<Utf8>),
        int Function(Pointer<Utf8>)>('ggml_backend_load_all_from_path');
    final Pointer<Utf8> dirPtr = dir.toNativeUtf8();
    try {
      loadAll(dirPtr);
    } finally {
      malloc.free(dirPtr);
    }
  } on Object {
    // If this fails, LlamaCppSession.load will surface a model load failure
    // and the app falls back to rule-based answers.
  }
}

String? _androidNativeLibraryDirectory() {
  if (!Platform.isAndroid) {
    return null;
  }
  try {
    return extractAndroidNativeLibDirFromMaps(
        File('/proc/self/maps').readAsStringSync());
  } on Object {
    return null;
  }
}

/// Extracts the directory that holds the loaded `libllama.so` / `libggml.so`
/// from Linux/Android `/proc/self/maps`. Exposed as a pure function so it can
/// be unit-tested on any host.
///
/// Android installs extracted native libraries under
/// `/data/app/.../lib/arm64/libllama.so` (the app sets
/// `android.packaging.jniLibs.useLegacyPackaging = true` so ggml's directory scan can find the
/// CPU backend modules). Entries ending in ` (deleted)` are ignored.
String? extractAndroidNativeLibDirFromMaps(String mapsText) {
  final RegExp mapLine = RegExp(r'^\S+\s+\S+\s+\S+\s+\S+\s+\S+\s+(/.*)$');
  for (final String line in mapsText.split('\n')) {
    final RegExpMatch? match = mapLine.firstMatch(line.trim());
    if (match == null) {
      continue;
    }
    final String path = match.group(1)!;
    if (path.endsWith(' (deleted)')) {
      continue;
    }
    if (!path.endsWith('/libllama.so') && !path.endsWith('/libggml.so')) {
      continue;
    }
    final int slash = path.lastIndexOf('/');
    if (slash > 0) {
      return path.substring(0, slash);
    }
  }
  return null;
}
