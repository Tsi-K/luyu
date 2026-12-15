import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/core/json_store.dart';

String _key(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('学习动作折算分钟数并写入存档，重新加载后仍在', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final LearningController controller = LearningController(store: store);
    await controller.load();

    controller.markItemDone('exp.polite.1');
    controller.markSceneDone('dlg.directions');
    controller.saveVocab('vocab.v001');

    expect(controller.todayActions, 3);
    expect(controller.todayMinutes, 4);
    expect(controller.totalMinutes, 4);
    expect(controller.streakDays, 1);
    expect(controller.lastSevenDayMinutes.length, 7);
    expect(controller.lastSevenDayMinutes.last, 4);

    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    final Map<String, dynamic> json =
        jsonDecode(store.value!) as Map<String, dynamic>;
    expect((json['dailyMinutes'] as Map).isNotEmpty, isTrue);

    final LearningController reloaded = LearningController(
      store: MemoryJsonStore(store.value),
    );
    await reloaded.load();
    expect(reloaded.todayMinutes, 4);
    expect(reloaded.todayActions, 3);
  });

  test('连续学习天数从昨天往前数，不把 Mock 的 12 天当数据', () async {
    final DateTime now = DateTime.now();
    final DateTime yesterday = DateTime(now.year, now.month, now.day - 1);
    final DateTime before = DateTime(now.year, now.month, now.day - 2);
    final MemoryJsonStore store = MemoryJsonStore(
      jsonEncode(<String, Object>{
        'dailyMinutes': <String, int>{
          _key(yesterday): 5,
          _key(before): 3,
        },
        'dailyActions': <String, int>{
          _key(yesterday): 1,
          _key(before): 1,
        },
      }),
    );
    final LearningController controller = LearningController(store: store);
    await controller.load();

    expect(controller.todayMinutes, 0);
    expect(controller.todayActions, 0);
    expect(controller.streakDays, 2);
    expect(controller.totalMinutes, 8);
    expect(controller.lastSevenDayMinutes[4], 3);
    expect(controller.lastSevenDayMinutes[5], 5);
    expect(controller.lastSevenDayMinutes[6], 0);
  });

  test('空存档时首页统计全部为 0', () async {
    final LearningController controller = LearningController();
    expect(controller.todayMinutes, 0);
    expect(controller.todayActions, 0);
    expect(controller.totalMinutes, 0);
    expect(controller.streakDays, 0);
    expect(controller.lastSevenDayMinutes.every((int m) => m == 0), isTrue);
  });
}
