import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../tokens.dart';
import 'app_chrome.dart';
import 'placeholders.dart';

/// 桌面 / 横屏平板的左侧导航栏：品牌、四个学习入口与一句学习鼓励。
///
/// 手机宽度下不创建它；由 [AppShell] 根据视口断点切换为底部导航。
class AppSideRail extends StatelessWidget {
  const AppSideRail({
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
    return Container(
      width: AppLayout.sideRailWidth,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          right: BorderSide(color: p.lineSoft, width: AppStroke.hair),
        ),
      ),
      child: SafeArea(
        right: false,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double minContentHeight =
                constraints.maxHeight > AppSpace.xl * 2
                    ? constraints.maxHeight - AppSpace.xl * 2
                    : 0;
            return SingleChildScrollView(
              key: const Key('sideRail.scroll'),
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xl,
                AppSpace.xl + 4,
                AppSpace.lg,
                AppSpace.xl,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minContentHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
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
                        ],
                      ),
                      const SizedBox(height: AppSpace.x4l),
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
                      Container(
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
                      ),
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
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SideRailItem extends StatelessWidget {
  const _SideRailItem({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final AppNavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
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
