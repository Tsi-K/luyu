import 'package:flutter/material.dart';

import '../app_density.dart';
import '../tokens.dart';
import 'app_hover_scale.dart';

/// 通用列表项：左侧可放图标/封面缩略，中间标题 + 副标题，右侧尾部组件。
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpace.lg,
      vertical: AppSpace.md,
    ),
    this.showDivider = false,
  });

  /// 默认内边距的哨兵值：手机端自动替换为紧凑值，显式传入的不变。
  static const EdgeInsets _defaultPadding = EdgeInsets.symmetric(
    horizontal: AppSpace.lg,
    vertical: AppSpace.md,
  );

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final EdgeInsetsGeometry effectivePadding = padding == _defaultPadding
        ? EdgeInsets.symmetric(
            horizontal: density.listRowHorizontal,
            vertical: density.listRowVertical,
          )
        : padding;

    Widget row = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        if (leading != null) ...<Widget>[
          leading!,
          const SizedBox(width: AppSpace.md),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                title,
                style: context.tt.titleSmall?.copyWith(color: p.ink),
              ),
              if (subtitle != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(subtitle!, style: context.tt.bodySmall),
              ],
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: AppSpace.md),
          trailing!,
        ],
      ],
    );
    // 紧凑密度下保证可点列表行有 ≥44px 的热区高度。
    if (density.compact && onTap != null) {
      row = ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Align(alignment: Alignment.centerLeft, child: row),
      );
    }

    final Widget content = onTap == null
        ? Padding(padding: effectivePadding, child: row)
        : AppHoverScale(
            hoverScale: 1.008,
            pressedScale: 0.992,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppRadius.md),
                customBorder: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.md),
                  ),
                ),
                focusColor: Colors.transparent,
                // 行本身只用轻微放大反馈；不再叠一块直角的默认悬停底。
                hoverColor: Colors.transparent,
                splashColor: fade(p.primary, 0.09),
                highlightColor: fade(p.primary, 0.04),
                child: Padding(padding: effectivePadding, child: row),
              ),
            ),
          );

    if (!showDivider) {
      return content;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        content,
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.xl),
          child: Container(height: AppStroke.hair, color: p.lineSoft),
        ),
      ],
    );
  }
}

/// 左侧图标底座：让列表项在视觉上有一列稳定的「锚点」。
class AppTileGlyph extends StatelessWidget {
  const AppTileGlyph({
    super.key,
    required this.icon,
    this.color,
    this.size = 40,
  });

  final IconData icon;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppFizzTheme? fizz = p.fizz;
    if (color == null && fizz != null) {
      // 汽水主题：每个功能图标按图标语义固定分配一枚汽水色实心徽章，
      // 前景使用配套高对比色，浏览多行设置时自然看到多色图标。
      final int tone = icon.codePoint % fizz.pops.length;
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fizz.pop(tone),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Icon(icon, size: size * 0.48, color: fizz.onPop(tone)),
      );
    }
    final Color c = color ?? p.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fade(c, 0.10),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Icon(icon, size: size * 0.48, color: c),
    );
  }
}
