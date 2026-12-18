import 'dart:math' as math;
import 'dart:typed_data';

/// 测试用：把 float32 采样封成 16-bit PCM WAV（单/双声道，可指定采样率）。
Uint8List wavFromSamples(
  Float32List samples, {
  int sampleRate = 16000,
  int channels = 1,
}) {
  final int frames = samples.length ~/ channels;
  final int dataBytes = frames * channels * 2;
  final ByteData out = ByteData(44 + dataBytes);
  void writeAscii(int offset, String text) {
    for (int i = 0; i < text.length; i++) {
      out.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  writeAscii(0, 'RIFF');
  out.setUint32(4, 36 + dataBytes, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  out.setUint32(16, 16, Endian.little);
  out.setUint16(20, 1, Endian.little); // PCM
  out.setUint16(22, channels, Endian.little);
  out.setUint32(24, sampleRate, Endian.little);
  out.setUint32(28, sampleRate * channels * 2, Endian.little);
  out.setUint16(32, channels * 2, Endian.little);
  out.setUint16(34, 16, Endian.little);
  writeAscii(36, 'data');
  out.setUint32(40, dataBytes, Endian.little);
  int offset = 44;
  for (int i = 0; i < frames * channels; i++) {
    final double v = samples[i].clamp(-1.0, 1.0);
    final int pcm = (v * 32767).round().clamp(-32768, 32767);
    out.setInt16(offset, pcm, Endian.little);
    offset += 2;
  }
  return out.buffer.asUint8List();
}

/// 测试用：生成一段带轻微包络的「像说话」的音频（正弦波，幅度明显高于静音阈值）。
Float32List fakeSpeech(int seconds,
    {int sampleRate = 16000, double amplitude = 0.2}) {
  final int n = seconds * sampleRate;
  final Float32List out = Float32List(n);
  for (int i = 0; i < n; i++) {
    final double t = i / sampleRate;
    // 4 Hz 的幅度起伏 + 220 Hz 载波，避免完全恒定直流。
    final double envelope = 0.7 + 0.3 * math.sin(2 * math.pi * 4 * t);
    out[i] = amplitude * envelope * math.sin(2 * math.pi * 220 * t);
  }
  return out;
}

/// 测试用：全静音（或极低底噪）音频。
Float32List silence(int seconds,
    {int sampleRate = 16000, double amplitude = 0.0}) {
  final int n = seconds * sampleRate;
  final Float32List out = Float32List(n);
  for (int i = 0; i < n; i++) {
    out[i] = amplitude * math.sin(2 * math.pi * 317 * i / sampleRate);
  }
  return out;
}
