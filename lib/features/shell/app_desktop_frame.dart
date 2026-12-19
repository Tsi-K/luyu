import 'package:flutter/material.dart';

import '../../design/tokens.dart';
import '../../design/widgets/app_side_rail.dart';
import 'app_shell_navigation.dart';

/// 桌面宽屏的常驻导航框架：把侧栏放在根 [Navigator] 外面。
///
/// 这样从首页进入设置、课程、题目等 push 出来的二级页面时，侧栏仍固定在
/// 左侧；点任意导航项会回到主框架对应标签。窄屏不创建此栏，由 AppShell
/// 自己显示底部导航。引导页/加载页尚未挂载 AppShell 时同样不显示侧栏。
class AppDesktopFrame extends StatefulWidget {
  const AppDesktopFrame({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  State<AppDesktopFrame> createState() => _AppDesktopFrameState();
}

class _AppDesktopFrameState extends State<AppDesktopFrame> {
  final ShellNavigationController _navigation = ShellNavigationController();

  @override
  void dispose() {
    _navigation.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    _navigation.select(index);
    // 二级页面里点侧栏：回到根主框架对应标签，而不是在旧标签上再叠新页。
    widget.navigatorKey.currentState?.popUntil(
      (Route<dynamic> route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget navigator = ShellNavigationScope(
      controller: _navigation,
      child: widget.child,
    );
    return AnimatedBuilder(
      animation: _navigation,
      builder: (BuildContext context, Widget? _) {
        final bool wide =
            MediaQuery.sizeOf(context).width >= AppLayout.sidebarBreakpoint;
        if (!wide || !_navigation.shellMounted) {
          return navigator;
        }
        return Row(
          children: <Widget>[
            AppSideRail(
              items: appShellNavItems(context),
              currentIndex: _navigation.index,
              onSelect: _selectTab,
              collapsed: _navigation.railCollapsed,
              onToggle: _navigation.toggleRail,
            ),
            Expanded(child: navigator),
          ],
        );
      },
    );
  }
}
