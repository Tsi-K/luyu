import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../tokens.dart';
import 'app_select.dart';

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

/// 示范音语速下拉：0.8× / 0.9× / 1.0×（以及旧存档里的自定义倍率）。
///
/// 「我的 → 语音语速」底部面板与「设置 → 语音」共用；选中即回调。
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
    final AppPalette p = context.palette;
    final List<double> options = <double>[
      ...canonicalRates,
      if (!canonicalRates.any((double rate) => (rate - value).abs() < 0.001))
        value,
    ]..sort();
    return AppSelect<double>(
      fieldKey: fieldKey,
      semanticLabel: context.t('profile.speechRate'),
      leading: Icon(
        Icons.speed_rounded,
        size: 19,
        color: p.inkSecondary,
      ),
      value: value,
      options: <AppSelectOption<double>>[
        for (final double rate in options)
          AppSelectOption<double>(
            value: rate,
            label: speechRateLabel(context, rate),
            optionKey: ValueKey<String>(
              'speechRate.option.${rate.toStringAsFixed(1)}',
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
