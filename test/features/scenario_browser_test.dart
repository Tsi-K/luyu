import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/content/content_schema.dart';
import 'package:lvyu/content/content_scope.dart';
import 'package:lvyu/content/content_taxonomy.dart';
import 'package:lvyu/core/router.dart';
import 'package:lvyu/design/widgets/app_side_rail.dart';
import 'package:lvyu/design/widgets/app_tag.dart';
import 'package:lvyu/design/widgets/content_audience_tag.dart';
import 'package:lvyu/features/board/board_page.dart';
import 'package:lvyu/features/courses/courses_page.dart';
import 'package:lvyu/features/courses/scenario_browser_page.dart';
import 'package:lvyu/features/detail/content_detail_page.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","roleId":"guide",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Future<BuildContext> _openBrowser(
  WidgetTester tester, {
  Size size = const Size(1280, 900),
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _account,
    'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
  });
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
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
  await tester.tap(
    find.descendant(
      of: find.byType(AppSideRail),
      matching: find.text('课程'),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(CoursesPage), findsOneWidget);
  await tester.tap(find.text('第三步 · 进场景'));
  await tester.pumpAndSettle();
  expect(find.byType(ScenarioBrowserPage), findsOneWidget);
  return tester.element(find.byType(HomePage, skipOffstage: false));
}

Finder _browserScroll() => find
    .descendant(
      of: find.byType(ScenarioBrowserPage),
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> _scrollTop(WidgetTester tester) async {
  tester.state<ScrollableState>(_browserScroll()).position.jumpTo(0);
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _search(WidgetTester tester, String text) async {
  await _scrollTop(tester);
  await tester.enterText(
    find.byKey(const ValueKey<String>('scenario.searchField')),
    text,
  );
  await tester.pumpAndSettle();
}

String _resultText(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const ValueKey<String>('scenario.resultCount')))
    .data!;

bool _isSelected(WidgetTester tester, String key) =>
    tester.widget<AppChoiceChip>(find.byKey(ValueKey<String>(key))).selected;

List<DialogueScene> _sortedScenes(ContentBundle bundle) =>
    bundle.dialogue.scenes.toList(growable: false)
      ..sort((DialogueScene a, DialogueScene b) {
        final int ra = contentAudienceRank(a.audience, a.roleId, 'guide');
        final int rb = contentAudienceRank(b.audience, b.roleId, 'guide');
        return ra != rb ? ra - rb : a.order - b.order;
      });

List<String> _renderedIds(WidgetTester tester) => find
    .byWidgetPredicate((Widget widget) {
      final Key? key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('scenario.scene.');
    })
    .evaluate()
    .map((Element e) => (e.widget.key! as ValueKey<String>)
        .value
        .substring('scenario.scene.'.length))
    .toList(growable: false);

void main() {
  testWidgets('情景对话浏览器：24 个场景齐全并按通用→我的职业→其他职业→其他排序', (
    WidgetTester tester,
  ) async {
    final BuildContext home = await _openBrowser(
      tester,
      size: const Size(1280, 6000),
    );
    final ContentBundle bundle = ContentScope.of(home).bundle;
    final List<DialogueScene> expected = _sortedScenes(bundle);
    expect(find.byType(ScenarioBrowserPage), findsOneWidget);
    expect(find.text('情景对话'), findsOneWidget);
    expect(find.text('对答如流'), findsOneWidget);
    expect(_resultText(tester), '找到 24 个情景');
    expect(_renderedIds(tester), expected.map((DialogueScene s) => s.id));
    expect(expected.first.audience, ContentAudience.general);
    expect(
      expected
          .where((DialogueScene s) => s.audience == ContentAudience.general),
      isNotEmpty,
    );
    expect(
      expected.where((DialogueScene s) =>
          s.audience == ContentAudience.role && s.roleId == 'guide'),
      isNotEmpty,
    );
    expect(
      expected.where((DialogueScene s) =>
          s.audience == ContentAudience.role && s.roleId != 'guide'),
      isNotEmpty,
    );
    expect(find.text('主题'), findsOneWidget);
    expect(find.text('适用人群'), findsOneWidget);
    expect(find.text('等级'), findsOneWidget);
  });

  testWidgets('搜索、三维筛选、模式切换与空状态：条件保留、可反选、清空不切模式', (
    WidgetTester tester,
  ) async {
    final BuildContext home = await _openBrowser(tester);
    final ContentBundle bundle = ContentScope.of(home).bundle;
    final List<DialogueScene> all = bundle.dialogue.scenes;

    // 三语搜索：中文、英文与马来文都能命中，一键清除恢复全部。
    await _search(tester, '问路');
    final int zhHits = all
        .where((DialogueScene s) =>
            s.title.zh.contains('问路') || s.topic == 'directions')
        .length;
    expect(_resultText(tester), '找到 $zhHits 个情景');
    expect(find.byKey(const ValueKey<String>('scenario.searchClear')),
        findsOneWidget);
    await tester
        .tap(find.byKey(const ValueKey<String>('scenario.searchClear')));
    await tester.pumpAndSettle();
    expect(_resultText(tester), '找到 24 个情景');

    await _search(tester, 'Airport pickup');
    expect(_resultText(tester), isNot('找到 0 个情景'));
    await _search(tester, 'Pembayaran');
    expect(_resultText(tester), isNot('找到 0 个情景'));

    // 三维筛选组合为 AND；点已选项可回到全部。
    await _search(tester, '');
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('scenario.topic.stay')),
    );
    final List<DialogueScene> stay = all
        .where((DialogueScene s) => const <String>{
              'checkin',
              'room',
              'facilities',
              'luggage',
              'laundry',
              'maintenance',
              'lost',
            }.contains(s.topic))
        .toList(growable: false);
    expect(_resultText(tester), '找到 ${stay.length} 个情景');
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('scenario.audience.general')),
    );
    final List<DialogueScene> stayGeneral = stay
        .where((DialogueScene s) => s.audience == ContentAudience.general)
        .toList(growable: false);
    expect(_resultText(tester), '找到 ${stayGeneral.length} 个情景');
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('scenario.level.A2')),
    );
    final int combined =
        stayGeneral.where((DialogueScene s) => s.level == 'A2').length;
    expect(_resultText(tester), '找到 $combined 个情景');
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('scenario.topic.stay')),
    );
    expect(
      tester
          .widget<AppChoiceChip>(
            find.byKey(const ValueKey<String>('scenario.topic.all')),
          )
          .selected,
      isTrue,
    );
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('scenario.level.all')),
    );
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('scenario.audience.all')),
    );
    expect(_resultText(tester), '找到 24 个情景');

    // 按岗位视图复用同一批过滤结果：保留搜索、筛选与模式，空组隐藏。
    await _search(tester, '问路');
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('courses.sceneMode.role')),
    );
    expect(_isSelected(tester, 'courses.sceneMode.role'), isTrue);
    expect(_resultText(tester), '找到 $zhHits 个情景');
    expect(find.text('导游 / 领队'), findsWidgets);
    expect(find.text('酒店 / 民宿'), findsNothing);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('scenario.searchField')),
          )
          .controller!
          .text,
      '问路',
    );

    // 无结果空状态仍可一键清空；清空后保留按岗位模式。
    await _search(tester, 'zzzz-no-match');
    expect(_resultText(tester), '找到 0 个情景');
    expect(find.text('没有找到相关场景'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('scenario.clearFilters')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(_resultText(tester), '找到 24 个情景');
    expect(_isSelected(tester, 'courses.sceneMode.role'), isTrue);
    expect(find.text('导游 / 领队'), findsWidgets);
    expect(find.text('酒店 / 民宿'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('进入真实对话再返回：搜索词、筛选与浏览模式保留', (
    WidgetTester tester,
  ) async {
    await _openBrowser(tester);
    await _search(tester, '问路');
    await _tapVisible(
      tester,
      find.byKey(const ValueKey<String>('scenario.level.A2')),
    );
    final Finder firstCard = find.byWidgetPredicate((Widget widget) {
      final Key? key = widget.key;
      return key is ValueKey<String> && key.value.startsWith('scenario.scene.');
    }).first;
    final String sceneId = (tester.widget(firstCard).key! as ValueKey<String>)
        .value
        .substring('scenario.scene.'.length);
    await tester.ensureVisible(firstCard);
    await tester.pumpAndSettle();
    await tester.tap(firstCard);
    await tester.pumpAndSettle();
    expect(find.byType(ContentDetailPage), findsOneWidget);
    expect(find.textContaining('一直走'), findsWidgets);

    Navigator.of(tester.element(find.byType(ContentDetailPage))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(ScenarioBrowserPage), findsOneWidget);
    expect(_isSelected(tester, 'scenario.level.A2'), isTrue);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('scenario.searchField')),
          )
          .controller!
          .text,
      '问路',
    );
    expect(
      find.byKey(ValueKey<String>('scenario.scene.$sceneId')),
      findsOneWidget,
    );

    // 退出模块页再进：重新进入是全新浏览会话。
    Navigator.of(tester.element(find.byType(ScenarioBrowserPage))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(CoursesPage), findsOneWidget);
    await tester.tap(find.text('第三步 · 进场景'));
    await tester.pumpAndSettle();
    expect(find.byType(ScenarioBrowserPage), findsOneWidget);
    expect(_resultText(tester), '找到 24 个情景');
    expect(_isSelected(tester, 'scenario.level.all'), isTrue);
  });

  testWidgets('旧情景入口全部落到同一个 ScenarioBrowserPage，不再出现第二份列表', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _account,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 900);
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
    final BuildContext home =
        tester.element(find.byType(HomePage, skipOffstage: false));

    Routes.openScenarios(home);
    await tester.pumpAndSettle();
    expect(find.byType(ScenarioBrowserPage), findsOneWidget);
    expect(find.byType(BoardPage), findsNothing);
    expect(_isSelected(tester, 'courses.sceneMode.role'), isTrue,
        reason: '旧岗位场景入口落到同一浏览器的按岗位视图');
    Navigator.of(tester.element(find.byType(ScenarioBrowserPage))).pop();
    await tester.pumpAndSettle();

    Routes.openBoard(home, BoardId.dialogue);
    await tester.pumpAndSettle();
    expect(find.byType(ScenarioBrowserPage), findsOneWidget);
    expect(find.byType(BoardPage), findsNothing);
    expect(_isSelected(tester, 'courses.sceneMode.list'), isTrue);
    Navigator.of(tester.element(find.byType(ScenarioBrowserPage))).pop();
    await tester.pumpAndSettle();
  });
}
