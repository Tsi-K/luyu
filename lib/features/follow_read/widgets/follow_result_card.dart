import 'package:flutter/material.dart';

import '../../../audio/scoring/follow_score.dart';
import '../../../core/app_scope.dart';
import '../../../design/tokens.dart';
import '../../../design/widgets/app_card.dart';
import '../../../design/widgets/score_result_card.dart';

/// 跟读结果卡：把声学相似 + 端侧 ASR 读音内容 + 流利映射到统一结果卡。
///
/// 没有可用 ASR 文字时，读音内容显示「本次未测」而不是 0 分；总分封顶、
/// 可信度标低，并提示到设置下载离线模型后再测。时长只作为「说了 X 秒」
/// 的事实记录，不计分。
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

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    if (score.overall <= 0) {
      return AppCard(
        tone: AppCardTone.muted,
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                context.t(score.tipKey),
                style: context.tt.bodySmall?.copyWith(
                  color: p.inkSecondary,
                  height: 1.5,
                ),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: Text(context.t('score.retry')),
            ),
          ],
        ),
      );
    }

    final bool full = score.isFull && score.content != null;
    final int? content = score.content;
    final String kindLabel = full
        ? context.t('score.kind.follow')
        : context.t('score.kind.followAcousticOnly');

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
      bandLabel = score.overall >= 50
          ? context.t('oral.auto.bandKeep')
          : context.t('oral.auto.bandStart');
    }

    final ScoreConfidenceView confidence;
    if (!full || content == null) {
      confidence = ScoreConfidenceView(
        level: ScoreConfidenceLevel.low,
        reason: context.t('score.follow.confNoAsr'),
        tip: context.t('score.follow.confTip'),
      );
    } else if (content >= 85 &&
        score.overall >= 80 &&
        score.totalSeconds >= 1.0) {
      confidence = ScoreConfidenceView(
        level: ScoreConfidenceLevel.high,
        reason: context.t('score.follow.confHigh'),
      );
    } else if (content >= 55 && score.overall > 0) {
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

    // 最弱且低于 80 的已测维度标「先练这里」；未测的内容维不参与比较。
    String? focusKey;
    int lowest = 101;
    final Map<String, int?> values = <String, int?>{
      'content': content,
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

    final String contentEvidence = content == null
        ? context.t('score.follow.evidenceContentNotMeasured')
        : context.tn('score.follow.evidenceContent', <String, String>{
            'matched': '${score.matchedTokens}',
            'total': '${score.expectedTokens}',
            'missing': '${score.missingTokens}',
            'wrong': '${score.wrongTokens}',
            'extra': '${score.extraTokens}',
          });
    final String acousticEvidence;
    if (score.acousticReferenceMatched && score.acousticDistance != null) {
      acousticEvidence = context.tn(
        'score.follow.evidenceAcoustic',
        <String, String>{
          'd': score.acousticDistance!.toStringAsFixed(1),
          'v': '${score.acoustic}',
        },
      );
    } else {
      acousticEvidence = context.t('score.follow.evidenceAcousticNoRef');
    }
    final String fluencyEvidence = context.tn(
      'score.follow.evidenceFlow',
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
        label: context.t('score.follow.content'),
        meaning: context.t('score.follow.contentMeaning'),
        value: content,
        weightLabel: full ? '50%' : null,
        evidence: contentEvidence,
        isFocus: focusKey == 'content',
      ),
      ScoreDimensionView(
        key: 'acoustic',
        label: context.t('score.follow.acoustic'),
        meaning: context.t('score.follow.acousticMeaning'),
        value: score.acoustic,
        weightLabel: full ? '20%' : '45%',
        evidence: acousticEvidence,
        isFocus: focusKey == 'acoustic',
      ),
      ScoreDimensionView(
        key: 'fluency',
        label: context.t('score.fluency'),
        meaning: context.t('score.follow.flowMeaning'),
        value: score.fluency,
        weightLabel: full ? '30%' : '55%',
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
      if (suggestions.length >= 2) return;
      suggestions.add(ScoreSuggestionView(
        title: values.isEmpty
            ? context.t(titleKey)
            : context.tn(titleKey, values),
        detail: values.isEmpty ? context.t(bodyKey) : context.tn(bodyKey, values),
      ));
    }

    String contentWords() {
      if (score.missingWords.isNotEmpty) {
        return score.missingWords.take(3).join('、');
      }
      if (score.wrongWords.isNotEmpty) {
        return score.wrongWords.take(2).join('；');
      }
      if (score.extraWords.isNotEmpty) {
        return score.extraWords.take(2).join('、');
      }
      return context.t('score.follow.wholeSentence');
    }

    void addContent() {
      addSuggestion(
        'score.follow.suggestContentTitle',
        'score.follow.suggestContentBody',
        <String, String>{'words': contentWords()},
      );
    }

    void addAcoustic() {
      addSuggestion(
          'score.follow.suggestAcousticTitle', 'score.follow.suggestAcousticBody');
    }

    void addFlow() {
      addSuggestion('score.follow.suggestFlowTitle', 'score.follow.suggestFlowBody');
    }

    if (!full) {
      addSuggestion(
          'score.follow.suggestNoAsrTitle', 'score.follow.suggestNoAsrBody');
      if (focusKey == 'fluency' || score.longestPause > 1.6) {
        addFlow();
      } else if (score.acoustic < 70) {
        addAcoustic();
      }
    } else {
      if (focusKey == 'content' || (content != null && content < 75)) {
        addContent();
      } else if (focusKey == 'acoustic') {
        addAcoustic();
      } else if (focusKey == 'fluency') {
        addFlow();
      }
      if (focusKey != 'acoustic' && score.acoustic < 70) {
        addAcoustic();
      }
      if (focusKey != 'fluency' && score.fluency < 70) {
        addFlow();
      }
      if (focusKey != 'content' && content != null && content < 70) {
        addContent();
      }
      if (suggestions.isEmpty) {
        addSuggestion(
            'score.follow.suggestGoodTitle', 'score.follow.suggestGoodBody');
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (score.syllables.isNotEmpty) ...<Widget>[
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: <Widget>[
              for (int i = 0; i < score.syllables.length; i++)
                Container(
                  width: (i + 1) % 4 == 0 ? 14 : 10,
                  height: 10,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: (score.syllables[i] >= 80
                            ? p.primary
                            : score.syllables[i] >= 60
                                ? p.warning
                                : p.accent)
                        .withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
        ],
        ScoreResultCard(
          kindLabel: kindLabel,
          score: score.overall,
          bandLabel: bandLabel,
          confidence: confidence,
          dimensions: dimensions,
          facts: facts,
          suggestions: suggestions,
          footnote: context.t('score.follow.footnote'),
          language: context.language,
          secondaryActionLabel: context.t('score.retry'),
          onSecondaryAction: onRetry,
        ),
      ],
    );
  }
}
