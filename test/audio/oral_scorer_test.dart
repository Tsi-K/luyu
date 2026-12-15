import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/scoring/mfcc.dart';
import 'package:luyu/audio/scoring/oral_scorer.dart';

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

void main() {
  test('连续稳定说满目标时长：参考分高且提示保持', () {
    final OralScore score =
        OralScorer.score(wavBytes: _wav(_tone(3, 220)), targetSec: 3)!;
    expect(score.overall, greaterThanOrEqualTo(80));
    expect(score.duration, greaterThanOrEqualTo(80));
    expect(score.fluency, greaterThanOrEqualTo(80));
    expect(score.hintKey, 'oral.auto.hintGood');
  });

  test('明显短于目标：时长低、总分低、提示太短', () {
    final OralScore score =
        OralScorer.score(wavBytes: _wav(_tone(1.0, 220)), targetSec: 3)!;
    expect(score.duration, lessThan(60));
    expect(score.overall, lessThan(80));
    expect(score.hintKey, 'oral.auto.hintShort');
  });

  test('全程无声：判 0 分并提示没检测到声音', () {
    final OralScore score = OralScorer.score(
      wavBytes: _wav(Float32List(16000 * 2)),
      targetSec: 3,
    )!;
    expect(score.overall, 0);
    expect(score.hintKey, 'oral.auto.hintSilent');
  });

  test('录音太短或不是 WAV：判为无法分析', () {
    expect(
      OralScorer.score(wavBytes: _wav(_tone(0.5, 220)), targetSec: 3),
      isNull,
    );
    expect(
      OralScorer.score(
        wavBytes: Uint8List.fromList(<int>[1, 2, 3]),
        targetSec: 3,
      ),
      isNull,
    );
  });

  test('overall 折算为评分表分值', () {
    const OralScore score = OralScore(
      overall: 80,
      duration: 80,
      fluency: 80,
      steadiness: 80,
      speakingSeconds: 4,
      longestPause: 0,
      hintKey: 'oral.auto.hintGood',
    );
    expect(score.outOf(6), 5);
    expect(score.outOf(0), 0);
  });
}
