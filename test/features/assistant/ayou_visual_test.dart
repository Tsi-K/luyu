import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/core/strings.dart';
import 'package:luyu/design/app_theme.dart';
import 'package:luyu/design/tokens.dart';
import 'package:luyu/features/assistant/ayou_assistant_models.dart';
import 'package:luyu/features/assistant/ayou_assistant_panel_view.dart';
import 'package:luyu/features/assistant/ayou_bubble_view.dart';
import 'package:luyu/features/handover/ayou_companion.dart';

const ValueKey<String> _panelKey = ValueKey<String>('ayou.panel');
const ValueKey<String> _inputKey = ValueKey<String>('ayou.input');
const ValueKey<String> _sendKey = ValueKey<String>('ayou.send');
const ValueKey<String> _sendingKey = ValueKey<String>('ayou.sending');
const ValueKey<String> _errorKey = ValueKey<String>('ayou.error');
const ValueKey<String> _retryKey = ValueKey<String>('ayou.retry');
const ValueKey<String> _downloadKey = ValueKey<String>('ayou.model.download');
const ValueKey<String> _modelRetryKey = ValueKey<String>('ayou.model.retry');
const ValueKey<String> _noticeKey = ValueKey<String>('ayou.model.notice');
const ValueKey<String> _progressKey = ValueKey<String>('ayou.model.progress');
const ValueKey<String> _statusKey = ValueKey<String>('ayou.model.status');
const ValueKey<String> _mutePanelKey = ValueKey<String>('ayou.panel.mute');
const ValueKey<String> _clearKey = ValueKey<String>('ayou.panel.clear');
const ValueKey<String> _closeKey = ValueKey<String>('ayou.panel.close');

Widget _host(
  Widget child, {
  AppLanguage language = AppLanguage.zh,
  Brightness brightness = Brightness.light,
  double textScale = 1,
}) {
  final SettingsController settings = SettingsController(language: language);
  final LearningController learning = LearningController();
  addTearDown(() {
    settings.dispose();
    learning.dispose();
  });
  return AppScope(
    settings: settings,
    learning: learning,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.forPreset(settings.themePreset, brightness),
      builder: (BuildContext context, Widget? app) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: app ?? const SizedBox.shrink(),
        );
      },
      home: Scaffold(
        backgroundColor: AppTheme.forPreset(
          settings.themePreset,
          brightness,
        ).scaffoldBackgroundColor,
        body: Center(child: child),
      ),
    ),
  );
}

class _PanelCalls {
  final List<String> sent = <String>[];
  final List<String> suggested = <String>[];
  int cleared = 0;
  int closed = 0;
  int muted = 0;
  int downloaded = 0;
  int retried = 0;
}

Widget _panel(
  AyouAssistantUiState state,
  _PanelCalls calls, {
  double width = 420,
  double height = 760,
}) {
  return SizedBox(
    width: width,
    height: height,
    child: AyouAssistantPanelView(
      key: const ValueKey<String>('test.panel'),
      state: state,
      onSend: calls.sent.add,
      onSuggestion: calls.suggested.add,
      onClear: () => calls.cleared++,
      onClose: () => calls.closed++,
      onToggleMute: () => calls.muted++,
      onModelDownload: () => calls.downloaded++,
      onRetry: () => calls.retried++,
    ),
  );
}

AyouAssistantUiState _ready({
  List<AyouChatMessage> messages = const <AyouChatMessage>[],
  List<String> suggestions = const <String>[],
  bool isSending = false,
  String? errorText,
  bool muted = false,
}) {
  return AyouAssistantUiState(
    modelState: AyouAiModelState.ready,
    modelStatusText: '离线助手已就绪',
    messages: messages,
    suggestions: suggestions,
    isSending: isSending,
    errorText: errorText,
    muted: muted,
  );
}

BoxDecoration _decorationOf(WidgetTester tester, String messageId) {
  final Finder container = find.descendant(
    of: find.byKey(ValueKey<String>('ayou.message.$messageId')),
    matching: find.byType(Container),
  );
  return tester.widget<Container>(container.first).decoration! as BoxDecoration;
}

void main() {
  group('阿游角色重绘', () {
    testWidgets('三种表情与大小在明暗主题下都能稳定绘制，且不依赖图片', (
      WidgetTester tester,
    ) async {
      for (final Brightness brightness in Brightness.values) {
        for (final AyouMood mood in AyouMood.values) {
          for (final double size in <double>[30, 54, 72, 108, 160]) {
            await tester.pumpWidget(
              _host(
                AyouMascot(size: size, mood: mood),
                brightness: brightness,
              ),
            );
            expect(find.byType(AyouMascot), findsOneWidget);
            expect(
              tester.getSize(find.byType(AyouMascot)),
              Size(size, size),
            );
            final Iterable<CustomPaint> paints = tester
                .widgetList<CustomPaint>(
                  find.descendant(
                    of: find.byType(AyouMascot),
                    matching: find.byType(CustomPaint),
                  ),
                )
                .where((CustomPaint p) => p.painter != null);
            expect(paints, isNotEmpty);
            expect(tester.takeException(), isNull);
          }
        }
      }
      // 不产生新的 Image 资源：整个角色由 CustomPainter 完成。
      expect(
        find.descendant(
          of: find.byType(AyouMascot),
          matching: find.byType(Image),
        ),
        findsNothing,
      );
    });

    testWidgets('旧伴学浮标仍复用同一形象与稳定 key', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 390,
            height: 700,
            child: AyouDockLayer(
              hint: L10nText(
                zh: '先看清题目问什么。',
                en: 'Read what the question asks first.',
                ms: 'Baca soalan dengan teliti dahulu.',
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey<String>('ayou.dock')), findsOneWidget);
      expect(find.byType(AyouMascot), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('随行气泡', () {
    const AyouBubbleData fullBubble = AyouBubbleData(
      title: '阿游的小提醒',
      message: '今天还差一项语音打卡。要不要先练一句，再继续闯关？',
      actionLabel: '去练习',
      action: AyouAssistantBubbleAction.nextStage,
    );

    testWidgets('标题、正文、主行动、聊聊、静默与关闭都可操作', (
      WidgetTester tester,
    ) async {
      final List<String> taps = <String>[];
      await tester.pumpWidget(
        _host(
          Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: AyouBubbleView(
              bubble: fullBubble,
              onDismiss: () => taps.add('dismiss'),
              onAction: () => taps.add('action'),
              onOpenChat: () => taps.add('chat'),
              onMute: () => taps.add('mute'),
            ),
          ),
        ),
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('ayou.bubble.title')),
            )
            .data,
        '阿游的小提醒',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey<String>('ayou.bubble.message')),
            )
            .data,
        fullBubble.message,
      );
      expect(find.byTooltip('关闭提醒'), findsOneWidget);
      expect(find.byTooltip('先不提醒'), findsOneWidget);

      for (final String key in <String>[
        'ayou.bubble.action',
        'ayou.bubble.chat',
        'ayou.bubble.mute',
        'ayou.bubble.close',
      ]) {
        final Finder target = find.byKey(ValueKey<String>(key));
        expect(target, findsOneWidget, reason: key);
        await tester.tap(target);
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(taps, <String>['action', 'chat', 'mute', 'dismiss']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('没有主行动时不显示行动按钮；showMute=false 时隐藏静默；聊聊始终在', (
      WidgetTester tester,
    ) async {
      final List<String> taps = <String>[];
      await tester.pumpWidget(
        _host(
          Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: AyouBubbleView(
              bubble: const AyouBubbleData(
                title: '阿游',
                message: '给我一个答题提示。',
                actionLabel: '不会显示',
                action: AyouAssistantBubbleAction.none,
                showMute: false,
              ),
              onDismiss: () => taps.add('dismiss'),
              onAction: () => taps.add('action'),
              onOpenChat: () => taps.add('chat'),
              onMute: () => taps.add('mute'),
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey<String>('ayou.bubble.action')),
          findsNothing);
      expect(
          find.byKey(const ValueKey<String>('ayou.bubble.mute')), findsNothing);
      expect(find.byKey(const ValueKey<String>('ayou.bubble.chat')),
          findsOneWidget);
      expect(find.text('不会显示'), findsNothing);
      await tester.tap(find.byKey(const ValueKey<String>('ayou.bubble.chat')));
      await tester.pump(const Duration(milliseconds: 50));
      expect(taps, <String>['chat']);
    });

    testWidgets('静音后气泡提供恢复提醒入口，与「先不提醒」共用同一开关', (
      WidgetTester tester,
    ) async {
      final List<String> taps = <String>[];
      await tester.pumpWidget(
        _host(
          Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: AyouBubbleView(
              bubble: fullBubble.copyWith(muted: true),
              onDismiss: () => taps.add('dismiss'),
              onAction: () => taps.add('action'),
              onOpenChat: () => taps.add('chat'),
              onMute: () => taps.add('restore'),
            ),
          ),
        ),
      );
      expect(find.byTooltip('先不提醒'), findsNothing);
      expect(find.byTooltip('恢复气泡提醒'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_active_outlined),
          findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('ayou.bubble.mute')),
      );
      await tester.pump();
      expect(taps, <String>['restore']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('默认尾巴向下，可切换向上并指定指向；三语标签正确', (
      WidgetTester tester,
    ) async {
      // 英文长文 + 大字号 + 320 宽：不溢出。
      await tester.pumpWidget(
        _host(
          Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: AyouBubbleView(
              bubble: const AyouBubbleData(
                title: 'Ayou · A quick nudge before your next shift',
                message:
                    'One speaking check-in is left today. Shall we warm up with one line before you start the next stage?',
                actionLabel: 'Practise one line',
                action: AyouAssistantBubbleAction.nextStage,
              ),
              onDismiss: () {},
              onAction: () {},
              onOpenChat: () {},
              onMute: () {},
            ),
          ),
          language: AppLanguage.en,
          textScale: 1.25,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Ask Ayou'), findsOneWidget);
      expect(find.text('Practise one line'), findsOneWidget);

      await tester.pumpWidget(
        _host(
          Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: AyouBubbleView(
              bubble: const AyouBubbleData(
                title: 'Ayou · Peringatan ringkas',
                message:
                    'Satu daftar bertutur belum selesai. Cuba satu ayat dahulu, kemudian sambung perhentian seterusnya?',
                actionLabel: 'Teruskan',
                action: AyouAssistantBubbleAction.nextStage,
              ),
              tail: AyouBubbleTail.up,
              tailAlignment: 0.1,
              compact: true,
              onDismiss: () {},
              onAction: () {},
              onOpenChat: () {},
              onMute: () {},
            ),
          ),
          language: AppLanguage.ms,
          textScale: 1.25,
          brightness: Brightness.dark,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Tanya Ayou'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('ayou.bubble.chat')),
          findsOneWidget);
      expect(find.text('Teruskan'), findsOneWidget);
    });
  });

  group('问阿游面板', () {
    testWidgets('空会话显示欢迎语与建议；点建议回调原文', (WidgetTester tester) async {
      final _PanelCalls calls = _PanelCalls();
      await tester.pumpWidget(
        _host(
          _panel(
            _ready(
              suggestions: const <String>['今天还剩什么任务？', '下一步学什么？'],
            ),
            calls,
          ),
        ),
      );
      expect(find.byKey(_panelKey), findsOneWidget);
      expect(
          find.byKey(const ValueKey<String>('ayou.welcome')), findsOneWidget);
      expect(find.text('今天，想从哪一句开始？'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('ayou.messages')), findsNothing);
      expect(find.byKey(_sendingKey), findsNothing);
      expect(find.byKey(_noticeKey), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(_statusKey)).data,
        '离线助手已就绪',
      );
      expect(find.byType(AyouMascot), findsWidgets);

      final Finder suggestion = find.byKey(
        const ValueKey<String>('ayou.suggestion.1'),
      );
      expect(suggestion, findsOneWidget);
      await tester.tap(suggestion);
      await tester.pump();
      expect(calls.suggested, <String>['下一步学什么？']);
      expect(calls.sent, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('输入后发送：去掉首尾空白并清空输入框；空白不能发送', (
      WidgetTester tester,
    ) async {
      final _PanelCalls calls = _PanelCalls();
      await tester.pumpWidget(_host(_panel(_ready(), calls)));
      final Finder input = find.byKey(_inputKey);
      final TextField field = tester.widget<TextField>(input);
      expect(field.controller!.text, isEmpty);

      await tester.enterText(input, '   ');
      await tester.pump();
      await tester.tap(find.byKey(_sendKey), warnIfMissed: false);
      await tester.pump();
      expect(calls.sent, isEmpty);

      await tester.enterText(input, '  今天还剩什么任务？  ');
      await tester.pump();
      await tester.tap(find.byKey(_sendKey));
      await tester.pump();
      expect(calls.sent, <String>['今天还剩什么任务？']);
      expect(field.controller!.text, isEmpty);
      expect(calls.suggested, isEmpty);
    });

    testWidgets('静音、清空、关闭都上报回调；静音后显示可恢复说明', (
      WidgetTester tester,
    ) async {
      final _PanelCalls calls = _PanelCalls();
      await tester.pumpWidget(
        _host(
          _panel(
            _ready(
              muted: true,
              messages: const <AyouChatMessage>[
                AyouChatMessage(
                  id: 'u1',
                  role: AyouChatRole.user,
                  text: '你好',
                ),
              ],
            ),
            calls,
          ),
        ),
      );
      expect(
        find.text('气泡提醒已静音，点上面的铃铛可以恢复。'),
        findsOneWidget,
      );
      final Finder clear = find.byKey(_clearKey);
      await tester.ensureVisible(clear);
      await tester.tap(clear);
      await tester.pump();
      await tester.tap(find.byKey(_mutePanelKey));
      await tester.pump();
      await tester.tap(find.byKey(_closeKey));
      await tester.pump();
      expect(calls.cleared, 1);
      expect(calls.muted, 1);
      expect(calls.closed, 1);
    });

    testWidgets('聊天气泡按角色与来源区分样式，连续助手消息合并头像', (
      WidgetTester tester,
    ) async {
      final _PanelCalls calls = _PanelCalls();
      final AyouAssistantUiState state = _ready(
        messages: const <AyouChatMessage>[
          AyouChatMessage(
            id: 'u1',
            role: AyouChatRole.user,
            text: '今天还剩什么任务？',
          ),
          AyouChatMessage(
            id: 'm1',
            role: AyouChatRole.assistant,
            text: '还差情景对话和语音打卡。',
            fromModel: true,
          ),
          AyouChatMessage(
            id: 'm2',
            role: AyouChatRole.assistant,
            text: '先挑一项开始，我陪你。',
            fromModel: true,
          ),
          AyouChatMessage(
            id: 'r1',
            role: AyouChatRole.assistant,
            text: '可以到岗位线继续闯关。',
            fromModel: false,
          ),
          AyouChatMessage(
            id: 'e1',
            role: AyouChatRole.assistant,
            text: '这次没接上话，可以再试一次。',
            isError: true,
          ),
        ],
      );
      await tester.pumpWidget(_host(_panel(state, calls)));
      expect(
          find.byKey(const ValueKey<String>('ayou.messages')), findsOneWidget);
      expect(find.text('今天还剩什么任务？'), findsOneWidget);
      expect(find.text('还差情景对话和语音打卡。'), findsOneWidget);
      expect(find.text('本机模型'), findsOneWidget);
      expect(find.text('规则提示'), findsOneWidget);
      expect(find.text('没答上'), findsOneWidget);

      // 两条连续的本机模型回复只在第一条带阿游头像。
      final int avatars = tester
          .widgetList(
            find.descendant(
              of: find.byKey(const ValueKey<String>('ayou.messages')),
              matching: find.byType(AyouMascot),
            ),
          )
          .length;
      expect(avatars, 3);

      final AppPalette p = AppPalette.light;
      expect(_decorationOf(tester, 'u1').color, p.primary);
      expect(_decorationOf(tester, 'm1').color, p.primarySoft);
      expect(_decorationOf(tester, 'r1').color, p.primarySoft);
      expect(_decorationOf(tester, 'e1').color, fade(p.danger, 0.09));
      expect(tester.takeException(), isNull);
    });

    testWidgets('等待回复：显示静止的“正在想”，禁用发送但可继续打草稿', (
      WidgetTester tester,
    ) async {
      final _PanelCalls calls = _PanelCalls();
      await tester.pumpWidget(
        _host(
          _panel(
            _ready(
              isSending: true,
              messages: const <AyouChatMessage>[
                AyouChatMessage(
                  id: 'u1',
                  role: AyouChatRole.user,
                  text: '给我一个答题提示',
                ),
              ],
              suggestions: const <String>['下一步学什么？'],
            ),
            calls,
          ),
        ),
      );
      expect(find.byKey(_sendingKey), findsOneWidget);
      expect(find.text('阿游正在想…'), findsOneWidget);
      // 建议条在等待时收起；发送按钮不可点。
      expect(find.byKey(const ValueKey<String>('ayou.suggestion.0')),
          findsNothing);
      await tester.enterText(find.byKey(_inputKey), '先记下我的下一句');
      await tester.pump();
      await tester.tap(find.byKey(_sendKey), warnIfMissed: false);
      await tester.pump();
      expect(calls.sent, isEmpty);
      final TextField field = tester.widget<TextField>(find.byKey(_inputKey));
      expect(field.controller!.text, '先记下我的下一句');
      // 加载态是静止图形，不引入无限旋转/进度动画。
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('发送失败：错误条与消息内错误气泡同时可见，重试触发 onRetry', (
      WidgetTester tester,
    ) async {
      final _PanelCalls calls = _PanelCalls();
      await tester.pumpWidget(
        _host(
          _panel(
            _ready(
              messages: const <AyouChatMessage>[
                AyouChatMessage(
                  id: 'u1',
                  role: AyouChatRole.user,
                  text: '给我一个答题提示',
                ),
                AyouChatMessage(
                  id: 'e1',
                  role: AyouChatRole.assistant,
                  text: '阿游这次没接上话。',
                  isError: true,
                ),
              ],
              errorText: '刚才没有发送成功，请检查后再试一次。',
            ),
            calls,
          ),
        ),
      );
      expect(find.byKey(_errorKey), findsOneWidget);
      expect(find.text('刚才没有发送成功，请检查后再试一次。'), findsOneWidget);
      expect(find.byKey(_retryKey), findsOneWidget);
      await tester.tap(find.byKey(_retryKey));
      await tester.pump();
      expect(calls.retried, 1);
      expect(find.text('没答上'), findsOneWidget);
    });

    testWidgets('模型未下载：规则提示照常能聊；下载按钮出现且回调正确', (
      WidgetTester tester,
    ) async {
      final _PanelCalls calls = _PanelCalls();
      final AyouAssistantUiState state = AyouAssistantUiState(
        modelState: AyouAiModelState.notDownloaded,
        modelStatusText: '本机 AI 模型未下载 · 当前用规则提示',
        modelDetail: '模型还没下载，先由规则提示带你练。',
        showDownloadEntry: true,
        suggestions: const <String>['今天还剩什么任务？'],
        messages: const <AyouChatMessage>[
          AyouChatMessage(
            id: 'r1',
            role: AyouChatRole.assistant,
            text: '今天还差一项语音打卡。',
            fromModel: false,
          ),
        ],
      );
      await tester.pumpWidget(_host(_panel(state, calls)));
      expect(find.byKey(_noticeKey), findsOneWidget);
      expect(find.text('先用规则提示陪你'), findsOneWidget);
      expect(find.text('模型还没下载，先由规则提示带你练。'), findsOneWidget);
      expect(find.byKey(_downloadKey), findsOneWidget);
      expect(find.text('规则提示'), findsOneWidget);
      expect(find.text('本机模型'), findsNothing);
      // 规则模式不阻断提问。
      await tester.enterText(find.byKey(_inputKey), '下一步学什么？');
      await tester.pump();
      await tester.tap(find.byKey(_sendKey));
      await tester.pump();
      expect(calls.sent, <String>['下一步学什么？']);
      await tester.tap(find.byKey(_downloadKey));
      await tester.pump();
      expect(calls.downloaded, 1);
    });

    testWidgets('模型加载中：显示静态进度与禁用下载；完成后不显示状态卡', (
      WidgetTester tester,
    ) async {
      final _PanelCalls calls = _PanelCalls();
      await tester.pumpWidget(
        _host(
          _panel(
            const AyouAssistantUiState(
              modelState: AyouAiModelState.loading,
              modelStatusText: '正在加载本机模型 · 规则提示仍可用',
              modelDetail: '模型正在加载，完成后会自动切换。',
              modelProgress: 0.62,
              showDownloadEntry: true,
              modelDownloading: true,
              suggestions: <String>['今天还剩什么任务？'],
            ),
            calls,
          ),
        ),
      );
      expect(find.byKey(_noticeKey), findsOneWidget);
      expect(find.text('阿游正在准备本机模型'), findsOneWidget);
      expect(find.byKey(_progressKey), findsOneWidget);
      expect(find.text('62%'), findsOneWidget);
      expect(find.byKey(_downloadKey), findsOneWidget);
      expect(find.text('下载中…'), findsOneWidget);
      // 下载中禁用：点了不回调。
      await tester.tap(find.byKey(_downloadKey), warnIfMissed: false);
      await tester.pump();
      expect(calls.downloaded, 0);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _host(
          _panel(
            const AyouAssistantUiState(
              modelState: AyouAiModelState.loading,
              modelStatusText: '正在加载本机模型 · 规则提示仍可用',
              showDownloadEntry: true,
            ),
            calls,
          ),
        ),
      );
      expect(find.byKey(_progressKey), findsOneWidget);
      expect(find.text('准备中…'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _host(
          _panel(
            _ready(suggestions: const <String>['今天还剩什么任务？']),
            calls,
          ),
        ),
      );
      expect(find.byKey(_noticeKey), findsNothing);
      expect(find.byKey(_progressKey), findsNothing);
    });

    testWidgets('模型出错：显示错误原因、可重试加载，也能下载或继续用规则提示', (
      WidgetTester tester,
    ) async {
      final _PanelCalls calls = _PanelCalls();
      await tester.pumpWidget(
        _host(
          _panel(
            const AyouAssistantUiState(
              modelState: AyouAiModelState.error,
              modelStatusText: '本机模型加载失败 · 规则提示仍可用',
              modelDetail: '模型文件校验失败，请重试加载或重新下载。',
              showDownloadEntry: true,
              suggestions: <String>['今天还剩什么任务？'],
            ),
            calls,
          ),
        ),
      );
      expect(find.byKey(_noticeKey), findsOneWidget);
      expect(find.text('本机模型暂时没接上'), findsOneWidget);
      expect(find.text('模型文件校验失败，请重试加载或重新下载。'), findsOneWidget);
      expect(find.byKey(_modelRetryKey), findsOneWidget);
      expect(find.byKey(_downloadKey), findsOneWidget);
      await tester.tap(find.byKey(_modelRetryKey));
      await tester.pump();
      expect(calls.retried, 1);
      expect(find.byKey(_retryKey), findsNothing);
      // 出错时规则提示仍可回答。
      await tester.enterText(find.byKey(_inputKey), '下一步学什么？');
      await tester.pump();
      await tester.tap(find.byKey(_sendKey));
      await tester.pump();
      expect(calls.sent, <String>['下一步学什么？']);
    });

    testWidgets('静态文案三语切换；320 宽、特大字号、马来文长消息不溢出', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      final _PanelCalls calls = _PanelCalls();
      await tester.pumpWidget(
        _host(
          _panel(_ready(suggestions: const <String>['Apa seterusnya?']), calls),
          language: AppLanguage.en,
        ),
      );
      expect(find.text('Ask Ayou'), findsOneWidget);
      expect(find.text('Where shall we start today?'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(_inputKey)).decoration!.hintText,
        'Ask Ayou about today…',
      );

      final AyouAssistantUiState malay = AyouAssistantUiState(
        modelState: AyouAiModelState.notDownloaded,
        modelStatusText:
            'Model AI setempat belum dimuat turun · petunjuk berperaturan digunakan',
        modelDetail:
            'Model belum dimuat turun. Ayou menggunakan petunjuk berasaskan peraturan dahulu.',
        showDownloadEntry: true,
        errorText: 'Sambungan terganggu. Sila cuba sekali lagi sebentar lagi.',
        suggestions: const <String>[
          'Apakah tugasan yang tinggal hari ini?',
          'Apa yang perlu saya latih seterusnya?',
        ],
        messages: const <AyouChatMessage>[
          AyouChatMessage(
            id: 'u1',
            role: AyouChatRole.user,
            text:
                'Apakah tugasan yang tinggal hari ini? Saya rasa saya sudah terlepas satu latihan.',
          ),
          AyouChatMessage(
            id: 'a1',
            role: AyouChatRole.assistant,
            text:
                'Hari ini anda masih perlu menyelesaikan daftar bertutur. Cuba satu ayat dahulu, kemudian sambung perhentian seterusnya bersama Ayou.',
            fromModel: false,
          ),
        ],
      );
      await tester.pumpWidget(
        _host(
          _panel(malay, calls, width: 320, height: 568),
          language: AppLanguage.ms,
          textScale: 1.25,
          brightness: Brightness.dark,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Tanya Ayou'), findsOneWidget);
      expect(find.text('Muat turun model'), findsOneWidget);
      expect(
          find.byKey(const ValueKey<String>('ayou.messages')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });
  });
}
