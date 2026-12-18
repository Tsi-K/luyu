import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import 'asr_model_store.dart';

// 说明：sherpa_onnx 的 Web 绑定把模型路径原样交给 WASM 内的 C++ 代码，
// 由 Emscripten 的 MEMFS 打开；浏览器不能直接读宿主磁盘路径，所以要先
// 把校验过的模型字节写进 MEMFS。sherpa_onnx 2.0.4 的 Dart Web 绑定只提供
// initBindingsAsync()，并未封装写文件；这里通过它暴露的全局 Module.FS 完成。
// 这套做法已在 headless Chrome 里用官方 sherpa-onnx-asr.js 实测跑通
// （Paraformer small 与 SenseVoice 均可离线出字）。

/// Web 端没有需要预加载的原生 DLL（WASM 由 initBindingsAsync 载入）。
Future<void> preloadAsrRuntime() async {}

/// 绕过 `sherpa_onnx_web 2.0.4` 的一个 Web 绑定缺陷。
///
/// 该包的 `loadWasm()` 用间接 `eval` 执行 `sherpa-onnx-asr.js`，而脚本里的
/// `class OfflineRecognizer` / `class OfflineStream` 是类声明：在 eval 代码里
/// 类只存在于本次 eval 的词法环境，eval 结束后不会挂到 `globalThis`。随后
/// Dart 绑定调用 `new OfflineRecognizer(config, Module)` 时查
/// `globalThis.OfflineRecognizer` 得到 undefined，抛出
/// “OfflineRecognizer not found. Is sherpa-onnx-asr.js loaded?”（已在真实
/// headless Chrome 的 Flutter Web 构建中复现）。
///
/// 这里重新读取随包分发的同一份脚本，在同一次间接 eval 末尾把类显式赋给
/// `globalThis`。函数体仍闭包引用 eval 作用域里的辅助函数，WASM 与 Module
/// 均复用 sherpa_onnx 已加载的那一份；不修改 pub 缓存里的第三方代码。
Future<void> patchSherpaWebBindings() async {
  if (globalContext.getProperty('OfflineRecognizer'.toJS) != null) {
    return; // 未来版本若已修复，直接使用官方绑定。
  }
  final ByteData data = await rootBundle
      .load('packages/sherpa_onnx_web/assets/sherpa-onnx-asr.js');
  final String source = utf8.decode(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
  const String bridge = '\n;'
      'globalThis.OfflineRecognizer = OfflineRecognizer;'
      'globalThis.OfflineStream = OfflineStream;'
      'globalThis.OnlineRecognizer = OnlineRecognizer;'
      'globalThis.OnlineStream = OnlineStream;';
  final JSFunction evalFn =
      globalContext.getProperty('eval'.toJS) as JSFunction;
  evalFn.callAsFunction(null, (source + bridge).toJS);
}

JSObject _fs() {
  final JSAny? module = globalContext.getProperty('Module'.toJS);
  if (module == null || !module.isA<JSObject>()) {
    throw StateError('sherpa-onnx WASM Module is not initialised');
  }
  final JSObject fs = (module as JSObject).getProperty('FS'.toJS) as JSObject;
  return fs;
}

void _ensureDirectory(String path) {
  final JSObject fs = _fs();
  final JSAny? raw = fs.callMethod<JSAny?>('analyzePath'.toJS, path.toJS);
  if (raw != null && raw.isA<JSObject>()) {
    final JSAny? exists = (raw as JSObject).getProperty('exists'.toJS);
    if (exists != null &&
        exists.isA<JSBoolean>() &&
        (exists as JSBoolean).toDart) {
      return;
    }
  }
  // 不存在才创建；已存在或并发创建由 Emscripten 抛错，忽略即可，
  // 真正的写入失败会在随后的 writeFile 处暴露。
  try {
    fs.callMethod<JSAny?>('mkdir'.toJS, path.toJS);
  } catch (_) {}
}

/// 把已下载并校验的模型字节写入 WASM 的 MEMFS。
Future<void> stageAsrModelFiles(AsrInstalledModel model) async {
  final Map<String, Uint8List>? bytesByPath = model.bytesByPath;
  if (bytesByPath == null) {
    return;
  }
  _ensureDirectory('/luyu_asr');
  _ensureDirectory('/luyu_asr/${model.spec.id}');
  final JSObject fs = _fs();
  for (final MapEntry<String, Uint8List> entry in bytesByPath.entries) {
    final String path = model.paths[entry.key]!;
    fs.callMethod<JSAny?>('writeFile'.toJS, path.toJS, entry.value.toJS);
  }
}

/// 删除 MEMFS 里的模型副本（切换 / 删除模型时释放 WASM 堆内存）。
Future<void> unstageAsrModelFiles(AsrInstalledModel model) async {
  final JSObject fs = _fs();
  for (final String path in model.paths.values) {
    try {
      fs.callMethod<JSAny?>('unlink'.toJS, path.toJS);
    } catch (_) {
      // 文件不存在或已释放：忽略。
    }
  }
}
