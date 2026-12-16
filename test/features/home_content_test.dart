import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/app.dart';
import 'package:luyu/audio/audio_fake.dart';
import 'package:luyu/content/content_repository.dart';
import 'package:luyu/content/guide_photo.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 首页要展示的是真实内容，不是内置示例课程。

const String _testAccountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

void main() {
  Widget appUnderTest() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'luyu.account.v1': _testAccountJson,
      'luyu.onboarded.v1': true,
    });
    return LuyuApp(
      askProfile: false,
      repository: ContentRepository(
        loader: (String path) async => File(path).readAsStringSync(),
      ),
      recorder: FakeRecorder(),
      player: FakeSpeechPlayer(),
    );
  }

  testWidgets('首页使用真实内容：今日一句、讲解封面与场景推荐，且无旧占位音频',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(appUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('今日开口一句'), findsOneWidget);
    expect(find.text('导游 / 领队 · 岗位短句'), findsWidgets);
    expect(find.text('按你的岗位'), findsOneWidget);
    expect(find.text('请跟我走。'), findsWidgets);
    expect(find.byType(GuidePhoto), findsWidgets);
    expect(find.text('音频素材待接入'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('为你推荐'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.scrollUntilVisible(
      find.text('问路'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('问路'), findsOneWidget);

    await tester.tap(find.text('问路'));
    await tester.pumpAndSettle();
    expect(find.textContaining('一直走'), findsWidgets);
  });
}
