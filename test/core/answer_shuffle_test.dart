import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/answer_shuffle.dart';

void main() {
  group('AnswerShuffler', () {
    test('固定随机种子可复现，且每次都是合法排列', () {
      final AnswerShuffler a = AnswerShuffler.seeded(20261218);
      final AnswerShuffler b = AnswerShuffler.seeded(20261218);
      final List<List<int>> first = <List<int>>[
        for (int i = 0; i < 12; i++) a.permutation(4),
      ];
      final List<List<int>> second = <List<int>>[
        for (int i = 0; i < 12; i++) b.permutation(4),
      ];

      expect(first, second);
      expect(
        first.any((List<int> order) => order.join(',') != '0,1,2,3'),
        isTrue,
        reason: '固定种子不应退化为不变的原始顺序',
      );
      for (final List<int> order in first) {
        expect(order.toSet(), <int>{0, 1, 2, 3});
      }
    });

    test('可注入固定顺序供界面断言，且每次调用都返回副本', () {
      final AnswerShuffler shuffler = AnswerShuffler.fixed(<int>[2, 0, 1]);
      final List<int> first = shuffler.permutation(3);
      expect(first, <int>[2, 0, 1]);
      expect(identical(first, shuffler.permutation(3)), isFalse);
      expect(shuffler.permutation(3), <int>[2, 0, 1]);
      expect(shuffler.permutation(0), isEmpty);
      expect(shuffler.permutation(1), <int>[0]);
    });

    test('顺序序列逐次消费，用尽时报错以避免静默回到原顺序', () {
      final AnswerShuffler shuffler = AnswerShuffler.sequence(<List<int>>[
        <int>[1, 2, 0],
        <int>[2, 0, 1],
      ]);
      expect(shuffler.permutation(3), <int>[1, 2, 0]);
      expect(shuffler.permutation(3), <int>[2, 0, 1]);
      expect(() => shuffler.permutation(3), throwsStateError);
    });

    test('非法固定顺序与负长度会被拒绝', () {
      final AnswerShuffler wrongLength = AnswerShuffler.fixed(<int>[1, 0]);
      expect(() => wrongLength.permutation(3), throwsArgumentError);
      final AnswerShuffler duplicate = AnswerShuffler.fixed(<int>[0, 0, 2]);
      expect(() => duplicate.permutation(3), throwsArgumentError);
      final AnswerShuffler outOfRange = AnswerShuffler.fixed(<int>[3, 1, 0]);
      expect(() => outOfRange.permutation(3), throwsArgumentError);
      expect(() => AnswerShuffler.seeded(1).permutation(-1), throwsRangeError);
    });

    test('默认随机源来自 Random，洗牌结果不总等于输入顺序', () {
      final AnswerShuffler shuffler = AnswerShuffler(random: Random(7));
      final List<List<int>> orders = <List<int>>[
        for (int i = 0; i < 12; i++) shuffler.permutation(3),
      ];
      expect(
          orders.every((List<int> order) => order.toSet().length == 3), isTrue);
      expect(
          orders.any((List<int> order) => order.join(',') != '0,1,2'), isTrue);
    });
  });
}
