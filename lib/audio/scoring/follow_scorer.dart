import 'dart:math' as math;
import 'dart:typed_data';

import 'dtw.dart' as _dtw;
import 'follow_score.dart';
import 'mfcc.dart';
import 'reference_features.dart';
import 'wav_decoder.dart';

/// 本地跟读评分：WAV → MFCC → DTW 对齐 → 三维分。
///
/// 设计原则（与 `docs/plans/v0.2.0-follow-scoring.md` 一致）：
/// 只做「和这一句示范音比像不像」，不冒充专业口头测试；
/// 分维度、给音节反馈，词汇量/流利度最终升级到云端 ASR。
class FollowScorer {
  const FollowScorer._();

  /// 最短有效录音，低于这个时长直接提示「太短了」。
  static const double minSeconds = 0.6;

  static FollowScore score({
    required Uint8List wavBytes,
    required ReferenceItem reference,
  }) {
    final Float32List samples;
    try {
      samples = WavDecoder.decode(wavBytes);
    } on FormatException {
      return const FollowScore.error('score.formant');
    }
    final double seconds = samples.length / Mfcc.sampleRate;
    if (seconds < minSeconds) {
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
    final dynamic aligned = _align(ref.frames, hyp.frames);
    final double refSeconds = reference.durationMs / 1000.0;
    final double ratio = seconds / math.max(refSeconds, 0.1);
    final double slope = aligned.slopeDeviation as double;
    final double distance = aligned.meanDistance as double;

    // 距离越大扣得越快：跨句子约 8.5，同一个人不同次读约 1.5–3。
    final int pronunciation = (100 - 14 * distance).clamp(0, 100).round();
    final int integrity = _integrity(
      hypEnergy: hyp.energy,
      refEnergy: ref.energy,
      durationRatio: ratio,
    );
    final int fluency =
        (100 - 45 * (math.log(ratio).abs()) - 15 * slope).clamp(0, 100).round();

    final int overall =
        (0.60 * pronunciation + 0.22 * integrity + 0.18 * fluency).round();
    final List<int> syllables = _syllableScores(
      aligned.path as List<dynamic>,
      refFrames: reference.frames,
      hypFrames: hyp.frames,
      syllables: reference.syllables,
    );
    return FollowScore(
      overall: overall,
      pronunciation: pronunciation,
      integrity: integrity,
      fluency: fluency,
      syllables: syllables,
      tipKey: _tipKey(
        pronunciation: pronunciation,
        integrity: integrity,
        fluency: fluency,
        overall: overall,
      ),
    );
  }

  // 直接复用 dtw.dart 的结果类型，避免重复实现。
  static dynamic _align(List<Float32List> ref, List<Float32List> hyp) {
    return _dtw.align(ref, hyp);
  }

  static int _integrity({
    required Float32List hypEnergy,
    required Float32List refEnergy,
    required double durationRatio,
  }) {
    final int hypVoiced = _voiced(hypEnergy);
    final int refVoiced = math.max(1, _voiced(refEnergy));
    final double voicedRatio =
        (hypVoiced / refVoiced).clamp(0.0, 1.4).toDouble();
    double score = 100;
    if (voicedRatio < 1) {
      score -= (1 - voicedRatio) * 120;
    } else {
      score -= (voicedRatio - 1) * 40;
    }
    if (durationRatio < 0.55) {
      score -= (0.55 - durationRatio) * 60;
    } else if (durationRatio > 2.2) {
      score -= math.min(20.0, (durationRatio - 2.2) * 20);
    }
    return score.clamp(0, 100).round();
  }

  static int _voiced(Float32List energy) {
    int count = 0;
    for (final double e in energy) {
      if (e > -5.0) {
        count++;
      }
    }
    return count;
  }

  static List<int> _syllableScores(
    List<dynamic> path, {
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
      for (final dynamic p in path) {
        final int ri = p.ref as int;
        if (ri < from || ri >= to) {
          continue;
        }
        final int hi = p.hyp as int;
        if (hi >= hypFrames.length) {
          continue;
        }
        sum += _distance(refFrames[ri], hypFrames[hi]);
        count++;
      }
      final double mean = count == 0 ? 9.0 : sum / count;
      out[s] = (100 - 9.5 * mean).clamp(0, 100).round();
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
    required int pronunciation,
    required int integrity,
    required int fluency,
    required int overall,
  }) {
    if (overall >= 85) {
      return 'score.tip.good';
    }
    if (integrity <= math.min(pronunciation, fluency)) {
      return 'score.tip.complete';
    }
    if (fluency <= pronunciation) {
      return 'score.tip.slow';
    }
    return 'score.tip.syllable';
  }
}
