import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/ai/ayou_cancel_token.dart';
import 'package:luyu/ai/ayou_chat_models.dart';
import 'package:luyu/ai/ayou_generation.dart';
import 'package:luyu/ai/ayou_local_ai_engine.dart';
import 'package:luyu/ai/ayou_model_store.dart';
import 'package:luyu/ai/ayou_prompt.dart';

class _FakeStore implements AyouModelStore {
  String? installedPath;
  int resolveCalls = 0;
  int downloadCalls = 0;
  AyouModelStoreException? downloadError;
  Completer<void>? downloadGate;
  Completer<void>? downloadStarted;
  AyouCancellationToken? lastToken;
  int totalToReport = 1000;

  @override
  Future<bool> isInstalled(AyouChatModelSpec spec) async =>
      installedPath != null;

  @override
  Future<String?> resolve(AyouChatModelSpec spec) async {
    resolveCalls++;
    return installedPath;
  }

  @override
  Future<String> download(
    AyouChatModelSpec spec, {
    required void Function(int received, int total) onProgress,
    required AyouCancellationToken cancelToken,
  }) async {
    downloadCalls++;
    lastToken = cancelToken;
    onProgress(250, totalToReport);
    downloadStarted?.complete();
    if (downloadGate != null) {
      await downloadGate!.future;
    }
    if (cancelToken.isCancelled) {
      throw const AyouModelStoreException('cancelled', 'cancelled by test');
    }
    if (downloadError != null) {
      throw downloadError!;
    }
    onProgress(totalToReport, totalToReport);
    installedPath = '/verified/${spec.fileName}';
    return installedPath!;
  }

  @override
  Future<void> remove(AyouChatModelSpec spec) async {
    installedPath = null;
  }
}

class _FakeBackend implements AyouGenerationBackend {
  bool autoComplete = true;
  bool respondToCancel = false;
  Completer<void>? loadGate;
  Completer<void>? loadStarted;
  AyouBackendException? loadError;
  String resultText = '模型回答';

  int loadCalls = 0;
  int generateCalls = 0;
  int cancelCalls = 0;
  int disposeCalls = 0;
  bool _loaded = false;
  int _contextSize = 0;
  int? lastContextSize;
  int? lastThreads;
  int? lastBatchSize;
  String? lastModelPath;
  AyouGenerationRequest? lastRequest;
  Completer<AyouGenerationResult>? _pending;

  @override
  String get backendId => 'fake-backend';

  @override
  String get backendVersion => '1.0';

  @override
  bool get isLoaded => _loaded;

  @override
  int get contextSize => _contextSize;

  @override
  Map<String, Object?> get loadMetadata => <String, Object?>{'fake': true};

  @override
  Future<void> load({
    required String modelPath,
    int contextSize = 2048,
    int threads = 4,
    int batchSize = 512,
  }) async {
    loadCalls++;
    lastModelPath = modelPath;
    lastContextSize = contextSize;
    lastThreads = threads;
    lastBatchSize = batchSize;
    loadStarted?.complete();
    if (loadGate != null) {
      await loadGate!.future;
    }
    if (loadError != null) {
      throw loadError!;
    }
    _loaded = true;
    _contextSize = contextSize;
  }

  @override
  Future<AyouGenerationResult> generate(AyouGenerationRequest request) {
    generateCalls++;
    lastRequest = request;
    final Completer<AyouGenerationResult> completer =
        Completer<AyouGenerationResult>();
    _pending = completer;
    if (autoComplete) {
      scheduleMicrotask(() => complete(resultText));
    }
    return completer.future;
  }

  void complete(String text, {String finishReason = 'stop'}) {
    final Completer<AyouGenerationResult>? pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(AyouGenerationResult(
        text: text,
        promptTokens: 123,
        completionTokens: 8,
        finishReason: finishReason,
        elapsedMs: 600,
        firstTokenMs: 200,
      ));
    }
  }

  void fail(String code, String message) {
    final Completer<AyouGenerationResult>? pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(AyouBackendException(code, message));
    }
  }

  @override
  void cancel() {
    cancelCalls++;
    if (respondToCancel && _pending != null && !_pending!.isCompleted) {
      complete('', finishReason: 'cancelled');
    }
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
    _loaded = false;
    if (_pending != null && !_pending!.isCompleted) {
      if (respondToCancel) {
        complete('', finishReason: 'cancelled');
      } else {
        fail('disposed', 'disposed by test');
      }
    }
  }
}

const AyouPromptRequest _request = AyouPromptRequest(
  message: '客人问附近有什么好吃的，请给一句示例。',
  languageCode: 'zh',
  context: AyouPromptContext(
    pageTitle: '情景对话 · 酒店前台',
    currentQuestion: '怎样推荐附近美食？',
    dueMistakePrompts: <String>['把“推荐”说成“推选”'],
    doneTaskKeys: <String>{'vocab'},
    streakDays: 3,
  ),
);

void main() {
  late _FakeStore store;
  late List<_FakeBackend> backends;
  late AyouLocalAiEngine engine;
  void Function(_FakeBackend)? configureNextBackend;

  AyouLocalAiEngine buildEngine({
    Duration generationTimeout = const Duration(seconds: 2),
    Duration loadTimeout = const Duration(seconds: 2),
    int? maxOutputTokens,
    void Function(_FakeBackend)? setupBackend,
  }) {
    backends = <_FakeBackend>[];
    configureNextBackend = setupBackend;
    return AyouLocalAiEngine(
      store: store,
      backendFactory: () {
        final _FakeBackend backend = _FakeBackend();
        backends.add(backend);
        configureNextBackend?.call(backend);
        return backend;
      },
      generationTimeout: generationTimeout,
      loadTimeout: loadTimeout,
      threads: 3,
      maxOutputTokens: maxOutputTokens,
      // Deliberately out of range: the engine must clamp, not forward.
      temperature: 99,
      topK: 999,
      topP: 9,
      repeatPenalty: 9,
      seedGenerator: () => 7,
    );
  }

  setUp(() {
    store = _FakeStore();
    configureNextBackend = null;
    engine = buildEngine();
  });

  tearDown(() async {
    await engine.dispose();
  });

  test('初始化：未安装时如实处于 notDownloaded，不创建后端', () async {
    await engine.initialize();
    expect(engine.status.state, AyouEngineState.notDownloaded);
    expect(engine.status.modelSpec.id, defaultAyouChatModelId);
    expect(engine.status.modelName, mnnPocketQ4Model.displayName);
    expect(backends, isEmpty);
    expect(store.resolveCalls, 1);
    expect(store.downloadCalls, 0);
  });

  test('初始化：本地已安装则校验后加载 → ready，并传递上下文大小/线程数', () async {
    store.installedPath = '/verified/mnn.gguf';
    final _FakeBackend backend = _FakeBackend()
      ..loadGate = Completer<void>()
      ..loadStarted = Completer<void>();
    backends = <_FakeBackend>[backend];
    engine = AyouLocalAiEngine(
      store: store,
      backendFactory: () => backend,
      threads: 3,
      seedGenerator: () => 7,
    );
    final Future<void> init = engine.initialize();
    await backend.loadStarted!.future;
    expect(engine.status.state, AyouEngineState.loading);
    backend.loadGate!.complete();
    await init;
    expect(backend.lastModelPath, '/verified/mnn.gguf');
    expect(backend.lastContextSize, mnnPocketQ4Model.contextSize);
    expect(backend.lastThreads, 3);
    expect(backend.lastBatchSize, 512);
    expect(engine.status.state, AyouEngineState.ready);
    expect(engine.status.detail, contains('fake-backend 1.0'));
  });

  test('按需下载状态机：downloading → verifying → loading → ready，仅下载一次', () async {
    late _FakeBackend backend;
    engine = buildEngine(setupBackend: (_FakeBackend b) {
      backend = b;
      b.loadGate = Completer<void>();
      b.loadStarted = Completer<void>();
    });
    final List<AyouEngineState> states = <AyouEngineState>[];
    engine.statusStream.listen((AyouEngineStatus s) => states.add(s.state));
    await engine.initialize();
    store.downloadGate = Completer<void>();
    store.downloadStarted = Completer<void>();
    final Future<void> first = engine.downloadModel();
    await store.downloadStarted!.future;
    await Future<void>.delayed(Duration.zero);
    expect(engine.status.state, AyouEngineState.downloading);
    expect(engine.status.progress, closeTo(0.25, 0.0001));
    expect(engine.status.receivedBytes, 250);
    expect(engine.status.totalBytes, 1000);
    // 并发调用加入同一个下载 Future，不重复触发下载。
    final Future<void> second = engine.downloadModel();
    expect(store.downloadCalls, 1);
    store.downloadGate!.complete();
    while (backends.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }
    await backend.loadStarted!.future;
    expect(engine.status.state, AyouEngineState.loading);
    backend.loadGate!.complete();
    await Future.wait(<Future<void>>[first, second]);
    expect(engine.status.state, AyouEngineState.ready);
    expect(store.downloadCalls, 1);
    expect(backends, hasLength(1));
    await pumpEventQueue();
    expect(
        states,
        containsAllInOrder(<AyouEngineState>[
          AyouEngineState.notDownloaded,
          AyouEngineState.downloading,
          AyouEngineState.verifying,
          AyouEngineState.loading,
          AyouEngineState.ready,
        ]));
    // ready 后再次调用直接返回，不重下不重载。
    await engine.downloadModel();
    expect(store.downloadCalls, 1);
    expect(backend.loadCalls, 1);
  });

  test('生成参数被强制限制在安全范围；上下文进入消息；模型输出被清洗', () async {
    store.installedPath = '/verified/mnn.gguf';
    engine = buildEngine(maxOutputTokens: 999);
    await engine.initialize();
    final _FakeBackend backend = backends.single;
    backend.resultText = '  阿游：可以试试“这附近有一家小馆子，味道不错”。  \n\n\n欢迎光临！<|im_end|>';
    final AyouEngineAnswer answer = await engine.generate(_request);
    final AyouGenerationRequest sent = backend.lastRequest!;
    expect(sent.maxTokens, AyouGenerationLimits.maxTokens); // 160，而不是请求的 999
    expect(sent.temperature, AyouGenerationLimits.maxTemperature);
    expect(sent.topK, AyouGenerationLimits.maxTopK);
    expect(sent.topP, AyouGenerationLimits.maxTopP);
    expect(sent.repeatPenalty, AyouGenerationLimits.maxRepeatPenalty);
    expect(sent.seed, 7);
    expect(sent.messages.first.role, 'system');
    expect(sent.messages.first.content, contains('情景对话 · 酒店前台'));
    expect(sent.messages.first.content, contains('把“推荐”说成“推选”'));
    expect(sent.messages.last.content, _request.message);

    expect(answer.text, '可以试试“这附近有一家小馆子，味道不错”。\n\n欢迎光临！');
    expect(answer.modelSpec.id, defaultAyouChatModelId);
    expect(answer.backendId, 'fake-backend');
    expect(answer.contextFieldsUsed, contains('当前页面'));
    expect(answer.promptTruncated, isFalse);
    expect(answer.promptTokens, 123);
    expect(answer.decodeTokensPerSecond, closeTo(17.5, 0.001)); // (8-1)/400ms
    expect(engine.status.state, AyouEngineState.ready);
  });

  test('默认输出上限来自模型规格（96 tokens）', () async {
    store.installedPath = '/verified/mnn.gguf';
    engine = buildEngine();
    await engine.initialize();
    await engine.generate(_request);
    expect(backends.single.lastRequest!.maxTokens, 96);
  });

  test('未就绪直接回退原因，不调用后端', () async {
    await engine.initialize();
    await expectLater(
      engine.generate(_request),
      throwsA(isA<AyouEngineException>()
          .having((AyouEngineException e) => e.code, 'code', 'not_downloaded')),
    );
    expect(backends, isEmpty);
    expect(engine.status.state, AyouEngineState.notDownloaded);
  });

  test('空消息/超长消息在生成前被拒绝', () async {
    store.installedPath = '/verified/mnn.gguf';
    await engine.initialize();
    final _FakeBackend backend = backends.single;
    await expectLater(
      engine
          .generate(const AyouPromptRequest(message: '  ', languageCode: 'zh')),
      throwsA(isA<AyouEngineException>()
          .having((AyouEngineException e) => e.code, 'code', 'empty_message')),
    );
    await expectLater(
      engine.generate(AyouPromptRequest(
          message: '长' * (AyouPromptLimits.maxUserMessageRunes + 1),
          languageCode: 'zh')),
      throwsA(isA<AyouEngineException>().having(
          (AyouEngineException e) => e.code, 'code', 'message_too_long')),
    );
    expect(backend.generateCalls, 0);
    expect(engine.status.state, AyouEngineState.ready);
  });

  test('生成超时且后端响应取消：返回 timeout，保留模型 ready', () async {
    engine = buildEngine(generationTimeout: const Duration(milliseconds: 80));
    store.installedPath = '/verified/mnn.gguf';
    await engine.initialize();
    final _FakeBackend backend = backends.single;
    backend.autoComplete = false;
    backend.respondToCancel = true;
    final Stopwatch watch = Stopwatch()..start();
    await expectLater(
      engine.generate(_request),
      throwsA(isA<AyouEngineException>()
          .having((AyouEngineException e) => e.code, 'code', 'timeout')),
    );
    watch.stop();
    expect(backend.cancelCalls, greaterThanOrEqualTo(1));
    expect(backend.disposeCalls, 0);
    expect(engine.status.state, AyouEngineState.ready);
    expect(engine.status.errorCode, isNull);
    expect(watch.elapsedMilliseconds, lessThan(1000));

    // 超时取消不会破坏后续请求。
    backend.autoComplete = true;
    backend.respondToCancel = false;
    backend.resultText = '恢复后的回答';
    final AyouEngineAnswer answer = await engine.generate(_request);
    expect(answer.text, '恢复后的回答');
  });

  test('后端无视取消导致超时：安全卸载并标记 error，下一次可 retryLoad', () async {
    engine = buildEngine(generationTimeout: const Duration(milliseconds: 60));
    store.installedPath = '/verified/mnn.gguf';
    await engine.initialize();
    final _FakeBackend backend = backends.single;
    backend.autoComplete = false;
    backend.respondToCancel = false; // 模拟卡死
    await expectLater(
      engine.generate(_request),
      throwsA(isA<AyouEngineException>()
          .having((AyouEngineException e) => e.code, 'code', 'timeout')),
    );
    expect(engine.status.state, AyouEngineState.error);
    expect(engine.status.errorCode, 'timeout');
    expect(backend.disposeCalls, 1);

    // 下一次请求立即回退，不会复用坏后端。
    await expectLater(
      engine.generate(_request),
      throwsA(isA<AyouEngineException>().having(
          (AyouEngineException e) => e.code, 'code', 'model_not_ready')),
    );

    // backendFactory 闭包会创建新的 fake 并加入 backends；retryLoad 成功后 ready。
    await engine.retryLoad();
    expect(engine.status.state, AyouEngineState.ready);
    expect(backends, hasLength(2));
    expect(backends.last.loadCalls, 1);
  });

  test('用户主动取消：返回 cancelled，不把半截内容当回答，状态回到 ready', () async {
    store.installedPath = '/verified/mnn.gguf';
    await engine.initialize();
    final _FakeBackend backend = backends.single;
    backend.autoComplete = false;
    backend.respondToCancel = true;
    final Future<AyouEngineAnswer> pending = engine.generate(_request);
    await pumpEventQueue();
    expect(engine.status.state, AyouEngineState.generating);
    engine.cancelGeneration();
    await expectLater(
      pending,
      throwsA(isA<AyouEngineException>()
          .having((AyouEngineException e) => e.code, 'code', 'cancelled')),
    );
    expect(engine.status.state, AyouEngineState.ready);
    expect(engine.status.errorCode, isNull);
    expect(backend.cancelCalls, greaterThanOrEqualTo(1));
  });

  test('单飞：生成中再次提问立即返回 busy，不并发调用后端', () async {
    store.installedPath = '/verified/mnn.gguf';
    await engine.initialize();
    final _FakeBackend backend = backends.single;
    backend.autoComplete = false;
    final Future<AyouEngineAnswer> first = engine.generate(_request);
    await pumpEventQueue();
    await expectLater(
      engine.generate(_request),
      throwsA(isA<AyouEngineException>()
          .having((AyouEngineException e) => e.code, 'code', 'busy')),
    );
    expect(backend.generateCalls, 1);
    backend.complete('只调用一次');
    expect((await first).text, '只调用一次');
    expect(engine.status.state, AyouEngineState.ready);
  });

  test('后端生成异常：卸载坏会话、状态 error，错误码为 generation_failed', () async {
    store.installedPath = '/verified/mnn.gguf';
    await engine.initialize();
    final _FakeBackend backend = backends.single;
    backend.autoComplete = false;
    final Future<AyouEngineAnswer> pending = engine.generate(_request);
    await pumpEventQueue();
    backend.fail('decode_failed', 'native decode failed');
    await expectLater(
      pending,
      throwsA(isA<AyouEngineException>().having(
          (AyouEngineException e) => e.code, 'code', 'generation_failed')),
    );
    expect(engine.status.state, AyouEngineState.error);
    expect(engine.status.errorCode, 'decode_failed');
    expect(backend.disposeCalls, 1);
  });

  test('上下文超限：标记 context_overflow，后端保持 ready 可继续', () async {
    store.installedPath = '/verified/mnn.gguf';
    await engine.initialize();
    final _FakeBackend backend = backends.single;
    backend.autoComplete = false;
    final Future<AyouEngineAnswer> pending = engine.generate(_request);
    await pumpEventQueue();
    backend.fail('context_overflow', 'too long');
    await expectLater(
      pending,
      throwsA(isA<AyouEngineException>().having(
          (AyouEngineException e) => e.code, 'code', 'context_overflow')),
    );
    expect(engine.status.state, AyouEngineState.ready);
    expect(backend.disposeCalls, 0);
  });

  test('模型只输出空白/标记：拒绝为空输出，不冒充有效回答', () async {
    store.installedPath = '/verified/mnn.gguf';
    await engine.initialize();
    final _FakeBackend backend = backends.single;
    backend.resultText = '  \n <|im_end|> \uFFFD ';
    await expectLater(
      engine.generate(_request),
      throwsA(isA<AyouEngineException>()
          .having((AyouEngineException e) => e.code, 'code', 'empty_output')),
    );
    expect(engine.status.state, AyouEngineState.ready);
  });

  test('加载失败：状态 error 并释放后端；不抛异常给初始化方', () async {
    store.installedPath = '/verified/mnn.gguf';
    final _FakeBackend backend = _FakeBackend()
      ..loadError =
          const AyouBackendException('library_open_failed', 'dll missing');
    backends.add(backend);
    engine = AyouLocalAiEngine(store: store, backendFactory: () => backend);
    await engine.initialize();
    expect(engine.status.state, AyouEngineState.error);
    expect(engine.status.errorCode, 'library_open_failed');
    expect(engine.status.detail, contains('library_open_failed'));
    expect(backend.disposeCalls, 1);
    await expectLater(
      engine.generate(_request),
      throwsA(isA<AyouEngineException>().having(
          (AyouEngineException e) => e.code, 'code', 'model_not_ready')),
    );
  });

  test('下载完整性失败：状态 error + integrity；可重新调用 downloadModel 重试', () async {
    await engine.initialize();
    store.downloadError =
        const AyouModelStoreException('integrity', 'sha mismatch');
    await engine.downloadModel();
    expect(engine.status.state, AyouEngineState.error);
    expect(engine.status.errorCode, 'integrity');
    expect(engine.status.detail, contains('校验失败'));
    expect(backends, isEmpty);

    store.downloadError = null;
    await engine.downloadModel();
    expect(engine.status.state, AyouEngineState.ready);
    expect(store.downloadCalls, 2);
  });

  test('取消下载：downloadModel 以 notDownloaded 收敛，不进入加载', () async {
    await engine.initialize();
    store.downloadGate = Completer<void>();
    store.downloadStarted = Completer<void>();
    final Future<void> downloading = engine.downloadModel();
    await store.downloadStarted!.future;
    engine.cancelDownload();
    expect(store.lastToken!.isCancelled, isTrue);
    store.downloadGate!.complete();
    await downloading;
    expect(engine.status.state, AyouEngineState.notDownloaded);
    expect(engine.status.detail, contains('已取消'));
    expect(backends, isEmpty);
  });

  test('加载超时：状态 error + load_timeout，后端被释放', () async {
    final _FakeBackend backend = _FakeBackend()..loadGate = Completer<void>();
    engine = AyouLocalAiEngine(
      store: store,
      backendFactory: () => backend,
      loadTimeout: const Duration(milliseconds: 60),
    );
    store.installedPath = '/verified/mnn.gguf';
    await engine.initialize();
    expect(engine.status.state, AyouEngineState.error);
    expect(engine.status.errorCode, 'load_timeout');
    expect(backend.disposeCalls, 1);
  });

  test('切换模型：空闲时按是否已安装切换状态', () async {
    store.installedPath = '/verified/mnn.gguf';
    await engine.initialize();
    expect(engine.status.state, AyouEngineState.ready);
    store.installedPath = null;
    await engine.selectModel(qwen25HalfBModel);
    expect(engine.modelSpec.id, qwen25HalfBModel.id);
    expect(engine.status.state, AyouEngineState.notDownloaded);
    expect(engine.status.modelName, qwen25HalfBModel.displayName);
  });

  test('不支持的平台/ABI：初始即 error，不检查/不下载/不加载，安全回退', () async {
    engine = AyouLocalAiEngine(
      store: store,
      backendFactory: () {
        final _FakeBackend backend = _FakeBackend();
        backends.add(backend);
        return backend;
      },
      unsupportedPlatformReason: 'Android 端侧模型当前仅支持 arm64-v8a，本机继续使用规则提示',
    );
    expect(engine.isPlatformSupported, isFalse);
    expect(engine.status.state, AyouEngineState.error);
    expect(engine.status.errorCode, 'unsupported_platform');
    expect(engine.status.detail, contains('arm64-v8a'));
    await engine.initialize();
    expect(store.resolveCalls, 0);
    await engine.downloadModel();
    expect(store.downloadCalls, 0);
    expect(backends, isEmpty);
    expect(engine.status.state, AyouEngineState.error);
    await expectLater(
      engine.generate(_request),
      throwsA(isA<AyouEngineException>().having(
          (AyouEngineException e) => e.code, 'code', 'model_not_ready')),
    );
    expect(backends, isEmpty);
  });
}
