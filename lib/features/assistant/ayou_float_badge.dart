import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../design/tokens.dart';
import '../handover/ayou_companion.dart' show AyouMascot;
import 'ayou_assistant_models.dart';

/// 阿游悬浮头像（含高亮光环、配色与名称徽标）。
///
/// 全局浮层和设置页预览共用同一个组件：默认以大号对比色圆环 + 暖色光晕
/// 和实色名称徽标把阿游从深浅背景中托出来；关闭高亮后仍保留强调色描边。
class AyouFloatBadge extends StatelessWidget {
  const AyouFloatBadge({
    super.key,
    required this.palette,
    required this.scale,
    required this.highlight,
    this.opacity = 1.0,
    this.showLabel = true,
    this.labelLanguage = AppLanguage.zh,
  });

  final AyouFloatPalette palette;
  final double scale;
  final bool highlight;
  final double opacity;
  final bool showLabel;
  final AppLanguage labelLanguage;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double s = scale.clamp(
      AyouFloatStyleLimits.minScale,
      AyouFloatStyleLimits.maxScale,
    );
    final double circle = 58 * s;
    final Color accent = palette.color;
    final Widget badge = SizedBox(
      width: 64 * s,
      height: 74 * s,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: <Widget>[
          if (highlight)
            Positioned(
              top: 0,
              child: Container(
                width: 64 * s,
                height: 64 * s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fade(accent, p.isDark ? 0.18 : 0.12),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: fade(accent, 0.58),
                      blurRadius: 18 * s,
                      spreadRadius: 2 * s,
                    ),
                    BoxShadow(
                      color: fade(Colors.black, p.isDark ? 0.34 : 0.22),
                      blurRadius: 12 * s,
                      offset: Offset(0, 4 * s),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            top: 0,
            child: Container(
              width: circle,
              height: circle,
              padding: EdgeInsets.all(2 * s),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.surfaceRaised,
                border: Border.all(
                  color: accent,
                  width: (2.8 * s).clamp(2.0, 3.6).toDouble(),
                ),
                boxShadow: highlight
                    ? <BoxShadow>[
                        BoxShadow(
                          color: fade(accent, 0.36),
                          blurRadius: 10 * s,
                          spreadRadius: 0.5 * s,
                        ),
                      ]
                    : AppShadow.of(context, level: 2),
              ),
              child: AyouMascot(size: 52 * s),
            ),
          ),
          if (showLabel)
            Positioned(
              bottom: 0,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (AppSpace.sm * s).clamp(6.0, 11.0).toDouble(),
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: highlight ? accent : p.surfaceRaised,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: highlight ? fade(palette.onColor, 0.22) : accent,
                    width: AppStroke.hair,
                  ),
                  boxShadow: highlight
                      ? <BoxShadow>[
                          BoxShadow(
                            color: fade(accent, 0.34),
                            blurRadius: 8 * s,
                            offset: Offset(0, 2 * s),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  switch (labelLanguage) {
                    AppLanguage.zh => '阿游',
                    AppLanguage.en => 'Ayou',
                    AppLanguage.ms => 'Ayou',
                  },
                  style: context.tt.labelSmall?.copyWith(
                    fontSize: (11.5 * s).clamp(9.5, 14.5).toDouble(),
                    color: highlight ? palette.onColor : p.ink,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    height: 1.25,
                  ),
                  textScaler: TextScaler.noScaling,
                ),
              ),
            ),
        ],
      ),
    );
    return Opacity(
      opacity: opacity.clamp(AyouFloatStyleLimits.minOpacity, 1.0),
      child: badge,
    );
  }
}
