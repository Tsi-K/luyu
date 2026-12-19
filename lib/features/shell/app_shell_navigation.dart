import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../design/widgets/app_chrome.dart';

/// 主导航五个入口（首页 / 课程 / 闯关 / 进度 / 我的）与主框架当前标签的共享状态。
///
/// 宽屏侧栏挂在 [Navigator] 外侧，进入设置、课程、练习等二级页面后仍保留；
/// 因此当前标签、展开/收起状态不能只存在 [AppShell] 的局部 State 里，而要由
/// 外壳框架与主框架共同读写。
class ShellNavigationController extends ChangeNotifier {
  int _index = 0;
  bool _shellMounted = false;
  bool _railCollapsed = false;
  bool _disposed = false;

  int get index => _index;

  /// 主框架（根路由）此刻是否挂在路由栈里；引导页、加载页不显示侧栏。
  bool get shellMounted => _shellMounted;
  bool get railCollapsed => _railCollapsed;

  void select(int value) {
    if (value < 0 || value > 4 || _index == value) {
      return;
    }
    _index = value;
    notifyListeners();
  }

  void toggleRail() {
    _railCollapsed = !_railCollapsed;
    notifyListeners();
  }

  /// 由 AppShell 在挂载/卸载时上报。可能在 build / dispose 阶段调用，
  /// 所以把通知延迟到当前帧结束，且销毁后不再回调，避免 build 中 setState。
  void setShellMounted(bool mounted) {
    if (_shellMounted == mounted) {
      return;
    }
    _shellMounted = mounted;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) {
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// 把 [ShellNavigationController] 注入 [Navigator] 子树。
class ShellNavigationScope
    extends InheritedNotifier<ShellNavigationController> {
  const ShellNavigationScope({
    super.key,
    required ShellNavigationController controller,
    required super.child,
  }) : super(notifier: controller);

  static ShellNavigationController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ShellNavigationScope>()
        ?.notifier;
  }
}

List<AppNavItem> appShellNavItems(BuildContext context) => <AppNavItem>[
      AppNavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: context.t('nav.home'),
      ),
      AppNavItem(
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book_rounded,
        label: context.t('nav.courses'),
      ),
      AppNavItem(
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore_rounded,
        label: context.t('nav.academy'),
      ),
      AppNavItem(
        icon: Icons.insights_outlined,
        activeIcon: Icons.insights_rounded,
        label: context.t('nav.progress'),
      ),
      AppNavItem(
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: context.t('nav.profile'),
      ),
    ];
