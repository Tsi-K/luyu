import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// ============================================================================
/// Windows 示范音朗读：由系统 Windows PowerShell 5.1 的 System.Speech 完成
/// ============================================================================
/// 为什么不用 `flutter_tts` 的 Windows 实现（0.8.1 闪退根因）：
///   flutter_tts 4.2.5 的 Windows 插件编译的是 C++/WinRT 分支；打开
///   `awaitSpeakCompletion(true)` 后，`stop()` 会对尚未发起过 speak 的空
///   `speakResult` 调 `Success(1)`，直接触发原生 0xC0000005，Dart 的
///   try/catch 接不住。这里把朗读放进 **独立子进程**：
///   - 不加载/不调用有缺陷的桌面 TTS 插件，进程崩溃也伤不到主程序；
///   - 文本只通过环境变量传给固定的 PowerShell 脚本，不拼进命令；
///   - `stop()` 杀掉子进程即可立刻停止发声，并让 [playing] 回到 false。
///
/// 该实现只使用 Windows 自带的 Windows PowerShell 5.1（自带 System.Speech）
/// 与系统已安装的语音；没有中文语音时回退到默认语音（仍不会崩）。
/// ============================================================================

/// 固定脚本：源码里不出现任何用户文本；PowerShell 5.1 以 UTF-16LE 读取
/// `-EncodedCommand`，因此脚本保持纯 ASCII，避免代码页问题。
const String windowsSpeechScript = r'''
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech
$text = $env:LUYU_TTS_TEXT
if ([string]::IsNullOrWhiteSpace($text)) { exit 2 }
$synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
try {
  $voices = @($synth.GetInstalledVoices() | Where-Object { $_.Enabled })
  $voice = $voices | Where-Object { $_.VoiceInfo.Culture.Name -eq 'zh-CN' } | Select-Object -First 1
  if ($null -eq $voice) {
    $voice = $voices | Where-Object { $_.VoiceInfo.Culture.Name -like 'zh-*' } | Select-Object -First 1
  }
  if ($null -ne $voice) { $synth.SelectVoice($voice.VoiceInfo.Name) }
  $rate = 0
  [void][int]::TryParse($env:LUYU_TTS_RATE, [ref]$rate)
  if ($rate -lt -10) { $rate = -10 }
  if ($rate -gt 10) { $rate = 10 }
  $synth.Rate = $rate
  $synth.Volume = 100
  $pending = [Console]::In.ReadLineAsync()
  [void]$synth.SpeakAsync($text)
  while ($synth.State -ne [System.Speech.Synthesis.SynthesizerState]::Ready) {
    if ($pending.IsCompleted) {
      $line = $pending.Result
      if ($null -eq $line) { break }
      switch ($line.Trim().ToUpperInvariant()) {
        'PAUSE' {
          if ($synth.State -eq [System.Speech.Synthesis.SynthesizerState]::Speaking) {
            $synth.Pause()
          }
        }
        'RESUME' {
          if ($synth.State -eq [System.Speech.Synthesis.SynthesizerState]::Paused) {
            $synth.Resume()
          }
        }
      }
      $pending = [Console]::In.ReadLineAsync()
    }
    Start-Sleep -Milliseconds 25
  }
} finally {
  $synth.Dispose()
}
''';

/// PowerShell `-EncodedCommand` 的参数：UTF-16LE 字节的 Base64。
String encodePowerShellCommand(String script) {
  final List<int> bytes = <int>[];
  for (final int unit in script.codeUnits) {
    bytes
      ..add(unit & 0xff)
      ..add((unit >> 8) & 0xff);
  }
  return base64.encode(bytes);
}

/// 把页面传入的相对语速换算为 System.Speech 的整数 Rate（-10..10，0 为常速）。
/// 页面的 1.0 = 常速；0.9 落在 -1、0.8 落在 -2（略放慢）；越界值钳制到安全范围。
int windowsSpeechRate(double rate) {
  if (rate.isNaN || rate.isInfinite) {
    return 0;
  }
  final int value = ((rate - 1.0) * 10).round();
  return value.clamp(-10, 10).toInt();
}

/// 只接受系统目录下自带的 Windows PowerShell 5.1；缺失时回退到 PATH 查找。
String windowsPowerShellPath() {
  final String root = Platform.environment['SystemRoot'] ?? r'C:\Windows';
  final String bundled =
      '$root\\System32\\WindowsPowerShell\\v1.0\\powershell.exe';
  if (File(bundled).existsSync()) {
    return bundled;
  }
  return 'powershell.exe';
}

/// 对子进程的最小抽象，测试可注入 Fake；真实实现见 [_DartProcessHandle]。
abstract interface class SpeechProcessHandle {
  Future<int> get exitCode;

  bool kill();

  /// 让 System.Speech 暂停朗读（保留当前朗读位置）。
  Future<void> pause();

  /// 从暂停位置继续朗读。
  Future<void> resume();
}

typedef SpeechProcessLauncher = Future<SpeechProcessHandle> Function(
    String text, double rate);

typedef SpeechPlayingCallback = void Function(bool playing);

class _DartProcessHandle implements SpeechProcessHandle {
  _DartProcessHandle(this._process);

  final Process _process;

  @override
  Future<int> get exitCode => _process.exitCode;

  @override
  bool kill() => _process.kill(ProcessSignal.sigkill);

  @override
  Future<void> pause() async {
    try {
      _process.stdin.writeln('PAUSE');
      await _process.stdin.flush();
    } on Object {
      // 子进程可能刚刚自然结束；忽略即可。
    }
  }

  @override
  Future<void> resume() async {
    try {
      _process.stdin.writeln('RESUME');
      await _process.stdin.flush();
    } on Object {
      // 子进程可能刚刚自然结束；忽略即可。
    }
  }
}

/// 真实启动一次 Windows 朗读子进程。文本走环境变量，绝不出现在参数里。
Future<SpeechProcessHandle> launchWindowsSpeechProcess(
  String text,
  double rate,
) async {
  final Process process = await Process.start(
    windowsPowerShellPath(),
    <String>[
      '-NoLogo',
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-WindowStyle',
      'Hidden',
      '-EncodedCommand',
      encodePowerShellCommand(windowsSpeechScript),
    ],
    environment: <String, String>{
      'LUYU_TTS_TEXT': text,
      'LUYU_TTS_RATE': '${windowsSpeechRate(rate)}',
    },
    mode: ProcessStartMode.normal,
  );
  // 不读取管道的话，子进程写满缓冲区会卡住；内容本身不需要。
  unawaited(
      process.stdout.drain<void>().then<void>((_) {}, onError: (Object _) {}));
  unawaited(
      process.stderr.drain<void>().then<void>((_) {}, onError: (Object _) {}));
  return _DartProcessHandle(process);
}

/// 朗读进程状态机：一次只保留一个子进程；`stop()` 让所有在途启动失效。
class WindowsSpeechBackend {
  WindowsSpeechBackend({
    SpeechProcessLauncher? launcher,
    this.onPlayingChanged,
  }) : _launch = launcher ?? launchWindowsSpeechProcess;

  final SpeechProcessLauncher _launch;

  /// 播放态变化回调；由外层播放器同步到对外的 [SpeechPlayer.playing]。
  final SpeechPlayingCallback? onPlayingChanged;

  SpeechProcessHandle? _current;
  bool _playing = false;
  bool _paused = false;
  int _token = 0;

  bool get isPlaying => _playing;
  bool get isPaused => _paused;

  void _setPlaying(bool value) {
    if (_playing == value) {
      return;
    }
    _playing = value;
    onPlayingChanged?.call(value);
  }

  void _safeKill(SpeechProcessHandle handle) {
    try {
      handle.kill();
    } on Object {
      // 进程可能已自行退出；杀不掉也不能把异常抛回 UI。
    }
  }

  /// 朗读 [text]，Future 在读完 / 被打断 / 启动失败后完成；从不抛异常。
  Future<void> speak(String text, {double rate = 1.0}) async {
    await stop();
    final String clean = text.trim();
    if (clean.isEmpty) {
      return;
    }
    final int token = _token;
    _paused = false;
    _setPlaying(true);
    SpeechProcessHandle? handle;
    try {
      final SpeechProcessHandle started = await _launch(clean, rate);
      handle = started;
      if (_token != token) {
        // 启动期间点了别的示范音 / 离开页面：新进程不能继续出声。
        _safeKill(started);
        return;
      }
      _current = started;
      await started.exitCode;
    } on Object {
      // 没有 PowerShell、策略拦截、语音合成失败：静默结束，主程序不受影响。
    } finally {
      if (handle != null && identical(_current, handle)) {
        _current = null;
      }
      if (_token == token) {
        _paused = false;
        _setPlaying(false);
      }
    }
  }

  /// 暂停当前朗读进程；暂停期间 [isPlaying] 为 false、[isPaused] 为 true。
  Future<void> pause() async {
    if (_paused || !_playing) {
      return;
    }
    final SpeechProcessHandle? handle = _current;
    if (handle == null) {
      return;
    }
    _paused = true;
    _setPlaying(false);
    await handle.pause();
  }

  /// 从暂停位置继续；朗读自然结束后 [isPlaying] 再回到 false。
  Future<void> resume() async {
    if (!_paused) {
      return;
    }
    final SpeechProcessHandle? handle = _current;
    _paused = false;
    if (handle == null) {
      return;
    }
    _setPlaying(true);
    await handle.resume();
  }

  /// 立刻停声：令牌先失效，再终止子进程；在途的启动恢复后会自行退出。
  Future<void> stop() async {
    _token += 1;
    _paused = false;
    _setPlaying(false);
    final SpeechProcessHandle? handle = _current;
    _current = null;
    if (handle != null) {
      _safeKill(handle);
    }
  }
}
