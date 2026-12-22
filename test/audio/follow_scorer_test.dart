import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/audio/scoring/follow_score.dart';
import 'package:lvyu/audio/scoring/follow_scorer.dart';
import 'package:lvyu/audio/scoring/score_status.dart';
import 'package:lvyu/audio/scoring/speech_energy.dart';

const String _target = '我们现在来到的是石油双塔';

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

void main() {
  test('正确读出目标句：综合分严格按读音对齐 70% + 流利节奏 30% 计算', () {
    final FollowScore score = FollowScorer.score(
      wavBytes: _wav(_tone(1.2, 900)),
      targetText: _target,
      transcript: _target,
    );
    expect(score.status, ScoreStatus.scored);
    expect(score.isScored, isTrue);
    expect(score.content, 100);
    expect(score.expectedTokens, 12);
    expect(score.exactTokens, 12);
    expect(score.nearTokens, 0);
    expect(score.matchedTokens, 12);
    expect(score.pauseScore, 100);
    // 合成音 1.2 秒读完 12 字，语速约 10 音节/秒：语速分落到下限 35。
    expect(score.paceScore, 35);
    expect(score.fluency, 77); // 0.65 × 100 + 0.35 × 35 = 77.25
    expect(score.overall, 93); // 0.70 × 100 + 0.30 × 77 = 93.1
    expect(score.tipKey, 'score.tip.fast');
  });

  test('音高 / 音色不同不再影响分数：同样的文字与节奏得分完全相同', () {
    final FollowScore lowVoice = FollowScorer.score(
      wavBytes: _wav(_tone(3.0, 180)),
      targetText: _target,
      transcript: _target,
    );
    final FollowScore highVoice = FollowScorer.score(
      wavBytes: _wav(_tone(3.0, 1100, amp: 0.14)),
      targetText: _target,
      transcript: _target,
    );
    expect(lowVoice.isScored, isTrue);
    expect(highVoice.isScored, isTrue);
    expect(highVoice.overall, lowVoice.overall);
    expect(highVoice.content, lowVoice.content);
    expect(highVoice.fluency, lowVoice.fluency);
    expect(highVoice.pauseScore, lowVoice.pauseScore);
    expect(highVoice.paceScore, lowVoice.paceScore);
    expect(lowVoice.overall, 100);
  });

  test('念错内容不能高分：即使节奏满分，读音对齐低时总分仍低', () {
    final FollowScore correct = FollowScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      targetText: _target,
      transcript: _target,
    );
    final FollowScore wrong = FollowScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      targetText: _target,
      transcript: '今天天气很好我们一起去吃饭',
    );
    expect(correct.overall, 100);
    expect(wrong.status, ScoreStatus.scored);
    expect(wrong.fluency, 100);
    expect(wrong.content, lessThan(20));
    expect(wrong.overall, lessThan(45));
    expect(wrong.overall!, lessThan(correct.overall! - 50));
    expect(wrong.wrongTokens + wrong.missingTokens + wrong.extraTokens,
        greaterThan(0));
  });

  test('同音字不算错；近音部分计分；漏 / 错 / 多分别计数并拉低读音对齐分', () {
    final FollowScore homophone = FollowScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      targetText: _target,
      transcript: '我们现在来到的是石由双塌',
    );
    expect(homophone.content, 100);
    expect(homophone.wrongTokens, 0);
    expect(homophone.nearTokens, 0);
    expect(homophone.overall, 100);

    final FollowScore near = FollowScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      targetText: _target,
      transcript: '我们现在来到的是石油算塔',
    );
    expect(near.exactTokens, 11);
    expect(near.nearTokens, 1);
    expect(near.matchedTokens, 12);
    expect(near.wrongTokens, 0);
    expect(near.content, 97); // F1 = (11 + 0.6) / 12
    expect(near.content!, lessThan(homophone.content!));
    expect(near.overall, 98); // 0.70 × 97 + 0.30 × 100

    final FollowScore missing = FollowScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      targetText: _target,
      transcript: '我们现在来到的是石油',
    );
    expect(missing.missingTokens, 2);
    expect(missing.missingWords.join(), contains('双塔'));
    expect(missing.content, 91); // precision 1, recall 10/12 → F1 0.909
    expect(missing.overall, 94);

    final FollowScore extra = FollowScorer.score(
      wavBytes: _wav(_tone(4.0, 220)),
      targetText: _target,
      transcript: '我们现在来到的是石油双塔真的真的真的',
    );
    expect(extra.extraTokens, 6);
    expect(extra.extraWords, isNotEmpty);
    expect(extra.missingTokens, 0);
    expect(extra.wrongTokens, 0);
    expect(extra.content, 80); // precision 12/18, recall 1 → F1 0.8
    expect(extra.overall, 86);
  });

  test('无 ASR（null / 空 / 空白 / 仅语气词）：不出分，保留发声事实并提示下载模型', () {
    final Float32List tone = _tone(2.4, 220);
    for (final String? transcript in <String?>[null, '', '   ', '嗯嗯', '啊，呃']) {
      final FollowScore score = FollowScorer.score(
        wavBytes: _wav(tone),
        targetText: _target,
        transcript: transcript,
      );
      expect(score.status, ScoreStatus.noTranscript);
      expect(score.isScored, isFalse);
      expect(score.overall, isNull);
      expect(score.content, isNull);
      expect(score.fluency, isNull);
      expect(score.pauseScore, isNull);
      expect(score.paceScore, isNull);
      expect(score.pronunciation, isNull);
      expect(score.integrity, isNull);
      expect(score.level, isNull);
      expect(score.contentEvaluated, isFalse);
      expect(score.matchedTokens, 0);
      expect(score.expectedTokens, 12);
      expect(score.speakingSeconds, greaterThan(2.0));
      expect(score.totalSeconds, closeTo(2.4, 0.02));
      expect(score.tipKey, 'score.tip.noAsr');
      expect(score.toString(), contains('overall: null'));
    }
  });

  test('有识别文字但录音能量不足：status=unverifiedSpeech，不称没有检测到说话声', () {
    final FollowScore score = FollowScorer.score(
      wavBytes: _wav(_silence(1.5)),
      targetText: _target,
      transcript: _target,
    );
    expect(score.status, ScoreStatus.unverifiedSpeech);
    expect(score.isScored, isFalse);
    expect(score.overall, isNull);
    expect(score.content, isNull);
    expect(score.fluency, isNull);
    expect(score.speakingSeconds, 0);
    expect(score.totalSeconds, closeTo(1.5, 0.02));
    expect(score.level, isNull);
    expect(score.tipKey, 'score.tip.unverifiedSpeech');
  });

  test('全程无声且没有识别文字：status=silent，不伪造 0 分综合分', () {
    for (final String? transcript in <String?>[null, '', '嗯嗯']) {
      final FollowScore score = FollowScorer.score(
        wavBytes: _wav(_silence(1.5)),
        targetText: _target,
        transcript: transcript,
      );
      expect(score.status, ScoreStatus.silent);
      expect(score.isScored, isFalse);
      expect(score.overall, isNull);
      expect(score.speakingSeconds, 0);
      expect(score.tipKey, 'score.tip.silent');
    }
  });

  test('小声但真实的声音：原始 PCM 能量可识别低音量语音并正常出分', () {
    final FollowScore score = FollowScorer.score(
      wavBytes: _wav(_tone(3.0, 220, amp: 0.02)),
      targetText: _target,
      transcript: _target,
    );
    expect(score.status, ScoreStatus.scored);
    expect(score.isScored, isTrue);
    expect(score.content, 100);
    expect(score.speakingSeconds, greaterThan(2.8));
  });

  test('长停顿拉低流利节奏与总分，已对齐的读音内容分不变；正常短停顿不扣分', () {
    final FollowScore continuous = FollowScorer.score(
      wavBytes: _wav(_tone(3.0, 220)),
      targetText: _target,
      transcript: _target,
    );
    final FollowScore paused = FollowScorer.score(
      wavBytes: _wav(_withGap(1.5, 4.0, 1.5)),
      targetText: _target,
      transcript: _target,
    );
    final FollowScore shortBreath = FollowScorer.score(
      wavBytes: _wav(_withGap(1.3, 0.4, 1.3)),
      targetText: _target,
      transcript: _target,
    );
    expect(continuous.fluency, 100);
    expect(continuous.overall, 100);
    expect(paused.content, continuous.content);
    expect(paused.longestPause, greaterThan(3.5));
    expect(paused.pauseCount, 1);
    expect(paused.pauseScore, lessThan(continuous.pauseScore!));
    expect(paused.fluency, lessThan(continuous.fluency!));
    expect(paused.overall, lessThan(continuous.overall!));
    expect(paused.tipKey, 'score.tip.pause');
    // 0.4 秒的正常换气低于 0.85 秒阈值，不扣分。
    expect(shortBreath.pauseCount, 0);
    expect(shortBreath.pauseScore, 100);
    expect(shortBreath.fluency, 100);
    expect(shortBreath.overall, 100);
  });

  test('语速过快 / 过慢只通过流利节奏体现，并给出对应原因', () {
    final FollowScore fast = FollowScorer.score(
      wavBytes: _wav(_tone(1.2, 220)),
      targetText: _target,
      transcript: _target,
    );
    expect(fast.articulationRate, greaterThan(4.8));
    expect(fast.paceScore, lessThan(100));
    expect(fast.content, 100);
    expect(fast.fluency, lessThan(100));
    expect(fast.tipKey, 'score.tip.fast');

    final FollowScore slow = FollowScorer.score(
      wavBytes: _wav(_tone(30.0, 220)),
      targetText: _target,
      transcript: _target,
    );
    expect(slow.articulationRate, lessThan(1.3));
    expect(slow.paceScore, lessThan(100));
    expect(slow.content, 100);
    expect(slow.fluency, lessThan(100));
    expect(slow.tipKey, 'score.tip.slow');
  });

  test('参考文本 / 停顿统计与绝对时长：前后静音只记入录音事实，不影响分数', () {
    final Float32List core = _tone(3.0, 220);
    final Float32List padded = Float32List(16000 + core.length + 16000)
      ..setRange(16000, 16000 + core.length, core);
    final FollowScore compact = FollowScorer.score(
      wavBytes: _wav(core),
      targetText: _target,
      transcript: _target,
    );
    final FollowScore withTail = FollowScorer.score(
      wavBytes: _wav(padded),
      targetText: _target,
      transcript: _target,
    );
    expect(withTail.overall, compact.overall);
    expect(withTail.content, compact.content);
    expect(withTail.fluency, compact.fluency);
    // 25ms 窗在首尾各跨约 2–4 帧边缘；原始 PCM 能量在静音边界会多计这几帧，
    // 但停顿、语速与总分必须完全一致。
    expect(withTail.speakingSeconds, closeTo(compact.speakingSeconds, 0.06));
    expect(withTail.totalSeconds, greaterThan(compact.totalSeconds + 1.9));
  });

  test('没有可对照的目标文本：不出分', () {
    final FollowScore score = FollowScorer.score(
      wavBytes: _wav(_tone(2.0, 220)),
      targetText: '   ',
      transcript: _target,
    );
    expect(score.status, ScoreStatus.noReference);
    expect(score.overall, isNull);
    expect(score.content, isNull);
    expect(score.fluency, isNull);
    expect(score.tipKey, 'score.tip.noReference');
  });

  test('录音太短或不是 WAV：给出原因，不产生任何分数', () {
    final FollowScore short = FollowScorer.score(
      wavBytes: _wav(_tone(0.3, 220)),
      targetText: _target,
      transcript: _target,
    );
    expect(short.status, ScoreStatus.tooShort);
    expect(short.isScored, isFalse);
    expect(short.overall, isNull);
    expect(short.content, isNull);
    expect(short.fluency, isNull);
    expect(short.tipKey, 'score.tooShort');

    final FollowScore bad = FollowScorer.score(
      wavBytes: Uint8List.fromList(<int>[1, 2, 3]),
      targetText: _target,
      transcript: _target,
    );
    expect(bad.status, ScoreStatus.invalidAudio);
    expect(bad.overall, isNull);
    expect(bad.tipKey, 'score.formant');
  });
}
