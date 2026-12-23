import 'package:flutter/material.dart';

import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../app_density.dart';
import 'app_segmented_select.dart';

/// 示范音语速的三语名称：慢速跟读 / 标准语速 / 自然语速，其他值直接显示倍率。
String speechRateLabel(BuildContext context, double rate) {
  if ((rate - 0.8).abs() < 0.01) {
    return context.t('profile.speechSlow');
  }
  if ((rate - 0.9).abs() < 0.01) {
    return context.t('profile.speechStandard');
  }
  if ((rate - 1.0).abs() < 0.01) {
    return context.t('profile.speechNatural');
  }
  return '${rate.toStringAsFixed(1)}×';
}

/// 语速档位的短说明（分段控件第二行，避免长文案把一行撑爆）。
String _speechShortLabel(BuildContext context, double rate) {
  final bool slow = (rate - 0.8).abs() < 0.01;
  final bool standard = (rate - 0.9).abs() < 0.01;
  final bool natural = (rate - 1.0).abs() < 0.01;
  if (!slow && !standard && !natural) {
    return '';
  }
  switch (context.language) {
    case AppLanguage.zh:
      return slow ? '慢速' : (standard ? '标准' : '自然');
    case AppLanguage.en:
      return slow ? 'Slow' : (standard ? 'Standard' : 'Natural');
    case AppLanguage.ms:
      return slow ? 'Perlahan' : (standard ? 'Standard' : 'Semula jadi');
  }
}

/// 示范音语速分段选择：0.8× 慢速 / 0.9× 标准 / 1.0× 自然（以及旧存档里的
/// 自定义倍率）。
///
/// 标准只有 3 档，逐档直接可见、一点即切换，比下拉少一步；每档主文案只
/// 显示倍率、短说明放第二行，窄屏与马来文长词放不下时自动换行。旧存档的
/// 自定义倍率会作为额外一档保留，不会丢失用户原设置。
/// 「我的 → 语音语速」底部面板与「设置 → 语音与模型」共用。
class SpeechRateSelect extends StatelessWidget {
  const SpeechRateSelect({
    super.key,
    required this.value,
    required this.onChanged,
    this.fieldKey = const Key('speechRate.select'),
  });

  final double value;
  final ValueChanged<double> onChanged;
  final Key fieldKey;

  static const List<double> canonicalRates = <double>[0.8, 0.9, 1.0];

  @override
  Widget build(BuildContext context) {
    final List<double> options = <double>[
      ...canonicalRates,
      if (!canonicalRates.any((double rate) => (rate - value).abs() < 0.001))
        value,
    ]..sort();
    return AppSegmentedSelect<double>(
      key: fieldKey,
      compact: AppDensity.isCompact(context),
      semanticLabel: context.t('profile.speechRate'),
      value: value,
      options: <AppSegmentedOption<double>>[
        for (final double rate in options)
          AppSegmentedOption<double>(
            value: rate,
            label: '${rate.toStringAsFixed(1)}×',
            subLabel: _speechShortLabel(context, rate).isEmpty
                ? null
                : _speechShortLabel(context, rate),
            optionKey: ValueKey<String>(
              'speechRate.option.${rate.toStringAsFixed(1)}',
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
