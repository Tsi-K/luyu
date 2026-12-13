import 'dart:async';

import 'package:flutter/material.dart';

import '../../audio/audio_port.dart';
import '../../audio/audio_scope.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_card.dart';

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
  });

  /// 示范音要读的句子；默认取 [sample]，没有就用 [target]。
  final String target;
  final String? sample;

  /// 紧凑模式（列表里用）：去掉外层的标题行。
  final bool dense;

  /// 自评回调：2 = 很流利，1 = 一般，0 = 再来一次。
  final ValueChanged<int>? onRated;

  @override
  State<FollowReadBar> createState() => _FollowReadBarState();
}

class _FollowReadBarState extends State<FollowReadBar> {
  RecorderPort? _recorder;
  SpeechPlayer? _speech;
  StreamSubscription<RecorderState>? _sub;
  RecordingClip? _clip;
  int? _grade;
  bool _denied = false;
  Timer? _ticker;
  int _seconds = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_recorder != null) {
      return;
    }
    final AudioScope scope = AudioScope.of(context);
    _recorder = scope.recorder;
    _speech = scope.player;
    _sub = _recorder!.state.listen((RecorderState state) {
      if (!mounted) {
        return;
      }
      if (state == RecorderState.denied || state == RecorderState.error) {
        _stopTicker();
        setState(() => _denied = true);
        return;
      }
      if (state == RecorderState.recording) {
        _startTicker();
      } else {
        _stopTicker();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _stopTicker();
    _recorder?.stopPlayback();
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
      final RecordingClip? clip = await recorder.stop();
      if (!mounted) {
        return;
      }
      if (clip != null) {
        context.learning.recordFollowRead(seconds: _seconds);
      }
      setState(() => _clip = clip);
      return;
    }
    if (recorder.current == RecorderState.playing) {
      await recorder.stopPlayback();
      return;
    }
    await recorder.start();
  }

  Future<void> _playMine() async {
    final RecordingClip? clip = _clip;
    if (clip == null) {
      return;
    }
    await _recorder!.play(clip);
  }

  void _rate(int grade) {
    setState(() {
      _grade = grade;
      _clip = null;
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
    final AppPalette p = context.palette;
    final RecorderState state = _recorder?.current ?? RecorderState.idle;
    final bool recording = state == RecorderState.recording;
    final bool playing = state == RecorderState.playing;
    final bool hasClip = _clip != null;

    final Widget demo = TextButton.icon(
      onPressed: _demo,
      icon: const Icon(Icons.graphic_eq_rounded, size: 18),
      label: Text(context.t('follow.demo')),
      style: TextButton.styleFrom(foregroundColor: p.primary),
    );

    final Widget recordButton = FilledButton.icon(
      onPressed: _denied ? null : _toggleRecording,
      icon: Icon(
        recording ? Icons.stop_rounded : Icons.mic_none_rounded,
        size: 18,
      ),
      label: Text(
        recording ? context.t('follow.stop') : context.t('follow.record'),
      ),
    );

    final Widget playButton = OutlinedButton.icon(
      onPressed: hasClip && !recording ? _playMine : null,
      icon: Icon(
        playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
        size: 18,
      ),
      label: Text(context.t('follow.mine')),
    );

    final List<Widget> children = <Widget>[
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
          const SizedBox(width: AppSpace.sm),
          demo,
        ],
      ),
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
      if (hasClip && !recording) ...<Widget>[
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

  Future<void> _demo() async {
    final SpeechPlayer? speech = _speech;
    if (speech == null) {
      return;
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
