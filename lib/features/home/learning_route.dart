import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../content/content_schema.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_hover_scale.dart';
import '../guide/tour_targets.dart';

/// 学习路线：把四个板块收成一条「学 → 练 → 用」的路径。
///
/// 不是新的内容模块，只负责导航与进度展示；点击每一步仍然进入原来的
/// [BoardPage]，内容与学习记录保持同一条数据链。
class LearningRoute extends StatelessWidget {
  const LearningRoute({super.key, this.attachTourAnchor = false});

  /// 仅主导航课程页的常驻实例挂高亮锚点；push 的第二份页面不挂。
  final bool attachTourAnchor;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final ContentBundle bundle = ContentScope.of(context).bundle;
    final LearningController learning = context.learning;

    int countWhere(Iterable<String> ids) =>
        ids.where(learning.isItemDone).length;

    final List<_RouteStep> steps = <_RouteStep>[
      _RouteStep(
        board: BoardId.expressions,
        stepKey: 'home.route.step1',
        done: countWhere(<String>[
          for (final ExpressionGroup group in bundle.expressions.groups)
            for (final ContentItem item in group.items) item.id,
        ]),
        total: bundle.expressions.itemCount,
        unitKey: 'board.unit.items',
      ),
      _RouteStep(
        board: BoardId.guide,
        stepKey: 'home.route.step2',
        done: countWhere(
          bundle.guide.scripts.map((GuideScript s) => s.id),
        ),
        total: bundle.guide.scripts.length,
        unitKey: 'board.unit.scripts',
      ),
      _RouteStep(
        board: BoardId.dialogue,
        stepKey: 'home.route.step3',
        done: countWhere(
          bundle.dialogue.scenes.map((DialogueScene s) => s.id),
        ),
        total: bundle.dialogue.scenes.length,
        unitKey: 'board.unit.scenes',
      ),
      _RouteStep(
        board: BoardId.oral,
        stepKey: 'home.route.step4',
        done: countWhere(bundle.oral.tasks.map((OralTask t) => t.id)),
        total: bundle.oral.tasks.length,
        unitKey: 'board.unit.tasks',
      ),
    ];

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < steps.length; i++) ...<Widget>[
            if (i > 0)
              Padding(
                padding: EdgeInsets.only(left: density.compact ? 58 : 66),
                child: Container(height: AppStroke.hair, color: p.lineSoft),
              ),
            if (i == 0)
              tourAnchorIf(
                attachTourAnchor,
                TourTargets.coursesRoutes,
                _RouteRow(
                  key: ValueKey<String>(
                    'home.route.${steps[i].board.wireName}',
                  ),
                  index: i + 1,
                  step: steps[i],
                ),
              )
            else
              _RouteRow(
                key: ValueKey<String>(
                  'home.route.${steps[i].board.wireName}',
                ),
                index: i + 1,
                step: steps[i],
              ),
          ],
        ],
      ),
    );
  }
}

class _RouteStep {
  const _RouteStep({
    required this.board,
    required this.stepKey,
    required this.done,
    required this.total,
    required this.unitKey,
  });

  final BoardId board;
  final String stepKey;
  final int done;
  final int total;
  final String unitKey;
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({
    super.key,
    required this.index,
    required this.step,
  });

  final int index;
  final _RouteStep step;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final double badgeSize = density.compact ? 38 : 44;
    final AppFizzTheme? fizz = p.fizz;
    final int tone = (index - 1) % 4;
    final Color accent = fizz?.pop(tone) ?? p.primary;
    final Color badgeBg = fizz?.pop(tone) ?? p.primarySoft;
    final Color badgeFg = fizz?.onPop(tone) ?? p.primary;
    final String doneText = context
        .t('home.route.done')
        .replaceAll('{done}', '${step.done}')
        .replaceAll('{total}', '${step.total}');
    final double ratio =
        step.total == 0 ? 0 : (step.done / step.total).clamp(0.0, 1.0);
    final String label = '${context.t(step.stepKey)}，'
        '${context.t('${step.board.l10nKey}.title')}，$doneText';
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: AppHoverScale(
        hoverScale: 1.008,
        pressedScale: 0.994,
        child: InkWell(
          onTap: () => Routes.openBoard(context, step.board),
          borderRadius: BorderRadius.circular(AppRadius.md),
          focusColor: Colors.transparent,
          hoverColor: fade(accent, 0.055),
          splashColor: fade(accent, 0.10),
          highlightColor: fade(accent, 0.06),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: density.compact ? 10 : AppSpace.md,
              vertical: density.compact ? 9 : AppSpace.md + 2,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: badgeSize,
                  height: badgeSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Text(
                    '$index'.padLeft(2, '0'),
                    style: context.tt.titleSmall?.copyWith(
                      color: badgeFg,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                SizedBox(width: density.compact ? AppSpace.sm : AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.t(step.stepKey),
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkMuted,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.t('${step.board.l10nKey}.title'),
                        style: context.tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: AppSpace.sm,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            '${context.t('${step.board.l10nKey}.kicker')} · '
                            '${step.total} ${context.t(step.unitKey)}',
                            style: context.tt.bodySmall?.copyWith(
                              color: p.inkSecondary,
                            ),
                          ),
                          Text(
                            doneText,
                            style: context.tt.labelSmall?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: density.compact ? 6 : AppSpace.sm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: SizedBox(
                          height: 3,
                          child: Stack(
                            children: <Widget>[
                              Container(color: p.lineSoft),
                              FractionallySizedBox(
                                widthFactor: ratio,
                                child: Container(color: accent),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: p.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
