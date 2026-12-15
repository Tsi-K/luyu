import 'dart:math' as math;
import 'package:flutter/foundation.dart';

import '../../content/content_models.dart';
import 'mfcc.dart';
import 'wav_decoder.dart';

/// 口语任务的本机参考分（没有参考音频时使用）。
///
/// 它只衡量「说得像不像一段完整、流畅的发言」：
///   - 时长匹配：有效说话秒数相对参考时长的完成度
///     （参考时长 = 按示例答案的汉字数估算，而不是拍脑袋的目标秒数）；
///   - 流利度：只惩罚真正的卡顿——0.85 秒以上的长停顿、整段太少发声；
///     正常换气、句间停顿不扣分；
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

  /// 正常换气 / 句间停顿的上限；短于它的停顿不算不流利。
  static const double normalPauseSeconds = 0.85;

  static const double _frameSeconds = Mfcc.hopLength / Mfcc.sampleRate;

  /// 学习者说中文的自然语速（字/秒）。
  ///
  /// 早期按 3.5 字/秒（约 210 字/分钟）估算，那是母语播音的速度，
  /// 对正在练口语的学员明显偏快，所有题都会显得「给的时间不够」。
  /// 现在统一按约 132 字/分钟（2.2 字/秒）估算，再按题型保底。
  static const double charsPerSecond = 2.2;

  /// 不同题型的最短建议时长（秒）。
  ///
  /// 随机问答答案短，但需要思考与组织措辞，至少给 10 秒；
  /// 景点讲解练习需要成段表达，至少 45 秒；
  /// 行程设计需要交代多天安排，至少 90 秒。
  static int minimumSecondsFor(String type) {
    switch (type) {
      case 'guidePractice':
        return 45;
      case 'itinerary':
        return 90;
      case 'randomQa':
      default:
        return 10;
    }
  }

  /// 按示例答案估算参考时长（秒）。
  ///
  /// 只数汉字、字母和数字，标点和空白不计；按 [charsPerSecond] 折算，
  /// 并取整、下限 4 秒。这是对「学员把这段答案自然说完要几秒」的粗略
  /// 估计，用来替代固定的目标秒数。
  static int estimateSeconds(String text, {int fallback = 30}) {
    final String plain =
        text.replaceAll(RegExp(r'[^\u4e00-\u9fffA-Za-z0-9]'), '');
    if (plain.isEmpty) {
      return fallback <= 0 ? 30 : fallback;
    }
    final int sec = (plain.length / charsPerSecond).round();
    return sec < 4 ? 4 : (sec > 480 ? 480 : sec);
  }

  /// 题目的参考时长：有示例答案就按示例答案估算，否则退回题目 targetSec；
  /// 再按题型保底，且不超过原题 targetSec（若 targetSec 有效）。
  static int expectedSeconds(OralTask task) {
    final int floor = minimumSecondsFor(task.type);
    final int raw = task.sampleAnswer.trim().isEmpty
        ? (task.targetSec <= 0 ? floor : task.targetSec)
        : estimateSeconds(task.sampleAnswer, fallback: task.targetSec);
    final int lowered = raw < floor ? floor : raw;
    if (task.targetSec <= 0) {
      return lowered;
    }
    final int ceiling = task.targetSec < floor ? floor : task.targetSec;
    return lowered > ceiling ? ceiling : lowered;
  }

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
    for (int i = firstVoiced; i <= lastVoiced; i++) {
      if (energy[i] <= voicedThreshold) {
        run += 1;
        continue;
      }
      if (run > 0) {
        if (run > longestRun) {
          longestRun = run;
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

    // 流利度：正常换气（< normalPauseSeconds）不扣分；只累加真正卡顿。
    double fluencyValue = 100;
    if (activeRatio < 0.5) {
      // 整段发声太少（例如大半时间在发呆 / 麦克风没录到），轻度扣分。
      fluencyValue -= math.min(20.0, (0.5 - activeRatio) * 80);
    }
    int pauseFrames = 0;
    for (int i = firstVoiced; i <= lastVoiced + 1; i++) {
      final bool silent = i <= lastVoiced && energy[i] <= voicedThreshold;
      if (silent) {
        pauseFrames += 1;
        continue;
      }
      if (pauseFrames > 0) {
        final double gap = pauseFrames * _frameSeconds;
        if (gap >= normalPauseSeconds) {
          fluencyValue -=
              3.0 + math.min(10.0, (gap - normalPauseSeconds) * 6);
        }
        pauseFrames = 0;
      }
    }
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
    } else if (fill > 1.8) {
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
