import 'dart:math' as math;
import 'dart:typed_data';

/// 16 kHz 单声道录音的逐帧对数能量（加窗后的原始 PCM RMS，不做事先预加重）。
///
/// v0.8.2 起评分不再提取 MFCC、不做声纹/音色比较，也不需要任何参考音频
/// 特征；这里只保留「哪些帧有人在发声」这一项声学事实，供有效发声时长、
/// 停顿与语速使用。窗口与步长沿用录音分析的 25 ms / 10 ms。
///
/// v0.9.6：移除 RMS 前的 `current - 0.97 * previous` 预加重。预加重会大幅
/// 压低基频与低音能量（100 Hz 只剩约 4%），偏偏安静或偏低沉的讲话仍可能
/// 通过 ASR 的原始峰值门限并被识别出文字，却在评分侧被误判为「无声」。
/// 识别与评分现在读取同一套原始 PCM 能量口径。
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
        final double v = current * window[i];
        sum += v * v;
      }
      out[f] = math.log(math.sqrt(sum / winLength) + 1e-8);
    }
    return out;
  }
}
