import 'package:flutter/material.dart';

import '../../../content/content_models.dart';
import '../../../core/app_scope.dart';
import '../../../design/tokens.dart';
import '../../../design/widgets/app_card.dart';
import '../../../design/widgets/app_tag.dart';

/// 自评面板：内容 / 语言 / 流利三项，各 0–2 分。
///
/// 不做自动评分 —— 浏览器端离线跑不了可信的打分模型，硬做只会误导。
/// 这里把「评分标准」原样摊开，让学习者对着标准给自己打分。
class RubricPanel extends StatelessWidget {
  const RubricPanel({
    super.key,
    required this.rubric,
    required this.values,
    required this.onChanged,
  });

  final Rubric rubric;

  /// 维度 → 分值，维度用 content / language / fluency 作 key。
  final Map<String, int> values;
  final void Function(String dimension, int score) onChanged;

  int get total =>
      (values['content'] ?? 0) +
      (values['language'] ?? 0) +
      (values['fluency'] ?? 0);

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final int max = rubric.maxScore > 0 ? rubric.maxScore : 6;
    final bool passed = total >= rubric.passScore;
    final bool scored = total > 0;

    return AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  context.t('practice.selfScore'),
                  style: context.tt.titleSmall,
                ),
              ),
              AppTag(
                label: '$total / $max',
                tone: scored
                    ? (passed ? AppTagTone.success : AppTagTone.clay)
                    : AppTagTone.neutral,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            context.tn('practice.passLine', <String, String>{
              'n': '${rubric.passScore}',
            }),
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
          ),
          const SizedBox(height: AppSpace.md),
          for (final (String key, String label, String description)
              in <(String, String, String)>[
            ('content', context.t('practice.content'), rubric.content),
            ('language', context.t('practice.language'), rubric.language),
            ('fluency', context.t('practice.fluency'), rubric.fluency),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Text(
                        label,
                        style: context.tt.labelMedium?.copyWith(
                          color: p.ink,
                        ),
                      ),
                      const Spacer(),
                      for (final int score in <int>[0, 1, 2])
                        Padding(
                          padding: const EdgeInsets.only(left: AppSpace.xs),
                          child: ChoiceChip(
                            label: Text('$score'),
                            selected: values[key] == score,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => onChanged(key, score),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          if (scored && !rubric.isComplete)
            Text(
              context.t('practice.rubricIncomplete'),
              style: context.tt.labelSmall?.copyWith(color: p.warning),
            ),
        ],
      ),
    );
  }
}
