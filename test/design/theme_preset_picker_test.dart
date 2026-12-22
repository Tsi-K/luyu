import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/widgets/theme_preset_picker.dart';

/// 八套主题在三种界面语言里的显示名（顺序：经典四套 + 汽水四套）。
const Map<String, List<String>> _namesByLanguage = <String, List<String>>{
  'zh': <String>[
    '南洋手帖',
    '暖砂陶土',
    '槟城靛蓝',
    '扶桑玫红',
    '芒果汽水',
    '蝶豆紫蓝',
    '斑兰薄荷',
    '火龙粉紫',
  ],
  'en': <String>[
    'Jalan-Jalan',
    'Warm terracotta',
    'Penang indigo',
    'Hibiscus rose',
    'Mango fizz',
    'Blue pea violet',
    'Pandan mint',
    'Dragonfruit punch',
  ],
  'ms': <String>[
    'Jalan-Jalan',
    'Terakota hangat',
    'Indigo Pulau Pinang',
    'Mawar sepat',
    'Soda mangga',
    'Ungu bunga telang',
    'Pudina pandan',
    'Soda buah naga',
  ],
};

const Map<String, List<String>> _groupsByLanguage = <String, List<String>>{
  'zh': <String>['手帖经典', '南洋汽水'],
  'en': <String>['Journal classics', 'Nanyang fizz'],
  'ms': <String>['Klasik jurnal', 'Soda Nanyang'],
};

Widget _host({
  required SettingsController settings,
  required LearningController learning,
  required Widget child,
  Brightness brightness = Brightness.light,
}) {
  return AppScope(
    settings: settings,
    learning: learning,
    child: MaterialApp(
      theme: AppTheme.forPreset(settings.themePreset, brightness),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('点主题卡片切换配色并回调：经典与四套汽水主题都可用', (
    WidgetTester tester,
  ) async {
    final SettingsController settings =
        SettingsController(language: AppLanguage.zh);
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    String? picked;
    await tester.pumpWidget(
      _host(
        settings: settings,
        learning: learning,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ThemePresetPicker(onSelected: (String id) => picked = id),
        ),
      ),
    );

    expect(find.text('手帖经典'), findsOneWidget);
    expect(find.text('南洋汽水'), findsOneWidget);
    for (final String name in _namesByLanguage['zh']!) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    for (final String id in <String>[
      'santai',
      'terracotta',
      'indigo',
      'rose',
      'mango',
      'telang',
      'pandan',
      'naga',
    ]) {
      expect(
        find.byKey(ValueKey<String>('theme.preset.$id')),
        findsOneWidget,
        reason: id,
      );
    }

    await tester.tap(find.text('扶桑玫红'));
    await tester.pumpAndSettle();
    expect(settings.themePreset, 'rose');
    expect(picked, 'rose');

    // v0.9.10 新增的四套主题：点选后立即写入同一份设置并触发回调。
    const List<(String, String)> fizz = <(String, String)>[
      ('芒果汽水', 'mango'),
      ('蝶豆紫蓝', 'telang'),
      ('斑兰薄荷', 'pandan'),
      ('火龙粉紫', 'naga'),
    ];
    for (final (String label, String id) in fizz) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(picked, id, reason: label);
      expect(settings.themePreset, id, reason: label);
      expect(tester.takeException(), isNull, reason: label);
    }
  });

  testWidgets('选择器随界面语言即时切换中文 / 英文 / 马来文名称与分组标题', (
    WidgetTester tester,
  ) async {
    final SettingsController settings =
        SettingsController(language: AppLanguage.zh);
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    await tester.pumpWidget(
      _host(
        settings: settings,
        learning: learning,
        child: const SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: ThemePresetPicker(),
        ),
      ),
    );

    for (final AppLanguage language in AppLanguage.values) {
      settings.setLanguage(language);
      await tester.pumpAndSettle();
      final String code = language.code;
      for (final String name in _namesByLanguage[code]!) {
        expect(find.text(name), findsOneWidget, reason: '$code · $name');
      }
      for (final String group in _groupsByLanguage[code]!) {
        expect(find.text(group), findsOneWidget, reason: '$code · $group');
      }
      expect(tester.takeException(), isNull, reason: code);
    }
  });

  testWidgets('深色主题下选择器同样渲染全部名称并可切换', (WidgetTester tester) async {
    final SettingsController settings = SettingsController(
      language: AppLanguage.en,
      themePreset: 'telang',
    );
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    await tester.pumpWidget(
      _host(
        settings: settings,
        learning: learning,
        brightness: Brightness.dark,
        child: const SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: ThemePresetPicker(),
        ),
      ),
    );
    expect(find.text('Nanyang fizz'), findsOneWidget);
    expect(find.text('Dragonfruit punch'), findsOneWidget);
    await tester.tap(find.text('Mango fizz'));
    await tester.pumpAndSettle();
    expect(settings.themePreset, 'mango');
    expect(tester.takeException(), isNull);
  });

  testWidgets('窄屏与大字号自动折列、不溢出，宽屏一排四张', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1800);
    addTearDown(tester.view.reset);
    final SettingsController settings =
        SettingsController(language: AppLanguage.zh);
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });

    Future<void> pumpAtWidth(double width) async {
      await tester.pumpWidget(
        _host(
          settings: settings,
          learning: learning,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: MediaQuery.withClampedTextScaling(
              minScaleFactor: 1.25,
              maxScaleFactor: 1.25,
              child: SizedBox(width: width, child: const ThemePresetPicker()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final double width in <double>[240, 320, 459, 460, 720, 900]) {
      await pumpAtWidth(width);
      expect(tester.takeException(), isNull, reason: 'width=$width');
      for (final String name in _namesByLanguage['zh']!) {
        expect(find.text(name), findsOneWidget, reason: 'width=$width · $name');
      }
      final double mangoY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('theme.preset.mango')))
          .dy;
      final double telangY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('theme.preset.telang')))
          .dy;
      final double roseY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('theme.preset.rose')))
          .dy;
      final double pandanY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('theme.preset.pandan')))
          .dy;
      final double nagaY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('theme.preset.naga')))
          .dy;
      if (width >= 460) {
        // 宽屏：每组四张卡在同一行，汽水组在经典组下方。
        expect(telangY, mangoY, reason: 'width=$width');
        expect(pandanY, mangoY, reason: 'width=$width');
        expect(pandanY, nagaY, reason: 'width=$width');
        expect(mangoY, greaterThan(roseY), reason: 'width=$width');
      } else {
        // 窄屏：每组四张折成两列两行。
        expect(telangY, mangoY, reason: 'width=$width');
        expect(pandanY, greaterThan(mangoY), reason: 'width=$width');
        expect(nagaY, pandanY, reason: 'width=$width');
      }
    }
  });
}
