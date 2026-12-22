import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/content/guide_photo.dart';
import 'package:lvyu/features/courses/courses_page.dart';
import 'package:lvyu/features/detail/content_detail_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 首页聚焦今日一句与学习主线；课程目录、推荐与情景课归到「课程」。
const String _testAccountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

void main() {
  Widget appUnderTest() {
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

  testWidgets('首页只保留今日一句、继续上次与三条主线；课程页承载学习路线和推荐情景', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();

    // 首页：真实今日一句 + 继续上次的讲解 + 三条主线入口。
    expect(find.text('今日开口一句'), findsOneWidget);
    expect(find.text('请跟我走。'), findsWidgets);
    expect(find.text('继续上次的课'), findsOneWidget);
    expect(find.byType(GuidePhoto), findsWidgets);
    expect(find.text('三条主线，各管一件事'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('home.module.courses')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('home.module.academy')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('home.module.progress')),
        findsOneWidget);
    expect(find.text('音频素材待接入'), findsNothing);
    // 旧首页里重复堆叠的目录、口语列表、推荐和岗位短句已移走。
    expect(find.text('为你推荐'), findsNothing);
    expect(find.text('口语训练'), findsNothing);

    // 通过主线卡进入课程页：四大板块路线 + 推荐情景 + 全部情景课。
    await tester.tap(find.byKey(const ValueKey<String>('home.module.courses')));
    await tester.pumpAndSettle();
    expect(find.byType(CoursesPage), findsOneWidget);
    expect(find.text('常用表达'), findsOneWidget);
    expect(find.text('导览讲解'), findsOneWidget);
    expect(find.text('情景对话'), findsWidgets);
    expect(find.text('口语训练'), findsOneWidget);

    final Finder courseScroll = find
        .descendant(
          of: find.byType(CoursesPage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('推荐情景课'),
      260,
      scrollable: courseScroll,
    );
    await tester.pumpAndSettle();
    final Finder recommendedList =
        find.byKey(const ValueKey<String>('courses.recommendList'));
    expect(recommendedList, findsOneWidget);
    final Finder recommendedQuestion = find.descendant(
      of: recommendedList,
      matching: find.text('问路'),
    );
    await tester.ensureVisible(recommendedQuestion.first);
    await tester.pumpAndSettle();
    await tester.tap(recommendedQuestion.first);
    await tester.pumpAndSettle();
    expect(find.byType(ContentDetailPage), findsOneWidget);
    expect(find.textContaining('一直走'), findsWidgets);
  });
}
