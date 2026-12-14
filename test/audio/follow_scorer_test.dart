import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/scoring/follow_score.dart';
import 'package:luyu/audio/scoring/follow_scorer.dart';
import 'package:luyu/audio/scoring/mfcc.dart';
import 'package:luyu/audio/scoring/reference_features.dart';

Float32List _tone(double seconds, double hz, {double amp = 0.2}) {
  final int n = (seconds * Mfcc.sampleRate).round();
  final Float32List out = Float32List(n);
  for (int i = 0; i < n; i++) {
    out[i] = amp * math.sin(2 * math.pi * hz * i / Mfcc.sampleRate);
  }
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

ReferenceItem _referenceOf(Float32List samples, {int syllables = 3}) {
  final ({List<Float32List> frames, Float32List energy}) m =
      Mfcc.extract(samples);
  return ReferenceItem(
    id: 'gd.test.p1',
    durationMs: (samples.length / Mfcc.sampleRate * 1000).round(),
    syllables: syllables,
    scriptId: 'test',
    text: '我们现在来到的是石油双塔',
    frames: m.frames,
    energy: m.energy,
  );
}

void main() {
  test('跟读与示范一模一样时总分很高', () {
    final Float32List tone = _tone(1.2, 220);
    final FollowScore score = FollowScorer.score(
      wavBytes: _wav(tone),
      reference: _referenceOf(tone),
    );
    expect(score.overall, greaterThanOrEqualTo(80));
    expect(score.pronunciation, greaterThanOrEqualTo(85));
    expect(score.syllables.length, 3);
  });

  test('念错/噪音的分数明显更低', () {
    final Float32List ref = _tone(1.2, 220);
    final Float32List other = _tone(1.2, 900);
    final FollowScore score = FollowScorer.score(
      wavBytes: _wav(other),
      reference: _referenceOf(ref),
    );
    expect(score.pronunciation, lessThan(60));
    expect(score.overall, lessThan(80));
  });

  test('录音太短直接给提示，不算分', () {
    final Float32List short = _tone(0.3, 220);
    final FollowScore score = FollowScorer.score(
      wavBytes: _wav(short),
      reference: _referenceOf(_tone(1.2, 220)),
    );
    expect(score.overall, 0);
    expect(score.tipKey, 'score.tooShort');
  });
}
