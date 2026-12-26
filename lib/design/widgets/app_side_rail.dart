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
    final EdgeInsets padding = collapsed
        ? const EdgeInsets.fromLTRB(8, 16, 8, 12)
        : const EdgeInsets.fromLTRB(18, AppSpace.xl, 14, AppSpace.lg);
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
        Row(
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
        const SizedBox(height: AppSpace.xl),
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.sm + 4),
          child: Text(
            context.t('nav.railLabel').toUpperCase(),
            style: AppType.eyebrow(p),
          ),
        ),
        const SizedBox(height: AppSpace.md),
        _RailItems(
          items: items,
          currentIndex: currentIndex,
          onSelect: onSelect,
          collapsed: false,
          availableWidth: AppLayout.sideRailWidth - 8 - 18 - 14,
        ),
        const Spacer(),
        _RailNote(compact: false),
        const SizedBox(height: AppSpace.md),
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.sm + 4),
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

/// 桌面「伸缩标签」：手机把横向药丸抽长成字，桌面把每行从图标小票抽成横向药丸。
const double _railRowHeight = 48;
const double _railRowGap = 3;
const double _railExpandedMinWidth = 140;
const double _railInactiveWidth = 56;
const double _railCompactActiveWidth = 56;
const double _railCompactInactiveWidth = 44;
const double _railCompactHeight = 48;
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

/// 侧栏导航项 + 独立高亮层。
///
/// 展开时行高 / 行距固定为 48 / 3，所以图标所在行不会上下跳动；选中行的实色
/// 主题胶囊从 56px 图标宽向两侧抽到可容文字的实际宽度（约 140–192px）。切换
/// 时同一枚胶囊沿纵轴滑到新行，旧行缩回图标，新行把文字带出来。收起状态沿用
/// 同一材质，缩成 44 / 56px 的图标签。位置与宽度都只跟主题语义色走。
class _RailItems extends StatelessWidget {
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

  double _measureLabel(BuildContext context, String label) {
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

  double _expandedActiveWidth(
    BuildContext context,
    String label,
    double available,
  ) {
    // 图标 22 + 间隔 8 + 文字实测宽 + 留白 92；中文两字约 140px，英文
    // Challenges / 马来文 Kemajuan 会自然抽得更宽，极大字号时上限为托盘内宽。
    final double measured = _measureLabel(context, label);
    final double desired = math.max(
      _railExpandedMinWidth,
      measured.ceilToDouble() + 92,
    );
    return desired.clamp(math.min(_railExpandedMinWidth, available), available);
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Duration motion = AppMotion.resolve(context, AppMotion.slow);
    final AppFizzTheme? fizz = p.fizz;
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }
    final int safeIndex = currentIndex.clamp(0, items.length - 1);
    final double available = availableWidth;
    final double activeWidth = collapsed
        ? math.min(_railCompactActiveWidth, available)
        : _expandedActiveWidth(
            context,
            items[safeIndex].label,
            available,
          );
    final double rowHeight = collapsed ? _railCompactHeight : _railRowHeight;
    final double stride =
        rowHeight + (collapsed ? _railCompactGap : _railRowGap);
    final double height = items.length * rowHeight +
        (items.length - 1) * (collapsed ? _railCompactGap : _railRowGap);
    final AppFizzTheme? fizzTheme = fizz;
    final Color capsuleColor = fizzTheme?.pop(safeIndex) ?? p.primary;
    final double capsuleLeft = (available - activeWidth) / 2;
    return SizedBox(
      width: available,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          AnimatedPositioned(
            duration: motion,
            curve: AppMotion.emphasized,
            left: capsuleLeft,
            top: safeIndex * stride +
                (collapsed ? (rowHeight - _railCompactHeight) / 2 : 0),
            width: activeWidth,
            height: collapsed ? _railCompactHeight : _railRowHeight,
            child: DecoratedBox(
              key: const ValueKey<String>('sideRail.highlight'),
              decoration: BoxDecoration(
                color: capsuleColor,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: fade(p.shadow, p.isDark ? 0.32 : 0.16),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            ),
          ),
          for (int i = 0; i < items.length; i++)
            Positioned(
              left: 0,
              right: 0,
              top: i * stride,
              height: rowHeight,
              child: Center(
                child: _SideRailItem(
                  index: i,
                  item: items[i],
                  active: i == safeIndex,
                  width: i == safeIndex
                      ? activeWidth
                      : (collapsed
                          ? math.min(_railCompactInactiveWidth, available)
                          : math.min(_railInactiveWidth, available)),
                  height: rowHeight,
                  collapsed: collapsed,
                  onTap: () => onSelect(i),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SideRailItem extends StatefulWidget {
  const _SideRailItem({
    required this.index,
    required this.item,
    required this.active,
    required this.width,
    required this.height,
    required this.onTap,
    this.collapsed = false,
  });

  final int index;
  final AppNavItem item;
  final bool active;
  final double width;
  final double height;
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
    final bool collapsed = widget.collapsed;
    final bool emphasize = active || _hovered;
    final Duration widthMotion = AppMotion.resolve(context, AppMotion.slow);
    final Duration contentMotion = AppMotion.resolve(context, AppMotion.base);
    final Duration scaleMotion = AppMotion.resolve(context, AppMotion.fast);
    final AppFizzTheme? fizz = p.fizz;
    final Color accent = fizz?.pop(widget.index) ?? p.primary;
    final Color activeForeground = fizz?.onPop(widget.index) ?? p.onPrimary;
    final Color inactiveColor =
        fizz != null ? accent : (emphasize ? p.primary : p.inkSecondary);

    final Widget iconOff = Icon(
      widget.item.icon,
      key: ValueKey<String>(
        'sideRail.icon.${widget.index}.off',
      ),
      size: 22,
      color: inactiveColor,
    );
    final Widget iconOn = Icon(
      widget.item.activeIcon,
      key: ValueKey<String>(
        'sideRail.icon.${widget.index}.on',
      ),
      size: 22,
      color: activeForeground,
    );
    final Widget inactive = SizedBox(
      key: ValueKey<String>('sideRail.rest.${widget.index}'),
      width: collapsed ? 44 : 44,
      height: widget.height,
      child: Center(child: iconOff),
    );
    final Widget activeContent = collapsed
        ? SizedBox(
            key: ValueKey<String>('sideRail.stretch.${widget.index}'),
            width: math.min(_railCompactActiveWidth, widget.width),
            height: widget.height,
            child: Center(child: iconOn),
          )
        : SizedBox(
            key: ValueKey<String>('sideRail.stretch.${widget.index}'),
            height: widget.height,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                iconOn,
                const SizedBox(width: AppSpace.sm),
                Text(
                  widget.item.label,
                  key: ValueKey<String>('sideRail.label.${widget.index}'),
                  maxLines: 1,
                  softWrap: false,
                  style: _stretchRailLabelStyle(
                    context,
                    color: activeForeground,
                  ),
                ),
              ],
            ),
          );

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
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: !active && _hovered
                  ? fade(accent, p.isDark ? 0.11 : 0.06)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: ValueKey<String>('sideRail.item.${widget.index}'),
                onTap: widget.onTap,
                onHighlightChanged: (bool value) =>
                    setState(() => _pressed = value),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                splashColor: fade(accent, 0.07),
                highlightColor: fade(accent, 0.04),
                focusColor: Colors.transparent,
                hoverColor: Colors.transparent,
                child: AnimatedScale(
                  scale: _pressed ? 0.97 : (_hovered && !active ? 1.04 : 1.0),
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
      ),
    );
  }
}
