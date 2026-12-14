import 'dart:math' as math;
import 'dart:typed_data';

class DtwPathPoint {
  const DtwPathPoint(this.ref, this.hyp);

  final int ref;
  final int hyp;
}

class DtwResult {
  const DtwResult({
    required this.path,
    required this.meanDistance,
    required this.coverage,
    required this.slopeDeviation,
  });

  final List<DtwPathPoint> path;
  final double meanDistance;
  final double coverage;
  final double slopeDeviation;

  bool get isEmpty => path.isEmpty;
}

/// 带 Sakoe-Chiba 带宽约束的 DTW；ref/hyp 都是 MFCC 帧序列。
///
/// 带宽取两边长度的 30%（至少 20 帧），避免录音开头结尾多出的静音
/// 把整条对齐路径拉歪。
DtwResult align(List<Float32List> ref, List<Float32List> hyp) {
  if (ref.isEmpty || hyp.isEmpty) {
    return const DtwResult(
      path: <DtwPathPoint>[],
      meanDistance: 0,
      coverage: 0,
      slopeDeviation: 0,
    );
  }
  final int n = ref.length, m = hyp.length;
  final int band = math.max(20, (math.max(n, m) * 0.3).round());
  const double inf = 1e30;
  final List<Float64List> cost = List<Float64List>.generate(
    n + 1,
    (_) => Float64List(m + 1)..fillRange(0, m + 1, inf),
  );
  final List<Int8List> from = List<Int8List>.generate(
    n + 1,
    (_) => Int8List(m + 1)..fillRange(0, m + 1, -1),
  );
  cost[0][0] = 0;
  for (int i = 1; i <= n; i++) {
    final int jFrom = math.max(1, ((i - 1) * m / n - band).floor());
    final int jTo = math.min(m, ((i - 1) * m / n + band).ceil());
    for (int j = jFrom; j <= jTo; j++) {
      final double d = _distance(ref[i - 1], hyp[j - 1]);
      double best = cost[i - 1][j];
      int dir = 0; // 0=上（ref 前进），1=左（hyp 前进），2=斜
      if (cost[i][j - 1] < best) {
        best = cost[i][j - 1];
        dir = 1;
      }
      if (cost[i - 1][j - 1] < best) {
        best = cost[i - 1][j - 1];
        dir = 2;
      }
      cost[i][j] = d + best;
      from[i][j] = dir;
    }
  }
  if (cost[n][m] >= inf / 2) {
    return const DtwResult(
      path: <DtwPathPoint>[],
      meanDistance: 0,
      coverage: 0,
      slopeDeviation: 0,
    );
  }
  final List<DtwPathPoint> path = <DtwPathPoint>[];
  int i = n, j = m;
  while (i > 0 && j > 0) {
    path.add(DtwPathPoint(i - 1, j - 1));
    final int dir = from[i][j];
    if (dir == 0) {
      i--;
    } else if (dir == 1) {
      j--;
    } else {
      i--;
      j--;
    }
  }
  path.reversed.toList();
  final List<DtwPathPoint> ordered = path.reversed.toList(growable: false);
  double sum = 0;
  double slopeSum = 0;
  for (int k = 0; k < ordered.length; k++) {
    sum += _distance(ref[ordered[k].ref], hyp[ordered[k].hyp]);
    if (k > 0) {
      final double dRef = (ordered[k].ref - ordered[k - 1].ref).toDouble();
      final double dHyp = (ordered[k].hyp - ordered[k - 1].hyp).toDouble();
      slopeSum += (dHyp - dRef).abs();
    }
  }
  final double mean = sum / ordered.length;
  final double slope = ordered.length > 1 ? slopeSum / (ordered.length - 1) : 0;
  return DtwResult(
    path: ordered,
    meanDistance: mean,
    coverage: _coverage(ordered, n),
    slopeDeviation: slope,
  );
}

double _distance(Float32List a, Float32List b) {
  double sum = 0;
  final int len = math.min(a.length, b.length);
  for (int i = 0; i < len; i++) {
    final double d = a[i] - b[i];
    sum += d * d;
  }
  return math.sqrt(sum);
}

double _coverage(List<DtwPathPoint> path, int refFrames) {
  if (refFrames == 0) {
    return 0;
  }
  final Set<int> seen = <int>{};
  for (final DtwPathPoint p in path) {
    seen.add(p.ref);
  }
  return seen.length / refFrames;
}
