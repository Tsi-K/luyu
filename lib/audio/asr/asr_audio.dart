import 'dart:math' as math;
import 'dart:typed_data';

import '../scoring/wav_decoder.dart';

/// 一段待识别的音频窗口（按 16 kHz 采样点计，[end] 不含）。
class AsrWindow {
  const AsrWindow(this.start, this.end);

  final int start;
  final int end;

  int get length => end - start;

  @override
  bool operator ==(Object other) =>
      other is AsrWindow && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'AsrWindow($start, $end)';
}

/// 端侧识别前的音频预处理与分窗（纯 Dart，不依赖任何推理库）。
///
/// 模型都是离线整句模型（SenseVoice / Paraformer），输入要求 16 kHz 单声道
/// float32、幅度约在 [-1, 1]。录音端口已经产出 16-bit PCM WAV，这里负责：
///   1. 解成 float32（复用跟读评分的 [WavDecoder]，会做声道下混与重采样）；
///   2. 按能量裁掉首尾静音；整段近乎无声时直接判为「没有识别到」，
///      避免模型在纯噪声上脑补出文字；
///   3. 长录音在目标长度附近找能量最低点切开，切成若干窗口逐窗解码——
///      既避免超出模型的最佳输入时长，也让界面能在解码过程中逐窗回填
///      「部分结果」；
///   4. 把各窗文字拼成最终文本。
class AsrAudio {
  const AsrAudio._();

  static const int sampleRate = WavDecoder.targetRate;

  /// 解码 App 自己录出的 WAV（PCM16，单/双声道，任意采样率 → 16 kHz 单声道）。
  ///
  /// 不是 RIFF/WAVE、位深不支持或数据截断时抛 [FormatException]。
  static Float32List decodeWav(Uint8List wavBytes) {
    final Float32List samples = WavDecoder.decode(wavBytes);
    return samples;
  }

  /// 裁掉首尾静音；整段过静或有效语音太短时返回空列表。
  ///
  /// [minPeak] 是整段峰值下限（约 -38 dBFS），低于它视为没说话；
  /// 帧阈值取 `max(0.003, peak * energyRatio)`，对小声说话也保留语音。
  static Float32List trimSilence(
    Float32List input, {
    int rate = sampleRate,
    double frameSeconds = 0.02,
    double minPeak = 0.016,
    double energyRatio = 0.05,
    double padSeconds = 0.12,
    double minSpeechSeconds = 0.12,
  }) {
    if (input.isEmpty || rate <= 0) {
      return Float32List(0);
    }
    double peak = 0;
    for (int i = 0; i < input.length; i++) {
      final double a = input[i].abs();
      if (a > peak) {
        peak = a;
      }
    }
    if (peak < minPeak) {
      return Float32List(0);
    }
    final int frame = math.max(1, (rate * frameSeconds).round());
    final int frames = (input.length + frame - 1) ~/ frame;
    final double threshold = math.max(0.003, peak * energyRatio);
    int first = -1;
    int last = -1;
    for (int f = 0; f < frames; f++) {
      final int start = f * frame;
      final int end = math.min(input.length, start + frame);
      double sum = 0;
      for (int i = start; i < end; i++) {
        sum += input[i].abs();
      }
      final double meanAbs = sum / (end - start);
      if (meanAbs >= threshold) {
        if (first < 0) {
          first = f;
        }
        last = f;
      }
    }
    if (first < 0 || last < first) {
      return Float32List(0);
    }
    final int pad = (rate * padSeconds).round();
    final int startSample = math.max(0, first * frame - pad);
    final int endSample = math.min(input.length, (last + 1) * frame + pad);
    final int minSamples = (rate * minSpeechSeconds).round();
    if (endSample - startSample < minSamples) {
      return Float32List(0);
    }
    return Float32List.sublistView(input, startSample, endSample);
  }

  /// 把（已裁静音的）采样切成若干识别窗口。
  ///
  /// 总长不超过 [maxSeconds] 时只有一窗；更长的录音先尽量在
  /// `[targetSeconds - searchSeconds, targetSeconds + searchSeconds]`
  /// 范围内找能量最低的 20 ms 切点，找不到就退回到目标长度处切开。
  /// 切点只落在采样点上，不丢样本、不重叠、不重复送同一段音频。
  static List<AsrWindow> planWindows(
    Float32List samples, {
    int rate = sampleRate,
    double targetSeconds = 8.0,
    double maxSeconds = 14.0,
    double searchSeconds = 1.25,
    double minSeconds = 1.0,
  }) {
    final int total = samples.length;
    if (total <= 0) {
      return const <AsrWindow>[];
    }
    final int target = (targetSeconds * rate).round();
    final int maxLen = math.max(target, (maxSeconds * rate).round());
    final int search = math.max(0, (searchSeconds * rate).round());
    final int minLen =
        math.min(maxLen, math.max(1, (minSeconds * rate).round()));
    final int frame = math.max(1, (0.02 * rate).round());

    final List<AsrWindow> windows = <AsrWindow>[];
    int start = 0;
    int guard = 0;
    while (start < total && guard++ < 10000) {
      final int remaining = total - start;
      if (remaining <= maxLen) {
        windows.add(AsrWindow(start, total));
        break;
      }
      final int ideal = start + target;
      final int low = math.max(start + minLen, ideal - search);
      final int high = math.min(start + maxLen - frame, ideal + search);
      int cut = math.min(ideal, total - minLen);
      if (high > low) {
        double best = double.infinity;
        int bestDist = 1 << 62;
        // 候选切点步进半帧，保证不遗漏；能量用切点前 20 ms 的平均绝对值。
        final int step = math.max(1, frame ~/ 2);
        for (int c = low; c <= high; c += step) {
          final int from = math.max(start, c - frame);
          double sum = 0;
          for (int i = from; i < c; i++) {
            sum += samples[i].abs();
          }
          final double energy = sum / (c - from);
          final int dist = (c - ideal).abs();
          if (energy < best - 1e-9 ||
              ((energy - best).abs() <= 1e-9 && dist < bestDist)) {
            best = energy;
            bestDist = dist;
            cut = c;
          }
        }
      }
      cut = cut.clamp(start + 1, total - 1);
      windows.add(AsrWindow(start, cut));
      start = cut;
    }
    return windows;
  }

  /// 清理模型输出：去掉 SenseVoice 可能残留的控制标记（`<|zh|>` 等），
  /// 合并多余空白。模型给出的标点原样保留，不做「补标点」之类的臆测。
  static String normalize(String raw) {
    String text = raw.replaceAll(RegExp(r'<\|[^|>]*\|>'), ' ');
    text = text.replaceAll(RegExp(r'[\u0000-\u001f\u007f]'), ' ');
    text = text.replaceAll(RegExp(r'[ \t]+'), ' ').trim();
    // 中文汉字之间的多余空格去掉；英文单词之间的单个空格保留。
    text = text.replaceAllMapped(
      RegExp(r'([\u3400-\u9fff]) +(?=[\u3400-\u9fff])'),
      (Match m) => m[1]!,
    );
    return text;
  }

  /// 把逐窗结果拼成整段文字。
  ///
  /// 中文与中文直接相连；英文单词之间、英文与紧随其后的内容之间补一个空格；
  /// 前一段以全角标点结尾时不再补空格。已经是标点的边界不重复添加标点。
  static String joinTranscripts(Iterable<String> parts) {
    final StringBuffer out = StringBuffer();
    for (final String raw in parts) {
      final String next = raw.trim();
      if (next.isEmpty) {
        continue;
      }
      if (out.isEmpty) {
        out.write(next);
        continue;
      }
      final String prev = out.toString();
      final String last = prev[prev.length - 1];
      final String first = next[0];
      final bool needSpace = _needsSpace(last, first);
      if (needSpace) {
        out.write(' ');
      }
      out.write(next);
    }
    return out.toString().trim();
  }

  static bool _needsSpace(String last, String first) {
    // 前一段以全角标点收尾：中文排版不需要空格。
    if ('。！？，；：、）】」》”’…'.contains(last)) {
      return false;
    }
    // 后一段以标点开头：直接贴着前文。
    if ('。！？，；：、）】」》”’.,!?;:)]}'.contains(first)) {
      return false;
    }
    final bool lastAscii = _isAsciiWordChar(last.codeUnitAt(0));
    final bool firstAscii = _isAsciiWordChar(first.codeUnitAt(0));
    if (lastAscii && firstAscii) {
      return true;
    }
    // 英文句号 / 逗号结尾，后面接英文或数字：补空格（". Next"）。
    if (',.!?;:'.contains(last) && firstAscii) {
      return true;
    }
    return false;
  }

  static bool _isAsciiWordChar(int unit) {
    return (unit >= 0x30 && unit <= 0x39) ||
        (unit >= 0x41 && unit <= 0x5a) ||
        (unit >= 0x61 && unit <= 0x7a);
  }
}
