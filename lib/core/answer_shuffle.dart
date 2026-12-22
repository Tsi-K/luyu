import 'dart:math';

/// 学员可见选项/词块的统一乱序器。
///
/// 页面按题面、轮次或题卡在进入/重试时调用 [permutation] 取得展示顺序；
/// 返回值是“展示位置 → 原始语义索引”的排列，数据模型里的正确项、反馈文案
/// 和错题种子的索引都不需要改写。一个实例被整个页面树共享，因此默认情况下
/// 每次调用都会消费随机源的下一次洗牌结果。
///
/// 测试可在 `LvyuApp(answerShuffler: ...)` 注入：
/// - [AnswerShuffler.seeded]：固定随机种子，重复运行同一套操作；
/// - [AnswerShuffler.fixed]：每个题面都返回指定的固定排列；
/// - [AnswerShuffler.sequence]：按调用顺序返回不同排列，便于断言重试后换位。
class AnswerShuffler {
  AnswerShuffler({Random? random})
      : _random = random ?? Random(),
        _orders = null,
        _repeatFixed = false;

  /// 固定随机种子，便于复现整页的随机顺序。
  AnswerShuffler.seeded(int seed)
      : _random = Random(seed),
        _orders = null,
        _repeatFixed = false;

  /// 每次调用均返回同一固定排列（例如 `[2, 0, 1]`）。
  AnswerShuffler.fixed(List<int> order)
      : _random = Random(0),
        _orders = <List<int>>[List<int>.of(order)],
        _repeatFixed = true;

  /// 依次返回给定排列；用尽后抛错，避免测试误以为仍处于注入状态。
  AnswerShuffler.sequence(List<List<int>> orders)
      : _random = Random(0),
        _orders = <List<int>>[
          for (final List<int> order in orders) List<int>.of(order),
        ],
        _repeatFixed = false;

  final Random _random;
  final List<List<int>>? _orders;
  final bool _repeatFixed;
  int _nextOrder = 0;

  /// 返回长度为 [length] 的排列：`result[displayIndex] = sourceIndex`。
  ///
  /// 少于两个元素时只有一种顺序，不消费固定序列，也不改动随机源。
  List<int> permutation(int length) {
    if (length < 0) {
      throw RangeError.range(length, 0, null, 'length');
    }
    if (length < 2) {
      return List<int>.unmodifiable(
        List<int>.generate(length, (int i) => i),
      );
    }

    final List<List<int>>? fixed = _orders;
    if (fixed != null) {
      if (_nextOrder >= fixed.length) {
        throw StateError('AnswerShuffler.sequence 的固定顺序已用完。');
      }
      final List<int> picked = fixed[_repeatFixed ? 0 : _nextOrder++];
      _validate(picked, length);
      return List<int>.unmodifiable(picked);
    }

    final List<int> order = List<int>.generate(length, (int i) => i);
    for (int i = length - 1; i > 0; i--) {
      final int j = _random.nextInt(i + 1);
      final int swap = order[i];
      order[i] = order[j];
      order[j] = swap;
    }
    return List<int>.unmodifiable(order);
  }

  static void _validate(List<int> order, int length) {
    if (order.length != length) {
      throw ArgumentError.value(
        order,
        'order',
        '固定选项顺序长度必须等于题目选项数 $length',
      );
    }
    final List<bool> seen = List<bool>.filled(length, false);
    for (final int index in order) {
      if (index < 0 || index >= length || seen[index]) {
        throw ArgumentError.value(
          order,
          'order',
          '固定选项顺序必须恰好包含 0..${length - 1} 各一次',
        );
      }
      seen[index] = true;
    }
  }
}
