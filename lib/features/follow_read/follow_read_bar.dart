import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../audio/audio_port.dart';
import '../../audio/audio_scope.dart';
import '../../audio/scoring/follow_score.dart';
import '../../audio/scoring/follow_scorer.dart';
import '../../audio/scoring/reference_features.dart';
import '../../content/content_models.dart';
import '../../content/content_scope.dart';
import '../../content/content_repository.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/playing_bars.dart';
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
    this.mediaId,
    this.showTarget = true,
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

  @override
  State<FollowReadBar> createState() => _FollowReadBarState();
}

class _FollowReadBarState extends State<FollowReadBar> {
  RecorderPort? _recorder;
  SpeechPlayer? _speech;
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
        _ownsRecording = false;
        _busy = false;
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
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _stopTicker();
    unawaited(_recorder?.stopPlayback());
    unawaited(_speech?.stop());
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
      final RecordingClip? clip = await recorder.stop();
      if (!mounted) {
        return;
      }
      if (clip != null) {
        context.learning.recordFollowRead(seconds: _seconds);
      }
      setState(() {
        _clip = clip;
        _grade = null;
        _score = null;
        _scoringFailed = false;
      });
      if (clip != null && clip.bytes.isNotEmpty) {
        unawaited(_runScore(clip));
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
    try {
      unawaited(_speech?.stop());
      await recorder.start();
    } on Object {
      _ownsRecording = false;
      _busy = false;
      if (mounted) {
        setState(() => _denied = true);
      }
      return;
    }
    final bool recording = recorder.current == RecorderState.recording;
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
    setState(() {});
  }

  Future<void> _runScore(RecordingClip clip) async {
    setState(() {
      _scoring = true;
      _scoringFailed = false;
    });
    try {
      final ReferenceFeatures features = await ReferenceFeatures.load();
      final String target = widget.target.trim();
      String? mediaId = widget.mediaId;
      if (mediaId == null || mediaId.isEmpty) {
        for (final ReferenceItem item in features.items.values) {
          if (item.text.trim() == target) {
            mediaId = item.id;
            break;
          }
        }
      }
      mediaId ??= _mediaIdFromContent(target);
      final ReferenceItem? item =
          mediaId == null ? null : features.items[mediaId];
      if (item == null) {
        if (mounted) {
          setState(() {
            _scoring = false;
            _scoringFailed = true;
          });
        }
        return;
      }
      final FollowScore score = FollowScorer.score(
        wavBytes: Uint8List.fromList(clip.bytes),
        reference: item,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _score = score;
        _scoring = false;
        if (score.overall <= 0) {
          _scoringFailed = true;
        }
      });
      if (score.overall > 0) {
        context.learning.recordFollowScore(mediaId!, score.overall);
      }
    } on Object {
      if (mounted) {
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
    setState(() {
      _clip = null;
      _score = null;
      _grade = null;
      _scoringFailed = false;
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

    final SpeechPlayer? speech = _speech;
    final Widget demo = ValueListenableBuilder<bool>(
      valueListenable: speech?.playing ?? ValueNotifier<bool>(false),
      builder: (BuildContext context, bool speaking, Widget? _) {
        return TextButton.icon(
          onPressed: _demo,
          icon: speaking
              ? const PlayingBars(size: 14)
              : const Icon(Icons.graphic_eq_rounded, size: 18),
          label: Text(context.t('follow.demo')),
          style: TextButton.styleFrom(foregroundColor: p.primary),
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
        recording ? context.t('follow.stop') : context.t('follow.record'),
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
            const SizedBox(width: AppSpace.sm),
            demo,
          ],
        )
      else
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
        _ScorePanel(score: _score!, onRetry: _retryScore),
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

  Future<void> _demo() async {
    final SpeechPlayer? speech = _speech;
    if (speech == null) {
      return;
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

/// 本机评分面板：总分 + 三维条 + 逐音节 + 一句提示。
///
/// 刻意强调「参考」两个字：这是本机声学比对，不是考试评分，
/// 避免用户把 82 分当成真实口语水平。
class _ScorePanel extends StatelessWidget {
  const _ScorePanel({required this.score, required this.onRetry});

  final FollowScore score;
  final VoidCallback onRetry;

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
    return Column(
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
                context.t('score.overall'),
                style: context.tt.labelMedium?.copyWith(color: p.inkMuted),
              ),
            ),
            const Spacer(),
            Text(
              context.t('score.localNote'),
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        _DimBar(
          label: context.t('score.pron'),
          value: score.pronunciation,
          color: _levelColor(p, score.pronunciation),
        ),
        _DimBar(
          label: context.t('score.integrity'),
          value: score.integrity,
          color: _levelColor(p, score.integrity),
        ),
        _DimBar(
          label: context.t('score.fluency'),
          value: score.fluency,
          color: _levelColor(p, score.fluency),
        ),
        if (score.syllables.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpace.xs),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: <Widget>[
              for (int i = 0; i < score.syllables.length; i++)
                Container(
                  width: (i + 1) % 4 == 0 ? 14 : 10,
                  height: 10,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: _levelColor(p, score.syllables[i]).withValues(
                      alpha: 0.85,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
        ],
        Row(
          children: <Widget>[
            Icon(Icons.tips_and_updates_outlined, size: 16, color: p.accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                context.t(score.tipKey),
                style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: Text(context.t('score.retry')),
            ),
          ],
        ),
      ],
    );
  }
}

class _DimBar extends StatelessWidget {
  const _DimBar({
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
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 52,
            child: Text(
              label,
              style: context.tt.labelSmall?.copyWith(color: p.inkMuted),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: value / 100,
                minHeight: 6,
                backgroundColor: p.surfaceMuted,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          SizedBox(
            width: 26,
            child: Text(
              '$value',
              textAlign: TextAlign.right,
              style: context.tt.labelSmall?.copyWith(color: p.ink),
            ),
          ),
        ],
      ),
    );
  }
}
