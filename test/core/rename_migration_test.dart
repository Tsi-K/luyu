import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/account.dart';
import 'package:lvyu/core/json_store.dart';
import 'package:lvyu/core/legacy_keys.dart';
import 'package:lvyu/core/onboarding_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const String oldPrefix = 'lu' 'yu.';

  test('存储键从 luyu.* 迁到 lvyu.*：首次读取旧键并复制，新键优先，写入后清理旧键', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      '${oldPrefix}settings.v1': '{"language":"en"}',
    });
    const PrefsJsonStore store = PrefsJsonStore('lvyu.settings.v1');
    expect(await store.read(), '{"language":"en"}');
    SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('lvyu.settings.v1'), '{"language":"en"}');
    expect(prefs.getString('${oldPrefix}settings.v1'), '{"language":"en"}',
        reason: '迁移复制后先保留旧键，避免中途退出丢档');

    await store.write('{"language":"ms"}');
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('lvyu.settings.v1'), '{"language":"ms"}');
    expect(prefs.getString('${oldPrefix}settings.v1'), isNull);

    // 新键已存在时绝不被旧值覆盖。
    SharedPreferences.setMockInitialValues(<String, Object>{
      '${oldPrefix}learning.v1': 'old',
      'lvyu.learning.v1': 'new',
    });
    expect(await const PrefsJsonStore('lvyu.learning.v1').read(), 'new');
    await const PrefsJsonStore('lvyu.learning.v1').write(null);
    final SharedPreferences afterClear = await SharedPreferences.getInstance();
    expect(afterClear.getString('lvyu.learning.v1'), isNull);
    expect(afterClear.getString('${oldPrefix}learning.v1'), isNull);
  });

  test('LegacyStorageKeys 只为 lvyu.* 生成旧键映射', () {
    expect(LegacyStorageKeys.prefix, oldPrefix);
    expect(LegacyStorageKeys.forCurrent('lvyu.account.v1'),
        '${oldPrefix}account.v1');
    expect(LegacyStorageKeys.forCurrent('other.key'), isNull);
  });

  test('引导已读与本地学习档案都能从旧键无缝迁移', () async {
    final String accountJson = jsonEncode(<String, Object>{
      'name': '阿明',
      'city': '吉隆坡',
      'level': 'A1',
      'roleId': 'guide',
      'createdAt': '2026-01-01T00:00:00.000',
    });
    SharedPreferences.setMockInitialValues(<String, Object>{
      '${oldPrefix}onboarded.v1': true,
      '${oldPrefix}account.v1': accountJson,
    });

    expect(await PrefsOnboardingStore().isDone(), isTrue);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('lvyu.onboarded.v1'), isTrue);

    final PrefsAccountStore accounts = PrefsAccountStore();
    final LocalAccount? account = await accounts.read();
    expect(account?.name, '阿明');
    expect(prefs.getString('lvyu.account.v1'), accountJson);

    await accounts.clear();
    expect(prefs.getString('lvyu.account.v1'), isNull);
    expect(prefs.getString('${oldPrefix}account.v1'), isNull);
  });

  test('品牌改名后所有现行持久化键均为 lvyu.*', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await const PrefsJsonStore('lvyu.academy.v1').write('{}');
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), contains('lvyu.academy.v1'));
    expect(
        prefs.getKeys().where((String k) => k.startsWith(oldPrefix)), isEmpty);
  });
}
