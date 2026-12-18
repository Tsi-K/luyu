import 'dart:math' as math;
import 'dart:typed_data';

import 'dtw.dart' as _dtw;
import 'follow_score.dart';
import 'mfcc.dart';
import 'oral_text.dart';
import 'reference_features.dart';
import 'wav_decoder.dart';

/// 本机跟读评分：声学相似 + 端侧 ASR 读音内容 + 停顿/语流。
///
/// 旧实现只用原始 MFCC DTW 距离与时长比：不同嗓音 / TTS 与真人音色差异会让
/// 距离很大，把正确朗读的「发音 / 完整度」直接压到 0（综合只剩流利度的一点分）。
/// 新口径：
///   - 读音内容（50%）：端侧 ASR 终稿与目标句做不带声调拼音对齐（复用
///     [OralText]），同音字不算错，漏字 / 错字 / 多字分别计数；没有可用文字时
///     该维度为 null（未测），不伪装成 0 分。
///   - 声学相似（20%）：DTW 距离经指数校准并带下限，只作辅助证据，
///     不单独决定好坏；参考音频的 `durationMs` 不参与公式。
///   - 流利（30%）：长停顿、有效发声占比、识别音节数 ÷ 有效发声秒数的语速
///     合理性；绝对时长不参与打分。
///   - 无 ASR（null / 空 / 仅填充词 / 识别关闭 / 无模型 / 识别失败）时只评
///     声学相似与流利，总分封顶 [acousticOnlyCap] 并标低可信。
class FollowScorer {
  const FollowScorer._();

  /// 最短有效录音，低于这个时长直接提示「太短了」。
  static const double minSeconds = 0.6;

  /// 静音门限（log RMS），与口语评分一致。
  static const double voicedThreshold = -5.0;

  /// 正常换气 / 句间停顿的上限；短于它不算不流利。
  static const double normalPauseSeconds = 0.85;

  /// 无可用 ASR 文字时只评声学与流利，总分封顶，避免把未测内容当满分。
  static const int acousticOnlyCap = 60;

  /// full 模式权重：读音内容 50% / 声学相似 20% / 流利 30%。
  static const double contentWeight = 0.50;
  static const double acousticWeight = 0.20;
  static const double fluencyWeight = 0.30;

  /// 声学校准：不同嗓音的 DTW 距离可能很大，但声学相似仍保留 55 分下限，
  /// 上限 100 随距离指数衰减；距离只占 20% 权重，不能把正确朗读判 0。
  static const double _acousticFloor = 55.0;
  static const double _acousticDecay = 5.5;

  static const double _frameSeconds = Mfcc.hopLength / Mfcc.sampleRate;

  /// 校准后的声学相似分（0–100）；对外暴露便于测试与解释。
  static double calibrateAcoustic(double distance) {
    if (distance.isNaN || distance.isInfinite) {
      return _acousticFloor;
    }
    final double d = distance < 0 ? 0 : distance;
    return (_acousticFloor +
            (100 - _acousticFloor) * math.exp(-d / _acousticDecay))
        .clamp(0.0, 100.0)
        .toDouble();
  }

  static FollowScore score({
    required Uint8List wavBytes,
    required ReferenceItem reference,
    String? transcript,
    String? targetText,
  }) {
    final Float32List samples;
    try {
      samples = WavDecoder.decode(wavBytes);
    } on FormatException {
      return const FollowScore.error('score.formant');
    }
    final double totalSeconds = samples.length / Mfcc.sampleRate;
    if (totalSeconds < minSeconds) {
      return const FollowScore.error('score.tooShort');
    }
    final ({List<Float32List> frames, Float32List energy}) hyp =
        Mfcc.extract(samples);
    final ({List<Float32List> frames, Float32List energy}) ref = (
      frames: reference.frames,
      energy: reference.energy,
    );
    if (hyp.frames.length < 5 || ref.frames.length < 5) {
      return const FollowScore.error('score.tooShort');
    }

    final String target = (targetText ?? reference.text).trim();
    final String usableTranscript =
        transcript == null ? '' : transcript.trim();
    final List<OralToken> hypTokens = usableTranscript.isEmpty
        ? const <OralToken>[]
        : OralText.tokenize(usableTranscript, stripFillers: true);
    final int expectedTokens =
        target.isEmpty ? 0 : OralText.tokenize(target).length;

    // 有效发声、停顿与语流（只看录音自身，不用参考时长）。
    final Float32List energy = hyp.energy;
    final int frames = energy.length;
    int voiced = 0;
    int firstVoiced = -1;
    int lastVoiced = -1;
    for (int i = 0; i < frames; i++) {
      if (energy[i] > voicedThreshold) {
        voiced += 1;
        if (firstVoiced < 0) firstVoiced = i;
        lastVoiced = i;
      }
    }
    if (voiced < 5 || firstVoiced < 0) {
      return FollowScore(
        overall: 0,
        content: null,
        acoustic: 0,
        fluency: 0,
        mode: FollowScoreMode.acousticOnly,
        syllables: const <int>[],
        tipKey: 'score.tip.silent',
        expectedTokens: expectedTokens,
        totalSeconds: totalSeconds,
        acousticReferenceMatched: false,
      );
    }
    final double speakingSeconds = voiced * _frameSeconds;
    final int spanFrames = lastVoiced - firstVoiced + 1;
    final double activeRatio =
        (voiced / spanFrames).clamp(0.0, 1.0).toDouble();

    int run = 0;
    int longestRun = 0;
    int pauseCount = 0;
    double pausePenalty = 0;
    for (int i = firstVoiced; i <= lastVoiced + 1; i++) {
      final bool silent = i <= lastVoiced && energy[i] <= voicedThreshold;
      if (silent) {
        run += 1;
        continue;
      }
      if (run > 0) {
        if (run > longestRun) longestRun = run;
        final double gap = run * _frameSeconds;
        if (gap >= normalPauseSeconds) {
          pauseCount += 1;
          pausePenalty += 3.0 + math.min(10.0, (gap - normalPauseSeconds) * 6);
        }
        run = 0;
      }
    }
    final double longestPause = longestRun * _frameSeconds;

    // 声学相似：DTW 距离经校准并带下限；只作辅助，不主导。
    final _dtw.DtwResult aligned = _dtw.align(ref.frames, hyp.frames);
    final bool acousticReferenceMatched = !aligned.isEmpty;
    final double? distance =
        acousticReferenceMatched ? aligned.meanDistance : null;
    final int acoustic = acousticReferenceMatched
        ? calibrateAcoustic(aligned.meanDistance).round().clamp(0, 100)
        : _acousticFloor.round();

    // 读音内容：ASR 文字与目标句拼音对齐。
    OralAlignment? alignment;
    int? content;
    if (target.isNotEmpty && hypTokens.isNotEmpty) {
      alignment = OralText.align(target, usableTranscript);
      content = (alignment.f1 * 100).clamp(0.0, 100.0).round();
    }

    // 语速：识别音节数 ÷ 有效发声秒数（不是绝对时长，也不用参考时长）。
    double articulationRate = 0;
    double rateScore = 100;
    if (hypTokens.isNotEmpty && speakingSeconds > 0) {
      articulationRate = hypTokens.length / speakingSeconds;
      if (articulationRate < 1.3) {
        rateScore = (40 + 60 * (articulationRate / 1.3)).clamp(0.0, 100.0);
      } else if (articulationRate > 4.8) {
        rateScore = (100 - (articulationRate - 4.8) * 25)
            .clamp(35.0, 100.0)
            .toDouble();
      }
    }
    double pauseScore = 100 - pausePenalty;
    if (activeRatio < 0.5) {
      pauseScore -= math.min(20.0, (0.5 - activeRatio) * 80);
    }
    final double fluencyValue = hypTokens.isEmpty
        ? pauseScore
        : 0.75 * pauseScore + 0.25 * rateScore;
    final int fluency = fluencyValue.clamp(0.0, 100.0).round();

    final int overall;
    if (content != null) {
      overall = (contentWeight * content +
              acousticWeight * acoustic +
              fluencyWeight * fluency)
          .clamp(0.0, 100.0)
          .round();
    } else {
      final double base = 0.45 * acoustic + 0.55 * fluency;
      overall = math.min(acousticOnlyCap, base.round());
    }

    final List<int> syllables = _syllableScores(
      aligned.path,
      refFrames: reference.frames,
      hypFrames: hyp.frames,
      syllables: reference.syllables,
    );
    final String tipKey = _tipKey(
      content: content,
      acoustic: acoustic,
      fluency: fluency,
      alignment: alignment,
      overall: overall,
    );
    return FollowScore(
      overall: overall,
      content: content,
      acoustic: acoustic,
      fluency: fluency,
      mode: content != null ? FollowScoreMode.full : FollowScoreMode.acousticOnly,
      syllables: syllables,
      tipKey: tipKey,
      expectedTokens: alignment == null
          ? expectedTokens
          : alignment.exact +
              alignment.near +
              alignment.wrong +
              alignment.missing,
      matchedTokens:
          alignment == null ? 0 : alignment.exact + alignment.near,
      exactTokens: alignment?.exact ?? 0,
      nearTokens: alignment?.near ?? 0,
      missingTokens: alignment?.missing ?? 0,
      wrongTokens: alignment?.wrong ?? 0,
      extraTokens: alignment?.extra ?? 0,
      missingWords: alignment?.missingWords ?? const <String>[],
      wrongWords: alignment?.wrongWords ?? const <String>[],
      extraWords: alignment?.extraWords ?? const <String>[],
      speakingSeconds: speakingSeconds,
      totalSeconds: totalSeconds,
      longestPause: longestPause,
      pauseCount: pauseCount,
      articulationRate: articulationRate,
      acousticDistance: distance,
      acousticReferenceMatched: acousticReferenceMatched,
    );
  }

  static List<int> _syllableScores(
    List<_dtw.DtwPathPoint> path, {
    required List<Float32List> refFrames,
    required List<Float32List> hypFrames,
    required int syllables,
  }) {
    if (path.isEmpty || syllables <= 0) {
      return const <int>[];
    }
    final List<int> out = List<int>.filled(syllables, 0);
    final int refFramesPer = (refFrames.length / syllables).ceil();
    for (int s = 0; s < syllables; s++) {
      final int from = s * refFramesPer;
      final int to = math.min(refFrames.length, from + refFramesPer);
      double sum = 0;
      int count = 0;
      for (final _dtw.DtwPathPoint p in path) {
        final int ri = p.ref;
        if (ri < from || ri >= to) {
          continue;
        }
        final int hi = p.hyp;
        if (hi >= hypFrames.length) {
          continue;
        }
        sum += _distance(refFrames[ri], hypFrames[hi]);
        count++;
      }
      final double mean = count == 0 ? 12.0 : sum / count;
      out[s] = calibrateAcoustic(mean).round().clamp(0, 100);
    }
    return out;
  }

  static double _distance(Float32List a, Float32List b) {
    double sum = 0;
    final int len = math.min(a.length, b.length);
    for (int i = 0; i < len; i++) {
      final double d = a[i] - b[i];
      sum += d * d;
    }
    return math.sqrt(sum);
  }

  static String _tipKey({
    required int? content,
    required int acoustic,
    required int fluency,
    required OralAlignment? alignment,
    required int overall,
  }) {
    if (content == null) {
      return 'score.tip.noAsr';
    }
    if (content < 65) {
      if (alignment != null && alignment.missing > alignment.wrong) {
        return 'score.tip.complete';
      }
      return 'score.tip.syllable';
    }
    if (fluency < 70) {
      return 'score.tip.slow';
    }
    if (overall >= 85 || acoustic >= 70) {
      return 'score.tip.good';
    }
    return 'score.tip.syllable';
  }
}
