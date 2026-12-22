import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 桌面端单实例契约：Windows runner 必须在创建 Flutter 窗口前抢命名 Mutex；
/// 已存在实例时唤回原窗口并立即退出，不启动第二个进程。
void main() {
  test('Windows runner 使用当前会话命名互斥量并唤回已有窗口', () {
    final String source = File('windows/runner/main.cpp').readAsStringSync();
    expect(source, contains('Lvyu.Desktop.SingleInstance'));
    expect(source, contains('CreateMutexW'));
    expect(source, contains('ERROR_ALREADY_EXISTS'));
    expect(source, contains('FindWindowW(kWindowClassName, kWindowTitle)'));
    expect(source, contains('ShowWindow'));
    expect(source, contains('BringWindowToTop'));
    expect(source, contains('SetForegroundWindow'));
    expect(source, contains('CloseHandle(single_instance_mutex)'));
  });
}
