import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/json_store.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/features/academy/academy_controller.dart';
import 'package:lvyu/features/assistant/ayou_ai_service.dart';
import 'package:lvyu/features/assistant/ayou_assistant_controller.dart';
import 'package:lvyu/features/assistant/ayou_assistant_models.dart';
import 'package:lvyu/features/assistant/ayou_assistant_scope.dart';
import 'package:lvyu/features/assistant/ayou_float_badge.dart';
import 'package:lvyu/features/assistant/ayou_character.dart';
import 'package:lvyu/features/settings/ayou_appearance_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AyouAssistantController> _pumpPanel(
  WidgetTester tester, {
  AppLanguage language = AppLanguage.zh,
  double width = 800,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 1400);
  addTearDown(tester.view.reset);
  final SettingsController settings = SettingsController(language: language);
  final LearningController learning = LearningController();
  final AcademyController academy = AcademyController(store: MemoryJsonStore());
  final LocalRuleAyouAiService rule = LocalRuleAyouAiService();
  final AyouAssistantController controller = AyouAssistantController(
    aiService: rule,
    academy: academy,
    store: MemoryJsonStore(),
  );
  addTearDown(() {
    controller.dispose();
    rule.dispose();
    academy.dispose();
    settings.dispose();
    learning.dispose();
  });
  await tester.pumpWidget(
    AppScope(
      settings: settings,
      learning: learning,
      child: AyouAssistantScope(
        controller: controller,
        child: MaterialApp(
          theme: AppTheme.forPreset(settings.themePreset, Brightness.light),
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: AyouAppearanceSettingsPanel(),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  testWidgets('气泡提醒可关闭也能在设置里重新打开', (WidgetTester tester) async {
    final AyouAssistantController controller = await _pumpPanel(tester);
    final Finder toggle = find.byKey(
      const ValueKey<String>('settings.ayou.bubbleReminders'),
    );
    expect(toggle, findsOneWidget);
    await tester.ensureVisible(toggle);
    expect(controller.muted, isFalse);
    await tester.tap(toggle);
    await tester.pump();
    expect(controller.muted, isTrue);
    expect(find.textContaining('已关闭主动提醒'), findsOneWidget);
    await tester.tap(toggle);
    await tester.pump();
    expect(controller.muted, isFalse);
    expect(tester.takeException(), isNull);
  });

  test('浮窗外观设置：默认值、范围校验、恢复默认并随助手存档恢复', () async {
    final MemoryJsonStore store = MemoryJsonStore();
    final AcademyController academy =
        AcademyController(store: MemoryJsonStore());
    final LocalRuleAyouAiService rule = LocalRuleAyouAiService();
    final AyouAssistantController controller = AyouAssistantController(
      aiService: rule,
      academy: academy,
      store: store,
    );
    await controller.load();
    expect(controller.floatScale, AyouFloatStyleLimits.defaultScale);
    expect(controller.floatOpacity, AyouFloatStyleLimits.defaultOpacity);
    expect(controller.floatPalette.id, defaultAyouFloatPaletteId);
    expect(controller.floatHighlight, isFalse, reason: 'v0.9.5 起默认保持安静：不画高亮光环');
    expect(controller.floatPalette.color, const Color(0xFFF2B441));

    controller.setFloatScale(1.2);
    controller.setFloatOpacity(0.7);
    controller.setFloatPalette('coral');
    controller.setFloatHighlight(true);
    expect(controller.floatScale, 1.2);
    expect(controller.floatOpacity, 0.7);
    expect(controller.floatPalette.id, 'coral');
    expect(controller.floatHighlight, isTrue);
    await Future<void>.delayed(Duration.zero);
    controller.dispose();
    rule.dispose();
    academy.dispose();

    final AcademyController academy2 =
        AcademyController(store: MemoryJsonStore());
    final LocalRuleAyouAiService rule2 = LocalRuleAyouAiService();
    final AyouAssistantController restored = AyouAssistantController(
      aiService: rule2,
      academy: academy2,
      store: store,
    );
    await restored.load();
    expect(restored.floatScale, 1.2);
    expect(restored.floatOpacity, 0.7);
    expect(restored.floatPalette.id, 'coral');
    expect(restored.floatHighlight, isTrue, reason: 'v2 存档中用户显式开启的高亮在重启后保留');

    // 超出范围的值钳制到有效区间；未知配色不生效。
    restored.setFloatScale(9);
    expect(restored.floatScale, AyouFloatStyleLimits.maxScale);
    restored.setFloatOpacity(0.1);
    expect(restored.floatOpacity, AyouFloatStyleLimits.minOpacity);
    restored.setFloatScale(0.01);
    expect(restored.floatScale, AyouFloatStyleLimits.minScale);
    restored.setFloatOpacity(2);
    expect(restored.floatOpacity, AyouFloatStyleLimits.maxOpacity);
    restored.setFloatPalette('unknown');
    expect(restored.floatPalette.id, 'coral');

    restored.resetFloatAppearance();
    expect(restored.floatScale, AyouFloatStyleLimits.defaultScale);
    expect(restored.floatOpacity, AyouFloatStyleLimits.defaultOpacity);
    expect(restored.floatPalette.id, defaultAyouFloatPaletteId);
    expect(restored.floatHighlight, isFalse);
    restored.dispose();
    rule2.dispose();
    academy2.dispose();

    // 存档损坏 / 旧版没有外观字段：回退默认，不阻断加载。
    final MemoryJsonStore broken = MemoryJsonStore(
      '{"floatScale":"big","floatOpacity":"bad","floatPalette":"nope","floatHighlight":"yes"}',
    );
    final AcademyController academy3 =
        AcademyController(store: MemoryJsonStore());
    final LocalRuleAyouAiService rule3 = LocalRuleAyouAiService();
    final AyouAssistantController fallback = AyouAssistantController(
      aiService: rule3,
      academy: academy3,
      store: broken,
    );
    await fallback.load();
    expect(fallback.floatScale, AyouFloatStyleLimits.defaultScale);
    expect(fallback.floatOpacity, AyouFloatStyleLimits.defaultOpacity);
    expect(fallback.floatPalette.id, defaultAyouFloatPaletteId);
    expect(fallback.floatHighlight, isFalse);
    fallback.dispose();
    rule3.dispose();
    academy3.dispose();
  });

  test('旧 v1 存档一次性迁移为默认关闭，v2 才尊重显式开启', () async {
    final MemoryJsonStore store = MemoryJsonStore(
      '{"version":1,"muted":true,"floatHighlight":true,'
      '"floatScale":1.1,"messages":[{"id":"m1","role":"user","text":"你好"}]}',
    );
    final AcademyController academy =
        AcademyController(store: MemoryJsonStore());
    final LocalRuleAyouAiService rule = LocalRuleAyouAiService();
    final AyouAssistantController controller = AyouAssistantController(
      aiService: rule,
      academy: academy,
      store: store,
    );
    await controller.load();
    expect(controller.floatHighlight, isFalse,
        reason: '旧版本会随意外观/聊天写入默认 true，升级时一次性收敛为关闭');
    expect(controller.muted, isTrue);
    expect(controller.floatScale, 1.1);
    expect(controller.messages, hasLength(1));
    controller.setFloatHighlight(true);
    await Future<void>.delayed(Duration.zero);
    controller.dispose();
    rule.dispose();
    academy.dispose();

    final AcademyController academy2 =
        AcademyController(store: MemoryJsonStore());
    final LocalRuleAyouAiService rule2 = LocalRuleAyouAiService();
    final AyouAssistantController reopened = AyouAssistantController(
      aiService: rule2,
      academy: academy2,
      store: store,
    );
    await reopened.load();
    expect(reopened.floatHighlight, isTrue, reason: '迁移后用户主动开启应写入 v2 并跨重启保留');
    reopened.dispose();
    rule2.dispose();
    academy2.dispose();
  });

  testWidgets('外观面板：滑块、配色、高亮、预览与恢复默认即时更新', (
    WidgetTester tester,
  ) async {
    final AyouAssistantController controller = await _pumpPanel(tester);
    expect(find.byKey(const ValueKey<String>('settings.ayou.preview')),
        findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('settings.ayou.floatScale')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('settings.ayou.floatOpacity')),
      findsOneWidget,
    );
    for (final AyouFloatPalette palette in ayouFloatPalettes) {
      expect(
        find.byKey(ValueKey<String>('settings.ayou.palette.${palette.id}')),
        findsOneWidget,
      );
    }
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.textContaining('透明底的全身角色'), findsOneWidget);
    expect(find.textContaining('不画圆形头像框'), findsOneWidget);
    expect(find.byType(AyouCharacter), findsWidgets);
    expect(find.textContaining('高亮关'), findsOneWidget);

    tester
        .widget<Slider>(
          find.byKey(const ValueKey<String>('settings.ayou.floatScale')),
        )
        .onChanged!(1.2);
    await tester.pump();
    expect(controller.floatScale, 1.2);
    expect(find.text('120%'), findsOneWidget);

    tester
        .widget<Slider>(
          find.byKey(const ValueKey<String>('settings.ayou.floatOpacity')),
        )
        .onChanged!(0.65);
    await tester.pump();
    expect(controller.floatOpacity, 0.65);
    expect(find.text('65%'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('settings.ayou.palette.coral')),
    );
    await tester.pump();
    expect(controller.floatPalette.id, 'coral');
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    AyouFloatBadge preview = tester.widget<AyouFloatBadge>(
      find.byKey(const ValueKey<String>('settings.ayou.preview')),
    );
    expect(preview.palette.id, 'coral');
    expect(preview.scale, 1.2);
    expect(preview.opacity, 0.65);
    expect(preview.highlight, isFalse);
    expect(find.textContaining('高亮关'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey<String>('settings.ayou.highlight')),
    );
    await tester.pumpAndSettle();
    expect(controller.floatHighlight, isTrue);
    preview = tester.widget<AyouFloatBadge>(
      find.byKey(const ValueKey<String>('settings.ayou.preview')),
    );
    expect(preview.highlight, isTrue);
    expect(find.textContaining('高亮开'), findsOneWidget);

    final Finder reset = find.byKey(
      const ValueKey<String>('settings.ayou.reset'),
    );
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(controller.floatScale, AyouFloatStyleLimits.defaultScale);
    expect(controller.floatOpacity, AyouFloatStyleLimits.defaultOpacity);
    expect(controller.floatPalette.id, defaultAyouFloatPaletteId);
    expect(controller.floatHighlight, isFalse);
    expect(find.text('100%'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('外观面板英文与马来文完整，窄屏不溢出', (
    WidgetTester tester,
  ) async {
    await _pumpPanel(tester, language: AppLanguage.en, width: 390);
    expect(find.text('Live preview'), findsOneWidget);
    expect(find.text('Floating icon size'), findsOneWidget);
    expect(find.text('Opacity'), findsOneWidget);
    expect(find.text('Accent colour'), findsOneWidget);
    expect(find.text('Highlight halo'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await _pumpPanel(tester, language: AppLanguage.ms, width: 390);
    expect(find.text('Pratonton langsung'), findsOneWidget);
    expect(find.text('Saiz ikon terapung'), findsOneWidget);
    expect(find.text('Kelegapan'), findsOneWidget);
    expect(find.text('Warna aksen'), findsOneWidget);
    expect(find.text('Halo sorotan'), findsOneWidget);
    expect(find.text('Tetapkan semula'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
