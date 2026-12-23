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
    final double topPadding = collapsed ? AppSpace.xl : AppSpace.xl + 4;
    final double bottomPadding = collapsed ? AppSpace.lg : AppSpace.xl;
    final EdgeInsets padding = collapsed
        ? EdgeInsets.fromLTRB(
            AppSpace.md,
            topPadding,
            AppSpace.md,
            bottomPadding,
          )
        : EdgeInsets.fromLTRB(
            AppSpace.xl,
            topPadding,
            AppSpace.lg,
            bottomPadding,
          );
    return Container(
      width: collapsed
          ? AppLayout.sideRailCollapsedWidth
          : AppLayout.sideRailWidth,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          right: BorderSide(color: p.lineSoft, width: AppStroke.hair),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          right: false,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double minContentHeight =
                  constraints.maxHeight > topPadding + bottomPadding
                      ? constraints.maxHeight - topPadding - bottomPadding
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
                    constraints: BoxConstraints(minHeight: minContentHeight),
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
      padding: const EdgeInsets.all(AppSpace.md),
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
          const SizedBox(width: AppSpace.sm),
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

/// 侧栏导航项 + 独立高亮层：切换标签时高亮块沿纵向平滑移动，而不是
/// 每个项目各自淡入淡出。每项固定 48 高、4 间距，收起 / 展开共用同一
/// 套坐标，折叠时只改变宽度。
class _RailItems extends StatelessWidget {
  const _RailItems({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    required this.collapsed,
  });

  static const double _itemHeight = 48;
  static const double _gap = AppSpace.xs;

  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Duration motion = AppMotion.resolve(context, AppMotion.slow);
    final int safeIndex =
        currentIndex.clamp(0, items.isEmpty ? 0 : items.length - 1);
    final double stride = _itemHeight + _gap;
    final double height = items.isEmpty
        ? 0
        : items.length * _itemHeight + (items.length - 1) * _gap;
    final AppFizzTheme? fizz = p.fizz;
    final Color accent = fizz?.pop(safeIndex) ?? p.primary;
    final Color background = fizz?.wash(safeIndex) ?? p.primarySoft;
    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          AnimatedPositioned(
            duration: motion,
            curve: AppMotion.emphasized,
            left: 0,
            right: 0,
            top: safeIndex * stride,
            height: _itemHeight,
            child: DecoratedBox(
              key: const ValueKey<String>('sideRail.highlight'),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: fade(
                    accent,
                    fizz == null
                        ? (p.isDark ? 0.32 : 0.14)
                        : (p.isDark ? 0.72 : 0.46),
                  ),
                  width: AppStroke.hair,
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: fade(
                      accent,
                      fizz == null
                          ? (p.isDark ? 0.18 : 0.07)
                          : (p.isDark ? 0.30 : 0.16),
                    ),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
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
              height: _itemHeight,
              child: _SideRailItem(
                index: i,
                item: items[i],
                active: i == currentIndex,
                onTap: () => onSelect(i),
                collapsed: collapsed,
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
    required this.onTap,
    this.collapsed = false,
  });

  final int index;
  final AppNavItem item;
  final bool active;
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
    final Duration motion = AppMotion.resolve(context, AppMotion.fast);
    final AppFizzTheme? fizz = p.fizz;
    final Color accent = fizz?.pop(widget.index) ?? p.primary;
    final Color strong = fizz?.onWash(widget.index) ?? p.primary;
    final Widget icon = AnimatedSwitcher(
      duration: motion,
      switchInCurve: AppMotion.enter,
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1).animate(animation),
            child: child,
          ),
        );
      },
      child: Icon(
        active ? widget.item.activeIcon : widget.item.icon,
        key: ValueKey<String>(
          'sideRail.icon.${widget.index}.${active ? 'on' : 'off'}',
        ),
        size: collapsed ? 22 : 20,
        color: active
            ? strong
            : (fizz != null ? accent : (emphasize ? p.primary : p.inkMuted)),
      ),
    );
    final Widget content = collapsed
        ? Center(child: icon)
        : Row(
            children: <Widget>[
              icon,
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: AnimatedDefaultTextStyle(
                  duration: motion,
                  curve: AppMotion.enter,
                  style: (context.tt.labelLarge ?? const TextStyle()).copyWith(
                    color:
                        active ? strong : (_hovered ? p.ink : p.inkSecondary),
                    fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
                  ),
                  child: Text(widget.item.label),
                ),
              ),
              AnimatedScale(
                scale: active ? 1 : 0,
                duration: motion,
                curve: AppMotion.enter,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: strong,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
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
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: ValueKey<String>('sideRail.item.${widget.index}'),
              onTap: widget.onTap,
              onHighlightChanged: (bool value) =>
                  setState(() => _pressed = value),
              borderRadius: BorderRadius.circular(AppRadius.md),
              splashColor: fade(accent, 0.07),
              highlightColor: fade(accent, 0.04),
              focusColor: Colors.transparent,
              hoverColor: Colors.transparent,
              child: AnimatedContainer(
                key: ValueKey<String>('sideRail.surface.${widget.index}'),
                duration: motion,
                curve: AppMotion.enter,
                padding: collapsed
                    ? EdgeInsets.zero
                    : const EdgeInsets.symmetric(horizontal: AppSpace.md),
                decoration: BoxDecoration(
                  color: active
                      ? Colors.transparent
                      : _hovered
                          ? fade(accent, p.isDark ? 0.11 : 0.06)
                          : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: AnimatedScale(
                  scale: _pressed ? 0.97 : (_hovered && !active ? 1.015 : 1.0),
                  alignment:
                      collapsed ? Alignment.center : Alignment.centerLeft,
                  duration: motion,
                  curve: AppMotion.enter,
                  child: content,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
