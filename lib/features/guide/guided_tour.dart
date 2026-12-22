import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/guided_tour_store.dart';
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
  _TourStep(target: TourTargets.coursesRecommend, tab: 1, ensureVisible: true),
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
  Rect? _targetRect;
  int _generation = 0;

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
      _targetRect = null;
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
    if (step.ensureVisible) {
      final BuildContext? targetContext = step.target.currentContext;
      if (targetContext != null) {
        await Scrollable.ensureVisible(
          targetContext,
          alignment: 0.16,
          // 立即滚到目标再量高亮框，避免滚动动画完整结束后尚未进入
          // 下一帧时箭头短暂/持续缺失。
          duration: Duration.zero,
        );
        if (!mounted || generation != _generation) {
          return;
        }
      } else if (step.scrollFallback != null) {
        // 长页的词条由 Sliver 懒构建：尚未滚动到「关于」时目标不在树上。
        // 从已挂载的顶部身份卡找到该页 Scrollable，滚到末尾让目标出现；
        // Sliver 估算高度会随下方内容构建更新，因此需要迭代跳到最新末尾。
        final BuildContext? anchor = step.scrollFallback!.currentContext;
        final ScrollableState? scrollable =
            anchor == null ? null : Scrollable.maybeOf(anchor);
        for (int attempt = 0;
            attempt < 8 &&
                scrollable != null &&
                scrollable.position.hasContentDimensions;
            attempt++) {
          final Rect? current = TourTargets.globalRect(step.target);
          final double viewportHeight = context.size?.height ?? 0;
          if (current != null &&
              current.top < viewportHeight - 24 &&
              current.bottom > 24) {
            break;
          }
          scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
          WidgetsBinding.instance.scheduleFrame();
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted || generation != _generation) {
            return;
          }
        }
      }
    }
    // 等下一帧布局（尤其是 ensureVisible 的 jumpTo 之后）完成再量取。
    // 显式 scheduleFrame：动画结束后可能没有别的待绘制帧，只挂
    // addPostFrameCallback 会一直等不到执行，箭头就消失了。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && generation == _generation) {
        _measureTarget();
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _measureTarget() {
    final Size size = context.size ?? MediaQuery.sizeOf(context);
    final Rect? global = TourTargets.globalRect(_tourSteps[_index].target);
    if (global == null || global.isEmpty) {
      setState(() => _targetRect = null);
      return;
    }
    final Rect visible = Rect.fromLTRB(
      global.left.clamp(0.0, size.width).toDouble(),
      global.top.clamp(0.0, size.height).toDouble(),
      global.right.clamp(0.0, size.width).toDouble(),
      global.bottom.clamp(0.0, size.height).toDouble(),
    );
    if (visible.width < 2 || visible.height < 2) {
      setState(() => _targetRect = null);
      return;
    }
    // 高亮框向外留 6px 呼吸边，但不超过屏幕边缘。
    final Rect padded = visible.inflate(6).intersect(
          Offset.zero & size,
        );
    setState(() => _targetRect = padded);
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
    final _TourStep step = _tourSteps[_index];
    return Material(
      key: const ValueKey<String>('guide.tour.overlay'),
      type: MaterialType.transparency,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Size screen = Size(constraints.maxWidth, constraints.maxHeight);
          final Rect? target = _targetRect;
          final double cardW =
              math.min(390.0, math.max(0.0, screen.width - 24.0));
          final double cardH =
              math.min(320.0, math.max(0.0, screen.height - 24.0));
          final Rect cardRect = _placeCard(target, screen, cardW, cardH);
          final bool last = _index == _tourSteps.length - 1;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: CustomPaint(
                    key: const ValueKey<String>('guide.tour.scrim'),
                    painter: _TourScrimPainter(hole: target),
                  ),
                ),
                if (target != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        key: const ValueKey<String>('guide.tour.arrow'),
                        painter: _TourArrowPainter(
                          target: target,
                          card: cardRect,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: cardRect.left,
                  top: cardRect.top,
                  width: cardW,
                  height: cardH,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder:
                        (Widget child, Animation<double> animation) =>
                            FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.025),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: _TourCard(
                      key: ValueKey<int>(_index),
                      index: _index,
                      total: _tourSteps.length,
                      last: last,
                      targetAvailable: target != null,
                      revealAssistant: step.revealAssistant,
                      palette: p,
                      onNext: _next,
                      onPrev: _prev,
                      onSkip: _finish,
                      onClose: _finish,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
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
    required this.targetAvailable,
    required this.revealAssistant,
    required this.palette,
    required this.onNext,
    required this.onPrev,
    required this.onSkip,
    required this.onClose,
  });

  final int index;
  final int total;
  final bool last;
  final bool targetAvailable;
  final bool revealAssistant;
  final AppPalette palette;
  final VoidCallback onNext;
  final VoidCallback onPrev;
  final VoidCallback onSkip;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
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
