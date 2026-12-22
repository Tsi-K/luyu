import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/router.dart';
import 'package:lvyu/features/academy/foundation_catalog.dart';
import 'package:lvyu/features/academy/foundation_l10n.dart';
import 'package:lvyu/features/academy/foundation_pages.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"槟城","level":"A1","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Future<BuildContext> _pump(WidgetTester tester, AppLanguage language) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _account,
    'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(414, 896);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    LvyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final BuildContext home = tester.element(
    find.byType(HomePage, skipOffstage: false),
  );
  if (language != AppLanguage.zh) {
    home.settings.setLanguage(language);
    await tester.pumpAndSettle();
  }
  return home;
}

void main() {
  test('启蒙营每节引导、示例提示、反馈与提示词都有英 / 马译文，目标内容仍是中文', () {
    for (final AppLanguage language in <AppLanguage>[
      AppLanguage.en,
      AppLanguage.ms,
    ]) {
      for (final FoundationLesson lesson in kFoundationLessons) {
        expect(foundationLessonTitle(lesson, language), isNot(lesson.title),
            reason: '${lesson.id} title');
        expect(
            foundationLessonSubtitle(lesson, language), isNot(lesson.subtitle),
            reason: '${lesson.id} subtitle');
        expect(foundationLessonGoal(lesson, language), isNot(lesson.goal),
            reason: '${lesson.id} goal');
        for (final FoundationStep step in lesson.steps) {
          expect(foundationStepTitle(step, language), isNot(step.title),
              reason: '${step.id} title');
          if (step.body.isNotEmpty) {
            expect(foundationStepBody(step, language), isNot(step.body),
                reason: '${step.id} body');
          }
          if (step.prompt.isNotEmpty) {
            expect(foundationStepPrompt(step, language), isNot(step.prompt),
                reason: '${step.id} prompt');
          }
          if (step.explanation.isNotEmpty) {
            expect(
              foundationStepExplanation(step, language),
              isNot(step.explanation),
              reason: '${step.id} explanation',
            );
          }
          if (step.speaking != null) {
            expect(foundationStepTip(step, language), isNot(step.speaking!.tip),
                reason: '${step.id} tip');
            // 要读的中文句子、拼音与关键词始终是学习内容，不做翻译替换。
            expect(step.speaking!.targetZh, isNotEmpty);
            expect(step.speaking!.pinyin, isNotEmpty);
          }
          for (int i = 0; i < step.examples.length; i++) {
            final String hint = foundationExampleHint(step, i, language);
            expect(hint, isNotEmpty, reason: '${step.id} example $i hint');
            // 数字课前三张卡只有「汉字 + 拼音」读音对照，三种语言相同。
            if (!(step.id == 'foundation.numbers.teach' && i < 3)) {
              expect(hint, isNot(step.examples[i].hint),
                  reason: '${step.id} example $i hint');
            }
          }
          for (int i = 0; i < step.options.length; i++) {
            expect(foundationOptionFeedback(step, i, language),
                isNot(step.options[i].feedback),
                reason: '${step.id} option $i feedback');
          }
        }
      }
    }
  });

  testWidgets('英文界面：启蒙营列表与课程页显示英文提示，同时保留中文拼音示例', (
    WidgetTester tester,
  ) async {
    final BuildContext home = await _pump(tester, AppLanguage.en);
    Routes.openFoundation(home);
    await tester.pumpAndSettle();
    expect(find.byType(FoundationPage), findsOneWidget);
    expect(find.text('Lesson 1 · Build your first sound'), findsOneWidget);
    expect(find.text('Lesson 2 · The four tones'), findsOneWidget);
    expect(find.text('Foundations · Initials, finals and blending'),
        findsOneWidget);
    expect(find.textContaining('第一课 · 拼出第一个音'), findsNothing);
    expect(find.textContaining('零基础 · 声母'), findsNothing);

    final Finder lesson = find.byKey(
      const ValueKey<String>('foundation.lesson.foundation.pinyin'),
    );
    await tester.scrollUntilVisible(
      lesson,
      220,
      scrollable: find
          .descendant(
              of: find.byType(FoundationPage),
              matching: find.byType(Scrollable))
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(lesson);
    await tester.pumpAndSettle();
    expect(find.byType(FoundationLessonPage), findsOneWidget);
    expect(
        find.text('Read aloud before you know the characters'), findsOneWidget);
    expect(
      find.textContaining('Pinyin uses Latin letters to record sounds'),
      findsOneWidget,
    );
    expect(find.textContaining('Like “bo”: press both lips together'),
        findsOneWidget);
    // 学习内容：拼音和汉字例词仍以中文 / 拼音显示。
    expect(find.text('b'), findsOneWidget);
    expect(find.text('bō'), findsOneWidget);
    expect(find.text('像“波”，双唇先闭紧再放开，不送气。'), findsNothing);
    expect(find.text('汉字不认识，也能先读出来'), findsNothing);

    final Finder next = find.byKey(const ValueKey<String>('foundation.next'));
    await tester.scrollUntilVisible(
      next,
      260,
      scrollable: find
          .descendant(
            of: find.byType(FoundationLessonPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.text('Quick check: identify the initial'), findsOneWidget);
    expect(find.textContaining('Listen to “bō”'), findsOneWidget);
    // 选项文字是学习材料（声母 b / p / m），保持原样。
    expect(find.text('p'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('马来文界面：启蒙营提示、反馈与完成页均为马来文，学习内容保持中文', (
    WidgetTester tester,
  ) async {
    final BuildContext home = await _pump(tester, AppLanguage.ms);
    Routes.openFoundation(home);
    await tester.pumpAndSettle();
    expect(find.text('Pelajaran 1 · Bina bunyi pertama'), findsOneWidget);
    final Finder lesson = find.byKey(
      const ValueKey<String>('foundation.lesson.foundation.pinyin'),
    );
    await tester.scrollUntilVisible(
      lesson,
      220,
      scrollable: find
          .descendant(
              of: find.byType(FoundationPage),
              matching: find.byType(Scrollable))
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(lesson);
    await tester.pumpAndSettle();
    expect(find.text('Baca dengan kuat walaupun belum kenal aksara'),
        findsOneWidget);
    expect(
      find.textContaining('Pinyin menggunakan huruf Latin untuk merekod bunyi'),
      findsOneWidget,
    );
    expect(find.textContaining('Seperti “bo”: rapatkan kedua bibir'),
        findsOneWidget);
    expect(
        find.text('Read aloud before you know the characters'), findsNothing);
    expect(find.text('b'), findsOneWidget);
    expect(find.text('bō'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
