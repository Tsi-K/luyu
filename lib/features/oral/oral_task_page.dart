import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';

import '../../content/content_models.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';

/// 口语题详情：先看清「要说什么」，再决定怎么录。
///
/// 录音与评分在 v0.2 接入；这一版把题面、约束、评分维度讲清楚，
/// 并用一个禁用态按钮明确「功能还没到」，而不是假装能录。
class OralTaskPage extends StatelessWidget {
  const OralTaskPage({super.key, required this.task});

  final OralTask task;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              back: true,
              eyebrow: _groupLabel(context),
              title: context.tn('oral.questionNo', <String, String>{
                'n': '${task.order}',
              }),
            ),
            Expanded(
              child: AppScrollView(
                children: <Widget>[
                  Text(
                    task.prompt.zh,
                    style: context.tt.headlineMedium?.copyWith(height: 1.5),
                  ),
                  if (task.prompt.pinyin.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      task.prompt.pinyin,
                      style: context.tt.bodyMedium?.copyWith(
                        color: p.inkSecondary,
                      ),
                    ),
                  ],
                  if (task.prompt.en.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpace.xs),
                    Text(
                      task.prompt.en,
                      style: context.tt.bodySmall?.copyWith(
                        color: p.inkMuted,
                        height: 1.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpace.md),
                  Wrap(
                    spacing: AppSpace.sm,
                    runSpacing: AppSpace.sm,
                    children: <Widget>[
                      AppTag(
                        label: '${context.t('oral.targetSec')} '
                            '${task.targetSec}${context.t('oral.second')}',
                        tone: AppTagTone.sand,
                        dense: true,
                      ),
                      if (task.level.isNotEmpty)
                        AppTag(label: task.level, dense: true),
                    ],
                  ),
                  if (!task.constraints.isEmpty) ...<Widget>[
                    const SizedBox(height: AppSpace.xl),
                    _ConstraintsBlock(constraints: task.constraints),
                  ],
                  if (task.mustInclude.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpace.xl),
                    _ChipBlock(
                      label: context.t('oral.mustInclude'),
                      values: task.mustInclude,
                      tone: AppTagTone.primary,
                    ),
                  ],
                  if (task.rubric.isComplete) ...<Widget>[
                    const SizedBox(height: AppSpace.xl),
                    _RubricBlock(rubric: task.rubric),
                  ],
                  const SizedBox(height: AppSpace.xl),
                  _PracticePanel(task: task),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _groupLabel(BuildContext context) {
    switch (task.type) {
      case 'randomQa':
        return context.t('oral.random');
      case 'guidePractice':
        return context.t('oral.guide');
      case 'itinerary':
        return context.t('oral.itinerary');
      default:
        return task.groupLabel;
    }
  }
}

class _ConstraintsBlock extends StatelessWidget {
  const _ConstraintsBlock({required this.constraints});

  final ProfileConstraints constraints;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<String> parts = <String>[
      if (constraints.days > 0) '${constraints.days} 天',
      if (constraints.pax > 0) '${constraints.pax} 人',
      if (constraints.startCity.isNotEmpty)
        '从 ${_city(constraints.startCity)} 出发',
      if (constraints.budget.isNotEmpty) constraints.budget,
      ...constraints.interests,
      for (final String diet in constraints.diet) '忌 $diet',
    ];

    return AppCard(
      tone: AppCardTone.muted,
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            context.t('oral.itinerary'),
            style: context.tt.labelSmall?.copyWith(
              color: p.inkMuted,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: <Widget>[
              for (final String part in parts) AppTag(label: part, dense: true),
            ],
          ),
        ],
      ),
    );
  }

  String _city(String value) {
    switch (value) {
      case 'kualalumpur':
        return '吉隆坡';
      case 'penang':
        return '槟城';
      case 'melaka':
        return '马六甲';
      default:
        return value;
    }
  }
}

class _ChipBlock extends StatelessWidget {
  const _ChipBlock({
    required this.label,
    required this.values,
    required this.tone,
  });

  final String label;
  final List<String> values;
  final AppTagTone tone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: context.tt.labelSmall?.copyWith(
            color: context.palette.inkMuted,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            for (final String value in values)
              AppTag(label: value, tone: tone, dense: true),
          ],
        ),
      ],
    );
  }
}

class _RubricBlock extends StatelessWidget {
  const _RubricBlock({required this.rubric});

  final Rubric rubric;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final List<(String, String)> rows = <(String, String)>[
      ('内容', rubric.content),
      ('语言', rubric.language),
      ('流利', rubric.fluency),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          context.t('oral.rubric'),
          style: context.tt.labelSmall?.copyWith(
            color: p.inkMuted,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        AppCard(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.sm,
            AppSpace.lg,
            AppSpace.sm,
          ),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < rows.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
                  decoration: BoxDecoration(
                    border: i < rows.length - 1
                        ? Border(
                            bottom: BorderSide(
                              color: p.lineSoft,
                              width: AppStroke.hair,
                            ),
                          )
                        : null,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SizedBox(
                        width: 44,
                        child: Text(
                          rows[i].$1,
                          style: context.tt.labelSmall?.copyWith(
                            color: p.inkMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          rows[i].$2,
                          style: context.tt.bodySmall?.copyWith(height: 1.5),
                        ),
                      ),
                      const SizedBox(width: AppSpace.sm),
                      Text(
                        '0–2',
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SampleBlock extends StatelessWidget {
  const _SampleBlock({required this.task});

  final OralTask task;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final String answer = task.displayAnswer;

    if (answer.isEmpty) {
      return AppCard(
        tone: AppCardTone.muted,
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Row(
          children: <Widget>[
            Icon(Icons.visibility_off_outlined, size: 18, color: p.inkMuted),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                context
                    .t(task.draft ? 'oral.samplePending' : 'oral.sampleHidden'),
                style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Text(answer, style: context.tt.bodyMedium?.copyWith(height: 1.65)),
    );
  }
}

/// 一轮口语练习的四个阶段：准备 → 计时 → 自评 → 结果。
///
/// v0.1 不做真录音（也不假装能录）：计时 + 自我评分 + 要点勾选，
/// 能完整走通「说一遍、再回看」的循环；录音与自动评分留给 v0.2。
enum _Stage { ready, running, review, done }

class _PracticePanel extends StatefulWidget {
  const _PracticePanel({required this.task});

  final OralTask task;

  @override
  State<_PracticePanel> createState() => _PracticePanelState();
}

class _PracticePanelState extends State<_PracticePanel> {
  static const List<String> _dimKeys = <String>[
    'oral.dim.content',
    'oral.dim.language',
    'oral.dim.fluency',
  ];

  _Stage _stage = _Stage.ready;
  Timer? _ticker;
  int _elapsed = 0;
  final List<int?> _scores = <int?>[null, null, null];
  final Set<String> _hits = <String>{};

  int get _total => _scores.fold(0, (int sum, int? v) => sum + (v ?? 0));
  bool get _allScored => _scores.every((int? v) => v != null);

  void _start() {
    _ticker?.cancel();
    setState(() {
      _stage = _Stage.running;
      _elapsed = 0;
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (Timer _) {
      setState(() => _elapsed++);
    });
  }

  void _stop() {
    _ticker?.cancel();
    setState(() => _stage = _Stage.review);
  }

  void _submit() {
    if (!_allScored) {
      return;
    }
    setState(() => _stage = _Stage.done);
  }

  void _reset() {
    _ticker?.cancel();
    setState(() {
      _stage = _Stage.ready;
      _elapsed = 0;
      _scores.fillRange(0, _scores.length, null);
      _hits.clear();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _Stage.ready:
        return _ready(context);
      case _Stage.running:
        return _running(context);
      case _Stage.review:
        return _review(context);
      case _Stage.done:
        return _done(context);
    }
  }

  Widget _ready(BuildContext context) {
    final AppPalette p = context.palette;
    return AppCard(
      tone: AppCardTone.muted,
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            context.t('oral.practiceHint'),
            style: context.tt.bodySmall?.copyWith(
              color: p.inkSecondary,
              height: 1.6,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          AppButton(
            label: context.t('oral.practiceStart'),
            icon: Icons.graphic_eq_rounded,
            expand: true,
            onPressed: _start,
          ),
        ],
      ),
    );
  }

  Widget _running(BuildContext context) {
    final AppPalette p = context.palette;
    final int target = widget.task.targetSec;
    final double progress =
        target <= 0 ? 0 : (_elapsed / target).clamp(0.0, 1.0);
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                _fmt(_elapsed),
                style: context.tt.displayMedium?.copyWith(
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures()
                  ],
                  height: 1,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '/ ${_fmt(target)}',
                  style: context.tt.bodySmall?.copyWith(color: p.inkMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: p.surfaceMuted,
              valueColor: AlwaysStoppedAnimation<Color>(p.primary),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          AppButton(
            label: context.t('oral.practiceStop'),
            variant: AppButtonVariant.tonal,
            expand: true,
            onPressed: _stop,
          ),
        ],
      ),
    );
  }

  Widget _review(BuildContext context) {
    final AppPalette p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (widget.task.mustInclude.isNotEmpty) ...<Widget>[
          Text(
            context.tn('oral.hitCount', <String, String>{
              'n': '${_hits.length}',
              'total': '${widget.task.mustInclude.length}',
            }),
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
          ),
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: <Widget>[
              for (final String point in widget.task.mustInclude)
                GestureDetector(
                  onTap: () => setState(() {
                    if (!_hits.remove(point)) {
                      _hits.add(point);
                    }
                  }),
                  child: AppTag(
                    label: point,
                    dense: true,
                    tone: _hits.contains(point)
                        ? AppTagTone.primary
                        : AppTagTone.neutral,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xl),
        ],
        Text(
          context.t('oral.practiceRate'),
          style: context.tt.labelSmall?.copyWith(
            color: p.inkMuted,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        AppCard(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.lg,
            AppSpace.xs,
            AppSpace.lg,
            AppSpace.xs,
          ),
          child: Column(
            children: <Widget>[
              for (int i = 0; i < _dimKeys.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
                  decoration: BoxDecoration(
                    border: i < _dimKeys.length - 1
                        ? Border(
                            bottom: BorderSide(
                              color: p.lineSoft,
                              width: AppStroke.hair,
                            ),
                          )
                        : null,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          context.t(_dimKeys[i]),
                          style: context.tt.bodyMedium,
                        ),
                      ),
                      _ScorePicker(
                        value: _scores[i],
                        onChanged: (int value) =>
                            setState(() => _scores[i] = value),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        AppButton(
          label: context.t('oral.submit'),
          expand: true,
          onPressed: _allScored ? _submit : null,
        ),
      ],
    );
  }

  Widget _done(BuildContext context) {
    final AppPalette p = context.palette;
    final Rubric rubric = widget.task.rubric;
    final bool passed = _total >= rubric.passScore;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AppCard(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                context.t('oral.scoreTotal'),
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
              ),
              const SizedBox(height: AppSpace.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    '$_total',
                    style: context.tt.displayMedium?.copyWith(height: 1),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4, left: 2),
                    child: Text(
                      ' / ${rubric.maxScore}',
                      style: context.tt.bodySmall?.copyWith(color: p.inkMuted),
                    ),
                  ),
                  const Spacer(),
                  AppTag(
                    label: passed
                        ? context.t('oral.scorePass')
                        : context.t('oral.scoreKeep'),
                    tone: passed ? AppTagTone.primary : AppTagTone.neutral,
                    dense: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                context.t('oral.scoreSaved'),
                style: context.tt.bodySmall?.copyWith(color: p.inkSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xl),
        Text(
          context.t('oral.sampleReveal'),
          style: context.tt.labelSmall?.copyWith(
            color: p.inkMuted,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        _SampleBlock(task: widget.task),
        const SizedBox(height: AppSpace.lg),
        AppButton(
          label: context.t('oral.scoreKeep'),
          variant: AppButtonVariant.tonal,
          expand: true,
          onPressed: _reset,
        ),
      ],
    );
  }

  String _fmt(int seconds) {
    final int m = seconds ~/ 60;
    final int s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}

/// 0 / 1 / 2 三档自评。
class _ScorePicker extends StatelessWidget {
  const _ScorePicker({required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Row(
      children: <Widget>[
        for (int score = 0; score <= 2; score++)
          Padding(
            padding: const EdgeInsets.only(left: AppSpace.sm),
            child: GestureDetector(
              onTap: () => onChanged(score),
              child: Container(
                width: 34,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: value == score ? p.primarySoft : p.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: value == score ? p.primary : Colors.transparent,
                    width: 1.2,
                  ),
                ),
                child: Text(
                  '$score',
                  style: context.tt.labelMedium?.copyWith(
                    color: value == score ? p.primary : p.inkSecondary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
