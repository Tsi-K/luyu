import 'dart:math' as math;
import 'package:flutter/foundation.dart';

import '../../content/content_models.dart';
import 'dtw.dart' as dtw;
import 'mfcc.dart';
import 'oral_text.dart';
import 'reference_features.dart';
import 'wav_decoder.dart';

/// 口语评分模式。
enum OralScoreMode {
  /// 拿到了端侧 ASR 文字：内容覆盖、声学表现、流利度三维都参与。
  full,

  /// 没有模型 / 识别失败 / 识别为空 / 无参考文本：只评声学表现与流利度，
  /// 内容维度为「未测」，总分封顶并明确标注，不拿 0 分冒充内容差。
  acousticOnly,
}

/// 口语任务的本机参考分（可解释维度 + 总分）。
///
/// 设计约束：
///   - **绝对时长不是维度**：说 2 秒还是 60 秒本身不加分也不扣分；
///     时长只作为事实记录，语速由「识别出的音节数 ÷ 有效发声秒数」得到。
///   - 内容覆盖来自端侧 ASR 文本与参考示例 / 要点的拼音级对齐：
///     同音字不算错词，漏词、错词、冗余分别计数，关键词按词袋覆盖。
///   - 声学表现优先使用参考音频特征的 DTW 匹配；没有参考音频时只评
///     音量稳定与发声质量，并在 [acousticReferenceMatched] 里如实标记。
///   - 没有可用识别文字时不伪造内容分：[content] 为 null、[mode] 为
///     [OralScoreMode.acousticOnly]，总分封顶在 [acousticOnlyCap]。
@immutable
class OralScore {
  const OralScore({
    required this.overall,
    required this.content,
    required this.acoustic,
    required this.steadiness,
    required this.fluency,
    required this.mode,
    required this.speakingSeconds,
    required this.totalSeconds,
    required this.targetSeconds,
    required this.longestPause,
    required this.pauseCount,
    required this.articulationRate,
    required this.expectedTokens,
    required this.matchedTokens,
    required this.exactTokens,
    required this.nearTokens,
    required this.missingTokens,
    required this.wrongTokens,
    required this.extraTokens,
    required this.keywordCoverage,
    required this.keywordsTotal,
    required this.keywordsHit,
    required this.missingWords,
    required this.wrongWords,
    required this.extraWords,
    required this.acousticReferenceMatched,
    required this.hintKey,
  });

  /// 0–100 综合参考分。
  final int overall;

  /// 内容覆盖 0–100；本次未取得可用识别文字时为 null（不是 0 分）。
  final int? content;

  /// 声学表现 0–100：有参考音频时为 DTW 匹配 + 稳定度；否则为稳定度。
  final int acoustic;

  /// 音量稳定度 0–100（有声段能量波动 + 低音量惩罚），是声学维度的证据之一。
  final int steadiness;

  /// 流利度 0–100：长停顿、有效发声占比，以及（有文字时）语速合理性。
  final int fluency;

  final OralScoreMode mode;

  /// 有效发声秒数（有声帧 × 10ms），不是录音总时长。
  final double speakingSeconds;

  /// 录音总时长，仅作事实记录，不参与打分。
  final double totalSeconds;

  /// 题目参考示例时长，仅作对照展示，不参与打分。
  final int targetSeconds;

  final double longestPause;
  final int pauseCount;

  /// 发音节数 ÷ 有效发声秒数；没有识别文字时为 0（未知）。
  final double articulationRate;

  final int expectedTokens;

  /// 对齐命中的 token 数（含近音）。
  final int matchedTokens;
  final int exactTokens;
  final int nearTokens;
  final int missingTokens;
  final int wrongTokens;
  final int extraTokens;

  /// 题目要点（关键词）的平均覆盖比例 0–1。
  final double keywordCoverage;
  final int keywordsTotal;

  /// 覆盖率达到 75% 的要点数。
  final int keywordsHit;

  final List<String> missingWords;
  final List<String> wrongWords;
  final List<String> extraWords;

  /// 是否真的用参考音频特征做了 DTW 声学匹配。
  final bool acousticReferenceMatched;

  final String hintKey;

  bool get contentEvaluated => content != null;
  bool get isFull => mode == OralScoreMode.full;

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

  /// 没有识别文字时只评声学，总分封顶，避免「大声念无关内容」拿高分。
  static const int acousticOnlyCap = 65;

  /// 各维度权重（仅 full 模式）：内容 50% / 声学 20% / 流利 30%。
  static const double contentWeight = 0.50;
  static const double acousticWeight = 0.20;
  static const double fluencyWeight = 0.30;

  static const double _frameSeconds = Mfcc.hopLength / Mfcc.sampleRate;

  /// 学习者说中文的自然语速（字/秒），仅用于估算题目参考时长。
  static const double charsPerSecond = 2.2;

  /// 不同题型的最短建议时长（秒），仅用于展示参考时长。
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

  /// 按示例答案估算参考时长（秒）。只作对照，不计分。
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

  /// 给一段录音打分。
  ///
  /// [task] 提供参考示例、要点关键词与参考时长；也可以用 [referenceText] /
  /// [keywords] / [targetSec] 直接传入。[transcript] 为 null 或空白表示
  /// 本次没有可用识别文字（无模型、识别失败、识别为空或功能关闭）。
  /// [reference] 可选：有参考音频特征时启用 DTW 声学匹配。
  static OralScore? score({
    required Uint8List wavBytes,
    OralTask? task,
    String? referenceText,
    List<String> keywords = const <String>[],
    int targetSec = 0,
    String? transcript,
    ReferenceItem? reference,
  }) {
    final Float32List samples;
    try {
      samples = WavDecoder.decode(wavBytes);
    } on FormatException {
      return null;
    }
    final double totalSeconds = samples.length / Mfcc.sampleRate;
    if (totalSeconds < minSeconds) {
      return null;
    }
    final ({List<Float32List> frames, Float32List energy}) feat =
        Mfcc.extract(samples);
    final Float32List energy = feat.energy;
    final int frames = energy.length;
    if (frames < 5) {
      return null;
    }

    final String refText =
        (referenceText ?? task?.sampleAnswer ?? '').trim();
    final List<String> taskKeywords = keywords.isNotEmpty
        ? keywords
        : (task?.mustInclude.isNotEmpty == true
            ? task!.mustInclude
            : (task?.keywords ?? const <String>[]));
    final List<String> cleanKeywords = taskKeywords
        .map((String k) => k.trim())
        .where((String k) => k.isNotEmpty)
        .toList(growable: false);
    final int effectiveTarget =
        targetSec > 0 ? targetSec : (task?.targetSec ?? 0);
    final int expectedTokens =
        refText.isEmpty ? 0 : OralText.tokenize(refText).length;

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
      return OralScore(
        overall: 0,
        content: null,
        acoustic: 0,
        steadiness: 0,
        fluency: 0,
        mode: OralScoreMode.acousticOnly,
        speakingSeconds: 0,
        totalSeconds: totalSeconds,
        targetSeconds: effectiveTarget,
        longestPause: 0,
        pauseCount: 0,
        articulationRate: 0,
        expectedTokens: expectedTokens,
        matchedTokens: 0,
        exactTokens: 0,
        nearTokens: 0,
        missingTokens: 0,
        wrongTokens: 0,
        extraTokens: 0,
        keywordCoverage: 0,
        keywordsTotal: cleanKeywords.length,
        keywordsHit: 0,
        missingWords: const <String>[],
        wrongWords: const <String>[],
        extraWords: const <String>[],
        acousticReferenceMatched: false,
        hintKey: 'oral.auto.hintSilent',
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
        if (run > longestRun) {
          longestRun = run;
        }
        final double gap = run * _frameSeconds;
        if (gap >= normalPauseSeconds) {
          pauseCount += 1;
          pausePenalty += 3.0 + math.min(10.0, (gap - normalPauseSeconds) * 6);
        }
        run = 0;
      }
    }
    final double longestPause = longestRun * _frameSeconds;

    // 声学稳定度：有声段能量波动 + 音量偏低惩罚。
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

    // 声学维度：有参考音频特征时做 DTW 声学匹配并叠加稳定度；
    // 没有参考音频时只评稳定度，并如实标记未做参考匹配。
    int acoustic = steadiness;
    bool acousticReferenceMatched = false;
    if (reference != null && reference.frames.length >= 5) {
      final dtw.DtwResult aligned = dtw.align(reference.frames, feat.frames);
      if (!aligned.isEmpty) {
        final double matchValue =
            (100 - 14 * aligned.meanDistance).clamp(0.0, 100.0).toDouble();
        acoustic = (0.70 * matchValue + 0.30 * steadiness)
            .clamp(0.0, 100.0)
            .round();
        acousticReferenceMatched = true;
      }
    }

    // 识别文字：去空白后为空一律视作「没有可用文字」。
    final String usableTranscript =
        transcript == null ? '' : transcript.trim();
    final List<OralToken> hypTokens = usableTranscript.isEmpty
        ? const <OralToken>[]
        : OralText.tokenize(usableTranscript, stripFillers: true);

    // 语速：识别出的音节数 ÷ 有效发声秒数（不是绝对时长）。
    double articulationRate = 0;
    double rateScore = 100;
    if (hypTokens.isNotEmpty && speakingSeconds > 0) {
      articulationRate = hypTokens.length / speakingSeconds;
      if (articulationRate < 1.3) {
        rateScore = (40 + 60 * (articulationRate / 1.3)).clamp(0.0, 100.0);
      } else if (articulationRate > 4.8) {
        rateScore =
            (100 - (articulationRate - 4.8) * 25).clamp(35.0, 100.0).toDouble();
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

    // 内容覆盖：参考文本与识别文字的拼音级对齐 + 要点词袋覆盖。
    final bool hasReference = refText.isNotEmpty || cleanKeywords.isNotEmpty;
    final bool contentEvaluated =
        usableTranscript.isNotEmpty && hasReference && hypTokens.isNotEmpty;
    OralAlignment? alignment;
    int? content;
    double keywordCoverage = 0;
    int keywordsHit = 0;
    if (contentEvaluated) {
      final String alignReference =
          refText.isNotEmpty ? refText : cleanKeywords.join('，');
      alignment = OralText.align(alignReference, usableTranscript);
      if (cleanKeywords.isNotEmpty) {
        double sum = 0;
        for (final String keyword in cleanKeywords) {
          final double c =
              OralText.keywordCoverage(keyword, usableTranscript);
          sum += c;
          if (c >= 0.75) {
            keywordsHit += 1;
          }
        }
        keywordCoverage = sum / cleanKeywords.length;
        content = (0.70 * alignment.f1 * 100 + 0.30 * keywordCoverage * 100)
            .clamp(0.0, 100.0)
            .round();
      } else {
        keywordCoverage = alignment.recall;
        content = (alignment.f1 * 100).clamp(0.0, 100.0).round();
      }
    }

    final OralScoreMode mode = contentEvaluated
        ? OralScoreMode.full
        : OralScoreMode.acousticOnly;
    final int overall;
    if (contentEvaluated) {
      overall = (contentWeight * content! +
              acousticWeight * acoustic +
              fluencyWeight * fluency)
          .clamp(0.0, 100.0)
          .round();
    } else {
      final double base = 0.55 * acoustic + 0.45 * fluency;
      overall = math.min(acousticOnlyCap, base.round());
    }

    final String hintKey = _hintKey(
      contentEvaluated: contentEvaluated,
      content: content,
      acoustic: acoustic,
      alignment: alignment,
      longestPause: longestPause,
      articulationRate: articulationRate,
      hasTranscript: hypTokens.isNotEmpty,
    );

    return OralScore(
      overall: overall,
      content: content,
      acoustic: acoustic,
      steadiness: steadiness,
      fluency: fluency,
      mode: mode,
      speakingSeconds: speakingSeconds,
      totalSeconds: totalSeconds,
      targetSeconds: effectiveTarget,
      longestPause: longestPause,
      pauseCount: pauseCount,
      articulationRate: articulationRate,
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
      keywordCoverage: keywordCoverage,
      keywordsTotal: cleanKeywords.length,
      keywordsHit: keywordsHit,
      missingWords: alignment?.missingWords ?? const <String>[],
      wrongWords: alignment?.wrongWords ?? const <String>[],
      extraWords: alignment?.extraWords ?? const <String>[],
      acousticReferenceMatched: acousticReferenceMatched,
      hintKey: hintKey,
    );
  }

  static String _hintKey({
    required bool contentEvaluated,
    required int? content,
    required int acoustic,
    required OralAlignment? alignment,
    required double longestPause,
    required double articulationRate,
    required bool hasTranscript,
  }) {
    if (!contentEvaluated) {
      return 'oral.auto.hintNoAsr';
    }
    if (content! < 65) {
      if (alignment != null && alignment.missing > alignment.wrong) {
        return 'oral.auto.hintMissing';
      }
      if (alignment != null && alignment.wrong > 0) {
        return 'oral.auto.hintWrong';
      }
      if (alignment != null && alignment.extra > 0) {
        return 'oral.auto.hintExtra';
      }
      return 'oral.auto.hintMissing';
    }
    if (longestPause > 1.6) {
      return 'oral.auto.hintPause';
    }
    if (hasTranscript && articulationRate > 5.6) {
      return 'oral.auto.hintFast';
    }
    if (hasTranscript && articulationRate > 0 && articulationRate < 1.1) {
      return 'oral.auto.hintSlow';
    }
    if (acoustic < 62) {
      return 'oral.auto.hintSteady';
    }
    if (alignment != null &&
        alignment.extra > math.max(2, (alignment.exact + alignment.near) * 0.25)) {
      return 'oral.auto.hintExtra';
    }
    return 'oral.auto.hintGood';
  }
}
