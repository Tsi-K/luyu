import 'package:flutter/material.dart';

import 'app.dart';
import 'core/windows_legacy_data_migration.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 必须先于任何 SharedPreferences 读取：v0.9.8 的 ProductName 更名使旧
  // Windows 数据落在另一个 %APPDATA% 目录；这里一次性合并并归档旧目录。
  await WindowsLegacyDataMigrator.runForCurrentUser();
  runApp(const LvyuApp());
}
