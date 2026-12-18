import 'windows_authenticode_stub.dart'
    if (dart.library.io) 'windows_authenticode_ffi.dart' as implementation;

import 'windows_authenticode_types.dart';

export 'windows_authenticode_types.dart';

/// 用 Windows 自带的 WinVerifyTrust 校验 PE 文件的 Authenticode 状态。
///
/// 只做信任链/签名完整性校验（不联网查吊销），不启动文件、不修改文件。
/// 失败或非 Windows 平台返回 [WindowsSignatureStatus.unavailable]，调用方
/// 应将其视为不可信。
Future<WindowsSignatureResult> verifyWindowsAuthenticode(
  String executablePath,
) {
  return implementation.verifyWindowsAuthenticode(executablePath);
}

/// 把当前进程登记为可由 Restart Manager 在更新后重启的应用（不带额外参数）。
/// 返回是否登记成功；失败不影响安装本身，最多需要用户手动重新打开应用。
bool registerWindowsApplicationRestart() {
  return implementation.registerWindowsApplicationRestart();
}
