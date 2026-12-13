import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../core/app_scope.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/app_progress.dart';
import '../../design/widgets/placeholders.dart';
import '../../design/widgets/section_header.dart';

/// 学习进度：关键指标、四项能力、近七日时长、场景完成情况。
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key, this.embedded = true});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final LearningController learning = context.learning;
    final ContentBundle bundle = ContentScope.of(context).bundle;
    final int oralTotal =
        bundle.oral.byType('randomQa').length +
        bundle.oral.byType('guidePractice').length +
        bundle.oral.byType('itinerary').length;

    final int oralDone = learning.doneItems
        .where(
          (String id) =>
              id.startsWith('qa.') ||
              id.startsWith('gp.') ||
              id.startsWith('itin.'),
        )
        .length;

    final List<({int done, String label, IconData icon, int total})> boards =
        <({int done, String label, IconData icon, int total})>[
      (
        done: learning.doneItemsUnder('exp.'),
        label: context.t('board.expressions.title'),
        icon: Icons.chat_bubble_outline_rounded,
        total: bundle.expressions.itemCount,
      ),
      (
        done: learning.doneItemsUnder('gd.'),
        label: context.t('board.guide.title'),
        icon: Icons.place_outlined,
        total: bundle.guide.scripts.length,
      ),
      (
        done: learning.doneItemsUnder('dlg.'),
        label: context.t('board.dialogue.title'),
        icon: Icons.forum_outlined,
        total: bundle.dialogue.scenes.length,
      ),
      (
        done: oralDone,
        label: context.t('board.oral.title'),
        icon: Icons.mic_none_rounded,
        total: oralTotal,
      ),
    ];

    final bool isEmpty = learning.completedSceneCount == 0 &&
        learning.results.isEmpty &&
        learning.savedCount == 0;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('progress.title'),
              subtitle: isEmpty ? context.t('progress.empty') : null,
              back: !embedded,
              border: false,
            ),
            Expanded(
              child: AppScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.xs,
                  AppSpace.page,
                  AppSpace.x3l,
                ),
                children: <Widget>[
                  // --- 三个关键指标 --------------------------------------
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpace.lg,
                      horizontal: AppSpace.sm,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        Expanded(
                          child: Center(
                            child: MetricBlock(
                              value: '${learning.weeklyMinutes}',
                              unit: context.t('common.minutes'),
                              label: context.t('progress.totalTime'),
                              color: p.primary,
                            ),
                          ),
                        ),
                        const _VDivider(),
                        Expanded(
                          child: Center(
                            child: MetricBlock(
                              value: '${learning.completedSceneCount}',
                              unit: '/ ${MockData.scenes.length}',
                              label: context.t('progress.scenesDone'),
                              color: p.clay,
                            ),
                          ),
                        ),
                        const _VDivider(),
                        Expanded(
                          child: Center(
                            child: MetricBlock(
                              value: '${MockData.vocab.length}',
                              unit: context.t('common.words'),
                              label: context.t('progress.wordsLearned'),
                              color: p.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // --- 四大板块完成度 ----------------------------------------
                  SectionHeader(
                    title: context.t('progress.boards'),
                    subtitle: '打开详情即计入「已看」',
                  ),
                  AppCard(
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < boards.length; i++)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: i == boards.length - 1
                                  ? 0
                                  : AppSpace.md,
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  boards[i].icon,
                                  size: 16,
                                  color: p.inkMuted,
                                ),
                                const SizedBox(width: AppSpace.sm),
                                Expanded(
                                  child: AppProgressBar(
                                    value: boards[i].total == 0
                                        ? 0
                                        : (boards[i].done / boards[i].total)
                                            .clamp(0.0, 1.0),
                                    height: 6,
                                    label: boards[i].label,
                                    trailing: context.tn(
                                      'progress.boardDone',
                                      <String, String>{
                                        'done': '${boards[i].done}',
                                        'total': '${boards[i].total}',
                                      },
                                    ),
                                    color: i.isEven ? p.primary : p.success,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),

                  // --- 口语训练 -------------------------------------------------
                  SectionHeader(
                    title: context.t('progress.oral'),
                    subtitle:
                        '${learning.practisedCount} ${context.t('progress.oralPractised')}',
                  ),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.lg,
                      vertical: AppSpace.sm,
                    ),
                    child: Column(
                      children: <Widget>[
                        AppListTile(
                          title: context.t('progress.oralPractised'),
                          trailing: Text('${learning.practisedCount}'),
                        ),
                        AppListTile(
                          title: context.t('progress.oralSeconds'),
                          trailing:
                              Text(_formatSeconds(learning.recordedSeconds)),
                        ),
                        AppListTile(
                          title: context.t('progress.followCount'),
                          trailing: Text('${learning.followReadCount}'),
                        ),
                        AppListTile(
                          title: context.t('progress.followGrades'),
                          trailing: Text(
                            '${learning.followGradeCount(2)} / '
                            '${learning.followGradeCount(1)} / '
                            '${learning.followGradeCount(0)}',
                          ),
                        ),
                        AppListTile(
                          title: context.t('progress.selfScore'),
                          trailing: Text(
                            learning.averageSelfScore == null
                                ? '—'
                                : '${learning.averageSelfScore!.toStringAsFixed(1)} / 6',
                          ),
                          showDivider: false,
                        ),
                      ],
                    ),
                  ),

                  // --- 近七日 -------------------------------------------------
                  SectionHeader(
                    title: context.t('progress.weekly'),
                    subtitle:
                        '${learning.weeklyMinutes} ${context.t('common.minutes')}',
                  ),
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.lg,
                      AppSpace.lg,
                      AppSpace.lg,
                      AppSpace.md,
                    ),
                    child: _WeekBars(values: MockData.weeklyMinutes),
                  ),

                  // --- 场景完成情况 --------------------------------------------
                  SectionHeader(
                    title: context.t('progress.sceneList'),
                    subtitle: '${(learning.courseProgress * 100).round()}% · '
                        '${learning.completedSceneCount}/${MockData.scenes.length}',
                  ),
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.lg,
                      AppSpace.md,
                      AppSpace.lg,
                      AppSpace.md,
                    ),
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < MockData.scenes.length; i++)
                          AppListTile(
                            title: MockData.scenes[i].title.of(
                              context.language,
                            ),
                            subtitle: MockData.scenes[i].theme.label,
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpace.sm + 2,
                            ),
                            showDivider: i < MockData.scenes.length - 1,
                            leading: SceneCover(
                              tone: CoverPalette.byIndex(
                                MockData.scenes[i].toneIndex,
                              ),
                              variant: MockData.scenes[i].artVariant,
                              height: 42,
                              width: 42,
                              radius: AppRadius.xs,
                            ),
                            trailing: _SceneState(
                              done: learning.isSceneDone(
                                MockData.scenes[i].id,
                              ),
                              ratio: learning
                                  .resultFor(MockData.scenes[i].id)
                                  ?.ratio,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VDivider extends StatelessWidget {
  const _VDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppStroke.hair,
      height: 34,
      color: context.palette.line,
    );
  }
}

class _SceneState extends StatelessWidget {
  const _SceneState({required this.done, this.ratio});

  final bool done;
  final double? ratio;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (done) {
      return Icon(Icons.check_circle_rounded, size: 20, color: p.success);
    }
    if (ratio != null) {
      return Text(
        '${(ratio! * 100).round()}%',
        style: context.tt.labelSmall?.copyWith(color: p.primary),
      );
    }
    return Text(
      '未开始',
      style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
    );
  }
}

/// 近七日柱状图（纯代码绘制，无外链图片）。
class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.values});

  final List<int> values;

  static const List<String> _labels = <String>[
    '一',
    '二',
    '三',
    '四',
    '五',
    '六',
    '日',
  ];

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    int maxValue = 1;
    for (final int v in values) {
      if (v > maxValue) {
        maxValue = v;
      }
    }
    final int todayIndex = values.length - 1;

    return SizedBox(
      height: 132,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          for (int i = 0; i < values.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      '${values[i]}',
                      style: context.tt.labelSmall?.copyWith(
                        color: i == todayIndex ? p.primary : p.inkMuted,
                        fontWeight:
                            i == todayIndex ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedContainer(
                      duration: AppMotion.slow + Duration(milliseconds: i * 40),
                      curve: AppMotion.emphasized,
                      height: 6 + (values[i] / maxValue) * 74,
                      decoration: BoxDecoration(
                        color: i == todayIndex ? p.primary : p.primarySoft,
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _labels[i],
                      style: context.tt.labelSmall?.copyWith(
                        color: i == todayIndex ? p.ink : p.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _formatSeconds(int seconds) {
  final int m = seconds ~/ 60;
  final int s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}
