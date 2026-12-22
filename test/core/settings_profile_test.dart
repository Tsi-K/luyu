import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/json_store.dart';

/// 引导页的三项选择要真正落到本机设置里，首页才能据此调整推荐与目标。
void main() {
  test('引导页选择写入本地，重新加载后仍保留', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final SettingsController first = SettingsController(store: store);
    await first.load();
    first.saveOnboardingProfile(
      roleId: 'frontdesk',
      level: 'A2',
      goalMinutes: 25,
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));

    final SettingsController second = SettingsController(store: store);
    await second.load();
    expect(second.onboardingRoleId, 'frontdesk');
    expect(second.onboardingLevel, 'A2');
    expect(second.dailyGoalMinutes, 25);
  });

  test('异常值回退到安全范围', () async {
    final SettingsController settings =
        SettingsController(store: MemoryJsonStore());
    settings.saveOnboardingProfile(
      roleId: '  ',
      level: 'C2',
      goalMinutes: 999,
    );
    expect(settings.onboardingRoleId, 'guide');
    expect(settings.onboardingLevel, 'A1');
    expect(settings.dailyGoalMinutes, 120);

    settings.saveOnboardingProfile(
      roleId: 'fnb',
      level: 'B1',
      goalMinutes: 1,
    );
    expect(settings.onboardingRoleId, 'fnb');
    expect(settings.onboardingLevel, 'B1');
    expect(settings.dailyGoalMinutes, 5);
  });
}
