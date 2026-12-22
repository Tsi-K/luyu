import 'package:flutter/material.dart';

import '../../audio/scoring/oral_scorer.dart';
import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import 'widgets/answer_reveal.dart';
import 'widgets/practice_recorder.dart';
import 'widgets/rubric_panel.dart';

/// 行程规划：把一段游客需求翻译成「行程 + 报价」的口头方案。
///
/// 首版不接真实报价系统：框架由画像字段拼出来，价格只做参考口径，
/// 重点训练的是「先复述需求，再给结构，最后报数字」的说话顺序。
class ItineraryPage extends StatefulWidget {
  const ItineraryPage({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<ItineraryPage> createState() => _ItineraryPageState();
}

class _ItineraryPageState extends State<ItineraryPage> {
  List<OralTask>? _tasks;
  int _index = 0;
  int _round = 0;
  final Map<String, int> _scores = <String, int>{};
  OralScore? _autoScore;

  List<OralTask> get _list => _tasks ?? const <OralTask>[];

  OralTask get _task => _list[_index];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tasks != null) {
      return;
    }
    _tasks = ContentScope.of(context).bundle.oral.byType('itinerary');
    _index =
        _tasks!.isEmpty ? 0 : widget.initialIndex.clamp(0, _tasks!.length - 1);
  }

  int get _totalScore =>
      _scores.values.fold<int>(0, (int sum, int score) => sum + score);

  void _save({bool next = false}) {
    context.learning.markPractised(
      _task.id,
      selfScore: _totalScore > 0
          ? _totalScore
          : _autoScore?.outOf(_task.rubric.maxScore),
    );
    if (!next) {
      return;
    }
    setState(() {
      if (_list.length > 1) {
        _index = (_index + 1) % _list.length;
      }
      _round += 1;
      _scores.clear();
      _autoScore = null;
    });
  }

  /// 由画像字段拼出的行程骨架：只在有字段时给建议，字段缺失就跳过。
  List<String> _outline(ProfileConstraints c) {
    final int days = c.days > 0 ? c.days : 2;
    final String start = c.startCity.trim().isEmpty ? '吉隆坡' : c.startCity;
    final List<String> ideas =
        c.interests.isEmpty ? const <String>['城市地标', '本地美食'] : c.interests;
    final List<String> lines = <String>[];
    for (int day = 1; day <= days; day++) {
      if (day == 1) {
        lines.add('第 1 天 · $start 接机，${ideas.first}');
      } else if (day == days) {
        lines.add('第 $day 天 · 自由活动，送机');
      } else {
        lines.add('第 $day 天 · ${ideas[(day - 1) % ideas.length]}');
      }
    }
    if (c.diet.isNotEmpty) {
      lines.add('全程餐食备注：${c.diet.join('、')}');
    }
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;

    if (_list.isEmpty) {
      return Scaffold(
        backgroundColor: p.canvas,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              AppTopBar(title: context.t('practice.itinerary'), back: true),
              Expanded(
                child: Center(
                  child: Text(
                    context.localized(
                      '内容包里还没有行程题',
                      'No itinerary tasks are available in the content pack yet.',
                      'Belum ada tugasan itinerari dalam pek kandungan.',
                    ),
                    style: context.tt.bodyMedium?.copyWith(color: p.inkMuted),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final OralTask task = _task;
    final ProfileConstraints c = task.constraints;
    final bool practised = context.learning.isPractised(task.id);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('practice.itinerary'),
              subtitle: context.tn('practice.question', <String, String>{
                'n': '${_index + 1}',
                'total': '${_list.length}',
              }),
              back: true,
            ),
            Expanded(
              child: AppScrollView(
                children: <Widget>[
                  AppCard(
                    padding: const EdgeInsets.all(AppSpace.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            AppTag(
                              label: context.localized(
                                '游客需求',
                                'Visitor brief',
                                'Keperluan tetamu',
                              ),
                              tone: AppTagTone.primary,
                              dense: true,
                            ),
                            const SizedBox(width: AppSpace.sm),
                            AppTag(label: task.level, dense: true),
                            const Spacer(),
                            if (practised)
                              AppTag(
                                label: context.t('practice.done'),
                                tone: AppTagTone.success,
                                dense: true,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.md),
                        Text(
                          task.prompt.zh,
                          style: context.tt.bodyLarge?.copyWith(height: 1.8),
                        ),
                        if (task.prompt.en.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpace.xs),
                          Text(
                            task.prompt.en,
                            style: context.tt.bodySmall?.copyWith(
                              color: p.inkSecondary,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Wrap(
                    spacing: AppSpace.sm,
                    runSpacing: AppSpace.sm,
                    children: <Widget>[
                      if (c.days > 0)
                        AppTag(
                          label: context.tn('practice.days', <String, String>{
                            'n': '${c.days}',
                          }),
                          tone: AppTagTone.sand,
                          dense: true,
                        ),
                      if (c.pax > 0)
                        AppTag(
                          label: context.tn('practice.pax', <String, String>{
                            'n': '${c.pax}',
                          }),
                          tone: AppTagTone.sand,
                          dense: true,
                        ),
                      if (c.startCity.trim().isNotEmpty)
                        AppTag(
                          label: context.tn(
                            'practice.startCity',
                            <String, String>{'c': c.startCity},
                          ),
                          dense: true,
                        ),
                      if (c.budget.isNotEmpty)
                        AppTag(
                          label:
                              '${context.t('practice.budgetLabel')} · ${c.budget}',
                          dense: true,
                        ),
                      for (final String interest in c.interests)
                        AppTag(label: interest, dense: true),
                      if (c.diet.isNotEmpty)
                        AppTag(
                          label:
                              '${context.t('practice.diet')} · ${c.diet.join('、')}',
                          dense: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xl),
                  Text(
                    context.t('practice.planTitle'),
                    style: context.tt.labelSmall?.copyWith(
                      color: p.inkMuted,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  AppCard(
                    tone: AppCardTone.muted,
                    padding: const EdgeInsets.all(AppSpace.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        for (final String line in _outline(c))
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpace.xs,
                            ),
                            child: Text(
                              line,
                              style: context.tt.bodySmall?.copyWith(
                                height: 1.6,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  if (c.budget.isNotEmpty) ...<Widget>[
                    Text(
                      context.t('practice.priceTitle'),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkMuted,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    Text(
                      context.localized(
                        '预算档位：${c.budget}。'
                            '${c.pax > 0 ? '按 ${c.pax} 人给人均区间，' : ''}'
                            '签约前再落到具体数字，不要凭印象报一个精确价。',
                        'Budget tier: ${c.budget}. '
                            '${c.pax > 0 ? 'Quote a per-person range for ${c.pax} people, ' : ''}'
                            'then confirm exact figures before signing—never guess a precise price.',
                        'Lapisan bajet: ${c.budget}. '
                            '${c.pax > 0 ? 'Beri julat setiap orang untuk ${c.pax} orang, ' : ''}'
                            'kemudian tetapkan angka tepat sebelum menandatangani—jangan agak harga.',
                      ),
                      style: context.tt.bodySmall?.copyWith(height: 1.7),
                    ),
                    const SizedBox(height: AppSpace.lg),
                  ],
                  const SizedBox(height: AppSpace.lg),
                  PracticeRecorder(
                    key: ValueKey<String>('itin-${task.id}-$_round'),
                    targetSeconds: OralScorer.expectedSeconds(task),
                    task: task,
                    onScore: (OralScore? score) {
                      final int? overall = score?.overall;
                      if (score == null ||
                          !score.isScored ||
                          overall == null ||
                          !mounted) {
                        return;
                      }
                      context.learning.recordFollowScore(task.id, overall);
                      setState(() => _autoScore = score);
                    },
                  ),
                  const SizedBox(height: AppSpace.lg),
                  AnswerReveal(answer: task.displayAnswer),
                  const SizedBox(height: AppSpace.lg),
                  RubricPanel(
                    rubric: task.rubric,
                    values: _scores,
                    onChanged: (String dimension, int score) {
                      setState(() => _scores[dimension] = score);
                    },
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    context.t('practice.recordedNote'),
                    style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _save(),
                          child: Text(context.t('practice.markDone')),
                        ),
                      ),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => _save(next: true),
                          child: Text(context.t('practice.next')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.x3l),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
