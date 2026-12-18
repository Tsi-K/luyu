import 'dart:math' as math;
import 'dart:typed_data';

import 'speech_energy.dart';

/// 只依据「有效发声 / 停顿 / 语速」的表达节奏分析。
///
/// 不提取音色、不比对示范音、不计算任何声学相似度。有效发声是能量帧事实，
/// 停顿与语速用来衡量表达的连贯性；绝对录音时长不参与打分。
class SpeechTiming {
  const SpeechTiming({
    required this.totalSeconds,
    required this.voicedSeconds,
    required this.hasSpeech,
    required this.longestPause,
    required this.pauseCount,
    required this.articulationRate,
    required this.pauseScore,
    required this.paceScore,
    required this.fluency,
  });

  /// 与两套评分器一致的静音门限（log RMS）。
  static const double voicedThreshold = -5.0;

  /// 正常换气 / 句间停顿的上限；短于它不扣分。
  static const double normalPauseSeconds = 0.85;

  /// 语速合理区（识别音节数 ÷ 有效发声秒数）。
  static const double slowRate = 1.3;
  static const double fastRate = 4.8;

  /// 流利节奏 = 停顿与有效发声占比 65% + 语速合理性 35%。
  static const double pauseWeight = 0.65;
  static const double paceWeight = 0.35;

  final double totalSeconds;
  final double voicedSeconds;
  final bool hasSpeech;
  final double longestPause;
  final int pauseCount;
  final double articulationRate;

  /// 停顿 / 有效发声得分；有足够发声时非空。
  final int? pauseScore;

  /// 语速合理性得分；没有识别音节时为 null。
  final int? paceScore;

  /// 流利节奏得分；没有识别音节时为 null，不伪造。
  final int? fluency;

  static SpeechTiming analyze(Float32List samples, {required int syllables}) {
    final double totalSeconds = samples.length / SpeechEnergy.sampleRate;
    final Float32List energy = SpeechEnergy.logFrames(samples);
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
    final double voicedSeconds = voiced * SpeechEnergy.frameSeconds;
    if (voiced < 5 || firstVoiced < 0) {
      return SpeechTiming(
        totalSeconds: totalSeconds,
        voicedSeconds: voicedSeconds,
        hasSpeech: false,
        longestPause: 0,
        pauseCount: 0,
        articulationRate: 0,
        pauseScore: null,
        paceScore: null,
        fluency: null,
      );
    }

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
        final double gap = run * SpeechEnergy.frameSeconds;
        if (gap + 1e-9 >= normalPauseSeconds) {
          pauseCount += 1;
          // 每次明显停顿先扣 4 分，再按超出正常换气的时长递增，单次最多 19 分。
          pausePenalty += 4.0 + math.min(15.0, (gap - normalPauseSeconds) * 8);
        }
        run = 0;
      }
    }
    final double longestPause = longestRun * SpeechEnergy.frameSeconds;

    // 有效发声占比过低（说一句停很久）时额外扣分，最多 20 分。
    if (activeRatio < 0.60) {
      pausePenalty += math.min(20.0, (0.60 - activeRatio) * 60);
    }
    final int pauseScore =
        (100 - pausePenalty).clamp(0.0, 100.0).round();

    double rate = 0;
    int? paceScore;
    int? fluency;
    if (syllables > 0 && voicedSeconds > 0) {
      rate = syllables / voicedSeconds;
      final double paceValue;
      if (rate < slowRate) {
        // 语速越慢越接近下限 35；达到 1.3 音节/秒拿满。
        paceValue = 35 + 65 * (rate / slowRate);
      } else if (rate > fastRate) {
        // 超过 4.8 音节/秒开始软扣分，每快 1 音节/秒扣 25，最低 35。
        paceValue = 100 - (rate - fastRate) * 25;
      } else {
        paceValue = 100;
      }
      paceScore = paceValue.round().clamp(35, 100);
      fluency = (pauseWeight * pauseScore + paceWeight * paceScore)
          .round()
          .clamp(0, 100);
    }

    return SpeechTiming(
      totalSeconds: totalSeconds,
      voicedSeconds: voicedSeconds,
      hasSpeech: true,
      longestPause: longestPause,
      pauseCount: pauseCount,
      articulationRate: rate,
      pauseScore: pauseScore,
      paceScore: paceScore,
      fluency: fluency,
    );
  }
}
