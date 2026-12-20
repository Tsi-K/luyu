import 'dart:typed_data';

import 'follow_score.dart';
import 'oral_text.dart';
import 'score_status.dart';
import 'speech_timing.dart';
import 'wav_decoder.dart';

/// 本机跟读评分：只看「读对了多少」与「读得顺不顺」。
///
/// v0.8.2 删除了 MFCC / DTW / 声学相似 / 逐音节音色分，不再读取任何示范音
/// 声学特征。目标句只提供文本参考：
///   - 读音对齐（70%）：端侧 ASR 终稿与目标句做不带声调的拼音对齐，
///     同音字不算错、近音按 0.6 计，漏读 / 读错 / 多读分别计数；得分是对齐 F1。
///   - 流利节奏（30%）：仅由能量帧得到的有效发声占比、长停顿与语速计算；
///     不评价音色、音量或声调，也不使用绝对时长。
///
/// 无 ASR 可用文字 / 无参考文本 / 全程无声 / 录音太短时都不出分：
/// [FollowScore.overall] 为 null，只保留能确认的录音事实。
class FollowScorer {
  const FollowScorer._();

  /// 最短可分析录音。
  static const double minSeconds = 0.6;

  /// 已出分权重（合计 100）。
  static const int contentWeightPercent = 70;
  static const int fluencyWeightPercent = 30;

  static const double contentWeight = contentWeightPercent / 100;
  static const double fluencyWeight = fluencyWeightPercent / 100;

  static FollowScore score({
    required Uint8List wavBytes,
    required String targetText,
    String? transcript,
  }) {
    final Float32List samples;
    try {
      samples = WavDecoder.decode(wavBytes);
    } on FormatException {
      return const FollowScore.error('score.formant');
    }
    final double totalSeconds = samples.length / 16000;
    if (totalSeconds < minSeconds) {
      return const FollowScore.error(
        'score.tooShort',
        status: ScoreStatus.tooShort,
      );
    }

    final String target = targetText.trim();
    final String usableTranscript = transcript == null ? '' : transcript.trim();
    final List<OralToken> hypTokens = usableTranscript.isEmpty
        ? const <OralToken>[]
        : OralText.tokenize(usableTranscript, stripFillers: true);
    final int expectedTokens =
        target.isEmpty ? 0 : OralText.tokenize(target).length;

    // 先分析发声 / 停顿 / 语速：即使没有 ASR，也要如实保留可确认的录音事实。
    final SpeechTiming timing =
        SpeechTiming.analyze(samples, syllables: hypTokens.length);

    if (!timing.hasSpeech && hypTokens.isEmpty) {
      return FollowScore(
        status: ScoreStatus.silent,
        overall: null,
        content: null,
        fluency: null,
        tipKey: 'score.tip.silent',
        expectedTokens: expectedTokens,
        totalSeconds: timing.totalSeconds,
        speakingSeconds: timing.voicedSeconds,
      );
    }
    if (!timing.hasSpeech && hypTokens.isNotEmpty) {
      // 识别到文字却没有足够能量证据：说明音量 / 有效语音不足，而不是
      // 否认说话声存在；本次不出分，避免拿零节奏伪造结果。
      return FollowScore(
        status: ScoreStatus.unverifiedSpeech,
        overall: null,
        content: null,
        fluency: null,
        tipKey: 'score.tip.unverifiedSpeech',
        expectedTokens: expectedTokens,
        totalSeconds: timing.totalSeconds,
        speakingSeconds: timing.voicedSeconds,
      );
    }

    FollowScore unscored(
      ScoreStatus status,
      String tipKey, {
      int? exact,
      int? near,
      int? wrong,
      int? missing,
      int? extra,
      List<String> missingWords = const <String>[],
      List<String> wrongWords = const <String>[],
      List<String> extraWords = const <String>[],
    }) {
      return FollowScore(
        status: status,
        overall: null,
        content: null,
        fluency: null,
        tipKey: tipKey,
        expectedTokens: expectedTokens,
        matchedTokens: (exact ?? 0) + (near ?? 0),
        exactTokens: exact ?? 0,
        nearTokens: near ?? 0,
        missingTokens: missing ?? 0,
        wrongTokens: wrong ?? 0,
        extraTokens: extra ?? 0,
        missingWords: missingWords,
        wrongWords: wrongWords,
        extraWords: extraWords,
        speakingSeconds: timing.voicedSeconds,
        totalSeconds: timing.totalSeconds,
        longestPause: timing.longestPause,
        pauseCount: timing.pauseCount,
      );
    }

    // 没有可用 ASR 文字（无模型 / 失败 / 关闭 / 空文字 / 只有语气词）：
    // 不出分，不评价「读得对不对」，也不拿停顿或音色拼凑低分。
    if (hypTokens.isEmpty) {
      return unscored(ScoreStatus.noTranscript, 'score.tip.noAsr');
    }
    if (target.isEmpty || expectedTokens == 0) {
      return unscored(ScoreStatus.noReference, 'score.tip.noReference');
    }

    // 读音对齐：ASR 终稿与目标句的去声调拼音对齐，F1 为内容分。
    final OralAlignment alignment = OralText.align(target, usableTranscript);
    final int content = (alignment.f1 * 100).clamp(0.0, 100.0).round();
    final int? fluency = timing.fluency;
    final int? pauseScore = timing.pauseScore;
    final int? paceScore = timing.paceScore;
    if (fluency == null || pauseScore == null || paceScore == null) {
      // 理论上 hypTokens 非空即有语速；保底不出假分。
      return unscored(ScoreStatus.noTranscript, 'score.tip.noAsr');
    }

    final int overall = (contentWeight * content + fluencyWeight * fluency)
        .round()
        .clamp(0, 100);
    final String tipKey = _tipKey(
      content: content,
      fluency: fluency,
      pauseScore: pauseScore,
      paceScore: paceScore,
      alignment: alignment,
      longestPause: timing.longestPause,
      articulationRate: timing.articulationRate,
    );
    return FollowScore(
      status: ScoreStatus.scored,
      overall: overall,
      content: content,
      fluency: fluency,
      pauseScore: pauseScore,
      paceScore: paceScore,
      tipKey: tipKey,
      expectedTokens: expectedTokens,
      matchedTokens: alignment.exact + alignment.near,
      exactTokens: alignment.exact,
      nearTokens: alignment.near,
      missingTokens: alignment.missing,
      wrongTokens: alignment.wrong,
      extraTokens: alignment.extra,
      missingWords: alignment.missingWords,
      wrongWords: alignment.wrongWords,
      extraWords: alignment.extraWords,
      speakingSeconds: timing.voicedSeconds,
      totalSeconds: timing.totalSeconds,
      longestPause: timing.longestPause,
      pauseCount: timing.pauseCount,
      articulationRate: timing.articulationRate,
    );
  }

  /// 给无界面的调用方 / 测试的「先练什么」提示；展示层会按加权失分重新排序。
  static String _tipKey({
    required int content,
    required int fluency,
    required int pauseScore,
    required int paceScore,
    required OralAlignment alignment,
    required double longestPause,
    required double articulationRate,
  }) {
    final double contentLoss = (100 - content) * contentWeight;
    final double fluencyLoss = (100 - fluency) * fluencyWeight;
    if (content < 85 && contentLoss >= fluencyLoss) {
      if (alignment.missing >= alignment.wrong && alignment.missing > 0) {
        return 'score.tip.complete';
      }
      if (alignment.wrong > 0) {
        return 'score.tip.syllable';
      }
      if (alignment.extra > 0) {
        return 'score.tip.extra';
      }
      return 'score.tip.complete';
    }
    if (fluency < 85) {
      if (longestPause > 1.6 || pauseScore < paceScore) {
        return 'score.tip.pause';
      }
      if (articulationRate > SpeechTiming.fastRate) {
        return 'score.tip.fast';
      }
      if (articulationRate > 0 && articulationRate < SpeechTiming.slowRate) {
        return 'score.tip.slow';
      }
      return 'score.tip.pause';
    }
    return 'score.tip.good';
  }
}
