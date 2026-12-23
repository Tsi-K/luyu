import 'package:flutter/material.dart';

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
class AppScrollView extends StatelessWidget {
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
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final double maxWidth;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    Widget list = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: ListView(
          padding: padding,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          children: children,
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

    if (onRefresh == null) {
      return list;
    }
    return RefreshIndicator(
      onRefresh: onRefresh!,
      color: context.palette.primary,
      backgroundColor: context.palette.surface,
      child: list,
    );
  }
}
