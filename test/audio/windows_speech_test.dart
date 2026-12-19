import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/audio/windows_speech.dart';

class _FakeHandle implements SpeechProcessHandle {
  final Completer<int> _exit = Completer<int>();
  bool killed = false;
  bool paused = false;
  bool resumed = false;
  int pauseCalls = 0;
  int resumeCalls = 0;

  @override
  Future<int> get exitCode => _exit.future;

  @override
  bool kill() {
    killed = true;
    if (!_exit.isCompleted) {
      _exit.complete(-1);
    }
    return true;
  }

  @override
  Future<void> pause() async {
    pauseCalls += 1;
    paused = true;
  }

  @override
  Future<void> resume() async {
    resumeCalls += 1;
    paused = false;
    resumed = true;
  }

  void finish([int code = 0]) {
    if (!_exit.isCompleted) {
      _exit.complete(code);
    }
  }
}

void main() {
  group('Windows PowerShell 命令编码', () {
    test('脚本以 UTF-16LE Base64 传给 -EncodedCommand', () {
      const String script = "Write-Output '你好 Luyu'";
      final List<int> bytes = base64.decode(encodePowerShellCommand(script));
      final String decoded = String.fromCharCodes(<int>[
        for (int i = 0; i + 1 < bytes.length; i += 2)
          bytes[i] | (bytes[i + 1] << 8),
      ]);
      expect(decoded, script);
      expect(bytes.length, script.codeUnits.length * 2);
    });

    test('固定脚本只从环境变量取朗读文本，不含任何插值入口', () {
      expect(windowsSpeechScript, contains(r'$env:LUYU_TTS_TEXT'));
      expect(windowsSpeechScript, contains(r'$env:LUYU_TTS_RATE'));
      expect(windowsSpeechScript, contains('System.Speech'));
      expect(windowsSpeechScript, contains(r'zh-CN'));
      expect(windowsSpeechScript, contains(r'$synth.SpeakAsync($text)'));
      expect(windowsSpeechScript, contains(r'$synth.Pause()'));
      expect(windowsSpeechScript, contains(r'$synth.Resume()'));
      expect(windowsSpeechScript, contains('ReadLineAsync'));
    });

    test('语速换算到 System.Speech 的 -10..10 整数并钳制', () {
      expect(windowsSpeechRate(1.0), 0);
      expect(windowsSpeechRate(0.9), -1);
      expect(windowsSpeechRate(0.82), -2);
      expect(windowsSpeechRate(0.5), -5);
      expect(windowsSpeechRate(3.0), 10);
      expect(windowsSpeechRate(-3.0), -10);
      expect(windowsSpeechRate(double.nan), 0);
      expect(windowsSpeechRate(double.infinity), 0);
    });
  });

  group('WindowsSpeechBackend 进程生命周期', () {
    late List<_FakeHandle> handles;
    late List<Map<String, Object?>> calls;
    late List<bool> states;
    late WindowsSpeechBackend backend;

    setUp(() {
      handles = <_FakeHandle>[];
      calls = <Map<String, Object?>>[];
      states = <bool>[];
      backend = WindowsSpeechBackend(
        launcher: (String text, double rate) async {
          calls.add(<String, Object?>{'text': text, 'rate': rate});
          final _FakeHandle handle = _FakeHandle();
          handles.add(handle);
          return handle;
        },
        onPlayingChanged: states.add,
      );
    });

    test('speak 期间 playing=true，子进程自然退出后复位', () async {
      final Future<void> speaking = backend.speak('您好', rate: 0.88);
      await Future<void>.delayed(Duration.zero);
      expect(calls, hasLength(1));
      expect(calls.single['text'], '您好');
      expect(calls.single['rate'], 0.88);
      expect(backend.isPlaying, isTrue);
      expect(states, <bool>[true]);

      handles.single.finish(0);
      await speaking;
      expect(backend.isPlaying, isFalse);
      expect(states, <bool>[true, false]);
    });

    test('文本先修剪空白；空文本不启动子进程也不点亮状态', () async {
      await backend.speak('   ');
      expect(calls, isEmpty);
      expect(states, isEmpty);

      final Future<void> speaking = backend.speak('  请跟我走。 \n');
      await Future<void>.delayed(Duration.zero);
      expect(calls.single['text'], '请跟我走。');
      handles.single.finish(0);
      await speaking;
    });

    test('stop 终止正在朗读的子进程并立刻熄灭状态', () async {
      final Future<void> speaking = backend.speak('正在朗读的一段话');
      await Future<void>.delayed(Duration.zero);
      expect(handles.single.killed, isFalse);

      await backend.stop();
      expect(handles.single.killed, isTrue);
      expect(backend.isPlaying, isFalse);
      await speaking;
      expect(states, <bool>[true, false]);
    });

    test('pause / resume 向朗读子进程发控制命令，状态与播放态同步', () async {
      final Future<void> speaking = backend.speak('欢迎光临');
      await Future<void>.delayed(Duration.zero);
      final _FakeHandle handle = handles.single;
      expect(handle.pauseCalls, 0);

      await backend.pause();
      expect(handle.paused, isTrue);
      expect(handle.pauseCalls, 1);
      expect(backend.isPlaying, isFalse);
      expect(backend.isPaused, isTrue);
      expect(states, <bool>[true, false]);

      // 暂停期间重复 pause 不应再次下发。
      await backend.pause();
      expect(handle.pauseCalls, 1);

      await backend.resume();
      expect(handle.paused, isFalse);
      expect(handle.resumeCalls, 1);
      expect(backend.isPlaying, isTrue);
      expect(backend.isPaused, isFalse);
      expect(states, <bool>[true, false, true]);

      handle.finish(0);
      await speaking;
      expect(backend.isPlaying, isFalse);
      expect(backend.isPaused, isFalse);
      expect(states, <bool>[true, false, true, false]);
    });

    test('stop 会清除暂停态；暂停后 stop 仍终止子进程', () async {
      final Future<void> speaking = backend.speak('一路平安');
      await Future<void>.delayed(Duration.zero);
      await backend.pause();
      await backend.stop();
      await speaking;
      expect(handles.single.killed, isTrue);
      expect(backend.isPlaying, isFalse);
      expect(backend.isPaused, isFalse);
      expect(states, <bool>[true, false]);
    });

    test('启动途中被 stop：迟到的子进程会被杀掉，不会再出声', () async {
      final Completer<_FakeHandle> gate = Completer<_FakeHandle>();
      final _FakeHandle late = _FakeHandle();
      final WindowsSpeechBackend racing = WindowsSpeechBackend(
        launcher: (String text, double rate) => gate.future,
        onPlayingChanged: states.add,
      );
      final Future<void> speaking = racing.speak('迟到的朗读');
      await Future<void>.delayed(Duration.zero);
      expect(states, <bool>[true]);

      await racing.stop();
      expect(states, <bool>[true, false]);
      gate.complete(late);
      await speaking;
      expect(late.killed, isTrue);
      expect(racing.isPlaying, isFalse);
      expect(states, <bool>[true, false]);
    });

    test('连续 speak：前一次子进程被替换，只有最新一次结束才熄灭状态', () async {
      final Future<void> first = backend.speak('第一句');
      await Future<void>.delayed(Duration.zero);
      final _FakeHandle firstHandle = handles.single;

      final Future<void> second = backend.speak('第二句');
      await Future<void>.delayed(Duration.zero);
      expect(firstHandle.killed, isTrue);
      expect(handles, hasLength(2));
      expect(calls.map((Map<String, Object?> c) => c['text']),
          <String>['第一句', '第二句']);
      await first;
      expect(backend.isPlaying, isTrue, reason: '旧朗读被取消不应熄灭新朗读的状态');

      handles.last.finish(0);
      await second;
      expect(backend.isPlaying, isFalse);
      expect(states, <bool>[true, false, true, false]);
    });

    test('子进程启动失败不抛异常，状态复位', () async {
      final WindowsSpeechBackend failing = WindowsSpeechBackend(
        launcher: (String text, double rate) async =>
            throw StateError('powershell missing'),
        onPlayingChanged: states.add,
      );
      await failing.speak('不会崩');
      expect(failing.isPlaying, isFalse);
      expect(states, <bool>[true, false]);
    });

    test('子进程以非零码退出同样复位且不抛异常', () async {
      final Future<void> speaking = backend.speak('退出码异常');
      await Future<void>.delayed(Duration.zero);
      handles.single.finish(3);
      await speaking;
      expect(backend.isPlaying, isFalse);
      expect(states, <bool>[true, false]);
    });
  });
}
