import 'dart:math' as math;
import 'package:flutter/foundation.dart';

import 'mfcc.dart';
import 'wav_decoder.dart';

/// 口语任务的本机参考分（没有参考音频时使用）。
///
/// 它只衡量「说得像不像一段完整、流畅的发言」：
///   - 时长匹配：有效说话秒数相对目标时长的完成度；
///   - 流利度：发声帧比例、长停顿与停顿次数；
///   - 声音稳定：有声段能量波动（忽大忽小会扣分）。
///
/// 不评估用词、语法与发音是否准确——那需要参考文本 / 语音识别；
/// 界面必须明确标注这是参考分。
@immutable
class OralScore {
  const OralScore({
    required this.overall,
    required this.duration,
    required this.fluency,
    required this.steadiness,
    required this.speakingSeconds,
    required this.longestPause,
    required this.hintKey,
  });

  /// 0–100 综合参考分（权重：时长 35% / 流利 40% / 稳定 25%）。
  final int overall;
  final int duration;
  final int fluency;
  final int steadiness;
  final double speakingSeconds;
  final double longestPause;
  final String hintKey;

  /// 折算成口语评分表的 0–[maxScore] 分制（默认 6 分）。
  int outOf(int maxScore) =>
      (overall * maxScore / 100).round().clamp(0, maxScore);
}

class OralScorer {
  const OralScorer._();

  /// 有效录音的最短时长；短于它直接判为无法分析。
  static const double minSeconds = 1.0;

  /// 与跟读评分一致的静音门限（log RMS）。
  static const double voicedThreshold = -5.0;

  static const double _frameSeconds = Mfcc.hopLength / Mfcc.sampleRate;

  static OralScore? score({
    required Uint8List wavBytes,
    required int targetSec,
  }) {
    final Float32List samples;
    try {
      samples = WavDecoder.decode(wavBytes);
    } on FormatException {
      return null;
    }
    if (samples.length / Mfcc.sampleRate < minSeconds) {
      return null;
    }
    final ({List<Float32List> frames, Float32List energy}) feat =
        Mfcc.extract(samples);
    final Float32List energy = feat.energy;
    final int frames = energy.length;
    if (frames < 5) {
      return null;
    }

    int voiced = 0;
    int firstVoiced = -1;
    int lastVoiced = -1;
    double voicedEnergySum = 0;
    for (int i = 0; i < frames; i++) {
      if (energy[i] > voicedThreshold) {
        voiced += 1;
        voicedEnergySum += energy[i];
        if (firstVoiced < 0) {
          firstVoiced = i;
        }
        lastVoiced = i;
      }
    }

    if (voiced < 5 || firstVoiced < 0) {
      return const OralScore(
        overall: 0,
        duration: 0,
        fluency: 0,
        steadiness: 0,
        speakingSeconds: 0,
        longestPause: 0,
        hintKey: 'oral.auto.hintSilent',
      );
    }

    final double speakingSeconds = voiced * _frameSeconds;
    final int spanFrames = lastVoiced - firstVoiced + 1;
    final double activeRatio = (voiced / spanFrames).clamp(0.0, 1.0).toDouble();

    int run = 0;
    int longestRun = 0;
    int pauses = 0;
    for (int i = firstVoiced; i <= lastVoiced; i++) {
      if (energy[i] <= voicedThreshold) {
        run += 1;
        continue;
      }
      if (run > 0) {
        if (run > longestRun) {
          longestRun = run;
        }
        if (run * _frameSeconds >= 0.6) {
          pauses += 1;
        }
        run = 0;
      }
    }
    final double longestPause = longestRun * _frameSeconds;

    final int target = targetSec <= 0 ? 30 : targetSec;
    final double fill = (speakingSeconds / target).clamp(0.0, 1.6).toDouble();
    final double durationValue = fill >= 1
        ? 100 - math.min(12.0, (fill - 1) * 24)
        : 100 * math.pow(fill, 0.75).toDouble();

    double fluencyValue = 40 + 60 * activeRatio;
    fluencyValue -= math.min(25.0, math.max(0.0, longestPause - 0.6) * 20);
    fluencyValue -= math.min(12.0, pauses * 4.0);
    final int fluency = fluencyValue.clamp(0, 100).round();

    final double mean = voicedEnergySum / voiced;
    double variance = 0;
    int voicedCount = 0;
    for (int i = firstVoiced; i <= lastVoiced; i++) {
      if (energy[i] > voicedThreshold) {
        final double d = energy[i] - mean;
        variance += d * d;
        voicedCount += 1;
      }
    }
    final double std =
        voicedCount > 0 ? math.sqrt(variance / voicedCount) : 3.0;
    double steadinessValue = (100 - std * 22).clamp(45.0, 100.0).toDouble();
    if (mean < -4.0) {
      steadinessValue *= 0.85;
    }
    final int steadiness = steadinessValue.round();
    final int duration = durationValue.round();

    final int overall = (0.35 * duration + 0.40 * fluency + 0.25 * steadiness)
        .clamp(0, 100)
        .round();

    String hintKey;
    if (speakingSeconds < target * 0.45) {
      hintKey = 'oral.auto.hintShort';
    } else if (longestPause > 1.6) {
      hintKey = 'oral.auto.hintPause';
    } else if (fill > 1.45) {
      hintKey = 'oral.auto.hintLong';
    } else if (steadiness < 62) {
      hintKey = 'oral.auto.hintSteady';
    } else {
      hintKey = 'oral.auto.hintGood';
    }

    return OralScore(
      overall: overall,
      duration: duration,
      fluency: fluency,
      steadiness: steadiness,
      speakingSeconds: speakingSeconds,
      longestPause: longestPause,
      hintKey: hintKey,
    );
  }
}
