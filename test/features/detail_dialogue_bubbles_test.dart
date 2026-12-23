import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/audio/audio_scope.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/content/content_scope.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/tokens.dart';
import 'package:lvyu/design/widgets/playing_bars.dart';
import 'package:lvyu/content/scene_photo.dart';
import 'package:lvyu/design/widgets/character_avatar.dart';
import 'package:lvyu/features/detail/content_detail_page.dart';

/// 场景课对话气泡的布局回归（0.8.1）：
///
/// 0.8.0 的根因是 `_ExchangeList` 的 Column 默认 crossAxisAlignment=center，
/// 而 `_Bubble` 收缩包裹自身宽度，于是每个气泡各自居中后再被单侧 32px
/// padding 偏移：问句中心约 623.5、答句约 655.5（正文中心 640），既没贴左
/// 也没贴右，宽度也随句子长短乱跳。这里按真实渲染色块矩形的像素锚点断言。
void main() {
  Future<DialogueScene> loadDining(WidgetTester tester, double width,
      {double height = 5000}) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ContentLoadResult result = await ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ).load();
    return result.bundle.dialogue.scenes
        .firstWhere((DialogueScene s) => s.id == 'dlg.dining');
  }

  Future<void> pumpDialogue(
    WidgetTester tester, {
    required DialogueScene scene,
    required FakeSpeechPlayer player,
    Brightness brightness = Brightness.light,
    AppLanguage language = AppLanguage.zh,
  }) async {
    final ContentLoadResult result = await ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ).load();
    final SettingsController settings = SettingsController(language: language);
    addTearDown(settings.dispose);
    await tester.pumpWidget(AppScope(
      settings: settings,
      learning: LearningController(),
      child: ContentScope(
        result: result,
        child: AudioScope(
          recorder: FakeRecorder(),
          player: player,
          recognizer: FakeRecognizer(supported: false),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.forPalette(
              brightness == Brightness.light
                  ? AppPalette.light
                  : AppPalette.dark,
            ),
            home: ContentDetailPage.dialogue(scene: scene),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  for (final ({String name, double width}) viewport
      in <({String name, double width})>[
    (name: '手机 390', width: 390),
    (name: '窄屏 320', width: 320),
    (name: '桌面 1280', width: 1280),
  ]) {
    testWidgets('${viewport.name}：问句贴左、当前答句贴右，宽度受 640/可用宽约束',
        (WidgetTester tester) async {
      final DialogueScene scene = await loadDining(tester, viewport.width);
      final FakeSpeechPlayer player = FakeSpeechPlayer();
      await pumpDialogue(tester, scene: scene, player: player);
      expect(tester.takeException(), isNull);

      // AppScrollView: Center > ConstrainedBox(maxWidth: 860) > ListView。
      // v0.9.15 手机紧凑密度：左右 16（<600）；桌面保持 20。
      final double pagePadding = viewport.width < 600 ? 16 : 20;
      final double contentWidth = math.min(viewport.width, 860);
      final double contentLeft =
          (viewport.width - contentWidth) / 2 + pagePadding;
      final double contentRight =
          contentLeft + contentWidth - pagePadding * 2;
      final double available = contentWidth - pagePadding * 2;
      final double expectedMaxBubble =
          math.min(640, available - (available < 420 ? 16 : 32));

      final RegExp keyPattern =
          RegExp(r'^detail\.bubble\.(dlg\.dining\.\d+)\.(q|a\d+)$');
      final List<Element> bubbles = find
          .byWidgetPredicate((Widget widget) =>
              widget is Container &&
              widget.key is ValueKey<String> &&
              keyPattern.hasMatch((widget.key! as ValueKey<String>).value))
          .evaluate()
          .toList();
      expect(bubbles.length, 10,
          reason: '5 个回合 × (1 问 + 1 个当前选中的答句)，不再把所有备选同时堆在对话里');

      for (final Element element in bubbles) {
        final String key = (element.widget.key! as ValueKey<String>).value;
        final Match match = keyPattern.firstMatch(key)!;
        final String exchangeId = match.group(1)!;
        final String kind = match.group(2)!;
        final Rect rect = tester.getRect(find.byKey(ValueKey<String>(key)));
        expect(rect.width, lessThanOrEqualTo(expectedMaxBubble + 0.01),
            reason: '$exchangeId.$kind 不应超过气泡宽度上限');
        expect(rect.width, greaterThan(0));
        expect(rect.left, greaterThanOrEqualTo(contentLeft - 0.01),
            reason: '$exchangeId.$kind 不应越过正文左缘');
        expect(rect.right, lessThanOrEqualTo(contentRight + 0.01),
            reason: '$exchangeId.$kind 不应越过正文右缘');
        if (kind == 'q') {
          expect(rect.left, moreOrLessEquals(contentLeft, epsilon: 0.01),
              reason: '$exchangeId 问句必须贴正文左缘');
          expect(rect.center.dx, lessThan(viewport.width / 2),
              reason: '$exchangeId 问句应在左半侧');
        } else {
          expect(rect.right, moreOrLessEquals(contentRight, epsilon: 0.01),
              reason: '$exchangeId.$kind 答句必须贴正文右缘');
          expect(rect.center.dx, greaterThan(viewport.width / 2),
              reason: '$exchangeId.$kind 答句应在右半侧');
        }
      }

      // 每个回合内：当前答句整体位于问句右侧并贴右锚（真交替）。
      for (final DialogueExchange exchange in scene.exchanges) {
        final Rect q = tester.getRect(
            find.byKey(ValueKey<String>('detail.bubble.${exchange.id}.q')));
        final Rect a1 = tester.getRect(
            find.byKey(ValueKey<String>('detail.bubble.${exchange.id}.a1')));
        expect(a1.left, greaterThan(q.left));
        expect(a1.right, greaterThan(q.right));
        expect(a1.right, moreOrLessEquals(contentRight, epsilon: 0.01));
      }

      final String firstQ = scene.exchanges.first.prompt.text.zh;
      final Text qText = tester.widget<Text>(find.text(firstQ).first);
      expect(qText.textAlign, TextAlign.start, reason: '问句正文左对齐');
      final DialogueExchange second = scene.exchanges[1];
      for (final String value in <String>[
        second.answers[0].text.zh,
        second.answers[0].text.pinyin,
        second.answers[0].text.en,
      ]) {
        final Text t = tester.widget<Text>(find.text(value).first);
        expect(t.textAlign, TextAlign.start,
            reason: '答句右锚时，内部中文/拼音/英文仍须左对齐：$value');
      }
    });
  }

  testWidgets('可替换答句真正切换：选答法 2 替换气泡，再点气泡只播选中句的音频', (
    WidgetTester tester,
  ) async {
    final DialogueScene scene = await loadDining(tester, 390, height: 844);
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(milliseconds: 300));
    await pumpDialogue(tester, scene: scene, player: player);
    final DialogueExchange exchange = scene.exchanges.first;

    final Finder firstAnswer =
        find.byKey(const ValueKey<String>('detail.bubble.dlg.dining.01.a1'));
    expect(firstAnswer, findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('detail.bubble.dlg.dining.01.a2')),
      findsNothing,
      reason: '默认只显示主答句，备选句由切换按钮替换而非全部堆叠',
    );
    expect(
      find.text('可替换答句'),
      findsNWidgets(scene.exchanges.length),
      reason: '每个有多句备选答句的回合各有一个组级切换提示',
    );
    expect(
      find.byKey(const ValueKey<String>('detail.replyOption.dlg.dining.01.1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('detail.replyOption.dlg.dining.01.2')),
      findsOneWidget,
    );

    final Finder secondChoice = find.byKey(
      const ValueKey<String>('detail.replyOption.dlg.dining.01.2'),
    );
    await tester.ensureVisible(secondChoice);
    await tester.tap(secondChoice);
    await tester.pump();
    expect(firstAnswer, findsNothing);
    final Finder secondAnswer =
        find.byKey(const ValueKey<String>('detail.bubble.dlg.dining.01.a2'));
    expect(secondAnswer, findsOneWidget);
    expect(find.text(exchange.answers[1].text.zh), findsOneWidget);
    expect(find.text(exchange.answers[1].text.pinyin), findsOneWidget);
    expect(find.text(exchange.answers[0].text.zh), findsNothing);
    expect(
      find.descendant(
        of: secondAnswer,
        matching: find.byIcon(Icons.volume_up_rounded),
      ),
      findsOneWidget,
    );

    await tester.tap(secondAnswer);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(player.playedAssets, contains('assets/audio/dlg_dining_01_a2.mp3'));
    expect(
      find.descendant(of: secondAnswer, matching: find.byType(PlayingBars)),
      findsOneWidget,
      reason: '播放中的气泡把喇叭换成声波动效',
    );

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(PlayingBars), findsNothing);

    // 再切回答法 1：内容和音频 id 都真正回到第一句。
    await tester.tap(
      find.byKey(const ValueKey<String>('detail.replyOption.dlg.dining.01.1')),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('detail.bubble.dlg.dining.01.a1')),
      findsOneWidget,
    );
    expect(secondAnswer, findsNothing);
    expect(find.text(exchange.answers[0].text.zh), findsOneWidget);
    await tester.tap(firstAnswer);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(player.playedAssets, contains('assets/audio/dlg_dining_01_a1.mp3'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('情景对话有真实环境头图、手绘双方头像与用途小字', (
    WidgetTester tester,
  ) async {
    final DialogueScene scene = await loadDining(tester, 390, height: 5000);
    await pumpDialogue(tester, scene: scene, player: FakeSpeechPlayer());
    expect(find.byKey(const ValueKey<String>('detail.dialogueHero')),
        findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('detail.dialogueHero')),
        matching: find.byType(ScenePhoto),
      ),
      findsOneWidget,
    );
    expect(find.byType(CharacterAvatar), findsWidgets);
    expect(find.byKey(const ValueKey<String>('detail.avatar.guest')),
        findsWidgets);
    expect(find.byKey(const ValueKey<String>('detail.avatar.guide')),
        findsWidgets);
    expect(find.textContaining('这一课练「餐厅点单」'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('英文界面切换答句：标签与选项走英文，点击仍按所选音频播放', (
    WidgetTester tester,
  ) async {
    final DialogueScene scene = await loadDining(tester, 390, height: 844);
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    await pumpDialogue(
      tester,
      scene: scene,
      player: player,
      language: AppLanguage.en,
    );
    expect(find.text('Switch reply'), findsNWidgets(scene.exchanges.length));
    expect(find.text('Reply 1'), findsNWidgets(scene.exchanges.length));
    expect(find.text('Reply 2'), findsNWidgets(scene.exchanges.length));
    expect(find.text('可替换答句'), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey<String>('detail.replyOption.dlg.dining.01.2')),
    );
    await tester.pump();
    expect(find.text(scene.exchanges.first.answers[1].text.zh), findsOneWidget);
    final Finder secondAnswer =
        find.byKey(const ValueKey<String>('detail.bubble.dlg.dining.01.a2'));
    await tester.ensureVisible(secondAnswer);
    await tester.pumpAndSettle();
    await tester.tap(secondAnswer);
    await tester.pumpAndSettle();
    expect(player.playedAssets, contains('assets/audio/dlg_dining_01_a2.mp3'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('暗色主题下气泡锚点不变且无溢出', (WidgetTester tester) async {
    final DialogueScene scene = await loadDining(tester, 390);
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    await pumpDialogue(tester,
        scene: scene, player: player, brightness: Brightness.dark);
    expect(tester.takeException(), isNull);
    final Rect q = tester.getRect(
        find.byKey(const ValueKey<String>('detail.bubble.dlg.dining.01.q')));
    final Rect a1 = tester.getRect(
        find.byKey(const ValueKey<String>('detail.bubble.dlg.dining.01.a1')));
    expect(q.left, moreOrLessEquals(16, epsilon: 0.01));
    expect(a1.right, moreOrLessEquals(374, epsilon: 0.01));
    // 暗色下问句仍用 surface 底、正文用 ink；不引入硬编码颜色。
    final Container box = tester.widget<Container>(
        find.byKey(const ValueKey<String>('detail.bubble.dlg.dining.01.q')));
    final BoxDecoration decoration = box.decoration! as BoxDecoration;
    expect(decoration.color, AppPalette.dark.surface);
  });

  testWidgets('一组三个备选说法：点答法 2 / 3 真正替换当前答句气泡且只保留一个', (
    WidgetTester tester,
  ) async {
    final DialogueScene base = await loadDining(tester, 390);
    final DialogueExchange first = base.exchanges.first;
    final ContentItem third = ContentItem(
      id: 'dlg.dining.01.a3',
      order: 3,
      text: const L10n(
        zh: '也可以换成叁巴酱。',
        pinyin: 'yě kě yǐ huàn chéng sān bā jiàng.',
        en: 'You can also swap it for sambal.',
      ),
    );
    final DialogueScene threeOptions = DialogueScene(
      id: base.id,
      topic: base.topic,
      title: base.title,
      order: base.order,
      level: base.level,
      exchanges: <DialogueExchange>[
        DialogueExchange(
          id: first.id,
          order: first.order,
          prompt: first.prompt,
          answers: <ContentItem>[...first.answers, third],
        ),
      ],
    );
    await pumpDialogue(
      tester,
      scene: threeOptions,
      player: FakeSpeechPlayer(),
    );
    expect(tester.takeException(), isNull);

    expect(find.text('答'), findsOneWidget, reason: '主答句只标一次「答」');
    expect(find.text('可替换答句'), findsOneWidget);
    for (int j = 1; j <= 3; j++) {
      expect(
        find.byKey(ValueKey<String>('detail.replyOption.dlg.dining.01.$j')),
        findsOneWidget,
      );
    }
    final Finder a1 =
        find.byKey(const ValueKey<String>('detail.bubble.dlg.dining.01.a1'));
    final Finder a2 =
        find.byKey(const ValueKey<String>('detail.bubble.dlg.dining.01.a2'));
    final Finder a3 =
        find.byKey(const ValueKey<String>('detail.bubble.dlg.dining.01.a3'));
    expect(a1, findsOneWidget);
    expect(a2, findsNothing);
    expect(a3, findsNothing);

    await tester.tap(
      find.byKey(const ValueKey<String>('detail.replyOption.dlg.dining.01.3')),
    );
    await tester.pump();
    expect(a1, findsNothing);
    expect(a2, findsNothing);
    expect(a3, findsOneWidget);
    expect(
      tester.getRect(a3).right,
      moreOrLessEquals(374, epsilon: 0.01),
    );
    expect(
      tester.widget<Text>(find.text('也可以换成叁巴酱。')).textAlign,
      TextAlign.start,
    );
    expect(
      tester.getRect(a3).width,
      lessThanOrEqualTo(
        math.min(640, 358 - (358 < 420 ? 16 : 32)) + 0.01,
      ),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('detail.replyOption.dlg.dining.01.2')),
    );
    await tester.pump();
    expect(a3, findsNothing);
    expect(a2, findsOneWidget);
    expect(find.text(first.answers[1].text.zh), findsOneWidget);
    expect(find.text('也可以换成叁巴酱。'), findsNothing);
  });
}
