import 'package:flutter/material.dart';

import '../design/tokens.dart';
import '../design/widgets/app_button.dart';
import '../design/widgets/app_card.dart';
import '../design/widgets/app_tag.dart';
import 'app_scope.dart';
import 'proficiency.dart';

/// 分级展示与标准说明。
///
/// 0.8.0 起内容源、内容包与界面统一使用 CEFR 三级 A1 入门 / A2 基础 /
/// B1 进阶（见 [CefrLevel] 与 docs/LEVEL_FRAMEWORK.md）。旧存档里的 A0
/// 在读取时并入 A1，不再作为界面上的正式等级出现。
String _levelKey(String code) => CefrLevel.fromCode(code).name;

String levelShort(BuildContext context, String code) =>
    context.t('level.${_levelKey(code)}.short');

String levelName(BuildContext context, String code) =>
    context.t('level.${_levelKey(code)}.name');

String levelLabel(BuildContext context, String code) =>
    '${levelShort(context, code)} · ${levelName(context, code)}';

/// 一个组里可能混排多个等级；标签显示最短到最高的跨度。
String levelRangeLabel(BuildContext context, Iterable<String> codes) {
  final List<String> present = codes
      .map((String c) => c.toUpperCase())
      .where(CefrLevel.codes.contains)
      .toSet()
      .toList()
    ..sort(
      (String a, String b) => CefrLevel.fromCode(a)
          .index
          .compareTo(CefrLevel.fromCode(b).index),
    );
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
            for (final CefrLevel level in CefrLevel.ordered) ...<Widget>[
              AppCard(
                tone: AppCardTone.muted,
                padding: const EdgeInsets.all(AppSpace.md),
                margin: const EdgeInsets.only(bottom: AppSpace.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppTag(
                      label: levelShort(context, level.code),
                      tone: AppTagTone.primary,
                      dense: true,
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            levelName(context, level.code),
                            style: context.tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.t('level.${level.name}.desc'),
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
