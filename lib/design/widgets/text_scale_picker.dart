import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../app_density.dart';
import '../tokens.dart';
import 'app_segmented_select.dart';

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

/// 正文字号选择器：小号 / 标准 / 大 / 特大四档平铺成紧凑分段控件。
///
/// 四档名称很短，属于高频切换、一眼能对比完的偏好，铺开比藏进下拉更直接；
/// 320 宽 + 马来文「Sangat besar」或特大字号下一行放不下时自动换成可换行
/// 的胶囊平铺，不截断、不溢出。选中即写入 [SettingsController.setTextScale]，
/// 随设置持久化并作用于全局。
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
    final List<AppSegmentedOption<double>> options =
        <AppSegmentedOption<double>>[
      for (final double scale in AppTextScales.options)
        AppSegmentedOption<double>(
          value: scale,
          label: textScaleLabel(context, scale),
          optionKey: Key('textScale.option.${_scaleName(scale)}'),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppSegmentedSelect<double>(
          key: const Key('textScale.select'),
          compact: AppDensity.isCompact(context),
          semanticLabel: context.t('profile.textSize'),
          value: settings.textScale,
          options: options,
          onChanged: settings.setTextScale,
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
