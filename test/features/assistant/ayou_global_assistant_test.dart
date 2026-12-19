import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/app.dart';
import 'package:luyu/content/content_repository.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/core/router.dart';
import 'package:luyu/design/tokens.dart';
import 'package:luyu/features/academy/stage_player_page.dart';
import 'package:luyu/features/assistant/ayou_ai_service.dart';
import 'package:luyu/features/assistant/ayou_assistant_controller.dart';
import 'package:luyu/features/assistant/ayou_assistant_scope.dart';
import 'package:luyu/features/assistant/ayou_bubble_view.dart';
import 'package:luyu/features/assistant/ayou_float_badge.dart';
import 'package:luyu/features/home/home_page.dart';
import 'package:luyu/features/onboarding/onboarding_page.dart';
import 'package:luyu/features/settings/settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"槟城","level":"A1","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

class _FakeAiService extends AyouAiService {
  _FakeAiService({AyouAiStatus? status})
      : _status = status ?? const AyouAiStatus.ready(modelName: 'fake-mini');

  AyouAiStatus _status;
  bool fail = false;
  bool downloadHandled = false;
  Completer<AyouAiReply>? pending;
  AyouAiRequest? lastRequest;
  int calls = 0;
  int downloadCalls = 0;

  @override
  AyouAiStatus get status => _status;

  void setStatus(AyouAiStatus value) {
    _status = value;
    notifyListeners();
  }

  @override
  Future<AyouAiReply> reply(AyouAiRequest request) async {
    calls += 1;
    lastRequest = request;
    if (pending != null) {
      return pending!.future;
    }
    if (fail) {
      throw StateError('boom');
    }
    return AyouAiReply(
      text: 'model:${request.message}',
      fromModel: true,
      suggestions: const <String>['下一步学什么？'],
    );
  }

  @override
  Future<bool> downloadModel() async {
    downloadCalls += 1;
    return downloadHandled;
  }
}

Widget _app({required AyouAiService ai}) => LuyuApp(
      askProfile: false,
      aiService: ai,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    );

Future<void> _pumpApp(
  WidgetTester tester,
  AyouAiService ai, {
  Size size = const Size(414, 896),
  Map<String, Object> extra = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'luyu.account.v1': _account,
    'luyu.onboarded.v1': true,
    ...extra,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(ai: ai));
  await tester.pumpAndSettle();
}

Future<void> _disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

const ValueKey<String> _dockKey = ValueKey<String>('ayou.dock');
const ValueKey<String> _bubbleKey = ValueKey<String>('ayou.bubble');
const ValueKey<String> _bubbleMessageKey =
    ValueKey<String>('ayou.bubble.message');
const ValueKey<String> _bubbleTitleKey = ValueKey<String>('ayou.bubble.title');

void main() {
  testWidgets('全局浮标在主框架与 push 路由之上：展开/收起、拖动持久化、弹窗避让、键盘与读屏可达', (
    WidgetTester tester,
  ) async {
    final _FakeAiService fake = _FakeAiService();
    addTearDown(fake.dispose);
    await _pumpApp(tester, fake);

    // 主框架首页即可见。
    expect(find.byType(HomePage), findsOneWidget);
    final Finder dock = find.byKey(_dockKey);
    expect(dock, findsOneWidget);

    // 等主动提醒弹出后，点浮标可收起（不丢气泡，浮标带小红点）。
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(find.byKey(_bubbleKey), findsOneWidget);
    await tester.tap(dock);
    await tester.pumpAndSettle();
    expect(find.byKey(_bubbleKey), findsNothing);
    expect(
        find.byKey(const ValueKey<String>('ayou.dock.badge')), findsOneWidget);

    // 再点展开；关闭按钮真正关掉气泡。
    await tester.tap(dock);
    await tester.pumpAndSettle();
    expect(find.byKey(_bubbleKey), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('ayou.bubble.close')));
    await tester.pumpAndSettle();
    expect(find.byKey(_bubbleKey), findsNothing);

    // 无障碍语义：按钮角色、可读标签与点按动作。
    final SemanticsNode semantics = tester.getSemantics(dock);
    expect(semantics.label, contains('阿游助手'));
    expect(
      semantics.getSemanticsData().hasAction(SemanticsAction.tap),
      isTrue,
    );

    // 进入 push 路由（设置页）后，全局浮标仍在最上层。
    Routes.openSettings(tester.element(find.byType(HomePage)));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(dock, findsOneWidget);

    // 键盘：点按聚焦后方向键微调位置，回车收起/展开，焦点环可见。
    await tester.tap(dock);
    await tester.pumpAndSettle();
    expect(find.byKey(_bubbleKey), findsOneWidget);
    final Offset beforeKey = tester.getCenter(dock);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    final Offset afterKey = tester.getCenter(dock);
    expect(afterKey.dx, greaterThan(beforeKey.dx + 10));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byKey(_bubbleKey), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byKey(_bubbleKey), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('ayou.bubble.close')));
    await tester.pumpAndSettle();

    // 鼠标拖到右上方：位置落在安全边界内并写入学院存档。
    final Offset beforeDrag = tester.getCenter(dock);
    await tester.drag(dock, const Offset(160, -140));
    await tester.pumpAndSettle();
    final Offset afterDrag = tester.getCenter(dock);
    expect(afterDrag.dx, greaterThan(beforeDrag.dx + 80));
    expect(afterDrag.dy, lessThan(beforeDrag.dy - 60));
    expect(afterDrag.dx, lessThanOrEqualTo(414 - 8));
    expect(afterDrag.dy, greaterThanOrEqualTo(8));
    final BuildContext settingsContext =
        tester.element(find.byType(SettingsPage));
    final double savedFx = settingsContext.academy.mascotDx ?? -1;
    final double savedFy = settingsContext.academy.mascotDy ?? -1;
    expect(savedFx, greaterThan(0.3));
    expect(savedFy, lessThan(0.95));

    // 弹窗（PopupRoute）盖上来时整层避让隐藏，不遮挡弹窗按钮；关闭后恢复。
    showDialog<void>(
      context: settingsContext,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('测试弹窗'),
        actions: <Widget>[
          TextButton(
            key: const ValueKey<String>('test.dialog.ok'),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('好'),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('测试弹窗'), findsOneWidget);
    expect(find.byKey(_dockKey), findsNothing,
        reason: '弹窗/引导等遮罩路由打开时，阿游浮层必须避让');
    expect(find.byKey(_bubbleKey), findsNothing);
    final Finder ok = find.byKey(const ValueKey<String>('test.dialog.ok'));
    expect(tester.getCenter(ok).dy, lessThan(800));
    await tester.tap(ok);
    await tester.pumpAndSettle();
    expect(find.text('测试弹窗'), findsNothing);
    expect(find.byKey(_dockKey), findsOneWidget);

    // 重新挂载应用（同一份本地偏好）：拖动后的位置被读回并落在同一坐标。
    await _disposeApp(tester);
    await tester.pumpWidget(_app(ai: fake));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    final BuildContext restoredContext = tester.element(find.byType(HomePage));
    expect(restoredContext.academy.mascotDx, closeTo(savedFx, 1e-9));
    expect(restoredContext.academy.mascotDy, closeTo(savedFy, 1e-9));
    final Offset restored = tester.getCenter(find.byKey(_dockKey));
    expect(restored.dx, moreOrLessEquals(afterDrag.dx, epsilon: 0.6));
    // 主页有底部导航，安全区与设置页不同，但读回的位置分数一致、仍在拖动后的上方。
    expect(restored.dy, lessThan(beforeDrag.dy - 60));
    await _disposeApp(tester);
  });

  testWidgets('首次启动的引导页不显示阿游；进入主框架后才出现', (
    WidgetTester tester,
  ) async {
    final _FakeAiService fake = _FakeAiService();
    addTearDown(fake.dispose);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(414, 896);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(ai: fake));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(find.byKey(_dockKey), findsNothing);

    Routes.enterApp(tester.element(find.byType(OnboardingPage)));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    // 首次进入主框架会先弹学习档案（登录引导底部面板）：阿游必须避让，
    // 不能盖在「稍后再说 / 保存」这些关键按钮上。
    expect(find.text('稍后再说'), findsOneWidget);
    expect(find.byKey(_dockKey), findsNothing);
    await tester.tap(find.text('稍后再说'));
    await tester.pumpAndSettle();
    expect(find.byKey(_dockKey), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(find.byKey(_bubbleKey), findsOneWidget);
    await _disposeApp(tester);
  });

  testWidgets('主页主动提醒 → 主按钮直达下一步关卡；停留过久与连续答错给提示且不重复骚扰', (
    WidgetTester tester,
  ) async {
    final _FakeAiService fake = _FakeAiService();
    addTearDown(fake.dispose);
    await _pumpApp(tester, fake);

    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    final Finder bubble = find.byKey(_bubbleKey);
    expect(bubble, findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(_bubbleTitleKey)).data,
      '今日任务提醒',
    );
    final String homeMessage =
        tester.widget<Text>(find.byKey(_bubbleMessageKey)).data ?? '';
    expect(homeMessage, contains('0/3'));
    expect(homeMessage, contains('下一步'));

    // 主按钮进入推荐关卡的下一阶段；push 路由上浮标仍可见，旧气泡收起。
    await tester.tap(find.byKey(const ValueKey<String>('ayou.bubble.action')));
    await tester.pumpAndSettle();
    expect(find.byType(StagePlayerPage), findsOneWidget);
    expect(find.byKey(_dockKey), findsOneWidget);
    expect(bubble, findsNothing);

    // 题目页停留 45 秒无操作：给上下文提示（带题干/关卡讲解）。
    await tester.pump(const Duration(seconds: 46));
    await tester.pump();
    expect(bubble, findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(_bubbleTitleKey)).data,
      contains('卡住了'),
    );
    final String stayMessage =
        tester.widget<Text>(find.byKey(_bubbleMessageKey)).data ?? '';
    expect(stayMessage, isNotEmpty);
    await tester.tap(find.byKey(const ValueKey<String>('ayou.bubble.close')));
    await tester.pumpAndSettle();
    expect(bubble, findsNothing);

    // 连续答错两次：弹出答错提示；关闭后继续答错不重复弹出。
    final Finder wrongOption =
        find.byKey(const ValueKey<String>('stage.option.1'));
    await tester.ensureVisible(wrongOption);
    await tester.pumpAndSettle();
    await tester.tap(wrongOption);
    await tester.pumpAndSettle();
    expect(bubble, findsNothing, reason: '只错一次不打扰');
    await tester.tap(wrongOption);
    await tester.pumpAndSettle();
    expect(bubble, findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(_bubbleTitleKey)).data,
      contains('别急'),
    );
    await tester.tap(find.byKey(const ValueKey<String>('ayou.bubble.close')));
    await tester.pumpAndSettle();
    expect(bubble, findsNothing);
    await tester.tap(wrongOption);
    await tester.pumpAndSettle();
    expect(bubble, findsNothing, reason: '同一道题关闭提示后不再重复骚扰');

    await _disposeApp(tester);
  });

  testWidgets('聊天面板：诚实模型状态与下载入口、建议问题、发送/加载/错误重试/清空', (
    WidgetTester tester,
  ) async {
    final _FakeAiService fake =
        _FakeAiService(status: const AyouAiStatus.notDownloaded());
    addTearDown(fake.dispose);
    await _pumpApp(tester, fake);

    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    expect(find.byKey(_bubbleKey), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('ayou.bubble.chat')));
    await tester.pumpAndSettle();

    final Finder panel = find.byKey(const ValueKey<String>('ayou.panel'));
    expect(panel, findsOneWidget);
    expect(find.byKey(_bubbleKey), findsNothing);
    expect(find.byKey(_dockKey), findsNothing, reason: '面板打开时收起浮标避免遮挡');
    final String status = tester
            .widget<Text>(
                find.byKey(const ValueKey<String>('ayou.model.status')))
            .data ??
        '';
    expect(status, contains('未下载'));
    expect(status, contains('规则提示'));
    expect(find.byKey(const ValueKey<String>('ayou.model.download')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('ayou.suggestion.0')),
        findsOneWidget);

    // 点建议问题 → 加载态 → 回复（规则回复标 fromModel=false）。
    fake.pending = Completer<AyouAiReply>();
    await tester.tap(find.byKey(const ValueKey<String>('ayou.suggestion.0')));
    await tester.pump();
    expect(find.byKey(const ValueKey<String>('ayou.sending')), findsOneWidget);
    expect(fake.lastRequest?.language.name, 'zh');
    expect(fake.lastRequest?.snapshot.doneTaskKeys, isEmpty);
    expect(fake.lastRequest?.snapshot.nextStageTitle, isNotNull);
    fake.pending!.complete(const AyouAiReply(
      text: '先练听辨门，约 2 分钟。',
      fromModel: false,
      suggestions: <String>['给我一个提示'],
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('ayou.sending')), findsNothing);
    expect(find.text('先练听辨门，约 2 分钟。'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('ayou.suggestion.0')),
        findsOneWidget);
    expect(find.text('给我一个提示'), findsOneWidget);
    fake.pending = null;

    // 输入框发送 → 失败显示错误与重试；重试不重复添加用户消息。
    fake.fail = true;
    await tester.enterText(
        find.byKey(const ValueKey<String>('ayou.input')), '下一步学什么？');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('ayou.send')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('ayou.error')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('ayou.retry')), findsOneWidget);
    expect(find.text('下一步学什么？'), findsWidgets);
    fake.fail = false;
    await tester.tap(find.byKey(const ValueKey<String>('ayou.retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('ayou.error')), findsNothing);
    expect(find.text('model:下一步学什么？'), findsOneWidget);
    expect(find.text('下一步学什么？'), findsWidgets);

    // 清空历史：消息全部消失，保留面板与输入框。
    await tester.tap(find.byKey(const ValueKey<String>('ayou.panel.clear')));
    await tester.pumpAndSettle();
    expect(find.text('model:下一步学什么？'), findsNothing);
    expect(find.byKey(const ValueKey<String>('ayou.panel')), findsOneWidget);

    // 模型下载入口：服务返回 false 时回退打开设置页（本机模型下载区）。
    fake.downloadHandled = false;
    await tester.tap(find.byKey(const ValueKey<String>('ayou.model.download')));
    await tester.pumpAndSettle();
    expect(fake.downloadCalls, 1);
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('ayou.panel')), findsNothing);
    expect(find.byKey(_dockKey), findsOneWidget);

    await _disposeApp(tester);
  });

  testWidgets('聊天历史写入本地存档：重启后面板仍能看到上次对话', (
    WidgetTester tester,
  ) async {
    final _FakeAiService fake = _FakeAiService();
    addTearDown(fake.dispose);
    await _pumpApp(tester, fake);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('ayou.bubble.chat')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('ayou.input')),
      '你好',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('ayou.send')));
    await tester.pumpAndSettle();
    expect(find.text('model:你好'), findsOneWidget);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('luyu.assistant.v1'), contains('model:你好'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(_app(ai: fake));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('ayou.bubble.chat')));
    await tester.pumpAndSettle();
    expect(find.text('你好'), findsOneWidget);
    expect(find.text('model:你好'), findsOneWidget);
    await _disposeApp(tester);
  });

  testWidgets('默认接入 AyouOnDeviceAiService：没有本机模型时诚实回退规则提示并保留下载入口', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'luyu.account.v1': _account,
      'luyu.onboarded.v1': true,
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(414, 896);
    addTearDown(tester.view.reset);
    // 不注入 aiService：LuyuApp 使用默认的端侧 AI 适配器（测试环境没有模型文件）。
    await tester.pumpWidget(LuyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('ayou.bubble.chat')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('ayou.panel')), findsOneWidget);
    final String status = tester
            .widget<Text>(
                find.byKey(const ValueKey<String>('ayou.model.status')))
            .data ??
        '';
    expect(status, contains('规则提示'));
    expect(
      find.byKey(const ValueKey<String>('ayou.model.download')),
      findsOneWidget,
    );

    // 规则建议问题仍可发送；没有模型时回复来自规则（消息带「规则提示」标记），
    // 内容基于真实任务进度（0/3），不会伪造模型输出。
    await tester.tap(find.byKey(const ValueKey<String>('ayou.suggestion.0')));
    await tester.pumpAndSettle();
    expect(find.textContaining('0/3'), findsWidgets);
    expect(find.text('规则提示'), findsWidgets);
    await _disposeApp(tester);
  });

  testWidgets('聊天面板：单轮玩法只发短标签与 id，考考我使用本地互动练习且不调用模型', (
    WidgetTester tester,
  ) async {
    final _FakeAiService fake = _FakeAiService();
    addTearDown(fake.dispose);
    await _pumpApp(tester, fake);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('ayou.bubble.chat')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('ayou.quick.0')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('ayou.quick.1')),
      findsOneWidget,
    );
    expect(find.text('考考我'), findsOneWidget);
    expect(find.text('情景陪练'), findsOneWidget);

    // 换个说法走模型：用户消息仍是短标签，活动 id 独立传递。
    final AyouQuickPlay rephrase = ayouQuickPlays(AppLanguage.zh)[2];
    await tester.tap(find.byKey(const ValueKey<String>('ayou.quick.2')));
    await tester.pumpAndSettle();
    expect(fake.lastRequest?.message, rephrase.label);
    expect(fake.lastRequest?.quickPlayId, rephrase.id);
    expect(find.text('model:${rephrase.label}'), findsOneWidget);

    // 考考我用本地题库多轮出题，不依赖小模型；界面明确标为互动练习。
    final int callsBefore = fake.calls;
    await tester.tap(find.byKey(const ValueKey<String>('ayou.quick.0')));
    await tester.pumpAndSettle();
    expect(fake.calls, callsBefore);
    expect(find.textContaining('考考你（第 1/4 题）'), findsOneWidget);
    expect(find.text('互动练习'), findsOneWidget);
    await _disposeApp(tester);
  });

  testWidgets('浮窗外观设置：高亮徽标、大小、透明度和配色立即作用于浮标与气泡', (
    WidgetTester tester,
  ) async {
    final _FakeAiService fake = _FakeAiService();
    addTearDown(fake.dispose);
    await _pumpApp(tester, fake);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump();
    final Finder dockFinder = find.byKey(_dockKey);
    expect(dockFinder, findsOneWidget);
    expect(find.byKey(_bubbleKey), findsOneWidget);
    final AyouAssistantController controller =
        AyouAssistantScope.read(tester.element(dockFinder))!;
    AyouFloatBadge badge() => tester.widget<AyouFloatBadge>(
          find.byKey(const ValueKey<String>('ayou.floatBadge')),
        );

    expect(badge().palette.id, 'sun');
    expect(badge().scale, 1.0);
    expect(badge().opacity, 1.0);
    expect(badge().highlight, isTrue);
    expect(tester.getSize(dockFinder), const Size(64, 74));
    AyouBubbleView bubble =
        tester.widget<AyouBubbleView>(find.byType(AyouBubbleView));
    expect(bubble.accentColor, controller.floatPalette.color);
    expect(bubble.highlight, isTrue);

    controller.setFloatScale(1.2);
    controller.setFloatOpacity(0.7);
    controller.setFloatPalette('teal');
    controller.setFloatHighlight(false);
    await tester.pump();
    await tester.pump();
    expect(badge().scale, 1.2);
    expect(badge().opacity, 0.7);
    expect(badge().palette.id, 'teal');
    expect(badge().highlight, isFalse);
    expect(tester.getSize(dockFinder), const Size(64 * 1.2, 74 * 1.2));
    bubble = tester.widget<AyouBubbleView>(find.byType(AyouBubbleView));
    expect(bubble.accentColor, controller.floatPalette.color);
    expect(bubble.highlight, isFalse);
    expect(
      find.ancestor(
        of: find.byKey(_bubbleKey),
        matching: find.byWidgetPredicate(
          (Widget widget) =>
              widget is Opacity && (widget.opacity - 0.7).abs() < 1e-6,
        ),
      ),
      findsOneWidget,
    );

    controller.resetFloatAppearance();
    await tester.pump();
    await tester.pump();
    expect(badge().palette.id, 'sun');
    expect(badge().scale, 1.0);
    expect(badge().opacity, 1.0);
    expect(badge().highlight, isTrue);
    await _disposeApp(tester);
  });

  testWidgets('触屏与桌面鼠标点按阿游不显示焦点环；键盘操作才显示中性描边', (
    WidgetTester tester,
  ) async {
    final _FakeAiService fake = _FakeAiService();
    addTearDown(fake.dispose);
    final FocusHighlightStrategy previous =
        FocusManager.instance.highlightStrategy;
    addTearDown(() {
      FocusManager.instance.highlightStrategy = previous;
    });
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTouch;
    await _pumpApp(tester, fake);
    final Finder dock = find.byKey(_dockKey);
    expect(dock, findsOneWidget);
    expect(find.byKey(const ValueKey<String>('ayou.dock.focusRing')),
        findsNothing);

    // Android / 触屏点按仍把焦点给浮窗（便于随后键盘操作），但不画蓝框。
    await tester.tap(dock);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'ayou-dock');
    expect(
      find.byKey(const ValueKey<String>('ayou.dock.focusRing')),
      findsNothing,
      reason: '触屏点按后不能出现常驻的键盘焦点环',
    );

    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    await tester.pump();
    final Finder ring = find.byKey(
      const ValueKey<String>('ayou.dock.focusRing'),
    );
    expect(
      ring,
      findsNothing,
      reason: 'Windows 桌面的传统高亮模式也不能在被鼠标点过后常驻描边',
    );

    // Windows：鼠标点过阿游后，只按 Ctrl / Alt 等修饰键不能触发白环。
    await tester.sendKeyEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.altLeft);
    await tester.pump();
    expect(
      ring,
      findsNothing,
      reason: '单击 Ctrl / Alt 只是修饰键，不能把指针焦点变成键盘焦点环',
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(ring, findsOneWidget);
    final Container ringBox = tester.widget<Container>(ring);
    final Border ringBorder =
        (ringBox.decoration! as BoxDecoration).border! as Border;
    expect(
      ringBorder.top.color,
      tester.element(dock).palette.ink,
      reason: '键盘焦点环使用中性描边，不再使用主题蓝色',
    );

    await tester.tap(dock);
    await tester.pump();
    expect(
      ring,
      findsNothing,
      reason: '键盘操作后再次用鼠标/手指按下，焦点环应静默隐藏',
    );

    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTouch;
    await tester.pump();
    expect(ring, findsNothing);
    await _disposeApp(tester);
  });
}
