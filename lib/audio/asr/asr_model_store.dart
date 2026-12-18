import 'dart:typed_data';

import 'asr_models.dart';

/// 取消 / 校验失败等失败类型在存储层以 [AsrException] 抛出。
export 'asr_status.dart' show AsrException, AsrFailureKind;

/// 按平台选择默认实现（IO 或 Web）。
export 'asr_model_store_io.dart'
    if (dart.library.js_interop) 'asr_model_store_web.dart';

/// 模型文件的存储 / 下载端口。
///
/// 原生端与 Web 端对「安装」的定义不同：
///   - 原生（IO）：校验通过的文件流式写入应用数据目录，JSON 清单记录
///     SHA-256 与字节数；之后每次启动只读清单 + 文件长度，不重复下载。
///   - Web：浏览器把模型取到内存并校验，引擎再写入 WASM 的 MEMFS；
///     刷新页面即释放，本次会话内切换模型无需重新下载。
abstract interface class AsrModelStore {
  /// 该模型是否已完整安装且校验通过。
  Future<bool> isInstalled(AsrModelSpec spec);

  /// 取已安装模型交给引擎的路径（Web 端同时带文件字节）。
  Future<AsrInstalledModel?> resolve(AsrModelSpec spec);

  /// 下载并校验模型；失败抛 [AsrException]。
  ///
  /// [onProgress] 的参数是（已收到字节数, 预期总字节数），覆盖模型全部文件。
  /// [isCancelled] 返回 true 时尽快中止并抛 `AsrFailureKind.cancelled`。
  Future<AsrInstalledModel> download(
    AsrModelSpec spec, {
    required void Function(int received, int total) onProgress,
    required bool Function() isCancelled,
  });

  /// 删除该模型的全部已安装文件；不存在时静默返回。
  Future<void> remove(AsrModelSpec spec);
}

/// 已安装模型解析出的文件位置。
class AsrInstalledModel {
  const AsrInstalledModel({
    required this.spec,
    required this.paths,
    this.bytesByPath,
  });

  final AsrModelSpec spec;

  /// 文件名 → 引擎可读路径（原生的绝对路径，或 Web 端 MEMFS 里的虚拟路径）。
  final Map<String, String> paths;

  /// 仅 Web 端使用：文件名 → 待写入 MEMFS 的字节。
  final Map<String, Uint8List>? bytesByPath;
}
