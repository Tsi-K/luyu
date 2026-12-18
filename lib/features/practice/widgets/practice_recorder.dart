import 'dart:async';

import 'package:flutter/material.dart';

import '../../../audio/audio_port.dart';
import '../../../audio/audio_scope.dart';
import '../../../audio/asr/clip_recognizer.dart';
import '../../../audio/recognizer_port.dart';
import '../../../core/app_scope.dart';
import '../../../design/tokens.dart';
import '../../../design/widgets/app_card.dart';
import '../../../design/widgets/asr_status_line.dart';
import '../../../design/widgets/playing_bars.dart';
import '../../../design/widgets/timer_ring.dart';

/// 口语练习通用录音条：计时（目标按示例答案估算）→ 录音 → 回放 → 识别文字。
///
/// 和「跟读条」（FollowReadBar）的区别：
///   - FollowReadBar 有示范音 + 录音比对，用于词语 / 短句跟读；
///   - 这里练的是口语题（问答、讲解、行程），没有示范音，录音后回放 +
///     语音识别转文字，最后仍由学习者自己打分（RubricPanel）。
class PracticeRecorder extends StatefulWidget {
  const PracticeRecorder({
    super.key,
    required this.targetSeconds,
    this.onStopped,
    this.onTranscript,
  });

  /// 参考时长：按示例答案字数估算，不是硬指标。
  final int targetSeconds;

  /// 结束录音后的回调（用时秒数）。
  final ValueChanged<int>? onStopped;

  /// 识别文字每次变化时回调（开始新录音清空时给空串；部分结果与终稿都会给），
  /// 供上层做「关键词覆盖」等参考反馈；不参与评分，也不写入学习记录。
  final ValueChanged<String>? onTranscript;

  @override
  State<PracticeRecorder> createState() => _PracticeRecorderState();
}

class _PracticeRecorderState extends State<PracticeRecorder> {
  RecorderPort? _recorder;
  RecognizerPort? _recognizer;
  StreamSubscription<RecorderState>? _sub;
  Timer? _ticker;
  int _elapsed = 0;
  int _stoppedSeconds = 0;
  RecordingClip? _clip;
  String _transcript = '';
  bool _starting = false;
  bool _denied = false;

  /// 本次录音是否由本组件发起：dispose 或外部取消时兜底停止麦克风。
  bool _ownsRecording = false;

  /// start/stop 的会话令牌，防止等待权限的旧 start 回来后又接续识别。
  int _session = 0;
  bool _asrStarted = false;
  bool _asrFailed = false;
  bool _asrDisabled = false;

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
        _stopTicker();
        setState(() {
          _denied = true;
          _starting = false;
        });
        return;
      }
      if (state == RecorderState.recording) {
        _startTicker();
      } else {
        _stopTicker();
        if (state != RecorderState.requestingPermission) {
          _ownsRecording = false;
        }
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _session++;
    _starting = false;
    _sub?.cancel();
    _stopTicker();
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
    unawaited(_recognizer?.cancel());
    super.dispose();
  }

  void _startTicker() {
    _elapsed = 0;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _elapsed += 1);
      }
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _onRecognized(String text, bool isFinal) {
    if (!mounted) {
      return;
    }
    setState(() => _applyTranscript(text));
  }

  /// 更新识别文字并在真正变化时通知 [PracticeRecorder.onTranscript]。
  void _applyTranscript(String value) {
    final String next = value.trim();
    if (_transcript == next) {
      return;
    }
    _transcript = next;
    widget.onTranscript?.call(next);
  }

  Future<void> _start() async {
    if (_starting) {
      return;
    }
    final int session = ++_session;
    _starting = true;
    _denied = false;
    _asrFailed = false;
    _asrDisabled = false;
    _asrStarted = false;
    if (_transcript.isNotEmpty) {
      _applyTranscript('');
    }
    _clip = null;
    _elapsed = 0;
    _stoppedSeconds = 0;
    if (mounted) {
      setState(() {});
    }
    final RecorderPort recorder = _recorder!;
    if (recorder.current == RecorderState.playing) {
      await recorder.stopPlayback();
    }
    if (!mounted) {
      _starting = false;
      return;
    }
    if (session != _session) {
      return;
    }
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
      return;
    }
    _starting = false;
    if (recorder.current != RecorderState.recording) {
      _ownsRecording = false;
      final bool denied = recorder.current == RecorderState.denied ||
          recorder.current == RecorderState.error ||
          recorder.current == RecorderState.requestingPermission;
      if (mounted) {
        setState(() => _denied = denied);
      }
      return;
    }
    setState(() {});
    final RecognizerPort? recognizer = _recognizer;
    if (!context.settings.recognitionEnabled) {
      if (mounted) {
        setState(() => _asrDisabled = true);
      }
      return;
    }
    if (recognizer is ClipRecognizer) {
      // 端侧离线识别不占麦克风：只让模型在录音期间后台预加载，
      // 真正的转写发生在点「说完了」、拿到 WAV 之后。加载/失败状态
      // 由 AsrStatusLine 监听 recognizer.status 显示。
      unawaited(recognizer.prepare());
      return;
    }
    if (recognizer != null && recognizer.supported) {
      await _startAsr(recognizer, session);
    } else if (mounted) {
      setState(() => _asrFailed = true);
    }
  }

  Future<void> _startAsr(RecognizerPort recognizer, int session) async {
    try {
      final bool ok = await recognizer.start(onText: _onRecognized);
      if (!mounted) {
        unawaited(recognizer.cancel());
        return;
      }
      if (session != _session) {
        // 识别启动途中已点了「说完了」：别让后台识别留着。
        unawaited(recognizer.cancel());
        return;
      }
      setState(() {
        _asrStarted = ok;
        _asrFailed = !ok;
      });
    } on Object {
      if (mounted && session == _session) {
        setState(() => _asrFailed = true);
      }
    }
  }

  Future<void> _stop() async {
    final int session = ++_session;
    _starting = false;
    _stopTicker();
    final RecorderPort recorder = _recorder!;
    final bool owned = _ownsRecording ||
        recorder.current == RecorderState.recording ||
        recorder.current == RecorderState.requestingPermission;
    RecordingClip? clip;
    if (owned) {
      try {
        clip = await recorder.stop();
      } catch (_) {
        clip = null;
      }
    }
    _ownsRecording = false;
    int seconds = _elapsed;
    if (seconds <= 0 && clip != null) {
      seconds = clip.duration.inSeconds;
    }
    final RecognizerPort? recognizer = _recognizer;
    if (recognizer is ClipRecognizer) {
      // 先把录音片段和回放入口展示出来，再把 WAV 交给端侧模型离线转写；
      // 转写可能先给部分结果、再给终稿，全部通过 onText 回填。
      if (!mounted) {
        return;
      }
      setState(() {
        _clip = clip;
        _stoppedSeconds = seconds;
        _asrStarted = false;
      });
      if (seconds > 0) {
        context.learning.addRecordedSeconds(seconds);
      }
      widget.onStopped?.call(seconds);
      if (!context.settings.recognitionEnabled) {
        if (mounted) {
          setState(() => _asrDisabled = true);
        }
        return;
      }
      if (clip == null) {
        return;
      }
      try {
        final String? text = await recognizer.transcribeClip(
          clip,
          onText: (String value, bool isFinal) {
            if (!mounted || session != _session) {
              return;
            }
            setState(() => _applyTranscript(value));
          },
        );
        if (!mounted || session != _session) {
          return;
        }
        setState(() {
          if (text != null && text.trim().isNotEmpty) {
            _applyTranscript(text);
          }
        });
      } on Object {
        if (mounted && session == _session) {
          setState(() => _asrFailed = true);
        }
      }
      return;
    }
    String? finalText;
    try {
      finalText = await recognizer?.stop();
    } catch (_) {
      finalText = null;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _clip = clip;
      _stoppedSeconds = seconds;
      _asrStarted = false;
      if (finalText != null && finalText.trim().isNotEmpty) {
        _applyTranscript(finalText);
      }
    });
    if (seconds > 0) {
      context.learning.addRecordedSeconds(seconds);
    }
    widget.onStopped?.call(seconds);
  }

  Future<void> _recordAgain() async {
    final RecorderPort recorder = _recorder!;
    if (recorder.current == RecorderState.playing) {
      await recorder.stopPlayback();
    }
    await _recognizer?.cancel();
    if (!mounted) {
      return;
    }
    setState(() {
      _clip = null;
      _applyTranscript('');
      _elapsed = 0;
      _stoppedSeconds = 0;
      _asrFailed = false;
    });
    await _start();
  }

  Future<void> _toggleMine() async {
    final RecordingClip? clip = _clip;
    if (clip == null) {
      return;
    }
    final RecorderPort recorder = _recorder!;
    if (recorder.current == RecorderState.playing) {
      await recorder.stopPlayback();
    } else {
      await recorder.play(clip);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final RecorderState state = _recorder?.current ?? RecorderState.idle;
    final bool recording = state == RecorderState.recording;
    final bool playing = state == RecorderState.playing;
    final bool hasClip = _clip != null;
    final ClipRecognizer? clipRecognizer =
        _recognizer is ClipRecognizer ? _recognizer as ClipRecognizer : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(
          child: TimerRing(
            elapsed: Duration(seconds: _elapsed),
            target: Duration(seconds: widget.targetSeconds),
            running: recording,
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        if (_denied)
          Text(
            context.t('practice.denied'),
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
          )
        else if (recording)
          FilledButton.icon(
            onPressed: _stop,
            icon: const Icon(Icons.stop_circle_outlined, size: 18),
            label: Text(context.t('practice.finish')),
          )
        else if (hasClip) ...<Widget>[
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: _toggleMine,
                icon: playing
                    ? const PlayingBars(size: 14)
                    : const Icon(Icons.play_arrow_rounded, size: 18),
                label: Text(
                  playing
                      ? context.t('follow.stopMine')
                      : context.t('follow.mine'),
                ),
              ),
              TextButton.icon(
                onPressed: _starting ? null : _recordAgain,
                icon: const Icon(Icons.mic_none_rounded, size: 18),
                label: Text(context.t('practice.again')),
              ),
              if (_stoppedSeconds > 0)
                Text(
                  context.tn('practice.elapsed', <String, String>{
                    'n': '$_stoppedSeconds',
                  }),
                  style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
                ),
            ],
          ),
        ] else
          FilledButton.icon(
            onPressed: _starting ? null : _start,
            icon: const Icon(Icons.mic_none_rounded, size: 18),
            label: Text(context.t('practice.start')),
          ),
        const SizedBox(height: AppSpace.md),
        if ((_asrFailed || _asrDisabled) &&
            (clipRecognizer == null ? !hasClip : _asrDisabled))
          Text(
            context.t(
              _asrDisabled ? 'practice.asrDisabled' : 'practice.asrOff',
            ),
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
          ),
        if (_transcript.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpace.md),
          AppCard(
            tone: AppCardTone.muted,
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.t('practice.asrTitle'),
                  style: context.tt.labelSmall?.copyWith(
                    color: p.inkMuted,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  _transcript,
                  style: context.tt.bodyMedium?.copyWith(height: 1.6),
                ),
              ],
            ),
          ),
        ] else if (recording && _asrStarted)
          Text(
            context.t('practice.recognizing'),
            style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
          )
        else if (recording)
          Text(
            context.t('practice.recording'),
            style: context.tt.labelSmall?.copyWith(color: p.clay),
          ),
        if (clipRecognizer != null) ...<Widget>[
          const SizedBox(height: AppSpace.sm),
          AsrStatusLine(recognizer: clipRecognizer),
        ],
      ],
    );
  }
}
