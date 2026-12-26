import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../design/tokens.dart';
import 'ayou_assistant_controller.dart';
import 'ayou_assistant_models.dart';
import 'ayou_assistant_panel_view.dart';
import 'ayou_bubble_view.dart';
import 'ayou_character_models.dart';
import 'ayou_float_badge.dart';
import '../guide/guided_tour_host.dart';
import '../guide/tour_targets.dart';

/// 全局阿游浮层：挂在 `MaterialApp.builder` 里，位于 Navigator/Overlay 之上，
/// 因此主框架和所有 push 路由（含详情、练习、弹窗背后的页面）都能看到它。
///
/// 交互：
///   - 鼠标/触屏/触控板按住拖动；松手把归一化位置写回学院存档
///     （`mascotDx/mascotDy`），换屏/旋转后按安全边界重新夹取；
///   - 轻点/回车/空格展开或收起气泡；方向键微调位置；`C` 打开对话；
///   - 屏幕阅读器可读：Semantics 提供角色、状态与操作提示；
///   - 有弹窗/底部面板/引导页时整个浮层隐藏避让，绝不让角色压住关键按钮；
///   - 对话面板打开时在页面之上加一层可点击关闭的半透明遮罩，输入框随键盘上移。
class AyouGlobalAssistant extends StatefulWidget {
  const AyouGlobalAssistant({
    super.key,
    required this.controller,
    required this.navigatorKey,
    required this.onboardingHome,
    required this.child,
  });

  final AyouAssistantController controller;
  final GlobalKey<NavigatorState> navigatorKey;

  /// 首次启动时 MaterialApp 的 home 是否是引导页（引导页上不显示阿游）。
  final bool onboardingHome;
  final Widget child;

  @override
  State<AyouGlobalAssistant> createState() => _AyouGlobalAssistantState();
}

class _AyouGlobalAssistantState extends State<AyouGlobalAssistant> {
  static const double _dockWidth = AyouFloatStyleLimits.baseWidth;
  static const double _dockHeight = AyouFloatStyleLimits.baseHeight;
  static const double _edge = 8;

  final FocusNode _dockFocus = FocusNode(debugLabel: 'ayou-dock');
  bool _focused = false;
  bool _dragging = false;

  /// 拖动/键盘微调后的本地归一化位置（null 表示跟随存档）。
  double? _localFx;
  double? _localFy;

  // 最近一次布局计算出的行程范围与位置，供键盘微调与无障碍动作使用。
  double _minLeft = _edge;
  double _maxLeft = _edge;
  double _minTop = _edge;
  double _maxTop = _edge;
  double _rangeX = 0;
  double _rangeY = 0;
  double _currentFx = 1;
  double _currentFy = 1;
  late final OverlayEntry _overlayEntry;
  bool _entryRebuildScheduled = false;
  final GlobalKey<OverlayState> _outerOverlayKey = GlobalKey<OverlayState>();
  OverlayState? _registeredGuidedTourOverlay;
  Timer? _characterClock;
  String _lastCharacterSignature = '';

  @override
  void initState() {
    super.initState();
    _dockFocus.addListener(_onDockFocusChanged);
    widget.controller.configureHost(onboardingHome: widget.onboardingHome);
    // 额外套一层 Overlay：MaterialApp.builder 位于 Navigator/Overlay 之上，
    // 气泡/面板里的 Tooltip 需要一个 Overlay 祖先才能工作。
    _overlayEntry = OverlayEntry(
      builder: (BuildContext overlayContext) => _buildLayer(overlayContext),
    );
    _registerGuidedTourHostWhenReady();
    _startCharacterClock();
  }

  /// 每秒用注入时钟核对一次角色状态：只有跨过时段、久学门槛或答题表情
  /// 的 4 秒窗口真正到期时才重建浮层，不做无意义的高频重绘。
  void _startCharacterClock() {
    _characterClock?.cancel();
    _characterClock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !widget.controller.overlayVisible) {
        return;
      }
      final AyouCharacterState next =
          widget.controller.characterState(context.language);
      final String signature = _characterSignature(next);
      if (signature != _lastCharacterSignature) {
        _lastCharacterSignature = signature;
        _overlayEntry.markNeedsBuild();
      }
    });
  }

  String _characterSignature(AyouCharacterState state) {
    return '${state.pose.name}|${state.look.name}|${state.period.name}|'
        '${state.reminderKind.name}|${state.reminderText}|'
        '${state.longStudy}|${state.language.name}';
  }

  /// 首帧后把最外层 Overlay 交给导览宿主；它覆盖整个应用（含桌面侧栏）。
  void _registerGuidedTourHostWhenReady() {
    if (_registeredGuidedTourOverlay != null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _registeredGuidedTourOverlay != null) {
        return;
      }
      final OverlayState? overlay = _outerOverlayKey.currentState;
      if (overlay != null) {
        _registeredGuidedTourOverlay = overlay;
        GuidedTourOverlayHost.attach(overlay);
      }
    });
  }

  @override
  void didUpdateWidget(covariant AyouGlobalAssistant oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.configureHost(
        onboardingHome: false,
        enabled: false,
      );
      widget.controller.configureHost(onboardingHome: widget.onboardingHome);
      _localFx = null;
      _localFy = null;
    } else if (oldWidget.onboardingHome != widget.onboardingHome) {
      widget.controller.configureHost(onboardingHome: widget.onboardingHome);
    }
  }

  @override
  void dispose() {
    final OverlayState? tourHost = _registeredGuidedTourOverlay;
    if (tourHost != null) {
      GuidedTourOverlayHost.detach(tourHost);
    }
    _characterClock?.cancel();
    _characterClock = null;
    _dockFocus.removeListener(_onDockFocusChanged);
    _dockFocus.dispose();
    super.dispose();
  }

  void _onDockFocusChanged() {
    if (!mounted) {
      return;
    }
    final bool focused = _dockFocus.hasFocus;
    if (_focused != focused) {
      setState(() => _focused = focused);
    }
  }

  double get _fx {
    final double? local = _localFx;
    if (local != null) {
      return local.clamp(0.0, 1.0).toDouble();
    }
    // 没有拖动记录时由布局按「左下角小字上方」计算默认像素位置；这里只
    // 在真正保存过拖动位置时读取学院存档。
    return (context.academy.mascotDx ?? 0.0).clamp(0.0, 1.0).toDouble();
  }

  double get _fy {
    final double? local = _localFy;
    if (local != null) {
      return local.clamp(0.0, 1.0).toDouble();
    }
    return (context.academy.mascotDy ?? 1.0).clamp(0.0, 1.0).toDouble();
  }

  void _setPositionFraction(double fx, double fy, {bool persist = true}) {
    final double nx = fx.clamp(0.0, 1.0).toDouble();
    final double ny = fy.clamp(0.0, 1.0).toDouble();
    setState(() {
      _localFx = nx;
      _localFy = ny;
    });
    if (persist) {
      context.academy.saveMascotPosition(nx, ny);
    }
  }

  void _moveByPixels(double dx, double dy) {
    final double baseFx = _localFx ?? _currentFx;
    final double baseFy = _localFy ?? _currentFy;
    final double nx = _rangeX <= 0 ? baseFx : baseFx + dx / _rangeX;
    final double ny = _rangeY <= 0 ? baseFy : baseFy + dy / _rangeY;
    _setPositionFraction(nx, ny);
  }

  KeyEventResult _onDockKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final LogicalKeyboardKey key = event.logicalKey;
    final bool isDockActionKey = key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.keyC ||
        key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown;
    if (!isDockActionKey) {
      // Ctrl / Alt / Shift / Meta 等修饰键、系统快捷键不是“键盘导航到浮标”：
      // 不能因此清掉指针来源标记或画出焦点环，否则按住 Ctrl / Alt 就会在
      // Windows 深色主题下闪出白色圆环。
      return KeyEventResult.ignored;
    }
    final AyouAssistantController c = widget.controller;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      c.toggleExpanded(language: context.language);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyC) {
      c.toggleChat();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      if (c.chatOpen) {
        c.closeChat();
        return KeyEventResult.handled;
      }
      if (c.expanded) {
        c.toggleExpanded();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    const double step = 20;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _moveByPixels(-step, 0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      _moveByPixels(step, 0);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _moveByPixels(0, -step);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _moveByPixels(0, step);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _onPanStart(DragStartDetails details) {
    setState(() {
      _dragging = true;
      _localFx = _localFx ?? _currentFx;
      _localFy = _localFy ?? _currentFy;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final double baseFx = _localFx ?? _currentFx;
    final double baseFy = _localFy ?? _currentFy;
    final double nx =
        _rangeX <= 0 ? baseFx : baseFx + details.delta.dx / _rangeX;
    final double ny =
        _rangeY <= 0 ? baseFy : baseFy + details.delta.dy / _rangeY;
    _setPositionFraction(nx, ny, persist: false);
  }

  void _onPanEnd(DragEndDetails details) {
    final double fx = _localFx ?? _currentFx;
    final double fy = _localFy ?? _currentFy;
    setState(() => _dragging = false);
    context.academy.saveMascotPosition(fx, fy);
    unawaited(HapticFeedback.selectionClick());
  }

  void _onPanCancel() {
    setState(() => _dragging = false);
    context.academy
        .saveMascotPosition(_localFx ?? _currentFx, _localFy ?? _currentFy);
  }

  void _openBubbleAction() {
    final AyouAssistantController c = widget.controller;
    final AyouAssistantBubbleAction action = c.activeBubbleAction;
    final NavigatorState? nav = widget.navigatorKey.currentState;
    c.dismissBubble();
    switch (action) {
      case AyouAssistantBubbleAction.none:
        return;
      case AyouAssistantBubbleAction.chat:
        c.openChat();
      case AyouAssistantBubbleAction.nextStage:
        final node = context.academy.recommendedNode;
        final stage = context.academy.nextStage;
        if (nav != null) {
          if (node != null && stage != null) {
            unawaited(nav.push(Routes.stageRoute(node, stage)));
          } else {
            unawaited(nav.push(Routes.academyRoute()));
          }
        }
      case AyouAssistantBubbleAction.review:
        if (nav != null) {
          unawaited(nav.push(Routes.reviewRoute()));
        }
      case AyouAssistantBubbleAction.academy:
        if (nav != null) {
          unawaited(nav.push(Routes.academyRoute()));
        }
    }
  }

  Future<void> _onModelDownload() async {
    final bool handled = await widget.controller.triggerModelDownload();
    if (!handled && mounted) {
      widget.controller.closeChat();
      final NavigatorState? nav = widget.navigatorKey.currentState;
      if (nav != null) {
        unawaited(nav.push(Routes.settingsRoute()));
      }
    }
  }

  String _dockLabel(BuildContext context, AyouAssistantController c) {
    final bool zh = context.language == AppLanguage.zh;
    final bool en = context.language == AppLanguage.en;
    final String label;
    if (c.muted) {
      label = zh
          ? '阿游助手（已静默主动提醒，点按展开）'
          : en
              ? 'Ayou assistant (proactive hints muted, tap to expand)'
              : 'Pembantu Ayou (peringatan senyap, ketik untuk buka)';
    } else if (c.hasCollapsedBubble) {
      label = zh
          ? '阿游助手，有一条提示，点按展开'
          : en
              ? 'Ayou assistant has a tip, tap to expand'
              : 'Ayou mempunyai petunjuk, ketik untuk buka';
    } else if (c.chatOpen) {
      label = zh
          ? '阿游助手对话已打开'
          : en
              ? 'Ayou chat is open'
              : 'Sembang Ayou dibuka';
    } else {
      label = zh
          ? '阿游助手，点按展开或收起提示，可拖动'
          : en
              ? 'Ayou assistant, tap to expand or collapse, draggable'
              : 'Ayou, ketik untuk buka atau tutup, boleh diseret';
    }
    final AyouCharacterState character = c.characterState(context.language);
    return '$label · ${character.reminderText}';
  }

  String _dockHint(BuildContext context) {
    switch (context.language) {
      case AppLanguage.zh:
        return '拖动或方向键移动位置，回车或空格展开收起，C 键打开对话';
      case AppLanguage.en:
        return 'Drag or use arrow keys to move; Enter or Space expands; C opens chat';
      case AppLanguage.ms:
        return 'Seret atau guna kekunci anak panah untuk bergerak; Enter atau Space membuka; C membuka sembang';
    }
  }

  @override
  Widget build(BuildContext context) {
    _scheduleEntryRebuild();
    _registerGuidedTourHostWhenReady();
    return Overlay(
      key: _outerOverlayKey,
      initialEntries: <OverlayEntry>[_overlayEntry],
    );
  }

  /// State 因父级重建 / setState 而 build 时，通知 Overlay 里的入口重建。
  void _scheduleEntryRebuild() {
    if (_entryRebuildScheduled) {
      return;
    }
    _entryRebuildScheduled = true;
    scheduleMicrotask(() {
      _entryRebuildScheduled = false;
      if (mounted) {
        _overlayEntry.markNeedsBuild();
      }
    });
  }

  Widget _buildLayer(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (BuildContext context, Widget? _) {
        final AyouAssistantController c = widget.controller;
        if (!c.overlayVisible) {
          // 引导页或弹窗/底部面板盖在上面：整层撤离，不拦截任何点击。
          return widget.child;
        }
        final MediaQueryData mq = MediaQuery.of(context);
        final AppLanguage lang = context.language;
        final Size screen = mq.size;
        final bool narrowShell =
            c.isOnShellRoute && screen.width < AppLayout.sidebarBreakpoint;
        final AppPalette p = context.palette;
        final double floatScale = c.floatScale;
        final double dockW = _dockWidth * floatScale;
        final double dockH = _dockHeight * floatScale;
        final double visualScale =
            floatScale * AyouFloatStyleLimits.standardVisualScale;
        final Color floatAccent = c.floatPalette.color;

        // 安全边界：状态栏/刘海、底部安全区、主框架底部导航与键盘。
        final double topReserve = mq.viewPadding.top + _edge + 4;
        // 浮动伸缩标签托盘的总高；安全区另由 viewPadding.bottom 计入。
        final double bottomNav = narrowShell ? AppLayout.bottomNavHeight : 0;
        // 关卡结算页有固定底部操作栏（再练 / 完成）；浮标浮在整棵
        // Navigator 之上，必须把这一条登记为底部障碍，不盖住主按钮。
        // 闯关地图不再为浮标预留地图面积：浮标的可移动范围是整页安全区域，
        // 包括底部站点详情卡，可由用户自由拖入或拖出，不再被强制限制在地图上。
        final double bottomAction =
            c.topPageName?.startsWith('/academy/stage/') == true ? 76 : 0;
        final double bottomReserve = math.max(
              mq.viewInsets.bottom,
              mq.viewPadding.bottom + bottomNav + bottomAction,
            ) +
            _edge +
            4;

        _minLeft = _edge + mq.viewPadding.left;
        _maxLeft = math.max(
          _minLeft,
          screen.width - dockW - _edge - mq.viewPadding.right,
        );
        // 二级页左上角有返回按钮等固定顶栏控件。浮标可拖动且位置会持久化，
        // 若允许停在顶栏上，会遮住返回箭头，看起来像“返回按钮偶尔消失”。
        // 二级页为顶栏留出完整高度，浮标最多贴到顶栏下方；主框架一级页无返回键，
        // 仍可贴顶停靠。
        final double headerReserve = c.isOnShellRoute ? 0 : 96;
        _minTop = topReserve + headerReserve;
        _maxTop = math.max(
          _minTop,
          screen.height - dockH - bottomReserve,
        );
        _rangeX = _maxLeft - _minLeft;
        _rangeY = _maxTop - _minTop;
        // 从未拖动：桌面宽屏（含侧栏仍可见的二级页）默认停在左下角小字
        // （标语 + 每日提醒条）上方，不遮挡它们；窄屏则停靠在底部导航
        // 上方的左侧。留出约 110 px 给侧栏底部的两段小字。真正拖动/
        // 方向键移动后才持久化归一化位置。
        final bool hasCustomDockPosition = _localFx != null ||
            _localFy != null ||
            context.academy.mascotDx != null ||
            context.academy.mascotDy != null;
        final bool wideWithRail = screen.width >= AppLayout.sidebarBreakpoint;
        // 闯关地图在无侧栏的窄屏上：手机竖屏的下半屏是站点详情卡，
        // 平板则是右侧站卡；默认停到这一侧底部的详情框内，地图默认不被占。
        // 这是默认落点，不是锁定：可拖回地图任意位置，也可继续拖到卡片其他位置。
        final bool narrowDesk =
            c.topPageName == Routes.shiftDesk && !wideWithRail;
        final double defaultLeft = narrowDesk ? _maxLeft : _minLeft;
        final double defaultTop =
            math.max(_minTop, _maxTop - (wideWithRail ? 110.0 : 0.0));
        if (hasCustomDockPosition) {
          _currentFx = _fx;
          _currentFy = _fy;
        } else {
          _currentFx = _rangeX <= 0
              ? 0.0
              : ((defaultLeft - _minLeft) / _rangeX).clamp(0.0, 1.0);
          _currentFy = _rangeY <= 0
              ? 0.0
              : ((defaultTop - _minTop) / _rangeY).clamp(0.0, 1.0);
        }
        final double dockLeft = _minLeft + _currentFx * _rangeX;
        final double dockTop = _minTop + _currentFy * _rangeY;
        final Offset dockCenter = Offset(
          dockLeft + dockW / 2,
          dockTop + dockH / 2,
        );

        final AyouBubbleData? bubble = c.bubbleData(lang);
        final bool chatOpen = c.chatOpen;
        final AyouCharacterState characterState = c.characterState(lang);
        _lastCharacterSignature = _characterSignature(characterState);

        final List<Widget> overlay = <Widget>[];

        if (chatOpen) {
          // 对话面板：屏幕底部居中，随键盘上移；打开时用可点击遮罩承接外部点击。
          overlay.add(Positioned.fill(
            child: ModalBarrier(
              color: const Color(0x33000000),
              dismissible: true,
              onDismiss: c.closeChat,
              semanticsLabel: switch (lang) {
                AppLanguage.zh => '关闭阿游对话',
                AppLanguage.en => 'Close Ayou chat',
                AppLanguage.ms => 'Tutup sembang Ayou',
              },
            ),
          ));
          final double panelBottom = mq.viewInsets.bottom > 0
              ? mq.viewInsets.bottom + 8
              : mq.viewPadding.bottom + _edge + 4 + bottomNav;
          // v0.10.0 紧凑对话：宽度最多 440，手机高度最多 440；
          // 正文在内部滚动，不再用接近全屏的大面板罩住学习页面。
          final double maxPanelWidth =
              math.max(260, math.min(440, screen.width - 2 * _edge - 24));
          final double availableHeight =
              math.max(240, screen.height - topReserve - panelBottom - 8);
          final double panelHeight = math.min(
            screen.width >= AppLayout.sidebarBreakpoint ? 520 : 440,
            availableHeight,
          );
          final double panelLeft = (screen.width - maxPanelWidth) / 2;
          overlay.add(Positioned(
            left: panelLeft,
            bottom: panelBottom,
            width: maxPanelWidth,
            height: panelHeight,
            child: AyouAssistantPanelView(
              state: c.uiState(lang),
              onSend: (String text) => c.send(text, language: lang),
              onSuggestion: (String text) => c.send(text, language: lang),
              onClear: c.clearChat,
              onClose: c.closeChat,
              onToggleMute: c.toggleMuted,
              onModelDownload: () => unawaited(_onModelDownload()),
              onRetry: () {
                if (c.hasError) {
                  unawaited(c.retryLast());
                } else {
                  unawaited(c.retryModelLoad());
                }
              },
            ),
          ));
        } else {
          // 气泡：优先放在角色上方；顶部空间不足时放到下方，尾巴始终指向角色。
          if (bubble != null) {
            final double bubbleWidth =
                math.min(320, screen.width - 2 * _edge - 8);
            final double bubbleLeft = (dockCenter.dx - bubbleWidth / 2)
                .clamp(_edge + 4,
                    math.max(_edge + 4, screen.width - _edge - bubbleWidth - 4))
                .toDouble();
            final double tailAlignment = bubbleWidth <= 0
                ? 0.5
                : ((dockCenter.dx - bubbleLeft) / bubbleWidth)
                    .clamp(0.12, 0.88)
                    .toDouble();
            final double spaceAbove = dockTop - topReserve - 4;
            final double spaceBelow =
                screen.height - bottomReserve - (dockTop + dockH) - 4;
            final bool below = spaceAbove < 180 && spaceBelow > spaceAbove;
            final Widget bubbleWidget = KeyedSubtree(
              key: const ValueKey<String>('ayou.bubble'),
              child: AyouBubbleView(
                bubble: bubble,
                accentColor: floatAccent,
                highlight: c.floatHighlight,
                onDismiss: c.dismissBubble,
                onAction: _openBubbleAction,
                onOpenChat: c.openChat,
                onMute: c.toggleMuted,
                tail: below ? AyouBubbleTail.up : AyouBubbleTail.down,
                tailAlignment: tailAlignment,
                maxWidth: bubbleWidth,
              ),
            );
            if (below) {
              overlay.add(Positioned(
                left: bubbleLeft,
                top: dockTop + dockH + 2,
                width: bubbleWidth,
                child: Opacity(
                  opacity: c.floatOpacity,
                  child: bubbleWidget,
                ),
              ));
            } else {
              overlay.add(Positioned(
                left: bubbleLeft,
                bottom: screen.height - dockTop + 2,
                width: bubbleWidth,
                child: Opacity(
                  opacity: c.floatOpacity,
                  child: bubbleWidget,
                ),
              ));
            }
          }

          // 角色浮标：可拖、可点、可键盘聚焦。
          final bool hasBadge = c.hasCollapsedBubble;
          final Widget dockVisual = SizedBox(
            width: dockW,
            height: dockH,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: <Widget>[
                AyouFloatBadge(
                  key: const ValueKey<String>('ayou.floatBadge'),
                  palette: c.floatPalette,
                  scale: floatScale,
                  highlight: c.floatHighlight,
                  opacity: c.floatOpacity,
                  labelLanguage: lang,
                  character: characterState,
                ),
                if (c.muted)
                  Positioned(
                    top: -2 * visualScale,
                    right: 0,
                    child: Container(
                      width: (20 * visualScale).clamp(18.0, 24.0).toDouble(),
                      height: (20 * visualScale).clamp(18.0, 24.0).toDouble(),
                      decoration: BoxDecoration(
                        color: p.surfaceRaised,
                        shape: BoxShape.circle,
                        border:
                            Border.all(color: p.line, width: AppStroke.hair),
                      ),
                      child: Icon(
                        Icons.notifications_off_outlined,
                        size: 12,
                        color: p.inkMuted,
                      ),
                    ),
                  )
                else if (hasBadge)
                  Positioned(
                    top: 0,
                    right: 4 * visualScale,
                    child: Container(
                      key: const ValueKey<String>('ayou.dock.badge'),
                      width: 12 * visualScale,
                      height: 12 * visualScale,
                      decoration: BoxDecoration(
                        color: p.clay,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: p.surfaceRaised,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );

          final Widget dock = Positioned(
            left: dockLeft,
            top: dockTop,
            width: dockW,
            height: dockH,
            child: TourAnchor(
              target: TourTargets.ayouDock,
              child: Semantics(
                key: const ValueKey<String>('ayou.dock'),
                container: true,
                button: true,
                focusable: true,
                focused: _focused,
                excludeSemantics: true,
                label: _dockLabel(context, c),
                hint: _dockHint(context),
                onTap: () {
                  _dockFocus.requestFocus();
                  c.toggleExpanded(language: lang);
                },
                child: Focus(
                  focusNode: _dockFocus,
                  onKeyEvent: _onDockKey,
                  child: MouseRegion(
                    cursor: _dragging
                        ? SystemMouseCursors.grabbing
                        : SystemMouseCursors.grab,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        _dockFocus.requestFocus();
                        c.toggleExpanded(language: lang);
                      },
                      onPanStart: _onPanStart,
                      onPanUpdate: _onPanUpdate,
                      onPanEnd: _onPanEnd,
                      onPanCancel: _onPanCancel,
                      child: Tooltip(
                        message:
                            '${characterState.reminderText}\n${switch (lang) {
                          AppLanguage.zh => '拖动可移动 · 点击展开提示',
                          AppLanguage.en => 'Drag to move · Tap for a tip',
                          AppLanguage.ms =>
                            'Seret untuk gerak · Ketik untuk petunjuk',
                        }}',
                        child: dockVisual,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          overlay.add(dock);
        }

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            widget.child,
            ...overlay,
          ],
        );
      },
    );
  }
}
