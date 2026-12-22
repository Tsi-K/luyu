import 'package:flutter/material.dart';

import '../tokens.dart';

enum AppTagTone { neutral, primary, sand, clay, success, danger }

/// 小标签 / 徽标。用于岗位、技能、难度、状态。
/// 刻意做得「薄」：12px 字、1px 描边或无边框浅底，避免廉价彩色贴纸感。
class AppTag extends StatelessWidget {
  const AppTag({
    super.key,
    required this.label,
    this.tone = AppTagTone.neutral,
    this.icon,
    this.dense = false,
  });

  final String label;
  final AppTagTone tone;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    Color bg;
    Color fg;
    Color? border;

    switch (tone) {
      case AppTagTone.neutral:
        bg = p.surfaceMuted;
        fg = p.inkSecondary;
        border = null;
        break;
      case AppTagTone.primary:
        bg = p.primarySoft;
        fg = p.primary;
        border = null;
        break;
      case AppTagTone.sand:
        bg = p.accentSoft;
        fg = p.isDark ? p.accent : const Color(0xFF7A5720);
        border = null;
        break;
      case AppTagTone.clay:
        // 彩色薄底先与 p.surface 混成不透明色，再交给容器绘制：无论标签落在
        // 画布、浮层还是 surfaceMuted 面板上，前景对比度都不随父底色波动。
        bg = Color.alphaBlend(fade(p.clay, 0.12), p.surface);
        fg = p.clay;
        border = null;
        break;
      case AppTagTone.success:
        bg = Color.alphaBlend(fade(p.success, 0.12), p.surface);
        fg = p.success;
        border = null;
        break;
      case AppTagTone.danger:
        bg = Color.alphaBlend(fade(p.danger, 0.10), p.surface);
        fg = p.danger;
        border = null;
        break;
    }

    final Widget labelText = Text(
      label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: dense ? 11 : 12,
        height: 1.3,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.3,
        color: fg,
      ),
    );
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? AppSpace.sm : AppSpace.md,
        vertical: dense ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.xs),
        border: border == null
            ? null
            : Border.all(color: border, width: AppStroke.hair),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          // 在 Wrap / 限宽容器里允许长英文、马来文标签折成两行，避免窄屏
          // 或大字号时把标签文字顶出右边界；在横向不限宽的 Row 里保持单行。
          final bool bounded = constraints.hasBoundedWidth;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: dense ? 11 : 12.5, color: fg),
                const SizedBox(width: 4),
              ],
              if (bounded) Flexible(child: labelText) else labelText,
            ],
          );
        },
      ),
    );
  }
}

/// 可选择的筛选片（横向滚动筛选栏用）。
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.enter,
        constraints: const BoxConstraints(minHeight: 44),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.ink : p.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? p.ink : p.line,
            width: AppStroke.hair,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.lg,
                vertical: 9,
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.2,
                  letterSpacing: 0.3,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? p.inkInverse : p.inkSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
