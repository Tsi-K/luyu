import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/core/json_store.dart';
import 'package:luyu/data/models.dart';

/// 持久化：控制器把状态写进 JsonStore，新建的控制器能原样读回来。
void main() {
  test('学习记录写入存储，新控制器能读回', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final LearningController first = LearningController(store: store);
    first
      ..saveVocab('vocab.v001')
      ..toggleSaved('vocab.v002')
      ..markItemDone('exp.polite.01')
      ..markItemDone('gd.klcc')
      ..markPractised('oral.qa.001', selfScore: 4)
      ..recordResult(QuizResult(
        sceneId: 'sc.airport',
        correct: 2,
        total: 3,
        at: DateTime(2026, 1, 1),
      ))
      ..recordFollowRead(seconds: 12, grade: 2)
      ..recordFollowScore('exp.polite.01', 86);
    await Future<void>.delayed(Duration.zero);

    final LearningController second = LearningController(store: store);
    await second.load();

    expect(second.savedVocabIds, <String>{'vocab.v001', 'vocab.v002'});
    expect(second.isItemDone('exp.polite.01'), isTrue);
    expect(second.isItemDone('gd.klcc'), isTrue);
    expect(second.selfScoreFor('oral.qa.001'), 4);
    expect(second.resultFor('sc.airport')?.correct, 2);
    expect(second.recordedSeconds, 12);
    expect(second.followGradeCount(2), 1);
    expect(second.bestScoreFor('exp.polite.01'), 86);
  });

  test('resetAll 清空全部学习记录（含最佳成绩）并写回存储', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final LearningController c = LearningController(store: store)
      ..saveVocab('vocab.v001')
      ..recordFollowScore('exp.polite.01', 90)
      ..markItemDone('exp.polite.01');
    await Future<void>.delayed(Duration.zero);

    c.resetAll();
    await Future<void>.delayed(Duration.zero);

    expect(c.savedVocabIds, isEmpty);
    expect(c.doneItems, isEmpty);
    expect(c.bestScoreFor('exp.polite.01'), isNull);

    final LearningController again = LearningController(store: store);
    await again.load();
    expect(again.savedVocabIds, isEmpty);
    expect(again.bestScoreFor('exp.polite.01'), isNull);
  });

  test('损坏的存档被忽略，不抛出异常', () async {
    final MemoryJsonStore store = MemoryJsonStore('{not json');
    final LearningController learning = LearningController(store: store);
    await learning.load();
    expect(learning.savedVocabIds, isEmpty);
    expect(learning.doneItems, isEmpty);

    final MemoryJsonStore bad = MemoryJsonStore('[1,2,3]');
    final SettingsController settings = SettingsController(store: bad)..load();
    await Future<void>.delayed(Duration.zero);
    expect(settings.language, AppLanguage.zh);
  });

  test('设置写入存储，新控制器能读回', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    SettingsController(store: store)
      ..setLanguage(AppLanguage.ms)
      ..setShowPinyin(false)
      ..setSpeechRate(1.0)
      ..setThemeMode(ThemeMode.dark);
    await Future<void>.delayed(Duration.zero);

    final SettingsController second = SettingsController(store: store);
    await second.load();
    expect(second.language, AppLanguage.ms);
    expect(second.showPinyin, isFalse);
    expect(second.speechRate, 1.0);
    expect(second.themeMode, ThemeMode.dark);
  });
}
