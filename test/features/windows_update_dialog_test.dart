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
import 'package:lvyu/core/update_checker.dart';
import 'package:lvyu/core/windows_update_bridge.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/features/profile/update_dialog.dart';

/// Windows 更新弹窗：与 Android 同一套进度/取消/失败提示，不打开浏览器。

const String _setupUrl =
    'https://github.com/Tsi-K/lvyu/releases/download/v0.10.0/lvyu-windows-setup-0.10.0.exe';
const String _zipUrl =
    'https://github.com/Tsi-K/lvyu/releases/download/v0.10.0/lvyu-windows.zip';

class _FakeClient extends http.BaseClient {
  _FakeClient(this.onSend);

  final Future<http.StreamedResponse> Function(http.BaseRequest request) onSend;
  final List<http.BaseRequest> requests = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request);
    return onSend(request);
  }
}

class _FakeWindowsBridge implements WindowsInstallerBridge {
  _FakeWindowsBridge({
    this.result = const WindowsInstallResult(ok: true, code: 'ok', message: ''),
  });

  WindowsInstallResult result;
  final List<WindowsInstallerRequest> requests = <WindowsInstallerRequest>[];

  int get calls => requests.length;

  @override
  Future<WindowsInstallResult> verifyAndLaunch(
    WindowsInstallerRequest request,
  ) async {
    requests.add(request);
    return result;
  }
}

UpdateChecker _checker(String? digest, {bool includeSetup = true}) {
  return UpdateChecker(
    client: MockClient((http.Request request) async {
      return http.Response(
        jsonEncode(<String, Object?>{
          'tag_name': 'v0.10.0',
          'html_url': 'https://github.com/Tsi-K/lvyu/releases/tag/v0.10.0',
          'body': '应用内更新、语音与字体修复',
          'assets': <Object?>[
            if (includeSetup)
              <String, Object?>{
                'name': 'lvyu-windows-setup-0.10.0.exe',
                'browser_download_url': _setupUrl,
                'digest': 'sha256:$digest',
              },
            <String, Object?>{
              'name': 'lvyu-windows.zip',
              'browser_download_url': _zipUrl,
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

Future<void> _openDialog(WidgetTester tester, UpdateDialog dialog) async {
  await tester.pumpWidget(
    AppScope(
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
    ),
  );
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
  final TargetPlatformVariant windowsOnly =
      TargetPlatformVariant.only(TargetPlatform.windows);

  testWidgets('Windows：弹窗内流式下载 setup.exe，显示进度/取消，校验后自动启动安装器且不打开浏览器', (
    WidgetTester tester,
  ) async {
    final List<int> bytes = utf8.encode('fake-windows-setup-' * 3000);
    final String digest = sha256.convert(bytes).toString();
    final StreamController<List<int>> stream = StreamController<List<int>>();
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      expect(request.url.toString(), _setupUrl);
      return http.StreamedResponse(
        stream.stream,
        200,
        contentLength: bytes.length,
        request: request,
      );
    });
    final _FakeWindowsBridge bridge = _FakeWindowsBridge();
    final Directory temp = Directory.systemTemp.createTempSync('lvyu_win_dlg_');
    final AppUpdateController controller = AppUpdateController(
      client: client,
      windowsBridge: bridge,
      platform: UpdatePlatform.windows,
      temporaryDirectory: () async => temp,
    );
    final List<Uri> opened = <Uri>[];
    addTearDown(() {
      controller.dispose();
      if (temp.existsSync()) {
        temp.deleteSync(recursive: true);
      }
    });

    await _openDialog(
      tester,
      UpdateDialog(
        checker: _checker(digest),
        controller: controller,
        openUrl: (Uri uri) async {
          opened.add(uri);
          return true;
        },
      ),
    );
    expect(find.text('最新版本 v0.10.0'), findsOneWidget);
    expect(find.text('下载并安装'), findsOneWidget);
    expect(find.byKey(const Key('update.progress')), findsNothing);
    expect(opened, isEmpty);

    await tester.tap(find.byKey(const Key('update.primaryAction')));
    await tester.pump();
    await _waitFor(
      tester,
      () =>
          controller.state.phase == AppUpdatePhase.downloading &&
          controller.state.totalBytes == bytes.length,
      reason: 'download response headers',
    );
    expect(client.requests, hasLength(1));
    expect(client.requests.single.url.toString(), _setupUrl);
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
    expect(bridge.calls, 0, reason: '下载未完成/未校验前不得启动安装器');

    stream.add(bytes.sublist(half));
    await stream.close();
    await _waitFor(
      tester,
      () => controller.state.phase == AppUpdatePhase.installPrompted,
      reason: 'Windows installer launched',
    );
    await tester.pumpAndSettle();
    expect(bridge.calls, 1);
    expect(bridge.requests.single.expectedVersion, '0.10.0');
    expect(bridge.requests.single.expectedSha256, digest);
    expect(bridge.requests.single.sourceUrl, _setupUrl);
    expect(opened, isEmpty, reason: '整个应用内流程都不能跳浏览器');
    expect(find.textContaining('安装程序已启动'), findsOneWidget);
    expect(find.textContaining('系统安装界面'), findsNothing);
    expect(find.text('重新调起安装'), findsOneWidget);
    expect(find.byKey(const Key('update.progress')), findsNothing);
    expect(
      File('${temp.path}${Platform.pathSeparator}updates'
              '${Platform.pathSeparator}lvyu-windows-setup-0.10.0.exe')
          .readAsBytesSync(),
      bytes,
    );
  }, variant: windowsOnly);

  testWidgets('Windows：安装桥验签失败时弹窗显示签名失败提示、清理安装包且不宣称已启动', (
    WidgetTester tester,
  ) async {
    final List<int> bytes = utf8.encode('fake-windows-setup-for-signature');
    final String digest = sha256.convert(bytes).toString();
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      return http.StreamedResponse(
        Stream<List<int>>.value(bytes),
        200,
        contentLength: bytes.length,
        request: request,
      );
    });
    final _FakeWindowsBridge bridge = _FakeWindowsBridge(
      result: const WindowsInstallResult(
        ok: false,
        code: 'signature_invalid',
        message: 'signature_invalid: tampered',
      ),
    );
    final Directory temp =
        Directory.systemTemp.createTempSync('lvyu_win_fail_');
    final AppUpdateController controller = AppUpdateController(
      client: client,
      windowsBridge: bridge,
      platform: UpdatePlatform.windows,
      temporaryDirectory: () async => temp,
    );
    final List<Uri> opened = <Uri>[];
    addTearDown(() {
      controller.dispose();
      if (temp.existsSync()) {
        temp.deleteSync(recursive: true);
      }
    });

    await _openDialog(
      tester,
      UpdateDialog(
        checker: _checker(digest),
        controller: controller,
        openUrl: (Uri uri) async {
          opened.add(uri);
          return true;
        },
      ),
    );
    await tester.tap(find.byKey(const Key('update.primaryAction')));
    await tester.pump();
    await _waitFor(
      tester,
      () => controller.state.phase == AppUpdatePhase.failed,
      reason: 'signature failure state',
    );
    await tester.pumpAndSettle();
    expect(bridge.calls, 1);
    expect(controller.state.failure, AppUpdateFailure.untrustedSignature);
    expect(find.textContaining('数字签名无效'), findsOneWidget);
    expect(find.textContaining('安装程序已启动'), findsNothing);
    expect(find.textContaining('系统安装界面'), findsNothing);
    expect(find.text('下载并安装'), findsOneWidget, reason: '失败后允许再次下载重试');
    expect(find.byKey(const Key('update.progress')), findsNothing);
    expect(opened, isEmpty);
    expect(
      Directory('${temp.path}${Platform.pathSeparator}updates').listSync(),
      isEmpty,
      reason: '启动失败必须清理下载残留',
    );
  }, variant: windowsOnly);

  testWidgets('Windows：发布只有免安装 zip 时回退浏览器下载，不把 zip 交给安装桥', (
    WidgetTester tester,
  ) async {
    final _FakeClient client = _FakeClient((http.BaseRequest request) async {
      fail('zip-only release must not enter in-app installer download');
    });
    final _FakeWindowsBridge bridge = _FakeWindowsBridge();
    final Directory temp = Directory.systemTemp.createTempSync('lvyu_win_zip_');
    final AppUpdateController controller = AppUpdateController(
      client: client,
      windowsBridge: bridge,
      platform: UpdatePlatform.windows,
      temporaryDirectory: () async => temp,
    );
    final List<Uri> opened = <Uri>[];
    addTearDown(() {
      controller.dispose();
      if (temp.existsSync()) {
        temp.deleteSync(recursive: true);
      }
    });

    await _openDialog(
      tester,
      UpdateDialog(
        checker: _checker(null, includeSetup: false),
        controller: controller,
        openUrl: (Uri uri) async {
          opened.add(uri);
          return true;
        },
      ),
    );
    expect(find.text('去下载'), findsOneWidget);
    await tester.tap(find.byKey(const Key('update.primaryAction')));
    await tester.pumpAndSettle();
    expect(opened, <Uri>[Uri.parse(_zipUrl)]);
    expect(client.requests, isEmpty);
    expect(bridge.calls, 0);
  }, variant: windowsOnly);
}
