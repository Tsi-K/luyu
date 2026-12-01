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
        bg = fade(p.clay, 0.12);
        fg = p.clay;
        border = null;
        break;
      case AppTagTone.success:
        bg = fade(p.success, 0.12);
        fg = p.success;
        border = null;
        break;
      case AppTagTone.danger:
        bg = fade(p.danger, 0.10);
        fg = p.danger;
        border = null;
        break;
    }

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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: dense ? 11 : 12.5, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: dense ? 11 : 12,
              height: 1.3,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.3,
              color: fg,
            ),
          ),
        ],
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
    return AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.enter,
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
    );
  }
}
