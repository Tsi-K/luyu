import 'package:flutter/material.dart';

import '../tokens.dart';

/// 正文容器：统一左右内边距，并给出最后一层最大宽度兜底。
///
/// 桌面端由 [AppDeviceFrame] 把整块屏幕收进手机框，正文宽度天然等于手机屏
/// 宽度；这里的 [maxWidth] 只在极窄视口（600 以下）为防止超宽而存在，
/// 不再制造「正文被收窄、页头却贴边」的错位。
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
      bottom: AppSpace.x5l,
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
    final Widget list = Center(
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
