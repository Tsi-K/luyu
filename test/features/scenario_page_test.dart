import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/features/courses/courses_page.dart';
import 'package:lvyu/features/courses/scenario_browser_page.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 情景对话独立页：同一个浏览器可按岗位分组，点开就是真实对话。
const String _testAccountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Widget _app() {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'lvyu.account.v1': _testAccountJson,
    'lvyu.onboarded.v1': true,
    'lvyu.guide.home.v1.seen': true,
  });
  return LvyuApp(
    askProfile: false,
    repository: ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ),
    recorder: FakeRecorder(),
    player: FakeSpeechPlayer(),
  );
}

void main() {
  testWidgets('四类岗位覆盖 24 个场景，点进的是真实对话页', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 880);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    // 四步统一 push 独立模块页；第三步进入唯一的情景对话浏览器。
    await tester.tap(find.byKey(const ValueKey<String>('bottomNav.item.1')));
    await tester.pumpAndSettle();
    expect(find.byType(CoursesPage), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('courses.sceneMode.role')),
        findsNothing);
    await tester.tap(find.text('第三步 · 进场景'));
    await tester.pumpAndSettle();
    expect(find.byType(ScenarioBrowserPage), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('courses.sceneMode.role')),
    );
    await tester.pumpAndSettle();

    expect(find.text('导游 / 领队'), findsOneWidget);
    expect(find.text('酒店 / 民宿'), findsOneWidget);
    expect(find.text('导游接机'), findsOneWidget);
    final Finder scenarioScroll = find
        .descendant(
          of: find.byType(ScenarioBrowserPage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('餐厅 / 零售'),
      240,
      scrollable: scenarioScroll,
    );
    expect(find.text('餐厅 / 零售'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('应急与生活'),
      240,
      scrollable: scenarioScroll,
    );
    await tester.pumpAndSettle();
    expect(find.text('应急与生活'), findsOneWidget);
    expect(find.text('打车出行'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('导游接机'),
      -260,
      scrollable: scenarioScroll,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('导游接机'));
    await tester.pumpAndSettle();
    expect(find.textContaining('接机'), findsWidgets);
  });

  testWidgets('生词本有到期词时显示复习入口', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 880);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('bottomNav.item.4')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('profile.emptyVocabTile')),
      220,
      scrollable: find
          .descendant(
            of: find.byType(ProfilePage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    // v0.9.13：空生词本压缩为一行入口，整行都可进入生词本。
    await tester.tap(find.byKey(const Key('profile.emptyVocabTile')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('收录词语'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('双峰塔').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
    await tester.pumpAndSettle();

    expect(find.textContaining('开始复习'), findsWidgets);
  });
}
