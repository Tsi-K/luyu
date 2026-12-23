import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/widgets/text_scale_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 字号选择器 v0.9.14：四个档位收进同一个下拉菜单，不再平铺 ChoiceChip。
void main() {
  testWidgets('字号下拉：收起只显示当前档，展开后四档可选，选中即写入设置并更新预览', (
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

    final Finder field = find.byKey(const Key('textScale.select'));
    DropdownButton<double> dropdown() =>
        tester.widget<DropdownButton<double>>(field);

    expect(find.byType(DropdownButton<double>), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing, reason: '不再把四档铺成一排');
    expect(dropdown().value, AppTextScales.standard);
    expect(find.text('标准'), findsOneWidget, reason: '收起时只回显当前档位');
    for (final String name in <String>[
      'small',
      'standard',
      'large',
      'xlarge'
    ]) {
      expect(find.byKey(Key('textScale.option.$name')), findsNothing,
          reason: '下拉收起时选项 $name 不在树里');
    }
    expect(find.text('预览：您好，请问需要什么帮助？'), findsOneWidget);

    await tester.tap(field);
    await tester.pumpAndSettle();
    for (final (String name, String label) in <(String, String)>[
      ('small', '小号'),
      ('standard', '标准'),
      ('large', '大'),
      ('xlarge', '特大'),
    ]) {
      final Finder option = find.byKey(Key('textScale.option.$name'));
      expect(option, findsOneWidget, reason: label);
      expect(
        find.descendant(of: option, matching: find.text(label)),
        findsOneWidget,
        reason: '展开菜单里显示 $label',
      );
    }

    await tester.tap(find.byKey(const Key('textScale.option.large')));
    await tester.pumpAndSettle();
    expect(settings.textScale, AppTextScales.large);
    expect(dropdown().value, AppTextScales.large);
    expect(find.byKey(const Key('textScale.option.large')), findsNothing,
        reason: '选中后菜单收起，只留字段回显');
    expect(
      find.descendant(of: field, matching: find.text('大')),
      findsOneWidget,
    );
    expect(find.text('预览：您好，请问需要什么帮助？'), findsOneWidget);

    // 通过可见档位文字点击（不是只依赖测试 Key）。
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text('小号'));
    await tester.pumpAndSettle();
    expect(settings.textScale, AppTextScales.small);
    expect(dropdown().value, AppTextScales.small);
    expect(
      find.descendant(of: field, matching: find.text('小号')),
      findsOneWidget,
    );

    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('textScale.option.xlarge')));
    await tester.pumpAndSettle();
    expect(settings.textScale, AppTextScales.xlarge);
    expect(dropdown().value, AppTextScales.xlarge);
    expect(find.text('预览：您好，请问需要什么帮助？'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('字号下拉：中文 / English / Bahasa Melayu 三语文案完整，当前值与菜单均本地化', (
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

      expect(find.byType(DropdownButton<double>), findsOneWidget,
          reason: '$lang');
      expect(find.byType(ChoiceChip), findsNothing, reason: '$lang');
      expect(find.text(labels[1]), findsOneWidget,
          reason: '$lang 当前值 ${labels[1]}');
      expect(find.text(labels[4]), findsOneWidget, reason: '$lang 预览');
      expect(settings.textScale, AppTextScales.standard);
      for (int i = 0; i < 4; i++) {
        expect(
          find.text(labels[i]),
          i == 1 ? findsOneWidget : findsNothing,
          reason: '$lang 收起时只出现当前档位 ${labels[1]}，不出现 ${labels[i]}',
        );
      }

      await tester.tap(find.byKey(const Key('textScale.select')));
      await tester.pumpAndSettle();
      for (int i = 0; i < 4; i++) {
        final String name = <String>['small', 'standard', 'large', 'xlarge'][i];
        final Finder option = find.byKey(Key('textScale.option.$name'));
        expect(option, findsOneWidget, reason: '$lang ${labels[i]}');
        expect(
          find.descendant(of: option, matching: find.text(labels[i])),
          findsOneWidget,
          reason: '$lang ${labels[i]}',
        );
      }
      expect(tester.takeException(), isNull, reason: '$lang 不应溢出');
      // 释放旧树，再验证下一种语言。
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
