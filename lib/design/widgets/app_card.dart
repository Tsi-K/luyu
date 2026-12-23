import 'package:flutter/material.dart';

import '../app_density.dart';
import '../tokens.dart';
import 'app_hover_scale.dart';

enum AppCardTone {
  /// 白纸卡片（默认）
  surface,

  /// 灰底卡片（分组、次级信息）
  muted,

  /// 品牌浅底（强调区块）
  primary,

  /// 深墨底（少量使用，用于「今日简报」这类焦点卡）
  inverse,

  /// 透明 + 描边
  outline,
}

/// 基础卡片。1px 描边 + 极轻投影，是整套界面的层级骨架。
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    this.child,
    this.padding = const EdgeInsets.all(AppSpace.xl),
    this.onTap,
    this.tone = AppCardTone.surface,
    this.elevated = false,
    this.radius = AppRadius.lg,
    this.margin,
    this.clip = false,
    this.backgroundColor,
    this.borderColor,
  });

  final Widget? child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final AppCardTone tone;
  final bool elevated;
  final double radius;
  final EdgeInsetsGeometry? margin;
  final bool clip;

  /// 仅在需要多色色块（例如汽水主题）时覆盖卡片底色；null 走 [tone]。
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    // 默认内边距 / 圆角随屏幕自适应：手机 14 / 16，桌面保持 20 / 20。
    // 调用方显式传入的 padding / radius 不受影响。
    final EdgeInsetsGeometry effectivePadding =
        padding == const EdgeInsets.all(AppSpace.xl)
            ? EdgeInsets.all(density.cardPadding)
            : padding;
    final double effectiveRadius =
        radius == AppRadius.lg ? density.cardRadius : radius;

    Color bg;
    Color border;
    switch (tone) {
      case AppCardTone.surface:
        bg = p.surface;
        border = p.lineSoft;
        break;
      case AppCardTone.muted:
        bg = p.surfaceMuted;
        border = Colors.transparent;
        break;
      case AppCardTone.primary:
        bg = p.primarySoft;
        border = Colors.transparent;
        break;
      case AppCardTone.inverse:
        bg = p.isDark ? p.surfaceRaised : p.ink;
        border = Colors.transparent;
        break;
      case AppCardTone.outline:
        bg = Colors.transparent;
        border = p.line;
        break;
    }
    if (backgroundColor != null) {
      bg = backgroundColor!;
    }
    if (borderColor != null) {
      border = borderColor!;
    }

    final Widget body = Padding(padding: effectivePadding, child: child);

    final Widget surface = Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(effectiveRadius),
        border: Border.all(color: border, width: AppStroke.hair),
        boxShadow: elevated ? AppShadow.of(context, level: 1) : null,
      ),
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      child: onTap == null
          ? body
          : Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(effectiveRadius - 1),
                focusColor: Colors.transparent,
                hoverColor: fade(p.primary, 0.05),
                splashColor: fade(p.primary, 0.11),
                highlightColor: fade(p.primary, 0.06),
                child: body,
              ),
            ),
    );
    final Widget interactive =
        onTap == null ? surface : AppHoverScale(child: surface);
    if (margin == null) {
      return interactive;
    }
    return Padding(padding: margin!, child: interactive);
  }
}

/// 页面上下的「衬线感」分隔：一条细线加一个居中小标签。
/// 用它代替大标题，可以让长页面更有呼吸。
class AppRule extends StatelessWidget {
  const AppRule({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final Widget line = Expanded(
      child: Container(height: AppStroke.hair, color: p.line),
    );
    if (label == null) {
      return Row(children: <Widget>[line]);
    }
    return Row(
      children: <Widget>[
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
          child: Text(
            label!.toUpperCase(),
            style: AppType.eyebrow(p),
          ),
        ),
        line,
      ],
    );
  }
}
