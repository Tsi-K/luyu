import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/router.dart';
import 'package:lvyu/features/academy/academy_l10n.dart';
import 'package:lvyu/features/academy/academy_models.dart';
import 'package:lvyu/features/academy/academy_review.dart';
import 'package:lvyu/features/academy/culture_catalog.dart';
import 'package:lvyu/features/academy/foundation_pages.dart';
import 'package:lvyu/features/academy/review_page.dart';
import 'package:lvyu/features/academy/roleplay_catalog.dart';
import 'package:lvyu/features/academy/roleplay_pages.dart';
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

Future<void> _pop(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
  await tester.pumpAndSettle();
}

Future<void> _reveal(
  WidgetTester tester,
  Finder target,
  Type page,
) async {
  await tester.scrollUntilVisible(
    target,
    260,
    scrollable: find
        .descendant(of: find.byType(page), matching: find.byType(Scrollable))
        .first,
    maxScrolls: 100,
  );
  await tester.pumpAndSettle();
}

void main() {
  test('练习模块的分类、角色扮演与回炉标签有完整三语映射', () {
    expect(reviewCategoryLabel(ReviewCategory.pronunciation, AppLanguage.en),
        'Pronunciation');
    expect(reviewCategoryLabel(ReviewCategory.pronunciation, AppLanguage.ms),
        'Sebutan');
    expect(
      rolePlayDimensionLabel(RolePlayDimension.culture, AppLanguage.en),
      'Cross-cultural awareness',
    );
    expect(
      rolePlayDimensionLabel(RolePlayDimension.culture, AppLanguage.ms),
      'Kesedaran rentas budaya',
    );
    expect(cultureCategoryLabel(kReligionCategory, AppLanguage.en),
        'Religion & food');
    expect(cultureCategoryLabel(kReligionCategory, AppLanguage.ms),
        'Agama & makanan');
    expect(cultureKindLabel('错误示范纠偏', AppLanguage.en), 'Fix the misstep');
    expect(rolePlayTouristTypeLabel('商务团', AppLanguage.en), 'Business group');
    expect(rolePlayIncidentLabel('行李丢失', AppLanguage.ms), 'Bagasi hilang');
    expect(
      rolePlayMissionTitle(kRolePlayMissions.first, AppLanguage.en),
      'Luggage missing',
    );
    expect(
      rolePlaySceneLabel(kRolePlayMissions.first.scene, AppLanguage.ms),
      'Jemputan lapangan terbang',
    );
  });

  testWidgets('英文界面：更多练法的角色扮演、文化桥、回炉与启蒙营均改为英文提示', (
    WidgetTester tester,
  ) async {
    final BuildContext home = await _pump(tester, AppLanguage.en);

    // 角色扮演列表 → 单个剧本。
    Routes.openRolePlay(home);
    await tester.pumpAndSettle();
    expect(find.byType(RolePlayPage), findsOneWidget);
    expect(find.text('Visitors are here'), findsOneWidget);
    expect(find.text('Visitor type'), findsOneWidget);
    expect(find.text('游客类型'), findsNothing);
    expect(find.text('突发任务'), findsNothing);
    await _reveal(tester, find.text('Incident'), RolePlayPage);
    expect(find.text('Incident'), findsOneWidget);
    expect(find.text('Luggage missing'), findsOneWidget);
    final Finder mission = find
        .byKey(const ValueKey<String>('roleplay.mission.rp.pickup.luggage'));
    await _reveal(tester, mission, RolePlayPage);
    await tester.tap(mission);
    await tester.pumpAndSettle();
    expect(find.byType(RolePlayMissionPage), findsOneWidget);
    expect(find.text('Scene replay'), findsOneWidget);
    expect(find.text('Your reply to Mr Zhou:'), findsOneWidget);
    expect(find.text('Round 1/3'), findsOneWidget);
    for (final String zh in <String>[
      '现场回放',
      '你来回应',
      '第 1/3 轮',
      '游客来了 · 机场接机',
    ]) {
      expect(find.textContaining(zh), findsNothing, reason: '英文界面不应出现中文提示：$zh');
    }
    await _pop(tester);

    // 文化桥。
    Routes.openCultureBridge(home);
    await tester.pumpAndSettle();
    expect(find.text('Culture bridge'), findsOneWidget);
    expect(find.text('All topics'), findsOneWidget);
    expect(find.text('Names & courtesy'), findsWidgets);
    for (final String zh in <String>['全部主题', '文化判断', '答对了！', '再想一想']) {
      expect(find.text(zh), findsNothing, reason: '英文界面不应出现中文提示：$zh');
    }
    await _pop(tester);

    // 错题回炉：放一道昨天到期的题，确认题卡与反馈标题均为英文。
    final DateTime twoDaysAgo =
        DateTime.now().subtract(const Duration(days: 2));
    home.academy.recordMistake(
      seedFromCulture(c: kCultureCases.first, now: twoDaysAgo),
      at: twoDaysAgo,
    );
    Routes.openReview(home);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewPage), findsOneWidget);
    expect(find.text('Review queue'), findsOneWidget);
    await _reveal(tester, find.text('Question 1 / 1'), ReviewPage);
    expect(find.text('Question 1 / 1'), findsOneWidget);
    expect(find.text('Choose an answer to see the explanation right away.'),
        findsOneWidget);
    for (final String zh in <String>[
      '错题回炉',
      '今日到期',
      '选一个答案，立即看到解析。',
      '第 1 / 1 题',
    ]) {
      expect(find.textContaining(zh), findsNothing, reason: '英文界面不应出现中文提示：$zh');
    }
    final int correctIndex =
        kCultureCases.first.options.indexWhere((StageOption o) => o.correct);
    final Finder correct =
        find.byKey(ValueKey<String>('review.option.$correctIndex'));
    await _reveal(tester, correct, ReviewPage);
    await tester.tap(correct);
    await tester.pumpAndSettle();
    expect(find.text('Review passed'), findsOneWidget);
    expect(find.textContaining('Correct! Next review:'), findsOneWidget);
    expect(find.text('回炉成功'), findsNothing);
    await _pop(tester);

    // 零基础启蒙营 → 第一课。
    Routes.openFoundation(home);
    await tester.pumpAndSettle();
    expect(find.byType(FoundationPage), findsOneWidget);
    expect(find.text('Foundations camp'), findsOneWidget);
    expect(find.textContaining('Six short lessons'), findsOneWidget);
    expect(find.textContaining('6 节小课'), findsNothing);
    final Finder lesson = find.byKey(
      const ValueKey<String>('foundation.lesson.foundation.pinyin'),
    );
    await _reveal(tester, lesson, FoundationPage);
    await tester.tap(lesson);
    await tester.pumpAndSettle();
    await _reveal(
      tester,
      find.text('Got it — continue'),
      FoundationLessonPage,
    );
    expect(find.text('Got it — continue'), findsOneWidget);
    expect(find.text('听懂了，继续'), findsNothing);
    final Object? pendingError = tester.takeException();
    if (pendingError is FlutterError) {
      debugPrint(pendingError.toStringDeep());
    }
    expect(pendingError, isNull);
  });

  testWidgets('马来文界面：更多练法的标题、筛选项、题卡与按钮均使用马来文', (
    WidgetTester tester,
  ) async {
    final BuildContext home = await _pump(tester, AppLanguage.ms);

    Routes.openRolePlay(home);
    await tester.pumpAndSettle();
    expect(find.text('Tetamu tiba'), findsOneWidget);
    expect(find.text('Jenis pelawat'), findsOneWidget);
    await _reveal(tester, find.text('Situasi kejutan'), RolePlayPage);
    expect(find.text('Situasi kejutan'), findsOneWidget);
    expect(find.text('Bagasi hilang'), findsWidgets);
    final Finder mission = find
        .byKey(const ValueKey<String>('roleplay.mission.rp.pickup.luggage'));
    await _reveal(tester, mission, RolePlayPage);
    await tester.tap(mission);
    await tester.pumpAndSettle();
    expect(find.text('Main semula situasi'), findsOneWidget);
    expect(find.text('Jawapan anda kepada Encik Zhou:'), findsOneWidget);
    expect(find.text('Pusingan 1/3'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _pop(tester);

    Routes.openCultureBridge(home);
    await tester.pumpAndSettle();
    expect(find.text('Titian budaya'), findsOneWidget);
    expect(find.text('Semua topik'), findsOneWidget);
    expect(find.text('Sapaan & kesopanan'), findsWidgets);
    expect(tester.takeException(), isNull);
    await _pop(tester);

    final DateTime twoDaysAgo =
        DateTime.now().subtract(const Duration(days: 2));
    home.academy.recordMistake(
      seedFromCulture(c: kCultureCases.first, now: twoDaysAgo),
      at: twoDaysAgo,
    );
    Routes.openReview(home);
    await tester.pumpAndSettle();
    expect(find.text('Ulang kaji'), findsOneWidget);
    await _reveal(tester, find.text('Soalan 1 / 1'), ReviewPage);
    expect(find.text('Soalan 1 / 1'), findsOneWidget);
    expect(find.text('Pilih jawapan untuk terus melihat penjelasan.'),
        findsOneWidget);
    expect(find.textContaining('第 1 / 1 题'), findsNothing);
    final Object? reviewError = tester.takeException();
    if (reviewError is FlutterError) {
      debugPrint(reviewError.toStringDeep());
    }
    expect(reviewError, isNull);
    await _pop(tester);

    Routes.openFoundation(home);
    await tester.pumpAndSettle();
    expect(find.text('Kem asas'), findsOneWidget);
    expect(find.textContaining('Enam pelajaran pendek'), findsOneWidget);
    final Finder lesson = find.byKey(
      const ValueKey<String>('foundation.lesson.foundation.pinyin'),
    );
    await _reveal(tester, lesson, FoundationPage);
    await tester.tap(lesson);
    await tester.pumpAndSettle();
    await _reveal(
      tester,
      find.text('Faham — teruskan'),
      FoundationLessonPage,
    );
    expect(find.text('Faham — teruskan'), findsOneWidget);
    expect(find.text('听懂了，继续'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
