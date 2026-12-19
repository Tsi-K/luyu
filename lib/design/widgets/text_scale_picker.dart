import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../tokens.dart';

/// 正文字号档位的三语名称：小号 / 标准 / 大 / 特大。
String textScaleLabel(BuildContext context, double scale) {
  if (scale == AppTextScales.small) {
    return context.t('settings.textSizeSmall');
  }
  if (scale == AppTextScales.large) {
    return context.t('settings.textSizeLarge');
  }
  if (scale == AppTextScales.xlarge) {
    return context.t('settings.textSizeXLarge');
  }
  return context.t('settings.textSizeStandard');
}

/// 正文字号选择器：小号 / 标准 / 大 / 特大四档，点选即写入
/// [SettingsController.setTextScale]，随设置持久化并作用于全局。
///
/// 「我的 → 偏好设置 → 正文字号」面板与「设置 → 阅读」共用这一个控件；
/// [showPreview] 为 true 时在下方附一行示意文字，随当前档位即时缩放。
class TextScalePicker extends StatelessWidget {
  const TextScalePicker({super.key, this.showPreview = false});

  final bool showPreview;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final SettingsController settings = context.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.xs,
          children: <Widget>[
            for (final double scale in AppTextScales.options)
              ChoiceChip(
                key: Key('textScale.option.${_scaleName(scale)}'),
                label: Text(textScaleLabel(context, scale)),
                selected: settings.textScale == scale,
                onSelected: (_) => settings.setTextScale(scale),
              ),
          ],
        ),
        if (showPreview) ...<Widget>[
          const SizedBox(height: AppSpace.md),
          Container(
            key: const Key('textScale.previewBox'),
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpace.md),
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Text(
              context.t('settings.textSizePreview'),
              style: context.tt.bodyMedium,
            ),
          ),
        ],
      ],
    );
  }

  static String _scaleName(double scale) {
    if (scale == AppTextScales.small) {
      return 'small';
    }
    if (scale == AppTextScales.large) {
      return 'large';
    }
    if (scale == AppTextScales.xlarge) {
      return 'xlarge';
    }
    return 'standard';
  }
}
