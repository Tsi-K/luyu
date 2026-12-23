import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../app_density.dart';
import '../tokens.dart';
import 'app_button.dart';
import 'app_list_tile.dart';
import 'font_picker.dart';
import 'text_scale_picker.dart';

/// 入口与面板共用的复合图标：字体字形 + 字号徽标，同时提示「字号与字体」。
class TypographyGlyph extends StatelessWidget {
  const TypographyGlyph({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SizedBox(
      width: 36,
      height: 36,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          const AppTileGlyph(icon: Icons.font_download_outlined, size: 36),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: p.primary,
                shape: BoxShape.circle,
                border: Border.all(color: p.surface, width: 2),
              ),
              child: Icon(
                Icons.format_size_rounded,
                size: 10,
                color: p.onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 「我的 → 字号与字体」的共同设置面板。
///
/// 字号与字体是两种正交偏好：复用设置页的 [TextScalePicker] 与 [FontPicker]，
/// 点选即写入同一份设置并实时预览。字体只列当前界面语言的三款（系统默认 +
/// 两款随包字体），字号四档和字体三款都在同一滚动面板内，完成按钮只负责收起。
class TypographySettingsPanel extends StatelessWidget {
  const TypographySettingsPanel({
    super.key,
    required this.onDone,
  });

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final double groupGap = density.compact ? AppSpace.md : AppSpace.lg;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const TypographyGlyph(),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Text(
                context.t('profile.typography'),
                style: context.tt.titleSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          context.t('profile.typographyHint'),
          style: context.tt.bodySmall?.copyWith(
            color: p.inkSecondary,
            height: 1.6,
          ),
        ),
        SizedBox(height: groupGap),
        Text(
          context.t('profile.textSize'),
          style: context.tt.titleSmall,
        ),
        const SizedBox(height: AppSpace.sm),
        const TextScalePicker(showPreview: true),
        SizedBox(height: groupGap),
        Container(height: AppStroke.hair, color: p.line),
        SizedBox(height: groupGap),
        const FontPicker(currentLanguageOnly: true),
        SizedBox(height: groupGap),
        AppButton(
          key: const Key('profile.textSizeDone'),
          label: context.t('common.done'),
          expand: true,
          onPressed: onDone,
        ),
      ],
    );
  }
}
