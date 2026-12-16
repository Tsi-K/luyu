import 'package:flutter/material.dart';

import '../design/tokens.dart';
import '../design/widgets/app_button.dart';
import '../design/widgets/app_card.dart';
import '../design/widgets/app_tag.dart';
import 'app_scope.dart';

/// 分级展示与标准说明。
///
/// 内容源与旧版数据用 A0/A1/A2 存等级（改结构会牵连内容管线），
/// 界面上统一把 A0 显示为 Pre-A1，并在触手可及的位置解释三个等级的含义。
String _levelKey(String code) {
  switch (code.toUpperCase()) {
    case 'A0':
      return 'a0';
    case 'A2':
      return 'a2';
    case 'A1':
    default:
      return 'a1';
  }
}

String levelShort(BuildContext context, String code) =>
    context.t('level.${_levelKey(code)}.short');

String levelName(BuildContext context, String code) =>
    context.t('level.${_levelKey(code)}.name');

String levelLabel(BuildContext context, String code) =>
    '${levelShort(context, code)} · ${levelName(context, code)}';

/// 一个组里可能混排多个等级；标签显示最短到最高的跨度。
String levelRangeLabel(BuildContext context, Iterable<String> codes) {
  const List<String> order = <String>['A0', 'A1', 'A2'];
  final List<String> present = codes
      .map((String c) => c.toUpperCase())
      .where(order.contains)
      .toSet()
      .toList()
    ..sort((String a, String b) => order.indexOf(a).compareTo(order.indexOf(b)));
  if (present.isEmpty) {
    return levelShort(context, 'A1');
  }
  if (present.length == 1) {
    return levelShort(context, present.first);
  }
  return '${levelShort(context, present.first)}–${levelShort(context, present.last)}';
}

Future<void> showLevelGuideSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (BuildContext ctx) => const _LevelGuideSheet(),
  );
}

class _LevelGuideSheet extends StatelessWidget {
  const _LevelGuideSheet();

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.page,
          AppSpace.lg,
          AppSpace.page,
          AppSpace.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              context.t('level.guide.title'),
              style: context.tt.titleLarge,
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              context.t('level.guide.intro'),
              style: context.tt.bodySmall?.copyWith(
                color: p.inkSecondary,
                height: 1.7,
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            for (final String code in <String>['A0', 'A1', 'A2']) ...<Widget>[
              AppCard(
                tone: AppCardTone.muted,
                padding: const EdgeInsets.all(AppSpace.md),
                margin: const EdgeInsets.only(bottom: AppSpace.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppTag(
                      label: levelShort(context, code),
                      tone: AppTagTone.primary,
                      dense: true,
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            levelName(context, code),
                            style: context.tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.t('level.${_levelKey(code)}.desc'),
                            style: context.tt.bodySmall?.copyWith(
                              color: p.inkSecondary,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpace.sm),
            Text(
              context.t('level.guide.footnote'),
              style: context.tt.labelSmall?.copyWith(
                color: p.inkMuted,
                height: 1.6,
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            SizedBox(
              width: double.infinity,
              child: AppButton(
                label: context.t('level.guide.close'),
                variant: AppButtonVariant.tonal,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
