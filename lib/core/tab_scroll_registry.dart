import 'package:flutter/widgets.dart';

/// 主导航各标签页纵向滚动控制器的小型登记表。
///
/// 五个一级页面常驻在 `IndexedStack` 里并保留各自的滚动位置；新手导览切回某个
/// 标签时，顶部的导览锚点可能已被懒加载列表回收，无法再从锚点向上找到
/// `Scrollable`。页面滚动容器把自己的控制器登记在这里，导览就能在目标尚未
/// 构建时仍驱动该页滚回顶部并逐屏找回目标。
abstract final class TabScrollRegistry {
  static final Map<int, ScrollController> _controllers =
      <int, ScrollController>{};

  static void register(int tab, ScrollController controller) {
    _controllers[tab] = controller;
  }

  static void unregister(int tab, ScrollController controller) {
    if (identical(_controllers[tab], controller)) {
      _controllers.remove(tab);
    }
  }

  static ScrollController? controllerOf(int tab) => _controllers[tab];
}
