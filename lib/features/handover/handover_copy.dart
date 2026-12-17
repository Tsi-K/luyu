import 'package:flutter/widgets.dart';

import '../../core/app_scope.dart';
import '../../core/app_language.dart';
import 'shift_models.dart';

/// 交班台原型的中英双语气泡。中文是学习内容的主语言，英文作为界面辅助；
/// 马来语界面暂以英文兜底（和现有内容层的 aux 字段同一策略）。
String handoverText(BuildContext context, String zh, String en) {
  return context.language == AppLanguage.zh ? zh : en;
}

const Map<String, List<String>> _tagLabels = <String, List<String>>{
  'greet': <String>['问候', 'Greet'],
  'room': <String>['核对房号', 'Confirm room'],
  'floor': <String>['楼层', 'Floor'],
  'luggage': <String>['行李', 'Luggage'],
  'wakeup': <String>['叫醒', 'Wake-up'],
  'taxi': <String>['叫车', 'Taxi'],
  'confirm': <String>['约定确认', 'Confirm plan'],
  'handoff': <String>['交接便笺', 'Handover note'],
  'allergy': <String>['过敏', 'Allergy'],
  'kitchen': <String>['后厨', 'Kitchen'],
  'check': <String>['逐项核对', 'Double-check'],
  'time': <String>['赶时间', 'Time'],
  'swap': <String>['换菜', 'Swap dish'],
  'tea': <String>['热茶', 'Warm tea'],
  'separate': <String>['分开操作', 'Separate'],
  'comp': <String>['折扣', 'Discount'],
  'manager': <String>['经理', 'Manager'],
  'weather': <String>['天气', 'Weather'],
  'plan': <String>['备选', 'Plan B'],
  'info': <String>['问路况', 'Check route'],
  'indoor': <String>['室内', 'Indoor'],
  'gear': <String>['防滑', 'Grip'],
  'access': <String>['无障碍', 'Access'],
  'care': <String>['照顾', 'Care'],
  'route': <String>['平路', 'Flat route'],
  'wheelchair': <String>['轮椅', 'Wheelchair'],
  'bus': <String>['接驳车', 'Shuttle'],
  'call': <String>['联系司机', 'Call driver'],
};

String handoverTagLabel(BuildContext context, String tag) {
  final List<String>? pair = _tagLabels[tag];
  if (pair == null) return tag;
  return handoverText(context, pair[0], pair[1]);
}

String shiftLevelShort(ShiftLevel level) {
  switch (level) {
    case ShiftLevel.a0:
      return 'A0';
    case ShiftLevel.a1:
      return 'A1';
    case ShiftLevel.a2:
      return 'A2';
  }
}

/// 档位的三个字气质名。和 CEFR 对应，但让学习者一眼知道「这一档要做到什么」。
String shiftLevelMood(BuildContext context, ShiftLevel level) {
  switch (level) {
    case ShiftLevel.a0:
      return handoverText(context, '先开口', 'Start');
    case ShiftLevel.a1:
      return handoverText(context, '能顶上', 'Steady');
    case ShiftLevel.a2:
      return handoverText(context, '会兜底', 'Savvy');
  }
}

String shiftLevelPromise(BuildContext context, ShiftLevel level) {
  switch (level) {
    case ShiftLevel.a0:
      return handoverText(
        context,
        '给完整句，每轮选 2 块——先把一句顶用的话说完整。',
        'Full sentences, 2 blocks per round — finish one useful reply.',
      );
    case ShiftLevel.a1:
      return handoverText(
        context,
        '给意思块，每轮选 3 块——自己组织顺序，再补一步。',
        'Meaning blocks, 3 per round — build the order and add one step.',
      );
    case ShiftLevel.a2:
      return handoverText(
        context,
        '去掉基础问候，每轮选 3 块——要接住意外，也要留下交接。',
        'No starter blocks, 3 per round — handle surprises and leave a trace.',
      );
  }
}

ShiftLevel shiftLevelFromCode(String code) {
  return ShiftLevel.fromCode(code);
}
