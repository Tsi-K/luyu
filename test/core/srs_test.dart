import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/json_store.dart';

/// 生词间隔重复：新词当天到期，记住了拉长间隔，没记住打回 0 级。
void main() {
  test('新收录当天到期，连续记住按 1/2/4/7/15/30 天拉长', () async {
    final LearningController c = LearningController(store: MemoryJsonStore());
    c.saveVocab('vocab.v001');
    expect(c.isDue('vocab.v001'), isTrue);
    expect(c.dueVocabIds, contains('vocab.v001'));
    expect(c.boxFor('vocab.v001'), 0);

    c.reviewVocab('vocab.v001', known: true);
    expect(c.boxFor('vocab.v001'), 1);
    expect(c.isDue('vocab.v001'), isFalse);
    expect(c.dueVocabCount, 0);

    c.reviewVocab('vocab.v001', known: true);
    expect(c.boxFor('vocab.v001'), 2);

    c.reviewVocab('vocab.v001', known: true);
    c.reviewVocab('vocab.v001', known: true);
    expect(c.boxFor('vocab.v001'), 4);
    expect(c.masteredVocabCount, 1);
  });

  test('没记住退回 0 级、当天重新到期', () async {
    final LearningController c = LearningController(store: MemoryJsonStore());
    c.saveVocab('vocab.v002');
    c.reviewVocab('vocab.v002', known: true);
    c.reviewVocab('vocab.v002', known: true);
    expect(c.boxFor('vocab.v002'), 2);

    c.reviewVocab('vocab.v002', known: false);
    expect(c.boxFor('vocab.v002'), 0);
    expect(c.isDue('vocab.v002'), isTrue);
  });

  test('复习状态随学习记录持久化，新控制器能读回', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final LearningController first = LearningController(store: store);
    first.saveVocab('vocab.v003');
    first.saveVocab('vocab.v004');
    first.reviewVocab('vocab.v003', known: true);
    first.reviewVocab('vocab.v004', known: true);
    first.reviewVocab('vocab.v004', known: true);
    await Future<void>.delayed(Duration.zero);

    final LearningController second = LearningController(store: store);
    await second.load();

    expect(second.boxFor('vocab.v003'), 1);
    expect(second.boxFor('vocab.v004'), 2);
    expect(second.dueFor('vocab.v004'), isNotNull);
    expect(second.dueVocabIds, isEmpty);
    expect(second.dueVocabIds, isNot(contains('vocab.v003')));
  });

  test('按熟练度排序：低等级的先复习', () async {
    final LearningController c = LearningController(store: MemoryJsonStore());
    c.saveVocab('a');
    c.saveVocab('b');
    c.reviewVocab('b', known: true); // b 升到 1 级，不再今天到期
    c.reviewVocab('b', known: true); // 升到 2 级
    c.reviewVocab('a', known: false); // a 仍 0 级
    c.saveVocab('c');
    expect(c.dueVocabIds, <String>['a', 'c']);
  });

  test('resetAll 清空 SRS 状态', () async {
    final LearningController c = LearningController(store: MemoryJsonStore());
    c.saveVocab('x');
    c.reviewVocab('x', known: true);
    c.resetAll();
    expect(c.boxFor('x'), 0);
    expect(c.dueFor('x'), isNull);
    expect(c.savedVocabIds, isEmpty);
  });
}
