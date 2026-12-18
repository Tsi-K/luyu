import 'dart:ffi';
import 'dart:io';

import 'asr_model_store.dart';

/// 原生端：加载 sherpa-onnx 之前，把随包分发的推理运行时按绝对路径预加载。
///
/// Windows 自带 `C:\Windows\System32\onnxruntime.dll`（旧版 1.17.1），如果只按
/// 文件名 `onnxruntime.dll` 让 `sherpa-onnx-c-api.dll` 隐式解析依赖，在某些
/// 启动顺序下会先命中系统目录里的旧版而崩溃（已在本机用 Dart CLI 复现）。
/// 这里先把可执行文件同目录、随插件拷入的运行时（1.28.2）载入进程，之后
/// 同名依赖会复用已加载模块。只用 dart:ffi，不依赖 Flutter 插件。
Future<void> preloadAsrRuntime() async {
  if (!Platform.isWindows) {
    return;
  }
  try {
    final String exeDir = File(Platform.resolvedExecutable).parent.path;
    final File ort = File('$exeDir${Platform.pathSeparator}onnxruntime.dll');
    if (await ort.exists()) {
      DynamicLibrary.open(ort.path);
    }
  } on Object {
    // 预加载只是双保险：失败时仍由随后的 initBindingsAsync() 走默认加载，
    // 真正的加载错误会在那里暴露为 engineLoad。
  }
}

/// 原生端使用官方 FFI 绑定，不需要 Web 端的类导出补丁。
Future<void> patchSherpaWebBindings() async {}

/// 原生端：模型文件本来就在磁盘上，sherpa-onnx 直接按路径读取，无需搬运。
Future<void> stageAsrModelFiles(AsrInstalledModel model) async {}

/// 原生端释放模型文件在虚拟文件系统里的副本（不适用）。
Future<void> unstageAsrModelFiles(AsrInstalledModel model) async {}
