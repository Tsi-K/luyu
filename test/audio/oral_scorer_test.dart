import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/scoring/oral_scorer.dart';
import 'package:luyu/audio/scoring/score_status.dart';
import 'package:luyu/audio/scoring/speech_energy.dart';
import 'package:luyu/content/content_models.dart';

Float32List _tone(double seconds, double hz, {double amp = 0.2}) {
  final int n = (seconds * SpeechEnergy.sampleRate).round();
  final Float32List out = Float32List(n);
  for (int i = 0; i < n; i++) {
    out[i] = amp * math.sin(2 * math.pi * hz * i / SpeechEnergy.sampleRate);
  }
  return out;
}

Float32List _withGap(double first, double gap, double second) {
  final Float32List a = _tone(first, 220);
  final Float32List b = _tone(second, 260);
  final Float32List out =
      Float32List(a.length + (gap * 16000).round() + b.length);
  out.setRange(0, a.length, a);
  out.setRange(out.length - b.length, out.length, b);
  return out;
}

Float32List _silence(double seconds) =>
    Float32List((seconds * SpeechEnergy.sampleRate).round());

/// 合成 16-bit PCM WAV，跟 App 录出来的格式一致。
Uint8List _wav(Float32List samples) {
  final ByteData data = ByteData(44 + samples.length * 2);
  void str(int o, String s) {
    for (int i = 0; i < s.length; i++) {
      data.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, SpeechEnergy.sampleRate, Endian.little);
  data.setUint32(28, SpeechEnergy.sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (int i = 0; i < samples.length; i++) {
    data.setInt16(44 + i * 2, (samples[i] * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}

const String _answer = '我们一共三个人，两位大人一位小朋友。';

OralTask _task({
  String sampleAnswer = _answer,
  List<String> mustInclude = const <String>['三个人'],
  int targetSec = 45,
  String type = 'randomQa',
}) {
  return OralTask(
    id: 'test.task',
    type: type,
    order: 1,
    prompt: const L10n(zh: '请问您几位？'),
    sampleAnswer: sampleAnswer,
    mustInclude: mustInclude,
    targetSec: targetSec,
  );
}

void main() {
  test('全对 + 要点全中 + 节奏正常：三维满分，权重 45 / 25 / 30', () {
    final OralScore score = OralScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      task: _task(),
      transcript: _answer,
    )!;
    expect(score.status, ScoreStatus.scored);
    expect(score.isScored, isTrue);
    expect(score.content, 100);
    expect(score.keyPointScore, 100);
    expect(score.fluency, 100);
    expect(score.pauseScore, 100);
    expect(score.paceScore, 100);
    expect(score.contentWeight, 45);
    expect(score.keywordWeight, 25);
    expect(score.fluencyWeight, 30);
    expect(score.overall, 100);
    expect(score.articulationRate, closeTo(16 / 3.98, 0.15));
    expect(score.hintKey, 'oral.auto.hintGood');
    expect(score.matchedTokens, score.expectedTokens);
    expect(score.missingTokens, 0);
    expect(score.wrongTokens, 0);
    expect(score.extraTokens, 0);
    expect(score.keywordCoverage, 1.0);
    expect(score.keywordsTotal, 1);
    expect(score.keywordsHit, 1);
    expect(score.missingKeywords, isEmpty);
    expect(score.speakingSeconds, greaterThan(3.8));
    expect(score.outOf(6), 6);
  });

  test('同音字不算错；近音按 0.6 计；不同音计错词并拉低内容对齐', () {
    final OralScore homophone = OralScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      task: _task(),
      transcript: '我们一共三格人两位大人一位小朋友',
    )!;
    expect(homophone.content, 100);
    expect(homophone.wrongTokens, 0);
    expect(homophone.nearTokens, 0);
    expect(homophone.keyPointScore, 100);

    final OralScore near = OralScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      task: _task(),
      transcript: '我们一共上个人两位大人一位小朋友',
    )!;
    expect(near.nearTokens, 1);
    expect(near.wrongTokens, 0);
    expect(near.content, 98); // (15 + 0.6) / 16 = 0.975
    expect(near.keywordsHit, 1); // 要点覆盖 0.6 + 1 + 1 → 87%
    expect(near.keyPointScore, 87);
    expect(near.overall, 96);

    final OralScore wrong = OralScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      task: _task(),
      transcript: '我们一共四个人两位大人一位小朋友',
    )!;
    expect(wrong.wrongTokens, 1);
    expect(wrong.content, 94); // 15 / 16 → 0.9375
    expect(wrong.keywordsHit, 0);
    expect(wrong.keyPointScore, 67);
    expect(wrong.missingKeywords, <String>['三个人']);
    expect(wrong.overall, 89); // .45×94 + .25×67 + .30×100
    expect(wrong.wrongWords, isNotEmpty);
    expect(wrong.hintKey, 'oral.auto.hintPoints');
  });

  test('漏词 / 冗余分别计数；无要点题只用内容 65% + 节奏 35%', () {
    final OralTask noKeywords =
        _task(sampleAnswer: '明信片两马币一张。', mustInclude: const <String>[]);
    final OralScore missing = OralScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      task: noKeywords,
      transcript: '明信片两马币',
    )!;
    expect(missing.missingTokens, 2);
    expect(missing.missingWords.join(), contains('一张'));
    expect(missing.content, 86); // precision 1, recall 6/8 → F1 6/7
    expect(missing.keywordsTotal, 0);
    expect(missing.keywordCoverage, 0);
    expect(missing.keyPointScore, isNull);
    expect(missing.contentWeight, 65);
    expect(missing.keywordWeight, 0);
    expect(missing.fluencyWeight, 35);
    expect(missing.fluency, 100);
    expect(missing.overall, 91); // .65×86 + .35×100

    final OralScore extra = OralScorer.score(
      wavBytes: _wav(_tone(6.0, 220)),
      task: _task(),
      transcript: '$_answer真的真的真的真的',
    )!;
    expect(extra.extraTokens, 8);
    expect(extra.extraWords, isNotEmpty);
    expect(extra.missingTokens, 0);
    expect(extra.wrongTokens, 0);
    expect(extra.content, 80); // precision 16/24, recall 1 → F1 .8
    expect(extra.keyPointScore, 100);
    expect(extra.overall, 91); // .45×80 + .25×100 + .30×100
    expect(extra.hintKey, 'oral.auto.hintExtra');
  });

  test('要点覆盖单独计分：只覆盖部分关键词时列出缺失要点；无要点不造要点分', () {
    const String sample = '国油双峰塔是吉隆坡的标志，高度 452 米，是世界最高双塔楼；观景台可以看城市夜景。';
    final OralTask task = _task(
      type: 'guidePractice',
      sampleAnswer: sample,
      mustInclude: const <String>['标志', '452米', '世界最高双塔楼', '观景台', '城市夜景'],
      targetSec: 75,
    );
    final OralScore full = OralScorer.score(
      wavBytes: _wav(_tone(10.0, 220)),
      task: task,
      transcript: '国油双峰塔是吉隆坡的标志高度四百五十二米是世界最高双塔楼观景台可以看城市夜景',
    )!;
    expect(full.content, 100);
    expect(full.keywordCoverage, 1.0);
    expect(full.keyPointScore, 100);
    expect(full.keywordsTotal, 5);
    expect(full.keywordsHit, 5);
    expect(full.missingKeywords, isEmpty);
    expect(full.overall, 100);

    final OralScore partial = OralScorer.score(
      wavBytes: _wav(_tone(5.0, 220)),
      task: task,
      transcript: '国油双峰塔是吉隆坡的标志高度四百五十二米是世界最高双塔楼',
    )!;
    expect(partial.content, lessThan(100));
    expect(partial.content, greaterThan(75));
    expect(partial.keywordCoverage, closeTo(0.69, 0.01));
    expect(partial.keyPointScore, 69);
    expect(partial.keywordsHit, 3);
    expect(partial.missingKeywords, <String>['观景台', '城市夜景']);
    expect(partial.keywordsTotal, 5);
    expect(
      partial.overall,
      ((45 * partial.content! +
                  25 * partial.keyPointScore! +
                  30 * partial.fluency!) /
              100)
          .round(),
    );
    expect(partial.overall, lessThan(full.overall!));
    expect(partial.hintKey, 'oral.auto.hintPoints');

    final OralScore missingPoint = OralScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      task: task,
      transcript: '国油双峰塔在吉隆坡，很漂亮。',
    )!;
    expect(missingPoint.keywordCoverage, lessThan(0.5));
    expect(missingPoint.keyPointScore, lessThan(50));
    expect(missingPoint.keywordsHit, 0);
    expect(missingPoint.missingKeywords.length, 5);
    expect(missingPoint.content, lessThan(60));
  });

  test('参考时长只作对照：同一录音在 targetSec 3 与 45 下同分', () {
    final OralTask shortTask = _task(targetSec: 3);
    final OralTask longTask = _task(targetSec: 45);
    final OralScore short = OralScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      task: shortTask,
      transcript: _answer,
    )!;
    final OralScore long = OralScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      task: longTask,
      transcript: _answer,
    )!;
    expect(short.overall, long.overall);
    expect(short.content, long.content);
    expect(short.keyPointScore, long.keyPointScore);
    expect(short.fluency, long.fluency);
    expect(short.targetSeconds, shortTask.targetSec);
    expect(long.targetSeconds, longTask.targetSec);
  });

  test('短而完整的回答不会因比示例短而低分；长而无文字不出分、不封顶伪低分', () {
    final OralScore shortFull = OralScorer.score(
      wavBytes: _wav(_tone(1.6, 220)),
      task: _task(targetSec: 45),
      transcript: _answer,
    )!;
    final OralScore longEmpty = OralScorer.score(
      wavBytes: _wav(_tone(10.0, 220)),
      task: _task(targetSec: 45),
      transcript: null,
    )!;
    expect(shortFull.isScored, isTrue);
    expect(shortFull.content, 100);
    expect(shortFull.keyPointScore, 100);
    expect(shortFull.overall, greaterThanOrEqualTo(85));
    expect(shortFull.overall, 93); // .45×100 + .25×100 + .30×77
    expect(longEmpty.status, ScoreStatus.noTranscript);
    expect(longEmpty.isScored, isFalse);
    expect(longEmpty.overall, isNull);
    expect(longEmpty.content, isNull);
    expect(longEmpty.keyPointScore, isNull);
    expect(longEmpty.fluency, isNull);
    expect(longEmpty.speakingSeconds, greaterThan(9.5));
    expect(() => longEmpty.outOf(6), throwsStateError);
  });

  test('无模型 / 识别失败 / 空文字 / 只有语气词：不出分且各维为 null', () {
    for (final String? transcript in <String?>[null, '', '   ', '嗯嗯', '啊，呃']) {
      final OralScore score = OralScorer.score(
        wavBytes: _wav(_tone(4.0, 220)),
        task: _task(),
        transcript: transcript,
      )!;
      expect(score.status, ScoreStatus.noTranscript);
      expect(score.isScored, isFalse);
      expect(score.overall, isNull);
      expect(score.content, isNull);
      expect(score.keyPointScore, isNull);
      expect(score.fluency, isNull);
      expect(score.pauseScore, isNull);
      expect(score.paceScore, isNull);
      expect(score.contentEvaluated, isFalse);
      expect(score.matchedTokens, 0);
      expect(score.keywordCoverage, 0);
      expect(score.keywordsHit, 0);
      expect(score.missingKeywords, isEmpty);
      expect(score.speakingSeconds, greaterThan(3.5));
      expect(score.totalSeconds, closeTo(4.0, 0.02));
      expect(score.targetSeconds, 45);
      expect(score.hintKey, 'oral.auto.hintNoAsr');
      expect(() => score.outOf(6), throwsStateError);
    }
  });

  test('有识别文字但录音能量不足：status=unverifiedSpeech，不称没有检测到说话声', () {
    final OralScore score = OralScorer.score(
      wavBytes: _wav(_silence(2.0)),
      task: _task(),
      transcript: _answer,
    )!;
    expect(score.status, ScoreStatus.unverifiedSpeech);
    expect(score.isScored, isFalse);
    expect(score.overall, isNull);
    expect(score.content, isNull);
    expect(score.keyPointScore, isNull);
    expect(score.fluency, isNull);
    expect(score.speakingSeconds, 0);
    expect(score.totalSeconds, closeTo(2.0, 0.02));
    expect(score.hintKey, 'oral.auto.hintUnverifiedSpeech');
    expect(() => score.outOf(6), throwsStateError);
  });

  test('全程无声且没有识别文字：status=silent，不出分也不伪造结果', () {
    for (final String? transcript in <String?>[null, '', '嗯嗯']) {
      final OralScore score = OralScorer.score(
        wavBytes: _wav(_silence(2.0)),
        task: _task(),
        transcript: transcript,
      )!;
      expect(score.status, ScoreStatus.silent);
      expect(score.isScored, isFalse);
      expect(score.overall, isNull);
      expect(score.speakingSeconds, 0);
      expect(score.hintKey, 'oral.auto.hintSilent');
    }
  });

  test('小声但真实的声音：原始 PCM 能量能识别低音量语音并正常出分', () {
    // amp=0.02（峰值约 -34 dBFS）：旧预加重 220Hz 后低于 -5 会被误判无声；
    // 它与 ASR 的原始峰值静音门限（0.016）一致，应能正常分析节奏。
    final OralScore score = OralScorer.score(
      wavBytes: _wav(_tone(4.0, 220, amp: 0.02)),
      task: _task(),
      transcript: _answer,
    )!;
    expect(score.status, ScoreStatus.scored);
    expect(score.isScored, isTrue);
    expect(score.content, 100);
    expect(score.fluency, 100);
    expect(score.speakingSeconds, greaterThan(3.7));
    expect(score.overall, 100);
  });

  test('录音太短或不是 WAV：返回 null，不形成评分', () {
    expect(
      OralScorer.score(
        wavBytes: _wav(_tone(0.5, 220)),
        task: _task(),
        transcript: _answer,
      ),
      isNull,
    );
    expect(
      OralScorer.score(
        wavBytes: Uint8List.fromList(<int>[1, 2, 3]),
        task: _task(),
        transcript: _answer,
      ),
      isNull,
    );
  });

  test('长停顿与过长停顿占比拉低流利节奏与总分，读音内容与要点分不变', () {
    final OralScore continuous = OralScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      task: _task(),
      transcript: _answer,
    )!;
    final OralScore paused = OralScorer.score(
      wavBytes: _wav(_withGap(2.0, 4.0, 2.0)),
      task: _task(),
      transcript: _answer,
    )!;
    expect(continuous.fluency, 100);
    expect(continuous.overall, 100);
    expect(paused.longestPause, greaterThan(3.5));
    expect(paused.pauseCount, 1);
    expect(paused.pauseScore, lessThan(continuous.pauseScore!));
    expect(paused.fluency, lessThan(continuous.fluency!));
    expect(paused.overall, lessThan(continuous.overall!));
    expect(paused.content, continuous.content);
    expect(paused.keyPointScore, continuous.keyPointScore);
    expect(paused.hintKey, 'oral.auto.hintPause');
  });

  test('语速过快 / 过慢通过节奏分体现，并给出对应原因', () {
    final OralScore fast = OralScorer.score(
      wavBytes: _wav(_tone(1.2, 220)),
      task: _task(),
      transcript: _answer,
    )!;
    expect(fast.articulationRate, greaterThan(4.8));
    expect(fast.paceScore, lessThan(100));
    expect(fast.fluency, lessThan(100));
    expect(fast.content, 100);
    expect(fast.hintKey, 'oral.auto.hintFast');

    final OralScore slow = OralScorer.score(
      wavBytes: _wav(_tone(40.0, 220)),
      task: _task(),
      transcript: _answer,
    )!;
    expect(slow.articulationRate, lessThan(1.3));
    expect(slow.paceScore, lessThan(100));
    expect(slow.fluency, lessThan(100));
    expect(slow.content, 100);
    expect(slow.hintKey, 'oral.auto.hintSlow');
  });

  test('有识别文字但题目没有参考示例与要点：不出分，不伪造内容分', () {
    final OralScore score = OralScorer.score(
      wavBytes: _wav(_tone(3.0, 220)),
      task: _task(sampleAnswer: '', mustInclude: const <String>[]),
      transcript: _answer,
    )!;
    expect(score.status, ScoreStatus.noReference);
    expect(score.isScored, isFalse);
    expect(score.overall, isNull);
    expect(score.content, isNull);
    expect(score.fluency, isNull);
    expect(score.hintKey, 'oral.auto.hintNoReference');
    expect(() => score.outOf(6), throwsStateError);
  });
}
