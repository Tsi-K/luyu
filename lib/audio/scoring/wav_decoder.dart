import 'dart:typed_data';

/// 把 16-bit PCM 的 WAV 解成 16kHz 单声道 float 采样。
///
/// 只支持 App 自己录出来的格式（PCM16 / 单/双声道 / 任意采样率），
/// 遇到别的编码（mp3、aac）直接抛 [FormatException]，由调用方降级。
class WavDecoder {
  const WavDecoder._();

  static const int targetRate = 16000;

  static Float32List decode(Uint8List bytes) {
    final ByteData data = ByteData.sublistView(bytes);
    if (bytes.length < 44 ||
        String.fromCharCodes(bytes.sublist(0, 4)) != 'RIFF' ||
        String.fromCharCodes(bytes.sublist(8, 12)) != 'WAVE') {
      throw const FormatException('not a RIFF/WAVE file');
    }
    int offset = 12;
    int channels = 1;
    int rate = targetRate;
    int bits = 16;
    int? dataStart;
    int dataLength = 0;
    while (offset + 8 <= bytes.length) {
      final String id = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final int size = data.getUint32(offset + 4, Endian.little);
      final int body = offset + 8;
      if (id == 'fmt ') {
        channels = data.getUint16(body + 2, Endian.little);
        rate = data.getUint32(body + 4, Endian.little);
        bits = data.getUint16(body + 14, Endian.little);
      } else if (id == 'data') {
        dataStart = body;
        dataLength = size;
        break;
      }
      offset = body + size + (size.isOdd ? 1 : 0);
    }
    if (dataStart == null) {
      throw const FormatException('missing data chunk');
    }
    if (bits != 16) {
      throw FormatException('unsupported PCM depth: $bits');
    }
    final int frameBytes = 2 * channels;
    final int frames = (dataLength / frameBytes).floor();
    final Float32List mono = Float32List(frames);
    for (int i = 0; i < frames; i++) {
      int sum = 0;
      for (int c = 0; c < channels; c++) {
        sum += data.getInt16(dataStart + i * frameBytes + c * 2, Endian.little);
      }
      mono[i] = sum / channels / 32768.0;
    }
    return rate == targetRate ? mono : _resample(mono, rate, targetRate);
  }

  /// 线性插值重采样到 16 kHz，足够做能量帧 / 语音活动分析，不需要 sinc。
  static Float32List _resample(Float32List input, int from, int to) {
    final int outLen = (input.length * to / from).floor();
    final Float32List out = Float32List(outLen);
    final double step = from / to;
    for (int i = 0; i < outLen; i++) {
      final double pos = i * step;
      final int i0 = pos.floor().clamp(0, input.length - 1);
      final int i1 = (i0 + 1).clamp(0, input.length - 1);
      final double t = pos - i0;
      out[i] = input[i0] * (1 - t) + input[i1] * t;
    }
    return out;
  }
}
