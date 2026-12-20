import 'package:flutter/foundation.dart';

import '../../content/content_models.dart';
import 'oral_text.dart';
import 'score_status.dart';
import 'speech_timing.dart';
import 'wav_decoder.dart';

/// 口语 / 讲解 / 随机问答 / 行程共用的本机参考分。
///
/// v0.8.2 起只用可解释的文本与节奏证据，已删除声学相似 / DTW /
/// 音量稳定度等声音音色类分数：
///   - 内容对齐：端侧 ASR 文本与参考示例的去声调拼音对齐 F1；
///   - 要点覆盖：题目关键词在识别文字中的平均覆盖率（没有要点时不计此维）；
///   - 流利节奏：有效发声占比、长停顿与语速（不评音色、声调或音量）。
///
/// 有要点：内容对齐 45% + 要点覆盖 25% + 流利节奏 30%。
/// 无要点：内容对齐 65% + 流利节奏 35%。
/// 没有可用 ASR 终稿 / 没有参考文本 / 全程无声时不出分：分数为 null。
@immutable
class OralScore {
  const OralScore({
    required this.status,
    required this.overall,
    required this.content,
    required this.fluency,
    required this.pauseScore,
    required this.paceScore,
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
    required this.missingKeywords,
    required this.missingWords,
    required this.wrongWords,
    required this.extraWords,
    required this.hintKey,
  });

  final ScoreStatus status;

  /// 0–100 综合参考分；本次未出分时为 null（不是 0 分）。
  final int? overall;

  /// 内容对齐 0–100：拼音对齐 F1；本次未出分时为 null。
  final int? content;

  /// 流利节奏 0–100：停顿 / 有效发声 + 语速；本次未出分时为 null。
  final int? fluency;

  /// 停顿与有效发声占比 0–100（流利节奏的 65% 子项）。
  final int? pauseScore;

  /// 语速合理性 0–100（流利节奏的 35% 子项）。
  final int? paceScore;

  /// 有效发声秒数（能量帧 × 10 ms），不是录音总时长。
  final double speakingSeconds;

  /// 录音总时长，仅作事实记录，不参与打分。
  final double totalSeconds;

  /// 题目参考示例估算时长，仅作对照展示，不参与打分。
  final int targetSeconds;

  final double longestPause;
  final int pauseCount;

  /// 识别音节数 ÷ 有效发声秒数；未出分时为 0（未知）。
  final double articulationRate;

  final int expectedTokens;
  final int matchedTokens;
  final int exactTokens;
  final int nearTokens;
  final int missingTokens;
  final int wrongTokens;
  final int extraTokens;

  /// 各关键词覆盖比例的平均值 0–1；没有要点时为 0。
  final double keywordCoverage;
  final int keywordsTotal;

  /// 覆盖率达到 75% 的要点数。
  final int keywordsHit;

  /// 覆盖率低于 75% 的题目关键词（用于给出补练清单）。
  final List<String> missingKeywords;

  final List<String> missingWords;
  final List<String> wrongWords;
  final List<String> extraWords;
  final String hintKey;

  /// 要点覆盖分 0–100；没有要点（该维不适用）或本次未出分时为 null。
  int? get keyPointScore => isScored && keywordsTotal > 0
      ? (keywordCoverage * 100).clamp(0.0, 100.0).round()
      : null;

  /// 当前题目的实际权重（合计 100）；没有要点时自动重新归一化。
  int get contentWeight => keywordsTotal > 0 ? 45 : 65;
  int get keywordWeight => keywordsTotal > 0 ? 25 : 0;
  int get fluencyWeight => 100 - contentWeight - keywordWeight;

  bool get isScored =>
      status == ScoreStatus.scored &&
      overall != null &&
      content != null &&
      fluency != null;

  bool get isFull => isScored;
  bool get contentEvaluated => content != null;

  /// 折算成口语评分表的 0–[maxScore] 分制（默认 6 分）。
  ///
  /// 只对已出分结果调用；本次未出分时抛 [StateError]，避免写入伪 0 分。
  int outOf(int maxScore) {
    final int? total = overall;
    if (!isScored || total == null) {
      throw StateError('OralScore has no score (${status.name})');
    }
    final int clampedMax = maxScore < 0 ? 0 : maxScore;
    return (total * clampedMax / 100).round().clamp(0, clampedMax);
  }
}

class OralScorer {
  const OralScorer._();

  /// 有效录音的最短时长；短于它直接判为无法分析。
  static const double minSeconds = 1.0;

  /// 权重（百分比）。有要点时三维；无要点时两维重新归一化。
  static const int contentWeightWithKeywords = 45;
  static const int keywordWeight = 25;
  static const int fluencyWeightWithKeywords = 30;
  static const int contentWeightWithoutKeywords = 65;
  static const int fluencyWeightWithoutKeywords = 35;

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
  /// [transcript] 为 null 或空白表示本次没有可用识别文字（无模型、加载 /
  /// 识别失败、识别为空、关闭识别）。此时返回 status 为
  /// [ScoreStatus.noTranscript] 的未出分结果，只保留录音事实，不产生任何
  /// 数字分数。只有短于 1 秒或无法解码的 WAV 返回 null。
  static OralScore? score({
    required Uint8List wavBytes,
    OralTask? task,
    String? referenceText,
    List<String> keywords = const <String>[],
    int targetSec = 0,
    String? transcript,
  }) {
    final Float32List samples;
    try {
      samples = WavDecoder.decode(wavBytes);
    } on FormatException {
      return null;
    }
    final double totalSeconds = samples.length / 16000;
    if (totalSeconds < minSeconds) {
      return null;
    }

    final String refText = (referenceText ?? task?.sampleAnswer ?? '').trim();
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

    // 识别文字：去空白后为空，或只有语气词，都视作没有可用终稿。
    final String usableTranscript = transcript == null ? '' : transcript.trim();
    final List<OralToken> hypTokens = usableTranscript.isEmpty
        ? const <OralToken>[]
        : OralText.tokenize(usableTranscript, stripFillers: true);

    final SpeechTiming timing =
        SpeechTiming.analyze(samples, syllables: hypTokens.length);

    OralScore unscored(
      ScoreStatus status,
      String hintKey, {
      OralAlignment? alignment,
      bool hasUsableTranscript = false,
    }) {
      return OralScore(
        status: status,
        overall: null,
        content: null,
        fluency: null,
        pauseScore: null,
        paceScore: null,
        speakingSeconds: timing.voicedSeconds,
        totalSeconds: timing.totalSeconds,
        targetSeconds: effectiveTarget,
        longestPause: timing.hasSpeech ? timing.longestPause : 0,
        pauseCount: timing.hasSpeech ? timing.pauseCount : 0,
        articulationRate: 0,
        expectedTokens: expectedTokens,
        matchedTokens: hasUsableTranscript && alignment != null
            ? alignment.exact + alignment.near
            : 0,
        exactTokens: hasUsableTranscript ? alignment?.exact ?? 0 : 0,
        nearTokens: hasUsableTranscript ? alignment?.near ?? 0 : 0,
        missingTokens: hasUsableTranscript ? alignment?.missing ?? 0 : 0,
        wrongTokens: hasUsableTranscript ? alignment?.wrong ?? 0 : 0,
        extraTokens: hasUsableTranscript ? alignment?.extra ?? 0 : 0,
        keywordCoverage: 0,
        keywordsTotal: cleanKeywords.length,
        keywordsHit: 0,
        missingKeywords: const <String>[],
        missingWords: hasUsableTranscript && alignment != null
            ? alignment.missingWords
            : const <String>[],
        wrongWords: hasUsableTranscript && alignment != null
            ? alignment.wrongWords
            : const <String>[],
        extraWords: hasUsableTranscript && alignment != null
            ? alignment.extraWords
            : const <String>[],
        hintKey: hintKey,
      );
    }

    if (!timing.hasSpeech && hypTokens.isEmpty) {
      return unscored(ScoreStatus.silent, 'oral.auto.hintSilent');
    }
    if (!timing.hasSpeech && hypTokens.isNotEmpty) {
      // 有识别文字就不称「没有检测到说话声」：如实说明音量 / 有效语音
      // 不足以估计停顿，不出分也不伪造节奏分。
      return unscored(
        ScoreStatus.unverifiedSpeech,
        'oral.auto.hintUnverifiedSpeech',
        hasUsableTranscript: true,
      );
    }
    if (hypTokens.isEmpty) {
      return unscored(ScoreStatus.noTranscript, 'oral.auto.hintNoAsr');
    }
    if (refText.isEmpty && cleanKeywords.isEmpty) {
      return unscored(ScoreStatus.noReference, 'oral.auto.hintNoReference');
    }

    final String alignReference =
        refText.isNotEmpty ? refText : cleanKeywords.join('，');
    final OralAlignment alignment =
        OralText.align(alignReference, usableTranscript);
    final int content = (alignment.f1 * 100).clamp(0.0, 100.0).round();

    double keywordCoverage = 0;
    int keywordsHit = 0;
    final List<String> missingKeywords = <String>[];
    if (cleanKeywords.isNotEmpty) {
      double sum = 0;
      for (final String keyword in cleanKeywords) {
        final double coverage =
            OralText.keywordCoverage(keyword, usableTranscript);
        sum += coverage;
        if (coverage >= 0.75) {
          keywordsHit += 1;
        } else {
          missingKeywords.add(keyword);
        }
      }
      keywordCoverage = sum / cleanKeywords.length;
    }

    final int? fluency = timing.fluency;
    final int? pauseScore = timing.pauseScore;
    final int? paceScore = timing.paceScore;
    if (fluency == null || pauseScore == null || paceScore == null) {
      // 有识别音节就应当有话速分；保底不出假分。
      return unscored(ScoreStatus.noTranscript, 'oral.auto.hintNoAsr');
    }

    final int? keyPoints = cleanKeywords.isNotEmpty
        ? (keywordCoverage * 100).clamp(0.0, 100.0).round()
        : null;
    final int weighted = cleanKeywords.isNotEmpty
        ? contentWeightWithKeywords * content +
            keywordWeight * keyPoints! +
            fluencyWeightWithKeywords * fluency
        : contentWeightWithoutKeywords * content +
            fluencyWeightWithoutKeywords * fluency;
    final int overall = (weighted / 100).round();

    final String hintKey = _hintKey(
      content: content,
      keyPoints: keyPoints,
      fluency: fluency,
      pauseScore: pauseScore,
      paceScore: paceScore,
      alignment: alignment,
      missingKeywords: missingKeywords,
      longestPause: timing.longestPause,
      articulationRate: timing.articulationRate,
    );

    return OralScore(
      status: ScoreStatus.scored,
      overall: overall.clamp(0, 100),
      content: content,
      fluency: fluency,
      pauseScore: pauseScore,
      paceScore: paceScore,
      speakingSeconds: timing.voicedSeconds,
      totalSeconds: timing.totalSeconds,
      targetSeconds: effectiveTarget,
      longestPause: timing.longestPause,
      pauseCount: timing.pauseCount,
      articulationRate: timing.articulationRate,
      expectedTokens: expectedTokens,
      matchedTokens: alignment.exact + alignment.near,
      exactTokens: alignment.exact,
      nearTokens: alignment.near,
      missingTokens: alignment.missing,
      wrongTokens: alignment.wrong,
      extraTokens: alignment.extra,
      keywordCoverage: keywordCoverage,
      keywordsTotal: cleanKeywords.length,
      keywordsHit: keywordsHit,
      missingKeywords: List<String>.unmodifiable(missingKeywords),
      missingWords: alignment.missingWords,
      wrongWords: alignment.wrongWords,
      extraWords: alignment.extraWords,
      hintKey: hintKey,
    );
  }

  static String _hintKey({
    required int content,
    required int? keyPoints,
    required int fluency,
    required int pauseScore,
    required int paceScore,
    required OralAlignment alignment,
    required List<String> missingKeywords,
    required double longestPause,
    required double articulationRate,
  }) {
    // 「先练哪里」按加权失分 = (100 - 维度分) × 权重 比较。
    String? focus;
    double maxLoss = 0;
    void consider(String key, int? value, int weight) {
      if (value == null || value >= 85) {
        return;
      }
      final double loss = (100 - value) * weight / 100;
      if (loss > maxLoss) {
        maxLoss = loss;
        focus = key;
      }
    }

    final bool hasKeywords = keyPoints != null;
    consider(
      'content',
      content,
      hasKeywords ? contentWeightWithKeywords : contentWeightWithoutKeywords,
    );
    consider('keywords', keyPoints, keywordWeight);
    consider(
      'fluency',
      fluency,
      hasKeywords ? fluencyWeightWithKeywords : fluencyWeightWithoutKeywords,
    );

    if (focus == 'content') {
      if (alignment.missing >= alignment.wrong && alignment.missing > 0) {
        return 'oral.auto.hintMissing';
      }
      if (alignment.wrong > 0) {
        return 'oral.auto.hintWrong';
      }
      if (alignment.extra > 0) {
        return 'oral.auto.hintExtra';
      }
      return 'oral.auto.hintMissing';
    }
    if (focus == 'keywords') {
      return 'oral.auto.hintPoints';
    }
    if (focus == 'fluency') {
      if (longestPause > 1.6 || pauseScore < paceScore) {
        return 'oral.auto.hintPause';
      }
      if (articulationRate > SpeechTiming.fastRate) {
        return 'oral.auto.hintFast';
      }
      if (articulationRate > 0 && articulationRate < SpeechTiming.slowRate) {
        return 'oral.auto.hintSlow';
      }
      return 'oral.auto.hintPause';
    }
    return 'oral.auto.hintGood';
  }
}
