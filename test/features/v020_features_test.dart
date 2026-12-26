import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/app.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/features/board/board_page.dart';
import 'package:lvyu/features/profile/profile_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// v0.2.0 新增入口：引导页语言切换、生词收录、详情页英文对照。
const String _testAccountJson = '{"name":"阿明","city":"吉隆坡","level":"A1",'
    '"createdAt":"2026-01-01T00:00:00.000"}';

Widget _app({bool seeded = true}) {
  if (seeded) {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lvyu.account.v1': _testAccountJson,
      'lvyu.onboarded.v1': true,
      'lvyu.guide.home.v1.seen': true,
    });
  } else {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  }
  return LvyuApp(
    askProfile: false,
    repository: ContentRepository(
      loader: (String path) async => File(path).readAsStringSync(),
    ),
    recorder: FakeRecorder(),
    player: FakeSpeechPlayer(),
  );
}

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 880);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('引导页可选界面语言，切换后界面文案跟着变', (WidgetTester tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(_app(seeded: false));
    await tester.pumpAndSettle();

    expect(find.text('下一步'), findsOneWidget);
    for (int i = 0; i < 3; i++) {
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();
    }

    expect(find.text('界面语言'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Interface language'), findsOneWidget);
    expect(find.text('Enter app'), findsOneWidget);
  });

  testWidgets('生词本可从「收录词语」里添加，收录后显示已收录', (WidgetTester tester) async {
    _phoneSize(tester);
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
    expect(find.text('双峰塔'), findsWidgets);

    await tester.tap(find.text('双峰塔').last);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle_rounded), findsWidgets);

    // 再点一次不会重复收录，图标状态保持不变。
    await tester.tap(find.text('双峰塔').last);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle_rounded), findsWidgets);
  });

  testWidgets('讲解详情逐句给出英文对照', (WidgetTester tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('bottomNav.item.1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('导览讲解'));
    await tester.pumpAndSettle();
    expect(find.byType(BoardPage), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('国油双峰塔').first,
      260,
      scrollable: find
          .descendant(
            of: find.byType(BoardPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('国油双峰塔').first);
    await tester.pumpAndSettle();

    expect(
      find.text('We are now at the Petronas Twin Towers'),
      findsOneWidget,
    );
  });
}
