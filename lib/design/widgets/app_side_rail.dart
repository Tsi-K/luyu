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
class AppSideRail extends StatelessWidget {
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
        for (int i = 0; i < items.length; i++) ...<Widget>[
          _SideRailItem(
            item: items[i],
            active: i == currentIndex,
            onTap: () => onSelect(i),
          ),
          const SizedBox(height: AppSpace.xs),
        ],
        const Spacer(),
        _RailNote(compact: false),
        const SizedBox(height: AppSpace.md),
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.sm + 4),
          child: Text(
            context.t('app.tagline'),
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
        for (int i = 0; i < items.length; i++) ...<Widget>[
          _SideRailItem(
            item: items[i],
            active: i == currentIndex,
            onTap: () => onSelect(i),
            collapsed: true,
          ),
          const SizedBox(height: AppSpace.xs),
        ],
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

class _SideRailItem extends StatelessWidget {
  const _SideRailItem({
    required this.item,
    required this.active,
    required this.onTap,
    this.collapsed = false,
  });

  final AppNavItem item;
  final bool active;
  final VoidCallback onTap;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (collapsed) {
      return Semantics(
        button: true,
        selected: active,
        label: item.label,
        child: Tooltip(
          message: item.label,
          excludeFromSemantics: true,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppRadius.md),
              splashColor: fade(p.primary, 0.06),
              highlightColor: fade(p.primary, 0.03),
              focusColor: Colors.transparent,
              child: AnimatedContainer(
                duration: AppMotion.base,
                curve: AppMotion.enter,
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: active ? p.primarySoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  active ? item.activeIcon : item.icon,
                  size: 22,
                  color: active ? p.primary : p.inkMuted,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          splashColor: fade(p.primary, 0.06),
          highlightColor: fade(p.primary, 0.03),
          focusColor: Colors.transparent,
          child: AnimatedContainer(
            duration: AppMotion.base,
            curve: AppMotion.enter,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.md,
            ),
            decoration: BoxDecoration(
              color: active ? p.primarySoft : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  active ? item.activeIcon : item.icon,
                  size: 20,
                  color: active ? p.primary : p.inkMuted,
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Text(
                    item.label,
                    style: context.tt.labelLarge?.copyWith(
                      color: active ? p.primary : p.inkSecondary,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (active)
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: p.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
