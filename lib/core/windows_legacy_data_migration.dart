import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// 一次性把旧 Windows 安装的数据领地迁入新 Lvyu 数据目录。
///
/// 根因：`path_provider_windows` 把 SharedPreferences 放在
/// `%APPDATA%\<CompanyName>\<ProductName>\shared_preferences.json`。v0.9.7 的
/// 版本资源是 Luyu，v0.9.8 改为 Lvyu，于是同一个用户被分成了两个独立账号，
/// 且仓库内旧的键名迁移只会在“同一个文件”里发生。这里在启动、任何
/// SharedPreferences 读取之前做一次跨目录合并，并迁移模型下载目录。
@immutable
class WindowsDataMigrationResult {
  const WindowsDataMigrationResult({
    required this.status,
    this.copiedKeys = const <String>[],
    this.movedDirectories = const <String>[],
    this.backupPath = '',
    this.archivePath = '',
  });

  final WindowsDataMigrationStatus status;
  final List<String> copiedKeys;
  final List<String> movedDirectories;
  final String backupPath;
  final String archivePath;

  bool get didAnything => status == WindowsDataMigrationStatus.migrated;
}

enum WindowsDataMigrationStatus { none, migrated, alreadyMigrated, failed }

class WindowsLegacyDataMigrator {
  const WindowsLegacyDataMigrator({
    required this.oldRoot,
    required this.newRoot,
  });

  final Directory oldRoot;
  final Directory newRoot;

  static const String markerName = '.luyu-to-lvyu-migration-v099.done';
  static const String backupName =
      'shared_preferences.before-v099-migration.json';
  static const String preferencesFileName = 'shared_preferences.json';
  static const String _legacyPrefix = 'flutter.luyu.';
  static const String _currentPrefix = 'flutter.lvyu.';
  static const List<String> _modelDirectories = <String>[
    'ai_models',
    'asr_models',
  ];

  /// 生产入口：只在 Windows 桌面进程调用，并且必须早于第一次
  /// `SharedPreferences.getInstance()`（后者会缓存并随后覆盖磁盘文件）。
  static Future<WindowsDataMigrationResult> runForCurrentUser() async {
    if (kIsWeb || !Platform.isWindows) {
      return const WindowsDataMigrationResult(
        status: WindowsDataMigrationStatus.none,
      );
    }
    try {
      final String? appData = Platform.environment['APPDATA'];
      if (appData == null || appData.isEmpty) {
        return const WindowsDataMigrationResult(
          status: WindowsDataMigrationStatus.none,
        );
      }
      final String sep = Platform.pathSeparator;
      final Directory oldRoot = Directory('$appData${sep}Luyu${sep}Luyu');
      final Directory newRoot = await getApplicationSupportDirectory();
      final WindowsLegacyDataMigrator migrator = WindowsLegacyDataMigrator(
        oldRoot: oldRoot,
        newRoot: newRoot,
      );
      return await migrator.run();
    } on Object {
      // 迁移失败不能阻断启动；旧目录与目标数据都保持原样，下次还能再试。
      return const WindowsDataMigrationResult(
        status: WindowsDataMigrationStatus.failed,
      );
    }
  }

  Future<WindowsDataMigrationResult> run() async {
    final String sep = Platform.pathSeparator;
    final File marker = File('${newRoot.path}$sep$markerName');
    if (await marker.exists()) {
      return const WindowsDataMigrationResult(
        status: WindowsDataMigrationStatus.alreadyMigrated,
      );
    }
    if (!await oldRoot.exists()) {
      return const WindowsDataMigrationResult(
        status: WindowsDataMigrationStatus.none,
      );
    }
    final File oldPrefs = File('${oldRoot.path}$sep$preferencesFileName');
    final File newPrefs = File('${newRoot.path}$sep$preferencesFileName');
    final bool hasOldPrefs = await oldPrefs.exists();
    final List<String> oldModelDirs = <String>[
      for (final String name in _modelDirectories)
        if (await Directory('${oldRoot.path}$sep$name').exists()) name,
    ];
    if (!hasOldPrefs && oldModelDirs.isEmpty) {
      return const WindowsDataMigrationResult(
        status: WindowsDataMigrationStatus.none,
      );
    }
    try {
      await newRoot.create(recursive: true);
      List<String> copiedKeys = <String>[];
      String backupPath = '';
      if (hasOldPrefs) {
        final String oldRaw = await oldPrefs.readAsString();
        final Object? oldDecoded = jsonDecode(oldRaw);
        if (oldDecoded is! Map<String, dynamic>) {
          throw const FormatException('legacy preferences are not an object');
        }
        final String? existingRaw =
            await newPrefs.exists() ? await newPrefs.readAsString() : null;
        Map<String, dynamic> existing = <String, dynamic>{};
        if (existingRaw != null && existingRaw.trim().isNotEmpty) {
          try {
            final Object? parsed = jsonDecode(existingRaw);
            if (parsed is Map<String, dynamic>) {
              existing = parsed;
            }
          } on FormatException {
            // 损坏的当前文件仍原样备份，迁移以旧账号为准重建。
          }
        }
        // 来源旧目录里可能同时有早期 luyu.* 键和 v0.9.8 写入的 lvyu.* 键。
        // 有已转换的新键时以它为准，没有才把旧键名改成新键名；不复制旧键名。
        final Map<String, dynamic> fromOld = <String, dynamic>{};
        for (final MapEntry<String, dynamic> entry in oldDecoded.entries) {
          final String key = entry.key;
          if (key.startsWith(_legacyPrefix)) {
            final String converted =
                '$_currentPrefix${key.substring(_legacyPrefix.length)}';
            fromOld.putIfAbsent(converted, () => entry.value);
          }
        }
        for (final MapEntry<String, dynamic> entry in oldDecoded.entries) {
          if (entry.key.startsWith(_currentPrefix)) {
            fromOld[entry.key] = entry.value;
          }
        }
        final Map<String, dynamic> merged = <String, dynamic>{
          for (final MapEntry<String, dynamic> entry in existing.entries)
            if (!entry.key.startsWith(_legacyPrefix) &&
                !entry.key.startsWith(_currentPrefix))
              entry.key: entry.value,
          // 当前新目录里的多数值来自 v0.9.8 的“全新账号”，以旧目录累积的
          // 真实学习记录为主；旧目录没有的键（如新导览已看）保留现有值。
          ...fromOld,
        };
        for (final MapEntry<String, dynamic> entry in existing.entries) {
          if (entry.key.startsWith(_currentPrefix) &&
              !merged.containsKey(entry.key)) {
            merged[entry.key] = entry.value;
          }
        }
        if (existing.isNotEmpty || (existingRaw?.isNotEmpty ?? false)) {
          final File backup = File('${newRoot.path}$sep$backupName');
          await backup.writeAsString(existingRaw!, flush: true);
          backupPath = backup.path;
        }
        await newPrefs.writeAsString(jsonEncode(merged), flush: true);
        copiedKeys = fromOld.keys.toList(growable: false)..sort();
      }
      final List<String> movedDirectories = <String>[];
      for (final String name in oldModelDirs) {
        final Directory oldSub = Directory('${oldRoot.path}$sep$name');
        final Directory newSub = Directory('${newRoot.path}$sep$name');
        final bool targetEmpty =
            !await newSub.exists() || await newSub.list().isEmpty;
        if (targetEmpty) {
          if (await newSub.exists()) {
            await newSub.delete(recursive: true);
          }
          await oldSub.rename(newSub.path);
          movedDirectories.add(name);
        }
      }
      // 旧目录完整改名归档，不再让旧 luyu.exe 继续写入同一份旧账号；
      // 如文件被老进程占用而改名失败，迁移本身仍已完成并写入 marker。
      String archivePath = '';
      try {
        final String parent = oldRoot.parent.path;
        Directory archive = Directory(
          '$parent${sep}Luyu.before-lvyu-v099',
        );
        if (await archive.exists()) {
          archive = Directory(
            '$parent${sep}Luyu.before-lvyu-v099-${DateTime.now().millisecondsSinceEpoch}',
          );
        }
        await oldRoot.rename(archive.path);
        archivePath = archive.path;
      } on FileSystemException {
        // 旧进程占用时保留旧目录，用户可手动退出旧启动器后删除。
      }
      await marker.writeAsString(
        jsonEncode(<String, Object?>{
          'version': '0.9.9',
          'source': oldRoot.path,
          'copiedKeys': copiedKeys.length,
          'movedDirectories': movedDirectories,
          'archived': archivePath.isNotEmpty,
        }),
        flush: true,
      );
      return WindowsDataMigrationResult(
        status: WindowsDataMigrationStatus.migrated,
        copiedKeys: copiedKeys,
        movedDirectories: movedDirectories,
        backupPath: backupPath,
        archivePath: archivePath,
      );
    } on Object {
      return const WindowsDataMigrationResult(
        status: WindowsDataMigrationStatus.failed,
      );
    }
  }
}
