import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/scoring/mfcc.dart';
import 'package:luyu/audio/scoring/oral_scorer.dart';
import 'package:luyu/audio/scoring/reference_features.dart';
import 'package:luyu/content/content_models.dart';

Float32List _tone(double seconds, double hz, {double amp = 0.2}) {
  final int n = (seconds * Mfcc.sampleRate).round();
  final Float32List out = Float32List(n);
  for (int i = 0; i < n; i++) {
    out[i] = amp * math.sin(2 * math.pi * hz * i / Mfcc.sampleRate);
  }
  return out;
}

Float32List _withGap(double first, double gap, double second) {
  final Float32List a = _tone(first, 220);
  final Float32List b = _tone(second, 260);
  final Float32List out = Float32List(a.length + (gap * 16000).round() + b.length);
  out.setRange(0, a.length, a);
  out.setRange(out.length - b.length, out.length, b);
  return out;
}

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
  data.setUint32(24, Mfcc.sampleRate, Endian.little);
  data.setUint32(28, Mfcc.sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (int i = 0; i < samples.length; i++) {
    data.setInt16(44 + i * 2, (samples[i] * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}

OralTask _task({
  String sampleAnswer = '我们一共三个人，两位大人一位小朋友。',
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

ReferenceItem _referenceOf(Float32List samples) {
  final ({List<Float32List> frames, Float32List energy}) m =
      Mfcc.extract(samples);
  return ReferenceItem(
    id: 'ref',
    durationMs: (samples.length / Mfcc.sampleRate * 1000).round(),
    syllables: 3,
    scriptId: 'test',
    text: '我们一共三个人',
    frames: m.frames,
    energy: m.energy,
  );
}

void main() {
  test('内容匹配 + 稳定发声：内容满分、总分高、可解释统计齐全', () {
    final OralScore score = OralScorer.score(
      wavBytes: _wav(_tone(3, 220)),
      task: _task(),
      transcript: '我们一共三个人，两位大人一位小朋友。',
    )!;
    expect(score.mode, OralScoreMode.full);
    expect(score.content, 100);
    expect(score.acoustic, greaterThanOrEqualTo(85));
    expect(score.fluency, greaterThanOrEqualTo(85));
    expect(score.overall, greaterThanOrEqualTo(90));
    expect(score.hintKey, 'oral.auto.hintGood');
    expect(score.matchedTokens, score.expectedTokens);
    expect(score.missingTokens, 0);
    expect(score.wrongTokens, 0);
    expect(score.extraTokens, 0);
    expect(score.keywordCoverage, 1.0);
    expect(score.speakingSeconds, greaterThan(2.5));
  });

  test('同音字（拼音相同）不算错词；不同音才算错词', () {
    final OralScore homophone = OralScorer.score(
      wavBytes: _wav(_tone(3, 220)),
      task: _task(),
      transcript: '我们一共三格人两位大人一位小朋友',
    )!;
    expect(homophone.content, 100);
    expect(homophone.wrongTokens, 0);
    expect(homophone.nearTokens, 0);

    final OralScore wrong = OralScorer.score(
      wavBytes: _wav(_tone(3, 220)),
      task: _task(),
      transcript: '我们一共四个人两位大人一位小朋友',
    )!;
    expect(wrong.wrongTokens, 1);
    expect(wrong.content, lessThan(100));
    expect(wrong.content, greaterThan(70));
    expect(wrong.wrongWords, isNotEmpty);
  });

  test('漏词 / 冗余分别计数并拉低内容覆盖', () {
    final OralScore missing = OralScorer.score(
      wavBytes: _wav(_tone(3, 220)),
      task: _task(sampleAnswer: '明信片两马币一张。', mustInclude: const <String>[]),
      transcript: '明信片两马币',
    )!;
    expect(missing.missingTokens, greaterThanOrEqualTo(2));
    expect(missing.missingWords.join(), contains('一'));
    expect(missing.content, lessThan(90));

    final OralScore extra = OralScorer.score(
      wavBytes: _wav(_tone(3, 220)),
      task: _task(),
      transcript: '我们一共三个人两位大人一位小朋友真的真的真的',
    )!;
    expect(extra.extraTokens, greaterThanOrEqualTo(4));
    expect(extra.extraWords, isNotEmpty);
    expect(extra.content, lessThan(100));
  });

  test('参考时长只作对照：同一录音在 targetSec 3 与 45 下同分', () {
    final OralTask shortTask = _task(targetSec: 3);
    final OralTask longTask = _task(targetSec: 45);
    final OralScore short = OralScorer.score(
      wavBytes: _wav(_tone(3, 220)),
      task: shortTask,
      transcript: '我们一共三个人，两位大人一位小朋友。',
    )!;
    final OralScore long = OralScorer.score(
      wavBytes: _wav(_tone(3, 220)),
      task: longTask,
      transcript: '我们一共三个人，两位大人一位小朋友。',
    )!;
    expect(short.overall, long.overall);
    expect(short.content, long.content);
    expect(short.acoustic, long.acoustic);
    expect(short.fluency, long.fluency);
    expect(short.targetSeconds, shortTask.targetSec);
    expect(long.targetSeconds, longTask.targetSec);
  });

  test('短而完整的回答不会因比参考示例短而低分；长而空洞的录音封顶', () {
    final OralScore shortFull = OralScorer.score(
      wavBytes: _wav(_tone(1.6, 220)),
      task: _task(targetSec: 45),
      transcript: '我们一共三个人，两位大人一位小朋友。',
    )!;
    final OralScore longEmpty = OralScorer.score(
      wavBytes: _wav(_tone(10, 220)),
      task: _task(targetSec: 45),
      transcript: null,
    )!;
    expect(shortFull.overall, greaterThanOrEqualTo(85));
    expect(longEmpty.overall, lessThanOrEqualTo(OralScorer.acousticOnlyCap));
    expect(shortFull.overall, greaterThan(longEmpty.overall + 15));
  });

  test('无模型 / 识别失败 / 空文字：只给声学参考分，内容未测且封顶', () {
    for (final String? transcript in <String?>[null, '', '   ']) {
      final OralScore score = OralScorer.score(
        wavBytes: _wav(_tone(4, 220)),
        task: _task(),
        transcript: transcript,
      )!;
      expect(score.mode, OralScoreMode.acousticOnly);
      expect(score.content, isNull);
      expect(score.contentEvaluated, isFalse);
      expect(score.overall, lessThanOrEqualTo(OralScorer.acousticOnlyCap));
      expect(score.overall, lessThan(80));
      expect(score.acoustic, greaterThan(0));
      expect(score.hintKey, 'oral.auto.hintNoAsr');
    }
  });

  test('长停顿拉低流利度与总分，不靠绝对时长扣分', () {
    final OralScore continuous = OralScorer.score(
      wavBytes: _wav(_tone(4, 220)),
      task: _task(),
      transcript: '我们一共三个人，两位大人一位小朋友。',
    )!;
    final OralScore paused = OralScorer.score(
      wavBytes: _wav(_withGap(1.2, 2.0, 1.2)),
      task: _task(),
      transcript: '我们一共三个人，两位大人一位小朋友。',
    )!;
    expect(paused.longestPause, greaterThan(1.6));
    expect(paused.pauseCount, greaterThanOrEqualTo(1));
    expect(paused.fluency, lessThan(continuous.fluency));
    expect(paused.overall, lessThan(continuous.overall));
    expect(paused.content, continuous.content);
  });

  test('语速过快/过慢通过流利度体现，并给对应提示', () {
    final OralScore fast = OralScorer.score(
      wavBytes: _wav(_tone(1.2, 220)),
      task: _task(),
      transcript: '我们一共三个人两位大人一位小朋友真的真的',
    )!;
    expect(fast.articulationRate, greaterThan(5));
    expect(fast.fluency, lessThan(100));
  });

  test('全程无声：判 0 分并提示没检测到声音', () {
    final OralScore score = OralScorer.score(
      wavBytes: _wav(Float32List(16000 * 2)),
      task: _task(),
      transcript: '我们一共三个人，两位大人一位小朋友。',
    )!;
    expect(score.overall, 0);
    expect(score.hintKey, 'oral.auto.hintSilent');
  });

  test('录音太短或不是 WAV：判为无法分析', () {
    expect(
      OralScorer.score(
        wavBytes: _wav(_tone(0.5, 220)),
        task: _task(),
        transcript: '我们一共三个人',
      ),
      isNull,
    );
    expect(
      OralScorer.score(
        wavBytes: Uint8List.fromList(<int>[1, 2, 3]),
        task: _task(),
        transcript: '我们一共三个人',
      ),
      isNull,
    );
  });

  test('讲解练习：关键词要点覆盖 + 数字 452 与「四百五十二」按拼音等价', () {
    const String sample = '国油双峰塔是吉隆坡的标志，高度 452 米，是世界最高的双塔楼。';
    final OralTask task = _task(
      type: 'guidePractice',
      sampleAnswer: sample,
      mustInclude: const <String>['标志', '452米', '世界最高双塔楼'],
      targetSec: 75,
    );
    final OralScore full = OralScorer.score(
      wavBytes: _wav(_tone(3, 220)),
      task: task,
      transcript: '国油双峰塔是吉隆坡的标志高度四百五十二米是世界最高的双塔楼',
    )!;
    expect(full.keywordCoverage, 1.0);
    expect(full.content, greaterThanOrEqualTo(95));
    expect(full.keywordsTotal, 3);
    expect(full.keywordsHit, 3);

    final OralScore missingPoint = OralScorer.score(
      wavBytes: _wav(_tone(3, 220)),
      task: task,
      transcript: '国油双峰塔在吉隆坡，很漂亮。',
    )!;
    expect(missingPoint.keywordCoverage, lessThan(0.5));
    expect(missingPoint.content, lessThan(60));
    expect(missingPoint.hintKey, 'oral.auto.hintMissing');
  });

  test('提供参考音频特征时启用 DTW 声学匹配，念错时声学分下降', () {
    final Float32List refTone = _tone(2, 220);
    final ReferenceItem ref = _referenceOf(refTone);
    final OralScore same = OralScorer.score(
      wavBytes: _wav(refTone),
      task: _task(),
      transcript: '我们一共三个人，两位大人一位小朋友。',
      reference: ref,
    )!;
    final OralScore other = OralScorer.score(
      wavBytes: _wav(_tone(2, 900)),
      task: _task(),
      transcript: '我们一共三个人，两位大人一位小朋友。',
      reference: ref,
    )!;
    expect(same.acousticReferenceMatched, isTrue);
    expect(other.acousticReferenceMatched, isTrue);
    expect(same.acoustic, greaterThanOrEqualTo(85));
    expect(other.acoustic, lessThan(same.acoustic - 20));

    final OralScore noRef = OralScorer.score(
      wavBytes: _wav(refTone),
      task: _task(),
      transcript: '我们一共三个人，两位大人一位小朋友。',
    )!;
    expect(noRef.acousticReferenceMatched, isFalse);
  });

  test('overall 折算为评分表分值', () {
    final OralScore score = OralScorer.score(
      wavBytes: _wav(_tone(3, 220)),
      task: _task(),
      transcript: '我们一共三个人，两位大人一位小朋友。',
    )!;
    expect(score.outOf(6), (score.overall * 6 / 100).round().clamp(0, 6));
    expect(score.outOf(0), 0);
  });
}
