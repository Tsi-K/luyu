import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../tokens.dart';
import 'app_select.dart';

/// 每日学习目标的标准档位（分钟）。旧存档里的自定义值也会被保留在选项里。
const List<int> kDailyGoalMinuteOptions = <int>[5, 10, 15, 20, 30, 45];

/// 每日学习目标下拉：所有档位只在一个菜单里出现，选中即回调。
///
/// 「我的」顶栏学习目标面板与学习档案编辑共用；写入分别由调用方完成。
class DailyGoalSelect extends StatelessWidget {
  const DailyGoalSelect({
    super.key,
    required this.value,
    required this.onChanged,
    this.fieldKey = const Key('dailyGoal.select'),
  });

  final int value;
  final ValueChanged<int> onChanged;
  final Key fieldKey;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<int> options = <int>{...kDailyGoalMinuteOptions, value}.toList()
      ..sort();
    return AppSelect<int>(
      fieldKey: fieldKey,
      semanticLabel: context.t('profile.dailyGoal'),
      leading: Icon(
        Icons.flag_outlined,
        size: 19,
        color: p.inkSecondary,
      ),
      value: value,
      options: <AppSelectOption<int>>[
        for (final int minutes in options)
          AppSelectOption<int>(
            value: minutes,
            label: context.tn(
              'profile.goalMinutes',
              <String, String>{'n': '$minutes'},
            ),
            optionKey: ValueKey<String>('dailyGoal.option.$minutes'),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
