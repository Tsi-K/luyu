import 'package:flutter/material.dart';

import '../../../audio/scoring/oral_scorer.dart';
import '../../../audio/scoring/score_status.dart';
import '../../../audio/scoring/speech_timing.dart';
import '../../../core/app_scope.dart';
import '../../../design/widgets/score_result_card.dart';

/// 把 [OralScore] 的可解释维度、证据与建议映射到统一结果卡。
///
/// v0.8.2 只展示：内容对齐（拼音）、要点覆盖（关键词）、流利节奏（停顿 /
/// 有效发声 / 语速）。界面不再读取或展示任何声学相似、DTW、音量稳定度。
/// 未出分时只展示录音事实与可做的事，不显示数字分数或可信度标签。
class OralResultCard extends StatelessWidget {
  const OralResultCard({
    super.key,
    required this.score,
    this.isGuide = false,
    this.kindLabel,
    this.noScoreKindLabel,
  });

  final OralScore score;
  final bool isGuide;

  /// 可选的结果卡标题覆盖（例如「语音挑战 · 本机参考分」）。
  final String? kindLabel;

  /// 未出分时的标题覆盖；不传时沿用 [isGuide] 的默认标题。
  final String? noScoreKindLabel;

  String _sec(double value) {
    final String fixed = value.toStringAsFixed(1);
    return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
  }

  Widget _unscored(BuildContext context) {
    final String kindLabel = noScoreKindLabel ??
        (isGuide
            ? context.t('oral.auto.kindGuideNoScore')
            : context.t('oral.auto.kindNoScore'));
    final List<String> facts = <String>[
      if (score.totalSeconds > 0)
        context.tn('oral.auto.factSpoke', <String, String>{
          's': _sec(score.totalSeconds),
        }),
      if ((score.status == ScoreStatus.noTranscript ||
              score.status == ScoreStatus.noReference) &&
          score.speakingSeconds > 0)
        context.tn('score.unscored.factVoiced', <String, String>{
          's': _sec(score.speakingSeconds),
        }),
      if (score.status != ScoreStatus.noReference && score.targetSeconds > 0)
        context.tn('oral.auto.factRef', <String, String>{
          's': '${score.targetSeconds}',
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
          title: context.t('score.unscored.practiceOralTitle'),
          detail: context.t('score.unscored.practiceOralBody'),
        ));
        break;
      case ScoreStatus.noReference:
        suggestions.add(ScoreSuggestionView(
          title: context.t('score.unscored.practiceOralTitle'),
          detail: context.t('score.unscored.practiceOralBody'),
        ));
        break;
      case ScoreStatus.silent:
      case ScoreStatus.unverifiedSpeech:
        suggestions.add(ScoreSuggestionView(
          title: context.t('score.unscored.silentTitle'),
          detail: context.t('score.unscored.silentBody'),
        ));
        suggestions.add(ScoreSuggestionView(
          title: context.t('score.unscored.practiceOralTitle'),
          detail: context.t('score.unscored.practiceOralBody'),
        ));
        break;
      case ScoreStatus.scored:
      case ScoreStatus.tooShort:
      case ScoreStatus.invalidAudio:
        break;
    }
    final String reason = switch (score.status) {
      ScoreStatus.noTranscript => context.t('score.unscored.oralNoTranscript'),
      ScoreStatus.noReference => context.t('score.unscored.noReference'),
      ScoreStatus.silent => context.t('score.unscored.silent'),
      ScoreStatus.unverifiedSpeech =>
        context.t('score.unscored.unverifiedSpeech'),
      _ => context.t(score.hintKey),
    };
    return UnscoredResultCard(
      kindLabel: kindLabel,
      reason: reason,
      facts: facts,
      suggestions: suggestions,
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
    final int? keyPoints = score.keyPointScore;
    final bool hasKeywords = score.keywordsTotal > 0 && keyPoints != null;

    final String resolvedKindLabel = kindLabel ??
        (isGuide
            ? context.t('oral.auto.kindGuide')
            : context.t('oral.auto.kind'));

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

    // 可信度看证据是否充分，不看分数高低：
    // 高 = 内容重合充分、要点（如有）覆盖 ≥70%、有效发声 ≥1.2 秒；
    // 中 = 内容或要点有可用重合、有效发声 ≥0.5 秒；
    // 低 = 重合很少 / 录音过短，可能是漏说，也可能是识别误差。
    final ScoreConfidenceView confidence;
    final bool strongKeywords = !hasKeywords || score.keywordCoverage >= 0.70;
    final bool someEvidence =
        content >= 50 || (hasKeywords && score.keywordCoverage >= 0.50);
    if (content >= 80 && strongKeywords && score.speakingSeconds >= 1.2) {
      confidence = ScoreConfidenceView(
        level: ScoreConfidenceLevel.high,
        reason: context.t('oral.auto.confHigh'),
      );
    } else if (someEvidence && score.speakingSeconds >= 0.5) {
      confidence = ScoreConfidenceView(
        level: ScoreConfidenceLevel.medium,
        reason: context.t('oral.auto.confMedium'),
        tip: context.t('oral.auto.confTip'),
      );
    } else {
      confidence = ScoreConfidenceView(
        level: ScoreConfidenceLevel.low,
        reason: context.t('oral.auto.confLow'),
        tip: context.t('oral.auto.confTip'),
      );
    }

    // 维度按「加权失分 =(100 − 维度分)× 当前权重」排序；低于 85 才参与。
    final List<({String key, int value, int weight})> weak =
        <({String key, int value, int weight})>[];
    void addWeak(String key, int value, int weight) {
      if (value < 85 && weight > 0) {
        weak.add((key: key, value: value, weight: weight));
      }
    }

    addWeak('content', content, score.contentWeight);
    if (hasKeywords) {
      addWeak('keywords', keyPoints, score.keywordWeight);
    }
    addWeak('fluency', fluency, score.fluencyWeight);
    weak.sort((a, b) {
      final double la = (100 - a.value) * a.weight.toDouble();
      final double lb = (100 - b.value) * b.weight.toDouble();
      return lb.compareTo(la);
    });
    final String? focusKey = weak.isEmpty ? null : weak.first.key;

    final String contentEvidence =
        context.tn('oral.auto.evidenceContent', <String, String>{
      'exact': '${score.exactTokens}',
      'total': '${score.expectedTokens}',
      'near': '${score.nearTokens}',
      'missing': '${score.missingTokens}',
      'wrong': '${score.wrongTokens}',
      'extra': '${score.extraTokens}',
    });
    final String keywordEvidence = hasKeywords
        ? context.tn('oral.auto.evidenceKeywords', <String, String>{
            'hit': '${score.keywordsHit}',
            'total': '${score.keywordsTotal}',
            'pct': '${(score.keywordCoverage * 100).round()}',
          })
        : '';
    final String fluencyEvidence =
        context.tn('oral.auto.evidenceFluency', <String, String>{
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
        label: context.t('oral.auto.content'),
        meaning: context.t('oral.auto.contentMeaning'),
        value: content,
        weightLabel: '${score.contentWeight}%',
        evidence: contentEvidence,
        isFocus: focusKey == 'content',
      ),
      if (hasKeywords)
        ScoreDimensionView(
          key: 'keywords',
          label: context.t('oral.auto.keyPoints'),
          meaning: context.t('oral.auto.keyPointsMeaning'),
          value: keyPoints,
          weightLabel: '${score.keywordWeight}%',
          evidence: keywordEvidence,
          isFocus: focusKey == 'keywords',
        ),
      ScoreDimensionView(
        key: 'fluency',
        label: context.t('oral.auto.fluency'),
        meaning: context.t('oral.auto.fluencyMeaning'),
        value: fluency,
        weightLabel: '${score.fluencyWeight}%',
        evidence: fluencyEvidence,
        isFocus: focusKey == 'fluency',
      ),
    ];

    final List<String> facts = <String>[
      if (score.totalSeconds > 0)
        context.tn('oral.auto.factSpoke', <String, String>{
          's': _sec(score.totalSeconds),
        }),
      if (score.targetSeconds > 0)
        context.tn('oral.auto.factRef', <String, String>{
          's': '${score.targetSeconds}',
        }),
    ];

    final List<ScoreSuggestionView> suggestions = <ScoreSuggestionView>[];
    void addSuggestion(String titleKey, String bodyKey,
        [Map<String, String> values = const <String, String>{}]) {
      if (suggestions.length >= 2) {
        return;
      }
      suggestions.add(ScoreSuggestionView(
        title:
            values.isEmpty ? context.t(titleKey) : context.tn(titleKey, values),
        detail:
            values.isEmpty ? context.t(bodyKey) : context.tn(bodyKey, values),
      ));
    }

    void addContent() {
      if (score.missingWords.isNotEmpty) {
        addSuggestion(
          'oral.auto.suggestContentTitle',
          'oral.auto.suggestContentBody',
          <String, String>{'words': score.missingWords.take(3).join('、')},
        );
      } else if (score.wrongWords.isNotEmpty) {
        addSuggestion(
          'oral.auto.suggestWrongTitle',
          'oral.auto.suggestWrongBody',
          <String, String>{'words': score.wrongWords.take(2).join('；')},
        );
      } else if (score.extraWords.isNotEmpty) {
        addSuggestion(
          'oral.auto.suggestExtraTitle',
          'oral.auto.suggestExtraBody',
          <String, String>{'words': score.extraWords.take(2).join('、')},
        );
      } else {
        addSuggestion(
            'oral.auto.suggestCompareTitle', 'oral.auto.suggestCompareBody');
      }
    }

    void addKeywords() {
      if (score.missingKeywords.isNotEmpty) {
        addSuggestion(
          'oral.auto.suggestKeywordsTitle',
          'oral.auto.suggestKeywordsBody',
          <String, String>{'words': score.missingKeywords.take(3).join('、')},
        );
      } else {
        addSuggestion('oral.auto.suggestKeyDetailTitle',
            'oral.auto.suggestKeyDetailBody');
      }
    }

    void addFlow() {
      final int pauseScore = score.pauseScore ?? 100;
      final int paceScore = score.paceScore ?? 100;
      final double pauseLoss = (100 - pauseScore) * SpeechTiming.pauseWeight;
      final double paceLoss = (100 - paceScore) * SpeechTiming.paceWeight;
      if (pauseLoss >= paceLoss && pauseLoss > 0) {
        addSuggestion(
          'oral.auto.suggestPauseTitle',
          'oral.auto.suggestPauseBody',
          <String, String>{'s': _sec(score.longestPause)},
        );
      } else if (score.articulationRate > SpeechTiming.fastRate) {
        addSuggestion(
            'oral.auto.suggestFastTitle', 'oral.auto.suggestFastBody');
      } else if (score.articulationRate > 0 &&
          score.articulationRate < SpeechTiming.slowRate) {
        addSuggestion(
            'oral.auto.suggestSlowTitle', 'oral.auto.suggestSlowBody');
      } else {
        addSuggestion(
          'oral.auto.suggestPauseTitle',
          'oral.auto.suggestPauseBody',
          <String, String>{'s': _sec(score.longestPause)},
        );
      }
    }

    final bool hasFlowIssue = score.longestPause > 1.6 ||
        (score.pauseScore ?? 100) < 100 ||
        (score.paceScore ?? 100) < 100;
    bool addedFlow = false;
    for (final ({String key, int value, int weight}) item in weak) {
      if (suggestions.length >= 2) {
        break;
      }
      switch (item.key) {
        case 'content':
          addContent();
          break;
        case 'keywords':
          addKeywords();
          break;
        case 'fluency':
          addFlow();
          addedFlow = true;
          break;
      }
    }
    // 观察到具体节奏问题（长停顿 / 语速越界）时，即使合成流利分仍 ≥85，
    // 也在还有位置时给出一条可执行的调整建议。
    if (suggestions.length < 2 && hasFlowIssue && !addedFlow) {
      addFlow();
    }
    if (suggestions.isEmpty) {
      addSuggestion('oral.auto.suggestGoodTitle', 'oral.auto.suggestGoodBody');
    }

    return ScoreResultCard(
      kindLabel: resolvedKindLabel,
      score: overall,
      bandLabel: bandLabel,
      confidence: confidence,
      dimensions: dimensions,
      facts: facts,
      suggestions: suggestions,
      footnote: context.t('oral.auto.footnote'),
      language: context.language,
    );
  }
}
