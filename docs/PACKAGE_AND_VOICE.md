# 安装包构成与语音模型说明（v0.9.3）

这份说明回答两个产品问题：为什么 Android 安装包比 Windows 大很多，以及 App 里的「模型」和「示范音」到底是什么关系。

> 数据口径：包体明细来自对 **v0.9.2 已发布官方附件** 的逐 ZIP 条目统计（`luyu-android.apk` 235,076,615 字节；`luyu-windows.zip` 60,144,520 字节；`luyu-windows-setup.exe` 43,861,385 字节）。v0.9.3 增加了课程、配图和配音，附件会相应增长；声明的模型策略与运行时结构没有改变。

## 1. 先给结论

1. **没有 TTS/语音生成模型，也没有识别模型或大语言模型权重随包内置。** Android 和 Windows 都只带「推理运行时」（`.so` / `.dll`）；ASR（Paraformer / SenseVoice）与阿游 LLM（MNN / Qwen）权重全部是按需下载。APK/ZIP 内没有任何 `.onnx`、`.gguf` 或其它模型权重文件。
2. **Android 更大，不是多了模型，主要是多了 ABI**：APK 同时带 `arm64-v8a`、`armeabi-v7a`、`x86_64` 三套 Flutter 引擎、Dart AOT 代码与 sherpa-onnx/onnxruntime；Windows 只有一套 x86_64。Android 另有 arm64 的 llama.cpp 运行时；Windows 是 x64 的 18 个 llama/ggml DLL。
3. **最大单项是 `libflutter.so`**：Android 三个 ABI 合计压缩后 127.80 MB（占 APK 54.4%），而 Windows 的 `flutter_windows.dll` 压缩后只有 8.89 MB。强烈怀疑 `android/app/build.gradle.kts` 里的 `keepDebugSymbols += "**/*.so"` 让 Flutter / Dart / ASR 等所有原生库都绕过了 strip；这是后续精简的第一优先项。该判断来自包内异常大的未压缩体积与 Gradle 配置，尚未用「只保留 AI 库不 strip」的构建实测。
4. **「识别模型未下载 / 使用中」是标签文案 bug，不是预下载或隐藏捆绑。** 旧界面把「已选作偏好」显示成「当前使用」。v0.9.3 改为未下载时显示「已选 · 待下载」，只有已下载且选中时才显示「当前使用」。

## 2. Android APK 组成（v0.9.2，235.08 MB）

| 组成 | APK 内压缩后 | 解压后 | 占 APK | 说明 |
| --- | ---: | ---: | ---: | --- |
| Flutter 引擎 `libflutter.so` × 3 ABI | 127.80 MB | 489.42 MB | 54.4% | arm64-v8a 169.82 MB、x86_64 167.05 MB、armeabi-v7a 152.55 MB（未压缩） |
| sherpa-onnx / onnxruntime × 3 ABI | 34.00 MB | 86.46 MB | 14.5% | 识别「运行时」，不含识别模型权重 |
| llama.cpp / GGML 运行时（仅 arm64） | 26.98 MB | 104.55 MB | 11.5% | `libllama.so` 47.86 MB + 7 个 CPU 后端 + ggml-base/ggml，共 10 个 `.so` |
| Dart AOT `libapp.so` × 3 ABI | 15.88 MB | 46.44 MB | 6.8% | 同一份 Dart 代码按 ABI 各打一份 |
| 随包配音 MP3（791 条） | 14.87 MB | 14.87 MB | 6.3% | MP3 已压缩，ZIP 很难再压小 |
| 字体（18 个文件） | 9.89 MB | 17.33 MB | 4.2% | Noto / Inter / Merriweather / Andika 等离线字体 |
| 图片（22 张） | 4.20 MB | 4.20 MB | 1.8% | 讲解 10 + 情景 12 |
| 其它 Flutter 资产（图标字体等） | 0.14 MB | 0.24 MB | 0.1% | MaterialIcons 等 |
| 课程 JSON | 0.08 MB | 0.41 MB | 0.0% | 文本内容 |
| dex、资源表、签名、原生插件等 | 1.02 MB | 2.69 MB | 0.4% | 其余小项 |
| **合计** | **234.87 MB** | — | **100%** | ZIP 目录/签名等额外开销后文件为 235.08 MB |

安装到 Android 后会按 `useLegacyPackaging = true` 解压 `.so`，所以「已安装占用」会明显大于 APK 体积（仅三个 Flutter 引擎解压后就有约 489 MB）。

### 2.1 为什么 `libflutter.so` 会这么大

`android/app/build.gradle.kts` 为防止 AGP/NDK 改写已钉死 SHA-256 的 AI 运行时库，写了：

```kotlin
packaging {
    jniLibs {
        useLegacyPackaging = true
        keepDebugSymbols += "**/*.so"
    }
}
```

这个通配符会让**所有** `.so` 都不被 strip，而不只是 `libllama.so` / `libggml*.so`。正常的 Flutter release 引擎每个 ABI 远小于此；当前单 ABI 的 `libflutter.so` 解压后约 150–170 MB，极可能是未剥离的符号表造成的。后续优化方向：

1. 把 `keepDebugSymbols` 收窄到 AI 运行时（如 `libllama.so`、`libggml.so`、`libggml-base.so`、`libggml-cpu-android_*.so`），允许 Flutter 引擎、Dart AOT、onnxruntime、sherpa 在打包时正常 strip；改后需重跑 `verify_android_ai_runtime.py` 与真机模型加载。
2. 若可以放弃 32 位旧机与 x86_64 模拟器，改为 arm64-only 或 Android App Bundle 按 ABI 拆分；仅去掉另外两个 ABI 的 Flutter/Dart/ASR 运行时就会是最大的减法。
3. 评估把 llama.cpp 的 7 个 CPU 变体按设备筛选或拆成可选包；它们是 arm64 运行时 104.55 MB 解压体积的几乎一半。但 `ggml` 目前启动时会扫描并加载最佳后端，拆分前必须实测。

以上是优化候选，不在 0.9.3 中擅自更改——它们会触碰已验证的运行时完整性和安装签名策略。

## 3. Windows ZIP 组成（v0.9.2，60.14 MB）

| 组成 | ZIP 内压缩后 | 解压后 | 占 ZIP | 说明 |
| --- | ---: | ---: | ---: | --- |
| 随包配音 MP3（791 条） | 11.96 MB | 14.87 MB | 20.0% | 与 Android 同一套内容 |
| llama.cpp / GGML / OpenMP DLL（18 个） | 10.70 MB | 28.36 MB | 17.9% | x64 单一架构；含按 CPU 分发的多个 `ggml-cpu-*.dll` |
| 字体（18 个文件） | 9.90 MB | 17.33 MB | 16.5% | 与 Android 相同 |
| Flutter Windows 引擎 `flutter_windows.dll` | 8.89 MB | 21.33 MB | 14.8% | 仅 x64，一份 |
| sherpa-onnx / onnxruntime DLL | 8.78 MB | 23.66 MB | 14.7% | 仅 x64，一份；运行时，不含识别权重 |
| Dart AOT `data/app.so` | 4.44 MB | 12.93 MB | 7.4% | 仅 x64，一份 |
| 图片（22 张） | 4.19 MB | 4.20 MB | 7.0% | 与 Android 相同 |
| 其它 data / 插件 DLL / 课程 / exe | 1.15 MB | 2.6 MB | 1.9% | `icudtl.dat`、许可证、录音/播放等插件 |
| **合计** | **59.94 MB** | — | **100%** | ZIP 元数据后文件为 60.14 MB |

`luyu-windows-setup.exe` 是 Inno Setup 的 LZMA 再压缩单文件安装器（43.86 MB），所以安装器比免安装 ZIP 更小是正常现象，并不代表缺少内容。

## 4. 语音、识别模型、对话模型分别是什么

| 名称 | 在 App 里做什么 | 是否随包 | 体积与来源 |
| --- | --- | --- | --- |
| 示范音 / 配音 MP3 | **播放**中文示范（讲解、对话、听辨、跟读） | 是 | v0.9.2：791 条、14.87 MB；v0.9.3：1239 条、26.8 MB；构建时由 Edge/Azure TTS 生成，不是运行时生成 |
| 系统 TTS（`flutter_tts`） | 没有随包 MP3 时的朗读兜底（例如新输入句子、个别无录音内容） | 否，使用操作系统语音 | Windows 中文语音取决于系统是否安装；Android 取决于系统引擎；质量与音色不可控 |
| ASR 识别模型（Paraformer-small / SenseVoice） | **听用户**：录音结束后把 WAV 转成文字，用于回显与评分参考 | 否，按需下载 | 约 82 MB / 240 MB；下载源 `hf-mirror.com` → `huggingface.co`，支持 `LUYU_ASR_MIRROR` 自建镜像 |
| 阿游 LLM 权重（MNN-Pocket 0.3B / Qwen2.5 0.5B） | 文本对话、改写与提示；精确进度问题仍走规则 | 否，按需下载 | 约 192 MB / 491 MB；规则兜底无需模型也可用 |
| 原生推理运行时 | CPU 上运行上述模型 | 是（`.so` / `.dll`） | 就是第 2、3 节里的 llama / ggml / onnxruntime / sherpa；不是模型权重 |

### 4.1 为什么不做「播放时实时生成」

当前实现是**预生成精品示范音**，不是设备实时 TTS。取舍如下：

- **实时神经网络 TTS 在技术上可行，但要在包里再带一个语音生成模型和运行时**。一个可用的多语种神经 TTS 常见是几十到几百 MB 每音色，Android 还要承担模型下载、存储、内存、CPU 推理发热与首句延迟；低端机可能每句等 1–3 秒或更久。目前项目没有接入 TTS 模型，也不建议为了固定教材句在设备上实时合成。
- **预生成的优势**：发音一致、可人工审听/替换、可逐句重录、播放即时、离线稳定，便于做暂停/回放/跟读对齐；多 448 条 MP3 也只增加约 12 MB，比一个 TTS 模型小得多。
- **实时生成的问题不只在体积**：同句每次音色/停顿可能不同，影响跟读与评分；多音字、地名、马来西亚华语口音需要逐句校对；TTS 模型许可证、系统语音差异、低端机延迟与兼容性都要另测。
- **阿游的语音**目前也是预生成/系统 TTS，不是由 LLM 生成声音。若未来需要「任意句子开口」，合理的中间方案是：固定教材继续用审听过的 MP3；自由输入/阿游回复用云端 TTS（需联网与费用）或可选下载的端侧 TTS 小模型，并与现有 ASR / LLM 模型分开管理。
- **实时识别（边说边出字）**：当前 Paraformer / SenseVoice 是整句非流式模型，要等录音结束才转写，所以没有边说边出字；这不影响演示音播放和录音回放。若要实时字幕，需要额外接入流式 ASR 模型（体积和耗电另计）。

### 4.2 模型下载源与网络

- ASR 模型下载源固定为 `hf-mirror.com` 优先、`huggingface.co` 兜底，并支持编译期 `LUYU_ASR_MIRROR`；它不是「所有网络环境都保证可下载」，公司网络/地区限制下可能失败，失败时 App 会明确提示、保留录音回放与自评，不给假分。
- 阿游 LLM 同样走 `hf-mirror.com` → `huggingface.co`（可配 `LUYU_AI_MIRROR`）。两者都没有在安装包内预置权重，也没有在首次启动时偷偷下载。
- 模型在 `%APPDATA%\Luyu\Luyu\asr_models\<模型id>`（Windows）或应用私有目录（Android）中，与安装目录分离；覆盖升级不丢，卸载是否保留由系统决定。

## 5. v0.9.3 对包体的实际影响

- 内容：表达 132→264、讲解句 129→258、对话回合 60→120、口语题 63→126；学院关卡 13 个不变，但每关从 6/5 步扩到 8/7 步，练习步数 73→99。
- 音频：791→**1239** 条 MP3，目录体积 14.87→**26.8 MB**（新增 448 条全部生成并登记，含学院 26 条加练听辨/开口示范）。
- 图片：22→**72** 张（讲解 48 + 情景 24），目录体积约 4.2→**13.59 MB**；全部来自 Wikimedia Commons 并逐张记录许可。
- 因此 v0.9.3 的 Android/Windows 包体会比上面的 v0.9.2 明细各增加约 20 MB 的音频与图片（以及少量 JSON），**不是因为新增了模型**。最终附件字节数见 GitHub Release v0.9.3。

