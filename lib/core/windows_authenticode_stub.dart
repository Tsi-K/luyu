import 'windows_authenticode_types.dart';

/// Web / 非 Windows 构建的占位：没有 WinVerifyTrust，验签必须失败关闭。
Future<WindowsSignatureResult> verifyWindowsAuthenticode(
  String executablePath,
) async {
  return WindowsSignatureResult.unavailable(
    'WinVerifyTrust is only available on Windows desktop builds',
  );
}

/// 非 Windows 进程不注册 Restart Manager 重启。
bool registerWindowsApplicationRestart() => false;
