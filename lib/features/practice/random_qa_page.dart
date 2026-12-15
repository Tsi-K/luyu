import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../audio/audio_scope.dart';
import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/timer_ring.dart';
import '../../design/widgets/playing_bars.dart';
import '../follow_read/follow_read_bar.dart';
import 'widgets/answer_reveal.dart';
import 'widgets/rubric_panel.dart';

/// 随机问答：18 道「游客随口一问」的限时作答练习。
///
/// 流程刻意做短：看问题 → 计时说 → 看示例（可选）→ 自评 → 下一题。
/// 所有状态都在一屏内，避免练习时来回翻页。
class RandomQaPage extends StatefulWidget {
  const RandomQaPage({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<RandomQaPage> createState() => _RandomQaPageState();
}

class _RandomQaPageState extends State<RandomQaPage> {
  List<OralTask>? _questions;
  int _index = 0;
  Timer? _ticker;
  int _elapsed = 0;
  bool _running = false;
  bool _finished = false;
  final Map<String, int> _scores = <String, int>{};
  final math.Random _random = math.Random();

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
    _ticker?.cancel();
    super.dispose();
  }

  void _start() {
    if (_running) {
      return;
    }
    setState(() {
      _elapsed = 0;
      _finished = false;
      _running = true;
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _elapsed += 1);
      }
    });
  }

  void _finish() {
    if (!_running) {
      return;
    }
    _ticker?.cancel();
    final int seconds = _elapsed;
    setState(() {
      _running = false;
      _finished = true;
    });
    if (seconds > 0) {
      context.learning.addRecordedSeconds(seconds);
    }
  }

  int get _totalScore =>
      _scores.values.fold<int>(0, (int sum, int score) => sum + score);

  void _next({bool shuffle = false}) {
    if (_list.isEmpty) {
      return;
    }
    context.learning.markPractised(
      _task.id,
      selfScore: _totalScore > 0 ? _totalScore : null,
    );
    _ticker?.cancel();
    setState(() {
      if (_list.length > 1) {
        _index = shuffle
            ? (_index + 1 + _random.nextInt(_list.length - 1)) % _list.length
            : (_index + 1) % _list.length;
      }
      _elapsed = 0;
      _running = false;
      _finished = false;
      _scores.clear();
    });
  }

  /// 先播预制示范音，没有音频时退回系统 TTS。
  Future<void> _play() async {
    final String? asset =
        ContentScope.of(context).bundle.media.audioFor('${_task.id}.q');
    if (asset != null && await context.speech.playAsset(asset)) {
      return;
    }
    if (context.speech.supportsTts) {
      await context.speech.speak(_task.prompt.zh, rate: 0.9);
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
                    '内容包里还没有随机问答题',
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
                            const AppTag(
                              label: '游客提问',
                              tone: AppTagTone.primary,
                              dense: true,
                            ),
                            const SizedBox(width: AppSpace.sm),
                            AppTag(label: task.level, dense: true),
                            const Spacer(),
                            ValueListenableBuilder<bool>(
                              valueListenable: context.speech.playing,
                              builder: (BuildContext context, bool speaking,
                                  Widget? _) {
                                return IconButton(
                                  tooltip: context.t('detail.listen'),
                                  visualDensity: VisualDensity.compact,
                                  icon: speaking
                                      ? const PlayingBars(size: 14)
                                      : Icon(Icons.volume_up_rounded,
                                          size: 18, color: p.primary),
                                  onPressed: _play,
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
                  Center(
                    child: TimerRing(
                      elapsed: Duration(seconds: _elapsed),
                      target: Duration(seconds: task.targetSec),
                      running: _running,
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _running ? _finish : _start,
                          icon: Icon(
                            _running
                                ? Icons.stop_circle_outlined
                                : Icons.mic_none_rounded,
                            size: 18,
                          ),
                          label: Text(
                            _running
                                ? context.t('practice.finish')
                                : context.t('practice.start'),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.sm),
                      OutlinedButton.icon(
                        onPressed: () => _next(shuffle: true),
                        icon: const Icon(Icons.shuffle_rounded, size: 18),
                        label: Text(context.t('practice.shuffle')),
                      ),
                    ],
                  ),
                  if (_finished) ...<Widget>[
                    const SizedBox(height: AppSpace.sm),
                    Center(
                      child: Text(
                        context.tn('practice.elapsed', <String, String>{
                          'n': '$_elapsed',
                        }),
                        style: context.tt.labelSmall?.copyWith(
                          color: p.inkMuted,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpace.xl),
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
                  FollowReadBar(
                    target: task.prompt.zh,
                    sample: task.displayAnswer,
                    dense: true,
                  ),
                  const SizedBox(height: AppSpace.xs),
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
