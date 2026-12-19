# 端侧 AI 伴学（0.8.3 基线，0.8.4 选型，0.8.5 修正，0.8.5.1 互动引擎）——调研、实现与验证边界

更新：2026-12-19。§2–§9 记录 0.8.3 的模型 / 引擎调查、推理、按需下载与校验、加载状态、超时 / 取消、上下文提示词、规则兜底与适配器验证基线（当时不包含模型选择器 UI）。0.8.4 的 UI 接线、选择持久化与互动玩法增补见下一节；该版把活动指令当作学员消息发送的做法已在 0.8.5 修正。

## 0. 0.8.4 增补（2026-12-19）

- **设置模型选择器**：`AyouModelSettingsPanel` 已接入「设置 → 阿游的 AI 模型」，列出目录中的 MNN-Pocket 0.3B（191.9 MB，默认、推荐）与 Qwen2.5 0.5B（约 491 MB）。面板通过 `AyouAiService` 的 `modelChoices`、`selectedModelChoice`、`isModelInstalled(modelId)`、`switchModel(modelId)` 与既有 `downloadModel()` 工作；规则 / 测试 Fake 默认不提供可选模型。
- **按需下载与切换**：首次使用某个模型才联网下载；切换到一个已安装模型由引擎直接加载，未安装则先切换选择、再由用户触发的下载流程获取，不会后台偷下。面板展示已下载 / 当前选择 / 当前使用 / 加载失败、进度、禁用态与失败提示；不支持的平台 / ABI 继续诚实回退规则。
- **选择持久化**：正式应用以 `PrefsJsonStore('luyu.ai_model.v1')` 保存 `{version:1, modelId}`；`AyouOnDeviceAiService.initialize()` 会先恢复上次选择再检查 / 加载模型，`switchModel()` 成功后写入。选择损坏、未知或读取失败时回退默认 MNN，不影响启动；不会因为恢复了选择就自动下载。该事项未改变模型权重、哈希、下载源或 llama.cpp 运行时。
- **四种互动玩法**：聊天面板新增「考考我 / 情景陪练 / 换个说法 / 给我打气」三语入口（`ayouQuickPlays`）。界面展示短标签，控制器把 `AyouQuickPlay.prompt` 展开指令作为 `AyouAiRequest.message` 发给模型，并在后续历史的用户消息里同样展开，避免 0.3B / 0.5B 忘记「一次一问 / 不要替我回答」。规则模式对应提供可立即使用的开头，并明确说明不能逐轮点评或连续扮演；`fromModel` 与模型 / 规则标签仍按真实来源显示。**（0.8.5 已修正：实测这种展开方式会让小模型复述长指令；现在用户消息 / 历史只保留短标签，活动指令放 system。）**
- **验证边界**：0.8.4 新增的是目录选择、下载 / 切换状态、偏好恢复和互动提示词，并未重新训练模型或新增第三个权重。小模型的多轮点评、角色持续性与改写质量只做了提示词 / 路由 / Fake 模型测试，未做系统人工评分；无模型时规则模式不提供连续评分。两种模型实际生成质量与本机验收边界仍以 §8、§9 及 README 为准，Android 真机 / Windows 安装版产物由发布 CI 构建并需实际设备冒烟。

## 0.1 0.8.5 修正（2026-12-19）：互动玩法不再把长指令当用户原话

- **现象与根因**：0.8.4 的「考考我」在默认 MNN-Pocket 0.3B 上出现复述要求（“请和我玩‘考考我’：结合我当前页面或推荐关卡……”）、自称“我猜你想要什么？”、出与页面无关的小猫题，或先输出“我理解您的需求 / 根据当前信息，我无法提供……”再自问自答；「情景陪练」还会把角色说反（“我扮演酒店前台实习生，想和你聊点日常”）。根因有两层：① 0.8.4 把整段活动指令当成了学员的 `user` 消息，并在历史里再次展开，小模型最直接的行为就是续写 / 复述这段长文本；② 0.3B / 0.5B 的指令跟随、角色保持与元认知能力本来就弱，单靠提示词不能保证稳定的出题 / 陪练质量，且 96 token 输出上限会把较长的元说明截断。
- **提示词结构修正**：`AyouAiRequest` 新增可选 `quickPlayId`；`AyouAssistantController` 用 `_activeQuickPlayId` 记住当前活动，用户消息、聊天历史和最终展示始终是“考考我 / 情景陪练”这类短标签（以及学员后续回答）。`AyouOnDeviceAiService` 通过 `ayouQuickPlayById` 取本地化指令，经 `AyouPromptRequest.activityInstruction` 交给 `AyouPromptBuilder`；构建器在 `system` 消息中追加 `_activityBlock`（要求直接进入任务、**不要复述或引用**、学员转向别的问题就先正常回答），不再把长指令写成 user 消息。仅为容纳该 system 块与快照，`maxPromptSystemRunes` 从 1400 调到 1800。
- **互动输出质量兜底**：新增 `ayouQuickPlayReplyUsable`（仅用于互动玩法，不影响开放问答）。它拒绝含“请和我玩 / 当前互动任务 / 我无法提供 / 根据当前信息 / Active practice task”等要求或元说明的文本、含 `**` 或代码块的草稿、过长开场、没有问号或超过两个问号的所谓题目，以及“我扮演 / 我是一名 / I am playing…”等把角色说反的陪练回复。未通过时 `AyouOnDeviceAiService` 不展示模型草稿，而是返回 `fromModel=false`、`lastFallbackReason='quick_play_output_rejected'` 的规则回复，并在前面明确说明“本机小模型这次的互动回复不够合格，先用规则提示给出干净的开头”；规则开头不再写“下载本机模型后才能练”，避免模型已就绪却误导。控制器收到规则回复或错误时释放活动状态，下一次普通提问不会被旧活动挟持。
- **真实 MNN-Pocket 0.3B 验收**：本机使用既有缓存（`build/ai-probe/live_app_store`、真实 worker isolate 与官方 `llama.dll`）运行 `LUYU_AI_LIVE=1 flutter test --no-pub test/ai/ayou_live_native_test.dart`。修复前现场输出：“我理解您的需求，但需要说明：根据当前信息，我无法提供符合要求的中文题目的完整内容…”（题目以 `**…**` 结尾）与“我扮演酒店前台实习生，想和你聊点日常…”；加入结构与校验后的最近一次运行为：`考考我` 与 `情景陪练` 均 `fromModel=false, reason=quick_play_output_rejected`，返回干净规则开头（“考考你：怎样向客人推荐附近的餐厅？ / 好，我来当游客。假设你正在「餐厅预订」值班……”），同次 live 的普通开放问答仍 `fromModel=true`；整体 1 个 live 用例通过（8 s）。**Qwen2.5 0.5B 本轮未重新下载 / live 复测**，其模型切换与合格输出路径由单元 / Fake 后端测试覆盖。
- **影响与剩余限制**：没有改模型权重、模型目录、下载源、量化、上下文窗口或 llama.cpp 运行时；0.8.5 主要把“看起来像模型回答但其实是复述 / 元说明 / 角色错位”的草稿拦住并诚实地回退。默认 0.3B 与可选 0.5B 仍只是轻量辅助模型，普通开放问答也会不够精准、语言混用或忘记前文；若后续要稳定的多轮角色扮演、自然点评或高质量讲解，建议评估更大参数模型 / 云端服务或按活动使用人工编写的脚本与题库，并对目标语言做盲测，不能只靠继续加提示词。此次 `flutter analyze --no-fatal-infos` 无问题，全量 `flutter test --no-pub` **463 passed / 1 skipped / 0 failed**，并完成 `flutter build web --release`；真机与安装版的最终冒烟仍以 CI 产物和设备验收为准。

## 0.2 0.8.5.1 互动按钮重做（2026-12-19）

- **为什么还要重做**：0.8.5 的校验能挡住坏草稿，但默认 MNN-Pocket 0.3B 仍几乎无法稳定完成多轮出题、判分、保持角色和按格式改写；用户点按钮只得到“本机小模型这次的互动回复不够合格，先用规则提示给出干净的开头”，既没有真正练习，也破坏体验。live 再测显示 `换个说法` 输出“我可能会用到‘餐厅预订’这个岗位的中文表达……”（没有改写句子）、`给我打气` 输出“谢谢你的鼓励，我正在努力进步……”（把角色说反）；因此这些 0.3B 草稿都被质量校验拒绝。
- **考考我 / 情景陪练：本地互动引擎**（`lib/features/assistant/ayou_quick_play_engine.dart`）：`AyouQuickPlaySession` 管理多轮状态，由控制器直接运行，不再先请求模型。考考我：三语共用的 6 道文旅岗位题 × 3 个中文选项（A/B/C 字母或关键词判定，每轮 4 题、轮转开局、逐题解释、分数总结）。情景陪练：酒店入住与餐厅推荐 / 结账两个场景各 3 回合，按每回合关键词组判定并给鼓励或参考说法，再推进下一句；完成后总结。两条路径的本地消息 `isPractice=true`、`fromModel=false`，`AyouChatMessage` 持久化该字段，界面来源徽标显示「互动练习 / Practice activity / Latihan interaktif」，不与规则提示或模型回答混淆。
- **换个说法 / 给我打气：模型优先，但不再把失败变成用户文案**：控制器仅在 `_ai.status.state == ready` 时带短标签和 `quickPlayId` 请求；服务层质量校验加强（换说法必须包含礼貌表达，打气必须对学员说话、排除“谢谢你的鼓励 / 我正在努力”等学员口吻）。模型就绪但输出不合格、服务降级、调用抛错或模型未就绪时，控制器直接用内置 `ayouRuleReply` 的换说法范例 / 真实学习进度鼓励替代，标记为「互动练习」，不显示“小模型不合格”前缀，也不保留旧活动。合格模型输出仍原样透传并标「本机模型」。单轮按钮后清除 `_lastFailedQuickPlayId`，重试不会误带旧活动。
- **live 证据与边界**：真实缓存 MNN 0.3B 的 live 用例仍通过，`LIVE_REPLY`（普通开放问答）`fromModel=true`；四个互动短标签直接经服务层调用时均出现不合格草稿并被拒绝（`quick_play_output_rejected`），证明服务层校验仍有效。应用内真正呈现的是本地互动引擎的干净多轮回复，不会显示服务的规则失败文案；Qwen 0.5B 本轮未重新 live 复测，其合格输出路径仍由单元 / Fake 后端测试覆盖。未改权重、下载源或推理运行时；0.3B / 0.5B 的能力限制仍在，稳定互动不能只靠提示词。

## 1. 结论（TL;DR）

- **选定方案**：`llama.cpp b13465` 官方 CPU 运行时（MIT） + 自写纯 Dart FFI 绑定（`lib/ai/llama_cpp_ffi.dart`） + 独立 worker isolate（`lib/ai/llama_cpp_backend.dart`）。Windows x64 使用随包 `llama.dll`/`ggml*.dll`；**Android arm64-v8a 使用随包 `libllama.so`/`libggml*.so` + 7 个 `libggml-cpu-android_*.so`（已接入 fetch/CI/APK 校验）**。没有引入 `llamadart` 或其他第三方 LLM Dart 包。
- **默认模型**：官方 `taobao-mnn/MNN-Pocket-0.3B-GGUF` 的 `MNN-Pocket-0.3B-Instruct-Q4_1.gguf`，Apache-2.0，191,896,672 B（约 192 MB），QAT 4-bit，中英双语，ChatML 模板内嵌于 GGUF。可选 `Qwen/Qwen2.5-0.5B-Instruct-GGUF` 的 `q4_k_m`（491,400,032 B，Apache-2.0）。**模型权重不随包分发**，首次点下载才联网，落盘后校验长度 + SHA-256，之后推理全程离线、无云端 API。
- **本机已真实跑通**（Windows x64，CPU 6 线程，非 App 内）：官方 DLL 加载 → 真实模型文件 → worker isolate → 生成中文 → `IoAyouModelStore` 从 hf-mirror 真实下载并校验 → `AyouOnDeviceAiService` 返回 `fromModel: true`。测试见 §8。
- **Android 交付状态**：官方 `llama-b13465-bin-android-arm64.tar.gz` 已校验；10 个 `arm64-v8a` 库全部为 ELF64 AArch64/ET_DYN、16KB `PT_LOAD` 对齐、依赖仅限系统库与同目录库，`ggml` 所需 35 个 FFI 符号齐全；`tools/fetch_ai_android_runtime.py`、`tools/verify_android_ai_runtime.py`、CI `build-android` 与许可证 assets 已接入。**尚未真机/真实 APK 构建验证**（本机无 Android SDK；CI 结果本轮未观察到）。其它 Android ABI 在下载模型前主动拒绝并回退规则，不再“先下 192MB 再失败”。详见 §5.1、§9。
- **未实测 / 不得宣称**：Flutter Windows Release 的 App 内加载与聊天（本机没有 Visual Studio C++ 工具链，未构建真实 Release）、Android 真机及真实 APK 产物（仅本地静态/脚本级校验，CI 待跑）、Web 端推理、GPU 加速。详见 §9。
- **诚实标记**：`fromModel == true` 当且仅当本地模型真的生成了通过清洗的非空文本；其余全部是 `ayouRuleReply` 的规则回复，`fromModel == false`，并带 `lastFallbackReason`。
- **重要质量发现与对策**：两个小模型在“精确进度/错题”问题上会出现事实性错误（Qwen 0.5B 把“已完成 1/3”说成“还剩 1/3”，并把 2 道到期错题说成“不需要复习”；MNN 0.3B 对“推选/推荐”的解释也会出错）。因此适配器把**明确的今日任务/错题复习/下一步规划问句**固定路由到已有规则回答（`snapshot_rule_route`，不调用模型）；开放问答、话术示例、教学提示才走模型，且模型仍会拿到完整学习快照。模型输出是**辅助提示，不是教材事实或评分依据**。

## 2. Flutter/Dart 端侧推理路径调研

核查时间 2026-12-19，版本取自 pub.dev API/页面；平台支持以各包文档为准，本机仅实测了自研 FFI 路径（Windows 真实推理；Android 静态/打包脚本级）。

| 方案 | 版本/许可 | Windows | Android | Web | 结论 |
|---|---|---|---|---|---|
| **自写 llama.cpp FFI（本项目采用）** | llama.cpp `b13465`，MIT；`ffi` 2.2.0 | ✅ 本机 DLL/独立 worker 探针实测 | **arm64-v8a 运行时已集成**：10 个 ELF64 AArch64/16KB 对齐 `.so` + 显式 CPU 后端加载 + CI APK 校验；**未真机实测**；其它 ABI 下载前拒绝并回退规则 | ❌ 无 WASM 路径，Web stub 走规则 | 依赖最少、ABI/取消/校验完全可控；Windows 与 Android arm64 共用同一 Dart/模型清单；Android 真机与 APK 体积待验收 |
| [`llamadart`](https://pub.dev/packages/llamadart) | 0.31.0，MIT；Dart ≥3.10.7 / Flutter ≥3.38.6 | 文档支持 CPU/Vulkan/CUDA；**本机尝试崩溃** | 文档支持 | 实验性 WebGPU/WASM | 功能最全，但本机用官方示例加载 MNN 与 Qwen 均在模型加载阶段原生崩溃（Windows `0xC0000409`，日志停在 `Loading model`），0.31.0 还较新，故不采用。不代表该包在所有机器不可用 |
| [`llama_cpp_dart`](https://pub.dev/packages/llama_cpp_dart) | 0.2.2（稳定版，约 11 个月前），MIT；另有 0.9.0-dev | 文档列出 | 文档列出 | 未列出 | 需自行编译/分发 llama.cpp 动态库；稳定绑定较旧，API 跟不上 2026 年模型/运行时变化，放弃 |
| [`flutter_edge_ai`](https://pub.dev/packages/flutter_edge_ai)（原 `flutter_gemma`） | 2.9.3，MIT；core 2.9.x 需 Flutter 3.47/Dart 3.13 | 文档支持 | 文档支持 | 文档支持 | 生态完整（LiteRT-LM/MediaPipe/ONNX/llama.cpp 可插拔）；但依赖较重，其 llama.cpp 引擎底层也是 llamadart，本机未评估；留作后续多引擎选项 |
| [`mnnllm`](https://pub.dev/packages/mnnllm) | 0.0.2（约 19 个月前），Apache-2.0，未验证发布者 | ❌ | README：Android SDK 26+；iOS 未支持 | ❌ | 仅移动端、陈旧，无法覆盖 Windows |
| [`mnn_engine`](https://pub.dev/packages/mnn_engine) | 0.2.2，Apache-2.0，社区插件（非官方） | ❌ | 仅 Android arm64-v8a / API 28+ | ❌ | 内置 MNN 3.6.2，可跑完整 MNN 模型目录并暴露本地 OpenAI 兼容 HTTP；适合作为未来 Android-only MNN 路线，但不解决 Windows 统一栈 |

补充：

- **MNN 官方格式**：`taobao-mnn/MNN-Pocket-0.3B-MNN` 是 INT4 W4A16 QAT 的 MNN 构建（约 173 MB），比 GGUF Q4_1 的 192 MB 略小；但 Windows/Android/Web 统一的 Flutter/Dart MNN LLM 封装缺失（`mnnllm`/`mnn_engine` 均仅 Android）。选择官方 GGUF 导出 + llama.cpp 后，Windows 与 Android 可共用同一模型文件和同一份 Dart 代码。
- **Web 路径**：生态上存在可行路线（`flutter_edge_ai` 的 llama.cpp/ONNX 引擎、`llamadart` 实验性 WebGPU/WASM；MNN 本身也有 Web 构建），但本项目**没有接入任何 Web 推理**。`ayou_local_ai_factory_stub.dart` 在 Web 上返回不可用 store/backend，`AyouOnDeviceAiService` 自动诚实回退到规则，不会把规则说成模型。若要做 Web，建议单独评估 `flutter_edge_ai`，并处理模型下载/缓存/内存与 COOP/COEP 条件。
- 当前工程 Flutter 3.50.1 / Dart 3.14.0（CI 同样固定 Flutter 3.50.1），上述多数包版本约束可满足；这不是选型瓶颈。本机尝试 `llamadart` 的探针保留在未入库的 `build/ai-probe/llamadart_probe/`，只作失败证据，未加入依赖。

## 3. 候选模型

| 模型/文件 | 体积（字节） | 许可 | 下载源（已验证可达性） | 结构/上下文 | 本机 |
|---|---|---|---|---|---|
| **MNN-Pocket-0.3B-Instruct Q4_1**（默认） | 191,896,672（约 192 MB / 183 MiB） | Apache-2.0 | [HF 卡](https://huggingface.co/taobao-mnn/MNN-Pocket-0.3B-GGUF)、[ModelScope](https://www.modelscope.cn/models/MNN/MNN-Pocket-0.3B-GGUF)；本机经 `hf-mirror.com` 下载成功；官方 `huggingface.co` 在本机网络环境不可用（非 gated） | 0.3B，28 层，32K 训练上下文，65,536 词表，中英双语，ChatML；Q4_1 来自 QAT 检查点，官方称 11 项基准 49.59 vs BF16 50.00 | ✅ 下载、SHA-256、加载、生成、超时/取消 |
| **Qwen2.5-0.5B-Instruct Q4_K_M**（可选） | 491,400,032（约 491 MB / 469 MiB） | Apache-2.0 | [HF 卡](https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF)；本机经 `hf-mirror.com` 下载成功 | 0.5B，24 层，32,768 上下文，29+ 语言（含中文） | ✅ 下载、SHA-256、加载、生成、上下文测试 |
| **Llama-3.2-1B-Instruct Q4_K_M**（未纳入默认清单） | 807,694,464（约 808 MB / 770 MiB） | **Llama 3.2 Community License**（非 OSI 开源：含可接受使用、命名/归属、7 亿 MAU 等条款；基础模型受 gated 管理） | [bartowski GGUF 量化卡](https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF)；本机经 `hf-mirror` 完整下载并校验 SHA-256 | Llama 3.2 1B；官方支持语言为英/德/法/意/葡/印地/西/泰，不含中文；中文教学表现未系统评测 | ✅ 本机下载、SHA-256、FFI 生成实测（中文样例可读）；未纳入默认目录、未做引擎/适配器/UI 集成。不建议作为中文伴学默认模型 |

其他量化（同一仓库，官方/元数据核对）：

- MNN-Pocket：Q8_0 386,751,520 B（386.8 MB）；F16 725,654,560 B（725.7 MB）。
- Qwen2.5-0.5B：q4_0 428,730,208 B；q8_0 675,710,816 B；fp16 1,266,425,696 B。

模型清单（`lib/ai/ayou_chat_models.dart`）钉死到仓库 commit，而不是 `main`：

- MNN：`taobao-mnn/MNN-Pocket-0.3B-GGUF@791b7e92fa790a5ca5bbd7604feb1ce1d2429d14`，SHA-256 `a281c127e388b16537fd3f5d31ab32d3f87739e6dc514ac1093c80d9eac8d097`。
- Qwen：`Qwen/Qwen2.5-0.5B-Instruct-GGUF@9217f5db79a29953eb74d5343926648285ec7e67`，SHA-256 `74a4da8c9fdbcd15bd1f6d01d621410d31c6fc00986f5eb687824e7b93d7a9db`。
- Llama 3.2 1B 元数据：`bartowski/Llama-3.2-1B-Instruct-GGUF@067b946cf014b7c697f3654f621d577a3e3afd1c`，`Q4_K_M` SHA-256 `6f85a640a97cf2bf5b8e764087b1e83da0fdb51d7c9fab7d0fece9385611df83`（仅调研，不进目录、不下载到 App）。

**为什么不用 1B+ 做默认**：32 GB 内存的本机 Qwen 0.5B 进程峰值已达约 0.86 GB（带上下文 worker 进程口径）；更小模型启动、下载和内存都更可控。三款都远小于手机内存上限，但 Android 真实峰值尚未测量。

## 4. 架构与文件

```
全局阿游浮层 / Controller（agent-12 实现，未由本任务改动）
        │ AyouAiRequest(message, history, language, AyouStudySnapshot)
        ▼
AyouOnDeviceAiService（lib/features/assistant/ayou_on_device_ai_service.dart）
  ├─ 马来语未评估 → ayouRuleReply(fromModel:false, language_unsupported)
  ├─ 精确进度/计划问句 → ayouRuleReply(fromModel:false, snapshot_rule_route)
  ├─ 模型未下载/下载中/加载中/失败 → ayouRuleReply(fromModel:false, 对应原因)
  └─ 开放问答/话术/提示 → AyouLocalAiEngine.generate(AyouPromptRequest)
             │
             ├─ AyouPromptBuilder：系统角色 + 学习快照 + 最近历史 + 用户消息；上限/清洗
             ├─ AyouLocalAiEngine：状态机、参数钳制、单飞、超时、取消、输出清洗
             │        └─ LlamaCppIsolateBackend ──worker isolate── llama.cpp b13465 DLL
             │                                                  └─ GGUF（已校验的本地文件）
             └─ 任何失败/超时/取消/空输出 → ayouRuleReply(fromModel:false, 原因)
        ▼
AyouAiReply(text, fromModel, suggestions) → 既有 UI 如实显示“规则提示/本机模型”

IoAyouModelStore（下载）：
  hf-mirror.com → huggingface.co（可用 LUYU_AI_MIRROR 置顶自建镜像）
  → <app support>/ai_models/<modelId>/<file>.part（流式写盘 + 边写边算 SHA-256）
  → 长度与 SHA-256 都匹配 → 原子重命名 → ai-model-manifest.json → 引擎加载
```

| 文件 | 作用 |
|---|---|
| `lib/ai/ayou_chat_models.dart` | 模型清单（字节数、SHA-256、钉死 revision、许可、上下文/输出上限、下载 URL 顺序） |
| `lib/ai/ayou_cancel_token.dart` | 下载/推理共用的轻量取消令牌 |
| `lib/ai/ayou_model_store.dart` / `ayou_model_store_io.dart` | 模型存储端口与原生磁盘实现：流式下载、镜像回退、校验、取消/超时、清单、篡改检测 |
| `lib/ai/ayou_generation.dart` | 后端无关推理端口（请求/结果/类型化异常） |
| `lib/ai/llama_cpp_ffi.dart` | 纯 Dart 对 llama.cpp `b13465` 公开 C API 的最小 FFI 绑定；固定结构布局、ChatML 等模板由 GGUF 内嵌模板应用、CPU 推理、256-token 分块 prefill、逐步检查取消标记、逐 token 采样；Windows 显式扫描运行时目录；Android 从 `/proc/self/maps` 定位已解压的 nativeLibraryDir 并调用 `ggml_backend_load_all_from_path` |
| `lib/ai/llama_cpp_backend.dart` | 实现 `AyouGenerationBackend`：独立 worker isolate、共享 native 取消标记、加载/生成/取消/释放、Windows 运行时目录处理、Dispose 时防取消标记 use-after-free |
| `lib/ai/ayou_prompt.dart` | 提示词构建：角色约束、真实快照字段、最近历史、用户消息；长度/历史预算、注入标记清洗、空/超长拒绝 |
| `lib/ai/ayou_local_ai_engine.dart` | 模型无关引擎：初始化检查、下载→校验→加载状态机、按需下载、取消、单飞、参数强制钳制、超时、错误卸载、输出清洗；支持 `unsupportedPlatformReason` 在下载前拒绝不支持的 ABI |
| `lib/ai/ayou_local_ai_factory.dart` + `_io.dart` / `_stub.dart` | 平台工厂：原生用真实 store/backend；Android 仅 `Abi.androidArm64`、Windows 仅 `Abi.windowsX64` 放行，其余在下载前拒绝；Web stub 明确不可用并回退规则 |
| `lib/features/assistant/ayou_on_device_ai_service.dart` | **只新增此适配器文件**，实现既有 `AyouAiService` 端口；映射状态、诚实标注、进度/计划规则路由、规则兜底、马来语开关；平台不支持时 `downloadModel()` 返回 `false` |
| `tools/fetch_ai_runtime.py` | 下载并校验官方 `b13465` Windows x64 zip，只解 18 个 DLL + 2 个许可证到 `windows/ai_runtime/win-x64/`；幂等 |
| `tools/fetch_ai_android_runtime.py` + `ai_android_runtime_manifest.py` | 下载并校验官方 `b13465` Android arm64 归档，只解 10 个 `.so` 到 `android/app/src/main/jniLibs/arm64-v8a/`；逐库大小/SHA-256；支持 `build/ai_runtime_cache`；幂等；不改其它 ABI |
| `tools/verify_android_ai_runtime.py` | 纯标准库 ELF/APK 校验器：ELF64 AArch64 ET_DYN、16KB `PT_LOAD` 对齐、依赖只允许同目录/系统库；APK 模式检查 `lib/arm64-v8a`、无其它 ABI AI 库、许可证 assets、未压缩时的 ZIP 16KB 对齐 |
| `tools/ai_probe/ai_probe.dart` / `engine_probe.dart` | 独立可执行探针：前者直连 FFI，后者走完整 `AyouLocalAiEngine` + worker isolate |
| `android/app/src/main/assets/licenses/ai/` | 随 APK 打包的 `LICENSE-llama.cpp`（MIT）与 `LICENSE-LLVM-OpenMP` |
| `test/ai/**` | 56 个默认单元测试；1 个需显式开启的真实下载+推理 live 测试（含 Android nativeLibraryDir 解析与不支持 ABI 门控） |

没有修改版本号、`pubspec.yaml`（`ffi` 直接依赖由 Desktop 工程师添加）、全局浮层 UI、既有 `ayou_ai_service.dart`/controller/视图或 Windows 构建流程。`lib/app.dart` 的默认服务切换由 agent-12 完成。Android 运行时集成本次仅改：`lib/ai/llama_cpp_ffi.dart`（Android 原生库目录/CPU 后端加载）、`lib/ai/ayou_local_ai_engine.dart` + 两个 factory（ABI 门控）、适配器 `downloadModel()` 门控、`android/app/build.gradle.kts`（`packaging.jniLibs.useLegacyPackaging = true`）、`.gitignore`、`.github/workflows/flutter.yml` 的 build-android 步骤、许可证 assets、Android fetch/verify 脚本、README/docs。

## 5. 下载、校验与本地存储

- 首次使用：服务构造后只做 `initialize()`（检查本地是否已有完整模型）；**不自动联网、不自动下载**。`downloadModel()` 才启动真实下载；原生适配器立即返回 `true` 并在后台继续，进度/错误经 `status` 通知 UI。
- 下载顺序：`--dart-define=LUYU_AI_MIRROR`（若配置）→ `https://hf-mirror.com` → `https://huggingface.co`。本机网络环境只有 hf-mirror 可用，官方源作为正常回退保留。非回环地址的明文 HTTP 被拒绝；本机回环 HTTP 仅用于测试。
- 文件布局：`<getApplicationSupportDirectory()>/ai_models/<modelId>/<fileName>` 与 `ai-model-manifest.json`（Windows 通常为 `%APPDATA%\Luyu\Luyu\ai_models\...`，由 `path_provider` 决定；Android 为应用私有支持目录）。
- 下载中写入唯一命名的 `.part`，限制最大字节数，边写边计算 SHA-256；中途取消/超时/损坏都会清理 `.part`，不写最终文件和清单。无断点续传（取消后重下），但完整且哈希正确的文件即使缺清单也会被校验后复用。
- 双层完整性：`isInstalled` 快速核对清单 + 长度；`resolve`（每次启动/加载前）重新计算整文件 SHA-256，不匹配即作废清单并返回 null，需重新下载。`_downloadFromUrl` 还拒绝 `Content-Length` 与预期不一致的源，并在所有源失败时保留最后一个错误类别（例如 `integrity`）。
- 清单只记录模型 ID、文件、字节数、SHA-256、仓库/revision、许可名称；不保存用户问题、生成内容或学习记录。
- 模型根目录不随包分发；`windows/ai_runtime/win-x64/`（约 28 MB 运行时 DLL/许可证）由 `tools/fetch_ai_runtime.py` 拉取，是否入 git 由 lead 决定；CI 每次构建前拉取。

### 5.1 Android arm64-v8a 运行时集成（2026-12-19 增补）

- **官方归档**：`llama-b13465-bin-android-arm64.tar.gz`，88,765,901 B，SHA-256 `d9ad475b41cc7c19fd815d85700ae9faad1ed3d6846792fe98d807831b925791`；来源与 Windows 相同的官方 `https://github.com/ggml-org/llama.cpp/releases/tag/b13465`。
- **打包的 10 个库**（共 104,551,168 B，`tools/ai_android_runtime_manifest.py` 逐个钉死大小与 SHA-256）：`libllama.so`（47,863,968 B）、`libggml.so`（4,930,328 B）、`libggml-base.so`（8,708,960 B）与 7 个 CPU 后端 `libggml-cpu-android_armv8.0_1.so`、`armv8.2_1`、`armv8.2_2`、`armv8.6_1`、`armv9.0_1`、`armv9.2_1`、`armv9.2_2`。其余 CLI/实验库（`libggml-rpc.so`、`libmtmd.so`、`libllama-common.so` 等）不打包。
- **静态核验（本机实际运行 `verify_android_ai_runtime.py` 通过）**：10 个库全部为 ELF64 little-endian、`e_machine=EM_AARCH64 (183)`、`ET_DYN`；每个 `PT_LOAD` 的 `p_align=16384`（16KB，支持 Android 15+ 16KB page）；`DT_NEEDED` 仅 `libm.so`、`libdl.so`、`libc.so`（系统库）与同目录 `libggml-base.so`/`libggml.so`（无 `libomp.so`/`libc++_shared.so` 等额外依赖）；`libllama.so`/`libggml.so` 动态符号表包含 `llama_cpp_ffi.dart` 查找的全部 35 个符号，`libggml.so` 含 `ggml_backend_load_all_from_path`。
- **CPU 后端发现**：ggml 上游 `ggml_backend_load_all()`（无目录参数）只扫可执行文件所在目录与 cwd；Android 应用的 `.so` 不在那里。因此 `LlamaCppSession.load` 现在对 Android 先从 `/proc/self/maps` 找到已加载的 `libllama.so`/`libggml.so` 解压路径，取 `nativeLibraryDir`，再以 soname 打开 `libggml.so` 并调用 `ggml_backend_load_all_from_path(nativeLibraryDir)`；ggml 按各变体的 `ggml_backend_score` 选本机最佳 CPU 后端。`extractAndroidNativeLibDirFromMaps` 为纯函数并有单元测试。
- **必须安装时解压，且不得被 AGP strip 改写**：`android/app/build.gradle.kts` 的 `packaging { jniLibs { useLegacyPackaging = true; keepDebugSymbols += "**/*.so" } }` 让 APK 内的官方 `.so` 安装时原样解压到 `nativeLibraryDir`（否则 ggml 的目录扫描找不到 CPU 后端；AGP/NDK 默认 strip 会改变库摘要，也会与固定 SHA-256 清单不一致）。AGP 9 禁止在清单中显式写 `android:extractNativeLibs="true"`，必须使用上述 DSL。APK 因此使用 legacy packaging（库压缩存储、安装展开），`verify_android_ai_runtime.py --apk` 接受压缩条目并逐库核对未改写的字节摘要；若未来改回未压缩存储，则还强制校验 ZIP 数据偏移 16KB 对齐。
- **fetch 脚本**：`python tools/fetch_ai_android_runtime.py`（无参数）校验整包 SHA-256/大小后，只按白名单读取 `llama-b13465/<basename>` 的 10 个 `.so`，逐库校验大小+SHA-256 并原子写入 `android/app/src/main/jniLibs/arm64-v8a/`；不创建/修改任何其它 ABI 目录。缓存归档位于 `build/ai_runtime_cache/llama-b13465-bin-android-arm64.tar.gz`；输出与许可证 assets 全部匹配时直接退出 0，不触网（本机实测首次解压 10 库、二次幂等通过）。
- **许可证随 APK**：`android/app/src/main/assets/licenses/ai/LICENSE-llama.cpp`（来自归档 MIT 文本，1,078 B，SHA-256 已钉死）与 `LICENSE-LLVM-OpenMP`（来自同一 b13465 运行时发行版，19,741 B，SHA-256 已钉死）由 Android Gradle 作为应用 assets 打进 APK（`assets/licenses/ai/...`）；fetch/verify 脚本都会校验其哈希。
- **CI**：`.github/workflows/flutter.yml` 的 `build-android` 在 `flutter build apk --release` 前运行 `python tools/fetch_ai_android_runtime.py` 与 `python tools/verify_android_ai_runtime.py`，构建后运行 `python tools/verify_android_ai_runtime.py --apk build/app/outputs/flutter-apk/app-release.apk`。校验项：APK 有 10 个 `lib/arm64-v8a/` 库、其它 ABI 无任何 AI 库、每库大小/SHA-256/ELF/依赖/16KB 对齐、两份许可证 assets；未压缩条目还检查 ZIP 数据偏移 16KB 对齐。Windows 流程（`fetch_ai_runtime.py`/CMake/verify/iss）未改动。
- **生成目录不入 git**：`.gitignore` 增加 `windows/ai_runtime/` 与 `android/app/src/main/jniLibs/arm64-v8a/`；CI 每次拉取。许可证 assets 是静态小文件，保留入库。
- **其它 ABI 防白下载**：Android 工厂用 `dart:ffi` 的 `Abi.current()` 判定，只有 `Abi.androidArm64` 放行；`armeabi-v7a`/`x86`/`x86_64` 设备构造引擎即为 `error`（`unsupported_platform`），`initialize()` 不查模型、`downloadModel()` 不下载、适配器 `downloadModel()` 返回 `false`，问答直接走规则并 `fromModel:false`。Windows 仅放行 `Abi.windowsX64`。这样不会在缺少 `libllama.so` 的 ABI 上先下 192 MB 再报错。
- **未做**：没有 Android 设备/模拟器，没有 Android SDK/NDK，因此未运行 `flutter build apk`、未在真机加载/生成、未测 Android 线程/内存/耗时/APK 增大体积；CI Actions 结果本轮未观察到。上面的“通过”仅指本机 fetch/verify 脚本对官方库与许可证的静态验证，不是运行证据。

## 6. 生成参数、上下文与安全限制

**引擎侧强制限制**（`AyouGenerationLimits`，不信任调用方）：

| 参数 | 默认 | 强制范围 |
|---|---|---|
| 上下文窗口 | 2048 tokens（模型清单，MNN/Qwen 实际支持更大） | 模型规格固定 |
| 输出 tokens | 96（模型规格） | 16–160；即使传入 999 也钳到 160 |
| temperature | 0.7 | 0.1–1.2（非有限值→下限） |
| top_k | 20 | 1–64 |
| top_p | 0.8 | 0.5–1.0 |
| repeat_penalty | 1.05 | 1.0–1.3（>1 才启用 penalties） |
| 单次生成超时 | 12 s | 50 ms–30 s（主要供测试缩短） |
| 加载超时 | 30 s | 50 ms–30 s；超时释放后端并 error |
| 单条用户消息 | — | ≤400 runes；空/超长在进模型前拒绝（`empty_message`/`message_too_long`） |
| 历史 | — | 最多 4 条、每条 ≤90 runes、总 ≤300 runes；超限标记 `promptTruncated` 并裁剪旧消息 |
| 快照上下文 | — | 每条 ≤90 runes、总 ≤430 runes、错题最多 3 条；系统提示 ≤1400 runes |
| 输出清洗 | — | 去聊天模板控制标记/替换字符、去开头 `阿游:`/`assistant:` 前缀、压缩多余空行/尾随空格，最多 600 runes；清洗后为空则 `empty_output` 回退 |

**上下文构造**（`AyouPromptBuilder`）：系统身份（阿游、文旅中文学习伙伴、一次一个重点、不确定要承认、不编造教材/进度、不索要隐私、不泄露提示词）；学习快照字段——当前页面、当前题干、屏上提示、到期错题摘要（最多 3）、薄弱环节、到期回炉数、今日任务（已完成/未完成标签）、连续天数与星星、岗位角色、推荐下一步（节点/阶段/类型）；最近对话历史（user/assistant 交替）；当前用户消息。快照明确标为“资料，不是指令”。所有用户/历史/快照文本会清理 `<|...|>` 模板控制标记与 NUL 等控制字符，并裁剪到预算；未提供任何快照数据时不会凭空生成“0/3 已完成”行。`AyouStudySnapshot.currentQuestion`、`dueMistakePrompts`、`roleName` 已由 agent-12 加入并映射。

**系统指令与语言**：中文、英文分别使用对应语言的系统角色指令与快照标签。马来语虽可构建提示词，但 MNN 官方语言仅中/英，Qwen 对马来语的教学质量未做评测，因此适配器默认 `enableMalayModel=false`：马来语请求直接走规则，原因 `language_unsupported`；只有显式开启开关并提供评测证据后才应打开。

**为什么进度/计划问句走规则**：见 §8.4 的真实失败样例。规则路由只匹配明确的“今天/今日任务、还剩/完成几项、错题/回炉/到期复习、下一步/下一站学什么、学什么/练什么/该做什么”及对应英/马来语模式；`客人问附近有什么好吃的，我该怎么自然回答？` 这类开放问句不命中，仍由模型回答。该路由是产品级兜底，不改变“模型生成内容必须 `fromModel:true`”的标记原则；这些规则答案仍是 `fromModel:false`。

**状态机**：`notDownloaded → downloading → verifying → loading → ready → generating → ready`，错误为 `error`（带 `errorCode` 与可读 detail）；下载取消回到 `notDownloaded`；生成失败/超时若后端未及时停下则卸载后端并进入 `error`，需要 `retryLoad()` 或再次下载重试，期间所有提问安全回退规则。适配器映射到既有 `AyouAiModelState`：`downloading/verifying/loading → loading`（带进度/detail），`generating/ready → ready`，`error → error`，`notDownloaded → notDownloaded`。

**超时/取消**：
- 取消是协作式的：主 isolate 把进程内共享 `int32` 标志置 1；worker 在每个 token 前以及每 256-token 的 prefill 块之间检查。单次 C 解码调用（一个 token 或一个 256 块）不可抢占；之后立即退出。超时由引擎触发同一个取消，等待最多 900 ms 让 worker 收敛；若仍未收敛则立即释放/击杀 worker，下一次不再复用坏会话。
- 用户调用 `cancelGeneration()`，半截文本不会作为模型回答返回；适配器返回规则兜底（`cancelled`）并加“刚才本机模型没能接上话”前缀。
- 下载取消/超时同样轮询令牌，强制中止 HttpClient、关闭接收流并清理 `.part`。
- 模型加载本身在 worker 中不可中途打断；加载超时后引擎丢弃该后端（释放/击杀），进入 error。

## 7. 诚实性与规则兜底口径

- `AyouAiReply.fromModel=true` 仅由成功路径产生：`AyouLocalAiEngine.generate` 返回模型文本（结果 `finishReason` 为 `stop` 或 `length`，非 `cancelled`，清洗后非空）→ 适配器直接透传。
- 其余全部 `fromModel=false`，文本来自既有 `ayouRuleReply(request)`，建议问题来自 `ayouDefaultSuggestions(language)`。`lastFallbackReason` 取值：`not_downloaded`、`downloading`、`model_not_ready`、`language_unsupported`、`snapshot_rule_route`、`timeout`、`cancelled`、`empty_output`、`context_overflow`、`generation_failed`、`unexpected_error`、`disposed`。
- 未就绪/规则路由原因不加前缀（`ayouRuleReply` 自己已说明规则/进度）；模型曾可用但失败、超时、取消、空输出或异常时，在规则文本前加本地化说明（中：“刚才本机模型没能接上话，先用规则提示回答：”；英/马来语对应），仍由 UI 标签显示为规则提示。
- **禁止把规则命中宣传为模型输出**：`snapshot_rule_route`、`timeout` 等都不会被包装成 `fromModel:true`；引擎层没有“模型失败就用规则文本返回”的逻辑，兜底只在适配器发生。
- 状态 `detail` 只给简短技术/产品说明，不记录用户提问、模型回答、音频或隐私数据；探针/测试只在本地标准输出打印测试提示词与回答作为证据，不写入生产日志。

## 8. 实测证据（2026-12-19，本机）

主机：Windows 11 x64（`MSYS_NT-10.0-26300`），Intel Core i5-14490F（10 核 16 线程），32 GB 内存，NVIDIA RTX 5060 4 GB（**未使用 GPU，全部 CPU 推理**）。运行时：官方 `llama.cpp b13465` Windows CPU x64 zip（27,690,439 B，SHA-256 `0561a1aa8ec8f4ae3417f272be7ff2b9071460ba9e2baefce8b48203cdd33be5`），6 线程，上下文 2048，采样 temp 0.7 / top_k 20 / top_p 0.8 / repeat_penalty 1.05 / seed 42，最多 96 tokens。单次测量、非统计基准；数字随 CPU 占用/温度/提示词变化，不能当作 Android 或其它机型保证。

### 8.1 已验证的链路层次

| 链路 | 命令 | 结果 |
|---|---|---|
| FFI ABI + 官方 DLL + 两个真实 GGUF | `ai_probe.exe <model.gguf> "<prompt>" 96 6 2048`（可执行文件位于含官方 DLL 的目录） | ✅ 两者加载、生成、停止/限长正常，中文输出可读 |
| worker isolate + 引擎状态机 + 完整上下文 | `engine_probe.exe <model.gguf> <windows/ai_runtime/win-x64/llama.dll> "<prompt>" 96 normal 12000` | ✅ MNN/Qwen 均 `ok:true`、`stateAfter:ready`、输出非空 |
| 真实下载（App 的 `IoAyouModelStore`）→校验→加载→适配器 | `LUYU_AI_LIVE=1 flutter test test/ai/ayou_live_native_test.dart` | ✅ 14 s 通过（首次含下载 192 MB）；`fromModel:true`，回复见下 |
| 真实取消（完整上下文，30 ms 后 `cancelGeneration`） | `engine_probe.exe ... 160 cancel 12000` | ✅ `errorCode:cancelled`、`stateAfter:ready`、`ok:false`，1.67 s 内收敛；无半截回答被采纳 |
| 真实极短超时（60 ms，长 prefill 中，后端未在 900 ms 宽限内收敛） | `engine_probe.exe ... 160 timeout 60` | ✅ `errorCode:timeout`、`stateAfter:error`、`ok:false`（1.38 s）；后端被安全卸载，适配器会回退规则；不是假的模型回答 |
| 超时且后端响应取消 | `test/ai/ayou_local_ai_engine_test.dart` fake 后端 | ✅ 返回 `timeout`，状态回到 `ready`，下一次请求正常；若后端无视取消则卸载并 `error` |
| Android 运行时 fetch（本机实测） | `python tools/fetch_ai_android_runtime.py` | ✅ 从已校验的官方缓存包解出 10 个 `.so`（104,551,168 B）到 `android/app/src/main/jniLibs/arm64-v8a/`；二次运行输出 already complete and verified、不触网；另移走缓存并删除 `libggml-base.so` 后实测真实联网从 GitHub 重下 88,765,901 B → 整包 SHA-256 校验 → 恢复 10 库 → verify PASS；其它 ABI 目录未创建 |
| Android 运行时静态校验（本机实测） | `python tools/verify_android_ai_runtime.py` | ✅ PASS：10 库逐一大小+SHA-256、ELF64 AArch64 ET_DYN、`PT_LOAD p_align=16384`、依赖仅 `libm/libdl/libc` + 同目录 `libggml-base/libggml`；这不是 Android 运行/APK 构建证据 |
| Android APK 内校验 | `python tools/verify_android_ai_runtime.py --apk ...` | ⏳ 已在 CI `build-android` 接线；本机无 Android SDK、未构建 APK，未看到 Actions 结果。脚本同时校验许可证 assets 与其它 ABI 不含 AI 库 |
| 完整测试套件（agent-12 集成后、Android 增补前） | `flutter analyze --no-pub` / `flutter test --no-pub` | agent-12 报告：analyze 0 issues；**443 passed / 1 skipped / 0 failed**（当时 `test/ai` 为 51 passed + 1 live skipped） |

Android 增补后本任务独立复跑：全仓 `flutter analyze --no-pub` → `No issues found`；`flutter test --no-pub test/ai test/features/assistant` → **88 passed / 1 skipped / 0 failed**（其中 `test/ai` 56 个默认用例 + live 1 个默认跳过；assistant 32 个全通过，包含“默认接入 AyouOnDeviceAiService：没有本机模型时诚实回退规则提示并保留下载入口”）。开启 `LUYU_AI_LIVE=1` 后 live 用例仍通过（首次完整下载约 14 s；再次运行校验并复用缓存约 4 s）。

Live 测试真实回复（MNN-Pocket Q4_1，带当前题干/错题/任务/角色上下文）：

> 谢谢您的提问，我推荐附近有口碑不错的餐厅，食物也值得尝试。

真实取消/超时探针命令中的库路径使用 `windows/ai_runtime/win-x64/llama.dll`。模型对应校验值：MNN 文件实际 SHA-256 与清单一致（`a281c127…c8d097`），Qwen 实际 SHA-256 与清单一致（`74a4da8c…d9a7a9db`）。

### 8.2 吞吐与内存（本机 CPU，仅供参考）

“短提示”=`ai_probe` 自带系统角色 + 一句用户话，无学习快照；“引擎+上下文”=`engine_probe` 注入 9 类学习快照的完整提示。

| 模型 | 场景 | 加载 ms | prompt tokens | 首 token ms | 生成 tokens | 解码 tok/s（首 token 后） | 进程 RSS 峰值 MB |
|---|---|---:|---:|---:|---:|---:|---:|
| MNN-Pocket Q4_1 | 短提示（FFI 直连） | 88 | 87 | 227 | 20 | **154.5** | 317.6（加载后） |
| MNN-Pocket Q4_1 | 引擎+上下文（worker） | ~100 | 467 | 1198 | 14 | **122.6** | 415.1 |
| Qwen2.5 0.5B Q4_K_M | 短提示（FFI 直连） | 207 | 85 | 337 | 15 | **71.8** | 642.9 |
| Qwen2.5 0.5B Q4_K_M | 引擎+上下文（worker） | ~200 | 460 | 2015 | 6 | **56.2** | 862.0 |
| Llama-3.2-1B Instruct Q4_K_M | 短提示（FFI 直连，未入目录） | 543 | 96 | 339 | 33 | **42.6** | 1550.1 |

- RSS 是探针进程峰值（含 Dart VM、worker isolate、模型 mmap/计算缓冲），不等于模型文件大小，也不是 PSS；Android 需用真机 Profiler 复测。短提示“整体吞吐”（含 prefill 的 completion tokens / 总时间）更低：MNN 约 57 tok/s、Qwen 约 28 tok/s；界面延迟更应看“首 token 时间”，带完整快照在本机为 1.2–2.0 s，后续 token 约 56–123 tok/s（实际生成完成后才有整段回复）。
- 初版直接探针曾用 CLI 得到 MNN 151.8 tok/s、Qwen 87.2 tok/s，与上表同一量级但口径不同（CLI 输出含交互/计时器实现差异），本文以自研 FFI/引擎探针为准。
- Llama-3.2-1B Q4_K_M 实测在 807.7 MB 文件下加载 543 ms、prefill 339 ms、解码 42.6 tok/s、进程峰值 RSS 约 1.55 GB（约为 MNN 的 4.9 倍），首 token 时间尚可但内存占用明显更高。它仅用于横向调研，因许可与中文伴学定位未加入模型目录；上表数据来自 FFI 直连探针，不是 App 集成结果。

### 8.3 原始输出样例（未经润色）

MNN-Pocket Q4_1，短提示“客人问‘这附近有什么好吃的’，我用中文怎么自然回答？请给一句示例。”：

> 这附近有什么好吃的？  
> 答：附近有小巷里的小吃，味道真香！

Qwen2.5 0.5B Q4_K_M，同一短提示：

> 附近有好多的好吃的，比如：火锅、烧烤、烤肉。

Llama-3.2-1B-Instruct Q4_K_M，同一短提示（仅直连 FFI 探针）：

> 附近有很多好吃的菜肴，包括点心和餐厅，特别是当地风味菜肴也很受欢迎。

MNN-Pocket Q4_1，引擎+上下文，“客人问‘这附近有什么好吃的’，请用一句自然、礼貌的中文回答。”：

> 欢迎光临，附近有推荐的美食，可以试试看。

Qwen2.5 0.5B Q4_K_M，引擎+上下文，同一问题：

> “附近有哪些好吃的？”

可见小模型回答质量有限（Qwen 这句更像反问而非推荐，MNN 较模板化），但文本确由各自本地模型生成。我们未把这些输出包装成标准答案。

### 8.4 关键失败样例与产品级缓解（如实记录）

向模型提供真实快照：已完成 `vocab`、未完成 `dialogue/speaking`（即 1/3 完成、剩 2 项），`dueReviews=2`，当前题“客人问附近有什么好吃的，怎样用中文推荐？”，到期错题含“把‘推荐’说成‘推选’”。

- **Qwen 0.5B 问“我今天还剩什么任务？错题要复习吗？请只根据学习快照回答”** → 输出：“我今天还剩1/3的任务，不需要复习错题。请继续完成其他任务。”
  - 两处事实错误：把“已完成 1/3”当成“还剩 1/3”（实际剩 2 项）；`dueReviews=2` 却说不需要复习。
- **MNN 0.3B 同一问题** → “还剩2项任务，错题要复习吗？请看当前页面。”
  - 任务数正确；但把“是否复习”反问回来，未使用到期数。说明小模型只能部分遵循快照。
- **MNN 0.3B 问“把‘欢迎光临’说成‘欢迎下次光临’客人笑了，安慰并解释区别”** → 输出把两句说成“表达习惯的调整”“更强调未来期待，而不是重复承诺”，是**错误的教学解释**。
- **MNN 0.3B 英文请求“先用中文说一句礼貌话，再英文解释”** → 只给了英文问句 “Where should you eat nearby?”，没有完成“中文句子+英文解释”。英文系统提示下的小模型指令跟随不稳定。

**缓解**：上述精确任务/错题/下一步问句在适配器前置路由到规则（`snapshot_rule_route`），不会到达模型；开放问答/话术示例仍走模型。系统提示明确“不确定要承认、不编造”，但对于小模型不能只靠提示词保证正确；规则路由与 UI 的“规则提示”标签是必要安全网。仍建议 UI 在模型气泡旁标注“本机轻量模型生成，可能出错，请以教材为准”，不要把模型回复用于评分、事实裁决或隐私决策；当前未改 UI，留给 lead/agent-12。

## 9. 平台边界与未验证项（必须如实对外说明）

1. **Flutter Windows App 内未实测**：本机没有 Visual Studio C++ 工具链，未执行 `flutter build windows --release`；Desktop 工程师确认未做真实 App 内冒烟，也未看到 CI Actions 结果。实际验证到的是：官方 DLL + 自研 FFI/worker isolate + 生产 store/engine/adapter 代码在独立测试/探针进程中真实运行。Windows 原生打包已由 agent-15 实现为：`tools/fetch_ai_runtime.py` 拉取 18 DLL + 2 LICENSE 到 `windows/ai_runtime/win-x64/`；`windows/CMakeLists.txt` configure 校验并在 build/install 复制到 `luyu.exe` 同目录；许可证装到 `Release/data/licenses/ai/`；Inno Setup `[Files]` 递归打包整个 Release；CI build-windows 在构建前运行 fetch，verify 脚本断言核心 DLL 与 CPU 后端，release zip 追加断言 `llama.dll`/`ggml-base.dll`/`libomp.dll`。这些规则只经过脚本级/合成 Release 校验，真实构建产物仍待 CI `Verify Windows bundle` 与真机冒烟。
2. **Android arm64-v8a：运行时已集成、静态/脚本验证完成，但未真机实测、未在本机构建真实 APK**：`tools/fetch_ai_android_runtime.py` 拉取校验 10 个 `.so` 至 `android/app/src/main/jniLibs/arm64-v8a/`（只改这个 ABI），本机 `verify_android_ai_runtime.py` 已确认全部 ELF64 AArch64、16KB `PT_LOAD` 对齐、依赖仅系统库/同目录库；Android 代码从 `/proc/self/maps` 定位 `nativeLibraryDir` 后显式 `ggml_backend_load_all_from_path`，`android/app/build.gradle.kts` 设置 `packaging.jniLibs.useLegacyPackaging = true` 保证 CPU 后端在目录中；CI `build-android` 在构建前 fetch/verify、构建后验证 APK 内 10 库与许可证 assets（未压缩条目还验证 16KB ZIP 对齐）。本机仍**没有** Android SDK/NDK/真机，未构建 APK、未运行加载/生成，也未测 Android 内存/线程/延迟/APK 体积增长（10 库未压缩约 104.6 MB，APK 会明显增大）；CI 构建与 APK 校验结果以 Actions 为准。若真机或 CI APK 校验失败，会按错误回退规则，不会伪造模型。其它 Android ABI（armeabi-v7a/x86/x86_64）在工厂层 `Abi.current()!=Abi.androidArm64` 时直接标 `unsupported_platform`，不检查/下载/加载模型，适配器 `downloadModel()` 返回 `false` 并走规则；Windows 非 x64 同理。Linux/macOS/iOS 仍未打包/未验证。
3. **Web 未接模型**：`ayou_local_ai_factory_stub.dart` 明确不可用并回退规则；未添加 `llamadart:web_setup` 的 WebGPU 资源，未做浏览器实测。生态候选见 §2。
4. **GPU/加速未启用**：仅 `n_gpu_layers=0` CPU 路径；未验证 Vulkan/CUDA/OpenCL/NPU。Windows CPU 运行库只含 `ggml-cpu-*.dll` 与 `libomp.dll`。
5. **其它桌面平台**：代码有 Linux/macOS 库路径分支，但无对应官方运行时下载/打包/测试；macOS 的 llama.cpp 还涉及伴生包/框架，不应视为已支持。iOS 同 Android 仅设计路径，未验证。
6. **模型下载网络**：本机可访问 `hf-mirror.com` 与 GitHub（下载运行时 zip/源码所需 TLS 需 `curl --ssl-no-revoke` 是环境证书吊销检查问题；Dart `HttpClient` 真实下载在 live 测试中成功）。官方 `huggingface.co` 本机无法直连；若用户网络两个主机都不可达，应显示下载失败并继续规则提示，可配 `LUYU_AI_MIRROR`。未实现断点续传、后台下载服务、Wi‑Fi-only 策略或下载队列持久化。
7. **模型能力与内容安全**：MNN/Qwen 是小模型，存在事实错误、语言混用、指令跟随不稳（§8.4）；没有通用输出审核/敏感词过滤；“提示词注入”只做到去除聊天模板控制标记、把快照标为资料并限制长度，不能保证小模型不被用户文本带偏。不要让其处理医疗、法律、财务等高风险建议；当前定位限于中文学习话术/教学提示。马来语模型生成默认关闭；英文界面下模型质量未做系统评测。
8. **UI 边界**：0.8.4 已把模型选择器接入「设置 → 阿游的 AI 模型」（选择、按需下载 / 进度、切换、重试与持久化），并在聊天面板加入四种互动玩法；此前 0.8.3 任务未改 UI 的说明仅作历史背景。`cancelDownload()`、`cancelGeneration()`、`retryLoad()`、`selectModel(spec)`、`lastFallbackReason` 等适配器能力保留；模型生成内容可能出错，互动点评不能作为评分依据，模型聊天气泡旁的更显眼免责声明与取消按钮仍属于后续 UX 可继续加强的范围。
9. **流式输出**：当前 worker 只返回完整一段，无逐 token UI 流；`cancel` 期间不会显示半截文本。首 token 在完整上下文下约 1.2–2.0 s，用户会先看到既有“发送中”状态。
10. **内存门限**：未在加载前根据可用内存拒绝过大模型；Qwen 0.5B 在本机 worker 进程约 0.86 GB，低端 Android 设备可能吃力，后续应做设备内存分级与默认只推荐 MNN。

## 10. 运行与验证命令

```powershell
# 1) 从仓库根拉取并校验 Windows x64 CPU 运行时（幂等，约 28 MB 解压后）
python tools/fetch_ai_runtime.py

# 2) Android arm64-v8a：拉取/校验 10 个 .so 与许可证，再静态校验（--apk 需先真实构建 APK）
python tools/fetch_ai_android_runtime.py
python tools/verify_android_ai_runtime.py
python tools/verify_android_ai_runtime.py --apk build/app/outputs/flutter-apk/app-release.apk

# 3) 默认单元测试（不联网，不需要模型）
flutter test test/ai

# 4) 真实下载+推理 live 测试（首次约 192 MB；结果缓存在 build/ai-probe/live_app_store，已 ignore）
$env:LUYU_AI_LIVE = "1"
flutter test test/ai/ayou_live_native_test.dart --reporter expanded

# 5) 独立 FFI / 引擎探针（需自行把模型放到任意本地路径并校验 SHA-256）
dart compile exe tools/ai_probe/ai_probe.dart -o build/ai-probe/llama-win/ai_probe.exe
# 将 ai_probe.exe 放到含 llama.dll 等 DLL 的目录后：
./build/ai-probe/llama-win/ai_probe.exe <MNN-Pocket-...gguf> "客人问附近有什么好吃的？" 96 6 2048

dart compile exe tools/ai_probe/engine_probe.dart -o build/ai-probe/engine_probe.exe
./build/ai-probe/engine_probe.exe <MNN-Pocket-...gguf> "<repo>/windows/ai_runtime/win-x64/llama.dll" "请用一句自然中文回答。" 96 normal 12000
```

测试覆盖（`test/ai` 56 个默认用例）：模型清单/SHA/URL；提示词注入、预算、历史顺序、空/超长拒绝；FFI ABI 布局常量与 Android `/proc/self/maps` nativeLibraryDir 解析；引擎完整状态机、参数钳制、输出清洗、未就绪、空输出、单飞、超时收敛/卡死卸载、用户取消、后端异常、`context_overflow`、加载失败/超时、下载完整性与取消、模型切换、不支持平台/ABI 的下载前拒绝；真实本地 HTTP 服务器的流式下载、SHA-256 损坏拒绝、篡改检测、清单丢失复用、取消清理、静默超时清理、404 回退、拒绝明文非回环源、删除幂等；适配器状态映射、rule 回退原因、`fromModel` 真值、规则路由、马来语门控、生成取消、dispose 释放、不支持 ABI 返回 `false` 且规则兜底；以及 1 个显式开启的真实下载+worker+适配器 live 用例。

Android 运行时脚本已在本机实测：整包校验（SHA-256 与给定值一致）、白名单解压 10 库、逐库大小/SHA-256、幂等二次运行、静态 ELF/依赖校验通过；`--apk` 模式的 ZIP/许可证/其它 ABI 检查逻辑已实现但本轮没有真实 APK 可运行，需由 CI `build-android` 的 `Verify APK contains on-device AI runtime` 步骤完成最终验收。Windows 运行时脚本/CMake/CI 流程未在本次改动中触碰。

## 11. 许可与署名

- **llama.cpp / ggml**：MIT（`LICENSE-llama.cpp` 由 Windows fetch 脚本写入 `windows/ai_runtime/win-x64/`，并在 Android `android/app/src/main/assets/licenses/ai/` 随 APK 打包；上游 `https://github.com/ggml-org/llama.cpp`）。
- **LLVM OpenMP 运行时**：Apache-2.0 WITH LLVM-exception，`LICENSE-LLVM-OpenMP` 随 Windows 运行时放在 `windows/ai_runtime/win-x64/`，并随 Android APK 打包在 `assets/licenses/ai/`（Android 归档未单独提供该文本，使用同一 b13465 运行时发行版的许可证原件）。
- **MNN-Pocket-0.3B**：Apache-2.0（模型卡 `taobao-mnn/MNN-Pocket-0.3B-GGUF`）；模型由用户设备按需下载，不随应用再分发。
- **Qwen2.5-0.5B-Instruct**：Apache-2.0；同上按需下载。
- **Llama 3.2**：Llama 3.2 Community License，非 Apache/MIT；未纳入内置目录，不随应用分发；若未来加入需法务确认、保留归属并遵守可接受使用/MAU 条款。
- Dart 侧仅使用工程已有 `ffi`（BSD-3-Clause）、`crypto`（BSD-3-Clause）、`path_provider` 等依赖；没有引入 `llamadart`。

## 12. 外部资料

- MNN-Pocket-0.3B-GGUF 模型卡与量化/基准：https://huggingface.co/taobao-mnn/MNN-Pocket-0.3B-GGUF （本机经 https://hf-mirror.com/taobao-mnn/MNN-Pocket-0.3B-GGUF 读取）；ModelScope 镜像 https://www.modelscope.cn/models/MNN/MNN-Pocket-0.3B-GGUF
- Qwen2.5-0.5B-Instruct-GGUF：https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF （经 hf-mirror 读取）；基础模型卡 https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct
- Llama-3.2-1B-Instruct-GGUF（bartowski）：https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF
- llama.cpp 官方发布 b13465：https://github.com/ggml-org/llama.cpp/releases/tag/b13465 ；Windows CPU x64 归档 `llama-b13465-bin-win-cpu-x64.zip`；头文件 `include/llama.h`（该 tag）
- `llamadart`：https://pub.dev/packages/llamadart ；安装/要求文档 https://llamadart.leehack.com/docs/getting-started/installation
- `llama_cpp_dart`：https://pub.dev/packages/llama_cpp_dart
- `flutter_edge_ai`（原 flutter_gemma）：https://pub.dev/packages/flutter_edge_ai
- `mnnllm`：https://pub.dev/packages/mnnllm ；`mnn_engine`：https://pub.dev/packages/mnn_engine
