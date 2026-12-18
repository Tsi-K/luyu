import 'dart:math' as math;
import 'dart:typed_data';

/// 16 kHz 单声道录音的逐帧对数能量。
///
/// v0.8.2 起评分不再提取 MFCC、不做声纹/音色比较，也不需要任何参考音频
/// 特征；这里只保留「哪些帧有人在发声」这一项声学事实，供有效发声时长、
/// 停顿与语速使用。窗口与步长沿用录音分析的 25 ms / 10 ms。
class SpeechEnergy {
  const SpeechEnergy._();

  static const int sampleRate = 16000;
  static const int winLength = 400;
  static const int hopLength = 160;
  static const double frameSeconds = hopLength / sampleRate;

  /// 每帧对数 RMS（相对满幅 1.0，底噪加 1e-8）。
  static Float32List logFrames(Float32List samples) {
    final int frames = samples.length < winLength
        ? 1
        : 1 + (samples.length - winLength) ~/ hopLength;
    final Float32List window = Float32List(winLength);
    for (int i = 0; i < winLength; i++) {
      window[i] = 0.54 - 0.46 * math.cos(2 * math.pi * i / (winLength - 1));
    }
    final Float32List out = Float32List(frames);
    for (int f = 0; f < frames; f++) {
      double sum = 0;
      for (int i = 0; i < winLength; i++) {
        final int idx = f * hopLength + i;
        final double current = idx < samples.length ? samples[idx] : 0.0;
        final double previous =
            idx > 0 && idx - 1 < samples.length ? samples[idx - 1] : 0.0;
        final double pre = current - 0.97 * previous;
        final double v = pre * window[i];
        sum += v * v;
      }
      out[f] = math.log(math.sqrt(sum / winLength) + 1e-8);
    }
    return out;
  }
}
