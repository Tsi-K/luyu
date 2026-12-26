import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../app_density.dart';
import '../tokens.dart';
import 'app_button.dart';
import 'fizz_decor.dart';

/// 根据左侧标题实际占用的宽度与剩余空间，按需构建顶栏右侧动作。
///
/// [maxActionsWidth] 是右侧所有动作可用的最大宽度（已扣除内边距、返回键、
/// 标题实际宽度与最小间距）；实现方应按此宽度决定显示多少动作。
typedef AppTopBarActionsBuilder = Widget Function(
  BuildContext context,
  double maxActionsWidth,
);

/// 顶部栏。不用 AppBar，是为了完全掌控高度、字距与分隔线——
/// 顶部栏是「专业感」最先被看见的地方。
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    this.title,
    this.subtitle,
    this.eyebrow,
    this.back = false,
    this.actions,
    this.actionsBuilder,
    this.onBack,
    this.border = true,
    this.transparent = false,
    this.maxWidth = AppLayout.contentMaxWidth,
  }) : assert(
          actions == null || actionsBuilder == null,
          'actions 与 actionsBuilder 只能二选一',
        );

  final String? title;
  final String? subtitle;
  final String? eyebrow;
  final bool back;
  final List<Widget>? actions;

  /// 响应式动作区：按标题实际宽度与可用空间动态决定显示多少入口。
  /// 未提供时仍按原来的固定 [actions] 渲染，不影响其他页面。
  final AppTopBarActionsBuilder? actionsBuilder;
  final VoidCallback? onBack;
  final bool border;
  final bool transparent;
  final double maxWidth;

  TextStyle? _titleStyle(BuildContext context) =>
      subtitle == null ? context.tt.headlineSmall : context.tt.titleLarge;

  double _measureLineWidth(
    BuildContext context,
    String text,
    TextStyle? style,
  ) {
    if (text.isEmpty) {
      return 0;
    }
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  /// 姓名（含上方眉题与副标题）按当前字体、字号、系统文字缩放后实际需要
  /// 的宽度；不依赖写死的宽度断点。
  double _naturalTitleWidth(BuildContext context) {
    final AppPalette p = context.palette;
    double width = 0;
    if (eyebrow != null) {
      width = math.max(
        width,
        _measureLineWidth(
          context,
          eyebrow!.toUpperCase(),
          AppType.eyebrow(p),
        ),
      );
    }
    if (title != null) {
      width = math.max(
        width,
        _measureLineWidth(context, title!, _titleStyle(context)),
      );
    }
    if (subtitle != null) {
      width = math.max(
        width,
        _measureLineWidth(context, subtitle!, context.tt.bodySmall),
      );
    }
    // 向上取整再留出一点余量，避免亚像素舍入让标题刚好少 1px 被省略。
    return width.ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final bool isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    // 手机端返回键热区 40→44，仍保持顶栏紧凑；桌面保持 40。
    final double leadSize = density.compact ? 44 : 40;
    final Widget? lead = back
        ? AppIconButton(
            icon: isIOS
                ? Icons.arrow_back_ios_new_rounded
                : Icons.arrow_back_rounded,
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            tooltip: context.t('common.backButton'),
            size: leadSize,
          )
        : null;

    return Container(
      decoration: BoxDecoration(
        color: transparent ? Colors.transparent : p.canvas,
        border: border
            ? Border(
                bottom: BorderSide(color: p.lineSoft, width: AppStroke.hair))
            : null,
      ),
      child: Stack(
        children: <Widget>[
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Padding(
                  // 左右内边距与正文完全一致：没有返回键时，标题左边界 == 正文左边界。
                  padding: EdgeInsets.fromLTRB(
                    density.pagePadding,
                    density.topBarVertical,
                    density.pagePadding,
                    density.topBarVertical,
                  ),
                  child: LayoutBuilder(
                    builder:
                        (BuildContext context, BoxConstraints constraints) {
                      Widget? trailing;
                      if (actions != null) {
                        trailing = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: actions!,
                        );
                      } else if (actionsBuilder != null) {
                        // 返回键宽 40 + 间距 4；标题自然宽度按真实文本测量。
                        final double leadWidth =
                            lead == null ? 0 : leadSize + AppSpace.xs;
                        final double maxActionsWidth = math.max(
                          0,
                          constraints.maxWidth -
                              leadWidth -
                              _naturalTitleWidth(context) -
                              AppSpace.sm,
                        );
                        trailing = actionsBuilder!(context, maxActionsWidth);
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          if (lead != null) lead,
                          if (lead != null) const SizedBox(width: AppSpace.xs),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                if (eyebrow != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 2),
                                    child: Text(
                                      eyebrow!.toUpperCase(),
                                      style: AppType.eyebrow(p),
                                    ),
                                  ),
                                if (title != null)
                                  Text(
                                    title!,
                                    key: const ValueKey<String>(
                                      'appTopBar.title',
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _titleStyle(context),
                                  ),
                                if (subtitle != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 1),
                                    child: Text(
                                      subtitle!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.tt.bodySmall,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (trailing != null) trailing,
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          if (p.isFizz && border)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FizzGradientBar(),
            ),
        ],
      ),
    );
  }
}

/// 底部导航栏数据项。
class AppNavItem {
  const AppNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// 底部导航：主题色「伸缩标签」。
///
/// 五个入口永远固定顺序。未选中时只露圆润图标；选中项在圆角托盘内抽成一枚
/// 实色药丸，并把图标和文字一起居中排开。切换时不是旧高亮淡出、新高亮淡入，
/// 而是同一枚药丸沿托盘移向新栏目，宽度随新标签实际字宽伸缩；旧项缩回成图标。
/// 颜色全由当前色板决定：经典主题用品牌主色，汽水主题用该栏目的汽水色。
class AppBottomNav extends StatefulWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  State<AppBottomNav> createState() => _AppBottomNavState();
}

/// 手机伸缩标签的统一尺寸；桌面索引在自身文件里使用同源的纵向节奏。
const double _navTrayHeight = 66;
const double _navTrayMaxWidth = 520;
const double _navCapsuleHeight = 52;
const double _navCapsuleTop = (_navTrayHeight - _navCapsuleHeight) / 2;
const double _navIconSize = 22;
const double _navIconLabelGap = 7;
const double _navActiveMinWidth = 92;
const double _navInactiveMinWidth = 44;

/// 文字实际宽度必须与最终 Text 使用同一字体、字号、字距与系统缩放。
TextStyle _stretchNavLabelStyle(BuildContext context, {Color? color}) {
  return (context.tt.labelLarge ?? const TextStyle()).copyWith(
    color: color,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
    height: 1.1,
  );
}

class _AppBottomNavState extends State<AppBottomNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.slow,
    value: 1,
  );

  /// 上一次实际画出的几何（截断连点时从这里接着动，不会跳回或闪一下）。
  List<double>? _renderedWidths;
  Rect? _renderedRect;
  List<double> _fromWidths = const <double>[];
  Rect _fromRect = Rect.zero;
  List<double>? _toWidths;
  Rect? _toRect;
  Duration _lastMotion = AppMotion.slow;
  int? _lastIndex;

  @override
  void didUpdateWidget(covariant AppBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    final int oldIndex = oldWidget.items.isEmpty
        ? 0
        : oldWidget.currentIndex.clamp(0, oldWidget.items.length - 1);
    final int newIndex = widget.items.isEmpty
        ? 0
        : widget.currentIndex.clamp(0, widget.items.length - 1);
    if (_renderedWidths == null ||
        oldIndex == newIndex ||
        _renderedWidths!.length != widget.items.length) {
      return;
    }
    // 新胶囊的终点几何会在紧接着的 build 里根据最新约束计算。先把当前
    // 画面作为新一段动画的起点，旧胶囊就会从正在经过的位置继续伸过去。
    _fromWidths = List<double>.of(_renderedWidths!);
    _fromRect = _renderedRect!;
    _controller.duration = _lastMotion;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _measureLabel(BuildContext context, String label) {
    if (label.isEmpty) {
      return 0;
    }
    final TextPainter painter = TextPainter(
      text: TextSpan(text: label, style: _stretchNavLabelStyle(context)),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    )..layout();
    final double width = painter.width;
    painter.dispose();
    return width;
  }

  List<double> _targetWidths(
    BuildContext context,
    double available,
    int activeIndex,
  ) {
    final int count = widget.items.length;
    if (count == 1) {
      return <double>[available];
    }
    final double measured = _measureLabel(
      context,
      widget.items[activeIndex].label,
    );
    // 药丸的 34px 呼吸留白 + 图标与文字间真实间距。中文两字约 92px，
    // 英文 Progress / Challenges 或马来文长词会自然更宽，而不是所有语言
    // 被挤进同一个固定矩形再用 FittedBox 缩字。
    final double desired = math.max(
      _navActiveMinWidth,
      _navIconSize + _navIconLabelGap + measured.ceilToDouble() + 34,
    );
    final double maxForMinSlots =
        available - _navInactiveMinWidth * (count - 1);
    final double cap = math.min(available, math.max(80, maxForMinSlots));
    final double active = desired.clamp(math.min(80, cap), cap);
    final double inactive = (available - active) / (count - 1);
    final List<double> widths = List<double>.filled(count, inactive);
    widths[activeIndex] = active;
    // 让总和严格等于托盘内宽，避免浮点尾差让 Row 产生 0.01px 溢出。
    final double sum = widths.fold(0, (double a, double b) => a + b);
    widths[widths.length - 1] += available - sum;
    return widths;
  }

  Rect _capsuleRect(List<double> widths, int activeIndex) {
    double left = 0;
    for (int i = 0; i < activeIndex; i++) {
      left += widths[i];
    }
    return Rect.fromLTWH(
      left,
      _navCapsuleTop,
      widths[activeIndex],
      _navCapsuleHeight,
    );
  }

  bool _sameWidths(List<double> a, List<double> b) {
    if (a.length != b.length) {
      return false;
    }
    for (int i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > 0.01) {
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Duration motion = AppMotion.resolve(context, AppMotion.slow);
    _lastMotion = motion;
    return Container(
      width: double.infinity,
      color: p.canvas,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 9),
          // heightFactor: 1 让底部栏只取托盘这一行的高度；否则 Center 会
          // 吃掉 Scaffold 给底栏的全部纵向余量，把导航拉到整屏中央。
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _navTrayMaxWidth),
              child: SizedBox(
                width: double.infinity,
                height: _navTrayHeight,
                child: DecoratedBox(
                  key: const ValueKey<String>('bottomNav.tray'),
                  decoration: BoxDecoration(
                    color: p.surfaceRaised,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: p.lineSoft,
                      width: AppStroke.hair,
                    ),
                    boxShadow: AppShadow.of(context, level: 1),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(25),
                    child: LayoutBuilder(
                      builder:
                          (BuildContext context, BoxConstraints constraints) {
                        if (widget.items.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        final double available = constraints.maxWidth;
                        final int activeIndex = widget.currentIndex
                            .clamp(0, widget.items.length - 1);
                        final List<double> target = _targetWidths(
                          context,
                          available,
                          activeIndex,
                        );
                        final Rect targetRect = _capsuleRect(
                          target,
                          activeIndex,
                        );

                        if (_renderedWidths == null ||
                            _renderedWidths!.length != target.length) {
                          _fromWidths = target;
                          _fromRect = targetRect;
                          _toWidths = target;
                          _toRect = targetRect;
                        } else if (_controller.isAnimating) {
                          _toWidths = target;
                          _toRect = targetRect;
                        } else if (_lastIndex != activeIndex ||
                            !_sameWidths(_toWidths!, target) ||
                            _toRect != targetRect) {
                          // 首次排定、语言 / 字号 / 屏幕宽度改变时直接落位；
                          // 栏目切换已由 didUpdateWidget 启动旧画面 → 新目标。
                          _fromWidths = target;
                          _fromRect = targetRect;
                          _toWidths = target;
                          _toRect = targetRect;
                        }
                        _lastIndex = activeIndex;

                        final AppFizzTheme? fizz = p.fizz;
                        final Color capsuleColor =
                            fizz?.pop(activeIndex) ?? p.primary;
                        final Color capsuleForeground =
                            fizz?.onPop(activeIndex) ?? p.onPrimary;

                        return AnimatedBuilder(
                          animation: _controller,
                          builder: (BuildContext context, Widget? _) {
                            final double raw = _controller.value;
                            final double t = motion == Duration.zero
                                ? 1
                                : AppMotion.emphasized.transform(raw);
                            final List<double> current =
                                List<double>.generate(target.length, (int i) {
                              return _fromWidths[i] +
                                  (_toWidths![i] - _fromWidths[i]) * t;
                            });
                            final Rect rect = Rect.lerp(
                              _fromRect,
                              _toRect!,
                              t,
                            )!;
                            // 这是下一帧元素实际持有的几何，连点时从这里继续。
                            _renderedWidths = current;
                            _renderedRect = rect;
                            return Stack(
                              clipBehavior: Clip.none,
                              children: <Widget>[
                                Positioned(
                                  left: rect.left,
                                  top: rect.top,
                                  width: rect.width,
                                  height: rect.height,
                                  child: DecoratedBox(
                                    key: const ValueKey<String>(
                                      'bottomNav.highlight',
                                    ),
                                    decoration: BoxDecoration(
                                      color: capsuleColor,
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.pill),
                                      boxShadow: <BoxShadow>[
                                        BoxShadow(
                                          color: fade(
                                            p.shadow,
                                            p.isDark ? 0.32 : 0.18,
                                          ),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: List<Widget>.generate(
                                    widget.items.length,
                                    (int i) => SizedBox(
                                      width: current[i],
                                      height: _navTrayHeight,
                                      child: _BottomNavItem(
                                        item: widget.items[i],
                                        index: i,
                                        active: i == activeIndex,
                                        foreground: capsuleForeground,
                                        onTap: () => widget.onSelect(i),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                      },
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

class _BottomNavItem extends StatefulWidget {
  const _BottomNavItem({
    required this.item,
    required this.index,
    required this.active,
    required this.foreground,
    required this.onTap,
  });

  final AppNavItem item;
  final int index;
  final bool active;
  final Color foreground;
  final VoidCallback onTap;

  @override
  State<_BottomNavItem> createState() => _BottomNavItemState();
}

class _BottomNavItemState extends State<_BottomNavItem> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool active = widget.active;
    final Duration scaleMotion = AppMotion.resolve(context, AppMotion.fast);
    final Duration contentMotion = AppMotion.resolve(context, AppMotion.base);
    final AppFizzTheme? fizz = p.fizz;
    final Color accent = fizz?.pop(widget.index) ?? p.primary;
    final Color inactiveColor =
        fizz != null ? accent : (_hovered ? p.primary : p.inkSecondary);
    final Color activeForeground = widget.foreground;

    final Widget iconOff = Icon(
      widget.item.icon,
      key: ValueKey<String>('bottomNav.icon.${widget.index}.off'),
      size: _navIconSize,
      color: inactiveColor,
    );
    final Widget iconOn = Icon(
      widget.item.activeIcon,
      key: ValueKey<String>('bottomNav.icon.${widget.index}.on'),
      size: _navIconSize,
      color: activeForeground,
    );
    final Widget inactive = SizedBox(
      key: ValueKey<String>('bottomNav.rest.${widget.index}'),
      width: 44,
      height: _navCapsuleHeight,
      child: Center(child: iconOff),
    );
    final Widget activeContent = SizedBox(
      key: ValueKey<String>('bottomNav.stretch.${widget.index}'),
      height: _navCapsuleHeight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          iconOn,
          const SizedBox(width: _navIconLabelGap),
          Text(
            widget.item.label,
            key: ValueKey<String>('bottomNav.label.${widget.index}'),
            maxLines: 1,
            softWrap: false,
            style: _stretchNavLabelStyle(context, color: activeForeground),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      selected: active,
      label: widget.item.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: AnimatedContainer(
          key: ValueKey<String>('bottomNav.surface.${widget.index}'),
          duration: scaleMotion,
          curve: AppMotion.enter,
          decoration: BoxDecoration(
            color: !active && _hovered
                ? fade(accent, p.isDark ? 0.14 : 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: ValueKey<String>('bottomNav.item.${widget.index}'),
              onTap: widget.onTap,
              onHighlightChanged: (bool value) =>
                  setState(() => _pressed = value),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              focusColor: Colors.transparent,
              splashColor: fade(accent, 0.10),
              highlightColor: fade(accent, 0.05),
              hoverColor: Colors.transparent,
              child: AnimatedScale(
                scale: _pressed ? 0.96 : (_hovered && !active ? 1.035 : 1.0),
                duration: scaleMotion,
                curve: AppMotion.enter,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.center,
                    minWidth: 0,
                    maxWidth: double.infinity,
                    minHeight: 0,
                    maxHeight: double.infinity,
                    child: AnimatedSwitcher(
                      duration: contentMotion,
                      switchInCurve: AppMotion.enter,
                      switchOutCurve: AppMotion.exit,
                      child: active ? activeContent : inactive,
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
