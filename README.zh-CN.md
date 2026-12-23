# 旅语 Lvyu

[简体中文](README.zh-CN.md) | [English](README.md) | [Bahasa Melayu](README.ms.md)

> 面向马来西亚文旅一线从业者的职业中文学习应用。

[![Flutter CI](https://github.com/Tsi-K/lvyu/actions/workflows/flutter.yml/badge.svg)](https://github.com/Tsi-K/lvyu/actions/workflows/flutter.yml)
[![GitHub Release](https://img.shields.io/github/v/release/Tsi-K/lvyu?label=release)](https://github.com/Tsi-K/lvyu/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-2F6F66)](LICENSE)

[在线体验](https://tsi-k.github.io/lvyu/) · [产品下载页](https://tsi-k.github.io/lvyu/download.html) · [全部版本](https://github.com/Tsi-K/lvyu/releases) · [版本历史](CHANGELOG.md)

![旅语桌面版首页：左侧导航、自定义头像、今日开口一句与左下角小字上方的阿游](web/product-home.png)

## 项目简介

旅语帮助在马来西亚从事文旅服务的一线人员练习工作场景里的普通话。课程把「学一句 → 讲一段 → 进场景 → 开口练」串成一条职业口语路线，覆盖导游 / 领队、酒店前台、客房服务、民宿主人、景点讲解、餐饮服务和免税零售七类岗位。

应用使用 Flutter 构建，支持 Windows、Android 与 Web。课程、示范音和配图随应用提供；不需要注册账号，学习记录与设置保存在本机。

> 项目来源：**华中科技大学《中文教材与教学资源》课程项目**。

## 核心功能

### 一条完整的职业口语学习路线

- **常用表达**：264 句高频短句，从问候、服务用语到各岗位现场表达。每组都标注「通用 / 我的职业 / 其他职业 / 其他」，按 **通用 → 我的职业 → 其他职业 → 其他** 排列，并可筛选。
- **导览讲解**：48 篇、258 句讲解稿，涵盖景点、美食、手工艺与交通服务；每篇有配图、逐句拼音、英文与马来文对照、示范音和讲解练习。
- **情景对话**：24 个真实场景、120 个回合，原有一问多答可切换不同答法；新增话题涵盖行李寄存、票务、行程调整、设施介绍、洗衣、维修、菜品推荐、过敏忌口、议价、退款、失物招领与天气出行。课程四个板块统一进入各自独立页；第三步进入专属「情景对话」页，可搜索、按主题 / 适用人群 / 等级筛选并切换「全部情景 / 按岗位」。
- **口语训练**：126 道题，包括随机问答、讲解练习与行程规划；可录音回放，并按要点与节奏获得本机参考分。
- **闯关练习**：双线通关图包含 8 个岗位站与 5 座城市站；每关在核心步骤之外提供「进阶听辨 + 巩固开口」加练。还有角色扮演、文化桥、错题回炉与零基础启蒙营；「更多练法」里的这些模块已适配英 / 马界面，中文目标句与学习内容仍保留中文。

### 有声音、能开口的练习

- 内置 **1239 条示范音**，覆盖表达、对话、讲解、口语题与学院关卡，支持暂停、继续与逐句回放。
- 跟读、口语与讲解练习可以录音、回放，并根据端侧识别文字给出内容覆盖与流利节奏参考。发声检测按原始 PCM 能量计算，小声但真实的讲话也能正常出分；若识别到文字但能量不足以可靠分析节奏，会明确说明音量过低 / 有效语音太短，不再称「没有检测到说话声」。
- 可选离线识别模型按需下载：轻量 Paraformer-small 约 82 MB，高精度 SenseVoice 约 240 MB。模型不随安装包内置，下载并校验一次后可离线使用；没有模型时仍可听示范、录音、回放与自评。
- 示范音是预生成的 MP3，不是运行时语音合成；系统 TTS 只在缺少随包音频时作为兜底。

### 按你的岗位和水平学习

- 首次引导可选择称呼、城市、岗位与当前水平，可在**我的**修改头像、签名、每日目标、拼音、示范音语速与阿游提醒。头像支持 8 个内置图标或从手机 / 电脑选一张照片：本机居中裁成 256px 圆形 JPEG，只保存在当前设备，不上传，可随时换图或移除。
- 首次进入主框架会启动 11 站**高亮 + 箭头 + 卡片**界面导览，依次带看首页、课程、闯关、进度、我的、设置、关于与阿游；可跳过或关闭，看过不重复。**我的 → 关于**保留「初到旅语 · 四步会客」图文回顾，也可随时重看聚光灯导览与完整中文更新说明（内置、严格 UTF-8、可滚动、离线可读）。
- 首页只保留「今日开口一句」「继续上次的课」与「课程 / 闯关 / 进度」三条主线入口。
- 课程、板块与详情页附有简短的用途小字，说明这一部分练什么、什么时候用得上。

### 阿游伴学与本地 AI

- **阿游**是全局悬浮助手，可在页面提示、今日任务、错题回顾与关卡中提供帮助。桌面宽屏（包括仍显示侧栏的二级页）默认停在左下角每日提醒条与标语上方，不遮挡小字；窄屏停在底部导航上方的左侧。仍可拖动并记住位置，默认不发光，高亮光环需在设置中主动开启。气泡可拖动、关闭、静音，并可在设置中重新开启主动提醒。
- 互动玩法包括「考考我」「情景陪练」「换个说法」「给我打气」；本地题库与规则兜底无需模型也能使用。
- 可选端侧小模型（MNN-Pocket 0.3B 约 192 MB / Qwen2.5 0.5B 约 491 MB）用于开放问答与教学提示，不随包内置，按需下载。精确进度问题走规则回答；模型输出仅作辅助，可能出错。
- 识别模型与对话模型权重都不随安装包分发，只带运行所需的原生运行时。

### 三语界面与舒适阅读

- 界面支持中文、English、Bahasa Melayu，课程内容提供拼音及英文 / 马来文辅助对照。导航、按钮、提示、反馈与无障碍标签跟随界面语言；中文例句、目标句、拼音、词块与讲解正文保留中文，专门用来练汉语。范围包括零基础启蒙营、角色扮演、文化桥、错题回炉、进阶听辨 / 巩固开口与设置页；发布说明仍只维护中文单语。
- 保留默认「南洋手帖 / Jalan-Jalan」经典纸感；v0.9.11 重新设计的「南洋汽水」四款主题——芒果汽水、蝶豆紫蓝、斑兰薄荷、火龙粉紫——以多色渐变、浅彩卡片、四色图标徽章与多色导航同屏呈现，亮暗各一套；与手帖经典共 8 套，在设置页和「我的」分组切换。手机端新手导览会自适应紧凑卡／迷你说明条避开高亮，后台更新浮窗闲置自动收起、可拖动、可关闭且继续下载。
- v0.9.12 把「我的」顶栏升级为个人快捷工具条：桌面「外观、语言、学习目标、更新状态」四枚主题色小邮票 + 齿轮，手机保留外观、语言、更新与齿轮，极窄／大字号时收进「更多」；外观面板可快捷切换明暗与 8 套主题，更新图标有新版本小圆点或下载进度环。新手指引修复从页面底部重开时第 8 站高光丢失；Android 更新下载改为读取系统 HTTP 代理，显式跟随 GitHub HTTPS 重定向并在每一跳保留 Range 续传头。
- v0.9.16 统一阿游尺度口径：100% 仍是标准档和默认值、可调范围仍是 85%–125%，但 100% 实际体量比旧版整体放大 20%（76.8×88.8，等于旧读数的 120%）；v0.9.15 把默认保存为 120% 的存档自动除以 1.2 回到 100%，更早存档的相对档位保留。v0.9.15 的控件按需分工（少选项分段、多选项下拉、模型卡片、阿游衣橱与色板）、手机 <600 紧凑密度、设置四分组与顶栏分工继续保留。
- v0.9.14 头像选择后可拖拽／滑杆缩放裁切，确认才保存 256px JPEG；生词本只收显式收藏的词，「认识了」不再自动收录，首页、我的生词本与生词页新增「开始学词」从头学一轮；阿游改为透明底全身人形角色，八种动作表情、时段与久学提醒、四套可在设置页「阿游的衣橱」更换的造型；更新下载完整回退 v0.9.12 的网络改动并保留界面进度；手机顶栏按姓名实际宽度动态显示，390/360 标准字号全显示，仅碰撞时收进更多；主题、语言、每日目标、字号字体、语速、岗位等选择统一改用下拉菜单。
- v0.9.13 精简「我的」页：顶栏已有的外观、语言、学习目标、更新状态不再在页内重复，移除学习偏好下方长说明、关于副段、拼音长副标题与空生词本大插画；学习目标从顶栏直接打开每日目标选择面板，字号字体并入学习偏好。新手指引切步改为旧帧 150ms 淡出，新卡片、高亮孔与箭头在目标稳定后同一帧落到最终位置，不再先停在固定坐标。
- 简体中文、英文与马来文界面之间可即时切换。

### 本地优先与隐私

- 没有登录、账号系统、广告、埋点或云同步；学习档案、进度、生词与设置保存在当前设备。
- 录音与识别在本机处理，不上传；端侧模型下载只访问公开模型源。
- 可选模型首次使用时会联网下载并做 SHA-256 校验。完整说明见 [安装包构成与语音模型](docs/PACKAGE_AND_VOICE.md)。

## 下载与安装

直接打开 **[产品下载页](https://tsi-k.github.io/lvyu/download.html)**，页面会识别当前设备并展示最新版本、文件名和安装包大小。也可以访问 [GitHub Releases](https://github.com/Tsi-K/lvyu/releases) 手动选择。

下载页支持 **简体中文 / English / Bahasa Melayu** 三语切换：使用右上角语言按钮，或在地址后添加 `?lang=zh`、`?lang=en`、`?lang=ms`。

| 平台 | 获取方式 | 说明 |
| --- | --- | --- |
| **Windows 10 / 11（64 位）** | [下载页](https://tsi-k.github.io/lvyu/download.html) 选择安装版或免安装包 | 安装版默认安装到当前用户目录，创建开始菜单快捷方式，桌面快捷方式可选；免安装包需完整解压后运行 `lvyu.exe`，并保留同目录的 `data/` 与 DLL。 |
| **Android** | [下载页](https://tsi-k.github.io/lvyu/download.html) 下载 APK | 首次安装需允许安装来自未知来源的应用。 |
| **Web** | 直接打开[在线版](https://tsi-k.github.io/lvyu/)，或从 Releases 下载离线 Web 包 | 建议使用较新的 Chrome 或 Edge；录音需要 HTTPS 或 localhost。 |

- 从 v0.9.4 起 Release 附件使用带版本号的文件名，例如 `lvyu-android-<版本>.apk`、`lvyu-windows-setup-<版本>.exe`、`lvyu-windows-<版本>.zip`、`lvyu-web-<版本>.zip`。下载页与更新器会自动匹配，不需要手动修改链接。
- **v0.9.9 兼容清理**：Release 只发布带版本号的 4 个主附件，不再上传 `luyu-windows-setup.exe` 或 `lvyu-windows-setup.exe` 无版本别名；内置更新只请求 `Tsi-K/lvyu`，Windows 安装器必须匹配当前版本资产名、官方来源与 SHA-256，旧仓库回退已移除。
- **Windows 旧数据迁移**：v0.9.9 首次启动会把旧 `%APPDATA%\Luyu\Luyu` 的账号与学习记录（及目标为空时的模型目录）迁入 `%APPDATA%\Lvyu\Lvyu`，先备份新目录已有偏好，再归档旧目录并写一次性标记。旧启动器 `luyu.exe` 不再随官方包分发，可手动移除；不要同时运行旧版改写学习记录。
- **Android 新安装身份**：品牌、源码 namespace 与 `applicationId` 现统一为 `my.lvyu.lvyu`，并继续用同一把发布证书。旧 `my.luyu.luyu` 应用是独立安装身份，其私有沙箱**不能自动迁移**到新包；如果旧应用里有需要保留的学习记录，请先不要卸载旧应用，并留意后续迁移说明。
- 当前安装包未做商业代码签名；首次运行若遇到 SmartScreen 提示，请先确认文件来自本项目的 GitHub Release，再按系统提示决定是否继续。

自托管 Web 版时，将离线 Web 包解压到静态目录并通过 HTTP 提供服务，例如：

```bash
python -m http.server 8080
```

然后访问 `http://localhost:8080`。不要直接双击 `index.html`，浏览器会限制 `file://` 下的资源与录音能力。

## 内容规模

| 模块 | 当前规模 | 说明 |
| --- | --- | --- |
| 常用表达 | 264 句 | 19 个通用组、7 个岗位组（每组 12 句）与 2 个「其他」组 |
| 导览讲解 | 48 篇 / 258 句 | 全部配专属图片，逐句提供拼音、对照与示范音 |
| 情景对话 | 24 个场景 / 120 回合 | 配备话题照片头图、手绘角色头像与可替换答句 |
| 口语训练 | 126 题 | 随机问答 80、讲解练习 40、行程规划 6 |
| 词表 | 300 词 | 生词本与间隔复习 |

四个学习板块共 768 条，加上词表共 1068 条；另配 1239 条示范音、72 张授权照片与 13 个闯关节点（含加练共 99 个练习步骤）。课程内容可通过 `content/source/lvyu_content.xlsx` 与 `content/source/v093_*.json` 维护，由 `tools/content_build.py` 生成 `assets/content/*.json`；字段与校验规则见 [内容包说明](docs/CONTENT.md)。

## 本地开发

需要 Flutter，建议使用与 CI 一致的 **Flutter 3.50.1 / Dart 3.14.0**。

```bash
git clone https://github.com/Tsi-K/lvyu.git
cd lvyu
flutter pub get

# 可选：拉取端侧推理运行时，供 Windows / Android 原生构建
python tools/fetch_ai_runtime.py
python tools/fetch_ai_android_runtime.py

flutter run -d chrome     # Web
flutter run -d windows    # Windows 桌面
flutter run -d android    # Android 真机或模拟器
```

- Windows 桌面构建需要 Visual Studio 2022 和「使用 C++ 的桌面开发」工作负载。
- Android 构建需要 Android SDK；CI 使用 Java 17。
- 内容修改后执行 `python tools/content_build.py` 重建 JSON；`--check` 只校验。需要 Python 3、`openpyxl` 与 `pypinyin`。
- 发布流程见 [发布说明](docs/PUBLISH.md)。
- 工程根目录为 `lvyu-dev/`，是一套可整体拷贝的 Flutter 工程；目录分工、保留的本地运行依赖与一键源码包 / Web 包生成方式见 [项目结构与打包说明](docs/PROJECT_STRUCTURE.md)。

## 技术架构

| 层次 | 选型与说明 |
| --- | --- |
| 应用框架 | Flutter / Dart，一套代码构建 Windows、Android 与 Web |
| 状态与界面 | Flutter 内置 `InheritedNotifier`、`ChangeNotifier` 与 Material 组件，不引入第三方状态管理或 UI 框架 |
| 内容管线 | Python 读取内容源生成 JSON；Dart 侧在 `lib/content/` 中解析、校验并推导跨板块关系 |
| 音频与评分 | 原生端使用 `audioplayers` 与 `record`；Web 通过 `web/lvyu_audio.js` 调用浏览器能力；评分按端侧识别文字做拼音对齐、要点覆盖与停顿 / 语速参考 |
| 端侧语音识别 | `sherpa_onnx` 在设备本地运行 Paraformer / SenseVoice 离线模型；模型按需下载与校验 |
| 端侧对话模型 | 自研薄 FFI 绑定 `llama.cpp`（MIT），Windows x64 与 Android arm64-v8a CPU 运行时随包，模型权重按需下载 |
| 持久化 | `shared_preferences`：原生端存本机偏好，Web 存浏览器本地存储 |
| 更新 | GitHub Releases API；应用级后台任务在弹窗关闭后继续下载，可暂停 / 断点续传与重启恢复，校验后交 Android 系统安装器或 Windows Inno Setup 安装 |

更多说明见 [设计规范](docs/DESIGN.md)、[素材规范](docs/ASSETS.md)、[评分说明](docs/scoring.md)、[端侧 AI](docs/AI.md)、[ASR](docs/ASR.md) 与 [信息架构](docs/INFORMATION_ARCHITECTURE.md)。

## 测试

```bash
flutter analyze --no-fatal-infos
flutter test --no-pub
python tools/content_build.py --check
```

当前快照：静态分析无问题；全量测试 **721 passed / 1 skipped / 0 failed**（跳过项为需显式开启的在线模型测试）；内容校验 0 错误、2 条沿用基础包的货币口径提醒。测试覆盖内容与校验、课程与闯关、音频评分、模型状态、更新流程、三语界面、响应式布局及关键交互。

## 目录结构

```text
.
├── lib/                    # Flutter 应用源码（audio / content / core / design / features）
├── assets/                 # 课程 JSON、示范音、图片与离线字体
├── content/                # 内容源、增补内容与校验报告
├── tools/                  # 内容、音频、图片与运行时的构建 / 校验脚本
├── test/                   # 单元、组件、布局与内容测试
├── web/                    # Web 入口、下载页、音频桥与产品截图
├── android/ · windows/     # 平台工程与打包配置
├── docs/                   # 设计、内容、素材、发布等说明与发布说明
├── .github/workflows/      # CI、GitHub Pages 与 Release 发布流水线
├── CHANGELOG.md            # 版本历史
└── LICENSE
```

## 贡献与反馈

- **内容问题**：请附内容 ID（如 `gd.klcc`、`dlg.room`）与建议修改。
- **界面、录音或评分问题**：请注明平台、版本、设备或浏览器、复现步骤、期望结果与实际结果。
- **代码或文档贡献**：Fork 后从主分支开发，提交前运行分析、测试与内容校验。

欢迎通过 [GitHub Issues](https://github.com/Tsi-K/lvyu/issues) 反馈。版本历史与各版本说明见 [CHANGELOG](CHANGELOG.md) 与 [docs/](docs/)；发布流程见 [发布说明](docs/PUBLISH.md)。

## 许可与致谢

- 项目代码以 [MIT License](LICENSE) 开源。
- 72 张课程配图来自 Wikimedia Commons（CC0 / CC BY / CC BY-SA），出处与许可见 [图片许可](docs/IMAGE_CREDITS.md) 与 [v0.9.3 新增图片](docs/IMAGE_CREDITS_V093.md)。
- 示范音为合成演示内容；第三方素材与运行时归各自权利人所有。
- **项目来源：华中科技大学《中文教材与教学资源》课程项目。**
