import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/design/app_theme.dart';
import 'package:luyu/design/widgets/theme_preset_picker.dart';

void main() {
  testWidgets('点主题卡片切换配色并回调', (WidgetTester tester) async {
    final SettingsController settings =
        SettingsController(language: AppLanguage.zh);
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    String? picked;
    await tester.pumpWidget(
      AppScope(
        settings: settings,
        learning: learning,
        child: MaterialApp(
          theme: AppTheme.forPreset(settings.themePreset, Brightness.light),
          home: Scaffold(
            body: ThemePresetPicker(onSelected: (String id) => picked = id),
          ),
        ),
      ),
    );

    expect(find.text('海岸绿松'), findsOneWidget);
    expect(find.text('暖砂陶土'), findsOneWidget);
    expect(find.text('槟城靛蓝'), findsOneWidget);
    expect(find.text('扶桑玫红'), findsOneWidget);

    await tester.tap(find.text('扶桑玫红'));
    await tester.pump();
    expect(settings.themePreset, 'rose');
    expect(picked, 'rose');
  });
}
