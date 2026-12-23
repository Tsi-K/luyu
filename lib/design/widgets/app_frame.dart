import 'package:flutter/material.dart';

import '../../core/tab_scroll_registry.dart';
import '../app_density.dart';
import '../tokens.dart';
import 'fizz_decor.dart';

/// 正文容器：统一左右内边距，并把内容宽度收敛在 [AppLayout.contentMaxWidth]。
///
/// 手机与平板自然铺满，桌面端居中显示；页头、正文与弹层共用同一套边距，
/// 避免出现「正文居中、页头贴边」的错位。
class ContentFrame extends StatelessWidget {
  const ContentFrame({
    super.key,
    required this.child,
    this.maxWidth = AppLayout.contentMaxWidth,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpace.page),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// 标准滚动页容器：统一内边距、底部留白与滚动阻尼。
class AppScrollView extends StatefulWidget {
  const AppScrollView({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.only(
      left: AppSpace.page,
      right: AppSpace.page,
      top: AppSpace.sm,
      bottom: AppLayout.assistantDockClearance,
    ),
    this.maxWidth = AppLayout.contentMaxWidth,
    this.onRefresh,
    this.controller,
    this.tourTab,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final double maxWidth;
  final Future<void> Function()? onRefresh;

  /// 可选外部滚动控制器；页面需要主动滚动到某个区块（如学习目标）时传入。
  final ScrollController? controller;

  /// 作为主导航一级页时传入标签序号，供新手导览在深滚动后仍能找回顶部目标。
  final int? tourTab;

  @override
  State<AppScrollView> createState() => _AppScrollViewState();
}

class _AppScrollViewState extends State<AppScrollView> {
  ScrollController? _ownedController;
  int? _registeredTab;
  ScrollController? _registeredController;

  ScrollController get _controller =>
      widget.controller ?? (_ownedController ??= ScrollController());

  @override
  void initState() {
    super.initState();
    _bindTourTab();
  }

  @override
  void didUpdateWidget(covariant AppScrollView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller ||
        widget.tourTab != oldWidget.tourTab) {
      _unbindTourTab();
      _bindTourTab();
    }
  }

  void _bindTourTab() {
    final int? tab = widget.tourTab;
    if (tab == null) {
      return;
    }
    final ScrollController controller = _controller;
    TabScrollRegistry.register(tab, controller);
    _registeredTab = tab;
    _registeredController = controller;
  }

  void _unbindTourTab() {
    final int? tab = _registeredTab;
    final ScrollController? controller = _registeredController;
    if (tab != null && controller != null) {
      TabScrollRegistry.unregister(tab, controller);
    }
    _registeredTab = null;
    _registeredController = null;
  }

  @override
  void dispose() {
    _unbindTourTab();
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppDensity density = AppDensity.of(context);
    EdgeInsetsGeometry effectivePadding = widget.padding;
    if (density.compact) {
      // 手机端统一收紧页面留白：左右 20→16、顶部 8→4、底部区块留白
      // 32→24；阿游浮标净空（assistantDockClearance）保持不变。
      final EdgeInsets e = widget.padding.resolve(Directionality.of(context));
      double edge(double value, double threshold, double reduce) =>
          value >= threshold ? value - reduce : value;
      effectivePadding = EdgeInsets.fromLTRB(
        edge(e.left, AppSpace.page, 4),
        edge(e.top, AppSpace.sm, 4),
        edge(e.right, AppSpace.page, 4),
        e.bottom == AppLayout.assistantDockClearance
            ? e.bottom
            : edge(e.bottom, AppSpace.x3l, 8),
      );
    }
    Widget list = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth),
        child: ListView(
          controller: _controller,
          padding: effectivePadding,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: widget.children,
        ),
      ),
    );

    // 汽水主题：每张滚动页都在正文后面铺一层多色氛围背景；经典主题无变化。
    if (context.palette.isFizz) {
      list = Stack(
        children: <Widget>[
          const Positioned.fill(child: FizzBackdrop()),
          Positioned.fill(child: list),
        ],
      );
    }

    if (widget.onRefresh == null) {
      return list;
    }
    return RefreshIndicator(
      onRefresh: widget.onRefresh!,
      color: context.palette.primary,
      backgroundColor: context.palette.surface,
      child: list,
    );
  }
}
