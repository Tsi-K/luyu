import 'package:flutter/foundation.dart';

import '../audio_port.dart';
import '../recognizer_port.dart';
import 'asr_status.dart';

/// 录音结束后的「离线转写」识别器。
///
/// 与 [RecognizerPort] 的旧实现（系统识别服务一边开麦一边出字）不同：
/// 端侧模型不抢占麦克风，而是等 [RecorderPort] 把这一遍录音落成 16 kHz 单声道
/// WAV 后，再把 [RecordingClip] 交给 [transcribeClip] 离线识别。
///
/// 页面用 `recognizer is ClipRecognizer` 判断走哪条路：旧 Fake / 系统识别
/// 保持不变，端侧实现额外提供模型管理、状态监听与分窗转写。
abstract interface class ClipRecognizer implements RecognizerPort {
  /// 识别过程中（下载 / 加载 / 转写 / 失败）的状态；界面用它显示加载进度与错误。
  ValueListenable<AsrStatus> get status;

  /// 当前选中的模型 id（见 `asr_models.dart`）。
  String get selectedModelId;

  /// 读取已保存的模型选择（幂等，可在首帧后调用）。
  Future<void> loadPreferences();

  /// 该模型此刻是否已完整安装（原生端检查磁盘校验清单，Web 端检查本次会话缓存）。
  bool isInstalled(String modelId);

  /// 切换当前使用的模型并持久化；已安装的模型会被预加载，未安装的保持待下载。
  Future<void> selectModel(String modelId);

  /// 确保所选模型已加载，可以开始转写。未下载、加载失败都返回 false 并写入 [status]。
  Future<bool> prepare();

  /// 下载并校验模型；成功后若 [select] 为 true 会切换为当前模型并预加载。
  Future<void> downloadModel(String modelId, {bool select = true});

  /// 删除已安装的模型文件（若正在使用会先卸载引擎）。
  Future<void> removeModel(String modelId);

  /// 把一段录音离线转成文字。
  ///
  /// - [onText]：识别过程中先逐窗送出部分结果（`isFinal: false`），最后一窗结束时
  ///   送出完整结果（`isFinal: true`）。短录音只调用一次。
  /// - 返回完整文字；没识别到、失败或被取消时返回 null（原因在 [status]）。
  /// - 不会抛出识别异常；取消令牌通过 [RecognizerPort.cancel] 触发。
  Future<String?> transcribeClip(
    RecordingClip clip, {
    required void Function(String text, bool isFinal) onText,
    String? language,
  });
}

/// 取消后下一次转写 / 准备可继续使用同一个识别器实例（只递增代号，不销毁引擎）。
AsrStatus asrIdle({String? modelId}) => AsrStatus(modelId: modelId);
