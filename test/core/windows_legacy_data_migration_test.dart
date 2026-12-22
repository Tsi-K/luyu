import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/windows_legacy_data_migration.dart';

void main() {
  late Directory sandbox;
  late Directory oldRoot;
  late Directory newRoot;
  late File oldPrefs;
  late File newPrefs;

  WindowsLegacyDataMigrator migrator() =>
      WindowsLegacyDataMigrator(oldRoot: oldRoot, newRoot: newRoot);

  Future<void> writeJson(File file, Object value) async {
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(value), flush: true);
  }

  Future<Map<String, dynamic>> readJson(File file) async =>
      jsonDecode(await file.readAsString()) as Map<String, dynamic>;

  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('lvyu_prefs_migration_');
    oldRoot = Directory('${sandbox.path}${Platform.pathSeparator}Luyu'
        '${Platform.pathSeparator}Luyu');
    newRoot = Directory('${sandbox.path}${Platform.pathSeparator}Lvyu'
        '${Platform.pathSeparator}Lvyu');
    oldPrefs = File(
      '${oldRoot.path}${Platform.pathSeparator}'
      '${WindowsLegacyDataMigrator.preferencesFileName}',
    );
    newPrefs = File(
      '${newRoot.path}${Platform.pathSeparator}'
      '${WindowsLegacyDataMigrator.preferencesFileName}',
    );
  });

  tearDown(() async {
    if (await sandbox.exists()) {
      await sandbox.delete(recursive: true);
    }
  });

  test('合并旧目录与 v0.9.8 新目录：旧账号/进度优先、新键保留、旧键不复制、备份与归档', () async {
    await writeJson(oldPrefs, <String, Object>{
      'flutter.luyu.account.v1': 'old-account',
      'flutter.luyu.learning.v1': 'old-learning',
      'flutter.luyu.settings.v1': 'old-settings',
      'flutter.lvyu.settings.v1': 'canonical-settings',
      'flutter.lvyu.assistant.v1': 'canonical-assistant',
      'flutter.luyu.onboarded.v1': true,
      'leftover.custom': 7,
    });
    await writeJson(newPrefs, <String, Object>{
      'flutter.lvyu.account.v1': 'fresh-account',
      'flutter.lvyu.settings.v1': 'fresh-settings',
      'flutter.lvyu.guide.home.v1.seen': true,
      'flutter.lvyu.guide.coachmark.v1.seen': false,
    });
    final String beforeBackup = await newPrefs.readAsString();
    // v0.9.8 已在新目录创建了空模型文件夹；旧目录的模型应原样搬过去。
    await Directory('${newRoot.path}${Platform.pathSeparator}ai_models')
        .create(recursive: true);
    await Directory(
      '${oldRoot.path}${Platform.pathSeparator}ai_models'
      '${Platform.pathSeparator}pocket',
    ).create(recursive: true);
    await File(
      '${oldRoot.path}${Platform.pathSeparator}ai_models'
      '${Platform.pathSeparator}pocket${Platform.pathSeparator}model.bin',
    ).writeAsBytes(<int>[1, 2, 3, 4]);
    await Directory(
      '${oldRoot.path}${Platform.pathSeparator}asr_models',
    ).create(recursive: true);
    await File(
      '${oldRoot.path}${Platform.pathSeparator}asr_models'
      '${Platform.pathSeparator}tokens.txt',
    ).writeAsString('tokens');

    final WindowsDataMigrationResult result = await migrator().run();
    expect(result.status, WindowsDataMigrationStatus.migrated);
    expect(result.didAnything, isTrue);
    expect(result.movedDirectories, <String>['ai_models', 'asr_models']);
    expect(result.archivePath, isNotEmpty);
    expect(result.backupPath, isNotEmpty);
    expect(await oldRoot.exists(), isFalse, reason: '旧目录已归档，不会再被旧启动器写入');
    expect(await Directory(result.archivePath).exists(), isTrue);
    expect(await File(result.backupPath).readAsString(), beforeBackup);

    final Map<String, dynamic> merged = await readJson(newPrefs);
    expect(merged['flutter.lvyu.account.v1'], 'old-account',
        reason: 'v0.9.8 的全新空账号不应盖掉旧目录的真实账号');
    expect(merged['flutter.lvyu.learning.v1'], 'old-learning');
    expect(merged['flutter.lvyu.settings.v1'], 'canonical-settings',
        reason: '同一旧文件中已有 canonical 新键时优先');
    expect(merged['flutter.lvyu.assistant.v1'], 'canonical-assistant');
    expect(merged['flutter.lvyu.onboarded.v1'], isTrue);
    expect(merged['flutter.lvyu.guide.home.v1.seen'], isTrue,
        reason: '旧目录没有的新键保留现有值');
    expect(merged['flutter.lvyu.guide.coachmark.v1.seen'], false);
    expect(merged.containsKey('leftover.custom'), isFalse);
    expect(
      merged.keys.where((String k) => k.startsWith('flutter.luyu.')),
      isEmpty,
      reason: '只把旧键转换成新键，不把旧品牌键复制到新账号文件',
    );
    expect(
      await File(
        '${newRoot.path}${Platform.pathSeparator}ai_models'
        '${Platform.pathSeparator}pocket${Platform.pathSeparator}model.bin',
      ).readAsBytes(),
      <int>[1, 2, 3, 4],
    );
    expect(
      await File(
        '${newRoot.path}${Platform.pathSeparator}asr_models'
        '${Platform.pathSeparator}tokens.txt',
      ).exists(),
      isTrue,
    );
    expect(
      await File(
        '${newRoot.path}${Platform.pathSeparator}'
        '${WindowsLegacyDataMigrator.markerName}',
      ).exists(),
      isTrue,
    );
  });

  test('一次性标记：迁移后用户继续学习不会被再次覆盖', () async {
    await writeJson(oldPrefs, <String, Object>{
      'flutter.luyu.account.v1': 'old-account',
    });
    await writeJson(newPrefs, <String, Object>{
      'flutter.lvyu.account.v1': 'v099-account',
    });
    final WindowsDataMigrationResult first = await migrator().run();
    expect(first.status, WindowsDataMigrationStatus.migrated);
    final Map<String, dynamic> progressed = <String, dynamic>{
      'flutter.lvyu.account.v1': 'v099-account',
      'flutter.lvyu.learning.v1': 'progress-after-migration',
    };
    await writeJson(newPrefs, progressed);

    final WindowsDataMigrationResult second = await migrator().run();
    expect(second.status, WindowsDataMigrationStatus.alreadyMigrated);
    expect(await readJson(newPrefs), progressed);
  });

  test('旧数据损坏时不写入、不归档并允许下次重试', () async {
    oldPrefs.parent.createSync(recursive: true);
    await oldPrefs.writeAsString('{not valid json');
    await writeJson(newPrefs, <String, Object>{
      'flutter.lvyu.account.v1': 'keep-me',
    });
    final WindowsDataMigrationResult result = await migrator().run();
    expect(result.status, WindowsDataMigrationStatus.failed);
    expect(await readJson(newPrefs), <String, dynamic>{
      'flutter.lvyu.account.v1': 'keep-me',
    });
    expect(await oldRoot.exists(), isTrue);
    expect(
      await File(
        '${newRoot.path}${Platform.pathSeparator}'
        '${WindowsLegacyDataMigrator.markerName}',
      ).exists(),
      isFalse,
    );
  });

  test('目标模型目录非空时不覆盖；旧模型随旧目录留在归档', () async {
    await writeJson(oldPrefs, <String, Object>{
      'flutter.luyu.account.v1': 'old-account',
    });
    await writeJson(newPrefs, <String, Object>{
      'flutter.lvyu.account.v1': 'new-account',
    });
    final Directory oldAi = Directory(
      '${oldRoot.path}${Platform.pathSeparator}ai_models',
    )..createSync(recursive: true);
    File('${oldAi.path}${Platform.pathSeparator}old-model.bin')
        .writeAsStringSync('old-model');
    final Directory newAi = Directory(
      '${newRoot.path}${Platform.pathSeparator}ai_models',
    )..createSync(recursive: true);
    File('${newAi.path}${Platform.pathSeparator}new-model.bin')
        .writeAsStringSync('new-model');

    final WindowsDataMigrationResult result = await migrator().run();
    expect(result.status, WindowsDataMigrationStatus.migrated);
    expect(result.movedDirectories, isEmpty);
    expect(
        File('${newAi.path}${Platform.pathSeparator}new-model.bin')
            .existsSync(),
        isTrue);
    expect(
        File('${newAi.path}${Platform.pathSeparator}old-model.bin')
            .existsSync(),
        isFalse);
    expect(
      File(
        '${result.archivePath}${Platform.pathSeparator}ai_models'
        '${Platform.pathSeparator}old-model.bin',
      ).existsSync(),
      isTrue,
    );
    expect(
        (await readJson(newPrefs))['flutter.lvyu.account.v1'], 'old-account');
  });

  test('没有旧目录时不做任何事，也不提前写版本化标记', () async {
    await newRoot.create(recursive: true);
    final WindowsDataMigrationResult result = await migrator().run();
    expect(result.status, WindowsDataMigrationStatus.none);
    expect(await newPrefs.exists(), isFalse);
  });
}
