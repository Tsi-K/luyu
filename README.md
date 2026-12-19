# 旅语 Luyu

> 面向马来西亚文旅一线从业者的职业中文学习应用。

[![Flutter CI](https://github.com/Tsi-K/luyu/actions/workflows/flutter.yml/badge.svg)](https://github.com/Tsi-K/luyu/actions/workflows/flutter.yml)
[![GitHub Release](https://img.shields.io/github/v/release/Tsi-K/luyu?label=release)](https://github.com/Tsi-K/luyu/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-2F6F66)](LICENSE)

[在线体验](https://tsi-k.github.io/luyu/) · [下载安装](#下载与安装) · [内容架构](#内容架构) · [贡献与反馈](#贡献与反馈)

![旅语桌面版首页：左侧导航与两栏学习内容](docs/screenshots/desktop-home.png)

## 项目简介

旅语帮助在马来西亚从事文旅服务的一线人员练习工作场景里的普通话。它把「学一句 → 讲一段 → 进场景 → 开口闯关」串成一条路线：从一句高频口语出发，扩展成一段导览讲解，放进情景对话，再通过口语任务说出来；不依赖录音的「交班台」则把这些表达放进一次有对象、有后果的值班沟通里。

应用面向导游 / 领队、酒店前台、客房服务、民宿主人、景点讲解、餐饮服务和免税零售七类岗位，使用 Flutter 构建，支持 Windows、Android 与 Web。学习内容、示范音与学习记录以本机为主，无需注册账号。

## 主要功能

- **贯通四个板块的学习路线**：常用表达、导览讲解、情景对话、口语闯关互相衔接；板块列表、详情页和口语题会给出下一步去处。
- **按岗位与水平推荐**：首次引导选择岗位、当前水平和每日目标，水平采用 CEFR 三级「A1 入门 / A2 基础 / B1 进阶」；首页据此推荐「今日开口一句」、岗位短句、通关关卡与练习，学习档案可随时修改这些设置。
- **可听、可说、可回放**：内置示范音覆盖主要学习内容；表达、词卡、讲解句和岗位短句支持录音、回放与本机跟读参考分；口语闯关支持随机问答、讲解练习和行程规划。
- **端侧离线语音识别（v0.8.0，0.8.2 增强）**：跟读、口语练习与录音条在录音结束后，由本机 sherpa-onnx 模型把 16 kHz 单声道 WAV 转成文字；可选 Paraformer-small（约 82 MB）与 SenseVoice（约 240 MB），在设置里下载、校验、切换与删除，下载一次后断网也能识别。文字与音频不上传；0.8.2 起，口语、讲解与跟读只按端侧识别文字与参考内容的拼音对齐、要点覆盖和停顿 / 语速节奏形成可解释参考分，不再计算与内容无关的声学相似度；没有可用识别文字时不出数字分，只保留录音、回放与手动自评。
- **词汇与间隔复习**：300 词词表、生词本与间隔重复复习，学习进度、完成项和复习安排保存在本机。
- **三语辅助与阅读友好**：中文为主轴，按句提供拼音、英文和马来文辅助；界面可切换语言，并提供配色主题、浅色 / 深色模式、拼音开关、语速、字号与语音识别开关。0.8.1 起设置可为中文、英文、马来文各选系统默认或 2 款随包离线 OFL 字体（思源黑体 / 思源宋体、Inter / Merriweather、Noto Sans / Andika），选择持久化并全局生效；0.8.2 起「我的」页把字号与当前界面语言字体合并到同一设置面板，入口会同时回显当前字号和字体，见 [离线字体](docs/FONTS.md)。0.8.4 起正文字号增加「小号」（0.9×），共小号 / 标准 / 大 / 特大四档，默认仍为标准，设置页与「我的」页即时同步并持久化。
- **南洋通关 · 阿游伴学（v0.8.0，0.8.1 起为第二主导航）**：底部导航 / 侧栏第二个入口为「通关」，顶栏「双线通关图」与首页票根卡（「打开双线通关图 · 八岗五站」）直达双线地图（岗位线 8 关 × 听辨 / 词汇 / 拼句 / 对话 / 语音 / Boss 六步；地点线 5 站吉隆坡、槟城、马六甲、沙巴、砂拉越）；原「场景课」仍可从首页推荐区的「全部场景课」进入。通关页与「学习总览与错题本」汇总星级、徽章、连续学习、每日任务与学习报告。另有根据当前错题给出三语现场提示的阿游伴学、6 个剧本的「游客来了」情景角色扮演、15 道题的文化桥、按 1 / 3 / 7 天排期的错题回炉，以及 A1 入门内不计正式等级的零基础启蒙营六课。经典交班台（3 张值班卡，按档位提供不同话块，三轮后填写交接单）保留为综合实战回访。
- **全局阿游助手（v0.8.3）**：阿游从通关图 / 交班台的页面内桌宠升级为挂在 `MaterialApp.builder` 之上的全局浮层，在主框架与所有 push 路由之上可见；可触屏 / 鼠标 / 触控板拖动，松手位置归一化写入本地 `luyu.academy.v1` 并按状态栏、底部导航、键盘与安全区重新夹取；轻点或回车 / 空格展开收起气泡，方向键微调，`C` 打开对话，屏幕阅读器可读按钮角色与操作提示。有引导页、弹窗或底部面板盖上来时整层避让，不遮挡登录引导与关键按钮。主动气泡在主页提醒今日三项任务与下一步，在关卡 / 回炉 / 角色扮演 / 文化桥 / 启蒙营等题目页停留过久或连续答错时给上下文提示；同一触发每页只提醒一次，可关闭或静默主动提醒。聊天面板提供历史（本机 `luyu.assistant.v1` 持久化）、建议问题、发送 / 加载 / 错误重试 / 清空与模型状态，默认接入端侧 AI 适配器 `AyouOnDeviceAiService`：未安装模型、加载失败、超时或语言不支持时如实标注并只给可解释的规则提示，同时保留「去下载模型」入口（启动本机模型下载）；模型回复与状态变化由服务驱动，不伪造模型输出。
- **端侧大模型伴学（v0.8.3，0.8.4 可在设置切换）**：阿游可选接入本机 llama.cpp 推理，默认模型为 **MNN-Pocket-0.3B-Instruct Q4_1**（官方 GGUF，Apache-2.0，约 192 MB，QAT 4-bit，中英双语），另备 **Qwen2.5-0.5B-Instruct Q4_K_M**（约 491 MB，Apache-2.0），0.8.4 起可在「设置 → 阿游的 AI 模型」切换为 Qwen 或切回 MNN；模型权重仍不随包分发，首次使用某个模型时才联网，流式写盘后核对长度与 SHA-256，之后加载与生成都在本机完成。模型选择会记住并恢复，切换已下载模型不会重复下载。Windows x64 随包 `llama.cpp b13465` CPU 运行时；**Android 的 arm64-v8a 运行时也已集成**（`libllama.so` + `libggml.so` + `libggml-base.so` + 7 个 `libggml-cpu-android_*.so`，安装时解压到 nativeLibraryDir，由 ggml 选本机最佳 CPU 后端），由 CI 在构建 APK 前拉取校验并检查 APK 内库、ELF AArch64/16KB 对齐与许可证。Android 非 arm64-v8a ABI 不会下载或加载模型，直接走规则提示；马来语模型生成默认关闭（未经评测），超时/取消/空输出/后端失败同样回退规则并保持 `fromModel:false`。真实模型、失败样例与验收边界见 [端侧 AI 说明](docs/AI.md)。
- **阿游的互动玩法与模型切换（v0.8.4，0.8.5 修正）**：聊天面板在建议问题上方新增四种互动入口：**考考我**（一次一道文旅中文题，答后简短点评再出下一题）、**情景陪练**（阿游扮演中国游客，一轮一轮对话）、**换个说法**（把岗位中文改得更礼貌自然并说明使用时机）、**给我打气**（结合真实学习进度与连续天数给鼓励和一小步建议）。界面、用户消息与历史只显示短标签；玩法 id 独立传给服务，模型的活动指令只放入 system。模型未就绪时规则模式给出可马上用的开头，并如实说明暂不能逐轮点评或连续扮演；0.8.5 起还会校验互动草稿质量，复述要求、元说明或角色说反时回退干净规则开头并标明原因，不假装成模型回答。设置页新增「阿游的 AI 模型」区域，展示两种模型的大小 / 推荐 / 已下载 / 当前使用状态，支持按需下载并使用、切换已下载模型、加载 / 下载进度、失败重试与暂忙提示；不支持的平台 / ABI 会明确说明并保留规则提示。
- **v0.8.5 三项体验修复**：① 互动玩法的活动指令改为独立的模型侧提示并加输出质量兜底，修复小模型复述“考考我”的长要求、跑题出题或把“中国游客”角色说反的问题；② 在常用表达详情里连续点击「同类表达」改为替换当前详情页，返回一次即回到进入详情前的页面，不再逐层叠页；③ 跟读条与口语练习录音条在长列表滚动时会保持活动状态（录音、识别、评分与录音结果不被回收），滚到底部看文字不再自动停麦，离开页面时仍会兜底收掉录音。
- **v0.8.5.1 四个互动按钮真正可用、桌面单实例与按题提示**：**考考我**改为本地互动题库（每语言 6 题、每轮 4 题，A/B/C 或关键词作答，逐题解释并汇总得分）；**情景陪练**改为本地角色脚本（酒店入住、餐厅推荐与结账两个场景各 3 回合，按关键要点给反馈和参考说法）；**换个说法 / 给我打气**仍模型优先，但校验更严，模型未就绪、不合格或失败时直接静默使用内置范例 / 基于真实进度的鼓励，标为「互动练习」，不再显示“小模型不合格”或规则失败说明。消息新增持久化 `isPractice` 字段与「互动练习」来源徽标。Windows runner 用 `Local\\Luyu.Desktop.SingleInstance` 命名互斥量限制当前登录会话只有一个实例，重复启动会唤回已有窗口并退出。阿游提示改按当前题目 / 回合更新：文化桥只在用户真正点选题卡时上报；关卡对话 / Boss 每回合独立 id 与当前游客句子 / 反馈；回炉包含题 id 与轮次；角色扮演每轮用当前回合的反馈；控制器保留跨题连续答错计数、重置每题主动提示去重，手动气泡优先当前题提示而非页面提示。
- **v0.8.5.2 Android 更新热修（历史）**：0.8.5.1 的四段热修号与 APK 内由 pubspec 生成的三段 `versionName` 不一致，触发原生 `version_name_mismatch`；0.8.5.2 曾临时以 `luyu.versionName=0.8.5.2` 覆盖 APK `versionName` 完成升级。**0.8.6 起统一恢复三段版本号并移除该覆盖**：`pubspec.yaml` 是唯一版本来源，Flutter 生成的 `versionName` 与 `AppMeta.version`、Release 标签、`versionCode` 全部同源；不再支持或维护四段热修号（见 [Android 应用内更新](docs/ANDROID_UPDATE.md) 与 [发布指南](docs/PUBLISH.md)）。
- **v0.8.6 桌面侧栏折叠与阿游浮窗外观**：桌面/横屏平板的左侧导航栏去掉常驻长滚动条（常规高度下内容恰好铺满视口，仅在极矮窗口保留隐藏滚动兜底），右上角新增「收起侧栏 / 展开侧栏」按钮（`sideRail.toggle`，带三语 Tooltip 与无障碍标签）；收起后为 76px 仅图标栏，保留品牌、导航 Tooltip、当前项高亮与提示入口，正文获得更多宽度，再次展开恢复 232px。阿游悬浮头像与提示气泡增加高对比强调色描边、外圈高亮光环和实色名称徽标（默认暖阳金，不与深色/浅色背景混在一起）；「设置 → 阿游的浮窗外观」可实时调整大小（85%–125%）、不透明度（55%–100%）、5 种强调色（暖阳金 / 松石绿 / 珊瑚橙 / 紫藤 / 天空蓝）、高亮光环开关并恢复默认，调整立即作用于浮标与气泡并保存在 `luyu.assistant.v1`，对话面板保持清晰不随透明度变淡（详见 [v0.8.6 发布说明](docs/release-notes-v0.8.6.md)）。
- **v0.8.7 修复 Android / Windows 阿游蓝框、静默侧栏与二级页常驻**：点按阿游后不再留下蓝色键盘焦点环——只有真正键盘导航才显示中性细环，Android 触屏与 Windows 鼠标点按 / 拖动都静默隐藏；侧栏收起按钮改为 32px 无底色弱化箭头。宽屏侧栏提升到根 Navigator 外侧的 `AppDesktopFrame`，进入设置、课程、题目、详情等二级页面后仍常驻左侧，点导航会回到主框架对应标签；折叠状态与当前标签保持。**修复首页头像进入「我的」后无法返回**：`ProfilePage.embedded` 默认值由 `true` 改为 `false`，`Routes.openProfile` 显式推入带返回键的独立页面、`AppShell` 显式传 `embedded: true`；从该「我的」进设置也能逐级返回。另为二级页顶栏保留 96px 阿游安全区，防止浮标遮挡返回键（详见 [v0.8.7 发布说明](docs/release-notes-v0.8.7.md)）。
- **v0.8.8 键盘白框 / 双下划线、头像切标签、神经示范音、界面三语与答句切换**：按住 Ctrl / Alt 不再因 Flutter 默认焦点色闪出白框；侧栏「学习空间 / WORKSPACE」不再继承兜底双下划线；首页头像改为直接切换侧栏 / 底栏的「我的」标签，不再压入独立页面。语音挑战 / 听辨门示范音改播 Edge TTS 神经语音 mp3（新增 26 条学院音频，共 791 条，缺失才回退系统 TTS）；关卡播放器、语音挑战提示、发音建议与关卡卡片接入英 / 马三语；情景对话的「可替换答句」改为真正的胶囊切换（答法 1 / Reply 1…），点击即替换气泡文本、拼音、英文与播放音频 id，不再同时堆叠多个备选气泡（详见 [v0.8.8 发布说明](docs/release-notes-v0.8.8.md)）。
- **v0.8.9 主页卡片即时反馈与 Windows Ctrl / Alt 阿游白环修复**：今日卡与通关卡改为 `Material + Ink/InkWell`，加入悬停放大、按下缩回（0.002× 级）、更强涟漪与当帧按压缩放；点击箭头、行动行或整卡进入关卡都有反馈。两个胶囊改为独立 `InkWell + _TapPulse`，按下 0.97×，分别进入双线通关图与通关总览 / 错题本。Windows 阿游浮标修复 Ctrl / Alt 修饰键误触发白色键盘焦点环：只有方向键 / Enter / Space 等真正导航键才显示中性焦点环，鼠标点过后按修饰键不再出现白环（详见 [v0.8.9 发布说明](docs/release-notes-v0.8.9.md)）。
- **v0.9.0 Windows 最小窗口、卡片裁切、Tab 纯键盘焦点模式与美学升级**：Windows runner 以逻辑 1000×640 为最小窗口（按 DPI 缩放并受屏幕工作区保护），初始尺寸同样遵守；推荐横向列表与讲解选项列表改用 `Clip.hardEdge`，修复卡片越界。新增全局 `AppKeyboardFocusRegion`：默认 / Ctrl / Alt 无任何焦点框，按 Tab / Shift+Tab 才开启纯键盘模式，以品牌主色圆角描边 + 柔光框凸显当前焦点并随焦点 / 滚动跟随；鼠标移动、滚轮或点击立即退出并移除，设置页底部有低调的三语提示。阿游浮标移除独立焦点环，统一由全局焦点框处理；`AppCard` 与首页头像增加悬停 / 涟漪 / 按压缩放反馈（详见 [v0.9.0 发布说明](docs/release-notes-v0.9.0.md)）。
- **v0.9.1 导航与悬停动效、语音挑战评分、示范音暂停**：底部导航高亮药丸横向滑动、桌面侧栏高亮块纵向滑动，悬停出现柔和品牌色底与轻微放大 / 按下缩回，一级标签切换带淡入与轻移并遵循系统「减弱动态效果」。语音挑战录音结束后，用端侧识别终稿对照目标句、要点关键词与停顿 / 语速，给出可解释的「本机参考分」（内容对齐 45% + 要点覆盖 25% + 流利节奏 30%）并保存最高分；无模型 / 无终稿时诚实显示「本次未出分」，不写伪低分，自评星级入口保留。所有示范音按钮支持暂停 / 继续（同一句从暂停处继续），切换或离开页面自动停止；跟读、口语练习与录音条在开始录音前自动停掉正在播放或暂停中的示范音（详见 [v0.9.1 发布说明](docs/release-notes-v0.9.1.md)）。
- **v0.9.2 悬停微放大、Windows 暂停修复与五入口信息架构**：可点击卡片 / 列表行悬停微微放大、按下轻缩回，移除列表行默认直角高亮块；修复 Windows 存在系统 TTS 后端时随包 mp3 的暂停 / 继续被提前拦截的问题，并稳定示范音按钮宽度；一级入口重排为「首页 / 课程 / 闯关 / 进度 / 我的」，首页只留今日一句、继续上次与三条主线卡，四大板块、情景课与口语训练统一归课程，双线通关图与更多练法归闯关，徽章册与学习报告归进度（详见 [功能地图](docs/INFORMATION_ARCHITECTURE.md) 与 [v0.9.2 发布说明](docs/release-notes-v0.9.2.md)）。
- **v0.9.3 模型状态说明、侧栏过渡、内容翻倍与适用标签**：设置页不再把未下载的识别模型标成「当前使用」，改为「已选 · 待下载」；口语练习缺模型时显示影响说明和直达「语音模型」下载页的入口。阿游气泡静音后可恢复，设置页新增「主动气泡提醒」开关；桌面侧栏收起 / 展开带宽度与内容过渡动画。课程四模块全部翻倍：表达 264、讲解 258 句（48 篇）、对话 120 回合（24 个场景）、口语题 126；学院 13 个关卡每关追加进阶听辨与巩固开口，练习步数 73→99，旧存档通关判定仍只看核心步。课程 / 表达 / 对话 / 口语加「通用 / 我的职业 / 其他职业 / 其他」标签并按档案岗位优先排序，课程页可筛选；主要页面与板块增加用途小字。情景对话新增真实话题头图、手绘提问方 / 讲解方头像与头像气泡。新增 50 张 Wikimedia Commons 授权图片与 448 条神经示范音（1239 条、26.8 MB），48 篇讲解与 24 个话题全部有图。包体组成与语音模型说明见 [安装包构成与语音模型](docs/PACKAGE_AND_VOICE.md)，发布说明见 [v0.9.3](docs/release-notes-v0.9.3.md)。
- **Android 应用内更新（v0.8.1）**：在「我的 → 检查更新」发现新版后可直接在应用内下载 APK，显示进度、支持取消，并校验长度、GitHub 资产 SHA-256、包名、版本号与签名证书，再调起系统安装器；没有「安装未知应用」权限时会先引导授权。0.8.0 及更早版本没有新版更新器，需要手动安装一次 0.8.1；详见 [Android 应用内更新](docs/ANDROID_UPDATE.md)。
- **Windows 应用内更新（v0.8.3）**：Windows 安装版在「我的 → 检查更新」发现新版后，同样在弹窗内流式下载官方 `luyu-windows-setup.exe`，显示进度 / MB、可取消，校验响应长度与 GitHub Release 资产 SHA-256，再由应用层复核 Authenticode 与可信来源，直接启动 Inno Setup 安装器完成覆盖更新，不跳浏览器。当前安装包未做商业代码签名，因此未签名安装包只在「官方 GitHub Release + 摘要匹配」时放行，签名损坏或不受信任一律拒绝；详见 [Windows 应用内更新](docs/WINDOWS_UPDATE.md)。
- **多端适配**：窄屏使用底部导航与单栏布局；桌面宽屏使用左侧导航栏、居中正文和首页两栏布局。

> 跟读、口语与讲解评分只依据端侧识别文字的拼音对齐 / 要点覆盖与停顿、有效发声、语速等可解释证据；不再使用声学相似、音色、音量稳定度或示范音比对。它是本机练习参考，不是官方考试分，也不能替代教师反馈。评分口径、权重与限制见 [评分说明](docs/scoring.md)。

![交班台：三轮回话后填写交接单](docs/screenshots/shift-handover.png)

## 下载与安装

无需配置开发环境，可直接使用 [在线版](https://tsi-k.github.io/luyu/)、[下载页](https://tsi-k.github.io/luyu/download.html) 或 [GitHub Releases](https://github.com/Tsi-K/luyu/releases)。下表中的链接始终指向最新 Release：

| 平台 | 获取方式 | 说明 |
| --- | --- | --- |
| **Windows 10+（x64）** | [安装版 `luyu-windows-setup.exe`](https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows-setup.exe)（推荐）<br>[免安装版 `luyu-windows.zip`](https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows.zip) | 安装版默认位于当前用户目录，创建开始菜单快捷方式，桌面快捷方式可选；0.8.3 起支持应用内检查、下载、校验并启动安装器更新。免安装版必须完整解压后运行 `luyu.exe`，并与同目录的 `data/`、DLL 一起保留。 |
| **Android** | [`luyu-android.apk`](https://github.com/Tsi-K/luyu/releases/latest/download/luyu-android.apk) | 下载后允许安装来自未知来源的应用，按系统提示完成安装。 |
| **Web** | [在线版](https://tsi-k.github.io/luyu/) 或 [`luyu-web.zip`](https://github.com/Tsi-K/luyu/releases/latest/download/luyu-web.zip) | 在线版打开即用，建议使用较新的 Chrome 或 Edge。自托管方式见下。 |

当前安装包未做商业代码签名。首次运行如果遇到 SmartScreen 提示，请先确认文件来自本项目 Release，再按系统提示决定是否继续。

自托管 Web 版时，将 `luyu-web.zip` 解压到任意静态目录，通过 HTTP 提供服务，例如：

```bash
python -m http.server 8080
```

然后访问 `http://localhost:8080`。不要直接双击 `index.html`：浏览器会拦截 `file://` 下的资源与录音能力。在线版与本地服务也需通过 HTTPS 或 localhost 访问，才能使用麦克风。

## 快速开始

需要先安装 Flutter。当前验证使用的工具链是 **Flutter 3.50.1 / Dart 3.14.0**，CI 固定在同一 Flutter 版本；`pubspec.yaml` 声明的下限为 Flutter 3.22 / Dart 3.4（端侧识别依赖 `sherpa_onnx` 2.0.4，其 Web 联邦包要求 Dart 3.4+），建议直接使用验证过的版本。

```bash
git clone https://github.com/Tsi-K/luyu.git
cd luyu
flutter pub get

# 端侧 AI 原生运行时（生成目录已 .gitignore，模型不在此处下载）
python tools/fetch_ai_runtime.py           # Windows x64：llama.cpp b13465 CPU DLL/许可证
python tools/fetch_ai_android_runtime.py   # Android arm64-v8a：10 个 .so（仅构建 Android 时需要）

# 任选目标运行
flutter run -d chrome     # Web
flutter run -d windows    # Windows 桌面
flutter run -d android    # Android 真机或模拟器
```

- 本地构建 Windows 桌面需要 Visual Studio 2022 及「使用 C++ 的桌面开发」工作负载；构建前先运行 `python tools/fetch_ai_runtime.py`，CMake 会把 18 个运行时 DLL 放到 `luyu.exe` 同目录（许可证进 `data/licenses/ai/`）。
- 构建 Android 需要已配置的 Android SDK；CI 使用 Java 17。本地构建 APK 前运行 `python tools/fetch_ai_android_runtime.py`（官方归档校验后输出到 `android/app/src/main/jniLibs/arm64-v8a/`，不改其它 ABI）；可用 `python tools/verify_android_ai_runtime.py` 复核 ELF/依赖，`--apk build/app/outputs/flutter-apk/app-release.apk` 复核 APK 内库、许可证与 16KB 对齐。
- 发布用的 Windows 安装包、免安装压缩包、APK 与 Web 压缩包由 CI 生成，本地开发不必安装打包工具。完整流程见 [发布说明](docs/PUBLISH.md)。

## 内容架构

应用运行时只读取 `assets/content/*.json`。人工维护的结构化内容源是 `content/source/luyu_content.xlsx`，由 `tools/content_build.py` 生成内容包与校验报告；不要直接手改生成的 JSON。

| 模块 | 当前规模 | 说明 |
| --- | --- | --- |
| 常用表达 | 264 句 | 19 个通用组、7 个岗位组（每组 12 句，共 84 句）、2 个「其他」组；全部带通用 / 职业 / 其他标签 |
| 导览讲解 | 48 篇 / 258 句 | 景点、美食、手工艺、服务等主题，每篇有专属配图、拼音、对照与示范音 |
| 情景对话 | 24 个场景 / 120 回合 | 12 个原话题 + 12 个新话题（寄存、票务、行程、设施、洗衣、维修、推荐、过敏、议价、退款、失物、天气） |
| 口语闯关 | 126 题 | 随机问答 80、讲解练习 40、行程规划 6（新增题由新对话与新讲解稿派生） |
| 词表 | 300 词 | 用于生词本与复习，含 HSK 1–2 相关词汇及讲解关键词 |

四个板块的校验条目为 768 条（264 + 258 + 120 + 126），加上 300 词共 1068 条。内容包另配 **1239 条内置示范音**（含学院关卡 26 个核心示范 + 26 个加练示范）与 **72 张授权照片**（讲解 48 张、情景 24 张）。

「南洋通关 · 阿游伴学」的关卡、地点、角色扮演、文化桥与启蒙营内容分别定义在 `lib/features/academy/` 的目录文件中；v0.9.3 的 26 个加练关写在 `academy_boosters.dart`（源数据 `content/source/v093_academy.json`），每关核心通关步骤后追加「进阶听辨 + 巩固开口」，加练不挡下一关解锁。经典交班台的 3 张值班卡定义在 `lib/features/handover/shift_catalog.dart`。这些内容独立于 Excel 内容包，不计入上面的 1068 条；经典交班台方案见 [交班台方案](docs/plans/2026-12-17-v0.7.0-handover-desk.md)。

内容 ID（如 `exp.polite.01`、`gd.klcc`、`dlg.payment`）是学习记录的稳定引用，修改文案时不要更改既有 ID。内容字段与校验规则见 [内容包说明](docs/CONTENT.md)。

编辑流程（需要 Python 3 及 `openpyxl`、`pypinyin`）：

```bash
# 校验内容包，有错误时返回非零退出码，并更新校验报告
python tools/content_build.py --check

# 从 content/source/luyu_content.xlsx 重建内容 JSON 与校验报告
python tools/content_build.py
```

当前校验结果为 **0 错误、2 条警告**，均为换汇语境中的货币口径提醒，明细见 [内容完整性报告](content/report/content_report.md)。英文与马来文对照目前是机器翻译初稿，仍待母语者审校；拼音、英文或马来文缺项时，界面可退回只显示已有语言。

## 技术栈

| 层次 | 选型与说明 |
| --- | --- |
| 应用框架 | Flutter / Dart，一套代码构建 Windows、Android、Web；仅 Windows、Android 与 Web 进入发布流程，`ios/` 只保留基础工程，尚未配置签名与发布 |
| 状态与界面 | Flutter 内置 `InheritedNotifier`、`ChangeNotifier` 与 Material 组件；不引入第三方状态管理或 UI 框架，色彩、排版和组件由 `lib/design/` 统一管理 |
| 内容管线 | Python 读取 Excel 生成 JSON，并校验 ID、等级、排序、引用、媒体映射与译文完整性；应用侧在 `lib/content/` 校验、加载与推导跨板块关系 |
| 音频与评分 | 原生端使用插件播放与录音，Web 端通过 `web/luyu_audio.js` 调用浏览器音频能力；评分在 Dart 侧按端侧 ASR 终稿做拼音对齐、要点覆盖与停顿 / 语速节奏分析，不再使用 MFCC / DTW 或声学相似分；语音转文字由 sherpa-onnx 在端侧离线推理 |

直接依赖均在 `pubspec.yaml` 中声明，开发依赖只有 `flutter_test`：

| 用途 | 依赖 | 说明 |
| --- | --- | --- |
| 示范音与回放 | `audioplayers` | 原生端播放内置示范音与录音回放；Web 使用浏览器音频桥 |
| 录音 | `record`、`path_provider` | 原生端采集并保存临时 WAV 录音 |
| 系统语音 | `flutter_tts` / 系统语音子进程 | Android / iOS 缺示范音时用 `flutter_tts`；Windows 用系统 PowerShell `System.Speech` 子进程，避开旧插件闪退 |
| 端侧语音识别 | `sherpa_onnx`、`crypto` | 在 Windows / Android / iOS / Web 本机运行 Paraformer-small 或 SenseVoice 离线模型；模型首次使用下载并做 SHA-256 校验，识别文字用于回显和拼音对齐 / 要点覆盖参考评分 |
| 旧版系统识别 | `speech_to_text` | 仅保留 `recognizer_speech.dart` 参考实现，生产环境不再接入 |
| 本机持久化 | `shared_preferences` | 保存设置、学习档案、进度、计时与复习排期；Web 由浏览器本地存储承载 |
| 端侧大模型 | `ffi`、`crypto`、`path_provider` | 自写薄 FFI 绑定 `llama.cpp b13465`（MIT，Windows x64 / Android arm64-v8a CPU 运行时随包、模型按需下载），独立 worker isolate 推理与取消；模型清单、下载/SHA-256 校验、提示词、规则兜底与限制见 [端侧 AI 说明](docs/AI.md) |
| 更新与外链 | `http`、`url_launcher`、`crypto`、`ffi` | 读取 GitHub Releases 最新版本与资产摘要；Android 在应用内下载 APK、校验进度并调起系统安装（见 [Android 应用内更新](docs/ANDROID_UPDATE.md)）；Windows 在应用内下载 `luyu-windows-setup.exe`，原生 `WinVerifyTrust` 验签后启动 Inno Setup（见 [Windows 应用内更新](docs/WINDOWS_UPDATE.md)）；其它平台用系统浏览器打开下载或外链 |

## 测试与质量

```bash
flutter analyze --no-fatal-infos
flutter test
```

当前快照下，`flutter analyze --no-fatal-infos` 无问题，`flutter test --no-pub` 全量 **520 passed / 1 skipped / 0 failed**（跳过的是需显式设置的在线模型 live 用例；该 live 用例已在 Windows 上单独开启并通过，真实 MNN-Pocket 0.3B 的互动草稿被质量校验拒绝后回退干净内置练习回复）。测试覆盖内容 schema 与 CEFR 三级校验、学习统计与间隔复习、主题与设置持久化、端侧识别与拼音对齐 / 要点覆盖 / 流利节奏评分、全部题型的选项与连线随机化、我的页字号字体合并与 0.8.4 小号档位、每日任务状态、第二主导航、全局阿游助手（拖动与位置持久化、主页 / 答题停留 / 连续答错气泡、关闭与静默、弹窗避让、键盘与读屏语义、聊天历史与错误重试、规则回退与诚实标记、双模型切换 / 持久化、互动玩法短标签 / 活动指令 / 输出质量回退、按当前作答题目更新的提示、浮窗高亮 / 大小 / 透明度 / 配色实时作用与外观持久化、指针点按不显示键盘焦点环而键盘导航显示中性环）、考考我四题计分与完成、情景陪练三回合关键词判定、换说法 / 打气的模型不可用静默内置兜底、同类表达替换当前详情页、录音条长列表滚动保持录音与结果、Windows 单实例静态契约、桌面侧栏无滚动条可折叠且按钮 ≤34、宽屏二级页常驻侧栏与侧栏返回标签、首页头像直接切换主框架「我的」标签（不压入路由）、手机与宽屏设置页返回键在语言 / 大字号 / 阿游拖到左上后仍可见可点、三段版本号与 Android 构建版本来源、端侧 AI（模型清单 / 下载校验 / 提示词预算 / FFI ABI / 引擎状态机 / 取消超时 / 无模型回退 / 不支持的 ABI 不下载 / 模型选择持久化）、Windows 应用内更新（流式下载、摘要、Authenticode、iss 策略、真实 WinVerifyTrust 与 RegisterApplicationRestart）及 Android 更新 / 签名 / AI 运行时契约；v0.9.1 另行覆盖底部 / 侧栏高亮滑动与悬停反馈、示范音暂停 / 继续与开始录音自动停播的 Fake / Windows 后端 / 浏览器桥契约、语音挑战三维评分与未出分诚实态；v0.9.2 另行覆盖五入口信息架构与各模块去向、可点击卡片 / 列表行悬停微放大、Windows mp3 暂停 / 继续分流与按钮宽度稳定；v0.9.3 另行覆盖识别模型未下载标签与直达下载提醒、阿游气泡静音后恢复、设置里的气泡提醒开关、侧栏宽度中间态、内容四模块翻倍 / 三语 / 1239 条音频登记 / 72 张图片落地、通用 / 职业 / 其他分类、对话头图与手绘头像。widget 测试通过端口注入 Fake 录音、播放与识别实现，不依赖真实麦克风；真实设备上的 Android 安装与模型推理、Windows 安装包内模型聊天、桌面侧栏实际视觉效果、真实扬声器暂停 / 继续与真实双击单开的最终冒烟仍需以 CI 产物验收。证据与边界见 [端侧 AI 说明](docs/AI.md)、[包体与语音模型](docs/PACKAGE_AND_VOICE.md)、[Windows 应用内更新](docs/WINDOWS_UPDATE.md) 与 [ASR 说明](docs/ASR.md)。具体用例以 `test/` 为准，CI 每次运行都会给出最新执行结果。

内容改动除运行 Flutter 测试外，还应执行 `python tools/content_build.py --check`，确认没有新增校验错误。CI 中 `flutter analyze --no-fatal-infos` 与 `flutter test` 是构建门禁；格式检查目前只提供提示，不阻断构建。

## 目录结构

```text
.
├── lib/
│   ├── main.dart / app.dart     # 入口与生命周期
│   ├── audio/                   # 播放、录音、识别端口，平台实现与评分
│   ├── content/                 # 内容模型、校验、仓库、跨板块关系与配图映射
│   ├── core/                    # 控制器、学习档案、路由、多语言与更新检查
│   ├── design/                  # tokens、主题与可复用组件
│   └── features/                # 引导、首页、板块、详情、练习、跟读、口语、场景、交班台、进度、我的、设置、词汇等
├── assets/
│   ├── content/                 # 生成的 JSON 内容包、媒体清单与评分参考特征
│   ├── audio/                   # 内置示范音
│   └── images/{guide,scene}/    # 讲解与情景配图
├── content/
│   ├── source/                  # 结构化内容表与翻译初稿
│   └── report/                  # 内容校验报告
├── tools/                       # 内容、音频与评分特征构建脚本
├── test/                        # 单元、组件、布局与内容测试
├── web/                         # Web 入口、下载页与浏览器音频桥
├── android/ · windows/          # 平台工程；windows/installer/ 为安装包脚本
├── docs/                        # 设计、内容、素材、评分、发布等说明与发布记录
├── .github/workflows/flutter.yml
├── pubspec.yaml
├── CHANGELOG.md
└── LICENSE
```

更多文档：[设计规范](docs/DESIGN.md) · [内容包说明](docs/CONTENT.md) · [素材规范](docs/ASSETS.md) · [素材清单](MATERIALS.md) · [图片许可与出处](docs/IMAGE_CREDITS.md) · [评分说明](docs/scoring.md) · [发布说明](docs/PUBLISH.md) · [版本历史](CHANGELOG.md)。

## 构建与发布

发布由 [`.github/workflows/flutter.yml`](.github/workflows/flutter.yml) 自动完成：

| 触发 | 执行内容 |
| --- | --- |
| push 到 `main` / `master` | 运行静态分析与测试，构建 Web、Windows（含安装版）与 Android；通过后部署 GitHub Pages 在线版 |
| Pull Request | 运行同样的分析、测试与三端构建作为校验，不创建 Release、不部署 Pages |
| 推送 `v*` 标签 | 在三端构建通过后创建 GitHub Release，并上传四个附件 |

四个固定附件名为 `luyu-windows-setup.exe`、`luyu-windows.zip`、`luyu-android.apk`、`luyu-web.zip`。Windows 安装包由 CI 在 `windows-latest` 上调用 Inno Setup 生成，版本号取自 `pubspec.yaml`。Android 任务在构建 APK 前运行 `tools/fetch_ai_android_runtime.py`，构建后运行 `tools/verify_android_ai_runtime.py --apk ...` 验证 10 个 arm64-v8a AI 库、16KB ELF 对齐/依赖与 `assets/licenses/ai/` 许可证；Windows 任务继续使用 `tools/fetch_ai_runtime.py` 与原有 verify，两者生成目录均不入库。Android 真实 APK 以 CI 结果验收；本机没有 Android SDK / Visual Studio C++ 工具链，未做真机或 Windows App 内聊天冒烟。

发布正式版本时：

1. 同步更新 `pubspec.yaml` 的 `version` 与 `lib/core/app_meta.dart` 的 `AppMeta.version`。
2. 在 `docs/release-notes-vX.Y.Z.md` 写好本次发布说明。
3. 提交并推送主分支，再创建并推送同名标签，例如 `git tag -a vX.Y.Z -m "vX.Y.Z" && git push origin vX.Y.Z`（将 `vX.Y.Z` 替换为实际版本号）。
4. 等待 Actions 完成，核对 Release 正文与四个附件、在线版与下载页。仓库 Pages、Actions 权限与常见问题见 [发布说明](docs/PUBLISH.md)。

## 隐私与离线边界

- **本机优先，不设账号**：应用没有登录、账号系统、业务后端、广告、埋点或云同步。学习档案、设置、学习进度、生词与复习排期保存在本机；Web 版使用浏览器 `localStorage`，原生端使用 `shared_preferences`。
- **内容随包提供，权重按需下载**：课程文本、示范音与配图都随安装包或 Web 构建分发，核心学习、跟读评分与已下载模型的离线识别都可断网进行。**安装包不含 ASR 识别权重、阿游 LLM 权重或 TTS 语音生成模型**；只带推理运行时 DLL / `.so`。识别模型在「设置 → 语音 → 离线识别模型」或口语练习的「语音模型」直页里首次点击下载时才联网，保存到用户数据目录（Windows 为 `%APPDATA%\Luyu\Luyu\asr_models\`，不写安装目录），下载并校验一次后长期离线可用，升级与卸载应用不会删除。示范音是构建时生成的 MP3，用于播放；系统 TTS 只作缺 MP3 时的兜底，取决于系统是否安装中文语音。完整组成与实时 / 预生成取舍见 [安装包构成与语音模型](docs/PACKAGE_AND_VOICE.md)。
- **录音由你主动发起**：原生端录音写入应用临时目录，Web 端保存在浏览器侧，用于本机回放与评分，不发送到本项目服务器。Android 主工程清单声明麦克风权限 `RECORD_AUDIO`、联网 `INTERNET` 与应用内更新所需的 `REQUEST_INSTALL_PACKAGES`，不声明通讯录、位置或全量存储权限。
- **端侧语音识别：本机处理、不上传**：在「设置 → 语音」开启「识别文字」并下载模型后，跟读、口语与讲解页会在你结束录音后把 16 kHz 单声道 WAV 交给本机模型转写；识别文字用于界面回显，以及拼音对齐、要点覆盖和停顿 / 语速节奏参考评分，不上传到任何识别服务，也不写入长期学习档案的文字记录。关闭识别、模型未下载或识别失败时仍可录音、回放和手动自评，但**不出数字参考分**，界面会说明原因并提示下载模型或开启识别后重测。首次下载模型会访问 Hugging Face 镜像（优先 `hf-mirror.com`，官方源 `huggingface.co` 兜底，可编译期指定自建镜像），只下载模型文件，不上传音频或学习记录。
- **更新与外链**：应用代码仅在用户主动使用「检查更新」时请求 GitHub Releases API（以及你主动下载识别模型时的模型源），用来比较版本、下载 APK / 安装器或获取模型。Android 0.8.1+ 在用户确认后把 APK 下载到应用缓存目录，校验长度与 GitHub 资产 SHA-256，并由原生层核对包名、更高版本号及与当前应用一致的签名证书后，通过 FileProvider 调起系统安装器；未授予「安装未知应用」时先引导授权。Windows 0.8.3+ 在用户确认后把官方 `luyu-windows-setup.exe` 流式下载到应用临时目录，校验长度与 GitHub Release 资产 SHA-256，并用 Windows `WinVerifyTrust` 核对 Authenticode；当前未商业签名的安装包只在官方 Release HTTPS 来源且摘要匹配时按可信来源放行，签名无效、不受信任或验签不可用都会拒绝启动。通过后直接启动 Inno Setup 以当前用户静默进度安装，由 Restart Manager 关闭旧进程并在安装完成后重启新版本；失败会提示原因并清理安装包残留。Web 等其它平台仍用系统浏览器打开下载或仓库链接。

## 当前状态与限制

- **示范音为合成演示版**：1239 条内置示范音由 Edge TTS 合成（0.9.3 新增 448 条，含 26 条学院加练示范），不是真人录音；适合功能演示与试用，后续仍需母语者审听或替换为正式录音。实时 TTS 的取舍见 [安装包构成与语音模型](docs/PACKAGE_AND_VOICE.md)。
- **对照译文仍在审校**：英文与马来文当前为机器翻译初稿，中文原文为学习主轴；换汇语境的两条货币口径警告也有待内容负责人统一。
- **配图已补齐但仍是演示素材**：48 篇讲解与 24 个情景话题均有真实授权照片（共 72 张，来源与许可见 [v0.9.3 新增图片许可](docs/IMAGE_CREDITS_V093.md) 与 [原图片许可](docs/IMAGE_CREDITS.md)）；个别封面、空状态、品牌插画仍使用代码绘制的占位。0.8.1 起内置 6 款可离线选用的 OFL 字体（授权文本随包，默认仍可用系统字体）。素材替换规格见 [素材清单](MATERIALS.md)。
- **评分与识别仅作辅助**：跟读、口语与讲解参考分依赖端侧 ASR 与麦克风、设备环境，识别误差会影响内容对齐与要点覆盖；0.8.2 已删除声学相似 / DTW / 音量稳定度评分，当前只提示漏字、错字、多字、要点缺失、长停顿与语速等可观察证据，不能判断全部语法、语义得体性、声调或发音清晰度，不能替代官方测评或教师反馈。权重与阈值是工程初值，尚未做大规模真人多口音相关性评测。端侧识别模型（默认 Paraformer-small 约 82 MB，可选 SenseVoice 约 240 MB）首次使用需联网下载，离线识别准确率取决于模型、麦克风与环境噪声。Windows 桌面需随包携带 `sherpa-onnx-c-api.dll` 与 `onnxruntime.dll`（由插件与 CI 校验脚本保证），模型与运行时细节见 [ASR 说明](docs/ASR.md) 与 [发布说明](docs/PUBLISH.md)。
- **闯关与角色扮演内容在代码目录**：南洋通关的关卡、角色扮演、文化桥、启蒙营内容与经典交班台一起写在 `lib/features/academy/`、`lib/features/handover/` 的 Dart 目录文件中，尚未并入 Excel 内容管线；没有教师端或云同步，学习记录保存在本机 `luyu.academy.v1` / `luyu.shifts.v1`。
- **端侧大模型是辅助提示，且各平台验收程度不同**：阿游的今日任务、到期错题、下一步等精确进度问题由本地规则回答；开放问答、教学提示及「换个说法 / 给我打气」等单轮内容才由端侧小模型生成，可能出错或语言混用（实测 Qwen 0.5B 会错报进度，MNN 0.3B 会给出不够准确的教学解释），已通过规则路由、模型状态与 `fromModel` 标记兜底，不能当作教材事实、评分或官方翻译。0.8.5.1 的「考考我」「情景陪练」使用本地互动题库 / 角色脚本，不依赖小模型，仍标为「互动练习」而非模型输出；「换个说法 / 给我打气」以模型优先，但模型未就绪、不合格或失败时静默使用内置范例 / 基于真实进度的鼓励，不再显示“模型不合格”说明。本地 MNN 0.3B 的 live 输出仍会把要求复述或把角色说反，服务层的质量校验会拒绝并回退；Qwen 0.5B 未做本轮 live 复测。普通开放问答仍走模型，也可能出错。模型权重不随包分发，首次使用需联网下载（默认约 192 MB，经 hf-mirror → Hugging Face），不支持下载时继续使用规则提示。Windows x64 已用官方 DLL + 独立 worker/测试链路真实跑通，但 Flutter Windows Release 内加载/聊天与 Android 真机均未在本机实测；Android 仅 arm64-v8a 支持模型（其它 ABI 主动拒绝并回退规则），Web/GPU/macOS/Linux/iOS 未接模型。许可证与完整边界见 [端侧 AI 说明](docs/AI.md)。

## 贡献与反馈

欢迎通过 [GitHub Issues](https://github.com/Tsi-K/luyu/issues) 报告问题、提出建议或认领内容与素材改进：

- **内容问题**：请附内容 ID（如 `gd.klcc`、`dlg.room`）、句子与建议修改；内容改在 `content/source/luyu_content.xlsx`，不要只改生成文件。
- **界面、录音或评分问题**：请注明平台与版本（Windows / Android / Web）、设备或浏览器、复现步骤，以及期望结果和实际结果。
- **代码或文档贡献**：Fork 后从主分支开发，提交前运行 `flutter analyze --no-fatal-infos`、`flutter test`，涉及内容时再运行 `python tools/content_build.py --check`；保持改动聚焦，并在说明中写清验证过的平台。
- **新素材**：提交前确认授权允许所需用途，按 [素材规范](docs/ASSETS.md) 接入并登记到 [素材清单](MATERIALS.md) 或 [图片许可与出处](docs/IMAGE_CREDITS.md)；不要加入来源不明或许可不兼容的图片、音频与字体。

## 许可与致谢

- 项目代码以 [MIT License](LICENSE) 开源。
- 72 张讲解与情景照片来自 Wikimedia Commons，授权包括 CC0、CC BY 与 CC BY-SA，逐张作者、许可与修改记录见 [图片许可与出处](docs/IMAGE_CREDITS.md) 与 [v0.9.3 新增图片许可](docs/IMAGE_CREDITS_V093.md)；再分发时请保留所需署名与许可信息。第三方素材不因代码采用 MIT 而改变其原有许可。
- 示范音为合成演示内容；课程文本及其他第三方素材的权利归各自权利人所有。
- 端侧大模型运行时来自 `llama.cpp b13465`（MIT）与 LLVM OpenMP 运行时（Apache-2.0 WITH LLVM-exception）；许可证随 Windows 运行时目录、Android `assets/licenses/ai/` 分发。模型权重（MNN-Pocket-0.3B 为 Apache-2.0，Qwen2.5-0.5B 为 Apache-2.0）由用户设备按需下载，不随应用再分发；Llama 3.2 仅做过调研，未纳入应用清单。
- 感谢 Flutter、上述开源插件作者，以及 Wikimedia Commons 的摄影师与贡献者。
