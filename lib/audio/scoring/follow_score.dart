import 'package:flutter/foundation.dart';

/// 跟读评分模式。
enum FollowScoreMode {
  /// 拿到了端侧 ASR 终稿：读音内容（拼音对齐）、声学相似、流利三维都参与。
  full,

  /// 无模型 / 识别失败 / 识别为空 / 识别关闭：读音内容未测（null），
  /// 只评声学相似与流利，总分封顶并标低可信，不把未测伪装成 0 分。
  acousticOnly,
}

/// 跟读评分结果；只存在于这一次练习（不落盘）。
@immutable
class FollowScore {
  const FollowScore({
    required this.overall,
    int? content,
    int? pronunciation,
    int? integrity,
    int? acoustic,
    int? fluency,
    FollowScoreMode? mode,
    this.syllables = const <int>[],
    this.tipKey = 'score.tip.good',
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
    this.acousticDistance,
    this.acousticReferenceMatched = false,
  })  : content = content ?? pronunciation ?? integrity,
        acoustic = acoustic ?? content ?? pronunciation ?? integrity ?? 0,
        fluency = fluency ?? content ?? pronunciation ?? integrity ?? 0,
        mode = mode ??
            ((content ?? pronunciation ?? integrity) != null
                ? FollowScoreMode.full
                : FollowScoreMode.acousticOnly);

  const FollowScore.error(String tipKey)
      : this(
          overall: 0,
          mode: FollowScoreMode.acousticOnly,
          tipKey: tipKey,
        );

  final int overall;

  /// 读音内容分 0–100（ASR 文字与目标句拼音对齐）；无可用 ASR 时为 null。
  final int? content;

  /// 校准后的声学相似度 0–100（DTW，带下限，不把不同嗓音直接判 0）。
  final int acoustic;

  /// 流利度 0–100：长停顿、有效发声占比、语速合理性。
  final int fluency;

  final FollowScoreMode mode;

  /// 逐音节声学相似度（校准后），用于结果卡展示薄弱音节。
  final List<int> syllables;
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
  final double speakingSeconds;
  final double totalSeconds;
  final double longestPause;
  final int pauseCount;
  final double articulationRate;
  final double? acousticDistance;
  final bool acousticReferenceMatched;

  bool get contentEvaluated => content != null;
  bool get isFull => mode == FollowScoreMode.full;

  /// 兼容旧调用：读音内容分（未测时为 null，不伪装成 0）。
  int? get pronunciation => content;

  /// 兼容旧调用：整句覆盖看内容对齐分（未测时为 null）。
  int? get integrity => content;

  int get level {
    if (overall >= 80) {
      return 2;
    }
    if (overall >= 60) {
      return 1;
    }
    return 0;
  }

  FollowScore copyWith({
    int? overall,
    int? content,
    int? acoustic,
    int? fluency,
    FollowScoreMode? mode,
    List<int>? syllables,
    String? tipKey,
  }) {
    return FollowScore(
      overall: overall ?? this.overall,
      content: content ?? this.content,
      acoustic: acoustic ?? this.acoustic,
      fluency: fluency ?? this.fluency,
      mode: mode ?? this.mode,
      syllables: syllables ?? this.syllables,
      tipKey: tipKey ?? this.tipKey,
      expectedTokens: expectedTokens,
      matchedTokens: matchedTokens,
      exactTokens: exactTokens,
      nearTokens: nearTokens,
      missingTokens: missingTokens,
      wrongTokens: wrongTokens,
      extraTokens: extraTokens,
      missingWords: missingWords,
      wrongWords: wrongWords,
      extraWords: extraWords,
      speakingSeconds: speakingSeconds,
      totalSeconds: totalSeconds,
      longestPause: longestPause,
      pauseCount: pauseCount,
      articulationRate: articulationRate,
      acousticDistance: acousticDistance,
      acousticReferenceMatched: acousticReferenceMatched,
    );
  }

  @override
  String toString() =>
      'FollowScore(overall: $overall, mode: ${mode.name}, content: $content, '
      'acoustic: $acoustic, fluency: $fluency, syllables: $syllables, '
      'tip: $tipKey)';
}
