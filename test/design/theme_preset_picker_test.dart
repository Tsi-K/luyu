import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/widgets/theme_preset_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

const List<String> _ids = <String>[
  'santai',
  'terracotta',
  'indigo',
  'rose',
  'mango',
  'telang',
  'pandan',
  'naga',
];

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
  testWidgets('主题配色是一个下拉菜单：收起只显示当前主题，展开列出经典+汽水八套，选中即写入并回调', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    // 足够高，让 8 项菜单无需滚动即可全部断言。
    tester.view.physicalSize = const Size(600, 1200);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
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

    final Finder field = find.byKey(const Key('theme.preset.select'));
    DropdownButton<String> dropdown() =>
        tester.widget<DropdownButton<String>>(field);

    expect(find.byType(ThemePresetPicker), findsOneWidget);
    expect(find.byType(DropdownButton<String>), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(dropdown().value, 'santai');
    expect(find.text('南洋手帖'), findsOneWidget, reason: '收起时只回显当前主题');
    for (final String name in _namesByLanguage['zh']!.skip(1)) {
      expect(find.text(name), findsNothing, reason: '收起时不出现 $name');
    }
    for (final String id in _ids) {
      expect(find.byKey(ValueKey<String>('theme.preset.$id')), findsNothing,
          reason: '收起时选项 $id 不在树里');
    }
    expect(find.byType(PresetSwatches), findsOneWidget,
        reason: '当前值前面只保留一枚主题色点预览');

    await tester.tap(field);
    await tester.pumpAndSettle();
    for (int i = 0; i < _ids.length; i++) {
      final Finder option =
          find.byKey(ValueKey<String>('theme.preset.${_ids[i]}'));
      expect(option, findsOneWidget, reason: _ids[i]);
      expect(
        find.descendant(
          of: option,
          matching: find.text(_namesByLanguage['zh']![i]),
        ),
        findsOneWidget,
        reason: '菜单显示本地化名称 ${_namesByLanguage['zh']![i]}',
      );
      expect(
        find.descendant(of: option, matching: find.byType(PresetSwatches)),
        findsOneWidget,
        reason: '每项带自己的主题色点预览',
      );
      expect(
        find.descendant(
          of: option,
          matching: find.text(_groupsByLanguage['zh']![i < 4 ? 0 : 1]),
        ),
        findsOneWidget,
        reason: '每项副标题标明所属系列',
      );
    }

    // 用可见名称点击（不是只依赖测试 Key）。
    await tester.tap(find.text('扶桑玫红'));
    await tester.pumpAndSettle();
    expect(settings.themePreset, 'rose');
    expect(picked, 'rose');
    expect(dropdown().value, 'rose');
    expect(find.text('扶桑玫红'), findsOneWidget, reason: '收起后字段回显新主题');
    expect(find.text('南洋手帖'), findsNothing);
    expect(
        find.byKey(const ValueKey<String>('theme.preset.rose')), findsNothing,
        reason: '选中后菜单收起');

    // v0.9.10 新增的四套汽水主题：展开下拉 → 选中后立即写入同一份设置并回调。
    const List<(String, String)> fizz = <(String, String)>[
      ('芒果汽水', 'mango'),
      ('蝶豆紫蓝', 'telang'),
      ('斑兰薄荷', 'pandan'),
      ('火龙粉紫', 'naga'),
    ];
    for (final (String label, String id) in fizz) {
      expect(find.byKey(ValueKey<String>('theme.preset.$id')), findsNothing,
          reason: '菜单已收起');
      await tester.tap(field);
      await tester.pumpAndSettle();
      final Finder option = find.byKey(ValueKey<String>('theme.preset.$id'));
      expect(option, findsOneWidget, reason: label);
      expect(
        find.descendant(of: option, matching: find.text(label)),
        findsOneWidget,
        reason: label,
      );
      await tester.tap(option);
      await tester.pumpAndSettle();
      expect(picked, id, reason: label);
      expect(settings.themePreset, id, reason: label);
      expect(dropdown().value, id, reason: label);
      expect(find.byKey(ValueKey<String>('theme.preset.$id')), findsNothing);
      expect(
        find.descendant(of: field, matching: find.text(label)),
        findsOneWidget,
        reason: '字段显示 $label',
      );
      expect(tester.takeException(), isNull, reason: label);
    }
  });

  testWidgets('选择器随界面语言即时切换中文 / 英文 / 马来文名称与系列说明', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 1200);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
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
    final Finder field = find.byKey(const Key('theme.preset.select'));

    for (final AppLanguage language in AppLanguage.values) {
      settings.setLanguage(language);
      await tester.pumpAndSettle();
      final String code = language.code;
      final List<String> names = _namesByLanguage[code]!;
      expect(find.text(names.first), findsOneWidget,
          reason: '$code 收起字段回显当前主题 ${names.first}');
      for (final String name in names.skip(1)) {
        expect(find.text(name), findsNothing, reason: '$code 收起时不铺开 $name');
      }

      await tester.tap(field);
      await tester.pumpAndSettle();
      for (int i = 0; i < _ids.length; i++) {
        final Finder option =
            find.byKey(ValueKey<String>('theme.preset.${_ids[i]}'));
        expect(option, findsOneWidget, reason: '$code · ${_ids[i]}');
        expect(
          find.descendant(of: option, matching: find.text(names[i])),
          findsOneWidget,
          reason: '$code · ${names[i]}',
        );
        final String group = _groupsByLanguage[code]![i < 4 ? 0 : 1];
        expect(
          find.descendant(of: option, matching: find.text(group)),
          findsOneWidget,
          reason: '$code · ${names[i]} · $group',
        );
      }
      // 选中当前项收起菜单，继续验证下一种语言。
      await tester
          .tap(find.byKey(const ValueKey<String>('theme.preset.santai')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('theme.preset.santai')),
          findsNothing);
      expect(tester.takeException(), isNull, reason: code);
    }
  });

  testWidgets('深色主题下同样只显示当前值，展开后可切换主题', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 1200);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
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
    expect(find.text('Blue pea violet'), findsOneWidget);
    expect(find.text('Dragonfruit punch'), findsNothing);
    expect(find.text('Nanyang fizz'), findsNothing);
    await tester.tap(find.byKey(const Key('theme.preset.select')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('theme.preset.naga')),
        matching: find.text('Dragonfruit punch'),
      ),
      findsOneWidget,
    );
    expect(find.text('Nanyang fizz'), findsNWidgets(4),
        reason: '四项汽水主题各自带系列说明');
    expect(find.text('Journal classics'), findsNWidgets(4));
    await tester.tap(find.byKey(const ValueKey<String>('theme.preset.mango')));
    await tester.pumpAndSettle();
    expect(settings.themePreset, 'mango');
    expect(find.text('Mango fizz'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('窄屏与大字号：下拉收起只占一行且不溢出，展开的浮层菜单仍可操作', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1800);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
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
      expect(tester.takeException(), isNull, reason: 'width=$width 收起态不溢出');
      final Finder field = find.byKey(const Key('theme.preset.select'));
      expect(field, findsOneWidget, reason: 'width=$width');
      expect(find.text('南洋手帖'), findsOneWidget, reason: 'width=$width 只显示当前主题');
      for (final String name in _namesByLanguage['zh']!.skip(1)) {
        expect(find.text(name), findsNothing,
            reason: 'width=$width 不再把 $name 铺成网格');
      }
      expect(find.byType(PresetSwatches), findsOneWidget);
      final Rect fieldRect = tester.getRect(field);
      expect(fieldRect.left, greaterThanOrEqualTo(0), reason: 'width=$width');
      expect(fieldRect.right, lessThanOrEqualTo(12 + width + 0.1),
          reason: 'width=$width 字段不超出容器');
      expect(fieldRect.width, closeTo(width < 460 ? width : 460, 5),
          reason: 'width=$width 下拉在窄屏占满可用宽度，宽屏最多 460px');
      expect(fieldRect.height, lessThan(90), reason: 'width=$width 收起时只占一行');

      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'width=$width 展开菜单不溢出');
      expect(find.byKey(const ValueKey<String>('theme.preset.santai')),
          findsOneWidget,
          reason: 'width=$width 菜单可打开');
      await tester
          .tap(find.byKey(const ValueKey<String>('theme.preset.santai')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('theme.preset.santai')),
          findsNothing,
          reason: 'width=$width 选中当前项后收起');
    }
  });
}
