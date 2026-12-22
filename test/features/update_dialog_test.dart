import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/app_update_controller.dart';
import 'package:lvyu/core/background_update_manager.dart';
import 'package:lvyu/core/json_store.dart';
import 'package:lvyu/core/update_checker.dart';
import 'package:lvyu/core/update_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/features/profile/update_dialog.dart';

class _FakeClient extends http.BaseClient {
  _FakeClient(this.onSend);

  final Future<http.StreamedResponse> Function(http.BaseRequest request) onSend;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      onSend(request);
}

class _FakeBridge implements ApkInstallBridge {
  _FakeBridge({this.allowed = true, this.grantOnOpenSettings = false});

  bool allowed;
  bool grantOnOpenSettings;
  int openSettingsCalls = 0;
  int installCalls = 0;

  @override
  Future<bool> canRequestPackageInstalls() async => allowed;

  @override
  Future<bool> openInstallPermissionSettings() async {
    openSettingsCalls++;
    if (grantOnOpenSettings) {
      allowed = true;
    }
    return true;
  }

  @override
  Future<ApkInstallResult> verifyAndInstall({
    required String apkPath,
    required String expectedVersionName,
  }) async {
    installCalls++;
    return const ApkInstallResult(ok: true, code: 'ok', message: '');
  }
}

UpdateChecker _checker(String digest) {
  return UpdateChecker(
    client: MockClient((http.Request request) async {
      return http.Response(
        jsonEncode(<String, Object?>{
          'tag_name': 'v9.9.9',
          'html_url': 'https://github.com/Tsi-K/lvyu/releases/tag/v9.9.9',
          'body': '应用内更新、语音与字体修复',
          'assets': <Object?>[
            <String, Object?>{
              'name': 'lvyu-android.apk',
              'browser_download_url': 'https://example.com/lvyu-android.apk',
              'digest': 'sha256:$digest',
            },
          ],
        }),
        200,
        headers: <String, String>{'content-type': 'application/json'},
      );
    }),
    currentVersion: '0.8.0',
  );
}

Future<void> _openDialog(
  WidgetTester tester,
  UpdateDialog dialog, {
  BackgroundUpdateManager? manager,
}) async {
  Widget app = AppScope(
    settings: SettingsController(),
    learning: LearningController(),
    child: MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) => Center(
            child: FilledButton(
              key: const Key('openUpdate'),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (BuildContext ctx) => dialog,
              ),
              child: const Text('检查更新'),
            ),
          ),
        ),
      ),
    ),
  );
  if (manager != null) {
    app = UpdateScope(manager: manager, child: app);
  }
  await tester.pumpWidget(app);
  await tester.tap(find.byKey(const Key('openUpdate')));
  await tester.pumpAndSettle();
}

Future<void> _waitFor(
  WidgetTester tester,
  bool Function() condition, {
  String reason = 'condition',
}) async {
  final DateTime deadline = DateTime.now().add(const Duration(seconds: 8));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('timed out waiting for $reason');
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.pump();
}

void main() {
  testWidgets('Android：弹窗内直接下载并实时展示进度，完成后调起系统安装', (
    WidgetTester tester,
  ) async {
    final List<int> bytes = utf8.encode('fake-apk-' * 3000);
    final String digest = sha256.convert(bytes).toString();
    final StreamController<List<int>> stream = StreamController<List<int>>();
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      return http.StreamedResponse(
        stream.stream,
        200,
        contentLength: bytes.length,
        request: request,
      );
    });
    final _FakeBridge bridge = _FakeBridge();
    // 用真实临时目录承载下载文件。
    final Directory temp = Directory.systemTemp.createTempSync('lvyu_dlg_');
    final AppUpdateController controller = AppUpdateController(
      client: client,
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );
    addTearDown(() {
      controller.dispose();
      if (temp.existsSync()) {
        temp.deleteSync(recursive: true);
      }
    });

    await _openDialog(
      tester,
      UpdateDialog(checker: _checker(digest), controller: controller),
    );
    expect(find.text('最新版本 v9.9.9'), findsOneWidget);
    expect(find.text('下载并安装'), findsOneWidget);
    expect(find.byKey(const Key('update.progress')), findsNothing);

    await tester.tap(find.byKey(const Key('update.primaryAction')));
    await tester.pump();
    await _waitFor(
      tester,
      () =>
          controller.state.phase == AppUpdatePhase.downloading &&
          controller.state.totalBytes == bytes.length,
      reason: 'download response headers',
    );
    final int half = bytes.length ~/ 2;
    stream.add(bytes.sublist(0, half));
    await _waitFor(
      tester,
      () => controller.state.receivedBytes == half,
      reason: 'first progress chunk',
    );
    expect(find.byKey(const Key('update.progress')), findsOneWidget);
    expect(find.textContaining('50%'), findsWidgets);
    final LinearProgressIndicator bar = tester.widget<LinearProgressIndicator>(
      find.byKey(const Key('update.progress')),
    );
    expect(bar.value, closeTo(0.5, 0.01));
    expect(find.text('取消下载'), findsOneWidget);
    final FilledButton disabled = tester
        .widget<FilledButton>(find.byKey(const Key('update.primaryAction')));
    expect(disabled.onPressed, isNull);
    expect(bridge.installCalls, 0);

    stream.add(bytes.sublist(half));
    await stream.close();
    await _waitFor(
      tester,
      () => controller.state.phase == AppUpdatePhase.installPrompted,
      reason: 'installer prompted',
    );
    await tester.pumpAndSettle();
    expect(bridge.installCalls, 1);
    expect(find.textContaining('已打开系统安装界面'), findsOneWidget);
    expect(find.text('重新调起安装'), findsOneWidget);
    expect(find.byKey(const Key('update.progress')), findsNothing);
    expect(
      Directory('${temp.path}${Platform.pathSeparator}updates').existsSync(),
      isTrue,
    );
  });

  testWidgets('Android：未授予未知来源权限时显示继续安装，授权后再次点击可调起安装', (
    WidgetTester tester,
  ) async {
    final List<int> bytes = utf8.encode('fake-apk-for-permission');
    final String digest = sha256.convert(bytes).toString();
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      return http.StreamedResponse(
        Stream<List<int>>.value(bytes),
        200,
        contentLength: bytes.length,
        request: request,
      );
    });
    final _FakeBridge bridge = _FakeBridge(
      allowed: false,
      grantOnOpenSettings: true,
    );
    final Directory temp = Directory.systemTemp.createTempSync('lvyu_perm_');
    final AppUpdateController controller = AppUpdateController(
      client: client,
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
    );
    addTearDown(() {
      controller.dispose();
      if (temp.existsSync()) {
        temp.deleteSync(recursive: true);
      }
    });

    await _openDialog(
      tester,
      UpdateDialog(checker: _checker(digest), controller: controller),
    );
    await tester.tap(find.byKey(const Key('update.primaryAction')));
    await tester.pump();
    await _waitFor(
      tester,
      () => controller.state.phase == AppUpdatePhase.waitingForPermission,
      reason: 'permission required state',
    );
    await tester.pumpAndSettle();
    expect(bridge.openSettingsCalls, 1);
    expect(bridge.installCalls, 0);
    expect(find.textContaining('允许“旅语”安装未知应用'), findsOneWidget);
    expect(find.text('继续安装'), findsOneWidget);

    await tester.tap(find.byKey(const Key('update.primaryAction')));
    await tester.pump();
    await _waitFor(
      tester,
      () => controller.state.phase == AppUpdatePhase.installPrompted,
      reason: 'installer prompted after permission',
    );
    await tester.pumpAndSettle();
    expect(bridge.installCalls, 1);
    expect(find.textContaining('已打开系统安装界面'), findsOneWidget);
    expect(find.text('重新调起安装'), findsOneWidget);
  });

  testWidgets('生产后台更新：下载中可主动关闭弹窗，任务保持运行且不清除进度', (
    WidgetTester tester,
  ) async {
    final List<int> bytes = utf8.encode('background-apk-' * 6000);
    final String digest = sha256.convert(bytes).toString();
    final StreamController<List<int>> stream = StreamController<List<int>>();
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      return http.StreamedResponse(
        stream.stream,
        200,
        contentLength: bytes.length,
        request: request,
      );
    });
    final Directory temp = Directory.systemTemp.createTempSync('lvyu_bg_dlg_');
    final _FakeBridge bridge = _FakeBridge();
    final MemoryJsonStore store = MemoryJsonStore();
    final BackgroundUpdateManager manager = BackgroundUpdateManager(
      client: client,
      bridge: bridge,
      platform: UpdatePlatform.android,
      temporaryDirectory: () async => temp,
      store: store,
    );
    addTearDown(() async {
      manager.dispose();
      await stream.close().catchError((_) {});
      // 测试的 fake async 仍可能持有写入句柄，尽力清理而不掩盖断言。
      try {
        temp.deleteSync(recursive: true);
      } on FileSystemException {
        // OS 临时目录会在进程退出后回收。
      }
    });

    await _openDialog(
      tester,
      UpdateDialog(checker: _checker(digest)),
      manager: manager,
    );
    await tester.tap(find.byKey(const Key('update.primaryAction')));
    await tester.pump();
    await _waitFor(
      tester,
      () =>
          manager.state.phase == BackgroundUpdatePhase.downloading &&
          manager.state.totalBytes == bytes.length,
      reason: 'background manager response headers',
    );
    final int half = bytes.length ~/ 2;
    stream.add(bytes.sublist(0, half));
    await _waitFor(
      tester,
      () => manager.state.receivedBytes == half,
      reason: 'background manager first half',
    );
    expect(
      find.byKey(const Key('update.backgroundClose')),
      findsOneWidget,
      reason: '下载中必须给用户明确的后台下载退出入口',
    );
    expect(find.textContaining('关闭弹窗不会丢失进度'), findsOneWidget);

    await tester.tap(find.byKey(const Key('update.backgroundClose')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(UpdateDialog), findsNothing);
    expect(manager.state.phase, BackgroundUpdatePhase.downloading);
    expect(manager.state.receivedBytes, half);
    expect(manager.state.isBusy, isTrue);
    expect(manager.state.assetUrl, contains('lvyu-android.apk'));
    expect(bridge.installCalls, 0);
  });
}
