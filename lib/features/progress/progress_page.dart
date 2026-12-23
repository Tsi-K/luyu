import 'package:flutter/material.dart';

import '../../content/content_l10n.dart';
import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../core/router.dart';
import '../../design/app_density.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_list_tile.dart';
import '../../design/widgets/app_progress.dart';
import '../../design/widgets/purpose_note.dart';
import '../../design/widgets/section_header.dart';
import '../academy/academy_summary_cards.dart';
import '../academy/ayou_companion.dart';
import '../guide/tour_targets.dart';

/// 学习进度：关键指标、四项能力、近七日时长、场景完成情况。
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key, this.embedded = true});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final bool compact = density.compact;
    final LearningController learning = context.learning;
    final ContentBundle bundle = ContentScope.of(context).bundle;
    final int oralTotal = bundle.oral.byType('randomQa').length +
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

    final List<DialogueScene> scenes = bundle.dialogue.scenes;
    final int doneScenes =
        scenes.where((DialogueScene s) => learning.isItemDone(s.id)).length;
    final List<int> weekMinutes = learning.lastSevenDayMinutes;
    final DateTime today = DateTime.now();
    final List<String> weekLabels = <String>[
      for (int i = 6; i >= 0; i--)
        _weekdayLabel(DateTime(today.year, today.month, today.day - i).weekday),
    ];

    final bool isEmpty = learning.doneItems.isEmpty &&
        learning.results.isEmpty &&
        learning.savedCount == 0 &&
        learning.totalMinutes == 0;

    return AppCompactScope(
      child: Scaffold(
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
                tourTab: embedded ? 3 : null,
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.page,
                  AppSpace.xs,
                  AppSpace.page,
                  AppSpace.x3l,
                ),
                children: <Widget>[
                  // --- 三个关键指标 --------------------------------------
                  tourAnchorIf(
                    embedded,
                    TourTargets.progressMetrics,
                    AppCard(
                      padding: EdgeInsets.symmetric(
                        vertical: compact ? 10 : AppSpace.lg,
                        horizontal: compact ? AppSpace.xs : AppSpace.sm,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          Expanded(
                            child: Center(
                              child: MetricBlock(
                                value: '${learning.totalMinutes}',
                                unit: context.t('common.minutes'),
                                label: context.t('progress.totalTime'),
                                color: p.fizz?.pop(0) ?? p.primary,
                              ),
                            ),
                          ),
                          const _VDivider(),
                          Expanded(
                            child: Center(
                              child: MetricBlock(
                                value: '$doneScenes',
                                unit: '/ ${scenes.length}',
                                label: context.t('progress.scenesDone'),
                                color: p.fizz?.pop(1) ?? p.clay,
                              ),
                            ),
                          ),
                          const _VDivider(),
                          Expanded(
                            child: Center(
                              child: MetricBlock(
                                value: '${learning.masteredVocabCount}',
                                unit: context.t('common.words'),
                                label: context.t('progress.wordsLearned'),
                                color: p.fizz?.pop(2) ?? p.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? AppSpace.sm : AppSpace.md),
                  PurposeNote(_progressText(
                    context,
                    '这一页只负责回答「我学到哪儿了」：看累计时长、四大板块完成度、口语统计和最近七天的节奏；不在这里开始新课。',
                    'This page answers “how far have I got?”: study time, completion of the four tracks, speaking stats and the last seven days. Start new lessons elsewhere.',
                    'Halaman ini menjawab “sejauh mana saya belajar?”: masa belajar, penyelesaian empat laluan, statistik bertutur dan tujuh hari terakhir. Mulakan pelajaran baharu di tempat lain.',
                  )),

                  // --- 四大板块完成度 ----------------------------------------
                  SectionHeader(
                    title: context.t('progress.boards'),
                    subtitle: context.t('progress.boardsHint'),
                  ),
                  AppCard(
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < boards.length; i++)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: i == boards.length - 1
                                  ? 0
                                  : (compact ? 8 : AppSpace.md),
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  boards[i].icon,
                                  size: 16,
                                  color: p.fizz?.pop(i) ?? p.inkMuted,
                                ),
                                const SizedBox(width: AppSpace.sm),
                                Expanded(
                                  child: AppProgressBar(
                                    value: boards[i].total == 0
                                        ? 0
                                        : (boards[i].done / boards[i].total)
                                            .clamp(0.0, 1.0),
                                    height: compact ? 5 : 6,
                                    label: boards[i].label,
                                    trailing: context.tn(
                                      'progress.boardDone',
                                      <String, String>{
                                        'done': '${boards[i].done}',
                                        'total': '${boards[i].total}',
                                      },
                                    ),
                                    color: p.fizz?.pop(i) ??
                                        (i.isEven ? p.primary : p.success),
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
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? AppSpace.sm : AppSpace.lg,
                      vertical: compact ? 2 : AppSpace.sm,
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
                    padding: EdgeInsets.fromLTRB(
                      compact ? AppSpace.md : AppSpace.lg,
                      compact ? AppSpace.md : AppSpace.lg,
                      compact ? AppSpace.md : AppSpace.lg,
                      compact ? AppSpace.sm : AppSpace.md,
                    ),
                    child: _WeekBars(values: weekMinutes, labels: weekLabels),
                  ),

                  // --- 场景完成情况 --------------------------------------------
                  SectionHeader(
                    title: context.t('progress.sceneList'),
                    subtitle:
                        '${(scenes.isEmpty ? 0 : (doneScenes * 100 / scenes.length).round())}% · '
                        '$doneScenes/${scenes.length}',
                  ),
                  AppCard(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 10 : AppSpace.lg,
                      compact ? AppSpace.sm : AppSpace.md,
                      compact ? 10 : AppSpace.lg,
                      compact ? AppSpace.sm : AppSpace.md,
                    ),
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < scenes.length; i++)
                          AppListTile(
                            title: scenes[i].title.localized(context.language),
                            subtitle: '${scenes[i].exchanges.length} '
                                '${context.t('board.unit.exchanges')} · '
                                '${scenes[i].level}',
                            padding: EdgeInsets.symmetric(
                              vertical: compact ? 7 : AppSpace.sm + 2,
                            ),
                            showDivider: i < scenes.length - 1,
                            leading: AppTileGlyph(
                              icon: _topicIcon(scenes[i].topic),
                              size: 36,
                            ),
                            trailing: _SceneState(
                              done: learning.isItemDone(scenes[i].id),
                            ),
                            onTap: () =>
                                Routes.openDialogue(context, scenes[i]),
                          ),
                      ],
                    ),
                  ),

                  // --- 闯关成长：徽章册与阿游学习报告 ------------------------
                  SectionHeader(
                    title: context.t('progress.growth'),
                    subtitle: context.t('progress.growthHint'),
                  ),
                  AcademyBadgeSection(controller: context.academy),
                  SizedBox(height: compact ? AppSpace.md : AppSpace.lg),
                  AyouLearningReportCard(
                    report: ayouReport(context.academy),
                  ),
                ],
              ),
            ),
          ],
        ),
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

String _progressText(BuildContext context, String zh, String en, String ms) {
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

class _SceneState extends StatelessWidget {
  const _SceneState({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (done) {
      return Icon(Icons.check_circle_rounded, size: 20, color: p.success);
    }
    return Text(
      context.t('progress.notStarted'),
      style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
    );
  }
}

/// 近七日柱状图（纯代码绘制，无外链图片）。
class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.values, required this.labels});

  final List<int> values;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final AppDensity density = AppDensity.of(context);
    final AppFizzTheme? fizz = p.fizz;
    int maxValue = 1;
    for (final int v in values) {
      if (v > maxValue) {
        maxValue = v;
      }
    }
    final int todayIndex = values.length - 1;
    final Color todayAccent = fizz?.pop(todayIndex % 4) ?? p.primary;

    return SizedBox(
      height: density.compact ? 106 : 132,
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
                        color: i == todayIndex ? todayAccent : p.inkMuted,
                        fontWeight:
                            i == todayIndex ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedContainer(
                      duration: AppMotion.slow + Duration(milliseconds: i * 40),
                      curve: AppMotion.emphasized,
                      height: 5 +
                          (values[i] / maxValue) * (density.compact ? 56 : 74),
                      decoration: BoxDecoration(
                        color: i == todayIndex
                            ? todayAccent
                            : (fizz?.wash(i % 4) ?? p.primarySoft),
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      labels[i],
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

IconData _topicIcon(String topic) {
  switch (topic) {
    case 'payment':
      return Icons.payments_outlined;
    case 'time':
      return Icons.schedule_outlined;
    case 'food':
      return Icons.restaurant_outlined;
    case 'checkin':
      return Icons.hotel_outlined;
    case 'room':
      return Icons.room_service_outlined;
    case 'dining':
      return Icons.dinner_dining_outlined;
    case 'shopping':
      return Icons.local_mall_outlined;
    case 'pickup':
      return Icons.airport_shuttle_outlined;
    case 'taxi':
      return Icons.local_taxi_outlined;
    case 'clinic':
      return Icons.local_hospital_outlined;
    case 'bank':
      return Icons.account_balance_outlined;
    default:
      return Icons.map_outlined;
  }
}

String _weekdayLabel(int weekday) {
  final int index = (weekday - 1).clamp(0, 6);
  return const <String>['一', '二', '三', '四', '五', '六', '日'][index];
}
