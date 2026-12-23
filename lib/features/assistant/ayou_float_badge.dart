import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../design/tokens.dart';
import 'ayou_assistant_models.dart';
import 'ayou_assistant_scope.dart';
import 'ayou_character.dart';
import 'ayou_character_models.dart';

/// 阿游悬浮角色（人形全身立绘 + 名称牌，无圆形头像框）。
///
/// 全局浮层和设置页预览共用同一个组件：默认保持安静清晰，不画外交互
/// 光环/彩色光晕，只保留强调色与名称徽标；用户主动开启高亮后才在
/// 人物身后加一层柔和径向光。人物本身只占 64s × 74s 命中盒的上部，
/// 名称牌压在脚边，不改变宿主既有的停靠尺寸与安全边界。
class AyouFloatBadge extends StatelessWidget {
  const AyouFloatBadge({
    super.key,
    required this.palette,
    required this.scale,
    required this.highlight,
    this.opacity = 1.0,
    this.showLabel = true,
    this.labelLanguage = AppLanguage.zh,
    this.character,
    this.lookId,
    this.animate,
  });

  final AyouFloatPalette palette;
  final double scale;
  final bool highlight;
  final double opacity;
  final bool showLabel;
  final AppLanguage labelLanguage;

  /// 宿主算好的角色状态；为空时优先读取 [AyouAssistantScope] 所在控制器，
  /// 因此设置页外形预览会自动跟随用户换装，独立测试则回退默认造型。
  final AyouCharacterState? character;

  /// 显式指定造型 id（用于画册、预览或隔离测试），优先于控制器。
  final String? lookId;

  /// 是否播放角色动作；为空时遵循系统减少动态效果设置。
  final bool? animate;

  AyouCharacterState _resolveCharacter(BuildContext context) {
    final AyouCharacterState? explicit = character;
    if (explicit != null) {
      return explicit;
    }
    if (lookId != null) {
      return ayouDefaultCharacterState(
        lookId: lookId,
        language: labelLanguage,
      );
    }
    final ctrl = AyouAssistantScope.maybeOf(context);
    if (ctrl != null) {
      return ctrl.characterState(labelLanguage);
    }
    return ayouDefaultCharacterState(
      lookId: defaultAyouCharacterLookId,
      language: labelLanguage,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final double logicalScale = scale.clamp(
      AyouFloatStyleLimits.minScale,
      AyouFloatStyleLimits.maxScale,
    );
    // 滑杆显示 100% 时，实际绘制使用放大后的标准体量，保持 85%–125% 的
    // 原相对语义不变。
    final double s =
        logicalScale * AyouFloatStyleLimits.standardVisualScale;
    final Color accent = palette.color;
    final AyouCharacterState resolved = _resolveCharacter(context);

    final Widget badge = SizedBox(
      width: 64 * s,
      height: 74 * s,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: <Widget>[
          if (highlight)
            Positioned(
              top: 3 * s,
              child: IgnorePointer(
                child: Container(
                  width: 62 * s,
                  height: 62 * s,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        fade(accent, p.isDark ? 0.42 : 0.34),
                        fade(accent, p.isDark ? 0.16 : 0.12),
                        fade(accent, 0),
                      ],
                      stops: const <double>[0.0, 0.56, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            top: 0,
            child: AyouCharacter(
              key: const ValueKey<String>('ayou.float.character'),
              state: resolved,
              size: 62 * s,
              animate: animate ?? true,
            ),
          ),
          if (showLabel)
            Positioned(
              bottom: 0,
              child: DecoratedBox(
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
                      : <BoxShadow>[
                          BoxShadow(
                            color: fade(Colors.black, p.isDark ? 0.34 : 0.12),
                            blurRadius: 5 * s,
                            offset: Offset(0, 2 * s),
                          ),
                        ],
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: (AppSpace.sm * s).clamp(6.0, 11.0).toDouble(),
                    vertical: 1.5,
                  ),
                  child: Text(
                    switch (labelLanguage) {
                      AppLanguage.zh => '阿游',
                      AppLanguage.en => 'Ayou',
                      AppLanguage.ms => 'Ayou',
                    },
                    style: context.tt.labelSmall?.copyWith(
                      fontSize: (11.0 * s).clamp(9.5, 14.0).toDouble(),
                      color: highlight ? palette.onColor : p.ink,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      height: 1.25,
                    ),
                    textScaler: TextScaler.noScaling,
                  ),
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
