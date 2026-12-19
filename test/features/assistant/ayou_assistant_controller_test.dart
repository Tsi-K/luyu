import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/json_store.dart';
import 'package:luyu/core/strings.dart';
import 'package:luyu/features/academy/academy_controller.dart';
import 'package:luyu/features/assistant/ayou_ai_service.dart';
import 'package:luyu/features/assistant/ayou_assistant_controller.dart';
import 'package:luyu/features/assistant/ayou_assistant_models.dart';

MaterialPageRoute<void> _page(String name) => MaterialPageRoute<void>(
      builder: (_) => const SizedBox.shrink(),
      settings: RouteSettings(name: name),
    );

class _TestPopupRoute extends PopupRoute<void> {
  @override
  Color? get barrierColor => Colors.black26;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'test';

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) =>
      const SizedBox.shrink();
}

class _FakeAiService extends AyouAiService {
  _FakeAiService({AyouAiStatus? status})
      : _status = status ?? const AyouAiStatus.ready(modelName: 'fake-mini');

  AyouAiStatus _status;
  bool fail = false;
  int calls = 0;
  int downloads = 0;
  int retryLoadCalls = 0;
  bool downloadHandled = true;
  Completer<AyouAiReply>? pending;

  @override
  AyouAiStatus get status => _status;

  void setStatus(AyouAiStatus value) {
    _status = value;
    notifyListeners();
  }

  @override
  Future<AyouAiReply> reply(AyouAiRequest request) async {
    calls += 1;
    if (pending != null) {
      return pending!.future;
    }
    if (fail) {
      throw StateError('model exploded');
    }
    return AyouAiReply(
      text: 'model:${request.message}',
      fromModel: true,
      suggestions: const <String>['next?'],
    );
  }

  @override
  Future<bool> downloadModel() async {
    downloads += 1;
    return downloadHandled;
  }

  @override
  Future<void> retryLoad() async {
    retryLoadCalls += 1;
    setStatus(const AyouAiStatus.loading(progress: 0.1));
  }
}

void main() {
  late AcademyController academy;
  late AyouAssistantController controller;
  late MemoryJsonStore store;
  late LocalRuleAyouAiService rule;
  final List<AyouAiService> ownedFakes = <AyouAiService>[];

  void setUpController({AyouAiService? ai}) {
    academy = AcademyController(store: MemoryJsonStore());
    store = MemoryJsonStore();
    rule = LocalRuleAyouAiService();
    controller = AyouAssistantController(
      aiService: ai ?? rule,
      academy: academy,
      store: store,
      homeBubbleDelay: const Duration(milliseconds: 20),
      stayHintDelay: const Duration(milliseconds: 40),
    );
    if (ai != null) {
      ownedFakes.add(ai);
    }
  }

  tearDown(() {
    controller.dispose();
    academy.dispose();
    rule.dispose();
    for (final AyouAiService fake in ownedFakes) {
      fake.dispose();
    }
    ownedFakes.clear();
  });

  test('规则服务如实标记非模型回复，并按真实进度回答任务/下一步/提示', () async {
    setUpController();
    const AyouStudySnapshot snapshot = AyouStudySnapshot(
      nextNodeTitle: '机场接机',
      nextStageTitle: '听音选人',
      nextStageKind: '听辨门',
      pageHint: '先听清客人问的是时间还是地点。',
    );
    final AyouAiReply tasks = await rule.reply(const AyouAiRequest(
      message: '今天还剩什么任务？',
      history: <AyouAiTurn>[],
      language: AppLanguage.zh,
      snapshot: snapshot,
    ));
    expect(tasks.fromModel, isFalse);
    expect(tasks.text, contains('0/3'));
    expect(tasks.text, contains('词汇'));
    expect(tasks.text, contains('听音选人'));

    final AyouAiReply next = await rule.reply(const AyouAiRequest(
      message: '下一步学什么',
      history: <AyouAiTurn>[],
      language: AppLanguage.en,
      snapshot: snapshot,
    ));
    expect(next.fromModel, isFalse);
    expect(next.text, contains('听音选人'));
    expect(next.text, contains('airport'.isEmpty ? 'Next' : 'Next'));

    final AyouAiReply hint = await rule.reply(const AyouAiRequest(
      message: '给我一个提示',
      history: <AyouAiTurn>[],
      language: AppLanguage.ms,
      snapshot: snapshot,
    ));
    expect(hint.fromModel, isFalse);
    expect(hint.text, contains('先听清客人问的是时间还是地点'));

    final AyouAiReply model = await rule.reply(const AyouAiRequest(
      message: '你有模型吗？',
      history: <AyouAiTurn>[],
      language: AppLanguage.zh,
      snapshot: snapshot,
    ));
    expect(model.text, contains('本机对话模型'));
    expect(model.text, contains('规则'));
  });

  test('规则服务在全部打卡完成时如实报告完成，不误报还剩任务', () async {
    setUpController();
    final AyouAiReply reply = await rule.reply(const AyouAiRequest(
      message: '今天的任务',
      history: <AyouAiTurn>[],
      language: AppLanguage.zh,
      snapshot: AyouStudySnapshot(
        doneTaskKeys: <String>{'vocab', 'dialogue', 'speaking'},
        dueReviews: 0,
      ),
    ));
    expect(reply.text, contains('都完成了'));
    expect(reply.text, isNot(contains('还没完成')));
  });

  testWidgets('主页延迟后主动弹出今日任务与下一步，同一状态不重复骚扰', (
    WidgetTester tester,
  ) async {
    setUpController();
    await controller.load();
    controller.configureHost(onboardingHome: false);
    controller.handleRoutePush(_page('/shell'));
    controller.setShellTab(0);
    await tester.pump(const Duration(milliseconds: 10));
    expect(controller.bubbleData(AppLanguage.zh), isNull);

    await tester.pump(const Duration(milliseconds: 30));
    final AyouBubbleData? bubble = controller.bubbleData(AppLanguage.zh);
    expect(bubble, isNotNull);
    expect(bubble!.title, '今日任务提醒');
    expect(bubble.message, contains('0/3'));
    expect(bubble.message, contains('机场接机'));
    expect(bubble.action, AyouAssistantBubbleAction.nextStage);

    // 关掉后离开再回到主页：状态没变，不再重复弹。
    controller.dismissBubble();
    expect(controller.bubbleData(AppLanguage.zh), isNull);
    controller.setShellTab(1);
    await tester.pump(const Duration(milliseconds: 60));
    controller.setShellTab(0);
    await tester.pump(const Duration(milliseconds: 60));
    expect(controller.bubbleData(AppLanguage.zh), isNull);

    // 收起/展开：点击浮标可重新展开同一个提醒。
    controller.toggleExpanded();
    expect(controller.bubbleData(AppLanguage.zh), isNotNull);
    controller.toggleExpanded();
    expect(controller.bubbleData(AppLanguage.zh), isNull);
    expect(controller.hasCollapsedBubble, isTrue);
  });

  testWidgets('弹窗/底部面板与引导页存在时浮层避让，关闭后恢复', (
    WidgetTester tester,
  ) async {
    setUpController();
    await controller.load();
    controller.configureHost(onboardingHome: true);
    controller.handleRoutePush(_page('/'));
    expect(controller.overlayVisible, isFalse);

    // 引导结束进入主框架：新路由推入后浮层可见。
    controller.handleRoutePush(_page('/shell'));
    expect(controller.overlayVisible, isTrue);
    await tester.pump(const Duration(milliseconds: 30));
    final AyouBubbleData? before = controller.bubbleData(AppLanguage.zh);
    expect(before, isNotNull);

    // 弹出一个遮罩路由（底部面板/弹窗）：浮层隐藏，气泡保留但不接受点击。
    final _TestPopupRoute popup = _TestPopupRoute();
    controller.handleRoutePush(popup);
    expect(controller.overlayVisible, isFalse);
    await tester.pump(const Duration(milliseconds: 100));
    expect(controller.bubbleData(AppLanguage.zh), isNotNull);

    // 关闭弹窗后浮层恢复；已有气泡仍在。
    controller.handleRoutePop(popup);
    expect(controller.overlayVisible, isTrue);
    expect(controller.bubbleData(AppLanguage.zh), isNotNull);
  });

  testWidgets('题目页停留过久与连续答错各提示一次，可关闭与静默', (
    WidgetTester tester,
  ) async {
    setUpController();
    await controller.load();
    controller.configureHost(onboardingHome: false);
    controller.handleRoutePush(_page('/shell'));
    await tester.pump(const Duration(milliseconds: 30));
    controller.dismissBubble();

    // 进入关卡页面：路由名带题目页前缀。
    final MaterialPageRoute<void> stageRoute =
        _page('/academy/stage/job.pickup.listening');
    controller.handleRoutePush(stageRoute);
    controller.reportQuestionContext(
      pageId: 'stage:job.pickup.listening',
      hint: const L10nText(
        zh: '先听清乘客要去哪里。',
        en: 'Listen for where the passenger wants to go.',
        ms: 'Dengar ke mana penumpang mahu pergi.',
      ),
    );
    // 停留计时未到：没有气泡。
    await tester.pump(const Duration(milliseconds: 20));
    expect(controller.bubbleData(AppLanguage.zh), isNull);
    await tester.pump(const Duration(milliseconds: 30));
    final AyouBubbleData? stay = controller.bubbleData(AppLanguage.zh);
    expect(stay, isNotNull);
    expect(stay!.title, contains('卡住了'));
    expect(stay.message, contains('先听清乘客要去哪里'));

    // 收起后答错：收起状态不阻挡答错提示；达到阈值才提示，且只提示一次。
    controller.toggleExpanded();
    expect(controller.bubbleData(AppLanguage.zh), isNull);
    controller.reportAnswer(correct: false, hint: '乘客说的是“去市中心”，不是“去机场”。');
    expect(controller.bubbleData(AppLanguage.zh), isNull);
    controller.reportAnswer(correct: false, hint: '乘客说的是“去市中心”，不是“去机场”。');
    final AyouBubbleData? wrong = controller.bubbleData(AppLanguage.zh);
    expect(wrong, isNotNull);
    expect(wrong!.title, contains('别急'));
    expect(wrong.message, contains('去市中心'));
    controller.dismissBubble();
    controller.reportAnswer(correct: false);
    controller.reportAnswer(correct: false);
    expect(controller.bubbleData(AppLanguage.zh), isNull);

    // 换一道题：再次连续答错仍会提示。
    controller.handleRoutePop(stageRoute);
    final MaterialPageRoute<void> reviewRoute = _page('/academy/review');
    controller.handleRoutePush(reviewRoute);
    controller.reportQuestionContext(
      pageId: 'review:session',
      hint: const L10nText(
        zh: '回炉题先看场景再选。',
        en: 'Check the scene before choosing.',
        ms: 'Lihat situasi dahulu sebelum memilih.',
      ),
    );
    controller.reportAnswer(correct: false);
    controller.reportAnswer(correct: false);
    expect(controller.bubbleData(AppLanguage.zh)?.message, contains('回炉题先看场景'));

    // 静默后不再弹主动提示，手动点开仍可看现场提示。
    controller.dismissBubble();
    controller.setMuted(true);
    controller.reportQuestionContext(
      pageId: 'review:session',
      hint: const L10nText(
        zh: '先听清关键词。',
        en: 'Catch the key words first.',
        ms: 'Tangkap kata kunci dahulu.',
      ),
    );
    await tester.pump(const Duration(milliseconds: 80));
    controller.reportAnswer(correct: false);
    controller.reportAnswer(correct: false);
    expect(controller.bubbleData(AppLanguage.zh), isNull);
    controller.toggleExpanded();
    expect(controller.bubbleData(AppLanguage.zh)?.message, contains('先听清关键词'));
    controller.dismissBubble();
    controller.setMuted(false);
    await tester.pump(const Duration(milliseconds: 80));
  });

  testWidgets('提示跟随当前正在作答的题：同页换题后连续答错会使用新题的反馈与提示', (
    WidgetTester tester,
  ) async {
    setUpController();
    await controller.load();
    controller.configureHost(onboardingHome: false);
    controller.handleRoutePush(_page('/shell'));
    await tester.pump(const Duration(milliseconds: 30));
    controller.dismissBubble();
    controller.handleRoutePush(_page('/academy/culture'));
    controller.reportQuestionContext(
      pageId: 'culture:q1',
      hint: const L10nText(
        zh: '第一题提示：初次见面用姓氏加女士。',
        en: 'Q1 hint: use surname plus title.',
        ms: 'Petunjuk Q1: guna nama keluarga dan gelaran.',
      ),
      question: '第一题：第一次见面怎么称呼王女士？',
    );
    controller.reportAnswer(correct: false, hint: '第一题反馈：称呼太随意了。');
    expect(controller.bubbleData(AppLanguage.zh), isNull);
    controller.reportQuestionContext(
      pageId: 'culture:q2',
      hint: const L10nText(
        zh: '第二题提示：先回应请求，再告知试衣间位置。',
        en: 'Q2 hint: answer the request, then give the fitting room.',
        ms: 'Petunjuk Q2: jawab permintaan dahulu, kemudian tunjukkan bilik persalinan.',
      ),
      question: '第二题：游客问“可以试一下这件衣服吗？”怎样回应最礼貌？',
    );
    controller.reportAnswer(correct: false, hint: '第二题反馈：先回应“当然可以”。');
    final AyouBubbleData? wrong = controller.bubbleData(AppLanguage.zh);
    expect(wrong, isNotNull);
    expect(wrong!.message, contains('第二题反馈'));
    expect(wrong.message, isNot(contains('第一题反馈')));
    expect(wrong.message, isNot(contains('王女士')));
    controller.dismissBubble();

    // 手动点开阿游时也优先当前题的反馈，而不是页面级或上一题的提示。
    controller.toggleExpanded();
    expect(controller.bubbleData(AppLanguage.zh)?.message, contains('第二题反馈'));
    controller.dismissBubble();

    // 再换一道题：提示与保存的当前题目都切到新题。
    controller.reportQuestionContext(
      pageId: 'culture:q3',
      hint: const L10nText(
        zh: '第三题提示：先观察对方反应。',
        en: 'Q3 hint: observe the other person first.',
        ms: 'Petunjuk Q3: perhatikan reaksi orang lain dahulu.',
      ),
      question: '第三题：孩子一直盯着你的甜品，怎么办？',
    );
    controller.reportAnswer(correct: false);
    await tester.pump(const Duration(milliseconds: 30));
    final AyouBubbleData? latest = controller.bubbleData(AppLanguage.zh);
    expect(latest, isNotNull);
    expect(latest!.message, contains('第三题提示'));
    expect(latest.message, isNot(contains('第二题')));
  });

  testWidgets('模型状态变化会驱动界面状态，未就绪时诚实显示规则提示与下载入口', (
    WidgetTester tester,
  ) async {
    final _FakeAiService fake =
        _FakeAiService(status: const AyouAiStatus.notDownloaded());
    setUpController(ai: fake);
    await controller.load();
    AyouAssistantUiState ui = controller.uiState(AppLanguage.zh);
    expect(ui.modelState, AyouAiModelState.notDownloaded);
    expect(ui.modelStatusText, contains('未下载'));
    expect(ui.modelStatusText, contains('规则提示'));
    expect(ui.showDownloadEntry, isTrue);
    expect(ui.modelDownloading, isFalse);

    fake.setStatus(const AyouAiStatus.loading(progress: 0.4));
    ui = controller.uiState(AppLanguage.zh);
    expect(ui.modelState, AyouAiModelState.loading);
    expect(ui.modelDownloading, isTrue);
    expect(ui.modelProgress, 0.4);

    fake.setStatus(const AyouAiStatus.ready(modelName: 'mini'));
    ui = controller.uiState(AppLanguage.zh);
    expect(ui.modelState, AyouAiModelState.ready);
    expect(ui.modelStatusText, contains('已就绪'));
    expect(ui.showDownloadEntry, isFalse);
  });

  test('聊天：发送/加载/回复/历史/错误重试/清空，历史可持久化', () async {
    final _FakeAiService fake = _FakeAiService();
    setUpController(ai: fake);
    await controller.load();

    expect(controller.uiState(AppLanguage.zh).messages, isEmpty);
    expect(controller.uiState(AppLanguage.zh).suggestions, isNotEmpty);

    // 加载态：手动挂起回复。
    fake.pending = Completer<AyouAiReply>();
    final Future<void> sending =
        controller.send('今天学什么？', language: AppLanguage.zh);
    expect(controller.isSending, isTrue);
    expect(controller.uiState(AppLanguage.zh).isSending, isTrue);
    expect(controller.uiState(AppLanguage.zh).messages.single.role,
        AyouChatRole.user);
    expect(controller.uiState(AppLanguage.zh).messages.single.text, '今天学什么？');
    fake.pending!.complete(const AyouAiReply(
      text: '先练听辨门。',
      fromModel: true,
      suggestions: <String>['再来一题'],
    ));
    await sending;
    expect(controller.isSending, isFalse);
    final AyouAssistantUiState ui = controller.uiState(AppLanguage.zh);
    expect(ui.messages, hasLength(2));
    expect(ui.messages.last.role, AyouChatRole.assistant);
    expect(ui.messages.last.fromModel, isTrue);
    expect(ui.messages.last.text, '先练听辨门。');
    expect(ui.suggestions, <String>['再来一题']);
    fake.pending = null;

    // 出错 → 显示错误 → 重试不重复添加用户消息。
    fake.fail = true;
    await controller.send('再给我一个提示', language: AppLanguage.zh);
    expect(controller.hasError, isTrue);
    expect(controller.uiState(AppLanguage.zh).errorText, isNotNull);
    expect(controller.uiState(AppLanguage.zh).messages, hasLength(3));
    final int callsBefore = fake.calls;
    fake.fail = false;
    await controller.retryLast();
    expect(fake.calls, callsBefore + 1);
    expect(controller.hasError, isFalse);
    expect(controller.uiState(AppLanguage.zh).messages, hasLength(4));
    expect(
        controller.uiState(AppLanguage.zh).messages.last.text, 'model:再给我一个提示');

    // 历史写入持久化存储，新控制器可读回。
    expect(store.value, isNotNull);
    final AyouAssistantController restored = AyouAssistantController(
      aiService: fake,
      academy: academy,
      store: store,
      homeBubbleDelay: const Duration(milliseconds: 20),
      stayHintDelay: const Duration(milliseconds: 40),
    );
    await restored.load();
    expect(restored.uiState(AppLanguage.zh).messages, hasLength(4));
    restored.dispose();

    // 清空：消息、错误、进行中的发送一并清掉。
    controller.clearChat();
    expect(controller.uiState(AppLanguage.zh).messages, isEmpty);
    expect(controller.uiState(AppLanguage.zh).errorText, isNull);
  });

  test('清空聊天会丢弃仍在途的旧回复', () async {
    final _FakeAiService fake = _FakeAiService();
    setUpController(ai: fake);
    await controller.load();
    fake.pending = Completer<AyouAiReply>();
    final Future<void> sending = controller.send('旧问题');
    controller.clearChat();
    fake.pending!.complete(const AyouAiReply(text: '旧回复', fromModel: true));
    await sending;
    expect(controller.uiState(AppLanguage.zh).messages, isEmpty);
    expect(controller.isSending, isFalse);
  });

  test('静默开关与聊天历史一起持久化，位置继续沿用学院存档', () async {
    setUpController();
    await controller.load();
    controller.setMuted(true);
    academy.saveMascotPosition(0.25, 0.75);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final AyouAssistantController restored = AyouAssistantController(
      aiService: rule,
      academy: academy,
      store: store,
    );
    await restored.load();
    expect(restored.muted, isTrue);
    expect(academy.mascotDx, 0.25);
    expect(academy.mascotDy, 0.75);
    restored.dispose();
  });

  test('模型下载入口：服务返回 false 时由 Host 回退，返回 true 表示服务已接手', () async {
    final _FakeAiService fake = _FakeAiService();
    setUpController(ai: fake);
    await controller.load();
    fake.downloadHandled = true;
    expect(await controller.triggerModelDownload(), isTrue);
    expect(fake.downloads, 1);
    fake.downloadHandled = false;
    expect(await controller.triggerModelDownload(), isFalse);
    expect(fake.downloads, 2);
  });

  test('模型加载失败后的重试调用服务的 retryLoad，并驱动状态回到加载中', () async {
    final _FakeAiService fake = _FakeAiService();
    setUpController(ai: fake);
    await controller.load();
    fake.setStatus(const AyouAiStatus.error(detail: '校验失败'));
    AyouAssistantUiState ui = controller.uiState(AppLanguage.zh);
    expect(ui.modelState, AyouAiModelState.error);
    expect(ui.modelStatusText, contains('加载失败'));
    expect(ui.modelDetail, '校验失败');
    expect(ui.showDownloadEntry, isTrue);
    await controller.retryModelLoad();
    expect(fake.retryLoadCalls, 1);
    ui = controller.uiState(AppLanguage.zh);
    expect(ui.modelState, AyouAiModelState.loading);
    expect(ui.modelDownloading, isTrue);
    // 消息错误标志不受模型重试影响。
    expect(controller.hasError, isFalse);
  });
}
