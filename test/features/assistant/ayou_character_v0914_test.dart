import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/json_store.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/tokens.dart';
import 'package:lvyu/features/academy/academy_controller.dart';
import 'package:lvyu/features/assistant/ayou_ai_service.dart';
import 'package:lvyu/features/assistant/ayou_assistant_controller.dart';
import 'package:lvyu/features/assistant/ayou_assistant_models.dart';
import 'package:lvyu/features/assistant/ayou_assistant_panel_view.dart';
import 'package:lvyu/features/assistant/ayou_assistant_scope.dart';
import 'package:lvyu/features/assistant/ayou_character.dart';
import 'package:lvyu/features/assistant/ayou_character_models.dart';
import 'package:lvyu/features/assistant/ayou_character_painter.dart';
import 'package:lvyu/features/assistant/ayou_character_state.dart';
import 'package:lvyu/features/assistant/ayou_character_wardrobe.dart';
import 'package:lvyu/features/assistant/ayou_float_badge.dart';

Widget _characterHost(
  Widget child, {
  AppLanguage language = AppLanguage.zh,
  Brightness brightness = Brightness.light,
  AyouAssistantController? controller,
  bool disableAnimations = false,
}) {
  final SettingsController settings = SettingsController(language: language);
  final LearningController learning = LearningController();
  addTearDown(() {
    settings.dispose();
    learning.dispose();
  });
  Widget app = MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.forPreset(settings.themePreset, brightness),
    builder: (BuildContext context, Widget? child) {
      if (!disableAnimations) {
        return child ?? const SizedBox.shrink();
      }
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child ?? const SizedBox.shrink(),
      );
    },
    home: Scaffold(
      backgroundColor: AppTheme.forPreset(
        settings.themePreset,
        brightness,
      ).scaffoldBackgroundColor,
      body: Center(child: child),
    ),
  );
  if (controller != null) {
    app = AyouAssistantScope(controller: controller, child: app);
  }
  return AppScope(settings: settings, learning: learning, child: app);
}

Future<AyouAssistantController> _makeController({
  required MemoryJsonStore store,
  DateTime Function()? clock,
}) async {
  final AcademyController academy = AcademyController(store: MemoryJsonStore());
  final LocalRuleAyouAiService rule = LocalRuleAyouAiService();
  final AyouAssistantController controller = AyouAssistantController(
    aiService: rule,
    academy: academy,
    store: store,
    clock: clock ?? () => DateTime(2026, 12, 23, 9, 0),
  );
  addTearDown(() {
    controller.dispose();
    rule.dispose();
    academy.dispose();
  });
  await controller.load();
  return controller;
}

void main() {
  group('阿游时间提醒', () {
    test('五个时段边界准确，夜间跨越午夜', () {
      expect(
          ayouDayPeriodAt(DateTime(2026, 12, 23, 5, 0)), AyouDayPeriod.morning);
      expect(ayouDayPeriodAt(DateTime(2026, 12, 23, 10, 59)),
          AyouDayPeriod.morning);
      expect(
          ayouDayPeriodAt(DateTime(2026, 12, 23, 11, 0)), AyouDayPeriod.noon);
      expect(
          ayouDayPeriodAt(DateTime(2026, 12, 23, 13, 59)), AyouDayPeriod.noon);
      expect(ayouDayPeriodAt(DateTime(2026, 12, 23, 14, 0)),
          AyouDayPeriod.afternoon);
      expect(ayouDayPeriodAt(DateTime(2026, 12, 23, 17, 29)),
          AyouDayPeriod.afternoon);
      expect(ayouDayPeriodAt(DateTime(2026, 12, 23, 17, 30)),
          AyouDayPeriod.evening);
      expect(ayouDayPeriodAt(DateTime(2026, 12, 23, 20, 59)),
          AyouDayPeriod.evening);
      expect(
          ayouDayPeriodAt(DateTime(2026, 12, 23, 21, 0)), AyouDayPeriod.night);
      expect(
          ayouDayPeriodAt(DateTime(2026, 12, 24, 0, 30)), AyouDayPeriod.night);
      expect(
          ayouDayPeriodAt(DateTime(2026, 12, 24, 4, 59)), AyouDayPeriod.night);
    });

    test('每个时段和三语提醒都有非空回退文案，外部注入优先', () {
      for (final AyouTimeReminderKind kind in AyouTimeReminderKind.values) {
        for (final AppLanguage language in AppLanguage.values) {
          expect(
            ayouTimeReminderText(kind, language).trim(),
            isNotEmpty,
            reason: '${kind.name}/${language.name} 需要回退文案',
          );
        }
      }
      expect(
        ayouTimeReminderText(
          AyouTimeReminderKind.morning,
          AppLanguage.zh,
          override: '  今天也要慢慢来。 ',
        ),
        '今天也要慢慢来。',
      );
      expect(
        ayouTimeReminderText(
          AyouTimeReminderKind.night,
          AppLanguage.en,
          override: '   ',
        ),
        ayouTimeReminderText(AyouTimeReminderKind.night, AppLanguage.en),
      );
    });

    test('连续学习满 45 分钟进入久学提醒，并优先于时段提醒', () {
      final DateTime morning = DateTime(2026, 12, 23, 9, 0);
      expect(
        ayouTimeReminderKindAt(
          morning.add(const Duration(minutes: 44, seconds: 59)),
          studyElapsed: const Duration(minutes: 44, seconds: 59),
        ),
        AyouTimeReminderKind.morning,
      );
      expect(
        ayouTimeReminderKindAt(
          morning.add(const Duration(minutes: 45)),
          studyElapsed: const Duration(minutes: 45),
        ),
        AyouTimeReminderKind.longStudy,
      );
      expect(
        ayouTimeReminderKindAt(
          DateTime(2026, 12, 23, 23, 0),
          studyElapsed: const Duration(minutes: 50),
        ),
        AyouTimeReminderKind.longStudy,
      );
    });
  });

  group('阿游姿势解析', () {
    final DateTime morning = DateTime(2026, 12, 23, 9, 0);

    AyouCharacterState resolve(
      AyouCharacterSignals signals, {
      DateTime? now,
      AppLanguage language = AppLanguage.zh,
      AyouCharacterReminderProvider? provider,
    }) {
      return resolveAyouCharacterState(
        signals: signals,
        now: now ?? morning,
        language: language,
        reminderProvider: provider,
      );
    }

    test('待机、问候、答题与气泡状态按优先级切换', () {
      expect(
          resolve(const AyouCharacterSignals()).pose, AyouCharacterPose.idle);
      expect(
        resolve(const AyouCharacterSignals(guidedTourReveal: true)).pose,
        AyouCharacterPose.greeting,
      );
      expect(
        resolve(
          const AyouCharacterSignals(
            guidedTourReveal: true,
            bubbleKind: AyouBubbleKind.wrong,
          ),
        ).pose,
        AyouCharacterPose.greeting,
      );
      expect(
        resolve(const AyouCharacterSignals(inQuestion: true)).pose,
        AyouCharacterPose.listening,
      );
      expect(
        resolve(
          const AyouCharacterSignals(inQuestion: true, recentlyCorrect: true),
        ).pose,
        AyouCharacterPose.happy,
      );
      expect(
        resolve(
          const AyouCharacterSignals(inQuestion: true, recentlyWrong: true),
        ).pose,
        AyouCharacterPose.thinking,
      );
      expect(
        resolve(const AyouCharacterSignals(bubbleKind: AyouBubbleKind.stay))
            .pose,
        AyouCharacterPose.explaining,
      );
      expect(
        resolve(const AyouCharacterSignals(bubbleKind: AyouBubbleKind.wrong))
            .pose,
        AyouCharacterPose.thinking,
      );
      expect(
        resolve(const AyouCharacterSignals(bubbleKind: AyouBubbleKind.home))
            .pose,
        AyouCharacterPose.reminding,
      );
    });

    test('聊天状态区分倾听、思考与讲解', () {
      expect(
        resolve(const AyouCharacterSignals(chatOpen: true)).pose,
        AyouCharacterPose.listening,
      );
      expect(
        resolve(const AyouCharacterSignals(chatOpen: true, sending: true)).pose,
        AyouCharacterPose.thinking,
      );
      expect(
        resolve(
          const AyouCharacterSignals(
            chatOpen: true,
            hasMessages: true,
            chatError: true,
          ),
        ).pose,
        AyouCharacterPose.listening,
      );
      expect(
        resolve(
          const AyouCharacterSignals(
            chatOpen: true,
            hasMessages: true,
            lastMessageFromAssistant: true,
          ),
        ).pose,
        AyouCharacterPose.explaining,
      );
    });

    test('夜间困倦、久学提醒与手动时间便笺同步', () {
      final AyouCharacterState night = resolve(
        const AyouCharacterSignals(),
        now: DateTime(2026, 12, 23, 23, 10),
      );
      expect(night.period, AyouDayPeriod.night);
      expect(night.pose, AyouCharacterPose.sleepy);
      expect(night.reminderKind, AyouTimeReminderKind.night);
      expect(night.longStudy, isFalse);

      final AyouCharacterState longStudy = resolve(
        const AyouCharacterSignals(
          inQuestion: true,
          studyElapsed: Duration(minutes: 45),
        ),
        now: morning.add(const Duration(minutes: 45)),
      );
      expect(longStudy.longStudy, isTrue);
      expect(longStudy.reminderKind, AyouTimeReminderKind.longStudy);
      expect(longStudy.pose, AyouCharacterPose.reminding);

      expect(
        resolve(
          const AyouCharacterSignals(bubbleKind: AyouBubbleKind.greeting),
        ).pose,
        AyouCharacterPose.greeting,
      );
      expect(
        resolve(
          const AyouCharacterSignals(bubbleKind: AyouBubbleKind.greeting),
          now: DateTime(2026, 12, 23, 19, 0),
        ).pose,
        AyouCharacterPose.reminding,
      );
      expect(
        resolve(
          const AyouCharacterSignals(bubbleKind: AyouBubbleKind.greeting),
          now: DateTime(2026, 12, 23, 23, 10),
        ).pose,
        AyouCharacterPose.sleepy,
      );
    });

    test('外部注入的提醒优先于默认三语文案', () {
      final AyouCharacterState state = resolve(
        const AyouCharacterSignals(),
        language: AppLanguage.ms,
        provider: (AyouTimeReminderKind kind, AppLanguage language) {
          if (kind == AyouTimeReminderKind.morning &&
              language == AppLanguage.ms) {
            return 'Selamat pagi daripada hos.';
          }
          return null;
        },
      );
      expect(state.reminderText, 'Selamat pagi daripada hos.');
      expect(ayouCharacterPoseLabel(state.pose, AppLanguage.zh), '待机');
      expect(ayouCharacterPoseLabel(state.pose, AppLanguage.en), 'Ready');
      expect(ayouCharacterPoseLabel(state.pose, AppLanguage.ms), 'Sedia');
    });
  });

  group('控制器形象接入与持久化', () {
    late DateTime now;
    late MemoryJsonStore store;
    late AcademyController academy;
    late LocalRuleAyouAiService rule;
    late AyouAssistantController controller;

    Future<void> setUpController({
      AyouCharacterReminderProvider? reminderProvider,
      MemoryJsonStore? existingStore,
    }) async {
      store = existingStore ?? MemoryJsonStore();
      academy = AcademyController(store: MemoryJsonStore());
      rule = LocalRuleAyouAiService();
      controller = AyouAssistantController(
        aiService: rule,
        academy: academy,
        store: store,
        clock: () => now,
        characterReminderProvider: reminderProvider,
      );
      await controller.load();
    }

    tearDown(() {
      controller.dispose();
      rule.dispose();
      academy.dispose();
    });

    setUp(() {
      now = DateTime(2026, 12, 23, 9, 0);
    });

    test('四套造型可选、可恢复默认，未知 id 被忽略且旧存档回退默认', () async {
      expect(ayouCharacterLooks, hasLength(4));
      expect(
        ayouCharacterLooks.map((AyouCharacterLookInfo l) => l.id).toSet(),
        <String>{'island', 'batik', 'kopi', 'forest'},
      );
      await setUpController();
      expect(controller.floatLookId, defaultAyouCharacterLookId);
      expect(controller.floatLook.look, AyouCharacterLook.islandGuide);
      expect(controller.characterState(AppLanguage.zh).look,
          AyouCharacterLook.islandGuide);

      controller.setFloatLook('batik');
      expect(controller.floatLookId, 'batik');
      expect(controller.floatLook.look, AyouCharacterLook.batikPoet);
      await Future<void>.delayed(Duration.zero);
      expect(store.value, contains('"floatLook":"batik"'));

      controller.setFloatLook('unknown');
      expect(controller.floatLookId, 'batik');

      controller.dispose();
      rule.dispose();
      academy.dispose();
      await setUpController(existingStore: store);
      expect(controller.floatLookId, 'batik',
          reason: '重启后从 lvyu.assistant.v1 恢复所选造型');

      controller.resetFloatAppearance();
      expect(controller.floatLookId, defaultAyouCharacterLookId);
      await Future<void>.delayed(Duration.zero);
      expect(store.value, contains('"floatLook":"island"'));
      controller.dispose();
      rule.dispose();
      academy.dispose();

      final MemoryJsonStore oldStore = MemoryJsonStore(
        '{"version":2,"floatScale":1.1,"floatLook":"missing"}',
      );
      await setUpController(existingStore: oldStore);
      expect(controller.floatLookId, defaultAyouCharacterLookId);
    });

    test('导览、提问、答对、答错与久学驱动姿势切换', () async {
      await setUpController();
      expect(controller.characterState(AppLanguage.zh).pose,
          AyouCharacterPose.idle);

      controller.beginGuidedTour();
      controller.revealAssistantForTour();
      expect(controller.characterState(AppLanguage.zh).pose,
          AyouCharacterPose.greeting);
      controller.endGuidedTour();
      expect(controller.characterState(AppLanguage.zh).pose,
          AyouCharacterPose.idle);

      controller.reportQuestionContext(
        pageId: 'p1',
        hint: ayouL10n('先听清题目。', 'Listen first.', 'Dengar dahulu.'),
      );
      expect(controller.characterState(AppLanguage.zh).pose,
          AyouCharacterPose.listening);

      controller.reportAnswer(correct: true, pageId: 'p1');
      expect(controller.characterState(AppLanguage.zh).pose,
          AyouCharacterPose.happy);
      expect(
        controller
            .characterState(
              AppLanguage.zh,
              now: now.add(const Duration(seconds: 5)),
            )
            .pose,
        AyouCharacterPose.listening,
      );

      controller.reportAnswer(
        correct: false,
        pageId: 'p1',
        hint: '再看一眼场景词。',
      );
      expect(controller.characterState(AppLanguage.zh).pose,
          AyouCharacterPose.thinking);

      now = now.add(const Duration(minutes: 45));
      final AyouCharacterState longStudy =
          controller.characterState(AppLanguage.zh);
      expect(longStudy.longStudy, isTrue);
      expect(longStudy.reminderKind, AyouTimeReminderKind.longStudy);
      expect(longStudy.pose, AyouCharacterPose.reminding);
      expect(controller.uiState(AppLanguage.zh).character, longStudy);

      controller.dispose();
      rule.dispose();
      academy.dispose();
      now = DateTime(2026, 12, 23, 23, 10);
      await setUpController();
      controller.reportQuestionContext(
        pageId: 'p2',
        hint: ayouL10n('先听清题目。', 'Listen first.', 'Dengar dahulu.'),
      );
      final AyouCharacterState night =
          controller.characterState(AppLanguage.zh);
      expect(night.period, AyouDayPeriod.night);
      expect(night.reminderKind, AyouTimeReminderKind.night);
      expect(night.pose, AyouCharacterPose.sleepy);
    });

    test('手动气泡采用时间提醒并尊重外部注入文案', () async {
      await setUpController(
        reminderProvider: (AyouTimeReminderKind kind, AppLanguage language) {
          if (kind == AyouTimeReminderKind.morning) {
            return language == AppLanguage.zh
                ? '晨间自定义提醒'
                : language == AppLanguage.en
                    ? 'Custom morning reminder'
                    : 'Peringatan pagi tersuai';
          }
          return null;
        },
      );
      expect(
        controller.uiState(AppLanguage.en).character!.reminderText,
        'Custom morning reminder',
      );
      controller.toggleExpanded(language: AppLanguage.en);
      final AyouBubbleData? bubble = controller.bubbleData(AppLanguage.en);
      expect(bubble, isNotNull);
      expect(bubble!.message, 'Custom morning reminder');
      expect(controller.characterState(AppLanguage.en).pose,
          AyouCharacterPose.greeting);
      controller.dismissBubble();

      controller.toggleExpanded(language: AppLanguage.zh);
      expect(
        controller.bubbleData(AppLanguage.zh)!.message,
        '晨间自定义提醒',
      );
    });
  });

  test('形象文案 key 固定，供外部本地化表接入', () {
    expect(AyouCharacterKeys.wardrobeTitle, 'ayou.character.wardrobe.title');
    expect(
      AyouCharacterKeys.wardrobeSubtitle,
      'ayou.character.wardrobe.subtitle',
    );
    expect(AyouCharacterKeys.time('morning'), 'ayou.character.time.morning');
    expect(AyouCharacterKeys.pose('idle'), 'ayou.character.pose.idle');
    expect(
      AyouCharacterKeys.lookName('island'),
      'ayou.character.look.island.name',
    );
    expect(
      AyouCharacterKeys.lookTagline('forest'),
      'ayou.character.look.forest.tagline',
    );
  });

  group('人形阿游组件', () {
    testWidgets('四套造型、八种姿势在明暗主题和多尺寸下完成矢量绘制', (
      WidgetTester tester,
    ) async {
      int index = 0;
      for (final Brightness brightness in Brightness.values) {
        for (final AyouCharacterLookInfo info in ayouCharacterLooks) {
          for (final AyouCharacterPose pose in AyouCharacterPose.values) {
            final double size = <double>[48, 96, 152][index % 3];
            final AyouCharacterState state = ayouDefaultCharacterState(
              lookId: info.id,
              now: DateTime(2026, 12, 23, 9, 0),
            ).copyWith(pose: pose);
            await tester.pumpWidget(
              _characterHost(
                AyouCharacter(
                  key: ValueKey<String>('matrix.$index'),
                  state: state,
                  size: size,
                  animate: false,
                ),
                brightness: brightness,
              ),
            );
            await tester.pump();
            final Finder finder = find.byType(AyouCharacter);
            expect(finder, findsOneWidget);
            final Size actual = tester.getSize(finder);
            expect(actual.height, moreOrLessEquals(size, epsilon: 0.01));
            expect(actual.width, moreOrLessEquals(size * 0.8, epsilon: 0.01));
            expect(
              find.descendant(of: finder, matching: find.byType(Image)),
              findsNothing,
              reason: '人形阿游不依赖图片资源，全部由 CustomPainter 完成',
            );
            final Iterable<CustomPaint> paints = tester
                .widgetList<CustomPaint>(
                  find.descendant(
                    of: finder,
                    matching: find.byType(CustomPaint),
                  ),
                )
                .where((CustomPaint p) => p.painter is AyouCharacterPainter);
            expect(paints, isNotEmpty);
            expect(
              tester.takeException(),
              isNull,
              reason: '${info.id}/${pose.name}/$brightness/$size 绘制异常',
            );
            index += 1;
          }
        }
      }
    });

    testWidgets('动作播放有限次后自然静止，减少动态效果时直接静态', (
      WidgetTester tester,
    ) async {
      final AyouCharacterState greeting =
          ayouDefaultCharacterState(now: DateTime(2026, 12, 23, 9, 0))
              .copyWith(pose: AyouCharacterPose.greeting);
      await tester.pumpWidget(
        _characterHost(AyouCharacter(state: greeting, size: 120)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 210));
      List<double> phases() {
        return tester
            .widgetList<CustomPaint>(
              find.descendant(
                of: find.byType(AyouCharacter),
                matching: find.byType(CustomPaint),
              ),
            )
            .map((CustomPaint p) => p.painter)
            .whereType<AyouCharacterPainter>()
            .map((AyouCharacterPainter p) => p.phase)
            .toList();
      }

      expect(
        phases().any((double p) => p > 0.01 && p < 0.99),
        isTrue,
        reason: '进入问候动作后相位应随时间变化',
      );
      await tester.pumpAndSettle();
      expect(
        phases()
            .every((double p) => p.abs() < 0.0001 || (p - 1).abs() < 0.0001),
        isTrue,
        reason: '有限循环结束后回到静止代表帧，不留下永久 ticker',
      );

      await tester.pumpWidget(
        _characterHost(
          AyouCharacter(state: greeting, size: 120),
          disableAnimations: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 240));
      expect(phases().every((double p) => p.abs() < 0.0001), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('v0.9.17 困倦改为趴着睡：静止轮廓横向铺开，不再直立打盹', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 400);
      addTearDown(tester.view.reset);
      final AyouCharacterState sleepy = ayouDefaultCharacterState(
        lookId: 'island',
        now: DateTime(2026, 12, 23, 14, 0),
      ).copyWith(pose: AyouCharacterPose.sleepy);
      await tester.pumpWidget(
        _characterHost(
          AyouCharacter(
            state: sleepy,
            size: 240,
            animate: false,
            showTimeCharm: false,
          ),
        ),
      );
      await tester.pump();
      final Finder boundaryFinder = find.descendant(
        of: find.byType(AyouCharacter),
        matching: find.byType(RepaintBoundary),
      );
      expect(boundaryFinder, findsWidgets);
      final RenderRepaintBoundary boundary =
          tester.renderObject<RenderRepaintBoundary>(boundaryFinder.first);
      late ui.Image image;
      late ByteData raw;
      await tester.runAsync(() async {
        image = await boundary.toImage(pixelRatio: 1);
        final ByteData? data =
            await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        expect(data, isNotNull);
        raw = data!;
      });
      final Uint8List bytes = raw.buffer.asUint8List();
      int minX = image.width;
      int maxX = -1;
      int minY = image.height;
      int maxY = -1;
      int opaque = 0;
      for (int y = 0; y < image.height; y += 1) {
        for (int x = 0; x < image.width; x += 1) {
          final int alpha = bytes[(y * image.width + x) * 4 + 3];
          if (alpha > 24) {
            opaque += 1;
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
            if (y < minY) minY = y;
            if (y > maxY) maxY = y;
          }
        }
      }
      image.dispose();
      expect(opaque, greaterThan(1000), reason: '角色应真实绘制出像素');
      final int width = maxX - minX + 1;
      final int height = maxY - minY + 1;
      expect(
        width / height,
        greaterThan(1.15),
        reason: '趴睡应以横向轮廓伏在地面上（测得 $width×$height），不能继续近直立的打盹轮廓',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('浮标取消圆框改用完整人形，并随衣橱实时换装', (
      WidgetTester tester,
    ) async {
      final AyouAssistantController controller =
          await _makeController(store: MemoryJsonStore());
      await tester.pumpWidget(
        _characterHost(
          AyouFloatBadge(
            palette: ayouFloatPalettes.first,
            scale: AyouFloatStyleLimits.defaultScale,
            highlight: false,
            labelLanguage: AppLanguage.zh,
          ),
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();
      final Finder badge = find.byType(AyouFloatBadge);
      // v0.9.16：100% 标准体量整体放大20%，默认档直接绘制为 76.8×88.8。
      final Size badgeSize = tester.getSize(badge);
      expect(badgeSize.width, moreOrLessEquals(76.8, epsilon: 0.1));
      expect(badgeSize.height, moreOrLessEquals(88.8, epsilon: 0.1));
      final Finder character =
          find.byKey(const ValueKey<String>('ayou.float.character'));
      expect(character, findsOneWidget);
      expect(find.descendant(of: badge, matching: character), findsOneWidget);
      expect(
        tester.widget<AyouCharacter>(character).state.look,
        AyouCharacterLook.islandGuide,
      );
      expect(
        tester
            .widgetList<DecoratedBox>(
          find.descendant(of: badge, matching: find.byType(DecoratedBox)),
        )
            .where((DecoratedBox box) {
          final Decoration decoration = box.decoration;
          return decoration is BoxDecoration &&
              decoration.shape == BoxShape.circle;
        }),
        isEmpty,
        reason: '默认浮标不应再有任何圆形头像框或圆底',
      );

      controller.setFloatLook('kopi');
      await tester.pumpAndSettle();
      expect(
        tester.widget<AyouCharacter>(character).state.look,
        AyouCharacterLook.kopiBuddy,
      );
      expect(find.text('阿游'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('时间提醒便笺展示当前时段文案与图标', (
      WidgetTester tester,
    ) async {
      final AyouCharacterState night = ayouDefaultCharacterState(
        now: DateTime(2026, 12, 23, 23, 10),
      );
      await tester.pumpWidget(
        _characterHost(
          Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: AyouTimeReminderPill(state: night),
          ),
        ),
      );
      await tester.pump();
      expect(find.text(night.reminderText), findsOneWidget);
      expect(
        find.byIcon(ayouTimeReminderIcon(AyouTimeReminderKind.night)),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('衣橱面板块展示四套造型，点选后持久化并更新预览', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(900, 1000);
      addTearDown(tester.view.reset);
      final MemoryJsonStore store = MemoryJsonStore();
      final AyouAssistantController controller =
          await _makeController(store: store);
      await tester.pumpWidget(
        _characterHost(
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: SizedBox(width: 760, child: const AyouWardrobePanel()),
          ),
          controller: controller,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('ayou.wardrobe.panel')),
        findsOneWidget,
      );
      for (final AyouCharacterLookInfo info in ayouCharacterLooks) {
        expect(
          find.byKey(ValueKey<String>('ayou.wardrobe.look.${info.id}')),
          findsOneWidget,
        );
      }
      expect(
        find.byKey(const ValueKey<String>('ayou.wardrobe.selected.island')),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      final Finder batik =
          find.byKey(const ValueKey<String>('ayou.wardrobe.look.batik'));
      await tester.ensureVisible(batik);
      await tester.tap(batik);
      await tester.pumpAndSettle();
      expect(controller.floatLookId, 'batik');
      expect(store.value, contains('"floatLook":"batik"'));
      expect(
        find.byKey(const ValueKey<String>('ayou.wardrobe.selected.batik')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('ayou.wardrobe.selected.island')),
        findsNothing,
      );
      final AyouCharacter preview = tester.widget<AyouCharacter>(
        find.byKey(const ValueKey<String>('ayou.wardrobe.preview.batik')),
      );
      expect(preview.state.look, AyouCharacterLook.batikPoet);
      expect(find.textContaining('当前造型：蜡染诗人'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('衣橱英文与马来文在窄屏两列下完整且不溢出', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 1000);
      addTearDown(tester.view.reset);
      final AyouAssistantController controller =
          await _makeController(store: MemoryJsonStore());
      for (final List<Object> entry in <List<Object>>[
        <Object>[AppLanguage.en, 'Ayou’s wardrobe'],
        <Object>[AppLanguage.ms, 'Almari Ayou'],
      ]) {
        await tester.pumpWidget(
          _characterHost(
            SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: SizedBox(width: 350, child: const AyouWardrobePanel()),
            ),
            language: entry[0] as AppLanguage,
            controller: controller,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(entry[1] as String), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('对话面板接入人形角色、时间便笺与消息头像', (
      WidgetTester tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(900, 900);
      addTearDown(tester.view.reset);
      final AyouAssistantController controller =
          await _makeController(store: MemoryJsonStore());
      final AyouAssistantUiState welcome = controller.uiState(AppLanguage.zh);
      expect(welcome.character, isNotNull);
      Widget panel(AyouAssistantUiState state) {
        return SizedBox(
          width: 420,
          height: 760,
          child: AyouAssistantPanelView(
            state: state,
            onSend: (_) {},
            onSuggestion: (_) {},
            onClear: () {},
            onClose: () {},
            onToggleMute: () {},
            onModelDownload: () {},
            onRetry: () {},
          ),
        );
      }

      await tester.pumpWidget(
        _characterHost(panel(welcome), controller: controller),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('ayou.panel.character')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('ayou.welcome.character')),
        findsOneWidget,
      );
      expect(find.text(welcome.character!.reminderText), findsOneWidget);

      final AyouAssistantUiState chatting = AyouAssistantUiState(
        modelState: welcome.modelState,
        modelStatusText: welcome.modelStatusText,
        character: welcome.character,
        isSending: true,
        messages: const <AyouChatMessage>[
          AyouChatMessage(
            id: 'm1',
            role: AyouChatRole.assistant,
            text: '先喝口水，我们再学下一句。',
            fromModel: true,
          ),
        ],
      );
      await tester.pumpWidget(
        _characterHost(panel(chatting), controller: controller),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('ayou.message.avatar.m1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('ayou.typing.character')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
