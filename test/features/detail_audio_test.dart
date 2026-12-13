import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/app.dart';
import 'package:luyu/audio/audio_fake.dart';
import 'package:luyu/content/content_repository.dart';

/// 详情页「听一遍」链路：点击句子 → 取 media.json 登记的 mp3 → 交给播放器。
///
/// 这里用 FakeSpeechPlayer 顶替浏览器音频，断言的是「页面确实调用了播放器、
/// 且拿到的是正确资源路径」。真实出声由 WebSpeechPlayer + luyu_audio.js 负责，
/// 属于浏览器手工验收（见 README 的验收清单）。
void main() {
  Widget appUnderTest(FakeSpeechPlayer player) => LuyuApp(
        repository: ContentRepository(
          loader: (String path) async => File(path).readAsStringSync(),
        ),
        recorder: FakeRecorder(),
        player: player,
      );

  Future<void> pumpApp(WidgetTester tester, FakeSpeechPlayer player) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appUnderTest(player));
    await tester.pumpAndSettle();
  }

  testWidgets('点讲解稿句子会播放 media.json 里登记的示范音', (WidgetTester tester) async {
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    await pumpApp(tester, player);

    await tester.tap(find.text('暂时跳过'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('循声入胜'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('国油双峰塔'));
    await tester.pumpAndSettle();

    expect(find.text('我们现在来到的是石油双塔'), findsOneWidget);

    await tester.tap(find.text('我们现在来到的是石油双塔'));
    await tester.pumpAndSettle();

    expect(
      player.playedAssets,
      contains('assets/audio/gd_klcc_p1.mp3'),
      reason: '句子音频应走 media.json 的登记，而不是回退到 TTS',
    );
    expect(player.spoken, isEmpty);
  });

  testWidgets('对话页点答句会播放对应答句音频', (WidgetTester tester) async {
    final FakeSpeechPlayer player = FakeSpeechPlayer();
    await pumpApp(tester, player);

    await tester.tap(find.text('暂时跳过'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('对答如流'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('问路').first);
    await tester.pumpAndSettle();

    final Finder firstAnswer = find.textContaining('一直走').first;
    expect(firstAnswer, findsOneWidget);
    await tester.tap(firstAnswer);
    await tester.pumpAndSettle();

    expect(player.playedAssets, isNotEmpty);
    expect(player.playedAssets.first,
        startsWith('assets/audio/dlg_directions_01'));
  });
}
