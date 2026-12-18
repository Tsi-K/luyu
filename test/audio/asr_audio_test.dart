import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/asr/asr_audio.dart';

import 'asr_test_support.dart';

void main() {
  group('AsrAudio.decodeWav', () {
    test('解出 16 kHz 单声道采样，幅度与输入一致', () {
      final Float32List input = fakeSpeech(1, amplitude: 0.25);
      final Float32List decoded = AsrAudio.decodeWav(wavFromSamples(input));
      expect(decoded.length, input.length);
      double maxErr = 0;
      for (int i = 0; i < decoded.length; i += 97) {
        final double err = (decoded[i] - input[i]).abs();
        if (err > maxErr) {
          maxErr = err;
        }
      }
      expect(maxErr, lessThan(1e-3));
    });

    test('非 WAV 字节抛 FormatException', () {
      expect(
        () => AsrAudio.decodeWav(Uint8List.fromList(<int>[1, 2, 3, 4, 5])),
        throwsFormatException,
      );
    });

    test('48 kHz 立体声会被下混并重采样到 16 kHz', () {
      const int rate = 48000;
      final Float32List stereo = Float32List(rate * 2); // 1 秒 × 双声道（48k 帧）
      for (int i = 0; i < rate; i++) {
        final double v = 0.3 * (i.isEven ? 1 : -1);
        stereo[i * 2] = v;
        stereo[i * 2 + 1] = v;
      }
      final Float32List decoded = AsrAudio.decodeWav(
        wavFromSamples(stereo, sampleRate: rate, channels: 2),
      );
      // 1 秒 48k → 16000 个采样。
      expect(decoded.length, 16000);
    });
  });

  group('AsrAudio.trimSilence', () {
    test('全静音返回空（不把底噪送去让模型脑补）', () {
      expect(AsrAudio.trimSilence(silence(2)).isEmpty, isTrue);
    });

    test('极低底噪也判为没有有效语音', () {
      expect(
        AsrAudio.trimSilence(silence(2, amplitude: 0.004)).isEmpty,
        isTrue,
      );
    });

    test('裁掉首尾静音，保留中间语音与少量余量', () {
      final Float32List speech = fakeSpeech(1, amplitude: 0.2);
      final Float32List input = Float32List(3 * 16000)
        ..setRange(16000, 16000 + speech.length, speech);
      final Float32List trimmed = AsrAudio.trimSilence(input);
      // 语音 1.0s，两侧各留约 0.12s；不会把 3s 全留下，也不会裁进语音主体。
      expect(trimmed.length, greaterThanOrEqualTo(16000 + 2 * 1600));
      expect(trimmed.length, lessThan(2 * 16000));
      // 裁剪后仍以语音为主（中段峰值保持 0.2 左右）。
      double peak = 0;
      for (final double v in trimmed) {
        if (v.abs() > peak) {
          peak = v.abs();
        }
      }
      expect(peak, greaterThan(0.17));
    });
  });

  group('AsrAudio.planWindows', () {
    test('短音频只有一窗，覆盖全部采样', () {
      final List<AsrWindow> windows = AsrAudio.planWindows(fakeSpeech(5));
      expect(windows, hasLength(1));
      expect(windows.first.start, 0);
      expect(windows.first.end, 5 * 16000);
    });

    test('长音频在目标长度附近的低能量谷切开，窗口连续且不重叠', () {
      const int rate = 16000;
      final int total = 20 * rate;
      final Float32List input = Float32List(total)..setAll(0, fakeSpeech(20));
      // 在 7.4s–7.9s 放一段静音，切点应落进这个谷里，而不是硬切在 8.0s。
      for (int i = (7.4 * rate).round(); i < (7.9 * rate).round(); i++) {
        input[i] = 0;
      }
      final List<AsrWindow> windows = AsrAudio.planWindows(input);
      expect(windows.length, 2);
      expect(windows.first.start, 0);
      expect(windows.last.end, total);
      expect(windows[0].end, windows[1].start);
      expect(
          windows[0].end,
          inInclusiveRange(
              (7.4 * rate).round() - 400, (7.9 * rate).round() + 400));
      expect(windows.every((AsrWindow w) => w.length <= 14 * rate), isTrue);
    });

    test('能量处处相同时按最接近目标的长度切开，不丢采样', () {
      const int rate = 16000;
      // 恒定幅度：每个候选切点的能量完全相同，应选离目标长度最近的切点。
      final Float32List input = Float32List(30 * rate)
        ..fillRange(0, 30 * rate, 0.2);
      final List<AsrWindow> windows = AsrAudio.planWindows(input);
      expect(windows.length, 3);
      expect(windows[0], const AsrWindow(0, 8 * rate));
      expect(windows[1], const AsrWindow(8 * rate, 16 * rate));
      expect(windows[2], const AsrWindow(16 * rate, 30 * rate));
      for (int i = 1; i < windows.length; i++) {
        expect(windows[i].start, windows[i - 1].end);
      }
    });

    test('空音频返回空列表', () {
      expect(AsrAudio.planWindows(Float32List(0)), isEmpty);
    });
  });

  group('AsrAudio.normalize / joinTranscripts', () {
    test('去掉 SenseVoice 控制标记并合并中文间空格，保留标点', () {
      expect(AsrAudio.normalize('  <|zh|>开饭 时间早上9点至下午5点。 <|NEUTRAL|> '),
          '开饭时间早上9点至下午5点。');
      expect(AsrAudio.normalize('hello   world'), 'hello world');
    });

    test('中文窗口直接相连，英文单词之间补空格', () {
      expect(AsrAudio.joinTranscripts(<String>['欢迎来到', '吉隆坡']), '欢迎来到吉隆坡');
      expect(AsrAudio.joinTranscripts(<String>['yesterday was', 'Monday']),
          'yesterday was Monday');
      expect(
          AsrAudio.joinTranscripts(<String>['你好。', '今天天气很好。']), '你好。今天天气很好。');
      expect(AsrAudio.joinTranscripts(<String>['', '  ', '重点呢', '想谈三个问题']),
          '重点呢想谈三个问题');
    });

    test('英文句末标点后接英文补空格，中文标点后不补', () {
      expect(AsrAudio.joinTranscripts(<String>['Hello.', 'Next sentence']),
          'Hello. Next sentence');
      expect(AsrAudio.joinTranscripts(<String>['早上好，', '请慢用']), '早上好，请慢用');
      expect(AsrAudio.joinTranscripts(<String>['你好', '，请慢用']), '你好，请慢用');
    });
  });
}
