import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/widgets/text_scale_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 字号选择器 v0.9.15：四档短名称直接平铺为紧凑分段控件（全部可见、一点即换）；
/// 窄屏 / 长马来文 / 特大字号下一行放不下时自动换成可换行的胶囊平铺。
void main() {
  testWidgets('字号分段：四档全部直接可见，一点即写入设置并更新预览', (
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
              padding: const EdgeInsets.all(20),
              child: TextScalePicker(showPreview: true),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('textScale.select')), findsOneWidget);
    expect(find.byType(DropdownButton<double>), findsNothing,
        reason: '只有 4 个短档位，不再藏进下拉');
    expect(find.byType(ChoiceChip), findsNothing,
        reason: '用统一的紧凑分段控件，不用松散的 ChoiceChip');
    for (final (String name, String label) in <(String, String)>[
      ('small', '小号'),
      ('standard', '标准'),
      ('large', '大'),
      ('xlarge', '特大'),
    ]) {
      final Finder option = find.byKey(Key('textScale.option.$name'));
      expect(option, findsOneWidget, reason: '$label 直接可见');
      expect(
        find.descendant(of: option, matching: find.text(label)),
        findsOneWidget,
      );
      expect(tester.getSize(option).height, greaterThanOrEqualTo(44),
          reason: '$label 的可点热区 ≥44px');
    }
    expect(find.text('预览：您好，请问需要什么帮助？'), findsOneWidget);
    bool selected(String name) => tester
        .getSemantics(find.byKey(Key('textScale.option.$name')))
        .getSemanticsData()
        .hasFlag(SemanticsFlag.isSelected);
    expect(selected('standard'), isTrue,
        reason: '当前档位在读屏里标记为已选中');
    expect(selected('large'), isFalse);

    // 点按可见档位文字（不是只依赖测试 Key）。
    await tester.tap(find.text('大'));
    await tester.pumpAndSettle();
    expect(settings.textScale, AppTextScales.large);
    expect(selected('large'), isTrue);
    expect(selected('standard'), isFalse);
    expect(find.text('预览：您好，请问需要什么帮助？'), findsOneWidget);

    await tester.tap(find.byKey(const Key('textScale.option.small')));
    await tester.pumpAndSettle();
    expect(settings.textScale, AppTextScales.small);

    await tester.tap(find.byKey(const Key('textScale.option.xlarge')));
    await tester.pumpAndSettle();
    expect(settings.textScale, AppTextScales.xlarge);
    expect(find.text('预览：您好，请问需要什么帮助？'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('字号分段：中文 / English / Bahasa Melayu 三语文案完整，均直接可见', (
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
                padding: const EdgeInsets.all(16),
                child: TextScalePicker(showPreview: true),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DropdownButton<double>), findsNothing, reason: '$lang');
      expect(find.byType(ChoiceChip), findsNothing, reason: '$lang');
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
      expect(find.text(labels[4]), findsOneWidget, reason: '$lang 预览');
      expect(settings.textScale, AppTextScales.standard);
      await tester.tap(find.byKey(const Key('textScale.option.large')));
      await tester.pumpAndSettle();
      expect(settings.textScale, AppTextScales.large, reason: '$lang');
      expect(tester.takeException(), isNull, reason: '$lang 不应溢出');
      // 释放旧树，再验证下一种语言。
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('自适应：360 宽一行放得下时保持单行分段；280 宽 + 马来文 + 1.25 倍字号自动换行且不溢出', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController settings = SettingsController(
      language: AppLanguage.ms,
      textScale: AppTextScales.xlarge,
    );
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });

    Future<void> pumpAt(double width, double textScale) async {
      await tester.pumpWidget(
        AppScope(
          settings: settings,
          learning: learning,
          child: MaterialApp(
            key: ValueKey<String>('w$width-s$textScale'),
            theme: AppTheme.forPreset(settings.themePreset, Brightness.light),
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(
                  size: Size(width, 700),
                  textScaler: TextScaler.linear(textScale),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: width - 32,
                    child: const TextScalePicker(showPreview: true),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final List<String> names = <String>[
      'small',
      'standard',
      'large',
      'xlarge'
    ];

    // 360 宽（内容 328）+ 中文 + 标准字号：一行四段。
    settings.setLanguage(AppLanguage.zh);
    await pumpAt(360, 1.0);
    expect(tester.takeException(), isNull);
    final Set<double> topsRow = <double>{
      for (final String name in names)
        tester.getRect(find.byKey(Key('textScale.option.$name'))).top,
    };
    expect(topsRow.length, 1, reason: '放得下就保持一行分段');
    for (final String name in names) {
      final Rect rect = tester.getRect(find.byKey(Key('textScale.option.$name')));
      expect(rect.left, greaterThanOrEqualTo(15));
      expect(rect.right, lessThanOrEqualTo(360 - 15));
    }

    // 280 宽（内容 248）+ 1.25 倍字号：马来文长词放不下，换行平铺。
    settings.setLanguage(AppLanguage.ms);
    await pumpAt(280, 1.25);
    expect(tester.takeException(), isNull, reason: '窄屏 + 大字号不溢出');
    final Set<double> topsWrapped = <double>{
      for (final String name in names)
        tester.getRect(find.byKey(Key('textScale.option.$name'))).top,
    };
    expect(topsWrapped.length, greaterThan(1), reason: '放不下才换行');
    for (final String name in names) {
      final Finder option = find.byKey(Key('textScale.option.$name'));
      expect(option, findsOneWidget, reason: '$name 仍直接可见');
      final Rect rect = tester.getRect(option);
      expect(rect.left, greaterThanOrEqualTo(15), reason: name);
      expect(rect.right, lessThanOrEqualTo(280 - 15 + 0.1), reason: name);
      expect(rect.height, greaterThanOrEqualTo(44), reason: name);
    }
    await tester.ensureVisible(find.byKey(const Key('textScale.option.xlarge')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('textScale.option.xlarge')));
    await tester.pumpAndSettle();
    expect(settings.textScale, AppTextScales.xlarge);
    expect(tester.takeException(), isNull);
  });
}
