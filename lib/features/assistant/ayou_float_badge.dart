import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../design/tokens.dart';
import '../handover/ayou_companion.dart' show AyouMascot;
import 'ayou_assistant_models.dart';

/// 阿游悬浮头像（含高亮光环、配色与名称徽标）。
///
/// 全局浮层和设置页预览共用同一个组件：默认保持安静清晰，不画外交互
/// 光环/彩色光晕，只保留强调色描边、中性外轮廓与不透明名称牌；用户主动
/// 开启高亮后才使用强调色光环和实色名称徽标。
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
    final List<BoxShadow> quietOutline = <BoxShadow>[
      BoxShadow(
        color: fade(p.inkSecondary, p.isDark ? 0.86 : 0.72),
        spreadRadius: 1,
        blurRadius: 0,
      ),
    ];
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
            // 关闭高亮时 1px 中性外轮廓向外扩散，顶部下移 1px 让绘制包络
            // 仍完全落在 64×74（缩放后 64s×74s）的命中盒内。
            top: highlight ? 0 : 1,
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
                    : <BoxShadow>[
                        ...AppShadow.of(context, level: 2),
                        ...quietOutline,
                      ],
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
                    color: highlight
                        ? fade(palette.onColor, 0.22)
                        : fade(
                            p.inkSecondary,
                            p.isDark ? 0.72 : 0.55,
                          ),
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
