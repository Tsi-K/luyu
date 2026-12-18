import 'package:flutter/material.dart';

import '../../../audio/scoring/oral_scorer.dart';
import '../../../core/app_scope.dart';
import '../../../design/tokens.dart';
import '../../../design/widgets/app_card.dart';
import '../../../design/widgets/score_result_card.dart';

/// 把 [OralScore] 的可解释维度、证据与建议映射到统一的结果卡。
///
/// 这里只做展示映射，不重新计算分数；时长只出现在「录音事实」里并注明不计分。
class OralResultCard extends StatelessWidget {
  const OralResultCard({
    super.key,
    required this.score,
    this.isGuide = false,
  });

  final OralScore score;
  final bool isGuide;

  String _sec(double value) {
    final String fixed = value.toStringAsFixed(1);
    return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (score.overall == 0 && score.hintKey == 'oral.auto.hintSilent') {
      return AppCard(
        tone: AppCardTone.muted,
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.mic_off_outlined, size: 18, color: p.inkMuted),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                context.t('oral.auto.hintSilent'),
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final bool full = score.isFull;
    final String kindLabel = isGuide
        ? (full
            ? context.t('oral.auto.kindGuide')
            : context.t('oral.auto.kindGuideAcousticOnly'))
        : (full
            ? context.t('oral.auto.kind')
            : context.t('oral.auto.kindAcousticOnly'));

    final String bandLabel;
    if (full) {
      if (score.overall >= 85) {
        bandLabel = context.t('oral.auto.bandHigh');
      } else if (score.overall >= 70) {
        bandLabel = context.t('oral.auto.bandGood');
      } else if (score.overall >= 55) {
        bandLabel = context.t('oral.auto.bandKeep');
      } else {
        bandLabel = context.t('oral.auto.bandStart');
      }
    } else {
      bandLabel = score.overall >= 55
          ? context.t('oral.auto.bandKeep')
          : context.t('oral.auto.bandStart');
    }

    final ScoreConfidenceView confidence;
    if (!full || score.content == null) {
      confidence = ScoreConfidenceView(
        level: ScoreConfidenceLevel.low,
        reason: context.t('oral.auto.confLow'),
        tip: context.t('oral.auto.confTip'),
      );
    } else if (score.content! >= 80 &&
        score.acoustic >= 60 &&
        score.totalSeconds >= 1.5) {
      confidence = ScoreConfidenceView(
        level: ScoreConfidenceLevel.high,
        reason: context.t('oral.auto.confHigh'),
      );
    } else {
      confidence = ScoreConfidenceView(
        level: ScoreConfidenceLevel.medium,
        reason: context.t('oral.auto.confMedium'),
        tip: context.t('oral.auto.confTip'),
      );
    }

    // 最弱且低于 80 的维度标「先练这里」；未测维度不参与比较。
    String? focusKey;
    int lowest = 101;
    final Map<String, int?> values = <String, int?>{
      'content': score.content,
      'acoustic': score.acoustic,
      'fluency': score.fluency,
    };
    values.forEach((String key, int? value) {
      if (value != null && value < lowest) {
        lowest = value;
        focusKey = key;
      }
    });
    if (lowest >= 80) {
      focusKey = null;
    }

    final String contentEvidence;
    if (score.content == null) {
      contentEvidence = context.t('oral.auto.factMode');
    } else {
      String text = context.tn('oral.auto.evidenceContent', <String, String>{
        'matched': '${score.matchedTokens}',
        'total': '${score.expectedTokens}',
        'missing': '${score.missingTokens}',
        'wrong': '${score.wrongTokens}',
        'extra': '${score.extraTokens}',
      });
      if (score.keywordsTotal > 0) {
        text +=
            ' · ${context.tn('oral.auto.factCoverage', <String, String>{'a': '${score.keywordsHit}', 'b': '${score.keywordsTotal}'})}';
      }
      contentEvidence = text;
    }

    final String acousticEvidence = score.acousticReferenceMatched
        ? context.tn('oral.auto.evidenceAcousticRef',
            <String, String>{'steady': '${score.steadiness}'})
        : context.t('oral.auto.evidenceAcousticNoRef');
    final String fluencyEvidence = context.tn(
      'oral.auto.evidenceFluency',
      <String, String>{
        's': _sec(score.speakingSeconds),
        'p': _sec(score.longestPause),
        'r': score.articulationRate > 0
            ? score.articulationRate.toStringAsFixed(1)
            : '—',
      },
    );

    final List<ScoreDimensionView> dimensions = <ScoreDimensionView>[
      ScoreDimensionView(
        key: 'content',
        label: context.t('oral.auto.content'),
        meaning: context.t('oral.auto.contentMeaning'),
        value: score.content,
        weightLabel: full ? '50%' : null,
        evidence: contentEvidence,
        isFocus: focusKey == 'content',
      ),
      ScoreDimensionView(
        key: 'acoustic',
        label: context.t('oral.auto.acoustic'),
        meaning: context.t('oral.auto.acousticMeaning'),
        value: score.acoustic,
        weightLabel: full ? '20%' : null,
        evidence: acousticEvidence,
        isFocus: focusKey == 'acoustic',
      ),
      ScoreDimensionView(
        key: 'fluency',
        label: context.t('oral.auto.fluency'),
        meaning: context.t('oral.auto.fluencyMeaning'),
        value: score.fluency,
        weightLabel: full ? '30%' : null,
        evidence: fluencyEvidence,
        isFocus: focusKey == 'fluency',
      ),
    ];

    final List<String> facts = <String>[
      context.tn('oral.auto.factSpoke',
          <String, String>{'s': _sec(score.totalSeconds)}),
      if (score.targetSeconds > 0)
        context.tn('oral.auto.factRef',
            <String, String>{'s': '${score.targetSeconds}'}),
    ];

    final List<ScoreSuggestionView> suggestions = <ScoreSuggestionView>[];
    void addSuggestion(String titleKey, String bodyKey,
        [Map<String, String> values = const <String, String>{}]) {
      if (suggestions.length >= 2) return;
      suggestions.add(ScoreSuggestionView(
        title: context.t(titleKey),
        detail: values.isEmpty
            ? context.t(bodyKey)
            : context.tn(bodyKey, values),
      ));
    }

    if (!score.contentEvaluated) {
      addSuggestion(
          'oral.auto.suggestAcousticTitle', 'oral.auto.suggestAcousticBody');
    } else if (focusKey == 'acoustic') {
      // 「先练这里」指向声学表现时，第一条建议必须对应它，而不是先提内容或停顿。
      addSuggestion('oral.auto.suggestAcousticLowTitle',
          'oral.auto.suggestAcousticLowBody');
    }
    if (score.contentEvaluated &&
        (score.content! < 75 || score.missingTokens > 0)) {
      if (score.missingWords.isNotEmpty) {
        addSuggestion(
          'oral.auto.suggestContentTitle',
          'oral.auto.suggestContentBody',
          <String, String>{
            'words': score.missingWords.take(3).join('、'),
          },
        );
      } else if (score.wrongWords.isNotEmpty) {
        addSuggestion(
          'oral.auto.suggestWrongTitle',
          'oral.auto.suggestWrongBody',
          <String, String>{
            'words': score.wrongWords.take(2).join('；'),
          },
        );
      } else if (score.extraWords.isNotEmpty) {
        addSuggestion(
          'oral.auto.suggestExtraTitle',
          'oral.auto.suggestExtraBody',
          <String, String>{
            'words': score.extraWords.take(2).join('、'),
          },
        );
      }
    }
    if (score.longestPause > 1.6) {
      addSuggestion(
        'oral.auto.suggestPauseTitle',
        'oral.auto.suggestPauseBody',
        <String, String>{'s': _sec(score.longestPause)},
      );
    }
    if (score.articulationRate > 5.6) {
      addSuggestion('oral.auto.suggestFastTitle', 'oral.auto.suggestFastBody');
    } else if (score.articulationRate > 0 && score.articulationRate < 1.1) {
      addSuggestion('oral.auto.suggestSlowTitle', 'oral.auto.suggestSlowBody');
    }
    if (score.extraWords.isNotEmpty) {
      addSuggestion(
        'oral.auto.suggestExtraTitle',
        'oral.auto.suggestExtraBody',
        <String, String>{'words': score.extraWords.take(2).join('、')},
      );
    }
    if (suggestions.isEmpty) {
      addSuggestion('oral.auto.suggestGoodTitle', 'oral.auto.suggestGoodBody');
    }

    return ScoreResultCard(
      kindLabel: kindLabel,
      score: score.overall,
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
