import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../tokens.dart';
import 'app_button.dart';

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
    this.onBack,
    this.border = true,
    this.transparent = false,
    this.maxWidth = AppLayout.contentMaxWidth,
  });

  final String? title;
  final String? subtitle;
  final String? eyebrow;
  final bool back;
  final List<Widget>? actions;
  final VoidCallback? onBack;
  final bool border;
  final bool transparent;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    final Widget? lead = back
        ? AppIconButton(
            icon: isIOS
                ? Icons.arrow_back_ios_new_rounded
                : Icons.arrow_back_rounded,
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            tooltip: context.t('common.backButton'),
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
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              // 左右内边距与正文完全一致：没有返回键时，标题左边界 == 正文左边界。
              padding: const EdgeInsets.fromLTRB(
                AppLayout.pagePadding,
                AppSpace.sm,
                AppLayout.pagePadding,
                AppSpace.sm,
              ),
              child: Row(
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: subtitle == null
                                ? context.tt.headlineSmall
                                : context.tt.titleLarge,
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
                  if (actions != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: actions!,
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

/// 底部导航。图标在选中时收进一枚浅色药丸里，文字加重——
/// 比 Material 默认的「整块染色」更克制。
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
          child: Row(
            children: List<Widget>.generate(items.length, (int i) {
              final AppNavItem item = items[i];
              final bool active = i == currentIndex;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: active,
                  label: item.label,
                  child: InkWell(
                    onTap: () => onSelect(i),
                    focusColor: Colors.transparent,
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        AnimatedContainer(
                          duration: AppMotion.base,
                          curve: AppMotion.enter,
                          width: active ? 46 : 34,
                          height: 28,
                          decoration: BoxDecoration(
                            color: active ? p.primarySoft : Colors.transparent,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Icon(
                            active ? item.activeIcon : item.icon,
                            size: 20,
                            color: active ? p.primary : p.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 3),
                        AnimatedDefaultTextStyle(
                          duration: AppMotion.base,
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.2,
                            letterSpacing: 0.4,
                            fontWeight:
                                active ? FontWeight.w600 : FontWeight.w500,
                            color: active ? p.primary : p.inkMuted,
                          ),
                          child: Text(item.label),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
