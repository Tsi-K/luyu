import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/json_store.dart';
import '../../core/strings.dart';
import '../academy/academy_controller.dart';
import '../academy/academy_l10n.dart';
import '../academy/ayou_companion.dart';
import '../academy/academy_models.dart';
import 'ayou_ai_service.dart';
import 'ayou_assistant_models.dart';
import 'ayou_character_models.dart';
import 'ayou_character_state.dart';
import 'ayou_quick_play_engine.dart';

/// 全局阿游助手控制器（0.8.3）。
///
/// 负责把「角色浮层」从某一页的装饰升级为整个应用的同伴：
///   1. 持久化：浮动位置存进学院存档（沿用 `mascotDx/mascotDy`），
///      静默开关与聊天历史存进独立的 `lvyu.assistant.v1`；
///   2. 主动气泡：进入主页提醒今日任务与下一步；题目页停留过久或
///      连续答错时给上下文提示——同一触发在本次会话只提醒一次，
///      被关闭/静默后不再骚扰；
///   3. 聊天：历史、建议问题、发送/加载/错误重试/清空、模型状态；
///      没有本机模型时使用可解释的规则提示，并如实标记 `fromModel=false`；
///   4. 路由感知：通过 [AyouNavigatorObserver] 跟踪页面栈与弹窗层。
///      有 Modal/Popup 路由（引导、登录、确认弹窗、底部面板）盖在上面时，
///      浮层自动避让（隐藏），弹窗关闭后恢复，绝不遮挡关键按钮。
class AyouAssistantController extends ChangeNotifier {
  AyouAssistantController({
    required AyouAiService aiService,
    required AcademyController academy,
    JsonStore? store,
    DateTime Function()? clock,
    this.characterReminderProvider,
    this.longStudyAfter = ayouLongStudyAfter,
    this.homeBubbleDelay = const Duration(milliseconds: 700),
    this.stayHintDelay = const Duration(seconds: 45),
    this.wrongHintThreshold = 2,
  })  : _ai = aiService,
        _academy = academy,
        _store = store,
        _clock = clock ?? DateTime.now,
        assert(wrongHintThreshold >= 1),
        assert(longStudyAfter > Duration.zero);

  final AyouAiService _ai;
  final AcademyController _academy;
  final JsonStore? _store;
  final DateTime Function() _clock;

  /// 回到主页后延迟多久弹主动提醒（测试可调短）。
  final Duration homeBubbleDelay;

  /// 题目页无操作停留多久给提示（测试可调短）。
  final Duration stayHintDelay;

  /// 连续答错几次后给上下文提示。
  final int wrongHintThreshold;

  /// 外部时间提醒文案注入；为空时使用角色自带的三语回退。
  final AyouCharacterReminderProvider? characterReminderProvider;

  /// 连续学习多久后进入久学提醒，默认 45 分钟。
  final Duration longStudyAfter;

  static const int _maxMessages = 60;
  static const int _maxHistoryForAi = 12;

  bool _disposed = false;
  bool _loaded = false;

  // --- 持久化状态 -----------------------------------------------------------
  bool _muted = false;
  double _floatScale = AyouFloatStyleLimits.defaultScale;
  double _floatOpacity = AyouFloatStyleLimits.defaultOpacity;
  String _floatPaletteId = defaultAyouFloatPaletteId;
  bool _floatHighlight = AyouFloatStyleLimits.defaultHighlight;
  String _floatLookId = defaultAyouCharacterLookId;
  final List<AyouChatMessage> _messages = <AyouChatMessage>[];
  int _messageSeq = 0;

  // --- 角色状态（不落盘） ----------------------------------------------------
  DateTime? _studyStartedAt;
  DateTime? _happyUntil;
  DateTime? _thinkingUntil;

  // --- 模型/聊天状态 --------------------------------------------------------
  bool _sending = false;
  bool _error = false;
  String? _lastFailedText;
  String? _lastFailedQuickPlayId;
  AppLanguage _lastLanguage = AppLanguage.zh;
  int _lastUserIndex = -1;
  int _epoch = 0;
  List<String> _suggestions = <String>[];
  AyouQuickPlaySession? _scriptedPlay;
  int _scriptedSeed = 0;

  // --- 浮层状态 -------------------------------------------------------------
  AyouBubbleDraft? _bubble;
  bool _expanded = false;
  bool _chatOpen = false;
  bool _onboardingHome = false;
  bool _hostEnabled = true;
  bool _shellMounted = false;
  bool _guidedTourActive = false;
  bool _guidedTourReveal = false;
  final Set<String> _shownKeys = <String>{};

  // --- 路由/页面状态 --------------------------------------------------------
  final List<Route<dynamic>> _pageRoutes = <Route<dynamic>>[];
  final List<Route<dynamic>> _modalRoutes = <Route<dynamic>>[];
  Route<dynamic>? _activePageRoute;
  String? _topPageName;
  int _shellTab = 0;
  int _visitId = 0;
  int _consecutiveWrong = 0;
  bool _wrongHintShown = false;
  String? _questionPageId;
  L10nText? _questionHint;
  String? _questionText;
  String? _pageHintId;
  L10nText? _pageHint;

  /// v0.10.0：当前页底部若有无障碍内容卡或固定操作菜单，页面可上报需为
  /// 浮标留出的高度；全局浮标据此停在卡片上方，而不是压住站名或按钮。
  double _dockBottomReserve = 0;

  Timer? _homeTimer;
  Timer? _stayTimer;
  bool _notifyScheduled = false;

  // --- 只读状态 -------------------------------------------------------------
  AyouAiService get aiService => _ai;

  bool get muted => _muted;

  /// 悬浮头像与提示气泡的相对大小（0.85–1.25 倍，默认 1.00；100% 的基准
  /// 体量已比旧版整体放大 20%）、透明度（0.55–1.0）、
  /// 强调色与高亮光环；对话面板保持正常尺寸与不透明，保证阅读。
  double get floatScale => _floatScale;
  double get floatOpacity => _floatOpacity;
  AyouFloatPalette get floatPalette => ayouFloatPaletteById(_floatPaletteId);
  bool get floatHighlight => _floatHighlight;
  String get floatLookId => _floatLookId;
  AyouCharacterLookInfo get floatLook => ayouCharacterLookById(_floatLookId);

  bool get chatOpen => _chatOpen;

  bool get expanded => _expanded;

  bool get isSending => _sending;

  bool get hasError => _error;

  bool get isObscured => _modalRoutes.isNotEmpty;

  /// 当前最上层页面是否是主框架（用于给底部导航留出安全边距）。
  bool get isOnShellRoute => _onShell;

  bool get isLoaded => _loaded;

  String? get topPageName => _topPageName;

  /// 页面为全局阿游浮标保留的底部像素；只在对应路由显示时由浮层消费。
  double get dockBottomReserve => _dockBottomReserve;

  void setDockBottomReserve(double value) {
    final double next = value.isFinite && value > 0 ? value.clamp(0.0, 520.0).toDouble() : 0;
    if ((next - _dockBottomReserve).abs() < 0.5) return;
    _dockBottomReserve = next;
    _notifySoon();
  }

  int get shellTab => _shellTab;

  /// 当前是否有被收起但仍未关闭的气泡（浮标上画小红点用）。
  bool get hasCollapsedBubble => _bubble != null && !_expanded;

  AyouBubbleDraft? get activeBubbleDraft => _bubble;

  List<AyouChatMessage> get messages =>
      List<AyouChatMessage>.unmodifiable(_messages);

  /// 助手浮层此刻是否应当显示在屏幕最上层。
  ///
  /// 引导页（首次启动 home 或 `/onboarding` 路由）与任何弹窗/底部面板
  /// 盖在上面时都返回 false；主框架（`/`、`/shell`）与所有 push 路由可见。
  bool get overlayVisible {
    if (_guidedTourActive) {
      return _guidedTourReveal && _hostEnabled;
    }
    if (!_hostEnabled || _modalRoutes.isNotEmpty) {
      return false;
    }
    final String? name = _topPageName;
    if (name == '/onboarding') {
      return false;
    }
    // 根路由 `/` 既可能是主框架，也可能是首次启动的引导页：
    // 只有 AppShell 真正挂载（上报 setShellMounted）时阿游才出现，
    // 因此引导页与加载态都不会显示浮层。显式命名的 push 路由（如 `/shell`、
    // `/settings`、`/academy/stage/...`）不受此限制。
    if (name == '/' || (name == null && _activePageRoute == null)) {
      return _shellMounted;
    }
    return true;
  }

  /// 是否位于主框架（根路由 `/` 或 `/shell`）。注意：push 出来但没有
  /// 命名（settings.name 为 null）的页面不是主框架，不能误触发主页提醒。
  bool get _onShell =>
      _topPageName == '/' ||
      _topPageName == '/shell' ||
      (_topPageName == null && _activePageRoute == null);

  bool get _homeVisible =>
      _activePageRoute != null &&
      _onShell &&
      _shellTab == 0 &&
      overlayVisible &&
      !_muted &&
      !_guidedTourActive;

  static bool _isQuestionName(String? name) {
    if (name == null) {
      return false;
    }
    return name.startsWith('/academy/stage/') ||
        name.startsWith('/academy/review') ||
        name.startsWith('/academy/roleplay/') ||
        name.startsWith('/academy/culture') ||
        name.startsWith('/academy/foundation/') ||
        name.startsWith('/practice/') ||
        name.startsWith('/oral') ||
        name.startsWith('/handover-task/');
  }

  // ---------------------------------------------------------------------------
  // 生命周期
  // ---------------------------------------------------------------------------
  void _notifySoon() {
    if (_disposed || _notifyScheduled) {
      return;
    }
    _notifyScheduled = true;
    scheduleMicrotask(() {
      _notifyScheduled = false;
      if (!_disposed) {
        notifyListeners();
      }
    });
  }

  void _notifyNow() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelTimers();
    _ai.removeListener(_onAiChanged);
    _academy.removeListener(_onAcademyChanged);
    super.dispose();
  }

  void _onAiChanged() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _onAcademyChanged() {
    if (_disposed) {
      return;
    }
    // 主框架首页：任务状态变化后（完成/取消任务）重新评估是否需要新提醒；
    // 已展示过的同一状态由 `_shownKeys` 去重，不会重复骚扰。
    if (_homeVisible && _homeTimer == null && _bubble == null) {
      _scheduleHomeIfNeeded();
    }
  }

  /// 读回静默开关与聊天历史；失败时保持默认值，不阻断启动。
  Future<void> load() async {
    final JsonStore? store = _store;
    if (store != null) {
      try {
        final String? raw = await store.read();
        if (raw != null && raw.isNotEmpty) {
          final Object? decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) {
            final int storeVersion = decoded['version'] is num
                ? (decoded['version'] as num).toInt()
                : 1;
            _muted = decoded['muted'] == true;
            // v4 起把 100% 的基准视觉整体放大 20%，滑杆语义仍是 0.85–1.25、
            // 默认 1.0。v3 是上一版错误放大后的刻度（默认 1.2、范围
            // 1.02–1.50），先除以 1.2 还原相对档位；v1/v2 本来就是相对档位。
            final Object? rawScale = decoded['floatScale'];
            final double migrationFactor =
                storeVersion == AyouFloatStyleLimits.scaledSliderStoreVersion
                    ? 1.0 / AyouFloatStyleLimits.legacyScaleFactor
                    : 1.0;
            final double? migratedScale = rawScale is num && rawScale.isFinite
                ? rawScale.toDouble() * migrationFactor
                : null;
            _floatScale = _normalizeFloatValue(
              migratedScale,
              fallback: AyouFloatStyleLimits.defaultScale,
              min: AyouFloatStyleLimits.minScale,
              max: AyouFloatStyleLimits.maxScale,
            );
            _floatOpacity = _normalizeFloatValue(
              decoded['floatOpacity'],
              fallback: AyouFloatStyleLimits.defaultOpacity,
              min: AyouFloatStyleLimits.minOpacity,
              max: AyouFloatStyleLimits.maxOpacity,
            );
            final Object? palette = decoded['floatPalette'];
            _floatPaletteId = palette is String &&
                    ayouFloatPalettes
                        .any((AyouFloatPalette p) => p.id == palette)
                ? palette
                : defaultAyouFloatPaletteId;
            final Object? look = decoded['floatLook'];
            _floatLookId = look is String
                ? ayouCharacterLookById(look).id
                : defaultAyouCharacterLookId;
            // v1 没有独立的“是否改过高亮”标记：旧版本只要写过外观/聊天
            // 就会把当时默认的 true 一并落盘，无法区分默认与主动开启。
            // 升级到 v2 时统一收敛为新的默认关闭；v2 之后尊重用户显式选择。
            _floatHighlight =
                storeVersion >= AyouFloatStyleLimits.highlightStoreVersion &&
                        decoded['floatHighlight'] is bool
                    ? decoded['floatHighlight'] as bool
                    : AyouFloatStyleLimits.defaultHighlight;
            final Object? list = decoded['messages'];
            if (list is List) {
              _messages.clear();
              for (final Object? item in list) {
                if (item is! Map) {
                  continue;
                }
                final String text = '${item['text'] ?? ''}';
                if (text.isEmpty) {
                  continue;
                }
                final String role = '${item['role'] ?? 'assistant'}';
                _messages.add(AyouChatMessage(
                  id: '${item['id'] ?? _newMessageId()}',
                  role: role == 'user'
                      ? AyouChatRole.user
                      : AyouChatRole.assistant,
                  text: text,
                  fromModel: item['fromModel'] == true,
                  isPractice: item['isPractice'] == true,
                ));
              }
              if (_messages.length > _maxMessages) {
                _messages.removeRange(0, _messages.length - _maxMessages);
              }
            }
          }
        }
      } catch (_) {
        // 存档损坏：忽略，按首次使用处理。
      }
    }
    _loaded = true;
    _ai.addListener(_onAiChanged);
    _academy.addListener(_onAcademyChanged);
    if (!_disposed) {
      notifyListeners();
    }
    _refreshForCurrentPage();
  }

  void _persist() {
    final JsonStore? store = _store;
    if (store == null) {
      return;
    }
    final String encoded = jsonEncode(<String, Object?>{
      'version': AyouFloatStyleLimits.currentStoreVersion,
      'muted': _muted,
      'floatScale': _floatScale,
      'floatOpacity': _floatOpacity,
      'floatPalette': _floatPaletteId,
      'floatHighlight': _floatHighlight,
      'floatLook': _floatLookId,
      'updatedAt': _clock().toIso8601String(),
      'messages': _messages.map((AyouChatMessage m) => m.toJson()).toList(),
    });
    unawaited(store.write(encoded).catchError((Object _) {}));
  }

  String _newMessageId() {
    _messageSeq += 1;
    return 'm${_clock().microsecondsSinceEpoch}_$_messageSeq';
  }

  // ---------------------------------------------------------------------------
  // Host / Navigator 接线
  // ---------------------------------------------------------------------------
  /// Host 告知：首次启动时 MaterialApp 的 home 是否是引导页。
  void configureHost({required bool onboardingHome, bool enabled = true}) {
    final bool changed =
        _onboardingHome != onboardingHome || _hostEnabled != enabled;
    _onboardingHome = onboardingHome;
    _hostEnabled = enabled;
    if (changed) {
      if (!overlayVisible) {
        _cancelTimers();
      } else {
        _refreshForCurrentPage();
      }
      _notifySoon();
    }
  }

  /// AppShell 挂载/卸载时由主框架上报；用于区分根路由 `/` 是主框架还是引导页。
  void setShellMounted(bool mounted) {
    if (_shellMounted == mounted) {
      return;
    }
    _shellMounted = mounted;
    if (!mounted) {
      _cancelTimers();
    } else {
      _refreshForCurrentPage();
    }
    _notifySoon();
  }

  /// 新手导览期间：先隐藏阿游，避免浮标穿过高亮遮罩；导览最后一步再用
  /// [revealAssistantForTour] 把它显示出来作为高亮对象。此模式不调度主动
  /// 提醒，也不改用户自己的静音/外观设置。
  void beginGuidedTour() {
    _guidedTourActive = true;
    _guidedTourReveal = false;
    _bubble = null;
    _expanded = false;
    _chatOpen = false;
    _cancelTimers();
    _notifyNow();
  }

  void revealAssistantForTour() {
    if (!_guidedTourActive) {
      return;
    }
    _guidedTourReveal = true;
    _notifyNow();
  }

  void endGuidedTour() {
    if (!_guidedTourActive) {
      return;
    }
    _guidedTourActive = false;
    _guidedTourReveal = false;
    _refreshForCurrentPage();
    _notifyNow();
  }

  /// 主框架底部/侧栏 tab 切换：只有首页标签才触发主页提醒。
  void setShellTab(int index) {
    if (_shellTab == index) {
      return;
    }
    _shellTab = index;
    if (index != 0 && _bubble != null && _bubble!.kind == AyouBubbleKind.home) {
      _bubble = null;
      _expanded = false;
    }
    if (index == 0) {
      _scheduleHomeIfNeeded();
    } else {
      _homeTimer?.cancel();
      _homeTimer = null;
    }
    _notifySoon();
  }

  // --- NavigatorObserver 入口 -------------------------------------------------
  void handleRoutePush(Route<dynamic> route) {
    _onRouteAdded(route);
    _syncActivePage();
    _notifySoon();
  }

  void handleRoutePop(Route<dynamic> route) {
    _onRouteRemoved(route, wasPop: true);
    _syncActivePage();
    _notifySoon();
  }

  void handleRouteRemove(Route<dynamic> route) {
    _onRouteRemoved(route, wasPop: false);
    _syncActivePage();
    _notifySoon();
  }

  void handleRouteReplace(
      {Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    bool modalChanged = false;
    if (oldRoute != null) {
      if (oldRoute is PopupRoute) {
        _modalRoutes.remove(oldRoute);
        modalChanged = true;
      } else if (oldRoute is PageRoute) {
        _pageRoutes.remove(oldRoute);
      }
    }
    if (newRoute != null) {
      if (newRoute is PopupRoute) {
        _modalRoutes.add(newRoute);
        modalChanged = true;
      } else if (newRoute is PageRoute) {
        _pageRoutes.add(newRoute);
      }
    }
    if (modalChanged) {
      _onModalCountChanged();
    }
    _syncActivePage();
    _notifySoon();
  }

  void _onRouteAdded(Route<dynamic> route) {
    if (route is PopupRoute) {
      final bool wasEmpty = _modalRoutes.isEmpty;
      if (!_modalRoutes.contains(route)) {
        _modalRoutes.add(route);
      }
      if (wasEmpty) {
        _onModalCountChanged();
      }
      return;
    }
    if (route is PageRoute && !_pageRoutes.contains(route)) {
      _pageRoutes.add(route);
    }
  }

  void _onRouteRemoved(Route<dynamic> route, {required bool wasPop}) {
    if (route is PopupRoute) {
      final bool hadAny = _modalRoutes.isNotEmpty;
      _modalRoutes.remove(route);
      if (hadAny && _modalRoutes.isEmpty) {
        _onModalCountChanged();
      }
      return;
    }
    if (route is PageRoute) {
      _pageRoutes.remove(route);
    }
  }

  void _onModalCountChanged() {
    if (_modalRoutes.isNotEmpty) {
      // 弹窗/底部面板盖上来：取消待发气泡，避免在遮罩上叠一层。
      _cancelTimers();
      _notifySoon();
    } else {
      _refreshForCurrentPage();
      _notifySoon();
    }
  }

  void _syncActivePage() {
    final Route<dynamic>? top = _pageRoutes.isEmpty ? null : _pageRoutes.last;
    if (identical(top, _activePageRoute)) {
      return;
    }
    _activePageRoute = top;
    _activateTopPage(top?.settings.name);
  }

  void _activateTopPage(String? name) {
    _topPageName = name;
    _visitId += 1;
    _homeTimer?.cancel();
    _homeTimer = null;
    _stayTimer?.cancel();
    _stayTimer = null;
    _questionPageId = null;
    _questionHint = null;
    _questionText = null;
    _pageHintId = null;
    _pageHint = null;
    _consecutiveWrong = 0;
    _wrongHintShown = false;
    if (_isQuestionName(name)) {
      _markStudyActive();
    }
    // 换页时收起上一页的气泡（不记为已读，回到同一页时仍可再次提示）。
    _bubble = null;
    _expanded = false;
    if (_modalRoutes.isNotEmpty) {
      return;
    }
    if (_onShell) {
      _scheduleHomeIfNeeded();
    } else if (_isQuestionName(name)) {
      _armStayTimer();
    }
  }

  void _cancelTimers() {
    _homeTimer?.cancel();
    _homeTimer = null;
    _stayTimer?.cancel();
    _stayTimer = null;
  }

  /// 第一次进入题目、上报题目或打开对话时记为学习开始。只记录本进程内
  /// 的连续学习，不落盘，也不会把单纯挂着首页的时间算成学习。
  void _markStudyActive() {
    _studyStartedAt ??= _clock();
  }

  Duration? _studyElapsedAt(DateTime now) {
    final DateTime? startedAt = _studyStartedAt;
    if (startedAt == null) {
      return null;
    }
    final Duration elapsed = now.difference(startedAt);
    return elapsed.isNegative ? Duration.zero : elapsed;
  }

  /// 答题后的短时表情反馈：答对开心、答错思考，4 秒后自动回到上下文姿势。
  void _recordAnswerMood({required bool correct}) {
    _markStudyActive();
    final DateTime now = _clock();
    if (correct) {
      _happyUntil = now.add(const Duration(seconds: 4));
      _thinkingUntil = null;
    } else {
      _thinkingUntil = now.add(const Duration(seconds: 4));
      _happyUntil = null;
    }
    _notifySoon();
  }

  void _refreshForCurrentPage() {
    if (_disposed ||
        _muted ||
        !overlayVisible ||
        _activePageRoute == null ||
        _guidedTourActive) {
      return;
    }
    if (_onShell) {
      _scheduleHomeIfNeeded();
    } else if (_questionPageId != null ||
        _pageHint != null ||
        _isQuestionName(_topPageName)) {
      _armStayTimer();
    }
  }

  // ---------------------------------------------------------------------------
  // 主动气泡：主页提醒、停留提示、答错提示
  // ---------------------------------------------------------------------------
  bool get _canShowProactive =>
      overlayVisible && !_muted && !_chatOpen && !_guidedTourActive;

  AyouBubbleDraft _homeDraft() {
    final List<AyouDailyItem> items = ayouDailyItems(_academy);
    final List<AyouDailyItem> pending =
        items.where((AyouDailyItem i) => !i.done).toList(growable: false);
    final int done = items.length - pending.length;
    final int due = _academy.dueReviewCount();
    final JourneyNode? node = _academy.recommendedNode;
    final JourneyStage? stage = _academy.nextStage;
    final String doneKeys = items
        .where((AyouDailyItem i) => i.done)
        .map((AyouDailyItem i) => i.key)
        .join(',');
    final String key =
        'home:${_academy.todayKey}:$doneKeys:due$due:${node?.id ?? '-'}:${stage?.id ?? '-'}';
    final String pendingZh =
        pending.map((AyouDailyItem i) => i.shortZh).join('、');
    final String pendingEn =
        pending.map((AyouDailyItem i) => i.shortEn).join(', ');
    final String pendingMs =
        pending.map((AyouDailyItem i) => i.shortMs).join(', ');

    String zh;
    String en;
    String ms;
    if (pending.isEmpty) {
      zh = '今天的 3 项打卡都完成啦！';
      en = 'All 3 check-ins for today are done!';
      ms = 'Ketiga-tiga daftar harian hari ini sudah selesai!';
      if (due > 0) {
        zh += ' 有 $due 道错题到点回炉，趁热清掉它们吧。';
        en += ' $due review item(s) are due — clear them while it is fresh.';
        ms +=
            ' $due soalan ulang kaji sudah tiba masanya — selesaikan sekarang.';
      } else {
        zh += ' 下一步可以挑一站文化桥或角色扮演，保持开口的手感。';
        en +=
            ' Next, try a Culture Bridge case or a role-play to keep speaking.';
        ms +=
            ' Seterusnya, cuba Jambatan Budaya atau main peranan untuk terus bertutur.';
      }
    } else {
      zh = '今天已完成 $done/${items.length} 项打卡，还剩：$pendingZh。';
      en =
          '$done/${items.length} check-ins done today. Still left: $pendingEn.';
      ms =
          '$done/${items.length} daftar selesai hari ini. Belum selesai: $pendingMs.';
      if (due > 0) {
        zh += ' 另有 $due 道错题到点回炉。';
        en += ' Also, $due review item(s) are due.';
        ms += ' Selain itu, $due soalan ulang kaji sudah tiba masanya.';
      }
      if (node != null && stage != null) {
        zh +=
            ' 下一步推荐「${node.title}」· ${stage.kind.label}「${stage.title}」，约 2 分钟。';
        final String enTitle = journeyNodeTitle(node, AppLanguage.en);
        final String msTitle = journeyNodeTitle(node, AppLanguage.ms);
        final String enStage =
            journeyStageKindLabel(stage.kind, AppLanguage.en);
        final String msStage =
            journeyStageKindLabel(stage.kind, AppLanguage.ms);
        en += ' Next: $enStage ($enTitle), about 2 minutes.';
        ms += ' Seterusnya: $msStage ($msTitle), kira-kira 2 minit.';
      } else {
        zh += ' 下一步去通关图挑一站吧。';
        en += ' Next, pick a stop on the journey map.';
        ms += ' Seterusnya, pilih satu perhentian di peta misi.';
      }
    }

    late final AyouAssistantBubbleAction action;
    late final L10nText actionLabel;
    if (pending.isNotEmpty && node != null && stage != null) {
      action = AyouAssistantBubbleAction.nextStage;
      actionLabel = ayouL10n('去练下一步', 'Start next step', 'Latih seterusnya');
    } else if (due > 0) {
      action = AyouAssistantBubbleAction.review;
      actionLabel = ayouL10n('去回炉', 'Review now', 'Ulang kaji sekarang');
    } else if (node != null && stage != null) {
      action = AyouAssistantBubbleAction.nextStage;
      actionLabel = ayouL10n('去练下一步', 'Start next step', 'Latih seterusnya');
    } else {
      action = AyouAssistantBubbleAction.academy;
      actionLabel = ayouL10n('打开通关图', 'Open journey', 'Buka peta misi');
    }

    return AyouBubbleDraft(
      kind: AyouBubbleKind.home,
      key: key,
      title: ayouL10n('今日任务提醒', 'Today’s plan', 'Peringatan tugasan hari ini'),
      message: ayouL10n(zh, en, ms),
      actionLabel: actionLabel,
      action: action,
    );
  }

  void _scheduleHomeIfNeeded() {
    if (_disposed || !_homeVisible || _homeTimer != null) {
      return;
    }
    if (_bubble != null && _bubble!.kind == AyouBubbleKind.home) {
      return;
    }
    final AyouBubbleDraft draft = _homeDraft();
    if (_shownKeys.contains(draft.key)) {
      return;
    }
    _homeTimer = Timer(homeBubbleDelay, () {
      _homeTimer = null;
      _maybeShowHomeBubble();
    });
  }

  void _maybeShowHomeBubble() {
    if (!_canShowProactive || !_homeVisible) {
      return;
    }
    if (_bubble != null && _expanded) {
      return;
    }
    final AyouBubbleDraft draft = _homeDraft();
    if (_shownKeys.contains(draft.key)) {
      return;
    }
    _showDraft(draft);
  }

  void _armStayTimer() {
    _stayTimer?.cancel();
    _stayTimer = null;
    if (_disposed ||
        _muted ||
        !overlayVisible ||
        _chatOpen ||
        _guidedTourActive) {
      return;
    }
    final bool hasContext = _questionPageId != null ||
        _pageHint != null ||
        _isQuestionName(_topPageName);
    if (!hasContext) {
      return;
    }
    final String pageKey =
        _questionPageId ?? _pageHintId ?? _topPageName ?? 'page';
    final String key = 'stay:$pageKey:$_visitId';
    if (_shownKeys.contains(key)) {
      return;
    }
    _stayTimer = Timer(stayHintDelay, () {
      _stayTimer = null;
      _maybeShowStayHint();
    });
  }

  void _maybeShowStayHint() {
    if (!_canShowProactive) {
      return;
    }
    final String pageKey =
        _questionPageId ?? _pageHintId ?? _topPageName ?? 'page';
    final String key = 'stay:$pageKey:$_visitId';
    if (_shownKeys.contains(key)) {
      return;
    }
    if (_bubble != null && _expanded) {
      return;
    }
    final L10nText hint =
        _questionHint ?? _pageHint ?? _stayHintForRoute(_topPageName);
    _showDraft(AyouBubbleDraft(
      kind: AyouBubbleKind.stay,
      key: key,
      title: ayouL10n(
        '卡住了？阿游给你一个提示',
        'Stuck? A hint from Ayou',
        'Terhenti? Petunjuk daripada Ayou',
      ),
      message: hint,
    ));
  }

  L10nText _stayHintForRoute(String? name) {
    final String n = name ?? '';
    if (n.startsWith('/practice/qa')) {
      return ayouL10n(
        '先别急着录音。看清题目里的角色和场景，再开口；说慢一点没关系，说清楚比说快更重要。',
        'Do not rush to record. Check the role and scene in the prompt, then speak; slower and clear beats fast.',
        'Jangan tergesa-gesa merakam. Lihat peranan dan situasi dalam soalan, kemudian bercakap; perlahan dan jelas lebih baik daripada cepat.',
      );
    }
    if (n.startsWith('/practice/guide')) {
      return ayouL10n(
        '讲解时先抓三个关键词：地点、数字、亮点。一句一句来，阿游在听。',
        'For a guide script, catch three kinds of keywords first: place, number, highlight. One sentence at a time — I am listening.',
        'Untuk skrip pemandu, tangkap tiga jenis kata kunci dahulu: tempat, nombor, tarikan. Satu ayat demi satu — saya mendengar.',
      );
    }
    if (n.startsWith('/practice/itinerary')) {
      return ayouL10n(
        '行程安排先定顺序再补细节：集合时间 → 交通 → 下一站。',
        'For an itinerary, set the order first, then details: meeting time → transport → next stop.',
        'Untuk itinerari, tetapkan urutan dahulu, kemudian butiran: waktu himpunan → pengangkutan → perhentian seterusnya.',
      );
    }
    if (n.startsWith('/academy/review')) {
      return ayouL10n(
        '回炉题别只记答案：先想这道题考的是哪个场景，再用自己的话说一遍。',
        'Do not just memorise the answer: think which scene the question tests, then say it in your own words.',
        'Jangan hanya hafal jawapan: fikir situasi apa yang diuji, kemudian ucapkan dengan ayat sendiri.',
      );
    }
    if (n.startsWith('/academy/roleplay')) {
      return ayouL10n(
        '先接住客人这句话的意思，再选回应。不确定时，选更礼貌、更具体的那一句。',
        'Catch what the guest means first, then choose the reply. When unsure, pick the more polite and specific one.',
        'Tangkap maksud tetamu dahulu, kemudian pilih jawapan. Jika tidak pasti, pilih yang lebih sopan dan khusus.',
      );
    }
    if (n.startsWith('/academy/culture')) {
      return ayouL10n(
        '文化桥先看场合和对象，再决定怎么说；拿不准时想想本地同事会怎么提醒你。',
        'For a Culture Bridge case, check the setting and the person first; when unsure, think how a local colleague would put it.',
        'Untuk kes Jambatan Budaya, lihat situasi dan orangnya dahulu; jika tidak pasti, fikir bagaimana rakan tempatan akan menyebutnya.',
      );
    }
    if (n.startsWith('/handover-task')) {
      return ayouL10n(
        '值班题先分清轻重缓急：客人安全与现场秩序优先，再处理记录或报销。',
        'For a duty task, sort by urgency first: guest safety and floor order come before paperwork or claims.',
        'Untuk tugas syif, utamakan keutamaan: keselamatan tetamu dan ketenteraman dahulu, kemudian rekod atau tuntutan.',
      );
    }
    if (n.startsWith('/oral')) {
      return ayouL10n(
        '开口前先看一眼要包含的要点，用短句把意思说全；停顿一下再补细节也可以。',
        'Before speaking, glance at the points you must include and cover them in short sentences; pause, then add detail.',
        'Sebelum bercakap, lihat perkara penting yang perlu disertakan dan tuturkan dalam ayat pendek; berhenti sekejap, kemudian tambah butiran.',
      );
    }
    return ayouL10n(
      '先听清题目里的关键词，再排除明显不合场景的选项。答错也没关系，错题会回到回炉站。',
      'Catch the key words first, then rule out options that clearly do not fit. A wrong answer is fine — it comes back to review.',
      'Tangkap kata kunci dahulu, kemudian buang pilihan yang jelas tidak sesuai. Jawapan salah tidak mengapa — ia kembali ke ulang kaji.',
    );
  }

  void _showDraft(AyouBubbleDraft draft) {
    _stayTimer?.cancel();
    _stayTimer = null;
    _homeTimer?.cancel();
    _homeTimer = null;
    _bubble = draft;
    _expanded = true;
    _shownKeys.add(draft.key);
    _notifyNow();
  }

  // ---------------------------------------------------------------------------
  // 页面事件上报（供 Home / 题目页调用）
  // ---------------------------------------------------------------------------
  /// 题目页进入时上报当前题目的上下文提示；同时开始计算停留时长。
  void reportQuestionContext({
    required String pageId,
    required L10nText hint,
    String? question,
  }) {
    _markStudyActive();
    _applyQuestionContext(pageId: pageId, hint: hint, question: question);
    _armStayTimer();
    _notifySoon();
  }

  /// 更新“当前正在做的题”。同一路由内换到下一题时保留连续答错计数（让
  /// “连续错 2 次”跨题仍成立），但重置该题自己的主动提示去重标记；当前
  /// 题目的文本与提示始终以最后一次真实交互的题为准。
  void _applyQuestionContext({
    required String pageId,
    required L10nText hint,
    String? question,
  }) {
    final bool changed = _questionPageId != pageId;
    if (changed) {
      _questionPageId = pageId;
      _questionText = null;
      _wrongHintShown = false;
    }
    _questionHint = hint;
    if (question != null && question.trim().isNotEmpty) {
      _questionText = question.trim();
    }
  }

  /// 任意页面（如交班台）上报自己的现场提示；用户点开阿游时优先显示它。
  void reportPageHint({
    required String pageId,
    required L10nText hint,
  }) {
    final bool changed = _pageHintId != pageId ||
        _pageHint == null ||
        _pageHint!.zh != hint.zh ||
        _pageHint!.en != hint.en ||
        _pageHint!.ms != hint.ms;
    if (!changed) {
      return;
    }
    _pageHintId = pageId;
    _pageHint = hint;
    if (_questionPageId == null) {
      _armStayTimer();
    }
  }

  /// 题目页上报一次作答结果。连续答错达到阈值时弹一次上下文提示；
  /// 同一页面访问内只提示一次，答对即清零，关闭/静默后不再重复。
  void reportAnswer({
    required bool correct,
    String? hint,
    String? pageId,
    String? question,
    L10nText? contextHint,
  }) {
    _recordAnswerMood(correct: correct);
    if (pageId != null && contextHint != null) {
      _applyQuestionContext(
        pageId: pageId,
        hint: contextHint,
        question: question,
      );
    }
    if (!correct && hint != null && hint.trim().isNotEmpty) {
      // 答错后的下一次提示、点开阿游看到的题目提示，都以这道题刚给出的
      // 反馈为准，而不是还停留在上一个题卡或页面级提示。
      final String feedback = hint.trim();
      _questionHint = ayouL10n(feedback, feedback, feedback);
    }
    if (correct) {
      _consecutiveWrong = 0;
      if (_bubble != null && _bubble!.kind == AyouBubbleKind.wrong) {
        _bubble = null;
        _expanded = false;
        _armStayTimer();
        _notifyNow();
      } else {
        _armStayTimer();
      }
      return;
    }
    _consecutiveWrong += 1;
    if (_wrongHintShown) {
      _armStayTimer();
      return;
    }
    if (_consecutiveWrong < wrongHintThreshold) {
      _armStayTimer();
      return;
    }
    if (!_canShowProactive) {
      return;
    }
    final String questionKey = _questionPageId ?? _topPageName ?? 'question';
    final String key = 'wrong:$questionKey:$_visitId';
    if (_shownKeys.contains(key)) {
      _wrongHintShown = true;
      return;
    }
    final L10nText message;
    if (hint != null && hint.trim().isNotEmpty) {
      message = ayouL10n(hint.trim(), hint.trim(), hint.trim());
    } else {
      message = _questionHint ??
          _pageHint ??
          ayouL10n(
            '这题连着答错两次啦。先别急着再选：把题干里的场景词圈出来，再排除不合场景的选项。',
            'Two misses in a row. Pause before trying again: pick out the scene words and rule out what does not fit.',
            'Dua kali tersilap berturut-turut. Berhenti sekejap: kenal pasti kata situasi dan buang pilihan yang tidak sesuai.',
          );
    }
    _wrongHintShown = true;
    _showDraft(AyouBubbleDraft(
      kind: AyouBubbleKind.wrong,
      key: key,
      title: ayouL10n(
        '别急，阿游给你一个提示',
        'Take it easy — a hint from Ayou',
        'Jangan risau — petunjuk daripada Ayou',
      ),
      message: message,
    ));
  }

  // ---------------------------------------------------------------------------
  // 气泡展开/收起/关闭/静默
  // ---------------------------------------------------------------------------
  AyouBubbleDraft _manualDraft([AppLanguage? language]) {
    if (_questionHint != null) {
      return AyouBubbleDraft(
        kind: AyouBubbleKind.pageHint,
        key: 'manual:question:${_questionPageId ?? _topPageName}',
        title: ayouL10n(
          '阿游的小提示',
          'A little tip from Ayou',
          'Sedikit petunjuk daripada Ayou',
        ),
        message: _questionHint!,
      );
    }
    if (_pageHint != null) {
      return AyouBubbleDraft(
        kind: AyouBubbleKind.pageHint,
        key: 'manual:page:${_pageHintId ?? _topPageName}',
        title: ayouL10n(
          '阿游的现场提示',
          'Ayou’s tip for this page',
          'Petunjuk Ayou di halaman ini',
        ),
        message: _pageHint!,
      );
    }
    final AppLanguage lang = language ?? _lastLanguage;
    final DateTime now = _clock();
    final AyouTimeReminderKind kind = ayouTimeReminderKindAt(
      now,
      studyElapsed: _studyElapsedAt(now),
      longStudyAfter: longStudyAfter,
    );
    final String? injected = characterReminderProvider?.call(kind, lang);
    final String reminder = ayouTimeReminderText(
      kind,
      lang,
      override: injected,
    );
    final String title = switch (lang) {
      AppLanguage.zh => '阿游的时间提醒',
      AppLanguage.en => 'A time note from Ayou',
      AppLanguage.ms => 'Pesanan masa daripada Ayou',
    };
    final String chatLabel = switch (lang) {
      AppLanguage.zh => '打开对话',
      AppLanguage.en => 'Open chat',
      AppLanguage.ms => 'Buka sembang',
    };
    return AyouBubbleDraft(
      kind: AyouBubbleKind.greeting,
      key: 'manual:greeting:${kind.name}',
      title: L10nText(zh: title, en: title, ms: title),
      message: L10nText(zh: reminder, en: reminder, ms: reminder),
      actionLabel: L10nText(zh: chatLabel, en: chatLabel, ms: chatLabel),
      action: AyouAssistantBubbleAction.chat,
    );
  }

  /// 点击阿游浮标：展开/收起气泡。
  void toggleExpanded({AppLanguage? language}) {
    if (_chatOpen) {
      return;
    }
    if (_expanded) {
      _expanded = false;
      _notifyNow();
      return;
    }
    if (_bubble == null) {
      _bubble = _manualDraft(language);
    }
    _expanded = true;
    _notifyNow();
  }

  /// 关闭当前气泡；同一触发不会再次主动弹出。
  void dismissBubble() {
    if (_bubble == null && !_expanded) {
      return;
    }
    _bubble = null;
    _expanded = false;
    _notifyNow();
    _refreshForCurrentPage();
  }

  /// 静默/恢复主动提醒。静默只影响主动气泡，不影响用户主动点开对话。
  void setMuted(bool value) {
    if (_muted == value) {
      return;
    }
    _muted = value;
    if (value) {
      _cancelTimers();
      _bubble = null;
      _expanded = false;
    }
    _persist();
    _notifyNow();
    if (!value) {
      _refreshForCurrentPage();
    }
  }

  void toggleMuted() => setMuted(!_muted);

  static double _normalizeFloatValue(
    Object? value, {
    required double fallback,
    required double min,
    required double max,
  }) {
    if (value is! num || !value.isFinite) {
      return fallback;
    }
    final double rounded = (value.toDouble() * 100).round() / 100;
    return rounded.clamp(min, max).toDouble();
  }

  /// 更新浮窗相对大小（0.85–1.25 倍，默认 1.00；100% 基准已整体放大 20%）；
  /// 设置后立即作用于悬浮头像与气泡。
  void setFloatScale(double value) {
    final double next = _normalizeFloatValue(
      value,
      fallback: _floatScale,
      min: AyouFloatStyleLimits.minScale,
      max: AyouFloatStyleLimits.maxScale,
    );
    if ((next - _floatScale).abs() < 0.0001) {
      return;
    }
    _floatScale = next;
    _persist();
    _notifyNow();
  }

  /// 更新浮窗透明度（0.55–1.0）；不降低提问面板文字的可读性。
  void setFloatOpacity(double value) {
    final double next = _normalizeFloatValue(
      value,
      fallback: _floatOpacity,
      min: AyouFloatStyleLimits.minOpacity,
      max: AyouFloatStyleLimits.maxOpacity,
    );
    if ((next - _floatOpacity).abs() < 0.0001) {
      return;
    }
    _floatOpacity = next;
    _persist();
    _notifyNow();
  }

  /// 切换浮窗强调色；未知 id 忽略，不写入偏好。
  void setFloatPalette(String id) {
    if (!ayouFloatPalettes.any((AyouFloatPalette p) => p.id == id) ||
        id == _floatPaletteId) {
      return;
    }
    _floatPaletteId = id;
    _persist();
    _notifyNow();
  }

  /// 是否显示强调色光环与高亮徽标。默认关闭，关闭后仍保留强调色描边、
  /// 中性外轮廓与名称牌；用户可随时主动开启。
  void setFloatHighlight(bool value) {
    if (_floatHighlight == value) {
      return;
    }
    _floatHighlight = value;
    _persist();
    _notifyNow();
  }

  /// 切换阿游的人形造型（海岛 / 蜡染 / 茶室 / 雨林）。未知 id 忽略。
  void setFloatLook(String id) {
    final AyouCharacterLookInfo info = ayouCharacterLookById(id);
    if (info.id != id || info.id == _floatLookId) {
      return;
    }
    _floatLookId = info.id;
    _persist();
    _notifyNow();
  }

  /// 恢复浮窗外观默认值（大小 / 透明度 / 配色 / 高亮 / 造型）。
  void resetFloatAppearance() {
    if (_floatScale == AyouFloatStyleLimits.defaultScale &&
        _floatOpacity == AyouFloatStyleLimits.defaultOpacity &&
        _floatPaletteId == defaultAyouFloatPaletteId &&
        _floatHighlight == AyouFloatStyleLimits.defaultHighlight &&
        _floatLookId == defaultAyouCharacterLookId) {
      return;
    }
    _floatScale = AyouFloatStyleLimits.defaultScale;
    _floatOpacity = AyouFloatStyleLimits.defaultOpacity;
    _floatPaletteId = defaultAyouFloatPaletteId;
    _floatHighlight = AyouFloatStyleLimits.defaultHighlight;
    _floatLookId = defaultAyouCharacterLookId;
    _persist();
    _notifyNow();
  }

  // ---------------------------------------------------------------------------
  // 聊天
  // ---------------------------------------------------------------------------
  void openChat() {
    if (_chatOpen) {
      return;
    }
    _markStudyActive();
    _chatOpen = true;
    _expanded = false;
    _error = false;
    _stayTimer?.cancel();
    _stayTimer = null;
    _homeTimer?.cancel();
    _homeTimer = null;
    _notifyNow();
  }

  void closeChat() {
    if (!_chatOpen) {
      return;
    }
    _chatOpen = false;
    _notifyNow();
    _refreshForCurrentPage();
  }

  void toggleChat() {
    if (_chatOpen) {
      closeChat();
    } else {
      openChat();
    }
  }

  AyouStudySnapshot _snapshot(AppLanguage language) {
    final List<AyouDailyItem> items = ayouDailyItems(_academy);
    final JourneyNode? node = _academy.recommendedNode;
    final JourneyStage? stage = _academy.nextStage;
    return AyouStudySnapshot(
      doneTaskKeys: items
          .where((AyouDailyItem i) => i.done)
          .map((AyouDailyItem i) => i.key)
          .toSet(),
      dueReviews: _academy.dueReviewCount(),
      streakDays: _academy.streakDays,
      totalStars: _academy.totalStars,
      nextNodeTitle: node == null ? null : journeyNodeTitle(node, language),
      nextStageTitle:
          stage == null ? null : journeyStageKindLabel(stage.kind, language),
      nextStageKind:
          stage == null ? null : journeyStageKindLabel(stage.kind, language),
      weakestNodeTitle: _academy.weakestNode == null
          ? null
          : journeyNodeTitle(_academy.weakestNode!, language),
      pageTitle: _questionPageId ?? _pageHintId ?? _topPageName,
      pageHint: _questionHint?.of(language) ?? _pageHint?.of(language),
      currentQuestion: _questionText,
      dueMistakePrompts: _academy
          .dueReviews()
          .take(3)
          .map((ReviewItem item) => item.prompt)
          .toList(growable: false),
    );
  }

  /// 发送一条消息；空文本或发送中会被忽略。
  Future<void> send(String raw, {AppLanguage? language}) async {
    final String text = raw.trim();
    if (text.isEmpty || _sending) {
      return;
    }
    _markStudyActive();
    final AppLanguage lang = language ?? _lastLanguage;
    _lastLanguage = lang;
    _messages.add(AyouChatMessage(
      id: _newMessageId(),
      role: AyouChatRole.user,
      text: text,
    ));
    if (_messages.length > _maxMessages) {
      _messages.removeRange(0, _messages.length - _maxMessages);
    }
    _lastUserIndex = _messages.length - 1;
    final AyouQuickPlay? play = ayouQuickPlayForLabel(text, lang);
    if (play != null) {
      _scriptedPlay = null;
      final AyouQuickPlaySession? session = AyouQuickPlaySession.start(
        play.id,
        seed: _scriptedSeed,
        language: lang,
      );
      if (session != null) {
        _scriptedSeed += 1;
        final AyouQuickPlayTurn turn = session.begin();
        if (!turn.complete) {
          _scriptedPlay = session;
        }
        _appendLocalPracticeReply(turn.text, lang);
        return;
      }
      if (_ai.status.state != AyouAiModelState.ready) {
        // 不要把单轮按钮也变成“模型不可用提示”：直接给可用的内置示范。
        final String fallback = ayouRuleReply(AyouAiRequest(
          message: text,
          history: const <AyouAiTurn>[],
          language: lang,
          snapshot: _snapshot(lang),
          quickPlayId: play.id,
        ));
        _appendLocalPracticeReply(fallback, lang);
        return;
      }
      await _requestReply(text, lang, quickPlayId: play.id);
      return;
    }
    final AyouQuickPlaySession? scripted = _scriptedPlay;
    if (scripted != null) {
      final AyouQuickPlayTurn turn = scripted.reply(text);
      if (turn.complete) {
        _scriptedPlay = null;
      }
      _appendLocalPracticeReply(turn.text, lang);
      return;
    }
    await _requestReply(text, lang);
  }

  void _appendLocalPracticeReply(String text, AppLanguage lang) {
    _messages.add(AyouChatMessage(
      id: _newMessageId(),
      role: AyouChatRole.assistant,
      text: text,
      isPractice: true,
    ));
    if (_messages.length > _maxMessages) {
      _messages.removeRange(0, _messages.length - _maxMessages);
    }
    _suggestions = List<String>.unmodifiable(ayouDefaultSuggestions(lang));
    _sending = false;
    _error = false;
    _lastFailedText = null;
    _lastFailedQuickPlayId = null;
    _persist();
    _notifyNow();
  }

  /// 出错后重试上一条问题（不重复添加用户消息）。
  Future<void> retryLast() async {
    final String? text = _lastFailedText;
    if (text == null || _sending) {
      return;
    }
    await _requestReply(
      text,
      _lastLanguage,
      quickPlayId: _lastFailedQuickPlayId,
    );
  }

  Future<void> _requestReply(
    String text,
    AppLanguage lang, {
    String? quickPlayId,
  }) async {
    final int epoch = _epoch;
    final int historyEnd = _lastUserIndex < 0
        ? _messages.length
        : _lastUserIndex.clamp(0, _messages.length);
    final List<AyouAiTurn> history = _messages
        .take(historyEnd)
        .toList(growable: false)
        .reversed
        .take(_maxHistoryForAi)
        .toList(growable: false)
        .reversed
        .map((AyouChatMessage m) => AyouAiTurn(
              fromUser: m.role == AyouChatRole.user,
              // 历史只保存学员真正说的短标签 / 回答；玩法要求放在 system 中，
              // 不把长指令当成用户原话来污染小模型的对话历史。
              text: m.text,
            ))
        .toList(growable: false);
    _sending = true;
    _error = false;
    _lastFailedText = text;
    _lastFailedQuickPlayId = quickPlayId;
    _lastLanguage = lang;
    _notifyNow();
    _persist();
    try {
      final AyouAiReply reply = await _ai.reply(AyouAiRequest(
        message: text,
        history: history,
        language: lang,
        snapshot: _snapshot(lang),
        quickPlayId: quickPlayId,
      ));
      if (_disposed || epoch != _epoch) {
        return;
      }
      final bool practiceFallback = quickPlayId != null && !reply.fromModel;
      final String replyText = practiceFallback
          ? ayouRuleReply(AyouAiRequest(
              message: text,
              history: const <AyouAiTurn>[],
              language: lang,
              snapshot: _snapshot(lang),
              quickPlayId: quickPlayId,
            ))
          : reply.text;
      _messages.add(AyouChatMessage(
        id: _newMessageId(),
        role: AyouChatRole.assistant,
        text: replyText,
        fromModel: practiceFallback ? false : reply.fromModel,
        isPractice: practiceFallback,
      ));
      if (_messages.length > _maxMessages) {
        _messages.removeRange(0, _messages.length - _maxMessages);
      }
      _suggestions = reply.suggestions.isNotEmpty
          ? List<String>.unmodifiable(reply.suggestions)
          : ayouDefaultSuggestions(lang);
      _sending = false;
      _error = false;
      _lastFailedText = null;
      _lastFailedQuickPlayId = null;
      _persist();
      _notifyNow();
    } catch (_) {
      if (_disposed || epoch != _epoch) {
        return;
      }
      _sending = false;
      _error = true;
      if (quickPlayId != null) {
        final String fallback = ayouRuleReply(AyouAiRequest(
          message: text,
          history: const <AyouAiTurn>[],
          language: lang,
          snapshot: _snapshot(lang),
          quickPlayId: quickPlayId,
        ));
        _appendLocalPracticeReply(fallback, lang);
        return;
      }
      _notifyNow();
    }
  }

  /// 清空聊天历史与错误状态；会丢弃仍在途的回复。
  void clearChat() {
    _epoch += 1;
    _messages.clear();
    _suggestions = <String>[];
    _sending = false;
    _error = false;
    _lastFailedText = null;
    _lastFailedQuickPlayId = null;
    _scriptedPlay = null;
    _lastUserIndex = -1;
    _persist();
    _notifyNow();
  }

  /// 尝试调用 AI 服务的模型下载入口；返回 false 时由 Host 回退到设置页。
  Future<bool> triggerModelDownload() async {
    try {
      return await _ai.downloadModel();
    } catch (_) {
      return false;
    }
  }

  /// 模型加载失败后的重试：面板上的「重试模型」按钮调用这里。
  Future<void> retryModelLoad() async {
    try {
      await _ai.retryLoad();
    } catch (_) {
      // 失败原因由服务通过 status 上报，界面会如实显示。
    }
  }

  // ---------------------------------------------------------------------------
  // 给视图的本地化状态
  // ---------------------------------------------------------------------------
  /// 当前应绘制的阿游人形角色：造型、动作、时间提醒与时段。
  ///
  /// [now] 仅用于测试或画册导出；正式运行时取注入的时钟。
  AyouCharacterState characterState(
    AppLanguage language, {
    DateTime? now,
  }) {
    final DateTime at = now ?? _clock();
    final AyouChatMessage? last = _messages.isEmpty ? null : _messages.last;
    final AyouCharacterSignals signals = AyouCharacterSignals(
      guidedTourReveal: _guidedTourActive && _guidedTourReveal,
      chatOpen: _chatOpen,
      sending: _sending,
      chatError: _error && !_sending,
      hasMessages: _messages.isNotEmpty,
      lastMessageFromAssistant:
          last != null && last.role == AyouChatRole.assistant && !last.isError,
      inQuestion: _questionPageId != null || _isQuestionName(_topPageName),
      recentlyCorrect: _happyUntil != null && at.isBefore(_happyUntil!),
      recentlyWrong: _thinkingUntil != null && at.isBefore(_thinkingUntil!),
      bubbleKind: _expanded ? _bubble?.kind : null,
      studyElapsed: _studyElapsedAt(at),
    );
    return resolveAyouCharacterState(
      signals: signals,
      now: at,
      language: language,
      lookId: _floatLookId,
      reminderProvider: characterReminderProvider,
      longStudyAfter: longStudyAfter,
    );
  }

  AyouAssistantUiState uiState(AppLanguage language) {
    final AyouAiStatus status = _ai.status;
    final String statusText = switch (status.state) {
      AyouAiModelState.ready => switch (language) {
          AppLanguage.zh => '本机 AI 模型已就绪',
          AppLanguage.en => 'On-device AI model ready',
          AppLanguage.ms => 'Model AI pada peranti sedia',
        },
      AyouAiModelState.notDownloaded => switch (language) {
          AppLanguage.zh => '本机 AI 模型未下载 · 当前用规则提示',
          AppLanguage.en =>
            'On-device AI model not downloaded · rule hints for now',
          AppLanguage.ms =>
            'Model AI pada peranti belum dimuat turun · petunjuk peraturan buat masa ini',
        },
      AyouAiModelState.loading => switch (language) {
          AppLanguage.zh => '本机 AI 模型加载中… · 当前用规则提示',
          AppLanguage.en => 'Loading on-device AI model… · rule hints for now',
          AppLanguage.ms =>
            'Memuatkan model AI pada peranti… · petunjuk peraturan buat masa ini',
        },
      AyouAiModelState.error => switch (language) {
          AppLanguage.zh => '本机 AI 模型加载失败 · 当前用规则提示',
          AppLanguage.en =>
            'On-device AI model failed to load · rule hints for now',
          AppLanguage.ms =>
            'Model AI pada peranti gagal dimuatkan · petunjuk peraturan buat masa ini',
        },
    };

    final String? errorText = _error
        ? switch (language) {
            AppLanguage.zh => '阿游刚才没接上话，请检查模型状态后再试一次。',
            AppLanguage.en =>
              'Ayou could not reply just now. Check the model status and try again.',
            AppLanguage.ms =>
              'Ayou tidak dapat membalas sebentar tadi. Semak status model dan cuba lagi.',
          }
        : null;

    final List<String> suggestions = _suggestions.isNotEmpty
        ? _suggestions
        : ayouDefaultSuggestions(language);
    final String? detail = status.detail?.trim();
    return AyouAssistantUiState(
      modelState: status.state,
      modelStatusText: statusText,
      modelDetail: detail == null || detail.isEmpty ? null : detail,
      modelProgress: status.progress,
      showDownloadEntry: status.state != AyouAiModelState.ready,
      modelDownloading: status.state == AyouAiModelState.loading,
      messages: List<AyouChatMessage>.unmodifiable(_messages),
      suggestions: List<String>.unmodifiable(suggestions),
      isSending: _sending,
      errorText: errorText,
      muted: _muted,
      character: characterState(language),
    );
  }

  /// 当前展开时展示的气泡（收起或没有气泡时为 null）。
  AyouBubbleData? bubbleData(AppLanguage language) {
    if (!_expanded || _bubble == null) {
      return null;
    }
    return _bubble!.localize(language).copyWith(muted: _muted);
  }

  /// 当前展开发送的主按钮动作类型（未展开时为 none）。
  AyouAssistantBubbleAction get activeBubbleAction =>
      _expanded && _bubble != null
          ? _bubble!.action
          : AyouAssistantBubbleAction.none;
}

/// 把 [AyouAssistantController] 接到 Navigator 上：页面栈与弹窗层的变化
/// 会驱动主动气泡的时机与浮层的避让。
class AyouNavigatorObserver extends NavigatorObserver {
  AyouNavigatorObserver(this.controller);

  final AyouAssistantController controller;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    controller.handleRoutePush(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    controller.handleRoutePop(route);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    controller.handleRouteRemove(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    controller.handleRouteReplace(newRoute: newRoute, oldRoute: oldRoute);
  }
}
