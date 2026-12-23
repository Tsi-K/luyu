import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/widgets/app_segmented_select.dart';
import 'package:lvyu/design/widgets/app_select.dart';
import 'package:lvyu/design/widgets/daily_goal_select.dart';
import 'package:lvyu/design/widgets/theme_mode_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 控件分工（v0.9.15）：
/// - 少而短的选项（明暗 3 项）用紧凑分段：全部直接可见，读屏逐个读出
///   按钮 + 是否选中，Tab / 回车 / 空格即可切换；
/// - 多而长的选项（每日目标 6 档）仍用下拉 AppSelect，收起时只留当前值。
Widget _host(
  SettingsController settings,
  LearningController learning,
  Widget child, {
  bool reduceMotion = false,
}) {
  return AppScope(
    settings: settings,
    learning: learning,
    child: MaterialApp(
      theme: AppTheme.forPreset(settings.themePreset, Brightness.light),
      builder: (BuildContext context, Widget? child) {
        if (!reduceMotion) {
          return child ?? const SizedBox.shrink();
        }
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('明暗分段：三个选项直接可见，读屏带分组名、按钮与选中语义，减弱动效立即完成', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings =
        SettingsController(language: AppLanguage.zh);
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    await tester.pumpWidget(_host(settings, learning, const ThemeModePicker()));
    expect(find.byType(AppSegmentedSelect<ThemeMode>), findsOneWidget);
    final Finder group =
        find.byKey(const Key('profile.appearance.modeSelect'));
    expect(tester.getSemantics(group).label, contains('明暗模式'));

    SemanticsNode option(String mode) => tester
        .getSemantics(find.byKey(ValueKey<String>('profile.appearance.mode.$mode')));
    for (final String mode in <String>['system', 'light', 'dark']) {
      final SemanticsData data = option(mode).getSemanticsData();
      expect(data.hasFlag(SemanticsFlag.isButton), isTrue, reason: mode);
      expect(data.hasAction(SemanticsAction.tap), isTrue, reason: mode);
    }
    expect(option('system').label, '跟随系统');
    expect(option('light').label, '浅色');
    expect(option('dark').label, '深色');
    expect(option('system').getSemanticsData().hasFlag(SemanticsFlag.isSelected),
        isTrue);
    expect(option('light').getSemanticsData().hasFlag(SemanticsFlag.isSelected),
        isFalse);

    // 减弱动效：选中态过渡时长解析为 0，切换仍然即时生效。
    await tester.pumpWidget(
      _host(settings, learning, const ThemeModePicker(), reduceMotion: true),
    );
    await tester.pumpAndSettle();
    final AnimatedContainer surface = tester.widget<AnimatedContainer>(
      find
          .descendant(
            of: find.byType(ThemeModePicker),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    expect(surface.duration, Duration.zero, reason: '系统开启减弱动态时立即完成');
    await tester.tap(find.byKey(const Key('profile.appearance.mode.light')));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.light);
    expect(option('light').getSemanticsData().hasFlag(SemanticsFlag.isSelected),
        isTrue);
    expect(option('system').getSemanticsData().hasFlag(SemanticsFlag.isSelected),
        isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('明暗分段：键盘 Tab 聚焦、回车 / 空格切换，点击一次直达', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings =
        SettingsController(language: AppLanguage.zh);
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    await tester.pumpWidget(_host(settings, learning, const ThemeModePicker()));
    // 焦点从第一个选项开始：Tab 聚焦后空格激活「跟随系统」（保持 system）。
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus, isNotNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.system);

    // 下一次 Tab 应落在第二个选项「浅色」，回车选中；再 Tab 到「深色」。
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.light,
        reason: '键盘遍历到「浅色」后回车选中并即时生效');

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.dark);

    // 指针一次点按即可直达任意一段，无需展开菜单。
    await tester.tap(find.byKey(const Key('profile.appearance.mode.light')));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.light);
    expect(tester.takeException(), isNull);
  });

  testWidgets('多档设置（每日目标 6 档）仍用下拉：收起只显示当前值，展开后选中即回调', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings =
        SettingsController(language: AppLanguage.zh);
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    int? picked;
    await tester.pumpWidget(
      _host(
        settings,
        learning,
        DailyGoalSelect(
          value: 10,
          onChanged: (int value) => picked = value,
        ),
      ),
    );
    expect(find.byType(AppSelect<int>), findsOneWidget);
    final Finder field = find.byKey(const Key('dailyGoal.select'));
    expect(
      tester.widget<DropdownButton<int>>(field).value,
      10,
    );
    for (final int minutes in kDailyGoalMinuteOptions) {
      expect(find.byKey(ValueKey<String>('dailyGoal.option.$minutes')),
          findsNothing,
          reason: '6 档目标收在下拉里，不铺满页面');
    }
    await tester.tap(field);
    await tester.pumpAndSettle();
    final Finder option = find.byKey(const ValueKey<String>('dailyGoal.option.15'));
    expect(option, findsOneWidget);
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(picked, 15);
    expect(find.byKey(const ValueKey<String>('dailyGoal.option.15')),
        findsNothing);
    expect(tester.takeException(), isNull);
  });
}
