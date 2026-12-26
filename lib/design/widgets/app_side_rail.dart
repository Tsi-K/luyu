import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../tokens.dart';
import 'app_chrome.dart';
import 'placeholders.dart';

/// 桌面 / 横屏平板的左侧导航栏：品牌、四个学习入口与一句学习鼓励。
///
/// 手机宽度下不创建它；由 [AppShell] 根据视口断点切换为底部导航。
/// 桌面宽屏可由右上角按钮收起为仅图标的窄栏（[collapsed]），把更多宽度
/// 还给正文。滚动仅作为极矮窗口的兜底，且不绘制常驻滚动条：常规高度下
/// 内容恰好铺满视口，不会出现一根贯穿整条侧栏的长滑条。
class AppSideRail extends StatefulWidget {
  const AppSideRail({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    this.collapsed = false,
    this.onToggle,
  });

  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final bool collapsed;
  final VoidCallback? onToggle;

  @override
  State<AppSideRail> createState() => _AppSideRailState();
}

/// 宽度与内容一起过渡：先收窄再交叉淡入图标栏，反之亦然。
///
/// 用 [OverflowBox] 固定两种内容各自的排版宽度，动画中途不会让标题反复换行或抖动；
/// 当系统开启「减弱动态效果」时时长归零，直接落到目标宽度。
class _AppSideRailState extends State<AppSideRail> {
  @override
  Widget build(BuildContext context) {
    final Duration motion = AppMotion.resolve(context, AppMotion.slow);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: widget.collapsed ? 1.0 : 0.0),
      duration: motion,
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double t, Widget? _) {
        final double progress = t.clamp(0.0, 1.0);
        final bool collapsed = progress >= 0.5;
        final double width = lerpDouble(
          AppLayout.sideRailWidth,
          AppLayout.sideRailCollapsedWidth,
          progress,
        )!;
        final double opacity = collapsed
            ? ((progress - 0.5) * 2).clamp(0.0, 1.0)
            : ((0.5 - progress) * 2).clamp(0.0, 1.0);
        final double contentWidth = collapsed
            ? AppLayout.sideRailCollapsedWidth
            : AppLayout.sideRailWidth;
        return SizedBox(
          width: width,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: contentWidth,
              maxWidth: contentWidth,
              child: Opacity(
                opacity: opacity,
                child: _AppSideRailBody(
                  items: widget.items,
                  currentIndex: widget.currentIndex,
                  onSelect: widget.onSelect,
                  collapsed: collapsed,
                  onToggle: widget.onToggle,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AppSideRailBody extends StatelessWidget {
  const _AppSideRailBody({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    this.collapsed = false,
    this.onToggle,
  });

  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final bool collapsed;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    // 收起态保持原来的窄栏内距。展开态给胶囊轨道让出托盘左右各 10px，
    // 这样 204px 的长词胶囊仍完整落在暖纸托盘内；品牌、分组题、提醒与
    // 标语各自补回原来的缩进，视觉位置不变。
    final EdgeInsets padding = collapsed
        ? const EdgeInsets.fromLTRB(8, 16, 8, 12)
        : const EdgeInsets.fromLTRB(10, AppSpace.xl, 10, AppSpace.lg);
    final double radius = collapsed ? 26 : 30;
    // 外层仍是侧栏约定的 232 / 76 总宽，只把底色让给纸面；内层珍贵程度更高：
    // 一块真正带圆角、奶白描边与纸影的托盘，像手机底栏的长版，而非贴边灰条。
    return Container(
      width: collapsed
          ? AppLayout.sideRailCollapsedWidth
          : AppLayout.sideRailWidth,
      color: p.canvas,
      padding: const EdgeInsets.all(4),
      child: DecoratedBox(
        key: const ValueKey<String>('sideRail.tray'),
        decoration: BoxDecoration(
          color: p.surfaceRaised,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: p.lineSoft, width: AppStroke.hair),
          boxShadow: AppShadow.of(context, level: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius - 1),
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              right: false,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double minContentHeight =
                      constraints.maxHeight > padding.vertical
                          ? constraints.maxHeight - padding.vertical
                          : 0;
                  return ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(
                      scrollbars: false,
                      overscroll: false,
                    ),
                    child: SingleChildScrollView(
                      key: const Key('sideRail.scroll'),
                      padding: padding,
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: minContentHeight),
                        child: IntrinsicHeight(
                          child: collapsed
                              ? _buildCollapsed(context)
                              : _buildExpanded(context),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpanded(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 8, right: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const BrandMark(size: 38),
              const SizedBox(width: AppSpace.sm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      context.t('app.name'),
                      style: context.tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.t('app.subtitle'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                        fontSize: 10.5,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
              _RailToggleButton(
                collapsed: false,
                onToggle: onToggle ?? () {},
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.sm + 12),
          child: Text(
            context.t('nav.railLabel').toUpperCase(),
            style: AppType.eyebrow(p),
          ),
        ),
        // 比旧版少 5px 的留白，让五行 54px 的胶囊稳定停在声明行内；
        // 最后一行中心仍在默认阿游主动气泡上沿之上，不会挡住「我的」。
        const SizedBox(height: AppSpace.md - 5),
        _RailItems(
          items: items,
          currentIndex: currentIndex,
          onSelect: onSelect,
          collapsed: false,
          availableWidth: AppLayout.sideRailWidth - 8 - 10 - 10,
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.only(left: 8, right: 4),
          child: _RailNote(compact: false),
        ),
        const SizedBox(height: AppSpace.md),
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.sm + 12),
          child: Text(
            context.t('app.tagline'),
            key: const ValueKey<String>('sideRail.tagline'),
            style: context.tt.labelSmall?.copyWith(
              color: p.inkMuted,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCollapsed(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        const BrandMark(size: 36),
        const SizedBox(height: AppSpace.sm),
        _RailToggleButton(
          collapsed: true,
          onToggle: onToggle ?? () {},
        ),
        const SizedBox(height: AppSpace.lg),
        _RailItems(
          items: items,
          currentIndex: currentIndex,
          onSelect: onSelect,
          collapsed: true,
          availableWidth: AppLayout.sideRailCollapsedWidth - 8 - 8 - 8,
        ),
        const Spacer(),
        _RailNote(compact: true),
      ],
    );
  }
}

class _RailToggleButton extends StatelessWidget {
  const _RailToggleButton({
    required this.collapsed,
    required this.onToggle,
  });

  final bool collapsed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String label =
        context.t(collapsed ? 'nav.railExpand' : 'nav.railCollapse');
    return IconButton(
      key: const Key('sideRail.toggle'),
      tooltip: label,
      onPressed: onToggle,
      iconSize: 20,
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        // 低存在感：无底色的小号弱化图标，悬停才出现很轻的提示底。
        backgroundColor: Colors.transparent,
        foregroundColor: p.inkMuted,
        focusColor: Colors.transparent,
        hoverColor: fade(p.primary, 0.06),
        highlightColor: fade(p.primary, 0.08),
        padding: EdgeInsets.zero,
        minimumSize: const Size(32, 32),
        fixedSize: const Size(32, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
      icon: Icon(
        collapsed ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
      ),
    );
  }
}

class _RailNote extends StatelessWidget {
  const _RailNote({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (compact) {
      final String note = context.t('nav.railNote');
      return Tooltip(
        message: note,
        excludeFromSemantics: true,
        child: Semantics(
          label: note,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(
              Icons.lightbulb_outline_rounded,
              size: 18,
              color: p.primary,
            ),
          ),
        ),
      );
    }
    return Container(
      key: const ValueKey<String>('sideRail.note'),
      width: double.infinity,
      // 紧凑单行高度：桌面默认阿游浮标停在整块提醒上方，提醒变矮后与
      // 浮标底边至少留出 8px 呼吸，而不是让托盘边缘擦到最后一格文字。
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.lightbulb_outline_rounded,
            size: 15,
            color: p.primary,
          ),
          const SizedBox(width: AppSpace.xs),
          Expanded(
            child: Text(
              context.t('nav.railNote'),
              style: context.tt.labelSmall?.copyWith(
                color: p.inkSecondary,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 桌面「伸缩胶囊」：展开时一条宽的实色胶囊，未选中项是看得见的暖纸小票。
///
/// 点击新栏目时同一枚胶囊分三段行动：先横向收拢成图标核，再沿纵轴滑到
/// 新一行，到站后按目标标签的实测宽度重新向两边展开。宽度由文字逐字计算，
/// 而不是写死一个选中宽度；所有颜色只取自主题角色。
const double _railRowHeight = 54;
const double _railRowGap = 0;
const double _railActiveHeight = 54;
const double _railInactiveWidth = 64;
const double _railInactiveHeight = 44;
const double _railHoverWidth = 78;
const double _railCompactCoreWidth = 64;
const double _railMinActiveWidth = 156;
const double _railMaxActiveWidth = 204;
const double _railContractMs = 125;
const double _railTravelMs = 225;
const double _railExpandMs = 285;
const double _railStretchTotalMs =
    _railContractMs + _railTravelMs + _railExpandMs;
const Duration _railStretchDuration = Duration(milliseconds: 635);
const Curve _railContractCurve = Cubic(0.4, 0.0, 0.2, 1.0);
const Curve _railTravelCurve = Cubic(0.4, 0.0, 0.2, 1.0);
const Curve _railExpandCurve = Cubic(0.2, 1.0, 0.3, 1.0);

// 收起为 76px 图标栏时保留既有行距；选中项缩成主题色图标核，未选中项
// 也是暖纸小票，展开收起来回不会跳动或挤到正文。
const double _railCompactActiveWidth = 56;
const double _railCompactInactiveWidth = 44;
const double _railCompactHeight = 48;
const double _railCompactInactiveHeight = 44;
const double _railCompactGap = 4;

TextStyle _stretchRailLabelStyle(BuildContext context, {Color? color}) {
  return (context.tt.labelLarge ?? const TextStyle()).copyWith(
    color: color,
    fontSize: 14.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
    height: 1.15,
  );
}

double _measureRailLabel(BuildContext context, String label) {
  if (label.isEmpty) {
    return 0;
  }
  final TextPainter painter = TextPainter(
    text: TextSpan(text: label, style: _stretchRailLabelStyle(context)),
    maxLines: 1,
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
  )..layout();
  final double width = painter.width;
  painter.dispose();
  return width;
}

double _railExpandedActiveWidth(
  BuildContext context,
  String label,
  double available,
) {
  // 图标 22 + 间隔 8 + 真实文字宽 + 两侧留白 112。中文两字约 170px；
  // 英文较长词按实测增长，托盘内上限 204px；大字号不撑出托盘。
  final double measured = _measureRailLabel(context, label);
  final double desired = math.max(
    _railMinActiveWidth,
    measured.ceilToDouble() + 142,
  );
  final double lower = math.min(_railMinActiveWidth, available);
  final double upper = math.min(_railMaxActiveWidth, available);
  return desired.clamp(lower, upper);
}

class _RailGeometry {
  const _RailGeometry({
    required this.width,
    required this.top,
    required this.height,
  });

  final double width;
  final double top;
  final double height;
}

enum _RailPhase { contract, travel, expand }

class _RailFrame {
  const _RailFrame({
    required this.width,
    required this.top,
    required this.color,
    required this.label,
    required this.labelFactor,
    required this.textColor,
    required this.phase,
  });

  final double width;
  final double top;
  final Color color;
  final String label;
  final double labelFactor;
  final Color textColor;
  final _RailPhase phase;
}

/// 侧栏导航：底层是五个可见、可点击的暖纸小票，上层是一枚确会改变宽窄的
/// 主题色滚动胶囊。控件状态外只保留原有 [items]/[currentIndex]/[onSelect]。
class _RailItems extends StatefulWidget {
  const _RailItems({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    required this.collapsed,
    required this.availableWidth,
  });

  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final bool collapsed;
  final double availableWidth;

  @override
  State<_RailItems> createState() => _RailItemsState();
}

class _RailItemsState extends State<_RailItems>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _initialized = false;
  int _toIndex = 0;
  bool _modeCollapsed = false;
  double _modeAvailableWidth = 0;

  double _startWidth = 0;
  double _compactWidth = 0;
  double _endWidth = 0;
  double _startTop = 0;
  double _endTop = 0;
  double _startLabelWidth = 0;
  double _endLabelWidth = 0;
  double _startLabelFactor = 1;
  Color _startColor = Colors.transparent;
  Color _endColor = Colors.transparent;
  Color _startForeground = Colors.transparent;
  Color _endForeground = Colors.transparent;
  String _startLabel = '';
  String _toLabel = '';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _railStretchDuration,
      value: 1,
    );
    // Web / 新装首次启动时，中文字体的真实字宽可能比首帧晚到一步。首帧量到
    // 的旧宽度若停在最小宽度，会把「首页」裁掉一半；系统字体一就绪就重新
    // 测量并在停稳状态落到真实宽度。动画中不打断当前几何。
    PaintingBinding.instance.systemFonts.addListener(_refreshRestOnFonts);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshRestOnFonts());
  }

  @override
  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_refreshRestOnFonts);
    _controller.dispose();
    super.dispose();
  }

  void _refreshRestOnFonts() {
    if (!mounted || _controller.isAnimating || widget.items.isEmpty) {
      return;
    }
    final int safe = widget.currentIndex.clamp(0, widget.items.length - 1);
    final AppPalette p = context.palette;
    if (_initialized && !_matchesRest(context, p, safe)) {
      setState(() => _snapTo(context, p, safe));
    }
  }

  Color _activeColor(AppPalette p, int index) {
    final AppFizzTheme? fizz = p.fizz;
    return fizz?.pop(index) ?? p.primary;
  }

  Color _activeForeground(AppPalette p, int index) {
    final AppFizzTheme? fizz = p.fizz;
    return fizz?.onPop(index) ?? p.onPrimary;
  }

  _RailGeometry _geometryFor(BuildContext context, int index) {
    final int safe = index.clamp(0, widget.items.length - 1);
    final double available = widget.availableWidth;
    if (widget.collapsed) {
      final double stride = _railCompactHeight + _railCompactGap;
      return _RailGeometry(
        width: math.min(_railCompactActiveWidth, available),
        top: safe * stride,
        height: _railCompactHeight,
      );
    }
    final double stride = _railRowHeight + _railRowGap;
    final double width = _railExpandedActiveWidth(
      context,
      widget.items[safe].label,
      available,
    );
    return _RailGeometry(
      width: width,
      top: safe * stride + (_railRowHeight - _railActiveHeight) / 2,
      height: _railActiveHeight,
    );
  }

  void _snapTo(BuildContext context, AppPalette p, int index) {
    final int safe = index.clamp(0, widget.items.length - 1);
    final _RailGeometry geometry = _geometryFor(context, safe);
    final Color color = _activeColor(p, safe);
    final Color foreground = _activeForeground(p, safe);
    final double measured = _measureRailLabel(context, widget.items[safe].label);
    _toIndex = safe;
    _modeCollapsed = widget.collapsed;
    _modeAvailableWidth = widget.availableWidth;
    _startWidth = geometry.width;
    _compactWidth = math.min(_railCompactCoreWidth, widget.availableWidth);
    _endWidth = geometry.width;
    _startTop = geometry.top;
    _endTop = geometry.top;
    _startLabelWidth = measured;
    _endLabelWidth = measured;
    _startLabelFactor = 1;
    _startColor = color;
    _endColor = color;
    _startForeground = foreground;
    _endForeground = foreground;
    _startLabel = widget.items[safe].label;
    _toLabel = widget.items[safe].label;
    _controller.stop();
    _controller.value = 1;
  }

  bool _matchesRest(BuildContext context, AppPalette p, int safe) {
    if (_toIndex != safe ||
        _modeCollapsed != widget.collapsed ||
        _modeAvailableWidth != widget.availableWidth) {
      return false;
    }
    final _RailGeometry geometry = _geometryFor(context, safe);
    return _endWidth == geometry.width &&
        _endTop == geometry.top &&
        _endColor == _activeColor(p, safe) &&
        _endForeground == _activeForeground(p, safe) &&
        _toLabel == widget.items[safe].label;
  }

  void _beginFromCurrent(
    BuildContext context,
    AppPalette p,
    int target,
    Duration motion,
  ) {
    // Start every new click from what is really on screen. A quick second tap
    // mid-flight contracts from the current width without snapping back to an
    // old rest silhouette first.
    final _RailFrame rendered = _frameAt(_controller.value);
    _startWidth = rendered.width;
    _startTop = rendered.top;
    _startColor = rendered.color;
    _startLabel = rendered.label;
    _startLabelFactor = rendered.labelFactor;
    _startLabelWidth = rendered.phase == _RailPhase.contract
        ? _startLabelWidth
        : _endLabelWidth;
    _startForeground = rendered.textColor;

    final _RailGeometry geometry = _geometryFor(context, target);
    _endWidth = geometry.width;
    _endTop = geometry.top;
    _endColor = _activeColor(p, target);
    _endForeground = _activeForeground(p, target);
    _endLabelWidth = _measureRailLabel(context, widget.items[target].label);
    _toLabel = widget.items[target].label;
    _compactWidth = math.min(_railCompactCoreWidth, widget.availableWidth);
    _toIndex = target;
    _modeCollapsed = widget.collapsed;
    _modeAvailableWidth = widget.availableWidth;
    _controller.duration = motion;
    _controller.forward(from: 0);
  }

  _RailFrame _frameAt(double value) {
    final double contractEnd = _railContractMs / _railStretchTotalMs;
    final double travelEnd =
        (_railContractMs + _railTravelMs) / _railStretchTotalMs;
    final double t = value.clamp(0.0, 1.0);
    if (t < contractEnd) {
      final double u = _railContractCurve
          .transform((t / contractEnd).clamp(0.0, 1.0))
          .clamp(0.0, 1.0);
      return _RailFrame(
        width: lerpDouble(_startWidth, _compactWidth, u)!,
        top: _startTop,
        color: _startColor,
        label: _startLabel,
        labelFactor: (_startLabelFactor * (1 - u)).clamp(0.0, 1.0),
        textColor: _startForeground,
        phase: _RailPhase.contract,
      );
    }
    if (t < travelEnd) {
      final double u = _railTravelCurve
          .transform(((t - contractEnd) / (travelEnd - contractEnd))
              .clamp(0.0, 1.0))
          .clamp(0.0, 1.0);
      return _RailFrame(
        width: _compactWidth,
        top: lerpDouble(_startTop, _endTop, u)!,
        color: Color.lerp(_startColor, _endColor, u)!,
        label: _toLabel,
        labelFactor: 0,
        textColor: _endForeground,
        phase: _RailPhase.travel,
      );
    }
    final double u = _railExpandCurve
        .transform(((t - travelEnd) / (1 - travelEnd)).clamp(0.0, 1.0))
        .clamp(0.0, 1.0);
    return _RailFrame(
      width: lerpDouble(_compactWidth, _endWidth, u)!,
      top: _endTop,
      color: _endColor,
      label: _toLabel,
      labelFactor: u.clamp(0.0, 1.0),
      textColor: _endForeground,
      phase: _RailPhase.expand,
    );
  }

  @override
  void didUpdateWidget(covariant _RailItems oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.isEmpty || !_initialized) {
      return;
    }
    final int safe = widget.currentIndex.clamp(0, widget.items.length - 1);
    final AppPalette p = context.palette;
    if (_modeCollapsed != widget.collapsed ||
        _modeAvailableWidth != widget.availableWidth) {
      _snapTo(context, p, safe);
      return;
    }
    if (safe != _toIndex) {
      final Duration motion = AppMotion.resolve(context, _railStretchDuration);
      if (motion == Duration.zero) {
        _snapTo(context, p, safe);
      } else {
        _beginFromCurrent(context, p, safe, motion);
      }
      return;
    }
    if (!_controller.isAnimating && !_matchesRest(context, p, safe)) {
      _snapTo(context, p, safe);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const SizedBox.shrink();
    }
    final AppPalette p = context.palette;
    final int safeIndex = widget.currentIndex.clamp(0, widget.items.length - 1);
    if (!_initialized) {
      _snapTo(context, p, safeIndex);
      _initialized = true;
    } else if (!_controller.isAnimating &&
        !_matchesRest(context, p, safeIndex)) {
      _snapTo(context, p, safeIndex);
    }

    final double available = widget.availableWidth;
    final bool expanded = !widget.collapsed;
    final double rowHeight =
        expanded ? _railRowHeight : _railCompactHeight;
    final double rowGap = expanded ? _railRowGap : _railCompactGap;
    final double stride = rowHeight + rowGap;
    final double height =
        widget.items.length * rowHeight + (widget.items.length - 1) * rowGap;
    final _RailGeometry activeGeometry = _geometryFor(context, safeIndex);
    final double inactiveWidth = math.min(
      expanded ? _railInactiveWidth : _railCompactInactiveWidth,
      available,
    );
    final double inactiveHeight =
        expanded ? _railInactiveHeight : _railCompactInactiveHeight;
    final double hoverWidth = math.min(_railHoverWidth, available);
    final double runnerHeight =
        expanded ? _railActiveHeight : _railCompactHeight;

    return SizedBox(
      width: available,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          for (int i = 0; i < widget.items.length; i++)
            Positioned(
              left: 0,
              right: 0,
              top: i * stride,
              height: rowHeight,
              child: Center(
                child: _SideRailItem(
                  // 选中状态一变就换一把 State 钥匙：小票直接以最终 64×44
                  // 或收起隐身的状态出现。几何伸缩只由上方那枚滚动胶囊承担，
                  // 底层不再隐式补间出半透明大残影。
                  key: ValueKey<String>(
                    'sideRail.entry.$i.${i == safeIndex}',
                  ),
                  index: i,
                  item: widget.items[i],
                  active: i == safeIndex,
                  width: i == safeIndex ? activeGeometry.width : inactiveWidth,
                  height: i == safeIndex ? activeGeometry.height : inactiveHeight,
                  hoverWidth: hoverWidth,
                  collapsed: !expanded,
                  onTap: () => widget.onSelect(i),
                ),
              ),
            ),
          AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? _) {
              final _RailFrame frame = _frameAt(_controller.value);
              final double factor = frame.labelFactor.clamp(0.0, 1.0);
              // 收起为图标栏时没有文字空间：选中项保持一枚主题色图标核，
              // 展开侧栏后宽胶囊才从核向两侧抽出名称。
              final bool showLabel = expanded && factor > 0.001;
              final double labelWidth = frame.phase == _RailPhase.contract
                  ? _startLabelWidth
                  : _endLabelWidth;
              return Positioned(
                left: (available - frame.width) / 2,
                top: frame.top,
                width: frame.width,
                height: runnerHeight,
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: const ValueKey<String>('sideRail.highlight'),
                    decoration: BoxDecoration(
                      color: frame.color,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: fade(p.shadow, p.isDark ? 0.30 : 0.17),
                          blurRadius: 13,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: Row(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          AnimatedSwitcher(
                            duration: AppMotion.resolve(context, AppMotion.fast),
                            switchInCurve: AppMotion.enter,
                            switchOutCurve: AppMotion.exit,
                            transitionBuilder: (
                              Widget child,
                              Animation<double> animation,
                            ) {
                              return FadeTransition(
                                opacity: animation,
                                child: child,
                              );
                            },
                            child: Icon(
                              widget.items[_toIndex].activeIcon,
                              key: ValueKey<int>(_toIndex),
                              size: 22,
                              color: _endForeground,
                            ),
                          ),
                          if (showLabel) ...<Widget>[
                            SizedBox(width: AppSpace.sm * factor),
                            ClipRect(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                widthFactor: factor,
                                child: SizedBox(
                                  width: labelWidth,
                                  child: Text(
                                    frame.label,
                                    key: ValueKey<String>(
                                      'sideRail.label.$_toIndex',
                                    ),
                                    maxLines: 1,
                                    softWrap: false,
                                    style: _stretchRailLabelStyle(
                                      context,
                                      color: frame.textColor,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SideRailItem extends StatefulWidget {
  const _SideRailItem({
    super.key,
    required this.index,
    required this.item,
    required this.active,
    required this.width,
    required this.height,
    required this.hoverWidth,
    required this.onTap,
    this.collapsed = false,
  });

  final int index;
  final AppNavItem item;
  final bool active;
  final double width;
  final double height;
  final double hoverWidth;
  final VoidCallback onTap;
  final bool collapsed;

  @override
  State<_SideRailItem> createState() => _SideRailItemState();
}

class _SideRailItemState extends State<_SideRailItem> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool active = widget.active;
    final Duration widthMotion = AppMotion.resolve(context, AppMotion.slow);
    final Duration scaleMotion = AppMotion.resolve(context, AppMotion.fast);
    final AppFizzTheme? fizz = p.fizz;
    final Color accent = fizz?.pop(widget.index) ?? p.primary;
    final Color foreground = fizz?.onPop(widget.index) ?? p.onPrimary;
    final Color restChip = p.surfaceMuted;
    final Color hoverChip = Color.alphaBlend(
      fade(accent, p.isDark ? 0.20 : 0.14),
      restChip,
    );
    final double displayedWidth =
        active ? widget.width : (_hovered ? widget.hoverWidth : widget.width);

    return Semantics(
      button: true,
      selected: active,
      label: widget.item.label,
      child: Tooltip(
        message: widget.item.label,
        excludeFromSemantics: true,
        waitDuration: const Duration(milliseconds: 500),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() {
            _hovered = false;
            _pressed = false;
          }),
          child: AnimatedContainer(
            key: ValueKey<String>('sideRail.surface.${widget.index}'),
            duration: widthMotion,
            curve: AppMotion.emphasized,
            width: displayedWidth,
            height: widget.height,
            decoration: BoxDecoration(
              color: active
                  ? Colors.transparent
                  : (_hovered ? hoverChip : restChip),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: active
                  ? null
                  : Border.all(
                      color: p.lineSoft,
                      width: AppStroke.hair,
                    ),
              boxShadow: active
                  ? null
                  : <BoxShadow>[
                      BoxShadow(
                        color: fade(p.shadow, p.isDark ? 0.22 : 0.10),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: ValueKey<String>('sideRail.item.${widget.index}'),
                onTap: widget.onTap,
                onHighlightChanged: (bool value) =>
                    setState(() => _pressed = value),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                splashColor: fade(accent, 0.08),
                highlightColor: fade(accent, 0.05),
                focusColor: Colors.transparent,
                hoverColor: Colors.transparent,
                child: AnimatedScale(
                  scale: _pressed ? 0.97 : (_hovered && !active ? 1.03 : 1.0),
                  duration: scaleMotion,
                  curve: AppMotion.enter,
                  child: Opacity(
                    key: ValueKey<String>('sideRail.chip.${widget.index}'),
                    opacity: active ? 0 : 1,
                    child: Center(
                      child: Icon(
                        widget.item.icon,
                        key: ValueKey<String>(
                          'sideRail.icon.${widget.index}.off',
                        ),
                        size: 22,
                        color: active ? foreground : accent,
                      ),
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
}
