import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/ai/ayou_cancel_token.dart';
import 'package:luyu/ai/ayou_chat_models.dart';
import 'package:luyu/ai/ayou_generation.dart';
import 'package:luyu/ai/ayou_local_ai_engine.dart';
import 'package:luyu/ai/ayou_model_store.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/json_store.dart';
import 'package:luyu/features/assistant/ayou_ai_service.dart';
import 'package:luyu/features/assistant/ayou_assistant_models.dart';
import 'package:luyu/features/assistant/ayou_on_device_ai_service.dart';

class _Store implements AyouModelStore {
  String? installedPath;
  Completer<void>? downloadGate;
  Completer<void>? downloadStarted;
  AyouCancellationToken? lastToken;
  int downloadCalls = 0;

  @override
  Future<bool> isInstalled(AyouChatModelSpec spec) async =>
      installedPath != null;

  @override
  Future<String?> resolve(AyouChatModelSpec spec) async => installedPath;

  @override
  Future<String> download(
    AyouChatModelSpec spec, {
    required void Function(int received, int total) onProgress,
    required AyouCancellationToken cancelToken,
  }) async {
    downloadCalls++;
    lastToken = cancelToken;
    onProgress(spec.bytes ~/ 2, spec.bytes);
    downloadStarted?.complete();
    if (downloadGate != null) {
      await downloadGate!.future;
    }
    if (cancelToken.isCancelled) {
      throw const AyouModelStoreException('cancelled', 'cancelled');
    }
    onProgress(spec.bytes, spec.bytes);
    installedPath = '/verified/${spec.fileName}';
    return installedPath!;
  }

  @override
  Future<void> remove(AyouChatModelSpec spec) async {
    installedPath = null;
  }
}

class _Backend implements AyouGenerationBackend {
  bool autoComplete = true;
  bool respondToCancel = false;
  String resultText = '可以试试“这附近有一家小馆子，味道不错”。';
  int generateCalls = 0;
  int cancelCalls = 0;
  int disposeCalls = 0;
  AyouGenerationRequest? lastRequest;
  Completer<AyouGenerationResult>? _pending;
  bool _loaded = false;

  @override
  String get backendId => 'fake-model';

  @override
  String get backendVersion => 'test';

  @override
  bool get isLoaded => _loaded;

  @override
  int get contextSize => 2048;

  @override
  Map<String, Object?> get loadMetadata => const <String, Object?>{};

  @override
  Future<void> load({
    required String modelPath,
    int contextSize = 2048,
    int threads = 4,
    int batchSize = 512,
  }) async {
    _loaded = true;
  }

  @override
  Future<AyouGenerationResult> generate(AyouGenerationRequest request) {
    generateCalls++;
    lastRequest = request;
    final Completer<AyouGenerationResult> completer =
        Completer<AyouGenerationResult>();
    _pending = completer;
    if (autoComplete) {
      scheduleMicrotask(() => _complete(resultText));
    }
    return completer.future;
  }

  void _complete(String text, {String finishReason = 'stop'}) {
    final Completer<AyouGenerationResult>? pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(AyouGenerationResult(
        text: text,
        promptTokens: 100,
        completionTokens: 12,
        finishReason: finishReason,
        elapsedMs: 500,
        firstTokenMs: 150,
      ));
    }
  }

  @override
  void cancel() {
    cancelCalls++;
    if (respondToCancel && _pending != null && !_pending!.isCompleted) {
      _complete('', finishReason: 'cancelled');
    }
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
    _loaded = false;
    if (_pending != null && !_pending!.isCompleted) {
      if (respondToCancel) {
        _complete('', finishReason: 'cancelled');
      } else {
        final Completer<AyouGenerationResult> pending = _pending!;
        _pending = null;
        pending.completeError(
            const AyouBackendException('disposed', 'disposed by test'));
      }
    }
  }

  void completeLater(String text) => _complete(text);
}

AyouAiRequest _request({
  String message = '客人问附近有什么好吃的，我该怎么回答？',
  AppLanguage language = AppLanguage.zh,
  String? quickPlayId,
}) {
  return AyouAiRequest(
    message: message,
    history: const <AyouAiTurn>[
      AyouAiTurn(fromUser: true, text: '我在练酒店前台。'),
      AyouAiTurn(fromUser: false, text: '好，我们先练推荐美食。'),
    ],
    language: language,
    quickPlayId: quickPlayId,
    snapshot: const AyouStudySnapshot(
      doneTaskKeys: <String>{'vocab'},
      dueReviews: 2,
      streakDays: 4,
      totalStars: 18,
      roleName: '酒店前台实习生',
      nextNodeTitle: '餐厅预订',
      nextStageTitle: '听懂客人的饮食禁忌',
      nextStageKind: '听力',
      weakestNodeTitle: '酒店入住与礼宾',
      pageTitle: '情景对话 · 酒店前台',
      pageHint: '先回应客人，再给具体推荐。',
      currentQuestion: '客人问附近有什么好吃的，怎样用中文推荐？',
      dueMistakePrompts: <String>['把“推荐”说成“推选”', '忘记说“可以试试”'],
    ),
  );
}

void main() {
  late _Store store;
  late _Backend backend;
  late AyouLocalAiEngine engine;
  late AyouOnDeviceAiService service;

  AyouOnDeviceAiService buildService({
    bool autoInitialize = true,
    Duration generationTimeout = const Duration(seconds: 2),
    bool enableMalayModel = false,
  }) {
    backend = _Backend();
    engine = AyouLocalAiEngine(
      store: store,
      backendFactory: () => backend,
      generationTimeout: generationTimeout,
      seedGenerator: () => 7,
    );
    return AyouOnDeviceAiService(
      engine: engine,
      autoInitialize: autoInitialize,
      enableMalayModel: enableMalayModel,
    );
  }

  setUp(() {
    store = _Store();
  });

  tearDown(() {
    service.dispose();
  });

  test('没有模型：状态映射 notDownloaded；回复是规则文本且 fromModel=false', () async {
    service = buildService();
    await pumpEventQueue();
    expect(service.status.state, AyouAiModelState.notDownloaded);
    final AyouAiRequest request = _request();
    final AyouAiReply reply = await service.reply(request);
    expect(reply.fromModel, isFalse);
    expect(reply.text, ayouRuleReply(request));
    expect(service.lastFallbackReason, 'not_downloaded');
    expect(reply.suggestions, isNotEmpty);
    expect(backend.generateCalls, 0);
  });

  test('下载 → 加载 → 就绪→ 真实模型回答：fromModel=true 且上下文进入 prompt', () async {
    store.downloadGate = Completer<void>();
    store.downloadStarted = Completer<void>();
    service = buildService();
    await pumpEventQueue();
    expect(service.status.state, AyouAiModelState.notDownloaded);

    final bool accepted = await service.downloadModel();
    expect(accepted, isTrue);
    await store.downloadStarted!.future;
    await pumpEventQueue();
    expect(service.status.state, AyouAiModelState.loading);
    expect(service.status.progress, closeTo(0.5, 0.001));
    expect(service.status.modelName, mnnPocketQ4Model.displayName);
    // 下载中回复仍安全走规则。
    final AyouAiReply during = await service.reply(_request());
    expect(during.fromModel, isFalse);
    expect(service.lastFallbackReason, 'downloading');

    store.downloadGate!.complete();
    await pumpEventQueue(times: 20);
    expect(service.status.state, AyouAiModelState.ready);
    expect(service.status.modelName, mnnPocketQ4Model.displayName);
    expect(service.lastModelId, mnnPocketQ4Model.id);

    final AyouAiReply reply = await service.reply(_request());
    expect(reply.fromModel, isTrue);
    expect(reply.text, '可以试试“这附近有一家小馆子，味道不错”。');
    expect(service.lastFallbackReason, isNull);
    expect(reply.suggestions, isNotEmpty);
    expect(backend.generateCalls, 1);
    final List<AyouPromptMessage> messages = backend.lastRequest!.messages;
    final String system = messages.first.content;
    expect(system, contains('情景对话 · 酒店前台'));
    expect(system, contains('客人问附近有什么好吃的，怎样用中文推荐？'));
    expect(system, contains('先回应客人，再给具体推荐。'));
    expect(system, contains('把“推荐”说成“推选”'));
    expect(system, contains('酒店前台实习生'));
    expect(system, contains('把“推荐”说成“推选”'));
    expect(system, contains('餐厅预订'));
    expect(system, contains('1/3'));
    expect(
        messages.any((AyouPromptMessage m) => m.content == '我在练酒店前台。'), isTrue);
    expect(messages.last.content, contains('客人问附近有什么好吃的'));
  });

  test('模型超时：回退规则并带诚实说明，fromModel=false、原因 timeout', () async {
    store.installedPath = '/verified/mnn.gguf';
    service = buildService(generationTimeout: const Duration(milliseconds: 70));
    await pumpEventQueue(times: 10);
    expect(service.status.state, AyouAiModelState.ready);
    backend.autoComplete = false;
    backend.respondToCancel = true;

    final AyouAiRequest request = _request();
    final AyouAiReply reply = await service.reply(request);
    expect(reply.fromModel, isFalse);
    expect(service.lastFallbackReason, 'timeout');
    expect(reply.text, startsWith('刚才本机模型没能接上话，先用规则提示回答：'));
    expect(reply.text, contains(ayouRuleReply(request)));
    expect(backend.cancelCalls, greaterThanOrEqualTo(1));
    // 后端响应了取消：模型仍保持 ready，可继续使用。
    expect(service.status.state, AyouAiModelState.ready);
    expect(service.engine.status.errorCode, isNull);
  });

  test('模型只返回空白：fromModel=false、原因 empty_output，不伪造模型回答', () async {
    store.installedPath = '/verified/mnn.gguf';
    service = buildService();
    await pumpEventQueue(times: 10);
    backend.resultText = '  <|im_end|> \n ';
    final AyouAiReply reply = await service.reply(_request());
    expect(reply.fromModel, isFalse);
    expect(service.lastFallbackReason, 'empty_output');
    expect(reply.text, startsWith('刚才本机模型没能接上话'));
    expect(service.status.state, AyouAiModelState.ready);
  });

  test('主动取消生成：reply 以规则兜底收敛，原因 cancelled', () async {
    store.installedPath = '/verified/mnn.gguf';
    service = buildService();
    await pumpEventQueue(times: 10);
    backend.autoComplete = false;
    backend.respondToCancel = true;
    final Future<AyouAiReply> pending = service.reply(_request());
    await pumpEventQueue(times: 10);
    expect(backend.generateCalls, 1);
    service.cancelGeneration();
    final AyouAiReply reply = await pending;
    expect(reply.fromModel, isFalse);
    expect(service.lastFallbackReason, 'cancelled');
    expect(reply.text, startsWith('刚才本机模型没能接上话'));
    expect(service.status.state, AyouAiModelState.ready);
  });

  test('马来语默认不调用未评估的模型生成，直接规则兜底并标明原因', () async {
    store.installedPath = '/verified/mnn.gguf';
    service = buildService();
    await pumpEventQueue(times: 10);
    final AyouAiRequest request = _request(
      message: 'Bagaimana saya boleh mencadangkan restoran?',
      language: AppLanguage.ms,
    );
    final AyouAiReply reply = await service.reply(request);
    expect(reply.fromModel, isFalse);
    expect(reply.text, ayouRuleReply(request));
    expect(service.lastFallbackReason, 'language_unsupported');
    expect(backend.generateCalls, 0);
  });

  test('进度/任务/错题/下一步类问题确定性走规则；开放问答仍走模型', () async {
    store.installedPath = '/verified/mnn.gguf';
    service = buildService();
    await pumpEventQueue(times: 10);
    for (final String message in <String>[
      '今天还剩什么任务？',
      '下一步学什么？',
      '我的错题要复习吗？',
    ]) {
      final AyouAiRequest request = _request(message: message);
      final AyouAiReply reply = await service.reply(request);
      expect(reply.fromModel, isFalse, reason: message);
      expect(reply.text, ayouRuleReply(request), reason: message);
      expect(service.lastFallbackReason, 'snapshot_rule_route',
          reason: message);
      if (message == '今天还剩什么任务？') {
        expect(reply.text, contains('1/3'));
        expect(reply.text, contains('情景对话'));
        expect(reply.text, contains('语音打卡'));
      }
    }
    final AyouAiRequest english = _request(
        message: 'What tasks are left today?', language: AppLanguage.en);
    final AyouAiReply englishReply = await service.reply(english);
    expect(englishReply.fromModel, isFalse);
    expect(englishReply.text, ayouRuleReply(english));
    expect(service.lastFallbackReason, 'snapshot_rule_route');
    expect(backend.generateCalls, 0);

    // 开放问句不命中规则路由，仍由真实模型返回。
    final AyouAiReply open =
        await service.reply(_request(message: '客人问“这附近有什么好吃的”，我该怎么自然回答？'));
    expect(open.fromModel, isTrue);
    expect(service.lastFallbackReason, isNull);
    expect(backend.generateCalls, 1);
  });

  test('启用马来语模型开关后按正常模型流程返回 fromModel=true', () async {
    store.installedPath = '/verified/mnn.gguf';
    service = buildService(enableMalayModel: true);
    await pumpEventQueue(times: 10);
    backend.resultText =
        'Anda boleh mencadangkan restoran yang mesra keluarga.';
    final AyouAiReply reply = await service.reply(_request(
      message: 'Bagaimana hendak mencadangkan restoran?',
      language: AppLanguage.ms,
    ));
    expect(reply.fromModel, isTrue);
    expect(reply.text, 'Anda boleh mencadangkan restoran yang mesra keluarga.');
    expect(
        backend.lastRequest!.messages.first.content, contains('Bahasa Melayu'));
  });

  test('状态变化会通过 ChangeNotifier 通知；dispose 释放引擎与订阅', () async {
    store.downloadGate = Completer<void>();
    store.downloadStarted = Completer<void>();
    service = buildService();
    int notifications = 0;
    service.addListener(() => notifications++);
    await pumpEventQueue(times: 5);
    expect(notifications, greaterThan(0));
    await service.downloadModel();
    await store.downloadStarted!.future;
    await pumpEventQueue(times: 5);
    expect(service.status.state, AyouAiModelState.loading);
    store.downloadGate!.complete();
    await pumpEventQueue(times: 20);
    expect(service.status.state, AyouAiModelState.ready);
    final int beforeDispose = notifications;
    service.dispose();
    await pumpEventQueue(times: 10);
    expect(backend.disposeCalls, greaterThanOrEqualTo(1));
    expect(notifications, beforeDispose);
  });

  test('初始化不自动下载：已安装才加载；取消下载后状态回到未下载', () async {
    store.downloadGate = Completer<void>();
    store.downloadStarted = Completer<void>();
    service = buildService();
    await pumpEventQueue(times: 10);
    expect(store.downloadCalls, 0);
    await service.downloadModel();
    await store.downloadStarted!.future;
    service.cancelDownload();
    expect(store.lastToken!.isCancelled, isTrue);
    store.downloadGate!.complete();
    await pumpEventQueue(times: 20);
    expect(service.status.state, AyouAiModelState.notDownloaded);
    expect(backend.generateCalls, 0);
  });

  test('模型目录与切换：两个可选模型、未安装不自动下载，切回已下载模型不重复下载', () async {
    service = buildService();
    await pumpEventQueue(times: 10);
    expect(
      service.modelChoices.map((AyouChatModelSpec spec) => spec.id).toList(),
      <String>[mnnPocketQ4Model.id, qwen25HalfBModel.id],
    );
    expect(service.selectedModelChoice.id, mnnPocketQ4Model.id);
    expect(await service.isModelInstalled(mnnPocketQ4Model.id), isFalse);
    expect(await service.isModelInstalled('not-a-model'), isFalse);
    expect(store.downloadCalls, 0);

    expect(await service.switchModel(qwen25HalfBModel.id), isTrue);
    await pumpEventQueue(times: 10);
    expect(service.selectedModelChoice.id, qwen25HalfBModel.id);
    expect(service.status.state, AyouAiModelState.notDownloaded);
    expect(store.downloadCalls, 0, reason: '切换本身不应偷偷下载');
    expect(backend.generateCalls, 0);

    expect(await service.downloadModel(), isTrue);
    await pumpEventQueue(times: 20);
    expect(service.status.state, AyouAiModelState.ready);
    expect(service.status.modelName, contains('Qwen'));
    expect(await service.isModelInstalled(qwen25HalfBModel.id), isTrue);
    expect(store.downloadCalls, 1);

    expect(await service.switchModel(mnnPocketQ4Model.id), isTrue);
    await pumpEventQueue(times: 20);
    expect(service.selectedModelChoice.id, mnnPocketQ4Model.id);
    expect(service.status.state, AyouAiModelState.ready);
    expect(backend.generateCalls, 0);
    expect(await service.switchModel('not-a-model'), isFalse);
  });

  test('互动玩法：用户消息仍是短标签，活动指令只进 system；后续回答保留活动 id', () async {
    store.installedPath = '/verified/mnn.gguf';
    service = buildService();
    await pumpEventQueue(times: 10);
    expect(service.status.state, AyouAiModelState.ready);
    const Map<String, String> validReply = <String, String>{
      'quiz': '中国游客问：“洗手间在哪里？”你会怎么用中文回答？',
      'rolePlay': '您好，我第一次来，能麻烦您帮我一下吗？',
      'rephrase': '“我要这个”可以改成：“您好，麻烦您拿这个给我看看，可以吗？”',
      'cheer': '你已经完成了词汇打卡，很棒！下一步只练两分钟对话吧。',
    };
    for (final AppLanguage language in <AppLanguage>[
      AppLanguage.zh,
      AppLanguage.en,
    ]) {
      for (final AyouQuickPlay play in ayouQuickPlays(language)) {
        backend.resultText = validReply[play.id]!;
        final AyouAiReply reply = await service.reply(
          _request(
            message: play.label,
            language: language,
            quickPlayId: play.id,
          ),
        );
        expect(reply.fromModel, isTrue,
            reason: '${language.name}:${play.id} 不应被规则路由拦截');
        expect(service.lastFallbackReason, isNull);
        final List<AyouPromptMessage> messages = backend.lastRequest!.messages;
        expect(messages.first.role, 'system');
        expect(messages.first.content, contains(play.prompt));
        expect(messages.last.role, 'user');
        expect(messages.last.content, play.label, reason: '不能把展开的规则当成学员原话发给模型');
        expect(
          messages.every((AyouPromptMessage m) => m.content != play.prompt),
          isTrue,
          reason: '长指令不应出现在任何聊天消息里（只应在 system 块内）',
        );
        if (language == AppLanguage.zh) {
          expect(messages.first.content, contains('不要复述'));
        } else {
          expect(messages.first.content, contains('do not repeat'));
        }
      }
    }
    expect(backend.generateCalls, 8);

    // 学员接着回答时仍带同一个活动 id，但当前用户消息只是回答本身。
    backend.resultText = validReply['quiz']!;
    final AyouAiReply followUp = await service.reply(
      _request(message: '我试试回答', quickPlayId: 'quiz'),
    );
    expect(followUp.fromModel, isTrue);
    expect(backend.lastRequest!.messages.last.content, '我试试回答');
    expect(
      backend.lastRequest!.messages.first.content,
      contains(ayouQuickPlays(AppLanguage.zh).first.prompt),
    );
    expect(backend.generateCalls, 9);
  });

  test('互动玩法：小模型复述要求 / 元说明 / 角色说反时拒绝并回退干净规则开头', () async {
    store.installedPath = '/verified/mnn.gguf';
    service = buildService();
    await pumpEventQueue(times: 10);
    expect(service.status.state, AyouAiModelState.ready);
    final AyouAiRequest quiz = _request(
      message: '考考我',
      quickPlayId: 'quiz',
    );
    backend.resultText = '我理解您的需求，但需要说明：根据当前信息，我无法提供符合要求的中文题目的完整内容。\n\n'
        '**如何向客人推荐附近的餐厅？**\n请用简单、';
    final AyouAiReply quizReply = await service.reply(quiz);
    expect(quizReply.fromModel, isFalse);
    expect(quizReply.text, endsWith(ayouRuleReply(quiz)));
    expect(quizReply.text, contains('这次的互动回复不够合格'));
    expect(service.lastFallbackReason, 'quick_play_output_rejected');
    expect(service.lastModelId, isNotNull, reason: '模型仍然就绪，只是这次输出不适合展示');

    final AyouAiRequest role = _request(
      message: '情景陪练',
      quickPlayId: 'rolePlay',
    );
    backend.resultText = '我扮演酒店前台实习生，想和你聊点日常。\n你问怎么推荐餐厅？我来帮你说清楚。';
    final AyouAiReply roleReply = await service.reply(role);
    expect(roleReply.fromModel, isFalse);
    expect(roleReply.text, endsWith(ayouRuleReply(role)));
    expect(service.lastFallbackReason, 'quick_play_output_rejected');
    expect(roleReply.text, contains('我来当游客'));
    expect(roleReply.text, isNot(contains('我扮演酒店前台实习生')));

    // 开放问答不受互动输出校验影响。
    backend.resultText = '可以推荐附近一家本地人常去的小馆子，并说明步行五分钟。';
    final AyouAiReply open = await service.reply(
      _request(message: '客人问附近有什么好吃的，我该怎么推荐？'),
    );
    expect(open.fromModel, isTrue);
    expect(open.text, contains('本地人常去'));
  });

  test('选择的模型会持久化；重启后恢复上次选择，未安装时不自动下载', () async {
    final MemoryJsonStore selection = MemoryJsonStore();
    backend = _Backend();
    engine = AyouLocalAiEngine(
      store: store,
      backendFactory: () => backend,
      seedGenerator: () => 7,
    );
    service = AyouOnDeviceAiService(
      engine: engine,
      selectionStore: selection,
    );
    await pumpEventQueue(times: 10);
    expect(service.selectedModelChoice.id, defaultAyouChatModelId);
    expect(await service.switchModel(qwen25HalfBModel.id), isTrue);
    await pumpEventQueue(times: 10);
    expect(service.selectedModelChoice.id, qwen25HalfBModel.id);
    expect(selection.value, contains(qwen25HalfBModel.id));
    service.dispose();
    await pumpEventQueue(times: 10);

    backend = _Backend();
    engine = AyouLocalAiEngine(
      store: store,
      backendFactory: () => backend,
      seedGenerator: () => 7,
    );
    service = AyouOnDeviceAiService(
      engine: engine,
      selectionStore: selection,
    );
    await pumpEventQueue(times: 10);
    expect(service.selectedModelChoice.id, qwen25HalfBModel.id);
    expect(service.status.state, AyouAiModelState.notDownloaded);
    expect(store.downloadCalls, 0);
  });

  test('不支持的 Android ABI：不下载不加载；状态 error，downloadModel 返回 false，规则兜底',
      () async {
    backend = _Backend();
    engine = AyouLocalAiEngine(
      store: store,
      backendFactory: () => backend,
      unsupportedPlatformReason: 'Android 端侧模型当前仅支持 arm64-v8a，本机继续使用规则提示',
    );
    service = AyouOnDeviceAiService(engine: engine, autoInitialize: true);
    await pumpEventQueue(times: 10);
    expect(service.status.state, AyouAiModelState.error);
    expect(service.status.detail, contains('arm64-v8a'));
    expect(await service.downloadModel(), isFalse);
    expect(store.downloadCalls, 0);
    final AyouAiReply reply = await service.reply(_request());
    expect(reply.fromModel, isFalse);
    expect(service.lastFallbackReason, 'model_not_ready');
    expect(reply.text, ayouRuleReply(_request()));
    expect(backend.generateCalls, 0);
  });
}
