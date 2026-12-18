import 'package:flutter/foundation.dart';

import 'score_status.dart';

/// 跟读参考分结果；只存在于这一次练习（不落盘）。
///
/// v0.8.2 起只有两个可解释维度：
///   - [content] 读音对齐（去声调拼音对齐 F1，权重 70%）；
///   - [fluency] 流利节奏（停顿 / 有效发声 65% + 语速 35%，权重 30%）。
///
/// 不再包含声学相似、DTW、音色或音量稳定度分数。没有可用 ASR 终稿时
/// [overall]、[content]、[fluency] 都为 null，[status] 说明未出分原因；
/// 此时只保留录音事实，绝不拿 0 分或封顶低分代替。
@immutable
class FollowScore {
  const FollowScore({
    required this.status,
    required this.overall,
    required this.content,
    required this.fluency,
    this.pauseScore,
    this.paceScore,
    this.expectedTokens = 0,
    this.matchedTokens = 0,
    this.exactTokens = 0,
    this.nearTokens = 0,
    this.missingTokens = 0,
    this.wrongTokens = 0,
    this.extraTokens = 0,
    this.missingWords = const <String>[],
    this.wrongWords = const <String>[],
    this.extraWords = const <String>[],
    this.speakingSeconds = 0,
    this.totalSeconds = 0,
    this.longestPause = 0,
    this.pauseCount = 0,
    this.articulationRate = 0,
    this.tipKey = 'score.tip.good',
  });

  /// 无法分析的录音（太短 / 不是 WAV）；不产生任何分数。
  const FollowScore.error(
    this.tipKey, {
    this.status = ScoreStatus.invalidAudio,
  })  : overall = null,
        content = null,
        fluency = null,
        pauseScore = null,
        paceScore = null,
        expectedTokens = 0,
        matchedTokens = 0,
        exactTokens = 0,
        nearTokens = 0,
        missingTokens = 0,
        wrongTokens = 0,
        extraTokens = 0,
        missingWords = const <String>[],
        wrongWords = const <String>[],
        extraWords = const <String>[],
        speakingSeconds = 0,
        totalSeconds = 0,
        longestPause = 0,
        pauseCount = 0,
        articulationRate = 0;

  final ScoreStatus status;

  /// 0–100 综合参考分；本次不出分时为 null。
  final int? overall;

  /// 读音对齐 0–100（ASR 终稿与目标句去声调拼音对齐的 F1）；未出分时为 null。
  final int? content;

  /// 流利节奏 0–100（停顿 / 有效发声 + 语速）；未出分时为 null。
  final int? fluency;

  /// 流利节奏的子项：停顿与有效发声占比 0–100。
  final int? pauseScore;

  /// 流利节奏的子项：语速合理性 0–100。
  final int? paceScore;

  final String tipKey;

  final int expectedTokens;
  final int matchedTokens;
  final int exactTokens;
  final int nearTokens;
  final int missingTokens;
  final int wrongTokens;
  final int extraTokens;
  final List<String> missingWords;
  final List<String> wrongWords;
  final List<String> extraWords;

  /// 能量帧判定为有效的发声秒数（录音事实）。
  final double speakingSeconds;

  /// 录音总时长（录音事实，不参与打分）。
  final double totalSeconds;

  /// 发声区间内最长的静音间隔（秒）。
  final double longestPause;

  /// 达到评分关注阈值（≥0.85 秒）的停顿次数。
  final int pauseCount;

  /// 识别音节数 ÷ 有效发声秒数；没有可用文字时为 0。
  final double articulationRate;

  bool get isScored =>
      status == ScoreStatus.scored &&
      overall != null &&
      content != null &&
      fluency != null;

  bool get isFull => isScored;
  bool get contentEvaluated => content != null;

  /// 兼容旧调用：读音对齐分（未出分时为 null，不伪装成 0）。
  int? get pronunciation => content;

  /// 兼容旧调用：整句覆盖看读音对齐分（未出分时为 null）。
  int? get integrity => content;

  /// 只有已出分的综合分才有档位；未出分时为 null。
  int? get level {
    final int? value = overall;
    if (value == null) {
      return null;
    }
    if (value >= 80) {
      return 2;
    }
    if (value >= 60) {
      return 1;
    }
    return 0;
  }

  @override
  String toString() =>
      'FollowScore(status: ${status.name}, overall: $overall, content: $content, '
      'fluency: $fluency, tip: $tipKey)';
}
