import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

import 'windows_authenticode_types.dart';

/// WinVerifyTrust 的 GUID 结构（16 字节）。
final class _Guid extends Struct {
  @Uint32()
  external int data1;
  @Uint16()
  external int data2;
  @Uint16()
  external int data3;
  @Array(8)
  external Array<Uint8> data4;
}

/// WINTRUST_FILE_INFO（x64 为 32 字节）。
final class _WinTrustFileInfo extends Struct {
  @Uint32()
  external int cbStruct;
  external Pointer<Utf16> pcwszFilePath;
  external Pointer<Void> hFile;
  external Pointer<Void> pgKnownSubject;
}

/// WINTRUST_DATA（x64 为 88 字节）。
final class _WinTrustData extends Struct {
  @Uint32()
  external int cbStruct;
  external Pointer<Void> pPolicyCallbackData;
  external Pointer<Void> pSIPClientData;
  @Uint32()
  external int dwUIChoice;
  @Uint32()
  external int fdwRevocationChecks;
  @Uint32()
  external int dwUnionChoice;
  external Pointer<_WinTrustFileInfo> pFile;
  @Uint32()
  external int dwStateAction;
  external Pointer<Void> hWVTStateData;
  external Pointer<Utf16> pwszURLReference;
  @Uint32()
  external int dwProvFlags;
  @Uint32()
  external int dwUIContext;
  external Pointer<Void> pSignatureSettings;
}

typedef _WinVerifyTrustNative = Int32 Function(
  IntPtr hwnd,
  Pointer<_Guid> actionId,
  Pointer<_WinTrustData> trustData,
);
typedef _WinVerifyTrustDart = int Function(
  int hwnd,
  Pointer<_Guid> actionId,
  Pointer<_WinTrustData> trustData,
);

const int _wtdUiNone = 2;
const int _wtdRevokeNone = 0;
const int _wtdChoiceFile = 1;
const int _wtdStateActionVerify = 1;
const int _wtdStateActionClose = 2;

/// 不联网：禁用吊销检查并使用缓存 URL 检索，避免验签在离线/受限网络下卡住。
/// 仍会完整校验签名摘要、证书有效期与证书链信任。
const int _wtdProvFlags = 0x00000010 | 0x00001000;

/// WINTRUST_ACTION_GENERIC_VERIFY_V2
/// {00AAC56B-CD44-11d0-8CC2-00C04FC295EE}
const List<int> _genericVerifyV2Bytes = <int>[
  0x6b, 0xc5, 0xaa, 0x00, // Data1 little-endian
  0x44, 0xcd, // Data2
  0xd0, 0x11, // Data3
  0x8c, 0xc2, 0x00, 0xc0, 0x4f, 0xc2, 0x95, 0xee,
];

Future<WindowsSignatureResult> verifyWindowsAuthenticode(
  String executablePath,
) async {
  if (!Platform.isWindows) {
    return WindowsSignatureResult.unavailable(
      'WinVerifyTrust is only available on Windows',
    );
  }
  final File file = File(executablePath);
  if (executablePath.isEmpty || !await file.exists()) {
    return WindowsSignatureResult.unavailable(
      'WinVerifyTrust skipped: file does not exist',
    );
  }
  try {
    return _verifyExecutable(executablePath);
  } on Object catch (e) {
    return WindowsSignatureResult.unavailable(
      'WinVerifyTrust call failed: $e',
    );
  }
}

WindowsSignatureResult _verifyExecutable(String executablePath) {
  final DynamicLibrary wintrust = DynamicLibrary.open('wintrust.dll');
  final _WinVerifyTrustDart verify =
      wintrust.lookupFunction<_WinVerifyTrustNative, _WinVerifyTrustDart>(
          'WinVerifyTrust');

  final Pointer<Utf16> widePath = executablePath.toNativeUtf16();
  final Pointer<_Guid> action = calloc<_Guid>();
  final Pointer<_WinTrustFileInfo> fileInfo = calloc<_WinTrustFileInfo>();
  final Pointer<_WinTrustData> data = calloc<_WinTrustData>();
  try {
    final Pointer<Uint8> actionBytes = action.cast<Uint8>();
    for (int i = 0; i < _genericVerifyV2Bytes.length; i++) {
      actionBytes[i] = _genericVerifyV2Bytes[i];
    }

    fileInfo.ref
      ..cbStruct = sizeOf<_WinTrustFileInfo>()
      ..pcwszFilePath = widePath
      ..hFile = nullptr
      ..pgKnownSubject = nullptr;

    data.ref
      ..cbStruct = sizeOf<_WinTrustData>()
      ..pPolicyCallbackData = nullptr
      ..pSIPClientData = nullptr
      ..dwUIChoice = _wtdUiNone
      ..fdwRevocationChecks = _wtdRevokeNone
      ..dwUnionChoice = _wtdChoiceFile
      ..pFile = fileInfo
      ..dwStateAction = _wtdStateActionVerify
      ..hWVTStateData = nullptr
      ..pwszURLReference = nullptr
      ..dwProvFlags = _wtdProvFlags
      ..dwUIContext = 0
      ..pSignatureSettings = nullptr;

    // INVALID_HANDLE_VALUE：不显示任何 UI，也不向调用方窗口发消息。
    final int hresult = verify(-1, action, data);
    // 释放 WinVerifyTrust 为本次校验分配的 hWVTStateData，避免每次验签泄漏。
    data.ref.dwStateAction = _wtdStateActionClose;
    verify(-1, action, data);
    return WindowsSignatureResult.fromHresult(hresult);
  } finally {
    calloc.free(data);
    calloc.free(fileInfo);
    calloc.free(action);
    malloc.free(widePath);
  }
}

typedef _RegisterApplicationRestartNative = Int32 Function(
  Pointer<Utf16> commandLine,
  Uint32 flags,
);
typedef _RegisterApplicationRestartDart = int Function(
  Pointer<Utf16> commandLine,
  int flags,
);

/// 让 Restart Manager 在 Inno Setup 静默覆盖安装后能重新启动本应用。
/// 必须在安装器尝试关闭进程之前调用（生产桥在启动安装器前调用）。
bool registerWindowsApplicationRestart() {
  if (!Platform.isWindows) {
    return false;
  }
  try {
    final DynamicLibrary kernel32 = DynamicLibrary.open('kernel32.dll');
    final _RegisterApplicationRestartDart register = kernel32.lookupFunction<
        _RegisterApplicationRestartNative,
        _RegisterApplicationRestartDart>('RegisterApplicationRestart');
    final int hresult = register(nullptr, 0);
    return hresult == 0; // S_OK
  } on Object {
    return false;
  }
}
