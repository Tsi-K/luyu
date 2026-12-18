import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/scoring/follow_score.dart';
import 'package:luyu/audio/scoring/follow_scorer.dart';
import 'package:luyu/audio/scoring/mfcc.dart';
import 'package:luyu/audio/scoring/reference_features.dart';

const String _target = '我们现在来到的是石油双塔';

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
  final Float32List out =
      Float32List(a.length + (gap * 16000).round() + b.length);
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

ReferenceItem _referenceOf(
  Float32List samples, {
  String text = _target,
  int? durationMs,
  int syllables = 3,
}) {
  final ({List<Float32List> frames, Float32List energy}) m =
      Mfcc.extract(samples);
  return ReferenceItem(
    id: 'gd.test.p1',
    durationMs: durationMs ?? (samples.length / Mfcc.sampleRate * 1000).round(),
    syllables: syllables,
    scriptId: 'test',
    text: text,
    frames: m.frames,
    energy: m.energy,
  );
}

void main() {
  test('正确识别目标句 + 原始 MFCC 距离很大：不判 0，总分仍应合理高', () {
    final Float32List refTone = _tone(1.2, 220);
    final Float32List otherVoice = _tone(1.2, 900);
    final FollowScore score = FollowScorer.score(
      wavBytes: _wav(otherVoice),
      reference: _referenceOf(refTone),
      transcript: _target,
    );
    expect(score.mode, FollowScoreMode.full);
    expect(score.content, 100);
    // 原始 MFCC 距离大：校准后的声学相似度不应被拉到 0，但也不是满分。
    expect(score.acoustic, lessThan(85));
    expect(score.acoustic, greaterThanOrEqualTo(55));
    expect(score.acousticDistance, isNotNull);
    expect(score.acousticDistance!, greaterThan(3));
    // 旧实现此处 raw 距离会把发音/完整度都判 0、综合约 14；
    // 新口径下 ASR 命中目标句应给合理高分。
    expect(score.pronunciation, 100);
    expect(score.overall, greaterThanOrEqualTo(80));
    expect(score.tipKey, isNot('score.tip.complete'));
  });

  test('念错内容不能高分：即使声学与示范完全一致', () {
    final Float32List tone = _tone(1.2, 220);
    final FollowScore correct = FollowScorer.score(
      wavBytes: _wav(tone),
      reference: _referenceOf(tone),
      transcript: _target,
    );
    final FollowScore wrong = FollowScorer.score(
      wavBytes: _wav(tone),
      reference: _referenceOf(tone),
      transcript: '今天天气很好我们一起去吃饭',
    );
    expect(wrong.mode, FollowScoreMode.full);
    expect(wrong.acoustic, greaterThanOrEqualTo(90));
    expect(wrong.content, lessThan(50));
    expect(wrong.overall, lessThan(70));
    expect(wrong.overall, lessThan(correct.overall - 20));
    expect(wrong.wrongTokens + wrong.missingTokens, greaterThan(0));
  });

  test('同音字不算错词；漏词 / 冗余分别计数并拉低内容分', () {
    final Float32List tone = _tone(1.2, 220);
    final FollowScore homophone = FollowScorer.score(
      wavBytes: _wav(tone),
      reference: _referenceOf(tone),
      transcript: '我们现在来到的是石油双塌',
    );
    expect(homophone.content, 100);
    expect(homophone.wrongTokens, 0);

    final FollowScore missing = FollowScorer.score(
      wavBytes: _wav(tone),
      reference: _referenceOf(tone),
      transcript: '我们现在来到的是石油',
    );
    expect(missing.missingTokens, greaterThanOrEqualTo(2));
    expect(missing.missingWords, isNotEmpty);
    expect(missing.content, lessThan(95));

    final FollowScore extra = FollowScorer.score(
      wavBytes: _wav(tone),
      reference: _referenceOf(tone),
      transcript: '我们现在来到的是石油双塔真的真的真的',
    );
    expect(extra.extraTokens, greaterThanOrEqualTo(4));
    expect(extra.extraWords, isNotEmpty);
    expect(extra.content, lessThan(100));
  });

  test('无 ASR（null / 空 / 仅填充词）：内容未测不伪装成 0 发音，总分封顶', () {
    final Float32List tone = _tone(1.2, 220);
    for (final String? transcript in <String?>[null, '', '   ', '嗯嗯']) {
      final FollowScore score = FollowScorer.score(
        wavBytes: _wav(tone),
        reference: _referenceOf(tone),
        transcript: transcript,
      );
      expect(score.mode, FollowScoreMode.acousticOnly);
      expect(score.content, isNull);
      expect(score.pronunciation, isNull);
      expect(score.contentEvaluated, isFalse);
      expect(score.acoustic, greaterThanOrEqualTo(90));
      expect(score.overall, greaterThan(0));
      expect(score.overall, lessThanOrEqualTo(FollowScorer.acousticOnlyCap));
      expect(score.overall, lessThan(80));
      expect(score.tipKey, 'score.tip.noAsr');
    }
  });

  test('同一录音不同参考时长同分：durationMs 不参与公式', () {
    final Float32List tone = _tone(1.2, 220);
    final Float32List otherVoice = _tone(1.2, 900);
    final FollowScore shortRef = FollowScorer.score(
      wavBytes: _wav(otherVoice),
      reference: _referenceOf(tone, durationMs: 1200),
      transcript: _target,
    );
    final FollowScore longRef = FollowScorer.score(
      wavBytes: _wav(otherVoice),
      reference: _referenceOf(tone, durationMs: 9000),
      transcript: _target,
    );
    expect(shortRef.overall, longRef.overall);
    expect(shortRef.content, longRef.content);
    expect(shortRef.acoustic, longRef.acoustic);
    expect(shortRef.fluency, longRef.fluency);
    expect(shortRef.syllables, longRef.syllables);
  });

  test('长停顿拉低流利度与总分，已命中的内容分不变', () {
    final FollowScore continuous = FollowScorer.score(
      wavBytes: _wav(_tone(1.2, 220)),
      reference: _referenceOf(_tone(1.2, 220)),
      transcript: _target,
    );
    final FollowScore paused = FollowScorer.score(
      wavBytes: _wav(_withGap(0.6, 2.0, 0.6)),
      reference: _referenceOf(_tone(1.2, 220)),
      transcript: _target,
    );
    expect(paused.longestPause, greaterThan(1.6));
    expect(paused.pauseCount, greaterThanOrEqualTo(1));
    expect(paused.fluency, lessThan(continuous.fluency));
    expect(paused.overall, lessThan(continuous.overall));
    expect(paused.content, continuous.content);
  });

  test('原有参数化仍兼容：只传 wavBytes + reference 可降级评分；旧构造可用', () {
    final Float32List tone = _tone(1.2, 220);
    final FollowScore score = FollowScorer.score(
      wavBytes: _wav(tone),
      reference: _referenceOf(tone),
    );
    expect(score.mode, FollowScoreMode.acousticOnly);
    expect(score.content, isNull);
    expect(score.overall, greaterThan(0));
    expect(score.overall, lessThanOrEqualTo(FollowScorer.acousticOnlyCap));
    expect(score.syllables.length, 3);

    const FollowScore legacy = FollowScore(
      overall: 80,
      pronunciation: 80,
      integrity: 80,
      fluency: 80,
      syllables: <int>[80, 80, 80],
      tipKey: 'score.tip.good',
    );
    expect(legacy.content, 80);
    expect(legacy.pronunciation, 80);
    expect(legacy.acoustic, 80);
    expect(legacy.fluency, 80);
    expect(legacy.mode, FollowScoreMode.full);
    expect(legacy.level, 2);
  });

  test('录音太短或不是 WAV：直接给提示，不算分', () {
    final Float32List short = _tone(0.3, 220);
    final FollowScore score = FollowScorer.score(
      wavBytes: _wav(short),
      reference: _referenceOf(_tone(1.2, 220)),
      transcript: _target,
    );
    expect(score.overall, 0);
    expect(score.tipKey, 'score.tooShort');
    expect(score.content, isNull);
    final FollowScore bad = FollowScorer.score(
      wavBytes: Uint8List.fromList(<int>[1, 2, 3]),
      reference: _referenceOf(_tone(1.2, 220)),
      transcript: _target,
    );
    expect(bad.overall, 0);
    expect(bad.tipKey, 'score.formant');
  });

  test('全程无声：0 分并提示没检测到说话声，不伪造内容分', () {
    final FollowScore score = FollowScorer.score(
      wavBytes: _wav(Float32List(16000)),
      reference: _referenceOf(_tone(1.2, 220)),
      transcript: _target,
    );
    expect(score.overall, 0);
    expect(score.content, isNull);
    expect(score.acoustic, 0);
    expect(score.tipKey, 'score.tip.silent');
  });
}
