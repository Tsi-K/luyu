import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../audio/audio_port.dart';
import '../../audio/audio_scope.dart';
import '../../audio/asr/clip_recognizer.dart';
import '../../audio/recognizer_port.dart';
import '../../audio/scoring/oral_scorer.dart';
import '../../core/app_scope.dart';

import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../content/learning_relations.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/asr_status_line.dart';
import '../../design/widgets/playing_bars.dart';
import '../practice/widgets/script_link_card.dart';

/// 口语题详情：先看清「要说什么」，再决定怎么练。
///
/// 练习会真实录音、回放，并给出本机声学参考分；不冒充教师评分。
class OralTaskPage extends StatelessWidget {
  const OralTaskPage({super.key, required this.task});

  final OralTask task;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final ContentBundle bundle = ContentScope.of(context).bundle;
    final GuideScript? script = task.type == 'guidePractice'
        ? LearningRelations.scriptForGuidePractice(bundle, task)
        : null;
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
                            '${OralScorer.expectedSeconds(task)}${context.t('oral.second')}',
                        tone: AppTagTone.sand,
                        dense: true,
                      ),
                      if (task.level.isNotEmpty)
                        AppTag(label: task.level, dense: true),
                    ],
                  ),
                  if (script != null) ...<Widget>[
                    const SizedBox(height: AppSpace.lg),
                    ScriptLinkCard(script: script),
                  ],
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

/// 一轮口语练习的四个阶段：准备 → 录音计时 → 参考分与回放 → 看示范。
///
/// 录音走 [AudioScope] 注入的 RecorderPort，WAV 只在本机做声学分析，不上传。
enum _Stage { ready, running, review, done }

class _PracticePanel extends StatefulWidget {
  const _PracticePanel({required this.task});

  final OralTask task;

  @override
  State<_PracticePanel> createState() => _PracticePanelState();
}

class _PracticePanelState extends State<_PracticePanel> {
  _Stage _stage = _Stage.ready;
  Timer? _ticker;
  int _elapsed = 0;
  RecorderPort? _recorder;
  RecognizerPort? _recognizer;
  StreamSubscription<RecorderState>? _sub;
  String _transcript = '';
  bool _asrStarted = false;
  bool _asrFailed = false;
  bool _asrDisabled = false;
  RecordingClip? _clip;
  OralScore? _score;
  bool _analyzing = false;
  bool _denied = false;
  bool _starting = false;

  /// 本次录音是否由本面板发起：离开页面 / 切路由时兜底关闭麦克风与识别。
  bool _ownsRecording = false;

  /// start/stop 的会话令牌：等待权限或启动识别期间被停止后，
  /// 旧流程返回时不能再把识别留在后台。
  int _session = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_recorder != null) {
      return;
    }
    final AudioScope scope = AudioScope.of(context);
    _recorder = scope.recorder;
    _recognizer = scope.recognizer;
    _sub = _recorder!.state.listen((RecorderState state) {
      if (!mounted) {
        return;
      }
      if (state == RecorderState.denied || state == RecorderState.error) {
        _ownsRecording = false;
        setState(() {
          _denied = true;
          _starting = false;
        });
        return;
      }
      if (state != RecorderState.requestingPermission &&
          state != RecorderState.recording) {
        _ownsRecording = false;
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _session++;
    _starting = false;
    _ticker?.cancel();
    _sub?.cancel();
    unawaited(_recognizer?.cancel());
    final RecorderPort? recorder = _recorder;
    if (recorder != null) {
      unawaited(recorder.stopPlayback());
      if (_ownsRecording ||
          recorder.current == RecorderState.recording ||
          recorder.current == RecorderState.requestingPermission) {
        _ownsRecording = false;
        unawaited(recorder.stop());
      }
    }
    _ownsRecording = false;
    super.dispose();
  }

  Future<void> _startAsr(int session) async {
    final RecognizerPort? recognizer = _recognizer;
    _transcript = '';
    _asrStarted = false;
    _asrFailed = false;
    _asrDisabled = false;
    if (!context.settings.recognitionEnabled) {
      _asrDisabled = true;
      return;
    }
    if (recognizer == null || !recognizer.supported) {
      _asrFailed = true;
      return;
    }
    if (recognizer is ClipRecognizer) {
      // 端侧离线识别不抢麦克风：录音期间后台预加载模型，结束后再转写 WAV。
      unawaited(recognizer.prepare());
      return;
    }
    try {
      final bool ok = await recognizer.start(
        onText: (String text, bool isFinal) {
          if (mounted && session == _session) {
            setState(() => _transcript = text);
          }
        },
      );
      if (!mounted) {
        unawaited(recognizer.cancel());
        return;
      }
      if (session != _session) {
        // 识别启动途中用户已经点了「说完了」：别让后台识别留着。
        unawaited(recognizer.cancel());
        return;
      }
      _asrStarted = ok;
      if (!ok) {
        _asrFailed = true;
      }
      setState(() {});
    } on Object {
      if (mounted && session == _session) {
        setState(() => _asrFailed = true);
      }
    }
  }

  Future<void> _start() async {
    if (_starting) {
      return;
    }
    final int session = ++_session;
    _starting = true;
    _ticker?.cancel();
    _ticker = null;
    final RecorderPort? recorder = _recorder;
    if (recorder != null && recorder.current == RecorderState.playing) {
      await recorder.stopPlayback();
    }
    if (!mounted) {
      _starting = false;
      return;
    }
    if (session != _session) {
      return;
    }
    setState(() {
      _stage = _Stage.running;
      _elapsed = 0;
      _clip = null;
      _score = null;
      _analyzing = false;
      _denied = false;
      _transcript = '';
      _asrStarted = false;
      _asrFailed = false;
      _asrDisabled = false;
    });
    if (recorder != null) {
      _ownsRecording = true;
      try {
        await recorder.start();
      } on Object {
        _ownsRecording = false;
        _starting = false;
        if (mounted) {
          setState(() => _denied = true);
        }
        return;
      }
      if (!mounted) {
        _starting = false;
        if (_ownsRecording) {
          _ownsRecording = false;
          unawaited(recorder.stop());
        }
        return;
      }
      if (session != _session) {
        // _stop() 已经停过录音器，这里不再启动识别。
        return;
      }
      if (recorder.current != RecorderState.recording) {
        _ownsRecording = false;
        _starting = false;
        final bool denied = recorder.current == RecorderState.denied ||
            recorder.current == RecorderState.error ||
            recorder.current == RecorderState.requestingPermission;
        setState(() => _denied = denied);
        return;
      }
    }
    if (session != _session) {
      return;
    }
    _starting = false;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (Timer _) {
      if (mounted) {
        setState(() => _elapsed += 1);
      }
    });
    setState(() {});
    unawaited(_startAsr(session));
  }

  Future<void> _stop() async {
    final int session = ++_session;
    _starting = false;
    _ticker?.cancel();
    _ticker = null;
    final RecorderPort? recorder = _recorder;
    final LearningController learning = context.learning;
    final int seconds = _elapsed;
    RecordingClip? clip;
    final bool owned = _ownsRecording ||
        (recorder != null &&
            (recorder.current == RecorderState.recording ||
                recorder.current == RecorderState.requestingPermission));
    if (recorder != null && owned) {
      try {
        clip = await recorder.stop();
      } on Object {
        clip = null;
      }
    }
    _ownsRecording = false;
    if (!mounted) {
      return;
    }
    String? finalText;
    final RecognizerPort? recognizer = _recognizer;
    final ClipRecognizer? clipAsr = recognizer is ClipRecognizer ? recognizer : null;
    if (clipAsr == null) {
      try {
        finalText = await recognizer?.stop();
      } on Object {
        finalText = null;
      }
    }
    _asrStarted = false;
    if (!mounted) {
      return;
    }
    if (clipAsr != null) {
      _transcript = '';
    } else if (finalText != null && finalText.trim().isNotEmpty) {
      _transcript = finalText.trim();
    }
    if (clip != null) {
      learning.addRecordedSeconds(
        seconds > 0 ? seconds : clip.duration.inSeconds,
      );
    }
    setState(() {
      _stage = _Stage.review;
      _clip = clip;
      _score = null;
      _analyzing = clip != null && clip.bytes.isNotEmpty;
    });
    if (clipAsr != null && clip != null && context.settings.recognitionEnabled) {
      // 先把界面切到「回看」态显示「正在离线转写…」，再异步转写并回填文字。
      unawaited(_transcribeClip(clipAsr, clip, session));
    }
    if (clip == null) {
      return;
    }
    if (clip.bytes.isEmpty) {
      return;
    }
    final OralScore? score = await Future<OralScore?>(() {
      try {
        return OralScorer.score(
          wavBytes: Uint8List.fromList(clip!.bytes),
          targetSec: OralScorer.expectedSeconds(widget.task),
        );
      } on Object {
        return null;
      }
    });
    if (!mounted) {
      return;
    }
    setState(() {
      _score = score;
      _analyzing = false;
    });
    if (score != null) {
      learning
        ..recordFollowScore(widget.task.id, score.overall)
        ..markPractised(
          widget.task.id,
          selfScore: score.outOf(widget.task.rubric.maxScore),
        );
    }
  }

  /// 把录好的 WAV 交给端侧离线模型：部分结果与终稿都回填到当前面板。
  Future<void> _transcribeClip(
    ClipRecognizer recognizer,
    RecordingClip clip,
    int session,
  ) async {
    String? text;
    try {
      text = await recognizer.transcribeClip(
        clip,
        onText: (String value, bool isFinal) {
          if (!mounted || session != _session) {
            return;
          }
          setState(() => _transcript = value.trim());
        },
      );
    } on Object {
      text = null;
    }
    if (!mounted || session != _session) {
      return;
    }
    setState(() {
      if (text != null && text.trim().isNotEmpty) {
        _transcript = text.trim();
      }
    });
  }

  Future<void> _recordAgain() async {
    final RecorderPort? recorder = _recorder;
    if (recorder != null && recorder.current == RecorderState.playing) {
      await recorder.stopPlayback();
    }
    await _start();
  }

  Future<void> _togglePlayback() async {
    final RecorderPort? recorder = _recorder;
    final RecordingClip? clip = _clip;
    if (recorder == null || clip == null) {
      return;
    }
    if (recorder.current == RecorderState.playing) {
      await recorder.stopPlayback();
    } else {
      await recorder.play(clip);
    }
  }

  void _finish() {
    if (_score == null) {
      return;
    }
    setState(() => _stage = _Stage.done);
  }

  void _reset() {
    _session++;
    _starting = false;
    _ownsRecording = false;
    _ticker?.cancel();
    _ticker = null;
    unawaited(_recognizer?.cancel());
    final RecorderPort? recorder = _recorder;
    if (recorder != null && recorder.current == RecorderState.playing) {
      unawaited(recorder.stopPlayback());
    }
    setState(() {
      _stage = _Stage.ready;
      _elapsed = 0;
      _clip = null;
      _score = null;
      _analyzing = false;
      _denied = false;
      _transcript = '';
      _asrStarted = false;
      _asrFailed = false;
    });
  }

  Widget _transcriptCard(BuildContext context) {
    final AppPalette p = context.palette;
    if (_transcript.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    return AppCard(
      tone: AppCardTone.muted,
      padding: const EdgeInsets.all(AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            context.t('practice.asrTitle'),
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            _transcript.trim(),
            style: context.tt.bodyMedium?.copyWith(height: 1.5),
          ),
        ],
      ),
    );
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
          const SizedBox(height: AppSpace.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.mic_none_rounded, size: 16, color: p.inkMuted),
              const SizedBox(width: AppSpace.xs),
              Expanded(
                child: Text(
                  context.t('oral.auto.recordHint'),
                  style: context.tt.labelSmall?.copyWith(
                    color: p.inkMuted,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          AppButton(
            label: context.t('oral.practiceStart'),
            icon: Icons.graphic_eq_rounded,
            expand: true,
            onPressed: _starting ? null : _start,
          ),
        ],
      ),
    );
  }

  Widget _running(BuildContext context) {
    final AppPalette p = context.palette;
    final int target = OralScorer.expectedSeconds(widget.task);
    final double progress =
        target <= 0 ? 0 : (_elapsed / target).clamp(0.0, 1.0);
    final bool recording = _recorder?.current == RecorderState.recording;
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
          const SizedBox(height: AppSpace.md),
          if (_denied)
            Text(
              context.t('follow.unsupported'),
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            )
          else
            Row(
              children: <Widget>[
                if (recording) ...<Widget>[
                  PlayingBars(size: 16, color: p.clay),
                  const SizedBox(width: AppSpace.sm),
                ],
                Text(
                  context.t('oral.auto.recording'),
                  style: context.tt.labelSmall?.copyWith(
                    color: recording ? p.clay : p.inkMuted,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          if (_recognizer is ClipRecognizer && !_denied) ...<Widget>[
            const SizedBox(height: AppSpace.sm),
            if (_asrDisabled)
              Text(
                context.t('practice.asrDisabled'),
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
              )
            else
              AsrStatusLine(
                recognizer: _recognizer as ClipRecognizer,
                center: true,
              ),
          ],
          if (_transcript.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpace.md),
            _transcriptCard(context),
          ] else if (_asrStarted && !_denied) ...<Widget>[
            const SizedBox(height: AppSpace.md),
            Text(
              context.t('practice.recognizing'),
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            ),
          ] else if ((_asrFailed || _asrDisabled) && !_denied) ...<Widget>[
            const SizedBox(height: AppSpace.md),
            Text(
              context.t(
                _asrDisabled ? 'practice.asrDisabled' : 'practice.asrOff',
              ),
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            ),
          ],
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
    final bool playing = _recorder?.current == RecorderState.playing;
    final bool hasClip = _clip != null && _clip!.bytes.isNotEmpty;
    final OralScore? score = _score;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (_analyzing)
          Row(
            children: <Widget>[
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 1.8,
                  color: p.primary,
                ),
              ),
              const SizedBox(width: AppSpace.sm),
              Text(
                context.t('oral.auto.analyzing'),
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
              ),
            ],
          )
        else if (score != null)
          _AutoScorePanel(score: score)
        else
          AppCard(
            tone: AppCardTone.muted,
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Text(
              context.t('oral.auto.unavailable'),
              style: context.tt.bodySmall?.copyWith(
                color: p.inkSecondary,
                height: 1.6,
              ),
            ),
          ),
        if (_recognizer is ClipRecognizer && _clip != null) ...<Widget>[
          const SizedBox(height: AppSpace.md),
          if (!context.settings.recognitionEnabled)
            Text(
              context.t('practice.asrDisabled'),
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            )
          else
            AsrStatusLine(recognizer: _recognizer as ClipRecognizer),
        ],
        if (_transcript.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpace.md),
          _transcriptCard(context),
        ],
        const SizedBox(height: AppSpace.md),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            if (hasClip)
              OutlinedButton.icon(
                onPressed: _togglePlayback,
                icon: playing
                    ? const PlayingBars(size: 14)
                    : const Icon(Icons.play_arrow_rounded, size: 18),
                label: Text(
                  playing
                      ? context.t('oral.auto.stopMine')
                      : context.t('oral.auto.playMine'),
                ),
              ),
            TextButton.icon(
              onPressed: _recordAgain,
              icon: const Icon(Icons.mic_none_rounded, size: 18),
              label: Text(context.t('oral.auto.retry')),
            ),
          ],
        ),
        if (score != null) ...<Widget>[
          const SizedBox(height: AppSpace.lg),
          AppButton(
            label: context.t('oral.auto.finish'),
            expand: true,
            onPressed: _finish,
          ),
        ],
      ],
    );
  }

  Widget _done(BuildContext context) {
    final AppPalette p = context.palette;
    final Rubric rubric = widget.task.rubric;
    final OralScore? score = _score;
    final int total = score?.outOf(rubric.maxScore) ?? 0;
    final bool passed = total >= rubric.passScore;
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
                    '$total',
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
        if (score != null) ...<Widget>[
          const SizedBox(height: AppSpace.lg),
          _AutoScorePanel(score: score),
        ],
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

/// 本机口语参考分面板：总分 + 三维条 + 一句可执行的提示 + 免责说明。
class _AutoScorePanel extends StatelessWidget {
  const _AutoScorePanel({required this.score});

  final OralScore score;

  Color _levelColor(AppPalette p, int value) {
    if (value >= 80) {
      return p.primary;
    }
    if (value >= 60) {
      return p.warning;
    }
    return p.accent;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                '${score.overall}',
                style: context.tt.displaySmall?.copyWith(
                  color: _levelColor(p, score.overall),
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '/ 100 · ${context.t('oral.auto.title')}',
                  style: context.tt.labelMedium?.copyWith(color: p.inkMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          _AutoDimBar(
            label: context.t('oral.auto.duration'),
            value: score.duration,
            color: _levelColor(p, score.duration),
          ),
          _AutoDimBar(
            label: context.t('oral.auto.fluency'),
            value: score.fluency,
            color: _levelColor(p, score.fluency),
          ),
          _AutoDimBar(
            label: context.t('oral.auto.steadiness'),
            value: score.steadiness,
            color: _levelColor(p, score.steadiness),
          ),
          const SizedBox(height: AppSpace.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.lightbulb_outline_rounded, size: 16, color: p.accent),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  context.t(score.hintKey),
                  style: context.tt.bodySmall?.copyWith(height: 1.55),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            context.t('oral.auto.disclaimer'),
            style: context.tt.labelSmall?.copyWith(
              color: p.inkMuted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _AutoDimBar extends StatelessWidget {
  const _AutoDimBar({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 64,
            child: Text(
              label,
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: (value / 100).clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: p.surfaceMuted,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          SizedBox(
            width: 34,
            child: Text(
              '$value',
              textAlign: TextAlign.right,
              style: context.tt.labelSmall?.copyWith(
                color: p.inkSecondary,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
