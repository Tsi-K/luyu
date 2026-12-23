import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/guided_tour_store.dart';
import '../../core/tab_scroll_registry.dart';
import '../../design/tokens.dart';
import '../assistant/ayou_assistant_controller.dart';
import '../assistant/ayou_assistant_scope.dart';
import 'guided_tour_host.dart';
import 'tour_targets.dart';

const Color _tourGold = Color(0xFFF5CE7C);
const Color _tourInk = Color(0xFF071714);
const Color _tourPaper = Color(0xFFFFF8EB);

class _TourStep {
  const _TourStep({
    required this.target,
    required this.tab,
    this.ensureVisible = false,
    this.revealAssistant = false,
    this.scrollFallback,
  });

  final GlobalKey target;
  final int tab;

  /// 目标在滚动视图下方时，先把它带到视口内再量取高亮区域。
  final bool ensureVisible;

  /// 懒加载滚动列表尚未构建目标时的可见锚点：取它所属的 Scrollable 跳到末尾。
  final GlobalKey? scrollFallback;

  /// 只有最后指向阿游的一站需要显示全局浮标；其余站点暂时隐藏。
  final bool revealAssistant;
}

final List<_TourStep> _tourSteps = <_TourStep>[
  _TourStep(target: TourTargets.homeToday, tab: 0),
  _TourStep(target: TourTargets.homeCourses, tab: 0),
  _TourStep(target: TourTargets.coursesRoutes, tab: 1),
  _TourStep(
    target: TourTargets.coursesRecommend,
    tab: 1,
    ensureVisible: true,
    // 短屏上推荐卡在懒加载列表更下方：用已挂载的路线头部找到同一 Scrollable，
    // 逐步滚到能构建出目标，再按卡片位置精确对齐。
    scrollFallback: TourTargets.coursesRoutes,
  ),
  _TourStep(target: TourTargets.academyDaily, tab: 2),
  _TourStep(target: TourTargets.academyMap, tab: 2, ensureVisible: true),
  _TourStep(target: TourTargets.progressMetrics, tab: 3),
  _TourStep(target: TourTargets.profileIdentity, tab: 4),
  _TourStep(target: TourTargets.profileSettings, tab: 4),
  _TourStep(
    target: TourTargets.profileAboutNotes,
    tab: 4,
    ensureVisible: true,
    scrollFallback: TourTargets.profileIdentity,
  ),
  _TourStep(
    target: TourTargets.ayouDock,
    tab: 0,
    revealAssistant: true,
  ),
];

/// 说明卡的三种密度：桌面 / 大屏用完整卡；短屏按剩余空间依次退到紧凑卡与迷你卡。
enum _TourCardMode { full, compact, mini }

class _TourLayout {
  const _TourLayout({required this.card, required this.mode});

  final Rect card;
  final _TourCardMode mode;
}

const double _tourFullCardHeight = 320;
const double _tourCompactCardHeight = 176;
const double _tourMiniCardHeight = 68;

/// 打开「会走路的新手导览」：磨砂遮罩 + 真实控件高亮 + 指向箭头 + 说明卡。
///
/// 每个站点通过 [onSelectTab] 切换一级栏目，并读取真实控件的全局矩形定位。
/// 导览不会改变学习记录；关闭、跳过或完成都会记下已看过，之后可从
/// 「我的 → 关于 → 界面导览」重看。[markSeen] 设为 false 时用于回看而不改状态。
Future<void> showGuidedTour(
  BuildContext context, {
  ValueChanged<int>? onSelectTab,
  bool markSeen = true,
}) async {
  final AyouAssistantController? ayou = AyouAssistantScope.read(context);
  final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
  ayou?.beginGuidedTour();
  bool reachedEnd = false;
  try {
    if (GuidedTourOverlayHost.available) {
      // 全屏遮罩插在最外层 Overlay：覆盖桌面侧栏与阿游浮层。它不是页面
      // 路由，因此阿游控制器可以按导览步骤暂时隐藏/显示，不改用户设置。
      await GuidedTourOverlayHost.present(
        builder: (BuildContext overlayContext, VoidCallback close) =>
            GuidedTourOverlay(
          onSelectTab: onSelectTab,
          onRevealAssistant: ayou?.revealAssistantForTour,
          onFinish: close,
        ),
      );
    } else {
      // 没有全局阿游外壳的独立测试/嵌入场景：退回 Navigator 的透明页面。
      await navigator.push<void>(
        PageRouteBuilder<void>(
          // 这条全屏透明页面不是 PopupRoute，阿游控制器不会把它当作弹窗；
          // 用 shell 路由名维持同一套安全边界与底部停靠位置。
          settings: const RouteSettings(name: '/shell'),
          opaque: false,
          barrierDismissible: false,
          transitionDuration: const Duration(milliseconds: 180),
          reverseTransitionDuration: const Duration(milliseconds: 140),
          pageBuilder: (BuildContext routeContext, Animation<double> animation,
                  Animation<double> secondaryAnimation) =>
              GuidedTourOverlay(
            onSelectTab: onSelectTab,
            onRevealAssistant: ayou?.revealAssistantForTour,
          ),
          transitionsBuilder: (BuildContext context,
                  Animation<double> animation,
                  Animation<double> secondaryAnimation,
                  Widget child) =>
              FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          ),
        ),
      );
    }
    reachedEnd = true;
  } finally {
    ayou?.endGuidedTour();
    if (reachedEnd && markSeen) {
      await const PrefsGuidedTourStore().markSeen();
    }
  }
}

/// 导览页面本体；通常只用 [showGuidedTour] 打开，测试可直接单独 pump。
class GuidedTourOverlay extends StatefulWidget {
  const GuidedTourOverlay({
    super.key,
    this.onSelectTab,
    this.onRevealAssistant,
    this.onFinish,
  });

  final ValueChanged<int>? onSelectTab;
  final VoidCallback? onRevealAssistant;
  final VoidCallback? onFinish;

  static int get stepCount => _tourSteps.length;

  @override
  State<GuidedTourOverlay> createState() => _GuidedTourOverlayState();
}

class _GuidedTourOverlayState extends State<GuidedTourOverlay> {
  int _index = 0;
  int? _displayedIndex;
  Rect? _targetRect;
  bool _frameVisible = false;
  int _generation = 0;
  bool _detailsOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _enterStep(0));
  }

  Future<void> _enterStep(int next) async {
    if (next < 0 || next >= _tourSteps.length) {
      return;
    }
    final int generation = ++_generation;
    final _TourStep step = _tourSteps[next];
    setState(() {
      _index = next;
      _detailsOpen = false;
      // 不立刻按无目标状态渲染新步骤：先淡出仍在场的旧帧（保留旧矩形），
      // 等新步骤的目标量准后再一次性替换卡片、高亮与箭头。
      _frameVisible = false;
    });
    widget.onSelectTab?.call(step.tab);
    if (step.revealAssistant) {
      widget.onRevealAssistant?.call();
    }
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    // 等一级标签切换/阿游出现动画稳定后再量真实位置。
    await Future<void>.delayed(
      reduceMotion ? Duration.zero : const Duration(milliseconds: 330),
    );
    if (!mounted || generation != _generation) {
      return;
    }
    // 懒加载长页的目标可能尚未构建：先借助已挂载的锚点滚动直到目标出现。
    await _ensureTargetMounted(step, generation);
    if (!mounted || generation != _generation) {
      return;
    }
    final Size? screen = context.size;
    if (screen != null) {
      final EdgeInsets safe =
          MediaQuery.maybeOf(context)?.padding ?? EdgeInsets.zero;
      final Rect? before = TourTargets.globalRect(step.target);
      final bool preferBelow =
          before == null || before.center.dy <= screen.height / 2;
      // 按说明卡将要占用的那一侧，把目标滚到滚动视口的上 / 下边缘，
      // 让目标与卡片都有足够空间；固定定位目标（顶栏齿轮、阿游浮标）不动。
      await _alignTargetForCard(
        step,
        generation,
        screen,
        safe,
        preferBelow: preferBelow,
      );
      if (!mounted || generation != _generation) {
        return;
      }
      final Rect? raw = TourTargets.globalRect(step.target);
      final Rect? padded = raw == null ? null : _paddedVisible(raw, screen);
      if (padded != null && !_hasFittingPlacement(padded, screen, safe)) {
        // 首选的上下侧被滚动边界挡住时，改把目标贴到另一侧再试一次。
        await _alignTargetForCard(
          step,
          generation,
          screen,
          safe,
          preferBelow: !preferBelow,
        );
        if (!mounted || generation != _generation) {
          return;
        }
      }
    }
    // 等下一帧布局（滚动 jumpTo 之后）完成再量取，并持续跟踪到矩形稳定。
    // 跟踪期间只更新局部测量，不展示新帧，避免新卡片先落在无目标固定坐标。
    _startTargetTracking(generation, next, step);
  }

  /// 逐帧量取目标矩形但不提前展示，直到连续 8 帧不再变化（或达到安全上限）
  /// 才一次性提交 [_displayedIndex] / [_targetRect] / [_frameVisible]。
  ///
  /// 一级标签切换的位移、阿游浮标入场等动效都会让真实目标逐帧移动；
  /// 高亮孔与箭头必须跟着它落到最终位置，不能停留在动效中途的一帧。
  ///
  /// 滚动刚结束时 BouncingScrollPhysics 可能先回弹到边界，且懒加载列表的
  /// maxScrollExtent 会随后续布局变化；只等两帧稳定会在回弹开始前过早停表，
  /// 留下偏移的高亮孔。这里要求连续 8 帧（约 130ms）稳定，给滚动回弹与
  /// 切页动效足够时间开始并结束，再停止跟踪。
  void _startTargetTracking(int generation, int targetIndex, _TourStep step) {
    Rect? previous;
    int stableFrames = 0;
    int frames = 0;
    late final void Function() tick;
    tick = () {
      if (!mounted || generation != _generation) {
        return;
      }
      final Size size = context.size ?? MediaQuery.sizeOf(context);
      final Rect? global = TourTargets.globalRect(step.target);
      final Rect? current = global == null || global.isEmpty
          ? null
          : _paddedVisible(global, size);
      if (current != null && current == previous) {
        stableFrames++;
      } else {
        stableFrames = 0;
      }
      previous = current;
      frames++;
      if ((current != null && stableFrames >= 8) || frames >= 60) {
        if (!mounted || generation != _generation) {
          return;
        }
        // 新步骤的卡片、遮罩高亮孔与箭头在同一帧就位；首帧即最终位置。
        setState(() {
          _displayedIndex = targetIndex;
          _targetRect = current;
          _frameVisible = true;
        });
        return;
      }
      // 显式 scheduleFrame：动画结束后可能没有别的待绘制帧，只挂
      // addPostFrameCallback 会一直等不到执行，箭头就消失了。
      WidgetsBinding.instance.addPostFrameCallback((_) => tick());
      WidgetsBinding.instance.scheduleFrame();
    };
    WidgetsBinding.instance.addPostFrameCallback((_) => tick());
    WidgetsBinding.instance.scheduleFrame();
  }

  Future<void> _ensureTargetMounted(_TourStep step, int generation) async {
    final GlobalKey tabAnchor;
    switch (step.tab) {
      case 1:
        tabAnchor = TourTargets.coursesRoutes;
      case 2:
        tabAnchor = TourTargets.academyDaily;
      case 3:
        tabAnchor = TourTargets.progressMetrics;
      case 4:
        tabAnchor = TourTargets.profileIdentity;
      default:
        tabAnchor = TourTargets.homeToday;
    }
    final List<GlobalKey?> anchors = <GlobalKey?>[
      step.scrollFallback,
      tabAnchor,
    ];
    // 一旦找到目标所在页的滚动位置就抓住它：滚动后顶部锚点可能被 Sliver
    // 回收，不能每轮重新从 currentContext 查找。
    ScrollPosition? position;
    bool resetToTop = false;
    for (int attempt = 0; attempt < 32; attempt++) {
      if (!mounted || generation != _generation) {
        return;
      }
      if (step.target.currentContext != null) {
        return;
      }
      if (position == null) {
        for (final GlobalKey? anchor in anchors) {
          final BuildContext? anchorContext = anchor?.currentContext;
          if (anchorContext == null) {
            continue;
          }
          final ScrollableState? candidate = Scrollable.maybeOf(anchorContext);
          if (candidate != null &&
              candidate.position.hasContentDimensions &&
              candidate.position.axis == Axis.vertical &&
              candidate.position.maxScrollExtent >
                  candidate.position.minScrollExtent) {
            position = candidate.position;
            break;
          }
        }
      }
      if (position == null) {
        // 顶部锚点也随长列表被回收时（例如「我的」保留着上一次的深滚动
        // 偏移），从该标签页登记的滚动控制器取位置，才能把页面滚回顶部。
        final ScrollController? registered =
            TabScrollRegistry.controllerOf(step.tab);
        if (registered != null && registered.hasClients) {
          for (final ScrollPosition candidate in registered.positions) {
            if (candidate.hasContentDimensions &&
                candidate.axis == Axis.vertical &&
                candidate.maxScrollExtent > candidate.minScrollExtent) {
              position = candidate;
              break;
            }
          }
        }
      }
      if (position != null) {
        if (!resetToTop) {
          resetToTop = true;
          // 目标未挂载时不再假设它就在当前视口下方：无论之前停在深滚动
          // 偏移的哪里，都先回到顶部，再逐屏向下扫。目标在顶部（第 8 站
          // 身份卡）时这一步就会把它重新构建出来。
          if (position.pixels > position.minScrollExtent + 0.5) {
            position.jumpTo(position.minScrollExtent);
            WidgetsBinding.instance.scheduleFrame();
            await WidgetsBinding.instance.endOfFrame;
            if (!mounted || generation != _generation) {
              return;
            }
            continue;
          }
        }
        if (position.pixels < position.maxScrollExtent - 0.5) {
          final double delta =
              math.max(140.0, position.viewportDimension * 0.62);
          position.jumpTo(
            math.min(position.maxScrollExtent, position.pixels + delta),
          );
        }
      }
      WidgetsBinding.instance.scheduleFrame();
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || generation != _generation) {
        return;
      }
    }
  }

  Future<void> _alignTargetForCard(
    _TourStep step,
    int generation,
    Size screen,
    EdgeInsets safe, {
    required bool preferBelow,
  }) async {
    final BuildContext? targetContext = step.target.currentContext;
    if (targetContext == null) {
      return;
    }
    ScrollableState? scrollable;
    try {
      scrollable = Scrollable.maybeOf(targetContext);
    } catch (_) {
      scrollable = null;
    }
    if (scrollable == null ||
        !scrollable.position.hasContentDimensions ||
        scrollable.position.axis != Axis.vertical ||
        scrollable.position.maxScrollExtent <=
            scrollable.position.minScrollExtent) {
      return;
    }
    final ScrollPosition position = scrollable.position;
    for (int pass = 0; pass < 2; pass++) {
      if (!mounted || generation != _generation) {
        return;
      }
      final Rect? raw = TourTargets.globalRect(step.target);
      final RenderObject? viewportObject =
          scrollable.context.findRenderObject();
      if (raw == null ||
          viewportObject is! RenderBox ||
          !viewportObject.attached ||
          !viewportObject.hasSize) {
        return;
      }
      final Offset viewportOrigin = viewportObject.localToGlobal(Offset.zero);
      final double topLimit = math.max(viewportOrigin.dy, safe.top + 12);
      final double bottomLimit = math.min(
        viewportOrigin.dy + viewportObject.size.height,
        screen.height - safe.bottom - 12,
      );
      final double delta =
          preferBelow ? raw.top - topLimit : raw.bottom - bottomLimit;
      final double nextPixels = (position.pixels + delta)
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
      if ((nextPixels - position.pixels).abs() < 0.5) {
        break;
      }
      position.jumpTo(nextPixels);
      WidgetsBinding.instance.scheduleFrame();
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  bool _hasFittingPlacement(Rect padded, Size screen, EdgeInsets safe) {
    if (_isDesktopTour(screen)) {
      return true;
    }
    final double topMargin = 12 + safe.top;
    final double bottomMargin = 12 + safe.bottom;
    const double gap = 14;
    final double roomBelow = screen.height - bottomMargin - padded.bottom - gap;
    final double roomAbove = padded.top - topMargin - gap;
    for (final double h in const <double>[
      _tourFullCardHeight,
      _tourCompactCardHeight,
      _tourMiniCardHeight,
    ]) {
      if (h > screen.height - topMargin - bottomMargin) {
        continue;
      }
      final bool belowFits = roomBelow >= h;
      final bool aboveFits = roomAbove >= h;
      if (belowFits || aboveFits) {
        return true;
      }
    }
    return false;
  }

  Rect? _paddedVisible(Rect raw, Size size) {
    final Rect visible = Rect.fromLTRB(
      raw.left.clamp(0.0, size.width).toDouble(),
      raw.top.clamp(0.0, size.height).toDouble(),
      raw.right.clamp(0.0, size.width).toDouble(),
      raw.bottom.clamp(0.0, size.height).toDouble(),
    );
    if (visible.width < 2 || visible.height < 2) {
      return null;
    }
    // 高亮框向外留 6px 呼吸边，但不超过屏幕边缘。
    return visible.inflate(6).intersect(Offset.zero & size);
  }

  void _showStepDetails() {
    setState(() => _detailsOpen = true);
  }

  void _closeStepDetails() {
    if (_detailsOpen) {
      setState(() => _detailsOpen = false);
    }
  }

  /// 迷你说明条 / 详细说明共用的全屏阅读层。
  ///
  /// 导览挂在最外层 Overlay（Navigator 之外，用来盖住桌面侧栏与阿游），
  /// 因此说明层画在自己的 Stack 里，而不是经 Navigator 开路由。
  Widget _buildStepDetails(BuildContext context, Size screen) {
    final int number = _index + 1;
    final AppPalette p = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _closeStepDetails,
      child: ColoredBox(
        color: const Color(0xB3071615),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: GestureDetector(
              onTap: () {},
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 420,
                  maxHeight: math.max(160, screen.height - 96),
                ),
                child: Material(
                  key: const ValueKey<String>('guide.tour.details'),
                  color: p.surface,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 12, 10, 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                context.tn(
                                    'guide.tour.stepLabel', <String, String>{
                                  'current': '$number',
                                  'total': '${_tourSteps.length}',
                                }),
                                style: context.tt.labelLarge
                                    ?.copyWith(color: p.primary),
                              ),
                            ),
                            IconButton(
                              key: const ValueKey<String>(
                                  'guide.tour.detailsClose'),
                              onPressed: _closeStepDetails,
                              icon: const Icon(Icons.close_rounded, size: 20),
                              color: p.inkMuted,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.only(right: 12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  context.t('guide.tour.step.$number.title'),
                                  style: context.tt.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    height: 1.3,
                                  ),
                                ),
                                const SizedBox(height: AppSpace.sm),
                                Text(
                                  context.t('guide.tour.step.$number.body'),
                                  style: context.tt.bodyMedium?.copyWith(
                                    color: p.inkSecondary,
                                    height: 1.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.md),
                        FilledButton(
                          key: const ValueKey<String>(
                              'guide.tour.detailsCloseButton'),
                          onPressed: _closeStepDetails,
                          child: Text(context.t('guide.tour.detailsClose')),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _next() {
    if (_index >= _tourSteps.length - 1) {
      _finish();
      return;
    }
    _enterStep(_index + 1);
  }

  void _prev() {
    _enterStep(_index - 1);
  }

  void _finish() {
    if (mounted) {
      final VoidCallback? finish = widget.onFinish;
      if (finish != null) {
        finish();
      } else {
        Navigator.of(context).maybePop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final Duration frameFade =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 150);
    return Material(
      key: const ValueKey<String>('guide.tour.overlay'),
      type: MaterialType.transparency,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Size screen = Size(constraints.maxWidth, constraints.maxHeight);
          final EdgeInsets safe =
              MediaQuery.maybeOf(context)?.padding ?? EdgeInsets.zero;
          final int? shownIndex = _displayedIndex;
          final _TourStep? shownStep =
              shownIndex == null ? null : _tourSteps[shownIndex];
          final bool showingCurrent =
              shownIndex != null && shownIndex == _index && _frameVisible;
          final Rect? shownTarget = shownIndex == null ? null : _targetRect;
          final _TourLayout? layout =
              shownStep == null ? null : _layoutFor(shownTarget, screen, safe);
          final Rect? cardRect = layout?.card;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: CustomPaint(
                    key: const ValueKey<String>('guide.tour.scrim'),
                    painter: _TourScrimPainter(
                      hole: showingCurrent ? shownTarget : null,
                    ),
                  ),
                ),
                if (shownStep != null &&
                    layout != null &&
                    shownIndex != null &&
                    cardRect != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: !showingCurrent,
                      child: KeyedSubtree(
                        // 每站独立 key：新帧以最终位置整体入场；旧帧在切步
                        // 期间只负责 150ms 淡出，不移动也不接收点击。
                        key: ValueKey<int>(shownIndex),
                        child: AnimatedOpacity(
                          key: const ValueKey<String>('guide.tour.frame'),
                          opacity: showingCurrent ? 1 : 0,
                          duration: frameFade,
                          curve: Curves.easeOut,
                          child: Stack(
                            children: <Widget>[
                              if (shownTarget != null)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      key: const ValueKey<String>(
                                          'guide.tour.arrow'),
                                      painter: _TourArrowPainter(
                                        target: shownTarget,
                                        card: cardRect,
                                      ),
                                    ),
                                  ),
                                ),
                              Positioned(
                                left: cardRect.left,
                                top: cardRect.top,
                                width: cardRect.width,
                                height: cardRect.height,
                                child: KeyedSubtree(
                                  key:
                                      const ValueKey<String>('guide.tour.card'),
                                  child: _TourCard(
                                    key: ValueKey<int>(shownIndex),
                                    index: shownIndex,
                                    total: _tourSteps.length,
                                    last: shownIndex == _tourSteps.length - 1,
                                    mode: layout.mode,
                                    targetAvailable: shownTarget != null,
                                    revealAssistant: shownStep.revealAssistant,
                                    palette: p,
                                    onNext: _next,
                                    onPrev: _prev,
                                    onSkip: _finish,
                                    onClose: _finish,
                                    onShowDetails: _showStepDetails,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (_detailsOpen)
                  Positioned.fill(
                    child: _buildStepDetails(context, screen),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  bool _isDesktopTour(Size screen) =>
      screen.width >= AppLayout.sidebarBreakpoint && screen.height >= 640;

  /// 自适应的说明卡布局。
  ///
  /// - 桌面保持原有完整卡（320 高）与避让规则；
  /// - 手机 / 短屏从完整卡 → 紧凑卡（196）→ 迷你卡（116）逐级尝试，
  ///   只选能放在目标下方或上方、且两者都完整在视口内的档位；
  /// - 卡片始终限制在安全区边距内，不遮住高亮目标。
  _TourLayout _layoutFor(Rect? target, Size screen, EdgeInsets safe) {
    final double width = math.min(390.0, math.max(0.0, screen.width - 24.0));
    if (target == null || target.isEmpty) {
      final double h =
          math.min(_tourFullCardHeight, math.max(0.0, screen.height - 24.0));
      return _TourLayout(
        card: _placeCard(null, screen, width, h),
        mode: _TourCardMode.full,
      );
    }
    if (_isDesktopTour(screen)) {
      final double h =
          math.min(_tourFullCardHeight, math.max(0.0, screen.height - 24.0));
      return _TourLayout(
        card: _placeCard(target, screen, width, h),
        mode: _TourCardMode.full,
      );
    }
    const double margin = 12;
    const double gap = 14;
    final double topMargin = margin + safe.top;
    final double bottomMargin = margin + safe.bottom;
    final double maxLeft = math.max(margin, screen.width - width - margin);
    final double left =
        (target.center.dx - width / 2).clamp(margin, maxLeft).toDouble();
    final double roomBelow = screen.height - bottomMargin - target.bottom - gap;
    final double roomAbove = target.top - topMargin - gap;
    for (final (_TourCardMode mode, double h)
        in const <(_TourCardMode, double)>[
      (_TourCardMode.full, _tourFullCardHeight),
      (_TourCardMode.compact, _tourCompactCardHeight),
      (_TourCardMode.mini, _tourMiniCardHeight),
    ]) {
      if (h > screen.height - topMargin - bottomMargin) {
        continue;
      }
      final bool belowFits = roomBelow >= h;
      final bool aboveFits = roomAbove >= h;
      if (!belowFits && !aboveFits) {
        continue;
      }
      final bool useBelow = belowFits && aboveFits
          ? target.center.dy <= screen.height / 2
          : belowFits;
      final double rawTop =
          useBelow ? target.bottom + gap : target.top - gap - h;
      final double maxTop =
          math.max(topMargin, screen.height - bottomMargin - h);
      final double top = rawTop.clamp(topMargin, maxTop).toDouble();
      return _TourLayout(
        card: Rect.fromLTWH(left, top, width, h),
        mode: mode,
      );
    }
    // 理论上目标与迷你卡仍放不下时（极端字号/极小视口）：把迷你卡停靠在
    // 剩余空间较大的一侧，并保持完整在安全区内。
    final double h = math.min(
      _tourMiniCardHeight,
      math.max(0.0, screen.height - topMargin - bottomMargin),
    );
    final bool useBelow = roomBelow >= roomAbove;
    final double top = useBelow
        ? math.max(topMargin, screen.height - bottomMargin - h)
        : topMargin;
    return _TourLayout(
      card: Rect.fromLTWH(left, top, width, h),
      mode: _TourCardMode.mini,
    );
  }

  static Rect _placeCard(
    Rect? target,
    Size screen,
    double width,
    double height,
  ) {
    const double margin = 16;
    const double gap = 26;
    final double maxLeft = math.max(margin, screen.width - width - margin);
    final double maxTop = math.max(margin, screen.height - height - margin);
    if (target == null || target.isEmpty) {
      return Rect.fromLTWH((screen.width - width) / 2, maxTop, width, height);
    }
    final double centred =
        (target.center.dx - width / 2).clamp(margin, maxLeft).toDouble();
    final double below = target.bottom + gap;
    if (below + height <= screen.height - margin) {
      return Rect.fromLTWH(centred, below, width, height);
    }
    final double above = target.top - gap - height;
    if (above >= margin) {
      return Rect.fromLTWH(centred, above, width, height);
    }
    final double right = target.right + gap;
    if (right + width <= screen.width - margin) {
      final double top =
          (target.center.dy - height / 2).clamp(margin, maxTop).toDouble();
      return Rect.fromLTWH(right, top, width, height);
    }
    final double left = target.left - gap - width;
    if (left >= margin) {
      final double top =
          (target.center.dy - height / 2).clamp(margin, maxTop).toDouble();
      return Rect.fromLTWH(left, top, width, height);
    }
    // 目标特别宽/特别高时给卡片找到远离目标中心的底边位置；高亮框仍在，
    // 卡片半透明阴影与不透明纸面会帮助用户看清层次。
    final bool targetAboveMid = target.center.dy < screen.height / 2;
    final double fallbackTop = targetAboveMid ? maxTop : margin;
    return Rect.fromLTWH(centred, fallbackTop, width, height);
  }
}

class _TourCard extends StatelessWidget {
  const _TourCard({
    super.key,
    required this.index,
    required this.total,
    required this.last,
    required this.mode,
    required this.targetAvailable,
    required this.revealAssistant,
    required this.palette,
    required this.onNext,
    required this.onPrev,
    required this.onSkip,
    required this.onClose,
    required this.onShowDetails,
  });

  final int index;
  final int total;
  final bool last;
  final _TourCardMode mode;
  final bool targetAvailable;
  final bool revealAssistant;
  final AppPalette palette;
  final VoidCallback onNext;
  final VoidCallback onPrev;
  final VoidCallback onSkip;
  final VoidCallback onClose;
  final VoidCallback onShowDetails;

  @override
  Widget build(BuildContext context) {
    if (mode == _TourCardMode.mini) {
      return _buildMini(context);
    }
    if (mode == _TourCardMode.compact) {
      return _buildCompact(context);
    }
    final AppPalette p = palette;
    final int number = index + 1;
    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: fade(p.primary, 0.34)),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 26,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.primarySoft,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Icon(
                        Icons.explore_rounded,
                        size: 19,
                        color: p.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            context.t('guide.tour.kicker'),
                            style: context.tt.labelSmall?.copyWith(
                              color: p.primary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            context.tn(
                              'guide.tour.stepLabel',
                              <String, String>{
                                'current': '$number',
                                'total': '$total',
                              },
                            ),
                            key: const ValueKey<String>('guide.tour.stepLabel'),
                            style: context.tt.bodySmall?.copyWith(
                              color: p.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const ValueKey<String>('guide.tour.close'),
                      onPressed: onClose,
                      tooltip: context.t('guide.tour.close'),
                      icon: const Icon(Icons.close_rounded, size: 20),
                      color: p.inkMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: SizedBox(
                    height: 3,
                    child: LinearProgressIndicator(
                      value: number / total,
                      backgroundColor: p.lineSoft,
                      color: p.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  context.t('guide.tour.step.$number.title'),
                  key: const ValueKey<String>('guide.tour.title'),
                  style: context.tt.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: SingleChildScrollView(
                    child: Text(
                      context.t('guide.tour.step.$number.body'),
                      key: const ValueKey<String>('guide.tour.body'),
                      style: context.tt.bodyMedium?.copyWith(
                        color: p.inkSecondary,
                        height: 1.55,
                      ),
                    ),
                  ),
                ),
                if (!targetAvailable) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    context.t('guide.tour.hint'),
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      height: 1.35,
                    ),
                  ),
                ] else if (revealAssistant) ...<Widget>[
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      Icon(Icons.touch_app_outlined,
                          size: 15, color: p.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          context.t('guide.tour.hint'),
                          style: context.tt.labelSmall?.copyWith(
                            color: p.inkMuted,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: <Widget>[
                    TextButton(
                      key: const ValueKey<String>('guide.tour.skip'),
                      onPressed: onSkip,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: Text(context.t('guide.tour.skip')),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (index > 0)
                          TextButton(
                            key: const ValueKey<String>('guide.tour.prev'),
                            onPressed: onPrev,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(44, 40),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            child: Text(context.t('guide.tour.prev')),
                          ),
                        const SizedBox(width: 4),
                        FilledButton(
                          key: const ValueKey<String>('guide.tour.next'),
                          onPressed: onNext,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(96, 42),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          child: Text(
                            context.t(
                              last ? 'guide.tour.done' : 'guide.tour.next',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 手机短屏的紧凑说明卡：标题、正文与操作始终在卡内，正文可滚动。
  Widget _buildCompact(BuildContext context) {
    final AppPalette p = palette;
    final int number = index + 1;
    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: fade(p.primary, 0.34)),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 22,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 7, 4, 7),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.explore_rounded, size: 17, color: p.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        context.tn('guide.tour.stepLabel', <String, String>{
                          'current': '$number',
                          'total': '$total',
                        }),
                        key: const ValueKey<String>('guide.tour.stepLabel'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.labelMedium?.copyWith(
                          color: p.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: context.t('guide.tour.expand'),
                      child: IconButton(
                        key: const ValueKey<String>('guide.tour.detailsButton'),
                        onPressed: onShowDetails,
                        icon: const Icon(Icons.notes_rounded, size: 17),
                        color: p.inkMuted,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                            width: 32, height: 30),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    IconButton(
                      key: const ValueKey<String>('guide.tour.close'),
                      onPressed: onClose,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      color: p.inkMuted,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints.tightFor(width: 32, height: 30),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            context.t('guide.tour.step.$number.title'),
                            key: const ValueKey<String>('guide.tour.title'),
                            style: context.tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.t('guide.tour.step.$number.body'),
                            key: const ValueKey<String>('guide.tour.body'),
                            style: context.tt.bodySmall?.copyWith(
                              color: p.inkSecondary,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _buildCompactActions(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactActions(BuildContext context) {
    return SizedBox(
      height: 36,
      child: Row(
        children: <Widget>[
          TextButton(
            key: const ValueKey<String>('guide.tour.skip'),
            onPressed: onSkip,
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 36),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(context.t('guide.tour.skip')),
          ),
          const Spacer(),
          if (index > 0)
            TextButton(
              key: const ValueKey<String>('guide.tour.prev'),
              onPressed: onPrev,
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 36),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(context.t('guide.tour.prev')),
            ),
          const SizedBox(width: 4),
          FilledButton(
            key: const ValueKey<String>('guide.tour.next'),
            onPressed: onNext,
            style: FilledButton.styleFrom(
              minimumSize: const Size(92, 36),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              context.t(last ? 'guide.tour.done' : 'guide.tour.next'),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  /// 迷你说明条（68 高）：大目标占满短屏时退到这一档，保证目标、说明与
  /// 下一步按钮同时可见；标题单行省略，完整文字由「查看完整说明」弹窗展示。
  Widget _buildMini(BuildContext context) {
    final AppPalette p = palette;
    final int number = index + 1;
    return Material(
      color: Colors.transparent,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: fade(p.primary, 0.34)),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 20,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
            child: Row(
              children: <Widget>[
                Icon(Icons.explore_rounded, size: 17, color: p.primary),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.tn('guide.tour.stepLabel', <String, String>{
                          'current': '$number',
                          'total': '$total',
                        }),
                        key: const ValueKey<String>('guide.tour.stepLabel'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.labelSmall?.copyWith(
                          color: p.primary,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        context.t('guide.tour.step.$number.title'),
                        key: const ValueKey<String>('guide.tour.title'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                if (index > 0)
                  _buildMiniButton(
                    key: const ValueKey<String>('guide.tour.prev'),
                    icon: Icons.arrow_back_rounded,
                    label: context.t('guide.tour.prev'),
                    onPressed: onPrev,
                  ),
                _buildMiniButton(
                  key: const ValueKey<String>('guide.tour.detailsButton'),
                  icon: Icons.notes_rounded,
                  label: context.t('guide.tour.expand'),
                  onPressed: onShowDetails,
                ),
                _buildMiniButton(
                  key: const ValueKey<String>('guide.tour.close'),
                  icon: Icons.close_rounded,
                  label: context.t('guide.tour.close'),
                  onPressed: onClose,
                ),
                const SizedBox(width: 4),
                FilledButton(
                  key: const ValueKey<String>('guide.tour.next'),
                  onPressed: onNext,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(68, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: context.tt.labelMedium,
                  ),
                  child: Text(
                    context.t(last ? 'guide.tour.done' : 'guide.tour.next'),
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniButton({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Semantics(
      button: true,
      label: label,
      child: IconButton(
        key: key,
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        color: palette.inkMuted,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 30, height: 32),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _TourScrimPainter extends CustomPainter {
  const _TourScrimPainter({required this.hole});

  final Rect? hole;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect full = Offset.zero & size;
    final RRect? rrect = hole == null
        ? null
        : RRect.fromRectAndRadius(hole!, const Radius.circular(AppRadius.lg));
    final Path scrim = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(full);
    if (rrect != null) {
      scrim.addRRect(rrect);
    }
    canvas.drawPath(scrim, Paint()..color = const Color(0xC2071615));
    if (rrect != null) {
      // 金边 + 外发光，不遮住高亮控件本身；纹样和文字仍在透明孔里清晰可见。
      canvas.drawRRect(
        rrect.inflate(4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = const Color(0x33F5CE7C),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = _tourGold,
      );
      final Path corner = Path()
        ..addOval(Rect.fromCircle(center: rrect.outerRect.topLeft, radius: 4));
      canvas.drawPath(corner, Paint()..color = _tourPaper);
    }
  }

  @override
  bool shouldRepaint(covariant _TourScrimPainter oldDelegate) =>
      oldDelegate.hole != hole;
}

class _TourArrowPainter extends CustomPainter {
  const _TourArrowPainter({required this.target, required this.card});

  final Rect target;
  final Rect card;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset start = _edgePoint(card, target.center);
    final Offset end = _edgePoint(target, start);
    final Offset delta = end - start;
    final double length = delta.distance;
    if (length < 10) {
      return;
    }
    final Offset direction = delta / length;
    final Offset normal = Offset(-direction.dy, direction.dx);
    final Offset control =
        Offset.lerp(start, end, 0.5)! + normal * math.min(26.0, length * 0.12);
    final Path curve = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = _tourGold;
    final Paint shadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x66000000);
    canvas.drawPath(curve, shadow);
    canvas.drawPath(curve, stroke);
    canvas.drawCircle(start, 5, Paint()..color = _tourPaper);
    canvas.drawCircle(start, 2.4, Paint()..color = _tourGold);

    final Offset arrowDirection = (end - control) / (end - control).distance;
    final Offset arrowNormal = Offset(-arrowDirection.dy, arrowDirection.dx);
    const double arrowLength = 15;
    const double arrowHalfWidth = 7.5;
    final Offset base = end - arrowDirection * arrowLength;
    final Path head = Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(
        base.dx + arrowNormal.dx * arrowHalfWidth,
        base.dy + arrowNormal.dy * arrowHalfWidth,
      )
      ..lineTo(
        base.dx - arrowNormal.dx * arrowHalfWidth,
        base.dy - arrowNormal.dy * arrowHalfWidth,
      )
      ..close();
    canvas.drawPath(head, Paint()..color = _tourGold);
    canvas.drawPath(
      head,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _tourInk,
    );
  }

  static Offset _edgePoint(Rect rect, Offset toward) {
    final Offset center = rect.center;
    final double dx = toward.dx - center.dx;
    final double dy = toward.dy - center.dy;
    if (dx.abs() < 0.001 && dy.abs() < 0.001) {
      return center;
    }
    final double tx =
        dx.abs() < 0.001 ? double.infinity : (rect.width / 2) / dx.abs();
    final double ty =
        dy.abs() < 0.001 ? double.infinity : (rect.height / 2) / dy.abs();
    final double t = math.min(tx, ty);
    return Offset(center.dx + dx * t, center.dy + dy * t);
  }

  @override
  bool shouldRepaint(covariant _TourArrowPainter oldDelegate) =>
      oldDelegate.target != target || oldDelegate.card != card;
}
