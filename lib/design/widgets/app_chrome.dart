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

/// 底部导航：选中高亮是一枚独立的浅色药丸，切换标签时沿横向滑到位；
/// 鼠标悬停项有更轻的品牌色底和轻微放大，离开即恢复。
class AppBottomNav extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Duration motion = AppMotion.resolve(context, AppMotion.slow);
    const double pillWidth = 46;
    const double pillHeight = 28;
    const double pillTop = 9;
    return Container(
      decoration: BoxDecoration(
        color: p.surfaceRaised,
        border:
            Border(top: BorderSide(color: p.lineSoft, width: AppStroke.hair)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double slot =
                  items.isEmpty ? 0 : constraints.maxWidth / items.length;
              final int safeIndex =
                  currentIndex.clamp(0, items.isEmpty ? 0 : items.length - 1);
              final double pillLeft = safeIndex * slot + (slot - pillWidth) / 2;
              final AppFizzTheme? fizz = p.fizz;
              final Color accent = fizz?.pop(safeIndex) ?? p.primary;
              final Color pillBg = fizz?.wash(safeIndex) ?? p.primarySoft;
              return Stack(
                children: <Widget>[
                  AnimatedPositioned(
                    duration: motion,
                    curve: AppMotion.emphasized,
                    left: pillLeft,
                    top: pillTop,
                    width: pillWidth,
                    height: pillHeight,
                    child: DecoratedBox(
                      key: const ValueKey<String>('bottomNav.highlight'),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: fade(
                            fizz == null ? p.primary : accent,
                            fizz == null
                                ? (p.isDark ? 0.34 : 0.16)
                                : (p.isDark ? 0.72 : 0.46),
                          ),
                          width: AppStroke.hair,
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: fade(
                              accent,
                              fizz == null
                                  ? (p.isDark ? 0.18 : 0.09)
                                  : (p.isDark ? 0.32 : 0.20),
                            ),
                            blurRadius: 9,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: List<Widget>.generate(items.length, (int i) {
                      return Expanded(
                        child: _BottomNavItem(
                          item: items[i],
                          index: i,
                          active: i == currentIndex,
                          onTap: () => onSelect(i),
                        ),
                      );
                    }),
                  ),
                ],
              );
            },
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
    required this.onTap,
  });

  final AppNavItem item;
  final int index;
  final bool active;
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
    final bool highlightText = active || _hovered;
    final Duration motion = AppMotion.resolve(context, AppMotion.fast);
    final AppFizzTheme? fizz = p.fizz;
    final Color accent = fizz?.pop(widget.index) ?? p.primary;
    final Color iconColor = active
        ? (fizz?.onWash(widget.index) ?? p.primary)
        : (fizz != null ? accent : (highlightText ? p.primary : p.inkMuted));
    final Color labelColor = active ? accent : (_hovered ? p.ink : p.inkMuted);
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
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey<String>('bottomNav.item.${widget.index}'),
            onTap: widget.onTap,
            onHighlightChanged: (bool value) =>
                setState(() => _pressed = value),
            focusColor: Colors.transparent,
            splashColor: fade(p.primary, 0.10),
            highlightColor: fade(p.primary, 0.05),
            hoverColor: Colors.transparent,
            child: AnimatedScale(
              scale: _pressed ? 0.96 : (_hovered ? 1.04 : 1.0),
              duration: motion,
              curve: AppMotion.enter,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  AnimatedContainer(
                    key: ValueKey<String>('bottomNav.surface.${widget.index}'),
                    duration: motion,
                    curve: AppMotion.enter,
                    width: 46,
                    height: 28,
                    decoration: BoxDecoration(
                      color: active
                          ? Colors.transparent
                          : _hovered
                              ? fade(accent, p.isDark ? 0.12 : 0.07)
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: AnimatedSwitcher(
                      duration: motion,
                      switchInCurve: AppMotion.enter,
                      transitionBuilder: (Widget child, Animation<double> a) {
                        return FadeTransition(
                          opacity: a,
                          child: ScaleTransition(
                            scale:
                                Tween<double>(begin: 0.88, end: 1).animate(a),
                            child: child,
                          ),
                        );
                      },
                      child: Icon(
                        active ? widget.item.activeIcon : widget.item.icon,
                        key: ValueKey<String>(
                          'bottomNav.icon.${widget.index}.${active ? 'on' : 'off'}',
                        ),
                        size: 20,
                        color: iconColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  AnimatedDefaultTextStyle(
                    duration: motion,
                    curve: AppMotion.enter,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.2,
                      letterSpacing: 0.4,
                      fontWeight:
                          highlightText ? FontWeight.w600 : FontWeight.w500,
                      color: labelColor,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      // 大字号 / 窄屏下英文或马来文标签可能比单个导航槽更宽：
                      // 只做等比缩小而不换行，避免底部导航条出现纵向溢出。
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          widget.item.label,
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
