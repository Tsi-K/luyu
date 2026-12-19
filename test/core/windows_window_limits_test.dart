import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Windows 桌面窗口必须在 Win32 层限制最小尺寸，不能缩成手机般细条。
void main() {
  test('Windows runner 使用逻辑 1000×640 最小窗口并随 DPI / 工作区收缩保护', () {
    final String limits =
        File('windows/runner/window_limits.h').readAsStringSync();
    expect(limits, contains('kMinWindowWidth = 1000'));
    expect(limits, contains('kMinWindowHeight = 640'));

    final String window =
        File('windows/runner/win32_window.cpp').readAsStringSync();
    expect(window, contains('window_limits.h'));
    expect(window, contains('WM_GETMINMAXINFO'));
    expect(window, contains('ptMinTrackSize.x'));
    expect(window, contains('ptMinTrackSize.y'));
    expect(window, contains('FlutterDesktopGetDpiForMonitor'));
    expect(window, contains('MonitorFromWindow'));
    expect(window, contains('GetMonitorInfo'));
    expect(window, contains('Scale(kMinWindowWidth, scale)'));
    expect(window, contains('Scale(kMinWindowHeight, scale)'));

    final String main = File('windows/runner/main.cpp').readAsStringSync();
    expect(main, contains('window_limits.h'));
    expect(main, contains('std::min(kMinWindowWidth, work_width)'));
    expect(main, contains('std::min(kMinWindowHeight, work_height)'));
    expect(main, contains('if (width < min_width)'));
    expect(main, contains('if (height < min_height)'));
  });
}
