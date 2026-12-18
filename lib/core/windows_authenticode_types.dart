import 'package:flutter/foundation.dart';

/// Windows Authenticode（WinVerifyTrust）的验签结果分类。
///
/// 只有 [valid] 是可信签名；[unsigned] 表示文件根本没有内嵌签名，仅在官方
/// Release 来源 + 发布摘要都匹配时由上层按「可信来源」处理；[invalid] 包括
/// 摘要被篡改、证书过期/吊销/不受信任等一切验签失败；[unavailable] 表示
/// 当前系统无法完成校验（调用方必须失败关闭，不能当作未签名放行）。
enum WindowsSignatureStatus { valid, unsigned, invalid, unavailable }

/// WinVerifyTrust 的原始 HRESULT 与分类后的状态。
@immutable
class WindowsSignatureResult {
  const WindowsSignatureResult({
    required this.status,
    required this.hresult,
    required this.detail,
  });

  final WindowsSignatureStatus status;

  /// WinVerifyTrust 返回的 32 位有符号 HRESULT；未执行校验时为 -1。
  final int hresult;

  /// 诊断文本，只用于日志/错误详情，不直接展示给用户。
  final String detail;

  /// 把 WinVerifyTrust 的 HRESULT 归一化为可信/未签名/无效三类。
  ///
  /// `TRUST_E_NOSIGNATURE`（0x800B0100）以及旧系统对无签名文件返回的
  /// `TRUST_E_SUBJECT_FORM_UNKNOWN`、`TRUST_E_PROVIDER_UNKNOWN` 都表示文件
  /// 没有 Authenticode 签名；其余任何非 S_OK 结果都按验签失败拒绝。
  factory WindowsSignatureResult.fromHresult(int hresult) {
    final int unsigned = hresult & 0xffffffff;
    final int signed = unsigned.toSigned(32);
    final String code = '0x${unsigned.toRadixString(16).padLeft(8, '0')}';
    if (unsigned == 0) {
      return WindowsSignatureResult(
        status: WindowsSignatureStatus.valid,
        hresult: signed,
        detail: 'trusted Authenticode signature (S_OK)',
      );
    }
    if (unsigned == 0x800b0100 ||
        unsigned == 0x800b0003 ||
        unsigned == 0x800b0001) {
      return WindowsSignatureResult(
        status: WindowsSignatureStatus.unsigned,
        hresult: signed,
        detail: 'unsigned file (no Authenticode signature): $code',
      );
    }
    return WindowsSignatureResult(
      status: WindowsSignatureStatus.invalid,
      hresult: signed,
      detail: 'Authenticode verification failed: $code',
    );
  }

  factory WindowsSignatureResult.unavailable([
    String reason = 'Authenticode verification is unavailable',
  ]) {
    return WindowsSignatureResult(
      status: WindowsSignatureStatus.unavailable,
      hresult: -1,
      detail: reason,
    );
  }
}
