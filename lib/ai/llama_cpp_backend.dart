import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

import 'ayou_generation.dart';
import 'llama_cpp_ffi.dart';

/// Real on-device llama.cpp backend (Windows x64 and Android arm64 runtime
/// libraries; native libs are shipped with the app, models are downloaded).
///
/// The blocking C API runs in a dedicated worker isolate. The UI isolate sends
/// generation requests over ports and cancels by writing `1` to a shared
/// native `int32`, which the worker checks before every token. A full reply
/// is returned as one result; token streaming is intentionally not exposed
/// yet because 阿游 only renders a complete bubble.
class LlamaCppIsolateBackend implements AyouGenerationBackend {
  LlamaCppIsolateBackend({String? libraryPath})
      : _libraryPathOverride = libraryPath;

  /// Explicit runtime library path (tests/probes). When null, the standard
  /// path for the current OS is used.
  final String? _libraryPathOverride;

  Isolate? _isolate;
  ReceivePort? _replyPort;
  ReceivePort? _errorPort;
  ReceivePort? _exitPort;
  SendPort? _commandSendPort;
  Pointer<Int32>? _cancelFlag;
  Completer<void>? _ready;
  Completer<AyouGenerationResult>? _pending;
  Completer<void>? _exitCompleter;
  int? _activeRequestId;
  int _nextRequestId = 1;
  bool _loaded = false;
  bool _disposed = false;
  bool _disposing = false;
  int _contextSize = 0;
  Map<String, Object?> _metadata = const <String, Object?>{};

  @override
  String get backendId => 'llama.cpp';

  @override
  String get backendVersion => 'b13465';

  @override
  bool get isLoaded => _loaded && !_disposed && !_disposing;

  @override
  int get contextSize => _contextSize;

  @override
  Map<String, Object?> get loadMetadata => _metadata;

  /// Resolves the library path used when none was injected.
  String resolveLibraryPath() {
    final String? override = _libraryPathOverride;
    if (override != null && override.trim().isNotEmpty) {
      return override;
    }
    if (Platform.isWindows) {
      return '${File(Platform.resolvedExecutable).parent.path}${Platform.pathSeparator}llama.dll';
    }
    if (Platform.isAndroid) {
      return 'libllama.so';
    }
    if (Platform.isLinux) {
      return '${File(Platform.resolvedExecutable).parent.path}${Platform.pathSeparator}libllama.so';
    }
    if (Platform.isMacOS) {
      return '${File(Platform.resolvedExecutable).parent.path}${Platform.pathSeparator}libllama.dylib';
    }
    throw AyouBackendException(
        'unsupported_platform', '当前平台没有可用的端侧 llama.cpp 运行时');
  }

  @override
  Future<void> load({
    required String modelPath,
    int contextSize = 2048,
    int threads = 4,
    int batchSize = 512,
  }) async {
    if (_disposed || _disposing) {
      throw const AyouBackendException('disposed', '推理后端已释放');
    }
    if (_isolate != null) {
      throw const AyouBackendException('already_loaded', '推理后端已经加载');
    }
    final String libraryPath = resolveLibraryPath();
    final Pointer<Int32> flag = calloc<Int32>(1);
    flag.value = 0;
    _cancelFlag = flag;

    final ReceivePort replyPort = ReceivePort();
    final ReceivePort errorPort = ReceivePort();
    final ReceivePort exitPort = ReceivePort();
    _replyPort = replyPort;
    _errorPort = errorPort;
    _exitPort = exitPort;

    final Completer<void> ready = Completer<void>();
    final Completer<void> exited = Completer<void>();
    _ready = ready;
    _exitCompleter = exited;

    replyPort.listen(_handleWorkerMessage);
    errorPort.listen((dynamic event) {
      final String detail =
          event is List && event.isNotEmpty ? '${event.first}' : '$event';
      _failAll(AyouBackendException('worker_error', '推理进程异常：$detail'));
    });
    exitPort.listen((dynamic _) {
      if (!exited.isCompleted) {
        exited.complete();
      }
      if (!_disposing && !_disposed) {
        _failAll(
            const AyouBackendException('worker_exited', '推理进程意外退出，请重新加载模型'));
      }
    });

    try {
      _isolate = await Isolate.spawn<Map<String, Object?>>(
        _ayouLlamaWorkerMain,
        <String, Object?>{
          'replyPort': replyPort.sendPort,
          'libraryPath': libraryPath,
          'modelPath': modelPath,
          'contextSize': contextSize,
          'threads': threads,
          'batchSize': batchSize,
          'cancelAddress': flag.address,
        },
        errorsAreFatal: true,
        onError: errorPort.sendPort,
        onExit: exitPort.sendPort,
        debugName: 'ayou-llama-worker',
      );
    } on Object catch (e) {
      await _cleanupFailedSpawn();
      throw AyouBackendException('worker_spawn_failed', '无法启动推理线程：$e');
    }

    try {
      await ready.future;
    } on AyouBackendException {
      await _hardCleanupAfterFailedLoad();
      rethrow;
    }
  }

  void _handleWorkerMessage(dynamic raw) {
    if (raw is! Map) {
      return;
    }
    final Map<String, Object?> msg = Map<String, Object?>.from(raw);
    switch (msg['type']) {
      case 'loaded':
        _loaded = true;
        _commandSendPort = msg['commandPort'] as SendPort?;
        _contextSize = msg['contextSize'] as int? ?? 0;
        final Object? meta = msg['metadata'];
        _metadata = meta is Map
            ? Map<String, Object?>.from(meta)
            : const <String, Object?>{};
        final Completer<void>? ready = _ready;
        _ready = null;
        if (ready != null && !ready.isCompleted) {
          ready.complete();
        }
      case 'loadError':
        final Completer<void>? ready = _ready;
        _ready = null;
        final AyouBackendException error = AyouBackendException(
          msg['code'] as String? ?? 'model_load_failed',
          msg['message'] as String? ?? '模型加载失败',
        );
        if (ready != null && !ready.isCompleted) {
          ready.completeError(error);
        }
      case 'result':
        if (_activeRequestId != null && msg['id'] != _activeRequestId) {
          return;
        }
        _activeRequestId = null;
        final Completer<AyouGenerationResult>? pending = _takePending();
        if (pending != null && !pending.isCompleted) {
          pending.complete(AyouGenerationResult(
            text: msg['text'] as String? ?? '',
            promptTokens: msg['promptTokens'] as int? ?? 0,
            completionTokens: msg['completionTokens'] as int? ?? 0,
            finishReason: msg['finishReason'] as String? ?? 'stop',
            elapsedMs: msg['elapsedMs'] as int? ?? 0,
            firstTokenMs: msg['firstTokenMs'] as int? ?? 0,
          ));
        }
      case 'error':
        _activeRequestId = null;
        final Completer<AyouGenerationResult>? pending = _takePending();
        if (pending != null && !pending.isCompleted) {
          pending.completeError(AyouBackendException(
            msg['code'] as String? ?? 'generation_failed',
            msg['message'] as String? ?? '模型生成失败',
          ));
        }
      case 'disposed':
        if (_exitCompleter != null && !_exitCompleter!.isCompleted) {
          _exitCompleter!.complete();
        }
    }
  }

  Completer<AyouGenerationResult>? _takePending() {
    final Completer<AyouGenerationResult>? pending = _pending;
    _pending = null;
    return pending;
  }

  void _failAll(AyouBackendException error) {
    _loaded = false;
    final Completer<void>? ready = _ready;
    _ready = null;
    if (ready != null && !ready.isCompleted) {
      ready.completeError(error);
    }
    final Completer<AyouGenerationResult>? pending = _takePending();
    _activeRequestId = null;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(error);
    }
    if (_exitCompleter != null && !_exitCompleter!.isCompleted) {
      _exitCompleter!.complete();
    }
  }

  @override
  Future<AyouGenerationResult> generate(AyouGenerationRequest request) {
    if (_disposed || _disposing) {
      throw const AyouBackendException('disposed', '推理后端已释放');
    }
    final SendPort? commands = _commandSendPort;
    final Pointer<Int32>? flag = _cancelFlag;
    if (!_loaded || commands == null || flag == null) {
      throw const AyouBackendException('backend_not_ready', '端侧模型尚未就绪');
    }
    if (_pending != null) {
      throw const AyouBackendException('busy', '上一条回答还在生成中');
    }
    flag.value = 0;
    final int id = _nextRequestId++;
    _activeRequestId = id;
    final Completer<AyouGenerationResult> completer =
        Completer<AyouGenerationResult>();
    _pending = completer;
    commands.send(<String, Object?>{
      'type': 'generate',
      'id': id,
      'messages': <Map<String, String>>[
        for (final AyouPromptMessage m in request.messages)
          <String, String>{'role': m.role, 'content': m.content},
      ],
      'maxTokens': request.maxTokens,
      'temperature': request.temperature,
      'topK': request.topK,
      'topP': request.topP,
      'repeatPenalty': request.repeatPenalty,
      'seed': request.seed,
    });
    return completer.future;
  }

  @override
  void cancel() {
    final Pointer<Int32>? flag = _cancelFlag;
    if (flag != null) {
      try {
        flag.value = 1;
      } on Object {
        // Flag may already have been freed during shutdown.
      }
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    if (_disposing) {
      final Future<void>? exit = _exitCompleter?.future;
      if (exit != null) {
        try {
          await exit.timeout(const Duration(seconds: 3));
        } on Object {
          // Fall through: the first dispose call performs the hard cleanup.
        }
      }
      return;
    }
    _disposing = true;
    final Isolate? isolate = _isolate;
    final SendPort? commands = _commandSendPort;
    final bool wasLoaded = _loaded;
    bool workerStopped = !wasLoaded;
    cancel();
    if (isolate != null) {
      if (wasLoaded && commands != null) {
        try {
          commands.send(const <String, Object?>{'type': 'dispose'});
          final Completer<void>? exited = _exitCompleter;
          if (exited != null) {
            await exited.future.timeout(const Duration(seconds: 3));
            workerStopped = true;
          }
        } on Object {
          // Timeout or closed port: kill below.
        }
      }
      try {
        isolate.kill(priority: Isolate.immediate);
      } on Object {
        // Already exited.
      }
      if (!workerStopped) {
        final Completer<void>? exited = _exitCompleter;
        if (exited != null) {
          try {
            await exited.future.timeout(const Duration(milliseconds: 400));
            workerStopped = true;
          } on Object {
            // A worker stuck inside native decode may not observe the kill
            // promptly; in that case its cancel flag is intentionally leaked
            // rather than freed while native code could still read it.
          }
        }
      }
    }
    _failAll(const AyouBackendException('disposed', '推理后端已释放'));
    _closePortsAndFreeFlag(freeNativeFlag: workerStopped || isolate == null);
    _loaded = false;
    _isolate = null;
    _disposing = false;
    _disposed = true;
  }

  Future<void> _cleanupFailedSpawn() async {
    _failAll(const AyouBackendException('worker_spawn_failed', '无法启动推理线程'));
    _closePortsAndFreeFlag();
    _isolate = null;
    _ready = null;
  }

  Future<void> _hardCleanupAfterFailedLoad() async {
    final Isolate? isolate = _isolate;
    if (isolate != null) {
      try {
        isolate.kill(priority: Isolate.immediate);
      } on Object {
        // Already exited.
      }
    }
    _loaded = false;
    _closePortsAndFreeFlag();
    _isolate = null;
    _ready = null;
    _exitCompleter = null;
    _disposed = false;
    _disposing = false;
  }

  void _closePortsAndFreeFlag({bool freeNativeFlag = true}) {
    _replyPort?.close();
    _errorPort?.close();
    _exitPort?.close();
    _replyPort = null;
    _errorPort = null;
    _exitPort = null;
    _commandSendPort = null;
    final Pointer<Int32>? flag = _cancelFlag;
    _cancelFlag = null;
    if (flag != null && freeNativeFlag) {
      try {
        calloc.free(flag);
      } on Object {
        // Ignore double-free protection.
      }
    }
  }
}

/// Worker isolate entry point. Runs the synchronous C API off the UI thread and
/// replies on [replyPort]; commands arrive on the main-created [commandPort].
Future<void> _ayouLlamaWorkerMain(Map<String, Object?> init) async {
  final SendPort reply = init['replyPort'] as SendPort;
  final Pointer<Int32> cancelFlag =
      Pointer<Int32>.fromAddress(init['cancelAddress'] as int);
  final String libraryPath = init['libraryPath'] as String;

  LlamaCppSession? session;
  ReceivePort? commands;
  try {
    _preloadWindowsRuntimeDependencies(libraryPath);
    session = LlamaCppSession.load(
      libraryPath: libraryPath,
      modelPath: init['modelPath'] as String,
      contextSize: init['contextSize'] as int,
      threads: init['threads'] as int,
      batchSize: init['batchSize'] as int,
    );
    commands = ReceivePort();
    reply.send(<String, Object?>{
      'type': 'loaded',
      'commandPort': commands.sendPort,
      'contextSize': session.contextSize,
      'metadata': <String, Object?>{
        'modelLayers': session.modelLayers,
        'modelBytes': session.modelBytes,
        'modelParameters': session.modelParameters,
        'contextTrain': session.modelNCtxTrain,
        'vocabSize': session.vocabSize,
        'chatTemplatePresent': session.chatTemplate != null,
      },
    });
  } on LlamaCppException catch (e) {
    reply.send(<String, Object?>{
      'type': 'loadError',
      'code': e.code,
      'message': e.details == null ? e.message : '${e.message}：${e.details}',
    });
    return;
  } on Object catch (e) {
    reply.send(<String, Object?>{
      'type': 'loadError',
      'code': 'load_failed',
      'message': '$e',
    });
    return;
  }

  final ReceivePort inbox = commands;
  try {
    await for (final dynamic raw in inbox) {
      if (raw is! Map) {
        continue;
      }
      final Map<String, Object?> msg = Map<String, Object?>.from(raw);
      final String type = msg['type'] as String? ?? '';
      if (type == 'dispose') {
        session?.dispose();
        session = null;
        reply.send(const <String, Object?>{'type': 'disposed'});
        inbox.close();
        return;
      }
      if (type != 'generate') {
        continue;
      }
      final Object? id = msg['id'];
      try {
        final List<LlamaChatInput> messages = <LlamaChatInput>[
          for (final dynamic item in (msg['messages'] as List<dynamic>))
            LlamaChatInput(
              role: (item as Map<dynamic, dynamic>)['role'] as String,
              content: item['content'] as String,
            ),
        ];
        final LlamaCppGeneration result = session!.generate(
          messages: messages,
          maxTokens: msg['maxTokens'] as int,
          temperature: (msg['temperature'] as num).toDouble(),
          topK: msg['topK'] as int,
          topP: (msg['topP'] as num).toDouble(),
          repeatPenalty: (msg['repeatPenalty'] as num).toDouble(),
          seed: msg['seed'] as int,
          cancelFlagAddress: cancelFlag.address,
        );
        reply.send(<String, Object?>{
          'type': 'result',
          'id': id,
          'text': result.text,
          'promptTokens': result.promptTokens,
          'completionTokens': result.completionTokens,
          'finishReason': result.finishReason,
          'elapsedMs': result.elapsedMs,
          'firstTokenMs': result.firstTokenMs,
        });
      } on LlamaCppContextOverflowException catch (e) {
        reply.send(<String, Object?>{
          'type': 'error',
          'id': id,
          'code': 'context_overflow',
          'message': e.message,
        });
      } on LlamaCppException catch (e) {
        reply.send(<String, Object?>{
          'type': 'error',
          'id': id,
          'code': e.code,
          'message': e.message,
        });
      } on Object catch (e) {
        reply.send(<String, Object?>{
          'type': 'error',
          'id': id,
          'code': 'generation_failed',
          'message': '$e',
        });
      }
    }
  } finally {
    session?.dispose();
    inbox.close();
  }
}

/// On Windows, dependencies of `llama.dll` (`ggml*.dll`, `libomp.dll`) are
/// resolved by the loader from the executable directory. When the library was
/// injected from another directory (tests/probes), preload its siblings first
/// so the same absolute-path open works without modifying PATH.
void _preloadWindowsRuntimeDependencies(String libraryPath) {
  if (!Platform.isWindows) {
    return;
  }
  final File libraryFile = File(libraryPath);
  if (!libraryFile.isAbsolute) {
    return;
  }
  final Directory dir = libraryFile.parent;
  if (!dir.existsSync()) {
    return;
  }
  // Dart opens DLLs with the default loader search path, which does not
  // include the injected library's own directory. Add it explicitly so tests
  // and probes can load a runtime that lives outside the executable folder
  // (the shipped app already has llama.dll next to luyu.exe).
  try {
    final DynamicLibrary kernel32 = DynamicLibrary.open('kernel32.dll');
    final int Function(Pointer<Utf16>) setDllDirectory =
        kernel32.lookupFunction<Int32 Function(Pointer<Utf16>),
            int Function(Pointer<Utf16>)>('SetDllDirectoryW');
    final Pointer<Utf16> dirPtr = dir.path.toNativeUtf16();
    try {
      setDllDirectory(dirPtr);
    } finally {
      malloc.free(dirPtr);
    }
  } on Object {
    // Best effort; exe-adjacent runtimes do not need this.
  }
  final String sep = Platform.pathSeparator;
  final List<String> names = <String>[
    'ggml-base.dll',
    'libomp.dll',
    'ggml.dll'
  ];
  try {
    final List<String> cpuModules = dir
        .listSync()
        .whereType<File>()
        .map((File f) => f.path.split(sep).last)
        .where((String name) =>
            name.toLowerCase().startsWith('ggml-cpu-') &&
            name.toLowerCase().endsWith('.dll'))
        .toList()
      ..sort();
    names.addAll(cpuModules);
  } on Object {
    // The session open reports the authoritative loader error.
  }
  for (final String name in names) {
    final File candidate = File('${dir.path}$sep$name');
    if (!candidate.existsSync()) {
      continue;
    }
    try {
      DynamicLibrary.open(candidate.path);
    } on Object {
      // Missing optional CPU variant: the backend loader picks another.
    }
  }
}
