import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../audio/audio_port.dart';
import '../../audio/audio_scope.dart';
import '../../audio/scoring/oral_scorer.dart';
import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/speech_playback_toggle.dart';
import 'widgets/answer_reveal.dart';
import 'widgets/practice_recorder.dart';
import 'widgets/rubric_panel.dart';

/// 随机问答：抽到一道游客提问，想好答法后计时口述，自评并看示范。
class RandomQaPage extends StatefulWidget {
  const RandomQaPage({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<RandomQaPage> createState() => _RandomQaPageState();
}

class _RandomQaPageState extends State<RandomQaPage> {
  List<OralTask>? _questions;
  int _index = 0;
  int _round = 0;
  final Map<String, int> _scores = <String, int>{};
  OralScore? _autoScore;
  final math.Random _random = math.Random();
  SpeechPlayer? _speech;

  List<OralTask> get _list => _questions ?? const <OralTask>[];

  OralTask get _task => _list[_index];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_questions != null) {
      return;
    }
    _questions = ContentScope.of(context).bundle.oral.byType('randomQa');
    _index = _questions!.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, _questions!.length - 1);
  }

  @override
  void dispose() {
    _speech?.stop();
    super.dispose();
  }

  int get _totalScore =>
      _scores.values.fold<int>(0, (int sum, int score) => sum + score);

  void _next({bool shuffle = false}) {
    if (_list.isEmpty) {
      return;
    }
    _speech?.stop();
    context.learning.markPractised(
      _task.id,
      selfScore: _totalScore > 0
          ? _totalScore
          : _autoScore?.outOf(_task.rubric.maxScore),
    );
    setState(() {
      if (_list.length > 1) {
        _index = shuffle
            ? (_index + 1 + _random.nextInt(_list.length - 1)) % _list.length
            : (_index + 1) % _list.length;
      }
      _round += 1;
      _scores.clear();
      _autoScore = null;
    });
  }

  /// 先播预制示范音，没有音频时退回系统 TTS；暂停 / 继续由按钮状态机处理。
  Future<void> _startPrompt() async {
    final SpeechPlayer speaker = context.speech;
    _speech = speaker;
    if (context.recorder.current == RecorderState.playing) {
      await context.recorder.stopPlayback();
    }
    final String prompt = _task.prompt.zh;
    final String? asset =
        ContentScope.of(context).bundle.media.audioFor('${_task.id}.q');
    if (asset != null) {
      try {
        if (await speaker.playAsset(asset)) {
          return;
        }
      } on Object {}
    }
    if (speaker.supportsTts) {
      try {
        await speaker.speak(prompt, rate: 0.9);
      } on Object {}
    }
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
              AppTopBar(title: context.t('practice.randomQa'), back: true),
              Expanded(
                child: Center(
                  child: Text(
                    context.localized(
                      '内容包里还没有随机问答题',
                      'No random Q&A prompts are available in the content pack yet.',
                      'Belum ada soalan rawak dalam pek kandungan.',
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
    final bool practised = context.learning.isPractised(task.id);

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('practice.randomQa'),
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
                                '游客提问',
                                'Visitor asks',
                                'Tetamu bertanya',
                              ),
                              tone: AppTagTone.primary,
                              dense: true,
                            ),
                            const SizedBox(width: AppSpace.sm),
                            AppTag(label: task.level, dense: true),
                            const Spacer(),
                            SpeechPlaybackToggle(
                              key: ValueKey<String>(
                                  'randomQa.listen.${task.id}'),
                              player: context.speech,
                              onStart: _startPrompt,
                              builder: (
                                BuildContext context,
                                SpeechPlaybackVisual visual,
                                VoidCallback toggle,
                              ) {
                                return IconButton(
                                  key:
                                      const ValueKey<String>('randomQa.listen'),
                                  tooltip: speechPlaybackLabel(
                                    context,
                                    visual,
                                    idleLabel: context.t('detail.listen'),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  icon: SpeechPlaybackStateIcon(
                                    visual: visual,
                                    size: 18,
                                    color: p.primary,
                                  ),
                                  onPressed: toggle,
                                );
                              },
                            ),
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
                          style: context.tt.headlineSmall?.copyWith(
                            height: 1.5,
                          ),
                        ),
                        if (task.prompt.pinyin.trim().isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpace.sm),
                          Text(
                            task.prompt.pinyin,
                            style: context.tt.labelSmall?.copyWith(
                              color: p.inkMuted,
                              height: 1.6,
                            ),
                          ),
                        ],
                        if (task.prompt.en.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpace.xs),
                          Text(
                            task.prompt.en,
                            style: context.tt.bodySmall?.copyWith(
                              color: p.inkSecondary,
                              height: 1.5,
                            ),
                          ),
                        ],
                        if (task.mustInclude.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpace.lg),
                          Text(
                            context.t('practice.mustInclude'),
                            style: context.tt.labelSmall?.copyWith(
                              color: p.inkMuted,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: AppSpace.xs),
                          Wrap(
                            spacing: AppSpace.sm,
                            runSpacing: AppSpace.sm,
                            children: <Widget>[
                              for (final String word in task.mustInclude)
                                AppTag(label: word, dense: true),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  PracticeRecorder(
                    key: ValueKey<String>('qa-${task.id}-$_round'),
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
                  const SizedBox(height: AppSpace.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: () => _next(shuffle: true),
                      icon: const Icon(Icons.shuffle_rounded, size: 18),
                      label: Text(context.t('practice.shuffle')),
                    ),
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
                  const SizedBox(height: AppSpace.lg),
                  Text(
                    context.t('practice.recordedNote'),
                    style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  FilledButton(
                    onPressed: () => _next(),
                    child: Text(context.t('practice.next')),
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
