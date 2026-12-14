import 'dart:math' as math;
import 'dart:typed_data';

/// 与 `tools/score_features.py` 对齐的 MFCC：16kHz、25ms 窗、10ms 步长、
/// 26 个 Mel 滤波器、13 维倒谱，逐句做倒谱均值归一化（CMN）。
class Mfcc {
  const Mfcc._();

  static const int sampleRate = 16000;
  static const int winLength = 400;
  static const int hopLength = 160;
  static const int nFft = 512;
  static const int nFilters = 26;
  static const int nCeps = 13;

  /// 返回 [frames × 13] 的 MFCC 与每帧对数能量。
  static ({List<Float32List> frames, Float32List energy}) extract(
    Float32List samples,
  ) {
    final Float32List pre = Float32List(samples.length);
    if (samples.isNotEmpty) {
      pre[0] = samples[0];
      for (int i = 1; i < samples.length; i++) {
        pre[i] = samples[i] - 0.97 * samples[i - 1];
      }
    }
    final int frames = samples.length < winLength
        ? 1
        : 1 + (samples.length - winLength) ~/ hopLength;
    final Float32List window = _hamming(winLength);
    final List<Float32List> banks = _melBanks();
    final Float32List dct = _dctMatrix();
    final List<Float32List> out = <Float32List>[];
    final Float32List energy = Float32List(frames);
    for (int f = 0; f < frames; f++) {
      final Float32List spec = Float32List(nFft ~/ 2 + 1);
      double e = 0;
      for (int i = 0; i < winLength; i++) {
        final int idx = f * hopLength + i;
        final double v = idx < pre.length ? pre[idx] * window[i] : 0.0;
        e += v * v;
      }
      final Float64List re = Float64List(nFft);
      final Float64List im = Float64List(nFft);
      for (int i = 0; i < winLength; i++) {
        final int idx = f * hopLength + i;
        re[i] = idx < pre.length ? pre[idx] * window[i] : 0.0;
      }
      _fft(re, im);
      for (int k = 0; k < spec.length; k++) {
        spec[k] = re[k] * re[k] + im[k] * im[k];
      }
      final Float64List mel = Float64List(nFilters);
      for (int m = 0; m < nFilters; m++) {
        double sum = 0;
        for (int k = 0; k < spec.length; k++) {
          sum += spec[k] * banks[m][k];
        }
        mel[m] = math.log(sum + 1e-8);
      }
      final Float32List ceps = Float32List(nCeps);
      for (int c = 0; c < nCeps; c++) {
        double sum = 0;
        for (int m = 0; m < nFilters; m++) {
          sum += mel[m] * dct[c * nFilters + m];
        }
        ceps[c] = sum;
      }
      out.add(ceps);
      energy[f] = math.log(math.sqrt(e / winLength) + 1e-8);
    }
    _cmn(out);
    return (frames: out, energy: energy);
  }

  static Float32List _hamming(int n) {
    final Float32List w = Float32List(n);
    for (int i = 0; i < n; i++) {
      w[i] = 0.54 - 0.46 * math.cos(2 * math.pi * i / (n - 1));
    }
    return w;
  }

  static double _hz2mel(double f) => 2595 * (math.log(1 + f / 700) / math.ln10);
  static double _mel2hz(double m) =>
      700 * (math.pow(10, m / 2595).toDouble() - 1);

  static List<Float32List> _melBanks() {
    final double low = 0, high = sampleRate / 2;
    final double lowMel = _hz2mel(low), highMel = _hz2mel(high);
    final Int32List bins = Int32List(nFilters + 2);
    for (int i = 0; i < bins.length; i++) {
      final double mel = lowMel + (highMel - lowMel) * i / (nFilters + 1);
      bins[i] = ((nFft + 1) * _mel2hz(mel) / sampleRate).floor();
    }
    final List<Float32List> banks = <Float32List>[];
    for (int m = 1; m <= nFilters; m++) {
      final Float32List bank = Float32List(nFft ~/ 2 + 1);
      final int l = bins[m - 1], c = bins[m], r = bins[m + 1];
      for (int k = l; k < c; k++) {
        bank[k] = (k - l) / math.max(c - l, 1);
      }
      for (int k = c; k < r; k++) {
        bank[k] = (r - k) / math.max(r - c, 1);
      }
      banks.add(bank);
    }
    return banks;
  }

  static Float32List _dctMatrix() {
    final Float32List m = Float32List(nCeps * nFilters);
    for (int c = 0; c < nCeps; c++) {
      for (int n = 0; n < nFilters; n++) {
        final double v = math.cos(math.pi * c * (2 * n + 1) / (2 * nFilters));
        m[c * nFilters + n] = v * (c == 0 ? 1 / math.sqrt(2) : 1);
      }
    }
    final double norm = math.sqrt(2 / nFilters);
    for (int i = 0; i < m.length; i++) {
      m[i] *= norm;
    }
    return m;
  }

  static void _cmn(List<Float32List> frames) {
    if (frames.isEmpty) {
      return;
    }
    final Float64List mean = Float64List(nCeps);
    for (final Float32List f in frames) {
      for (int i = 0; i < nCeps; i++) {
        mean[i] += f[i];
      }
    }
    for (int i = 0; i < nCeps; i++) {
      mean[i] /= frames.length;
    }
    for (final Float32List f in frames) {
      for (int i = 0; i < nCeps; i++) {
        f[i] -= mean[i];
      }
    }
  }

  /// 原地基 2 FFT（长度必须是 2 的幂）。
  static void _fft(Float64List re, Float64List im) {
    final int n = re.length;
    int j = 0;
    for (int i = 0; i < n - 1; i++) {
      if (i < j) {
        final double tr = re[i], ti = im[i];
        re[i] = re[j];
        im[i] = im[j];
        re[j] = tr;
        im[j] = ti;
      }
      int m = n >> 1;
      while (m >= 1 && j >= m) {
        j -= m;
        m >>= 1;
      }
      j += m;
    }
    for (int len = 2; len <= n; len <<= 1) {
      final double ang = -2 * math.pi / len;
      final double wr = math.cos(ang), wi = math.sin(ang);
      for (int i = 0; i < n; i += len) {
        double cr = 1, ci = 0;
        for (int k = 0; k < len ~/ 2; k++) {
          final int a = i + k, b = a + len ~/ 2;
          final double xr = re[b] * cr - im[b] * ci;
          final double xi = re[b] * ci + im[b] * cr;
          re[b] = re[a] - xr;
          im[b] = im[a] - xi;
          re[a] += xr;
          im[a] += xi;
          final double ncr = cr * wr - ci * wi;
          ci = cr * wi + ci * wr;
          cr = ncr;
        }
      }
    }
  }
}
