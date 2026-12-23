import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/widgets/theme_mode_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  testWidgets('下拉字段：读屏读出字段名、当前值与按钮语义，收起时未选选项不进入语义树，减弱动效立即完成', (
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
    final Finder field = find.byKey(const Key('profile.appearance.modeSelect'));
    final SemanticsNode node = tester.getSemantics(field);
    expect(node.label, contains('明暗模式'), reason: '读屏先读字段名');
    expect(node.label, contains('跟随系统'), reason: '读屏同时读出当前选项');
    expect(node.getSemanticsData().hasFlag(SemanticsFlag.isButton), isTrue);
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    expect(node.label, isNot(contains('浅色')), reason: '收起时未展开的选项不进入语义树');

    // 减弱动效：边框/聚焦过渡时长解析为 0，选项切换仍然即时生效。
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
    expect(surface.duration, Duration.zero, reason: '系统开启减弱动态时，下拉边框过渡立即完成');
    await tester.tap(find.byKey(const Key('profile.appearance.modeSelect')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile.appearance.mode.light')));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.light);
    expect(tester.takeException(), isNull);
  });

  testWidgets('下拉字段键盘可聚焦、回车展开、方向键移动并选中，Esc 收起后焦点回字段', (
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
    final Finder field = find.byKey(const Key('profile.appearance.modeSelect'));
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(
        find.byKey(const Key('profile.appearance.mode.dark')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile.appearance.mode.dark')), findsNothing);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'AppSelect',
        reason: '收起菜单后焦点回到字段');

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(
        find.byKey(const Key('profile.appearance.mode.dark')), findsOneWidget,
        reason: '回车展开下拉菜单');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.light,
        reason: '方向键从当前项移到「浅色」，回车选中并即时生效');
    expect(find.byKey(const Key('profile.appearance.mode.dark')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
