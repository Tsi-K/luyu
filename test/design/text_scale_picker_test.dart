import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/design/app_theme.dart';
import 'package:luyu/design/widgets/text_scale_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('字号选择器：四档点选即写入设置并更新选中态与示意文字', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings =
        SettingsController(language: AppLanguage.zh);
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    await tester.pumpWidget(
      AppScope(
        settings: settings,
        learning: learning,
        child: MaterialApp(
          theme: AppTheme.forPreset(settings.themePreset, Brightness.light),
          home: Scaffold(
            body: SingleChildScrollView(
              child: TextScalePicker(showPreview: true),
            ),
          ),
        ),
      ),
    );

    ChoiceChip chip(String name) =>
        tester.widget<ChoiceChip>(find.byKey(Key('textScale.option.$name')));

    expect(find.byType(ChoiceChip), findsNWidgets(4));
    expect(find.text('小号'), findsOneWidget);
    expect(find.text('标准'), findsOneWidget);
    expect(find.text('大'), findsOneWidget);
    expect(find.text('特大'), findsOneWidget);
    expect(find.text('预览：您好，请问需要什么帮助？'), findsOneWidget);
    expect(chip('small').selected, isFalse);
    expect(chip('standard').selected, isTrue);
    expect(chip('large').selected, isFalse);
    expect(chip('xlarge').selected, isFalse);

    await tester.tap(find.byKey(const Key('textScale.option.large')));
    await tester.pumpAndSettle();
    expect(settings.textScale, AppTextScales.large);
    expect(chip('standard').selected, isFalse);
    expect(chip('large').selected, isTrue);
    expect(chip('xlarge').selected, isFalse);

    await tester.tap(find.text('小号'));
    await tester.pumpAndSettle();
    expect(settings.textScale, AppTextScales.small);
    expect(chip('small').selected, isTrue);
    expect(chip('standard').selected, isFalse);

    // 通过可见档位文字点击，而不是只依赖测试 Key。
    await tester.tap(find.text('特大'));
    await tester.pumpAndSettle();
    expect(settings.textScale, AppTextScales.xlarge);
    expect(chip('standard').selected, isFalse);
    expect(chip('large').selected, isFalse);
    expect(chip('xlarge').selected, isTrue);
    expect(find.text('预览：您好，请问需要什么帮助？'), findsOneWidget);
  });

  testWidgets('字号选择器：中文 / English / Bahasa Melayu 三语文案完整', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final List<(AppLanguage, List<String>)> cases =
        <(AppLanguage, List<String>)>[
      (
        AppLanguage.zh,
        <String>['小号', '标准', '大', '特大', '预览：您好，请问需要什么帮助？'],
      ),
      (
        AppLanguage.en,
        <String>[
          'Small',
          'Standard',
          'Large',
          'Extra large',
          'Preview: Hello, how can I help you?',
        ],
      ),
      (
        AppLanguage.ms,
        <String>[
          'Kecil',
          'Standard',
          'Besar',
          'Sangat besar',
          'Pratonton: Helo, apa yang boleh saya bantu?',
        ],
      ),
    ];

    for (final (AppLanguage lang, List<String> labels) in cases) {
      final SettingsController settings = SettingsController(language: lang);
      final LearningController learning = LearningController();
      addTearDown(() {
        settings.dispose();
        learning.dispose();
      });
      await tester.pumpWidget(
        AppScope(
          settings: settings,
          learning: learning,
          child: MaterialApp(
            key: ValueKey<AppLanguage>(lang),
            theme: AppTheme.forPreset(settings.themePreset, Brightness.light),
            home: Scaffold(
              body: SingleChildScrollView(
                child: TextScalePicker(showPreview: true),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ChoiceChip), findsNWidgets(4), reason: '$lang');
      for (final String label in labels) {
        expect(find.text(label), findsOneWidget, reason: '$lang: $label');
      }
      expect(settings.textScale, AppTextScales.standard);
      expect(tester.takeException(), isNull, reason: '$lang 不应溢出');
      // 释放旧树，再验证下一种语言。
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
