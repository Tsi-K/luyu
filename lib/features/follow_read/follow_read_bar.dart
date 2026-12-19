import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../audio/audio_port.dart';
import '../../audio/audio_scope.dart';
import '../../audio/asr/asr_status.dart';
import '../../audio/asr/clip_recognizer.dart';
import '../../audio/recognizer_port.dart';
import '../../audio/scoring/follow_score.dart';
import '../../audio/scoring/follow_scorer.dart';
import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../content/content_repository.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/asr_status_line.dart';
import '../../design/widgets/asr_model_reminder.dart';
import '../../design/widgets/playing_bars.dart';
import '../../design/widgets/app_card.dart';
import '../../design/widgets/speech_playback_toggle.dart';
import 'widgets/follow_result_card.dart';

export 'widgets/follow_result_card.dart' show FollowResultCard;

/// ============================================================================
/// 跟读条：示范音 → 录音 → 回放 → 自评
/// ============================================================================
/// 设计上坚持三件事：
///   1. 没有麦克风也不阻塞学习 —— 只保留示范音，说明为什么不能录；
///   2. 状态全部可读：等待 / 录音中 / 已录 / 回放中，绝不出现「点了没反应」；
///   3. 自评只做一次轻量选择（很流利 / 一般 / 再来一次），不弹窗、不打断。
///
/// 录音能力来自 [AudioScope]：Web 走浏览器 MediaRecorder，其他平台目前是
/// Fake。页面不关心实现，只依赖 RecorderPort。
/// ============================================================================
class FollowReadBar extends StatefulWidget {
  const FollowReadBar({
    super.key,
    required this.target,
    this.sample,
    this.dense = false,
    this.onRated,
    this.mediaId,
    this.showTarget = true,
    this.showDemo = true,
  });

  /// 示范音要读的句子；默认取 [sample]，没有就用 [target]。
  final String target;
  final String? sample;

  /// 紧凑模式（列表里用）：去掉外层的标题行。
  final bool dense;

  /// 自评回调：2 = 很流利，1 = 一般，0 = 再来一次。
  final ValueChanged<int>? onRated;

  /// 示范音的 media id；不传时按句子文本去内容包里反查。
  final String? mediaId;

  /// 是否在跟读条里显示目标句子。放在生词卡 / 句子详情里时，题面已经显示过，
  /// 传 false 避免上下重复。
  final bool showTarget;

  /// 是否在跟读条里放「示范音」按钮。详情页的上方已经有「听一遍」，
  /// 传 false 避免同一页出现两个播放同一个音频的入口。
  final bool showDemo;

  @override
  State<FollowReadBar> createState() => _FollowReadBarState();
}

class _FollowReadBarState extends State<FollowReadBar>
    with AutomaticKeepAliveClientMixin<FollowReadBar> {
  RecorderPort? _recorder;
  SpeechPlayer? _speech;
  RecognizerPort? _recognizer;
  StreamSubscription<RecorderState>? _sub;
  RecordingClip? _clip;
  int? _grade;
  FollowScore? _score;
  bool _scoring = false;
  bool _scoringFailed = false;
  bool _denied = false;
  Timer? _ticker;
  int _seconds = 0;

  /// 这次录音是否由本组件发起且还没结束：dispose / 取消时要由发起方兜底
  /// 停掉录音器，否则离开页面后麦克风会一直开着。
  bool _ownsRecording = false;
  bool _busy = false;

  // --- 语音识别（显示「你说的话」，只作参考） --------------------------------
  String _transcript = '';
  int _session = 0;
  bool _asrAttempted = false;
  bool _asrStarted = false;
  bool _asrListening = false;
  bool _asrFailed = false;
  bool _asrDisabled = false;

  /// 录音、识别或结果仍在进行时，滚动列表即使把跟读条滚出缓存区也要保留
  /// 这份 State；否则 ListView 会 dispose 组件并顺带停掉麦克风 / 清空识别文字。
  @override
  bool get wantKeepAlive =>
      _ownsRecording ||
      _startingSession ||
      _busy ||
      _asrAttempted ||
      _asrStarted ||
      _asrListening ||
      _scoring ||
      _seconds > 0 ||
      _clip != null ||
      _transcript.isNotEmpty;

  bool _startingSession = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_recorder != null) {
      return;
    }
    final AudioScope scope = AudioScope.of(context);
    _recorder = scope.recorder;
    _speech = scope.player;
    _recognizer = scope.recognizer;
    _sub = _recorder!.state.listen((RecorderState state) {
      if (!mounted) {
        return;
      }
      if (state == RecorderState.denied || state == RecorderState.error) {
        _session += 1;
        _ownsRecording = false;
        _busy = false;
        _asrStarted = false;
        _asrListening = false;
        unawaited(_recognizer?.cancel());
        _stopTicker();
        setState(() => _denied = true);
        return;
      }
      if (state == RecorderState.recording) {
        _startTicker();
        _busy = false;
      } else {
        _stopTicker();
        if (state != RecorderState.requestingPermission) {
          // 录音被本组件、路由切换或生命周期停掉后都清掉归属标记。
          _ownsRecording = false;
        }
        if (state == RecorderState.recorded || state == RecorderState.idle) {
          _asrStarted = false;
          _asrListening = false;
        }
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _session += 1;
    _sub?.cancel();
    _stopTicker();
    unawaited(_recorder?.stopPlayback());
    unawaited(_speech?.stop());
    unawaited(_recognizer?.cancel());
    if (_ownsRecording) {
      _ownsRecording = false;
      // 离开页面/切换卡片时务必把麦克风收掉，不能只停回放。
      unawaited(_recorder?.stop());
    }
    _busy = false;
    super.dispose();
  }

  void _startTicker() {
    _seconds = 0;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _seconds += 1);
      }
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  String get _demoText {
    final String text = widget.sample?.trim() ?? '';
    return text.isEmpty ? widget.target : text;
  }

  Future<void> _toggleRecording() async {
    final RecorderPort recorder = _recorder!;
    if (recorder.current == RecorderState.recording) {
      _ownsRecording = false;
      _busy = false;
      final int session = _session;
      final RecordingClip? clip = await recorder.stop();
      String? finalText;
      final RecognizerPort? recognizer = _recognizer;
      final ClipRecognizer? clipAsr =
          recognizer is ClipRecognizer ? recognizer : null;
      if (clipAsr == null &&
          session == _session &&
          recognizer != null &&
          (recognizer.listening || _asrStarted)) {
        try {
          finalText = await recognizer.stop();
        } on Object {
          finalText = null;
        }
      }
      if (!mounted) {
        return;
      }
      if (clip != null) {
        context.learning.recordFollowRead(seconds: _seconds);
      }
      final bool recognitionEnabled = context.settings.recognitionEnabled;
      setState(() {
        _clip = clip;
        _grade = null;
        _score = null;
        _scoringFailed = false;
        _scoring = clip != null && clip.bytes.isNotEmpty;
        _asrStarted = false;
        _asrListening = false;
        if (clipAsr == null &&
            finalText != null &&
            finalText.trim().isNotEmpty) {
          _transcript = finalText.trim();
        }
      });
      if (clip != null) {
        // 先等端侧 ASR 终稿（或旧识别器结果），再把文字交给评分器；
        // 无模型 / 失败 / 识别关闭时传 null：本次不出分，只展示事实与建议，
        // 录音、回放与自评入口始终保留。
        unawaited(_finishAttempt(
          clip: clip,
          clipAsr: clipAsr,
          session: session,
          finalText: finalText,
          recognitionEnabled: recognitionEnabled,
        ));
      }
      return;
    }
    if (recorder.current == RecorderState.playing) {
      await recorder.stopPlayback();
      return;
    }
    // 等权限/启动的这段时间里重复点击不并发第二次 start。
    if (_busy || recorder.current == RecorderState.requestingPermission) {
      return;
    }
    _busy = true;
    _ownsRecording = true;
    _startingSession = true;
    final int session = ++_session;
    try {
      // 开始录音前先停掉所有示范音（包括暂停中的会话），避免麦克风与
      // 朗读同时工作、也避免示范音盖住学员自己的发音。
      try {
        await _speech?.stop();
      } on Object {}
      if (!mounted || session != _session) {
        _ownsRecording = false;
        _startingSession = false;
        _busy = false;
        return;
      }
      await recorder.start();
    } on Object {
      _ownsRecording = false;
      _startingSession = false;
      _busy = false;
      if (mounted) {
        setState(() => _denied = true);
      }
      return;
    }
    final bool recording = recorder.current == RecorderState.recording;
    _startingSession = false;
    if (!mounted) {
      _busy = false;
      if (_ownsRecording || recording) {
        _ownsRecording = false;
        unawaited(recorder.stop());
      }
      return;
    }
    _busy = false;
    if (!recording) {
      _ownsRecording = false;
      if (recorder.current == RecorderState.denied ||
          recorder.current == RecorderState.error) {
        setState(() => _denied = true);
      } else {
        setState(() {});
      }
      return;
    }
    setState(() {
      _clip = null;
      _grade = null;
      _score = null;
      _scoringFailed = false;
      _scoring = false;
      _transcript = '';
      _asrAttempted = false;
      _asrStarted = false;
      _asrListening = false;
      _asrFailed = false;
      _asrDisabled = false;
    });
    unawaited(_startAsr(session));
  }

  /// 在录音开始后并行启动语音识别。识别失败、被关闭或设备不支持都不
  /// 影响录音 / 回放 / 自评，只把原因写进识别面板里。
  Future<void> _startAsr(int session) async {
    if (!mounted || session != _session) {
      return;
    }
    final RecognizerPort? recognizer = _recognizer;
    setState(() {
      _asrAttempted = true;
      _asrFailed = false;
      _asrDisabled = false;
      _asrListening = false;
    });
    if (recognizer == null) {
      setState(() => _asrFailed = true);
      return;
    }
    if (!context.settings.recognitionEnabled) {
      setState(() => _asrDisabled = true);
      return;
    }
    if (recognizer is ClipRecognizer) {
      // 端侧离线识别：不抢麦克风，录音期间只预加载模型；转写在录音结束后进行。
      unawaited(recognizer.prepare());
      return;
    }
    if (!recognizer.supported) {
      setState(() => _asrFailed = true);
      return;
    }
    setState(() => _asrListening = true);
    bool started = false;
    try {
      started = await recognizer.start(onText: (String text, bool isFinal) {
        if (!mounted || session != _session) {
          return;
        }
        setState(() {
          _transcript = text.trim();
          _asrStarted = true;
          _asrListening =
              !isFinal && _recorder?.current == RecorderState.recording;
        });
      });
    } on Object {
      started = false;
    }
    if (!mounted || session != _session) {
      if (started) {
        unawaited(recognizer.cancel());
      }
      return;
    }
    if (!started) {
      setState(() {
        _asrFailed = true;
        _asrListening = false;
        _asrStarted = false;
      });
      return;
    }
    if (_recorder?.current != RecorderState.recording) {
      // 识别还没启动完，录音已经停了：收掉麦克风，避免识别常驻。
      unawaited(recognizer.cancel());
      setState(() {
        _asrListening = false;
        _asrStarted = false;
      });
      return;
    }
    if (mounted) {
      setState(() => _asrStarted = true);
    }
  }

  /// 把录好的 WAV 交给端侧模型离线转写：先部分结果、后终稿，都回填到面板。
  /// 返回终稿文字；失败、取消或没有识别到文字时返回 null（不拿部分结果冒充终稿）。
  Future<String?> _transcribeClip(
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
          setState(() {
            _transcript = value.trim();
            _asrAttempted = true;
          });
        },
      );
    } on Object {
      text = null;
    }
    if (!mounted || session != _session) {
      return null;
    }
    final String trimmed = text?.trim() ?? '';
    setState(() {
      _asrAttempted = true;
      _asrListening = false;
      if (trimmed.isNotEmpty) {
        _transcript = trimmed;
      }
    });
    return trimmed.isEmpty ? null : trimmed;
  }

  /// 录音结束后统一收口：等 ASR 终稿 → 合并评分 → 回填结果；全程保留回放。
  Future<void> _finishAttempt({
    required RecordingClip clip,
    required ClipRecognizer? clipAsr,
    required int session,
    required String? finalText,
    required bool recognitionEnabled,
  }) async {
    String? transcript;
    if (recognitionEnabled) {
      if (clipAsr != null) {
        transcript = await _transcribeClip(clipAsr, clip, session);
        if (!mounted || session != _session) {
          return;
        }
      } else {
        final String candidate =
            finalText != null && finalText.trim().isNotEmpty
                ? finalText.trim()
                : _transcript.trim();
        transcript = candidate.isEmpty ? null : candidate;
      }
    }
    if (!mounted || session != _session) {
      return;
    }
    if (clip.bytes.isEmpty) {
      if (_scoring) {
        setState(() => _scoring = false);
      }
      return;
    }
    await _runScore(clip, transcript, session);
  }

  Future<void> _runScore(
    RecordingClip clip,
    String? transcript,
    int session,
  ) async {
    if (!mounted || session != _session) {
      return;
    }
    if (!_scoring) {
      setState(() {
        _scoring = true;
        _scoringFailed = false;
      });
    }
    try {
      final String target = widget.target.trim();
      // v0.8.2：跟读只拿目标文本与 ASR 终稿做拼音对齐 + 节奏分析，
      // 不再加载 MFCC / DTW 参考特征，也不比较任何示范音声学相似度。
      final FollowScore score = FollowScorer.score(
        wavBytes: Uint8List.fromList(clip.bytes),
        targetText: target,
        transcript: transcript,
      );
      if (!mounted || session != _session) {
        return;
      }
      String? mediaId = widget.mediaId;
      if (mediaId == null || mediaId.isEmpty) {
        mediaId = _mediaIdFromContent(target);
      }
      setState(() {
        _score = score;
        _scoring = false;
        _scoringFailed = false;
      });
      final int? overall = score.overall;
      // 未出分不写成绩；只有已出分且能定位到内容 id 时才记录最高参考分。
      if (score.isScored && overall != null && mediaId != null) {
        context.learning.recordFollowScore(mediaId, overall);
      }
    } on Object {
      if (mounted && session == _session) {
        setState(() {
          _scoring = false;
          _scoringFailed = true;
        });
      }
    }
  }

  String? _mediaIdFromContent(String target) {
    final ContentLoadResult? scope = ContentScope.maybeOf(context);
    if (scope == null) {
      return null;
    }
    for (final GuideScript script in scope.bundle.guide.scripts) {
      for (final ContentItem sentence in script.sentences) {
        if (sentence.text.zh.trim() == target) {
          return sentence.id;
        }
      }
    }
    return null;
  }

  void _retryScore() {
    _session += 1;
    unawaited(_recognizer?.cancel());
    setState(() {
      _clip = null;
      _score = null;
      _grade = null;
      _scoringFailed = false;
      _scoring = false;
      _transcript = '';
      _asrAttempted = false;
      _asrStarted = false;
      _asrListening = false;
      _asrFailed = false;
      _asrDisabled = false;
    });
  }

  Future<void> _toggleMine() async {
    final RecordingClip? clip = _clip;
    if (clip == null) {
      return;
    }
    if (_recorder!.current == RecorderState.playing) {
      await _recorder!.stopPlayback();
    } else {
      await _recorder!.play(clip);
    }
  }

  void _rate(int grade) {
    setState(() {
      _grade = grade;
      // 自评后仍保留这次录音与回放入口：自评是记录，不是清空。
    });
    context.learning.recordFollowRead(grade: grade);
    widget.onRated?.call(grade);
  }

  String get _gradeLabel {
    switch (_grade) {
      case 2:
        return context.t('follow.gradeGood');
      case 1:
        return context.t('follow.gradeOk');
      default:
        return context.t('follow.gradeRetry');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final AppPalette p = context.palette;
    final RecorderState state = _recorder?.current ?? RecorderState.idle;
    final bool recording = state == RecorderState.recording;
    final bool playing = state == RecorderState.playing;
    final bool hasClip = _clip != null;
    final bool showDemo = widget.showDemo;
    final ClipRecognizer? clipAsr =
        _recognizer is ClipRecognizer ? _recognizer as ClipRecognizer : null;

    final SpeechPlayer? speech = _speech;
    final Widget demo = speech == null
        ? const SizedBox.shrink()
        : SpeechPlaybackToggle(
            player: speech,
            onStart: _startDemo,
            builder: (
              BuildContext context,
              SpeechPlaybackVisual visual,
              VoidCallback toggle,
            ) {
              return SizedBox(
                key: const ValueKey<String>('follow.demoButton'),
                width: 140,
                child: TextButton.icon(
                  onPressed: toggle,
                  icon: SpeechPlaybackStateIcon(
                    visual: visual,
                    size: 18,
                    idleIcon: Icons.graphic_eq_rounded,
                  ),
                  label: Text(
                    speechPlaybackLabel(
                      context,
                      visual,
                      idleLabel: context.t('follow.demo'),
                    ),
                  ),
                  style: TextButton.styleFrom(foregroundColor: p.primary),
                ),
              );
            },
          );

    final Widget recordButton = FilledButton.icon(
      onPressed: _denied ? null : _toggleRecording,
      icon: Icon(
        recording ? Icons.stop_rounded : Icons.mic_none_rounded,
        size: 18,
      ),
      label: Text(
        recording
            ? context.t('follow.stop')
            : hasClip
                ? context.t('follow.recordAgain')
                : context.t('follow.record'),
      ),
    );

    final Widget playButton = OutlinedButton.icon(
      onPressed: hasClip && !recording ? _toggleMine : null,
      icon: playing
          ? const PlayingBars(size: 14)
          : const Icon(Icons.play_arrow_rounded, size: 18),
      label: Text(
        playing ? context.t('follow.stopMine') : context.t('follow.mine'),
      ),
    );

    final List<Widget> children = <Widget>[
      if (!widget.dense) ...<Widget>[
        const AsrModelReminder(compact: true),
        const SizedBox(height: AppSpace.sm),
      ],
      if (widget.showTarget)
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                widget.target,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.tt.bodySmall?.copyWith(
                  color: p.ink,
                  height: 1.5,
                ),
              ),
            ),
            if (showDemo) ...<Widget>[
              const SizedBox(width: AppSpace.sm),
              demo,
            ],
          ],
        )
      else if (showDemo)
        Align(alignment: Alignment.centerRight, child: demo),
      const SizedBox(height: AppSpace.sm),
      if (_denied)
        Text(
          context.t('follow.unsupported'),
          style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
        )
      else
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            recordButton,
            playButton,
            if (hasClip && !recording)
              Text(
                context.tn('follow.recorded', <String, String>{
                  'n': _clip!.label.replaceAll('s', ''),
                }),
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
              ),
            if (recording)
              Text(
                '${_seconds}s',
                style: context.tt.labelSmall?.copyWith(color: p.warning),
              ),
          ],
        ),
      if (_asrAttempted || _transcript.isNotEmpty) ...<Widget>[
        const SizedBox(height: AppSpace.sm),
        _AsrPanel(
          transcript: _transcript,
          listening: _asrListening,
          failed: _asrFailed,
          disabled: _asrDisabled,
          attempted: _asrAttempted,
          recording: recording,
          hasClip: hasClip,
          clip: clipAsr,
        ),
      ],
      if (_scoring) ...<Widget>[
        const SizedBox(height: AppSpace.sm),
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
              context.t('score.working'),
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            ),
          ],
        ),
      ] else if (hasClip && !recording && _score != null) ...<Widget>[
        const SizedBox(height: AppSpace.sm),
        FollowResultCard(
          score: _score!,
          onRetry: _retryScore,
          duration: _clip?.duration,
        ),
      ] else if (hasClip && !recording) ...<Widget>[
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: <Widget>[
            for (final (int value, String key) in <(int, String)>[
              (2, 'follow.gradeGood'),
              (1, 'follow.gradeOk'),
              (0, 'follow.gradeRetry'),
            ])
              ChoiceChip(
                label: Text(context.t(key)),
                selected: _grade == value,
                onSelected: (_) => _rate(value),
              ),
          ],
        ),
        if (_scoringFailed)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.xs),
            child: Text(
              context.t('score.unavailable'),
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            ),
          ),
      ],
      if (_grade != null) ...<Widget>[
        const SizedBox(height: AppSpace.xs),
        Text(
          context.tn('follow.graded', <String, String>{'g': _gradeLabel}),
          style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
        ),
      ],
    ];

    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );

    if (widget.dense) {
      return body;
    }
    return AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: body,
    );
  }

  Future<void> _startDemo() async {
    final SpeechPlayer? speech = _speech;
    if (speech == null) {
      return;
    }
    // 播示范前只停掉「我的回放」，绝不动这次录音片段与识别文字：
    // 听完示范仍要能回放自己的录音、看到自己的识别结果。
    if (_recorder?.current == RecorderState.playing) {
      await _recorder!.stopPlayback();
    }
    // 优先播放内容包里登记的示范音 mp3（声音比系统 TTS 更自然），
    // 找不到或播放失败再退回系统 TTS。
    final String? mediaId =
        widget.mediaId ?? _mediaIdFromContent(widget.target);
    if (mediaId != null) {
      final String? asset =
          ContentScope.maybeOf(context)?.bundle.media.audioFor(mediaId);
      if (asset != null) {
        try {
          if (await speech.playAsset(asset)) {
            return;
          }
        } catch (_) {
          // 落到 TTS
        }
      }
    }
    if (!speech.supportsTts) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('follow.unsupported'))),
      );
      return;
    }
    try {
      await speech.speak(_demoText, rate: context.settings.speechRate);
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('follow.unsupported'))),
      );
    }
  }
}

/// 识别结果卡：让「说了什么」有一个安静但明确的落点。
///
/// 这里刻意不显示加载动画：识别可能在录音结束后才返回，动画会让界面
/// 一直处于「正在进行」的紧张感里。状态用一句短文字说清楚就够了。
class _AsrPanel extends StatelessWidget {
  const _AsrPanel({
    required this.transcript,
    required this.listening,
    required this.failed,
    required this.disabled,
    required this.attempted,
    required this.recording,
    required this.hasClip,
    this.clip,
  });

  final String transcript;
  final bool listening;
  final bool failed;
  final bool disabled;
  final bool attempted;
  final bool recording;
  final bool hasClip;

  /// 端侧离线识别器：面板改为监听它的状态显示加载 / 转写进度与失败原因。
  final ClipRecognizer? clip;

  String? _message(BuildContext context) {
    if (listening) {
      return context.t('follow.asrListening');
    }
    if (failed) {
      return context.t('follow.asrOff');
    }
    if (disabled) {
      return context.t('follow.asrDisabled');
    }
    if (attempted && hasClip && !recording) {
      return context.t('follow.asrEmpty');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final ClipRecognizer? clipRecognizer = clip;
    if (clipRecognizer != null) {
      return _ClipAsrPanel(
        clip: clipRecognizer,
        transcript: transcript,
        disabled: disabled,
        attempted: attempted,
        recording: recording,
        hasClip: hasClip,
      );
    }
    final AppPalette p = context.palette;
    final String? message =
        transcript.trim().isEmpty ? _message(context) : null;
    if (transcript.trim().isEmpty && message == null) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.md,
        AppSpace.sm + 2,
        AppSpace.md,
        AppSpace.md,
      ),
      decoration: BoxDecoration(
        color: p.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.record_voice_over_outlined,
                size: 15,
                color: p.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.t('follow.asrTitle'),
                  style: context.tt.labelSmall?.copyWith(
                    color: p.inkSecondary,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              if (listening)
                Text(
                  context.t('follow.asrListening'),
                  style: context.tt.labelSmall?.copyWith(color: p.primary),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xs + 2),
          if (transcript.trim().isNotEmpty) ...<Widget>[
            Text(
              transcript,
              style: context.tt.bodyLarge?.copyWith(
                color: p.ink,
                height: 1.55,
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              context.t('follow.asrNote'),
              style: context.tt.labelSmall?.copyWith(
                color: p.inkMuted,
                height: 1.4,
              ),
            ),
          ] else
            Text(
              message!,
              style: context.tt.bodySmall?.copyWith(
                color: p.inkSecondary,
                height: 1.5,
              ),
            ),
        ],
      ),
    );
  }
}

/// 端侧离线识别面板：监听识别器状态，展示加载 / 转写进度、部分结果与失败原因。
class _ClipAsrPanel extends StatelessWidget {
  const _ClipAsrPanel({
    required this.clip,
    required this.transcript,
    required this.disabled,
    required this.attempted,
    required this.recording,
    required this.hasClip,
  });

  final ClipRecognizer clip;
  final String transcript;
  final bool disabled;
  final bool attempted;
  final bool recording;
  final bool hasClip;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return ValueListenableBuilder<AsrStatus>(
      valueListenable: clip.status,
      builder: (BuildContext context, AsrStatus status, Widget? _) {
        final String text = transcript.trim();
        final String? statusMessage = asrStatusMessage(context, status);
        String? message;
        if (disabled) {
          message = context.t('follow.asrDisabled');
        } else if (text.isEmpty) {
          if (statusMessage != null) {
            message = statusMessage;
          } else if (recording) {
            message = context.t('follow.asrListening');
          } else if (attempted && hasClip) {
            message = context.t('follow.asrEmpty');
          }
        }
        if (text.isEmpty && message == null) {
          return const SizedBox.shrink();
        }
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.md,
            AppSpace.sm + 2,
            AppSpace.md,
            AppSpace.md,
          ),
          decoration: BoxDecoration(
            color: p.primarySoft,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    Icons.record_voice_over_outlined,
                    size: 15,
                    color: p.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      context.t('follow.asrTitle'),
                      style: context.tt.labelSmall?.copyWith(
                        color: p.inkSecondary,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  if (status.busy)
                    Text(
                      context.t(recording
                          ? 'follow.asrListening'
                          : 'asr.status.transcribing'),
                      style: context.tt.labelSmall?.copyWith(color: p.primary),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.xs + 2),
              if (text.isNotEmpty) ...<Widget>[
                Text(
                  text,
                  style: context.tt.bodyLarge?.copyWith(
                    color: p.ink,
                    height: 1.55,
                  ),
                ),
                if (statusMessage != null) ...<Widget>[
                  const SizedBox(height: AppSpace.xs),
                  AsrStatusLine(recognizer: clip),
                ],
                const SizedBox(height: AppSpace.xs),
                Text(
                  context.t('follow.asrNote'),
                  style: context.tt.labelSmall?.copyWith(
                    color: p.inkMuted,
                    height: 1.4,
                  ),
                ),
              ] else
                Text(
                  message!,
                  style: context.tt.bodySmall?.copyWith(
                    color: p.inkSecondary,
                    height: 1.5,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
