import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'audio/audio_factory.dart';
import 'audio/audio_port.dart';
import 'audio/audio_recognizer_factory.dart';
import 'audio/audio_route_observer.dart';
import 'audio/recognizer_port.dart';
import 'audio/audio_scope.dart';
import 'content/content_repository.dart';
import 'content/content_scope.dart';
import 'core/account.dart';
import 'core/answer_shuffle.dart';
import 'core/app_scope.dart';
import 'core/background_update_manager.dart';
import 'core/json_store.dart';
import 'core/onboarding_store.dart';
import 'core/shift_controller.dart';
import 'core/update_availability.dart';
import 'core/update_scope.dart';
import 'design/app_theme.dart';
import 'design/tokens.dart';
import 'design/widgets/keyboard_focus_region.dart';
import 'features/content_error/content_error_page.dart';
import 'features/academy/academy_controller.dart';
import 'features/assistant/ayou_ai_service.dart';
import 'features/assistant/ayou_assistant_controller.dart';
import 'features/assistant/ayou_assistant_scope.dart';
import 'features/assistant/ayou_global_assistant.dart';
import 'features/assistant/ayou_on_device_ai_service.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/profile/update_status_pill.dart';
import 'features/profile/upgrade_announcement.dart';
import 'features/shell/app_shell.dart';
import 'features/shell/app_desktop_frame.dart';

/// 应用根组件。
///
/// 职责只有四件事：
///   1. 创建并持有三个 Controller（设置 / 学习进度 / 内容加载）；
///   2. 用 [AppScope] 与 [ContentScope] 把它们注入到整棵树；
///   3. 把主题与主题模式接到 MaterialApp 上；
///   4. 内容加载失败时停在错误页，而不是让页面拿到 null 崩溃。
class LvyuApp extends StatefulWidget {
  const LvyuApp({
    super.key,
    this.repository,
    this.recorder,
    this.player,
    this.recognizer,
    this.onboardingStore,
    this.answerShuffler,
    this.askProfile = true,
    this.aiService,
    this.assistantStore,
    this.updateManager,
    this.updateAvailability,
  });

  /// 测试可注入一个读文件的仓库，避免依赖资源包。
  final ContentRepository? repository;

  /// 测试可注入 Fake 录音器与语音合成器；生产环境按平台自动选择。
  final RecorderPort? recorder;
  final SpeechPlayer? player;
  final RecognizerPort? recognizer;

  /// 测试可注入「已看过引导」的状态，跳过启动页。
  final OnboardingStore? onboardingStore;

  /// 学员可见选项/词块的乱序器；默认随机，测试可注入固定种子或顺序。
  final AnswerShuffler? answerShuffler;

  /// 首次进入主框架时是否弹学习档案；测试关闭。
  final bool askProfile;

  /// 测试可注入 AI 服务端口（例如 Fake 模型或可控失败）；默认用规则提示。
  final AyouAiService? aiService;

  /// 测试可注入阿游助手存档（静默开关与聊天历史）；默认写本机偏好。
  final JsonStore? assistantStore;

  /// 测试可注入应用级后台更新管理器；默认使用真实更新端点与平台桥。
  final BackgroundUpdateManager? updateManager;

  /// 测试可注入版本检查状态（顶栏更新小圆点）；默认使用真实更新端点。
  final UpdateAvailabilityController? updateAvailability;

  @override
  State<LvyuApp> createState() => _LvyuAppState();
}

class _LvyuAppState extends State<LvyuApp> with WidgetsBindingObserver {
  final SettingsController _settings = SettingsController(
    store: const PrefsJsonStore('lvyu.settings.v1'),
  );
  final LearningController _learning = LearningController(
    store: const PrefsJsonStore('lvyu.learning.v1'),
  );
  final AccountController _account = AccountController();
  final ShiftController _shifts = ShiftController(
    store: const PrefsJsonStore('lvyu.shifts.v1'),
  );
  final AcademyController _academy = AcademyController(
    store: const PrefsJsonStore('lvyu.academy.v1'),
  );
  late final ContentRepository _content =
      widget.repository ?? ContentRepository.bundle();
  late final RecorderPort _recorder = widget.recorder ?? createRecorder();
  late final SpeechPlayer _player = widget.player ?? createSpeechPlayer();
  late final RecognizerPort _recognizer =
      widget.recognizer ?? createRecognizer();
  late final AudioRouteObserver _audioObserver =
      AudioRouteObserver(_player, _recorder, recognizer: _recognizer);
  late final OnboardingStore _onboarding =
      widget.onboardingStore ?? PrefsOnboardingStore();
  late final AnswerShuffler _answerShuffler =
      widget.answerShuffler ?? AnswerShuffler();
  late final Future<bool> _onboarded = _onboarding.isDone();
  late Future<ContentLoadResult> _load = _content.load();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  // 全局阿游浮层会在内部 Overlay 里重建下层 child；给桌面外壳一个稳定
  // GlobalKey，保证切换字号/主题等整树重建时不会重置当前标签或折叠状态。
  final GlobalKey _desktopFrameKey = GlobalKey();
  late final AyouAiService? _ownedAiService = widget.aiService == null
      ? AyouOnDeviceAiService(
          selectionStore: const PrefsJsonStore('lvyu.ai_model.v1'),
        )
      : null;
  late final AyouAiService _aiService = widget.aiService ?? _ownedAiService!;
  late final AyouAssistantController _assistant = AyouAssistantController(
    aiService: _aiService,
    academy: _academy,
    store: widget.assistantStore ?? const PrefsJsonStore('lvyu.assistant.v1'),
  );
  late final AyouNavigatorObserver _assistantObserver =
      AyouNavigatorObserver(_assistant);
  late final BackgroundUpdateManager _updateManager =
      widget.updateManager ?? BackgroundUpdateManager();
  late final UpdateAvailabilityController _updateAvailability =
      widget.updateAvailability ?? UpdateAvailabilityController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 读本机学习档案；没有就等「我的」页引导创建，不阻断首屏。
    _account.load();
    // 读回设置与学习记录；读取失败时保持默认值，不阻断首屏。
    _settings.load();
    _learning.load();
    _shifts.load();
    _academy.load();
    _assistant.load();
    // 恢复上次未完成的更新任务：仍在「下载中」的任务转为已暂停，等待用户继续。
    unawaited(_updateManager.restore());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopActiveAudio();
    _settings.dispose();
    _learning.dispose();
    _account.dispose();
    _shifts.dispose();
    _academy.dispose();
    _assistant.dispose();
    _updateManager.dispose();
    if (widget.updateAvailability == null) {
      _updateAvailability.dispose();
    }
    _ownedAiService?.dispose();
    _recorder.dispose();
    unawaited(_recognizer.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_updateManager.onAppResumed());
      return;
    }
    // 切到后台、锁屏、来电或任意失焦时立刻收声并停录音/识别，
    // 避免离开页面后麦克风还一直开着（手机状态栏显示麦克风/通话占用）。
    // 不打断「等待权限」中的启动：系统权限弹窗本身会让应用短暂失焦，
    // 此时取消会让用户授权后仍录不上；真正进入后台时录音状态会由
    // 页面释放、路由切换或再次切后台的录音态兜底收掉。
    _stopActiveAudio();
  }

  void _stopActiveAudio() {
    unawaited(_player.stop());
    unawaited(_recorder.stopPlayback());
    if (_recorder.current == RecorderState.recording) {
      unawaited(_recorder.stop());
    }
    unawaited(_recognizer.cancel());
  }

  void _retry() {
    setState(() {
      _load = _content.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return UpdateAvailabilityScope(
      controller: _updateAvailability,
      child: UpdateScope(
        manager: _updateManager,
        child: AyouAssistantScope(
          controller: _assistant,
          child: AppScope(
            settings: _settings,
            learning: _learning,
            account: _account,
            shifts: _shifts,
            academy: _academy,
            answerShuffler: _answerShuffler,
            child: AudioScope(
              recorder: _recorder,
              player: _player,
              recognizer: _recognizer,
              child: AnimatedBuilder(
                animation: _settings,
                builder: (BuildContext context, Widget? child) {
                  // 内容作用域必须包在 MaterialApp 外面：MaterialApp 内部的 Navigator
                  // 会给每条路由建一棵兄弟子树，作用域若在 home 里，push 出去的页面
                  // 就继承不到它（首页读不到内容包会直接断言失败）。
                  return FutureBuilder<ContentLoadResult>(
                    future: _load,
                    builder: (
                      BuildContext context,
                      AsyncSnapshot<ContentLoadResult> snapshot,
                    ) {
                      if (snapshot.hasError) {
                        return _materialApp(
                          ContentErrorPage(
                            message: '${snapshot.error}',
                            onRetry: _retry,
                          ),
                          assistant: false,
                        );
                      }
                      final ContentLoadResult? result = snapshot.data;
                      if (result == null) {
                        return _materialApp(
                          const _ContentLoadingPage(),
                          assistant: false,
                        );
                      }
                      if (result.hasErrors) {
                        return _materialApp(
                          ContentErrorPage(
                              issues: result.issues, onRetry: _retry),
                          assistant: false,
                        );
                      }
                      return ContentScope(
                        result: result,
                        child: _materialApp(
                          FutureBuilder<bool>(
                            future: _onboarded,
                            builder: (
                              BuildContext context,
                              AsyncSnapshot<bool> snapshot,
                            ) {
                              return snapshot.data == true
                                  ? UpgradeAnnouncementGate(
                                      child: AppShell(
                                          askProfile: widget.askProfile),
                                    )
                                  : const OnboardingPage();
                            },
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _materialApp(Widget home, {bool assistant = true}) {
    return MaterialApp(
      title: '旅语 Lvyu',
      // 只有带全局阿游的 MaterialApp 才挂固定 navigatorKey：
      // 加载/错误页切到主框架时若复用同一个 Navigator，旧路由（加载页）
      // 会被 GlobalKey 带着走，导致主框架一直停在加载态。
      navigatorKey: assistant ? _navigatorKey : null,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.forPreset(
        _settings.themePreset,
        Brightness.light,
        fontFamily: _settings.activeFontFamily,
        fontFamilyFallback: _settings.activeFontFallbacks,
      ),
      darkTheme: AppTheme.forPreset(
        _settings.themePreset,
        Brightness.dark,
        fontFamily: _settings.activeFontFamily,
        fontFamilyFallback: _settings.activeFontFallbacks,
      ),
      themeMode: _settings.themeMode,
      navigatorObservers: <NavigatorObserver>[
        _audioObserver,
        if (assistant) _assistantObserver,
      ],
      scrollBehavior: const AppScrollBehavior(),
      // 字号倍率放在这里统一缩放：所有页面、弹窗与引导页一起生效。
      builder: (BuildContext context, Widget? child) {
        Widget app = child ?? const SizedBox.shrink();
        final double scale = _settings.textScale;
        if (scale != AppTextScales.standard) {
          app = MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
            ),
            child: app,
          );
        }
        if (!assistant) {
          return AppKeyboardFocusRegion(child: app);
        }
        return AppKeyboardFocusRegion(
          child: AyouGlobalAssistant(
            controller: _assistant,
            navigatorKey: _navigatorKey,
            onboardingHome: home is OnboardingPage,
            child: UpdateStatusOverlay(
              manager: _updateManager,
              navigatorKey: _navigatorKey,
              child: AppDesktopFrame(
                key: _desktopFrameKey,
                navigatorKey: _navigatorKey,
                child: app,
              ),
            ),
          ),
        );
      },
      home: home,
    );
  }
}

/// 首帧加载态。内容只有几十 KB，正常情况一闪而过。
class _ContentLoadingPage extends StatelessWidget {
  const _ContentLoadingPage();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 26,
              height: 26,
              child:
                  CircularProgressIndicator(strokeWidth: 2.2, color: p.primary),
            ),
            const SizedBox(height: AppSpace.lg),
            Text(
              context.localized(
                '正在准备课程内容',
                'Preparing course content',
                'Menyediakan kandungan kursus',
              ),
              style: TextStyle(color: p.inkMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

/// 允许鼠标拖拽滚动，桌面与 Web 上演示手感更接近移动端。
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const <PointerDeviceKind>{
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}
