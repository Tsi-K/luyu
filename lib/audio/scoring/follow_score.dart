import 'package:flutter/foundation.dart';

/// 跟读评分结果；只存在于这一次练习（不落盘）。
@immutable
class FollowScore {
  const FollowScore({
    required this.overall,
    required this.pronunciation,
    required this.integrity,
    required this.fluency,
    required this.syllables,
    required this.tipKey,
  });

  const FollowScore.error(this.tipKey)
      : overall = 0,
        pronunciation = 0,
        integrity = 0,
        fluency = 0,
        syllables = const <int>[];

  final int overall;
  final int pronunciation;
  final int integrity;
  final int fluency;
  final List<int> syllables;
  final String tipKey;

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
    int? pronunciation,
    int? integrity,
    int? fluency,
    List<int>? syllables,
    String? tipKey,
  }) {
    return FollowScore(
      overall: overall ?? this.overall,
      pronunciation: pronunciation ?? this.pronunciation,
      integrity: integrity ?? this.integrity,
      fluency: fluency ?? this.fluency,
      syllables: syllables ?? this.syllables,
      tipKey: tipKey ?? this.tipKey,
    );
  }

  @override
  String toString() => 'FollowScore(overall: $overall, pron: $pronunciation, '
      'integ: $integrity, flu: $fluency, syllables: $syllables, tip: $tipKey)';
}
