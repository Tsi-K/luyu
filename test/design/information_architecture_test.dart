import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/design/widgets/app_chrome.dart';
import 'package:lvyu/features/academy/academy_catalog.dart';
import 'package:lvyu/features/academy/academy_home_page.dart';
import 'package:lvyu/features/courses/courses_page.dart';
import 'package:lvyu/features/handover/shift_desk_page.dart';
import 'package:lvyu/features/home/home_page.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:lvyu/features/progress/progress_page.dart';
import 'package:lvyu/features/shell/app_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _account =
    '{"name":"阿明","city":"吉隆坡","level":"A1","createdAt":"2026-01-01T00:00:00.000"}';

Future<void> _pumpApp(WidgetTester tester) async {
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
}

int _navIndex(String label) => const <String, int>{
      '首页': 0,
      '课程': 1,
      '闯关': 2,
      '进度': 3,
      '我的': 4,
    }[label]!;

Finder _navItem(String label) => find.byKey(
      ValueKey<String>('bottomNav.item.${_navIndex(label)}'),
    );

int _shellIndex(WidgetTester tester) =>
    tester
        .widget<IndexedStack>(
          find.descendant(
            of: find.byType(AppShell),
            matching: find.byType(IndexedStack),
          ),
        )
        .index ??
    -1;

void main() {
  testWidgets('五个一级入口职责清晰：首页 / 课程 / 闯关 / 进度 / 我的', (
    WidgetTester tester,
  ) async {
    await _pumpApp(tester);

    // 五个一级标签顺序固定；未选中只露图标，但语义名称始终是完整的。
    final AppBottomNav bottom = tester.widget(find.byType(AppBottomNav));
    expect(
      bottom.items.map((AppNavItem item) => item.label),
      <String>['首页', '课程', '闯关', '进度', '我的'],
    );
    for (final String label in <String>['首页', '课程', '闯关', '进度', '我的']) {
      expect(_navItem(label), findsOneWidget, reason: '缺少一级入口：$label');
    }
    expect(_shellIndex(tester), 0);
    expect(find.byType(HomePage), findsOneWidget);

    // 首页只做每日起点：今日一句 + 继续上次 + 三条主线，不重复目录 / 统计。
    expect(
        find.byKey(const ValueKey<String>('home.todayCard')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('home.module.courses')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('home.module.academy')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('home.module.progress')),
        findsOneWidget);
    expect(find.text('口语训练'), findsNothing);
    expect(find.text('为你推荐'), findsNothing);

    // 主线卡直达「课程」：四大板块 + 推荐情景 + 全部情景课。
    // v0.9.14 在首页主线下方新增学词入口，414 窄屏需先滚到主线卡再点。
    expect(
        find.byKey(const ValueKey<String>('home.vocabStudy')), findsOneWidget);
    await tester.ensureVisible(
        find.byKey(const ValueKey<String>('home.module.courses')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('home.module.courses')));
    await tester.pumpAndSettle();
    expect(_shellIndex(tester), 1);
    expect(find.byType(CoursesPage), findsOneWidget);
    expect(find.text('常用表达'), findsOneWidget);
    expect(find.text('口语训练'), findsOneWidget);

    // 「闯关」只保留任务 / 地图摘要 / 更多练法，不再重复十三站清单。
    await tester.tap(_navItem('闯关'));
    await tester.pumpAndSettle();
    expect(_shellIndex(tester), 2);
    expect(find.byType(AcademyHomePage), findsOneWidget);
    expect(find.text('阿游的每日任务'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('academy.node.job.pickup')),
        findsNothing);
    final Finder academyScroll = find
        .descendant(
          of: find.byType(AcademyHomePage),
          matching: find.byType(Scrollable),
        )
        .first;
    final Finder mapLink =
        find.byKey(const ValueKey<String>('academy.mapLink'));
    await tester.scrollUntilVisible(
      mapLink,
      220,
      scrollable: academyScroll,
    );
    await tester.pumpAndSettle();
    expect(find.text('地理闯关地图'), findsWidgets);
    await tester.tap(mapLink);
    await tester.pumpAndSettle();
    expect(find.byType(ShiftDeskPage), findsOneWidget);
    expect(find.text('闯关地图'), findsWidgets);
    expect(
      find.byKey(const ValueKey<String>('desk.station.job.pickup')),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await tester.pumpAndSettle();
    expect(find.byType(AcademyHomePage), findsOneWidget);

    // 「进度」集中所有成长数据：学习统计 + 徽章册 + 阿游报告。
    await tester.tap(_navItem('进度'));
    await tester.pumpAndSettle();
    expect(_shellIndex(tester), 3);
    final Finder progressScroll = find
        .descendant(
          of: find.byType(ProgressPage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('闯关成长'),
      260,
      scrollable: progressScroll,
    );
    await tester.pumpAndSettle();
    expect(find.text('闯关成长'), findsOneWidget);
    final Finder badgeKey = find.byKey(
      ValueKey<String>('academy.badge.${kAcademyBadges.first.id}'),
    );
    await tester.scrollUntilVisible(
      badgeKey,
      260,
      scrollable: progressScroll,
    );
    await tester.pumpAndSettle();
    expect(badgeKey, findsOneWidget);
    expect(find.text('徽章册'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('阿游的学习报告'),
      240,
      scrollable: progressScroll,
    );
    expect(find.text('阿游的学习报告'), findsOneWidget);

    // 「我的」只负责个人资料、岗位短句、生词与偏好设置。
    await tester.tap(_navItem('我的'));
    await tester.pumpAndSettle();
    expect(_shellIndex(tester), 4);
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
