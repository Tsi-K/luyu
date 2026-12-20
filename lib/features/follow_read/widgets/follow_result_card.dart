import 'package:flutter/material.dart';

import '../../../audio/scoring/follow_score.dart';
import '../../../audio/scoring/follow_scorer.dart';
import '../../../audio/scoring/score_status.dart';
import '../../../audio/scoring/speech_timing.dart';
import '../../../core/app_scope.dart';
import '../../../design/widgets/score_result_card.dart';

/// 跟读结果卡：把「读音对齐 + 流利节奏」的可解释证据映射到统一结果卡。
///
/// v0.8.2 起不展示也不再计算任何声学相似 / DTW / 音色维度。没有可用 ASR
/// 终稿等未出分情况只显示 [UnscoredResultCard]：不出综合分、不显示低可信
/// 分数，只保留录音事实与可做的事，并明确指引开启识别或下载离线模型。
class FollowResultCard extends StatelessWidget {
  const FollowResultCard({
    super.key,
    required this.score,
    required this.onRetry,
    this.duration,
  });

  final FollowScore score;
  final VoidCallback onRetry;
  final Duration? duration;

  String _sec(double value) {
    final String fixed = value.toStringAsFixed(1);
    return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
  }

  Widget _unscored(BuildContext context) {
    final String kindLabel = context.t('score.kind.followUnscored');
    final double recordedSeconds = duration != null
        ? duration!.inMilliseconds / 1000
        : score.totalSeconds;
    final List<String> facts = <String>[
      if (recordedSeconds > 0)
        context.tn('score.unscored.factRecorded', <String, String>{
          's': _sec(recordedSeconds),
        }),
      if ((score.status == ScoreStatus.noTranscript ||
              score.status == ScoreStatus.noReference) &&
          score.speakingSeconds > 0)
        context.tn('score.unscored.factVoiced', <String, String>{
          's': _sec(score.speakingSeconds),
        }),
    ];
    final List<ScoreSuggestionView> suggestions = <ScoreSuggestionView>[];
    switch (score.status) {
      case ScoreStatus.noTranscript:
        suggestions.add(ScoreSuggestionView(
          title: context.t('score.unscored.downloadTitle'),
          detail: context.t('score.unscored.downloadBody'),
        ));
        suggestions.add(ScoreSuggestionView(
          title: context.t('score.unscored.practiceFollowTitle'),
          detail: context.t('score.unscored.practiceFollowBody'),
        ));
        break;
      case ScoreStatus.noReference:
        suggestions.add(ScoreSuggestionView(
          title: context.t('score.unscored.practiceFollowTitle'),
          detail: context.t('score.unscored.practiceFollowBody'),
        ));
        break;
      case ScoreStatus.silent:
      case ScoreStatus.unverifiedSpeech:
        suggestions.add(ScoreSuggestionView(
          title: context.t('score.unscored.silentTitle'),
          detail: context.t('score.unscored.silentBody'),
        ));
        suggestions.add(ScoreSuggestionView(
          title: context.t('score.unscored.practiceFollowTitle'),
          detail: context.t('score.unscored.practiceFollowBody'),
        ));
        break;
      case ScoreStatus.tooShort:
      case ScoreStatus.invalidAudio:
      case ScoreStatus.scored:
        break;
    }
    final String reason = switch (score.status) {
      ScoreStatus.noTranscript => context.t('score.unscored.followNoTranscript'),
      ScoreStatus.noReference => context.t('score.unscored.noReference'),
      ScoreStatus.silent => context.t('score.unscored.silent'),
      ScoreStatus.unverifiedSpeech =>
        context.t('score.unscored.unverifiedSpeech'),
      _ => context.t(score.tipKey),
    };
    return UnscoredResultCard(
      kindLabel: kindLabel,
      reason: reason,
      facts: facts,
      suggestions: suggestions,
      secondaryActionLabel: context.t('score.retry'),
      onSecondaryAction: onRetry,
      language: context.language,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!score.isScored) {
      return _unscored(context);
    }
    final int? overall = score.overall;
    final int? content = score.content;
    final int? fluency = score.fluency;
    if (overall == null || content == null || fluency == null) {
      return _unscored(context);
    }

    final String bandLabel;
    if (overall >= 85) {
      bandLabel = context.t('oral.auto.bandHigh');
    } else if (overall >= 70) {
      bandLabel = context.t('oral.auto.bandGood');
    } else if (overall >= 55) {
      bandLabel = context.t('oral.auto.bandKeep');
    } else {
      bandLabel = context.t('oral.auto.bandStart');
    }

    // 可信度描述的是证据是否足以支持结论，不是表现好坏：
    // 高 = 目标句识别充分且有效发声 ≥1 秒；中 = 有可用重合且录音够长；
    // 低 = 重合很少或录音过短（可能漏读，也可能是识别误差）。
    final ScoreConfidenceView confidence;
    if (content >= 85 && score.speakingSeconds >= 1.0) {
      confidence = ScoreConfidenceView(
        level: ScoreConfidenceLevel.high,
        reason: context.t('score.follow.confHigh'),
      );
    } else if (content >= 55 && score.speakingSeconds >= 0.35) {
      confidence = ScoreConfidenceView(
        level: ScoreConfidenceLevel.medium,
        reason: context.t('score.follow.confMedium'),
        tip: context.t('score.follow.confTip'),
      );
    } else {
      confidence = ScoreConfidenceView(
        level: ScoreConfidenceLevel.low,
        reason: context.t('score.follow.confLow'),
        tip: context.t('score.follow.confTip'),
      );
    }

    // 「先练这里」按加权失分 =(100 − 维度分)× 权重 比较，只在维度低于 85 时标。
    String? focusKey;
    double maxLoss = 0;
    void consider(String key, int value, int weightPercent) {
      if (value >= 85) {
        return;
      }
      final double loss = (100 - value) * weightPercent / 100;
      if (loss > maxLoss) {
        maxLoss = loss;
        focusKey = key;
      }
    }

    consider('content', content, FollowScorer.contentWeightPercent);
    consider('fluency', fluency, FollowScorer.fluencyWeightPercent);

    final String contentEvidence =
        context.tn('score.follow.evidenceContent', <String, String>{
      'exact': '${score.exactTokens}',
      'total': '${score.expectedTokens}',
      'near': '${score.nearTokens}',
      'missing': '${score.missingTokens}',
      'wrong': '${score.wrongTokens}',
      'extra': '${score.extraTokens}',
    });
    final String fluencyEvidence =
        context.tn('score.follow.evidenceFlow', <String, String>{
      's': _sec(score.speakingSeconds),
      'p': _sec(score.longestPause),
      'n': '${score.pauseCount}',
      'r': score.articulationRate > 0
          ? score.articulationRate.toStringAsFixed(1)
          : '—',
    });

    final List<ScoreDimensionView> dimensions = <ScoreDimensionView>[
      ScoreDimensionView(
        key: 'content',
        label: context.t('score.follow.content'),
        meaning: context.t('score.follow.contentMeaning'),
        value: content,
        weightLabel: '${FollowScorer.contentWeightPercent}%',
        evidence: contentEvidence,
        isFocus: focusKey == 'content',
      ),
      ScoreDimensionView(
        key: 'fluency',
        label: context.t('score.follow.fluency'),
        meaning: context.t('score.follow.flowMeaning'),
        value: fluency,
        weightLabel: '${FollowScorer.fluencyWeightPercent}%',
        evidence: fluencyEvidence,
        isFocus: focusKey == 'fluency',
      ),
    ];

    final Duration? factDuration = duration ??
        (score.totalSeconds > 0
            ? Duration(milliseconds: (score.totalSeconds * 1000).round())
            : null);
    final List<String> facts = <String>[
      if (factDuration != null && factDuration.inMilliseconds > 0)
        context.tn('oral.auto.factSpoke', <String, String>{
          's': _sec(factDuration.inMilliseconds / 1000),
        }),
    ];

    final List<ScoreSuggestionView> suggestions = <ScoreSuggestionView>[];
    void addSuggestion(String titleKey, String bodyKey,
        [Map<String, String> values = const <String, String>{}]) {
      if (suggestions.length >= 2) {
        return;
      }
      suggestions.add(ScoreSuggestionView(
        title: values.isEmpty
            ? context.t(titleKey)
            : context.tn(titleKey, values),
        detail: values.isEmpty ? context.t(bodyKey) : context.tn(bodyKey, values),
      ));
    }

    void addContent() {
      if (score.missingWords.isNotEmpty) {
        addSuggestion(
          'score.follow.suggestMissingTitle',
          'score.follow.suggestMissingBody',
          <String, String>{'words': score.missingWords.take(3).join('、')},
        );
      } else if (score.wrongWords.isNotEmpty) {
        addSuggestion(
          'score.follow.suggestWrongTitle',
          'score.follow.suggestWrongBody',
          <String, String>{'words': score.wrongWords.take(2).join('；')},
        );
      } else if (score.extraWords.isNotEmpty) {
        addSuggestion(
          'score.follow.suggestExtraTitle',
          'score.follow.suggestExtraBody',
          <String, String>{'words': score.extraWords.take(2).join('、')},
        );
      } else {
        addSuggestion(
          'score.follow.suggestMissingTitle',
          'score.follow.suggestMissingBody',
          <String, String>{'words': context.t('score.follow.wholeSentence')},
        );
      }
    }

    void addFlow() {
      final int pauseScore = score.pauseScore ?? 100;
      final int paceScore = score.paceScore ?? 100;
      final double pauseLoss =
          (100 - pauseScore) * SpeechTiming.pauseWeight;
      final double paceLoss = (100 - paceScore) * SpeechTiming.paceWeight;
      if (pauseLoss >= paceLoss && pauseLoss > 0) {
        addSuggestion(
          'score.follow.suggestPauseTitle',
          'score.follow.suggestPauseBody',
          <String, String>{'s': _sec(score.longestPause)},
        );
      } else if (score.articulationRate > SpeechTiming.fastRate) {
        addSuggestion('score.follow.suggestFastTitle',
            'score.follow.suggestFastBody');
      } else if (score.articulationRate > 0 &&
          score.articulationRate < SpeechTiming.slowRate) {
        addSuggestion('score.follow.suggestSlowTitle',
            'score.follow.suggestSlowBody');
      } else {
        addSuggestion(
          'score.follow.suggestPauseTitle',
          'score.follow.suggestPauseBody',
          <String, String>{'s': _sec(score.longestPause)},
        );
      }
    }

    // 即使流利节奏的合成得分仍 ≥85，只要观察到偏长停顿或语速离开合理区，
    // 也把具体可做的调整放进建议（不改变「先练这里」只标 <85 维度的规则）。
    final bool hasFlowIssue = score.longestPause > 1.6 ||
        (score.paceScore ?? 100) < 100;
    if (focusKey == 'content' || (focusKey == null && content < 85)) {
      addContent();
      if (fluency < 85 || hasFlowIssue) {
        addFlow();
      }
    } else if (focusKey == 'fluency') {
      addFlow();
      if (content < 85) {
        addContent();
      }
    } else if (hasFlowIssue) {
      addFlow();
    } else {
      addSuggestion(
          'score.follow.suggestGoodTitle', 'score.follow.suggestGoodBody');
    }

    return ScoreResultCard(
      kindLabel: context.t('score.kind.follow'),
      score: overall,
      bandLabel: bandLabel,
      confidence: confidence,
      dimensions: dimensions,
      facts: facts,
      suggestions: suggestions,
      footnote: context.t('score.follow.footnote'),
      language: context.language,
      secondaryActionLabel: context.t('score.retry'),
      onSecondaryAction: onRetry,
    );
  }
}
