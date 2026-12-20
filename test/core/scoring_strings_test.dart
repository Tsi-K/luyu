import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/strings.dart';

void main() {
  const List<String> scoringKeys = <String>[
    'settings.recognitionHint',
    'score.tip.good',
    'score.tip.complete',
    'score.tip.syllable',
    'score.tip.extra',
    'score.tip.fast',
    'score.tip.slow',
    'score.tip.pause',
    'score.tip.noAsr',
    'score.tip.noReference',
    'score.tip.silent',
    'score.tip.unverifiedSpeech',
    'score.kind.follow',
    'score.kind.followUnscored',
    'score.follow.content',
    'score.follow.fluency',
    'score.follow.contentMeaning',
    'score.follow.flowMeaning',
    'score.follow.confHigh',
    'score.follow.confMedium',
    'score.follow.confLow',
    'score.follow.confTip',
    'score.follow.evidenceContent',
    'score.follow.evidenceFlow',
    'score.follow.suggestMissingTitle',
    'score.follow.suggestMissingBody',
    'score.follow.suggestWrongTitle',
    'score.follow.suggestWrongBody',
    'score.follow.suggestExtraTitle',
    'score.follow.suggestExtraBody',
    'score.follow.suggestPauseTitle',
    'score.follow.suggestPauseBody',
    'score.follow.suggestFastTitle',
    'score.follow.suggestFastBody',
    'score.follow.suggestSlowTitle',
    'score.follow.suggestSlowBody',
    'score.follow.suggestGoodTitle',
    'score.follow.suggestGoodBody',
    'score.follow.wholeSentence',
    'score.follow.footnote',
    'score.unscored.factRecorded',
    'score.unscored.factVoiced',
    'score.unscored.followNoTranscript',
    'score.unscored.oralNoTranscript',
    'score.unscored.noReference',
    'score.unscored.silent',
    'score.unscored.unverifiedSpeech',
    'score.unscored.downloadTitle',
    'score.unscored.downloadBody',
    'score.unscored.silentTitle',
    'score.unscored.silentBody',
    'score.unscored.practiceFollowTitle',
    'score.unscored.practiceFollowBody',
    'score.unscored.practiceOralTitle',
    'score.unscored.practiceOralBody',
    'oral.auto.hintGood',
    'oral.auto.hintNoAsr',
    'oral.auto.hintNoReference',
    'oral.auto.hintSilent',
    'oral.auto.hintUnverifiedSpeech',
    'oral.auto.hintMissing',
    'oral.auto.hintWrong',
    'oral.auto.hintExtra',
    'oral.auto.hintPoints',
    'oral.auto.hintPause',
    'oral.auto.hintFast',
    'oral.auto.hintSlow',
    'oral.auto.content',
    'oral.auto.keyPoints',
    'oral.auto.fluency',
    'oral.auto.contentMeaning',
    'oral.auto.keyPointsMeaning',
    'oral.auto.fluencyMeaning',
    'oral.auto.kind',
    'oral.auto.kindNoScore',
    'oral.auto.kindGuide',
    'oral.auto.kindGuideNoScore',
    'oral.auto.notScoredSummary',
    'oral.auto.bandHigh',
    'oral.auto.bandGood',
    'oral.auto.bandKeep',
    'oral.auto.bandStart',
    'oral.auto.confHigh',
    'oral.auto.confMedium',
    'oral.auto.confLow',
    'oral.auto.confTip',
    'oral.auto.factSpoke',
    'oral.auto.factRef',
    'oral.auto.evidenceContent',
    'oral.auto.evidenceKeywords',
    'oral.auto.evidenceFluency',
    'oral.auto.suggestContentTitle',
    'oral.auto.suggestContentBody',
    'oral.auto.suggestKeywordsTitle',
    'oral.auto.suggestKeywordsBody',
    'oral.auto.suggestKeyDetailTitle',
    'oral.auto.suggestKeyDetailBody',
    'oral.auto.suggestWrongTitle',
    'oral.auto.suggestWrongBody',
    'oral.auto.suggestPauseTitle',
    'oral.auto.suggestPauseBody',
    'oral.auto.suggestFastTitle',
    'oral.auto.suggestFastBody',
    'oral.auto.suggestSlowTitle',
    'oral.auto.suggestSlowBody',
    'oral.auto.suggestExtraTitle',
    'oral.auto.suggestExtraBody',
    'oral.auto.suggestCompareTitle',
    'oral.auto.suggestCompareBody',
    'oral.auto.suggestGoodTitle',
    'oral.auto.suggestGoodBody',
    'oral.auto.footnote',
  ];

  test('评分与未出分文案：中 / 英 / 马来三语齐全且非空', () {
    for (final String key in scoringKeys) {
      final List<String>? values = kStrings[key];
      expect(values, isNotNull, reason: 'missing $key');
      expect(values!.length, 3, reason: '$key must have 3 languages');
      for (int i = 0; i < 3; i++) {
        expect(values[i].trim(), isNotEmpty, reason: '$key[$i] is empty');
      }
      expect(
        RegExp(r'\{[a-zA-Z]+\}')
            .allMatches(values[0])
            .map((Match m) => m[0])
            .toSet(),
        RegExp(r'\{[a-zA-Z]+\}')
            .allMatches(values[1])
            .map((Match m) => m[0])
            .toSet(),
        reason: '$key placeholders zh/en differ',
      );
      expect(
        RegExp(r'\{[a-zA-Z]+\}')
            .allMatches(values[0])
            .map((Match m) => m[0])
            .toSet(),
        RegExp(r'\{[a-zA-Z]+\}')
            .allMatches(values[2])
            .map((Match m) => m[0])
            .toSet(),
        reason: '$key placeholders zh/ms differ',
      );
    }
  });

  test('旧的声学维度、仅声学降级与封顶文案已从三语表移除', () {
    for (final String removed in <String>[
      'score.follow.acoustic',
      'score.follow.acousticMeaning',
      'score.follow.evidenceAcoustic',
      'score.follow.evidenceAcousticNoRef',
      'score.follow.suggestAcousticTitle',
      'score.follow.suggestAcousticBody',
      'score.kind.followAcousticOnly',
      'score.follow.confNoAsr',
      'oral.auto.acoustic',
      'oral.auto.acousticMeaning',
      'oral.auto.evidenceAcousticRef',
      'oral.auto.evidenceAcousticNoRef',
      'oral.auto.suggestAcousticTitle',
      'oral.auto.suggestAcousticBody',
      'oral.auto.suggestAcousticLowTitle',
      'oral.auto.suggestAcousticLowBody',
      'oral.auto.kindAcousticOnly',
      'oral.auto.kindGuideAcousticOnly',
      'oral.auto.steadiness',
    ]) {
      expect(kStrings.containsKey(removed), isFalse,
          reason: '$removed should be removed');
    }
  });
}
