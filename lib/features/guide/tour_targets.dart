import 'package:flutter/widgets.dart';

/// 新手高亮导览要指向的真实界面区域。
///
/// 每个锚点只挂在当前可见的一级页面/全局浮层上一次，导览时读取它的全局
/// 矩形；这样高亮框永远跟随实际布局、字号与响应式断点，不写死坐标。
abstract final class TourTargets {
  static final GlobalKey homeToday = GlobalKey(debugLabel: 'tour.home.today');
  static final GlobalKey homeCourses =
      GlobalKey(debugLabel: 'tour.home.courses');
  static final GlobalKey coursesRoutes =
      GlobalKey(debugLabel: 'tour.courses.routes');
  static final GlobalKey coursesRecommend =
      GlobalKey(debugLabel: 'tour.courses.recommend');
  static final GlobalKey academyDaily =
      GlobalKey(debugLabel: 'tour.academy.daily');
  static final GlobalKey academyMap = GlobalKey(debugLabel: 'tour.academy.map');
  static final GlobalKey progressMetrics =
      GlobalKey(debugLabel: 'tour.progress.metrics');
  static final GlobalKey profileSettings =
      GlobalKey(debugLabel: 'tour.profile.settings');
  static final GlobalKey profileIdentity =
      GlobalKey(debugLabel: 'tour.profile.identity');
  static final GlobalKey profileAboutNotes =
      GlobalKey(debugLabel: 'tour.profile.aboutNotes');
  static final GlobalKey ayouDock = GlobalKey(debugLabel: 'tour.ayou.dock');

  static Rect? globalRect(GlobalKey key) {
    final BuildContext? context = key.currentContext;
    if (context == null) {
      return null;
    }
    final RenderObject? object = context.findRenderObject();
    if (object is! RenderBox || !object.attached || !object.hasSize) {
      return null;
    }
    return object.localToGlobal(Offset.zero) & object.size;
  }
}

/// 给已有控件加一个只用于导览定位的 GlobalKey 包装；不改变布局或样式。
class TourAnchor extends StatelessWidget {
  const TourAnchor({
    super.key,
    required this.target,
    required this.child,
  });

  final GlobalKey target;
  final Widget child;

  @override
  Widget build(BuildContext context) => KeyedSubtree(key: target, child: child);
}

/// 只有当前主导航的常驻实例才挂载锚点，避免同一页面被 push 出第二份时
/// 两个 GlobalKey 同时存在。导览只在主框架内运行，非 embedded 页面不需要。
Widget tourAnchorIf(bool enabled, GlobalKey target, Widget child) =>
    enabled ? TourAnchor(target: target, child: child) : child;
