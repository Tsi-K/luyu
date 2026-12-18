# 端侧离线语音识别（ASR）：实现、验证证据与边界

版本：0.8.0 起；评分联动口径于 0.8.2 更新。本文记录「语音识别转文字」的真实实现方式、模型与下载策略、
在哪些环境实际跑通过、以及仍然没有验证的部分，避免把未跑通的集成说成可用。

## 1. 结论先行

- 生产识别器已从 `speech_to_text`（Web 调浏览器在线识别、Windows 桌面基本不可用）
  换成 **sherpa-onnx 2.0.4 + Paraformer-small / SenseVoice int8 端侧离线模型**。
  旧的 `lib/audio/recognizer_speech.dart` 保留作参考，不再由工厂接入。
- 麦克风录音沿用现有 `RecorderPort`（Web 用 Web Audio 采集 PCM 后封成 WAV；原生用
  `record` 录 16 kHz 单声道 PCM16 WAV）。识别器不抢麦克风，而是在录音结束后读取
  `RecordingClip.bytes` 离线转写，再把文字回填到跟读条 / 口语练习 / 首页「今日开口一句」。
- 模型不随安装包分发：设置 → 语音 → 「离线识别模型」里首次点击「下载并使用」时才联网
  下载，校验 SHA-256 后落盘；之后断网也能识别。录音与识别文字只在本机内存里流转，
  不上传、不写日志。
- **已实测跑通**：Windows x64 原生 DLL（Dart FFI 探针）、headless Chrome 中的 WASM
  探针、以及真实 `flutter build web --release` 页面里的全链路（设置页下载 → 假麦克风
  录音 → 离线识别 → 界面显示「重点呢想谈三个问题首先呢就是这一轮全球金融动荡的表现」）。
- **尚未实测**：Flutter Windows 桌面 App 内的端到端、Android APK、iOS/macOS/Linux、
  真人麦克风与嘈杂场景准确率。详见第 7 节。

## 2. 数据流

```
麦克风（RecorderPort）
  └─ RecordingClip(bytes = 16 kHz 单声道 PCM16 WAV)
       └─ AsrAudio.decodeWav        复用跟读评分的 WavDecoder（下混/重采样到 16 kHz）
       └─ AsrAudio.trimSilence     按能量裁首尾静音；近静音 → noSpeech，不送模型
       └─ OnDeviceRecognizer.prepare()   确保所选模型已下载且已加载（状态：loading/ready）
       └─ AsrAudio.planWindows      长录音在目标长度附近找低能量点切窗（默认 8 s，最长 14 s）
            └─ SherpaAsrEngine.transcribe(window) → sherpa_onnx OfflineRecognizer
                 └─ AsrAudio.normalize + joinTranscripts
                      ├─ onText(累计文本, isFinal)   → 页面回填（部分结果 → 终稿）
                      └─ transcribeClip 返回值       → 页面最终态
```

关于「部分结果」：Paraformer 与 SenseVoice 都是**非流式整句模型**，没有原生逐字
流式输出。本实现把超过 14 秒的长录音切成多个窗口逐窗解码，每解完一窗就通过
`onText(text, isFinal: false)` 回填一次累计文字，最后一窗给 `isFinal: true`；14 秒以内
的短句只有一次终稿回调。录音进行中显示「正在听写…」，录音结束解码期间显示
「正在离线转写…」，模型下载 / 加载有对应进度与状态文案。没有实现「说话同时逐字
上屏」——那需要改用 streaming 模型（如 streaming paraformer / zipformer），见第 7 节。

## 3. 代码地图

| 文件 | 职责 |
| --- | --- |
| `lib/audio/asr/asr_models.dart` | 模型清单：仓库、文件、字节数、SHA-256、下载主机顺序、`LUYU_ASR_MIRROR` 覆盖 |
| `lib/audio/asr/asr_status.dart` | `AsrPhase` / `AsrFailureKind` / `AsrStatus` / `AsrException` |
| `lib/audio/asr/asr_audio.dart` | WAV 解码、静音裁剪、能量谷分窗、文本规范与拼接（纯 Dart，可单测） |
| `lib/audio/asr/asr_model_store.dart` | 存储端口 `AsrModelStore` 与 `AsrInstalledModel`，按平台条件导出 |
| `lib/audio/asr/asr_model_store_io.dart` | 原生存储 / 流式下载 / SHA-256 / `.part` 原子重命名 / 校验清单 |
| `lib/audio/asr/asr_model_store_web.dart` | 浏览器端下载到内存、边下边校验；本次会话内缓存 |
| `lib/audio/asr/asr_runtime_io.dart` / `asr_runtime_web.dart` | 平台差异：Windows 预加载 onnxruntime.dll；Web 写 MEMFS、导出 sherpa 的类 |
| `lib/audio/asr/asr_engine.dart` | `AsrEngine` 端口与 `SherpaAsrEngine`（两种模型共用 OfflineRecognizer） |
| `lib/audio/asr/on_device_recognizer.dart` | 状态机：模型选择 / 下载 / 加载 / 分窗转写 / 取消 / 错误收敛，实现 `ClipRecognizer` |
| `lib/audio/asr/clip_recognizer.dart` | 在 `RecognizerPort` 之上新增的端侧接口（不改旧端口签名） |
| `lib/audio/audio_recognizer_factory.dart` | 生产工厂返回 `OnDeviceRecognizer`；widget 测试仍注入不支持 Fake |
| `lib/audio/audio_fake.dart` | 新增 `FakeClipRecognizer`，供页面测试与上层功能注入 |
| `lib/design/widgets/asr_status_line.dart` | 状态文案 / 失败原因本地化映射与 `AsrStatusLine` |
| `lib/features/settings/asr_model_panel.dart` | 设置页离线模型面板（下载进度、取消、切换、重新下载、删除） |
| `lib/features/practice/widgets/practice_recorder.dart` | 端侧分支、`AsrStatusLine`、可选 `onTranscript` 回调 |
| `lib/features/follow_read/follow_read_bar.dart` | 端侧分支与 `_ClipAsrPanel`（部分结果、进度、失败说明） |
| `lib/features/oral/oral_task_page.dart` | 口语练习的端侧分支与状态显示 |
| `lib/features/settings/settings_page.dart` | `_RecognitionBlock` 在端侧识别器下嵌入模型面板；旧 Fake 路径保留原「检测」按钮 |
| `lib/core/strings.dart` | `asr.*` 新文案与 `settings.asrGuide*` / `follow.asrNote` 文案更新（中 / 英 / 马来文） |

依赖（`pubspec.yaml`）：`sherpa_onnx: 2.0.4`、`crypto: ^3.0.6`；SDK 约束升到
`>=3.4.0 <4.0.0`（`sherpa_onnx_web` 的要求）。`speech_to_text` 仍在依赖里但不再接入。

## 4. 模型与下载策略

### 4.1 内置可选模型（均来自 Hugging Face 仓库 `csukuangfj/...`，分支 `main`）

| id | 名称 | 文件 | 字节数 | SHA-256 |
| --- | --- | --- | ---: | --- |
| `paraformer-small`（默认） | 轻量模型 · Paraformer（`sherpa-onnx-paraformer-zh-small-2024-03-09`） | `model.int8.onnx` | 81,828,675 | `3ef6c19369b912f7caf3cef8e545c5ccd1a33d9d7ec792a46668dc41c4b229ec` |
| | | `tokens.txt` | 75,352 | `4b2d964e18b9cf139b473003b6698fb2ed9a2a5ec55b93daa677b28f578897aa` |
| `sensevoice-small` | 高精度模型 · SenseVoice（`sherpa-onnx-sense-voice-zh-en-ja-ko-yue-2024-07-17`） | `model.int8.onnx` | 239,233,841 | `c71f0ce00bec95b07744e116345e33d8cbbe08cef896382cf907bf4b51a2cd51` |
| | | `tokens.txt` | 315,894 | `f449eb28dc567533d7fa59be34e2abca8784f771850c78a47fb731a31429a1dc` |

- 合计：Paraformer **81,904,027 B（界面显示约 82 MB，二进制约 78.0 MiB）**；
  SenseVoice **239,549,735 B（约 240 MB，约 228.2 MiB）**。
- SHA-256 取自仓库 LFS 元数据，并在本地下载后逐一复核一致。
- Paraformer：中文为主，加载/解码更快、体积小，作为默认，适合手机与网页。
- SenseVoice：配置 `language = 'zh'`、`useInverseTextNormalization = true`；实测输出带
  标点、规范数字，并返回 `lang / emotion / event` 字段（当前界面只显示文字）。
  它不支持马来语，不要把它宣传成「马来语识别」。

### 4.2 下载地址与顺序

每个文件按以下顺序尝试，前一个失败（网络错误、超时、HTTP 非 200、大小或摘要不符）
自动换下一个：

1. `--dart-define=LUYU_ASR_MIRROR=https://your.mirror` 指定的自建镜像（可选，最优先）
2. `https://hf-mirror.com/<repo>/resolve/main/<file>`（国内镜像）
3. `https://huggingface.co/<repo>/resolve/main/<file>`（官方源兜底）

本机环境实测：命令行 `curl` 直连 huggingface.co 不通，但 Chrome 内 fetch 在
2026-12-18 的验证里能拿到 `huggingface.co` 的 200（下载 Paraformer 全程约 90 s）；
同一次页面会话里 hf-mirror 的两个文件都报了 CORS `No 'Access-Control-Allow-Origin'`，
而更早的独立探针中 hf-mirror 带 CORS 成功返回过。也就是说 **hf-mirror 的浏览器跨域
行为在本机不稳定，官方源兜底本次实际承担了下载**；SenseVoice 另一次下载走
hf-mirror 仅约 14 s 完成。面向中国大陆用户时 hf-mirror 是否稳定可用仍是一个需要
上线后观察的外部依赖；必要时用 `LUYU_ASR_MIRROR` 指向自己可控、带 CORS 的镜像。
用 `http` 包（浏览器 fetch）发起 GET，不带 Range 等会触发预检的请求头。

### 4.3 原生端（Windows / Android / iOS / macOS / Linux）

- 目录：`getApplicationSupportDirectory()/asr_models/<modelId>/`
  （Windows 通常为 `%APPDATA%\Luyu\Luyu\asr_models\...`，由 path_provider 决定；
  写到用户可写的数据目录，不写安装目录）。
- **Android 权限（0.8.1 修复）**：正式包只合并 `android/app/src/main/AndroidManifest.xml`，
  此前 `INTERNET` 只写在 debug / profile 清单里，导致 release 包点下载必然网络失败。
  现已在主清单声明 `INTERNET` 与既有的 `RECORD_AUDIO`；模型写入应用私有支持目录，
  不需要外部存储权限。`test/audio/android_manifest_permissions_test.dart` 静态守住该前提。
- **TLS / 明文策略**：内置下载源全部为 HTTPS；`IoAsrModelStore` 拒绝非本机回环的
  `http://` 下载源并给出明确原因（Android 9+ 默认禁止明文流量，未开启全局
  `usesCleartextTraffic`）。自建镜像 `LUYU_ASR_MIRROR` 必须是 HTTPS；
  仅 `localhost` / `127.0.0.1` / `::1` 允许 HTTP（供本地测试服务器）。
- **超时、重定向与错误分类**：等待响应头 30 s、数据块间静默 45 s 超时后换下一个源；
  自动跟随最多 5 次重定向（hf-mirror 的 307 → resolve-cache 已验证）；网络错误 /
  非 200 / 大小或 SHA-256 不符按源回退；磁盘满、目录不可写、重命名失败等
  `FileSystemException` 直接归为 `storage`，不再误当网络错误去重试其它源。
- **并发与取消（0.8.1 加固）**：取消令牌每 150 ms 轮询一次，卡在连接 / 响应头 / 数据流时
  会主动 abort 请求并强制关闭 client，及时清理自己的 `.part`；`OnDeviceRecognizer`
  取消后只允许一个「等旧任务收尾再重试」的排队请求，等待期间再次取消会撤销它，
  连续点击不会并行下载；下载进行中删除模型会先取消并等旧任务收尾再删目录；
  `dispose()` 也会等旧下载清理完成。
- 流式写盘：不把 82–240 MB 读进内存；每次尝试用唯一临时名
  `<文件名>.<微秒>.part`，边写边用 `crypto` 做 SHA-256，长度与摘要都匹配后才删除旧
  文件并重命名为正式文件；失败/取消时在 `finally` 里只删自己的 `.part`。
- 全部文件就绪后写 `asr-manifest.json`（schema=1，记录 modelId、每个文件的 bytes 与
  sha256），先写 `.tmp` 再重命名。`isInstalled` 校验清单内容 + 文件存在 + 长度，
  所以重启后不需要重新哈希 82–240 MB；文件被改短或清单被改会判为未安装并触发重下。
- 若目录里已有完整且哈希正确的模型文件但缺清单（上次写完文件来不及写清单），会先
  校验复用，不重复下载。
- 取消：同步下载 / 界面取消会通知存储层尽快抛 `cancelled`；`OnDeviceRecognizer`
  把旧下载 Future 串行化，取消后立刻重试会等旧任务清理完 `.part` 再发起新下载。
- 删除：先卸载引擎释放句柄再删目录；删除失败（例如文件仍被占用）抛 `storage`，
  识别器重新用 `isInstalled` 复核并保留「已下载」标记、显示错误，不假装已删除。
- Windows 运行时：`sherpa_onnx_windows 2.0.4` 在 pub 包里带 x64 的
  `onnxruntime.dll`（1.28.2）、`sherpa-onnx-c-api.dll` 等，Flutter 插件 CMake 会把
  `sherpa-onnx-c-api.dll` 与 `onnxruntime.dll` 拷到 exe 同目录。`asr_runtime_io.dart`
  在初始化前显式 `DynamicLibrary.open(<exeDir>/onnxruntime.dll)` 预加载随包版本，
  避免命中 `C:\Windows\System32\onnxruntime.dll`（旧版 1.17.1，与 c-api 需要的
  ORT API 28 不匹配会崩溃——已用 Dart CLI 复现）。该崩溃只在「DLL 不与 exe 同目录」
  的脚本场景复现；Flutter App 的 exe 目录优先顺序与预加载构成双保险。

### 4.4 Web 端

- 浏览器不能直接写宿主磁盘：`WebAsrModelStore` 用 `http` 流式下载到内存并边下边算
  SHA-256，校验通过后保存在本次会话的 map 中；`asr_runtime_web.dart` 再把它写入
  sherpa-onnx WASM 的 MEMFS（`/luyu_asr/<modelId>/<file>`）。
- 刷新页面后模型需要重新载入（Paraformer 实测要再下载约 90 s）；同一标签页内切换
  已下载的模型不会重复下载。**没有做 IndexedDB / Cache Storage 持久化**，这是后续
  最值得补的 Web 体验优化。
- `sherpa.initBindingsAsync()` 会加载随插件资源分发的 WASM（约 16.6 MB）与 JS 包装。
- **绕过的第三方绑定缺陷**：`sherpa_onnx_web 2.0.4` 的 `loadWasm()` 用间接 `eval`
  执行 `sherpa-onnx-asr.js`；脚本里的 `class OfflineRecognizer / OfflineStream` 是类
  声明，在 eval 代码里只存在于本次 eval 的词法环境，不会挂到 `globalThis`。随后
  Dart 绑定 `globalContext.getProperty('OfflineRecognizer')` 为 undefined，真实页面
  报 `Bad state: OfflineRecognizer not found. Is sherpa-onnx-asr.js loaded?`。
  修复在 `patchSherpaWebBindings()`：重新读取同一份随包 `sherpa-onnx-asr.js`（不修改
  pub 缓存），在同一次间接 eval 末尾把 `OfflineRecognizer`、`OfflineStream` 等类显式
  赋给 `globalThis`。之后官方 `OfflineRecognizer(config)` 工厂可用。若未来版本官方已
  修复（`globalThis.OfflineRecognizer` 已存在），补丁直接跳过。
- 另一个绑定注意点：Web 的 `OfflineStream.acceptWaveform` 用 `new Float32Array(samples.buffer)`
  传样本，会忽略 `Float32List` 视图的偏移与长度；若把带偏移的分窗视图直接传入，每窗
  都会重复送整段原始录音。`OnDeviceRecognizer` 改为每窗 `Float32List.fromList(...)`
  复制出独立 buffer（原生端同样安全，代价很小）。
- 官方 `sherpa_onnx 2.0.4` 的 Web 端 `OnlineRecognizer` 是未实现 stub（调用即抛
  UnsupportedError），本实现只用 OfflineRecognizer；即使 JS 包装里有在线类，也
  没有接入原生流式识别。

## 5. 状态、回填与错误处理

`AsrStatus { phase, modelId, progress, failure, detail }` 通过
`ValueListenable<AsrStatus>` 暴露；`detail` 只放错误类型 / 消息（不含音频或文字），
用于调试（加载失败时 `debugPrint('[luyu-asr] load failed …')`）。

| 场景 | 状态 / 失败类型 | 界面表现 |
| --- | --- | --- |
| 下载中 | `downloading`，`progress` 0–1 | 模型卡片进度条 + 百分比 + 已收/总 MB + 「取消」；面板底部状态行同步显示 |
| 连接中 / 取消后等旧任务收尾 | `downloading(progress:null)` / `preparing` | 「正在连接模型下载源…」/「正在加载本地识别模型…」，按钮禁用 |
| 加载模型 | `loading` → `ready` | 「正在加载本地识别模型…」，成功后消失 |
| 录音中 | `ready`（或仍在 `loading`） | 跟读条显示「正在听写…」，录音按钮变「停止」；口语页显示录音计时与状态行 |
| 转写中 | `transcribing`，逐窗回调部分结果 | 「正在离线转写…」，部分文字实时回填，终稿后状态行消失并显示来源说明 |
| 没下载模型 | `noModel` | 「还没有下载识别模型：请到 设置 → 语音 下载（约 82 MB 起）。」录音、回放、自评照常 |
| 下载失败 / 校验失败 / 存储失败 | `download` / `checksum` / `storage` | 对应中文说明（检查网络；重新下载；检查磁盘与权限），不标记已安装 |
| 引擎加载失败 | `engineLoad` | 「本地识别引擎加载失败：可在 设置 → 语音 重新下载模型，或继续录音回放与自评。」 |
| 录音过短 / 过静 / 模型没出字 | `noSpeech` | 「没有识别到说话内容：请靠近麦克风、说得清楚一些再试。」纯静音不会送进模型 |
| 非 PCM WAV / 空字节（如 Web 降级到 MediaRecorder 的 webm） | `unsupported` | 「这次录音的格式无法离线识别（需要 PCM WAV）；仍可回放与自评。」 |
| 推理异常 | `decode` | 「识别过程中出错：录音仍可回放与自评，可以再试一次。」下一次可重试，不会卡死 |
| 用户取消 / 开始新录音 / 离开页面 | `cancelled`（下载）或回到 `ready` | 转写代号变化后旧窗结果直接丢弃、不再回调；旧回调由页面的 session 令牌拦截 |

- 识别开关（设置 → 语音 → 语音识别文字）关闭时：端侧路径不加载模型、不转写，录音回放
  与自评保留，并提示去哪里开启。
- 识别文字处理：`normalize` 去掉 SenseVoice 残留控制标记（`<|zh|>` 等）、合并中文间
  多余空格，不臆测补标点；`joinTranscripts` 中文直接相连、英文词间补空格、全角标点
  后不补空格。模型给出的标点原样保留。
- `PracticeRecorder` 新增可选 `ValueChanged<String>? onTranscript`：识别文字每次实际
  变化时回调（清空为 `''`；部分结果与终稿都会回调；相同值不重复），供上层如语音
  挑战页做关键词覆盖参考，不写入学习记录。`RecognizerPort` 接口未变，端侧通过额外的
  `ClipRecognizer` 接口接入。
- **0.8.2 起识别文字是参考分的必要证据（不再有纯声学降级分）**：`PracticeRecorder`
  与 `OralTaskPage` 把端侧 ASR 终稿交给 `OralScorer`，只按「内容对齐（去声调拼音
  F1）＋要点覆盖（关键词）＋流利节奏（有效发声/停顿/语速）」评分；`FollowReadBar`
  等终稿后调用 `FollowScorer`，只按「读音对齐 70% ＋流利节奏 30%」评分。
  - **没有可用文字**（未下载模型、模型加载/识别失败、识别为空或只有语气词、识别开关
    关闭）时，评分器返回 `status=noTranscript`、`overall/content/fluency=null`：
    **不出分**，不写最高分/不写折算自评分，也不显示「可信度低」「封顶 60/65 分」。
    结果卡只保留录音事实（总时长、检测到发声秒数、参考示例时长）与可做事项，并明确
    提示到 设置 → 语音 开启文字识别或下载离线模型后再录一遍。
  - **全程无声/有效发声不足**为 `status=silent`、所有分数为 null，只提示检查麦克风；
    录音过短/无法解码则 `FollowScore.error` 或 `OralScorer.score == null`，同样不出分。
  - 只有 `isScored==true` 才计算综合分并持久化；`OralScore.outOf` 对未出分结果抛
    `StateError`，防止页面或存档写入伪 0 分。`OralTaskPage` 的总结页在未出分时不再
    显示 `0 / 满分`、及格/继续练标签或「已保存」。录音回放、示范与手动自评始终保留。
  - 旧 MFCC / DTW / 声学相似/声学表现维度、参考特征资产与生成脚本已在 0.8.2 删除，
    唯一保留的能量帧只用于有效发声/停顿/语速，不与任何示范音比对。详见 `docs/scoring.md`。

## 6. 实际验证证据（2026-12-18，Windows 11 本机）

### 6.1 环境

Flutter 3.50.1 / Dart 3.14.0；Chrome 159.0.8154.108（headless）；Python 3.12 仅用于探针脚本与
本地 HTTP 服务。本机**没有** Android SDK、Visual Studio C++ 工作负载，所以无法本地
`flutter build apk` / `flutter build windows`。github.com、huggingface.co 的 curl 直连
超时，`pub.dev`、`hf-mirror.com` 可达；Chrome 内 fetch huggingface.co 实测可达（见 4.2）。

### 6.2 Windows x64 原生 DLL（Dart FFI 探针，非 Flutter App 内）

用 `sherpa_onnx 2.0.4` 的 Dart FFI 绑定，直接加载 pub 缓存里的
`sherpa_onnx_windows-2.0.4/windows/x64/*.dll` 与下载到本地的模型，识别仓库自带测试音
（16 kHz WAV）：

| 模型 | 加载 | 音频 | 解码 | 输出 |
| --- | ---: | --- | ---: | --- |
| Paraformer small int8 | ~1.08 s | `0.wav` 5.61 s | 74 ms | 对我做了介绍啊那么我想说的是呢大家如果对我的研究感兴趣呢嗯 |
| Paraformer small int8 | ~1.08 s | `1.wav` 5.15 s | 75 ms | 重点呢想谈三个问题首先呢就是这一轮全球金融动荡的表现 |
| Paraformer small int8 | ~1.14 s | `2-zh-en.wav` 8.10 s | 99 ms | yesterday was 星期一 today is tuesday 明天是星期三 |
| SenseVoice int8 | ~0.99 s | `zh.wav` 5.59 s | 216 ms | 开饭时间早上9点至下午5点。 |
| SenseVoice int8 | ~1.07 s | `en.wav` 7.15 s | 291 ms | The tribal chieftain called for the boy and presented him with 50 pieces of code. |
| SenseVoice int8 | ~0.99 s | `yue.wav` 5.15 s | 200 ms | 呢几个字都表达唔到我想讲嘅意思。 |

（2 线程 CPU；SenseVoice 同时返回 `lang=<|zh|>` 等字段。）这证明模型文件、校验和、
配置与原生推理真实可用；**不等于** Flutter Windows exe 已实测——那一步由 CI 的
`windows-latest` 构建与桌面交付同学验证。

### 6.3 Web WASM 独立探针（headless Chrome，直接调官方 JS 包装）

同一 Chrome 里加载 `sherpa_onnx_web` 的 `sherpa-onnx-wasm-web.js/.wasm` 与
`sherpa-onnx-asr.js`，把模型 `FS.writeFile` 进 MEMFS 后 `new OfflineRecognizer(...)`：

- 首屏 WASM 获取 + 就绪约 0.17–0.35 s（本地 HTTP，16.6 MB）。
- Paraformer：取模型 81.8 MB 248 ms + 写 MEMFS 15 ms + 建识别器约 0.83 s；`0.wav` 解码
  236 ms、`1.wav` 182–206 ms，文字与原生 DLL 完全一致。
- SenseVoice：取模型 239.2 MB 700 ms + 写 MEMFS 38 ms + 建识别器 749 ms；`sv-zh.wav`
  解码 738 ms / 680 ms，输出「开饭时间早上9点至下午5点。」与 `lang=<|zh|>`。
- 控制台有 WASM 不支持多线程、自动把 `num_threads` 降为 1 的提示（引擎在 Web 上主动
  传 1）。

### 6.4 真实 Flutter Web release 构建的全链路 E2E（headless Chrome + 假麦克风）

`flutter build web --release --no-wasm-dry-run` 成功，产物包含
`assets/packages/sherpa_onnx_web/assets/sherpa-onnx-wasm-web.wasm` 等资源。用
`python -m http.server` 在 `127.0.0.1:8766` 服务 `build/web`，Chrome 以
`--use-fake-ui-for-media-stream --use-fake-device-for-media-stream
--use-file-for-fake-audio-capture=<wav>` 启动，通过 CDP 在真实界面上点按：

1. 打开应用 → 跳过引导 / 稍后创建档案 → 我的 → 设置 → 滚到「离线识别模型」，
   看到 Paraformer（推荐）、SenseVoice 两张卡片及说明，模型未下载。
2. 点 Paraformer「下载并使用」：界面出现进度条与「取消」，进度 `0% → 1% → … → 100%`
   （约 90.6 s 出现「已下载 / 重新下载 / 删除模型」）。网络记录：两次
   `hf-mirror.com/...` 请求被 CORS 拦截，随后两次 `huggingface.co/...` 返回 200
   （模型与 tokens），说明多源回退真实生效。面板全局状态行随后显示
   「正在加载本地识别模型…」，约 1.8 s 后消失（`ready`）。
3. 返回 → 首页 →「今日开口一句」→「跟读」（跟读条） → 录音 7.0 s，期间面板显示
   「你说的话（识别结果） / 正在听写…」→ 点「停止」。
4. 约 3 s 后截图显示识别卡片：
   **「重点呢想谈三个问题首先呢就是这一轮全球金融动荡的表现」**，下方
   「文字由本机离线模型识别，仅供参考，可能有误」，同时出现回放、参考分与自评入口。
   这正是假麦克风播放的 `1.wav` 的参考文本；此前同一构建第一次失败时该处显示的是
   「本地识别引擎加载失败…」，修复 Web 类导出后复测成功。截图：
   `build/asr-probe/e2e-final-result.png`（构建产物目录，不入库）。
5. 在同一页面继续测 SenseVoice：点其「下载并使用」，进度 0→100%（约 13.6 s 收到
   240 MB，本机 JS 堆约 637 MB），约 16.5 s 出现「已下载 / 当前使用」，无加载失败
   状态；再走一遍跟读录音，界面回填 SenseVoice 输出「重点呢。」并附来源说明。
   该次假麦克风音频是循环播放的，录音起点落在文件中间，只录到片段，所以短输出
   是输入片段所致，不作为整句准确率证据；整句证据见 6.3 的 `sv-zh.wav`。

复现脚本（验证用临时文件，均在 `build/asr-probe/` 下，未入库）：
`dart_cli/bin/probe.dart`（原生 DLL 探针）、`web_probe/probe.html` + `cdp.mjs`
（WASM 探针）、`e2e_full.mjs` / `e2e_sv_watch.mjs` / `e2e_flow.mjs`（真实页面驱动）。
它们依赖非提交的模型与本地服务，只作为本次证据留痕。

### 6.5 自动化测试（0.8.1 及以前历史记录；评分口径以 6.7 与 docs/scoring.md 为准）

- `flutter test test/audio/`：**30 例通过**。
  - `asr_audio_test.dart`（13）：WAV 解码 / 48 kHz 双声道下混、静音与低底噪判空、
    首尾裁剪、能量谷切窗、恒定能量切点、拼接与规范化。
  - `asr_model_store_io_test.dart`（7，本地 `HttpServer`）：流式下载与进度、SHA-256
    校验、原子落盘、清单复用（新实例模拟重启）、删目录；篡改摘要 → `checksum` 且无
    残留；404 → `download`；第一下载源 404 自动回退；取消不发请求；文件改短 / 清单
    篡改后重下修复；无清单但完整文件复用不重下。
  - `on_device_recognizer_test.dart`（10，Fake store/engine）：未下载不偷下、下载进度→
    加载→转写回填、长录音两窗先部分后终稿、引擎异常后重试、静音/非 WAV/空字节、
    转写中途取消、选择持久化与切换卸载、下载失败类型、取消后立即重试的串行化、
    删除被占用保留标记并报错。
- 页面 widget 测试：`practice_recorder_offline_test.dart`（5：端侧回填与
  `onTranscript`、未下载降级、关闭开关不转写、模型面板下载→删除、下载失败）、
  `follow_read_clip_asr_test.dart`（2：端侧跟读回填与来源说明、未下载降级）。
  `follow_read_bar_test.dart` 一条旧系统识别来源文案断言已更新为新文案。
- 合并收尾前重跑的相关子集：`test/audio/`、`test/features/practice/`（含旧
  `practice_recorder_test.dart`）、`test/features/follow_read/`、`oral_auto_score_test.dart`、
  `settings_navigation_test.dart`、`v052_settings_test.dart` 共 **72 例全部通过**。
- 最终集成后（lead，2026-12-18）复跑：`flutter analyze --no-fatal-infos` **No issues
  found**；`flutter test --no-pub` 全量 **221 例通过、0 失败**。其中 ASR 相关的
  `test/audio/` 30 例、`practice_recorder_offline_test.dart` 5 例、
  `follow_read_clip_asr_test.dart` 2 例均保持通过，合并后的 academy 流程用例
  也覆盖了端侧转写回填与语音挑战打卡。

### 6.6 0.8.1 增量验证（2026-12-18，历史记录）

- `test/audio/android_manifest_permissions_test.dart`：先红（主清单缺 `INTERNET`）后绿；
  断言 release 唯一合并的主清单同时声明 `INTERNET` 与 `RECORD_AUDIO`。
- `test/audio/asr_model_store_io_test.dart` 新增 5 例：下载中途对端卡住时取消须在
  1.5 s 内抛 `cancelled` 并清理 `.part`；首个源只连不回响应头按超时切换下一源；
  307 重定向跟随；落盘重命名失败归 `storage` 且不重试其它源；非回环明文 `http://`
  下载源被拒绝并要求 HTTPS。全部本地 `HttpServer`，不依赖外网。
- `test/audio/on_device_recognizer_test.dart` 新增 3 例：等待旧任务收尾时再次取消会
  撤销排队重试（旧实现会在取消后偷偷启动）；连续两次重试只发起一个下载
  （`maxActiveDownloads == 1`）；下载中删除会等旧任务收尾再删（`removeCalls` 在
  cleanup 完成前保持 0）。
- 真实网络探针（Windows 本机 Dart `HttpClient`，非 Android 真机）：hf-mirror
  `tokens.txt` 307 → 200（1 次重定向，约 1.8 s），huggingface.co 直接 200（约 1.5 s），
  两者 TLS 校验通过；仅证明下载源与 Dart TLS 可用，不替代 Android 真机/CI 验证。
- 口语评分/UI：`test/audio/oral_scorer_test.dart` 14 例；`oral_auto_score_test.dart`
  4 例（含「完成查看示范后保留识别文字、回放与评分」与「识别失败不拿部分文字冒充终稿」）；
  `oral_result_card_test.dart` 3 例；`practice_pages_test.dart`
  新增讲解练习接入同类评分与无模型降级 2 例；`follow_read_clip_asr_test.dart`
  新增「播示范后保留识别与回放」「ASR 命中目标 + 声学差异大仍 ≥80」「等终稿再评分」
  「无模型/识别关闭降级」等 4 例；`follow_result_card_test.dart` 4 例；
  `score_result_card_test.dart` 5 例。
- 跟读评分重建（`test/audio/follow_scorer_test.dart` 9 例，先红后绿）：正确识别目标句 +
  原始 MFCC 距离很大仍 ≥80；念错内容即使声学满分也不高分；同音字不算错、漏字/冗余计数；
  无 ASR（null/空/仅填充词）内容未测、综合封顶 60；同一录音不同参考 `durationMs` 同分；
  长停顿拉低流利；旧参数化兼容；短/坏 WAV 报错；全程无声 0 分并提示。

### 6.7 0.8.2 评分重构增量验证（2026-12-18）

> 以下为评分重构完成后的最终自动化验证；完整命令与结果由本次重构执行记录给出。

- `test/audio/follow_scorer_test.dart`：11 例，全部通过。覆盖两维权重 70/30 与精确
  取整、不同音高/音色同分、念错不能高分、同音/近音/漏/错/多、无 ASR 或仅语气词
  不出分（所有分为 null、事实保留、不写伪 0）、静音不出分、长停顿/正常换气、
  语速过快/过慢、前后静音只记事实、空目标、过短/坏 WAV。
- `test/audio/oral_scorer_test.dart`：12 例，全部通过。覆盖 45/25/30 与无要点
  65/35、同音/近音/错词、漏词/冗余、要点连续覆盖与缺失关键词、数字读法等价、
  `targetSec` 无关、短而完整不低分、无 ASR/语气词/静音不出分且 `outOf` 抛错、
  长停顿、语速过快/过慢、空参考不出分、过短/坏 WAV。
- `test/features/follow_read/follow_result_card_test.dart`、`test/features/oral/oral_result_card_test.dart`：
  各 7 例、共 14 例，全部通过。覆盖新维度/权重/证据、旧声学文案与键不存在、加权失分决定
  「先练这里」、建议与原因对应、三档可信度、无 ASR/静音未出分卡（无数字主分、
  无可信度、有录音事实、下载/开启识别指引）、三语界面。
- `test/core/scoring_strings_test.dart`：2 例通过，校验全部评分/未出分三语文案键、
  占位符一致，以及旧声学键移除。
- 页面与接入：`follow_read_clip_asr_test.dart`（7 例）、`oral_auto_score_test.dart`
  （4 例）、`practice_pages_test.dart`（6 例）全部通过；无模型/识别关闭/识别失败
  均不出分、不写最高分/不自动标已练，已出分才保存并折算自评。结果见 0.8.2 交付说明。
- 本轮集成后全量验证：`flutter analyze --no-fatal-infos` → **No issues found**；
  `flutter test --no-pub`（全仓，含并行完成的其他 0.8.2 改动）→ **340 例全部通过、0 失败**。

## 7. 已知限制与剩余依赖

1. **平台未实测**：Flutter Windows exe、Android APK、iOS/macOS/Linux 上的实际加载与
   识别没有在本机跑通（无 Android SDK / VS）。对应原生库由 `sherpa_onnx` 联邦插件
   提供并由 CI 打包；需要 CI 产物或真机冒烟确认，尤其是 Windows 随包 DLL 版本与
   Android 16 KB page / ABI 兼容性。
2. **Web 模型不持久化**：刷新页面后需重新下载 / 载入；SenseVoice 约 240 MB，在低内存
   手机浏览器上可能吃紧（本机桌面 Chrome 实测可用，JS 堆约 637 MB）。建议后续用
   Cache Storage / IndexedDB 缓存校验后的模型，或在移动 Web 默认只推荐 Paraformer。
3. **hf-mirror CORS 不稳定**：见 4.2。官方源在本机 Chrome 可达是本次下载成功的
   关键；若目标网络两者都不通，用户会看到「模型下载失败」并保留录音回放自评。
   可配置 `LUYU_ASR_MIRROR` 自建镜像，或后续增加更多经校验的镜像。
4. **没有原生流式部分结果**：说话过程中不逐字上屏；仅长录音（>14 s）转写期间逐窗
   部分回填，短句只有一次终稿。要实时逐字需换 streaming 模型并补 Web 端在线
   recognizer 绑定（官方 Dart Web 绑定目前是 stub）。
5. **主线程解码**：原生 `OfflineRecognizer.createAsync` 在短生命周期 isolate 里建
   识别器，但 `decode` 仍同步跑在主 isolate；Web 全部在主线程。实测短句加载/解码
   为百毫秒到秒级，长录音按窗让出事件循环；极高并发或超长录音场景需进一步做
   worker/isolate 化。Web 上无法中途打断一次已开始的同步 `decode`，取消只在窗外
   与结果交付前生效。
6. **准确率未做 WER 评测**：只在仓库标准测试音与一条假麦克风录音上验证了「能正确
   出字」；马来西亚口音普通话、嘈杂现场、马来语混说、专业术语的 WER、幻觉率均未
   测量。SenseVoice 固定 `zh` + ITN，不支持马来语。0.8.2 起识别文字是口语 / 讲解 /
   跟读参考分的基础：内容对齐与要点覆盖都来自拼音匹配，因此 ASR 误差会直接影响
   结果；评分器只容忍同音 / 近音误差，并在结果卡标出漏词、错词、冗余、可信度与
   具体证据，不宣称等同考试。没有可用文字时不出分，不再用任何「纯声学估算」顶替。
7. **没有用真人麦克风**：E2E 用的是 Chrome 假音频输入；权限弹窗、蓝牙耳机、设备
   切换与真机音频焦点需真机确认（录音链路沿用 0.5.x 的既有实现）。
8. **模型许可与再分发**：模型从公开仓库按需下载，未打包进仓库或安装包；若要改为
   内置或自建镜像分发，请先核对上游模型与导出仓库的许可条款并保留署名。

## 8. 维护备忘

- 强制重新构建 Web：`flutter build web --release --no-wasm-dry-run`（默认 dry-run 只
  打印第三方 JS interop 兼容性警告，不应当导致失败；CI 的 `flutter build web --release`
  若因 dart2js 出错需看具体错误）。
- 只跑 ASR 测试：
  `flutter test test/audio/ test/features/practice/practice_recorder_offline_test.dart
  test/features/follow_read/follow_read_clip_asr_test.dart
  test/features/follow_read/follow_read_bar_test.dart`
- 换镜像：`flutter build web --release --dart-define=LUYU_ASR_MIRROR=https://…`
  （镜像目录结构需为 `<host>/<namespace>/<repo>/resolve/<revision>/<file>`）。
- 新增模型：在 `asr_models.dart` 的 `asrModelCatalog` 增加带字节数与 SHA-256 的
  `AsrModelSpec`；界面文案键按家族在 `asr_model_panel.dart` 的映射里补上，并更新
  `strings.dart`。如引入新的模型家族，还需扩展 `SherpaAsrEngine.buildSherpaConfig`。
