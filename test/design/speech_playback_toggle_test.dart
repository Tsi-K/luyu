import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/audio_fake.dart';
import 'package:luyu/design/widgets/speech_playback_toggle.dart';

void main() {
  Widget toggleButton(FakeSpeechPlayer player, List<int> starts,
      {String keyName = 'one'}) {
    return SpeechPlaybackToggle(
      player: player,
      onStart: () async {
        starts.add(starts.length + 1);
        await player.speak('示范句');
      },
      builder: (
        BuildContext context,
        SpeechPlaybackVisual visual,
        VoidCallback toggle,
      ) {
        return TextButton(
          key: ValueKey<String>('speech.$keyName'),
          onPressed: toggle,
          child: Text(switch (visual) {
            SpeechPlaybackVisual.idle => '播放',
            SpeechPlaybackVisual.starting => '准备中',
            SpeechPlaybackVisual.playing => '暂停',
            SpeechPlaybackVisual.paused => '继续播放',
          }),
        );
      },
    );
  }

  Widget host(FakeSpeechPlayer player, List<int> starts,
      {String keyName = 'one'}) {
    return MaterialApp(
      home: Scaffold(
        body: toggleButton(player, starts, keyName: keyName),
      ),
    );
  }

  testWidgets('播放 → 暂停 → 继续 → 自然结束：暂停不重头开始，继续不重复计数', (
    WidgetTester tester,
  ) async {
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(milliseconds: 500));
    final List<int> starts = <int>[];
    await tester.pumpWidget(host(player, starts));
    expect(find.text('播放'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('speech.one')));
    await tester.pump();
    expect(find.text('暂停'), findsOneWidget);
    expect(player.playing.value, isTrue);
    expect(starts, <int>[1]);

    await tester.tap(find.byKey(const ValueKey<String>('speech.one')));
    await tester.pump();
    expect(find.text('继续播放'), findsOneWidget);
    expect(player.paused.value, isTrue);
    expect(player.playing.value, isFalse);
    expect(starts, <int>[1], reason: '暂停不重新触发开始回调');

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('继续播放'), findsOneWidget, reason: '暂停期间不能被计时器静默结束');

    await tester.tap(find.byKey(const ValueKey<String>('speech.one')));
    await tester.pump();
    expect(find.text('暂停'), findsOneWidget);
    expect(player.resumeCalls, 1);
    expect(starts, <int>[1], reason: '继续同一段播放，不重新走开始回调');

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('播放'), findsOneWidget);
    expect(player.playing.value, isFalse);
    expect(player.paused.value, isFalse);
  });

  testWidgets('开始另一段示范音会停止上一段，旧按钮回到可播放态', (
    WidgetTester tester,
  ) async {
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(seconds: 1));
    final List<int> startsA = <int>[];
    final List<int> startsB = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              toggleButton(player, startsA, keyName: 'a'),
              SpeechPlaybackToggle(
                player: player,
                onStart: () async {
                  startsB.add(1);
                  await player.playAsset('assets/audio/b.mp3');
                },
                builder: (BuildContext context, SpeechPlaybackVisual visual,
                    VoidCallback toggle) {
                  return TextButton(
                    key: const ValueKey<String>('speech.b'),
                    onPressed: toggle,
                    child: Text(
                      visual == SpeechPlaybackVisual.playing ? '暂停B' : '播放B',
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey<String>('speech.a')));
    await tester.pump();
    expect(find.text('暂停'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('speech.b')));
    await tester.pump();
    await tester.pump();
    expect(find.text('播放'), findsOneWidget, reason: '上一段应被停止并复位');
    expect(find.text('暂停B'), findsOneWidget);
    expect(player.playedAssets, <String>['assets/audio/b.mp3']);
    expect(player.stopCalls, greaterThanOrEqualTo(1), reason: '开启第二段前必须先停止第一段');
  });

  testWidgets('拥有中的示范音离开组件树时自动停止', (WidgetTester tester) async {
    final FakeSpeechPlayer player =
        FakeSpeechPlayer(delay: const Duration(seconds: 2));
    final List<int> starts = <int>[];
    await tester.pumpWidget(host(player, starts));
    await tester.tap(find.byKey(const ValueKey<String>('speech.one')));
    await tester.pump();
    expect(player.playing.value, isTrue);

    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pump();
    expect(player.playing.value, isFalse);
    expect(player.paused.value, isFalse);
    expect(player.wasStopped, isTrue);
  });
}
