# 旅语 Luyu — 职业中文学习 App（框架版）

> 面向马来西亚文旅一线从业者（导游 / 领队、酒店前台与客房、民宿、景点讲解、餐饮、免税零售）的**职业中文**学习应用。
> 设计系统、四个学习板块（642 条内容）、723 条示范音、本机跟读打分与发布流水线都已就位；仓库里是能直接装、直接用的成品，不是演示稿。

<p align="center">
  <a href="https://github.com/Tsi-K/luyu/actions/workflows/flutter.yml"><img src="https://github.com/Tsi-K/luyu/actions/workflows/flutter.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/Tsi-K/luyu/releases"><img src="https://img.shields.io/github/v/release/Tsi-K/luyu?label=release" alt="Release"></a>
  <img src="https://img.shields.io/badge/Flutter-3.50.1-02569B?logo=flutter" alt="Flutter">
  <img src="https://img.shields.io/badge/platforms-Web%20%C2%B7%20Android%20%C2%B7%20Windows-2F6F66" alt="platforms">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-2F6F66" alt="MIT"></a>
</p>

<p align="center">
  <a href="https://tsi-k.github.io/luyu/">在线体验（Web 版）</a> ·
  <a href="https://github.com/Tsi-K/luyu/releases">下载安装包</a> ·
  <a href="docs/screenshots/">页面截图</a> ·
  <a href="docs/CONTENT.md">内容管线</a>
</p>

<p align="center">
  <img src="docs/screenshots/desktop-frame.png" alt="旅语 App 预览（桌面端自动收进手机框）" width="860">
</p>

<p align="center">
  <img src="docs/screenshots/home.png" width="228" alt="首页：四个学习板块">
  <img src="docs/screenshots/board-expressions.png" width="228" alt="常用表达：按场景分组">
  <img src="docs/screenshots/detail-guide.png" width="228" alt="讲解稿：拼音 + 逐句">
</p>

---

## 0. 直接下载用

不想跑代码？直接打开 **[下载页 https://tsi-k.github.io/luyu/download.html](https://tsi-k.github.io/luyu/download.html)**，按你的设备点一个大按钮就行。也可以在下面挑：

| 平台 | 一键下载 | 怎么用 |
| --- | --- | --- |
| **Windows** | **[↓ luyu-windows.zip](https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows.zip)** | 解压到任意文件夹，双击里面的 `luyu.exe`。免安装、不写注册表；首次打开若被 SmartScreen 拦，点「更多信息 → 仍要运行」 |
| **Android** | **[↓ luyu-android.apk](https://github.com/Tsi-K/luyu/releases/latest/download/luyu-android.apk)** | 手机上点开下载，允许「安装未知应用」，装完即用 |
| **网页** | **[直接打开在线版](https://tsi-k.github.io/luyu/)** | 浏览器里全功能可用（跟读打分、示范音都在本机跑，不上传）。下载 `luyu-web.zip` 需要本地起服务（`python -m http.server`），双击 `index.html` 打不开是浏览器安全限制 |

> 上面三个链接永远指向**最新一次 Release**，不用每次回来找版本号。

## 1. 它现在能做什么

| 能力 | 状态 | 说明 |
| --- | --- | --- |
| 引导页（价值说明 + 岗位/等级/目标） | ✅ | 3 页价值卡 + 1 页设置（含界面语言切换），选完直接进主框架 |
| 首页（今日任务 + 四个板块入口） | ✅ | 四宫格进入 常用表达 / 导览讲解 / 情景对话 / 口语闯关，任务可勾选 |
| 四板块内容浏览 | ✅ | 内容来自真实课本数据（642 条，见 1.1），不是假数据 |
| 内容详情页 | ✅ | 讲解稿逐句（拼音/英/马、生词命中）、对话逐回合（一问多答并列）、表达同类句 |
| 口语闯关 | ✅ | 参考时长按题型保底（随机问答 ≥10s、讲解练习 ≥45s、行程规划 ≥90s）并按示例答案语速估算 + 真实录音与回放 + 本机语音识别文字（仅参考，不参与评分）+ 自动本机参考分（时长 / 流利 / 声音稳定）、示例答案与参考答案并列展示 |
| 口语训练台 | ✅ | 随机问答 / 讲解练习 / 行程规划三页：录音回放条（开始/结束/回放/再录，同步显示识别文字）、示范音、内容 / 语言 / 流利三项自评保留、四线行程骨架（见 6 节 2.4） |
| 场景课列表 | ✅ | 读 `dialogue.json` 的 12 组情景对话（问路/付款/时间/点餐/入住/房间/餐饮/购物/接机/打车/就医/银行）× 等级与主题筛选 + 搜索，点开即逐句听 |
| 岗位场景 | ✅ | 四个岗位视角（导游领队/酒店民宿/餐厅零售/应急生活）各 3 个真实工作场景，点开即进入对应情景对话 |
| 情景对话详情 | ✅ | 一问多答分列、拼音可隐藏、逐句示范音、重点句与译文 |
| 进度 / 我的 / 设置 | ✅ | 流程完整；进度与我的连真实学习记录，设置含语言、配色主题、显示拼音、语速、字号、语音识别与重置 |
| 字号与语音识别设置 | ✅ | 设置 → 阅读：标准 / 大字 / 特大（1.0 / 1.12 / 1.25）三档，带预览并即时作用于全局；设置 → 语音：识别文字开关、按平台说明、一键检测本机识别服务是否可用，不可用时自动退回「只录音 + 回放」 |
| 四套配色 × 明暗双主题 | ✅ | 海岸绿松 / 暖砂陶土 / 槟城靛蓝 / 扶桑玫红，均可配浅色或深色；全部颜色与阴影来自 tokens，逐组件手工适配 |
| 桌面响应式外壳 | ✅ | 视口 ≥600 时整个应用（含弹层）收进 420 宽手机框，<600 全屏 |
| 三语混排 | ✅ | 中文为主轴，英文/马来文为辅助释义，字号与行高按非母语阅读调校；引导页与设置可切换界面语言 |
| 三语对照 | ✅ | 讲解逐句、对话气泡、表达与口语题头都带英文与马来文对照（由内置译文表回填，机翻待校对） |
| 拼音标注 | ✅ | 拼音随句保留标点，原文里的数字（`452`、`RM 35`）在拼音中原样保留 |
| 生词本收录 | ✅ | 300 词 HSK 1–2 词表；生词卡顶部「收录词语」可从全词表搜索并收录，已收录不重复 |
| 间隔重复复习 | ✅ | 收录的词按 1/2/4/7 天间隔排期，忘了回到第 0 级；词本顶栏「开始复习 N」进入复习模式并持久化进度 |
| 引导记忆 | ✅ | 引导页完成即记住，下次启动直接进主框架（存储不可用时退回重新展示） |
| 学习档案 | ✅ | 我的 → 学习档案：称呼 / 城市 / 水平，只存本机（Web localStorage / 原生 shared_preferences） |
| 检查更新 | ✅ | 读 GitHub Releases 最新版本；Android 给 APK 直链、Windows 给 zip 直链，网页版提示刷新 |
| 持久化 | ✅ | 学习档案、设置与全部学习记录（完成项／跟读最佳分／口语参考分／生词）写入本机，设置页可重置 |
| 示范音 | ✅ | 723 条预制 mp3（TTS 演示版，12.6 MB），讲解句/对话/表达点句即播；Web 走 `luyu_audio.js`，Android 走 `audioplayers` + `flutter_tts` 兜底 |
| 跟读评分 | ✅ 本机 | Web（PCM 采集）与 Android / Windows（WAV 录音）录完即在本机打分：发音 / 完整 / 流利 + 逐音节条，723 条示范音按原文自动匹配；口语闯关可用本机语音识别显示文字（仅参考、不参与评分），按「时长 / 流利 / 稳定」估算本机参考分；所有录音都可回放，只在本机，不上传 |
| 内容管线 | ✅ | docx → Excel → JSON 可重复构建，642 条内容 0 错误（2 条警告为换汇语境货币提醒）；`tools/import_v03.py` 可幂等导入分批语料，见 `docs/CONTENT.md` |

### 1.1 内容从哪里来（docx → xlsx → JSON）

课本原始内容在 `04_作业文档/APP内容开发.docx`。仓库内不手改 JSON，而是走一条可重复执行的三步管线：

```bash
# ① Word → 表格（结构化、可人工校对，跑完用 Excel 打开核对）
python tools/migrate_docx.py      # 产物：content/source/luyu_content.xlsx（7 张表）

# ② 表格 → App 直接读取的 JSON 包（同时产出校验报告）
python tools/content_build.py     # 产物：assets/content/*.json + content/report/content_report.md

# ③ 只校验不写文件（CI 可用）
python tools/content_build.py --check
```

构建结果（当前 xlsx）：**642 条内容、0 错误、2 条警告**（新增语料由 `python tools/import_v03.py` 幂等合入 xlsx 后重建）。63 条口语任务的示例答案均已补齐，参考时长按答案字数估算；仅剩 2 条换汇语境的「人民币」货币提醒（见报告），英文与马来文对照由 `content/source/translations_en.json` / `translations_ms.json` 按中文回填（机翻，待校对）。
报告在 `content/report/content_report.md`，`content/source/README.md` 说明表格每列的写法。

> 内容 ID 是跨版本契约（`exp.polite.001`、`gd.klcc.03`、`dlg.payment.02`、`qa.011`、`vocab.v021`），
> 改文案可以，改 ID 会让学习记录对不上。规则由 `lib/content/content_schema.dart` 定义，
> `flutter test` 里的 schema 测试会拦住不合规的 ID。
>
> 讲解专题的 10 张配图与 12 张情景对话场景配图（共 22 张）来自 Wikimedia Commons（另有 14 篇新讲解待补配图，见 `MATERIALS.md`），逐张出处、作者与许可见 `docs/IMAGE_CREDITS.md`；
> 跟读评分的口径与限制见 `docs/scoring.md`（练习参考分，不是考试分）。

---

## 2. 运行与构建

> 本工程主体是**手写**的（未使用 `flutter create`）：`lib/`、`web/`、`android/` 均为手写文本配置；
> `windows/` 由 `flutter create --platforms=windows` 生成后改过窗口尺寸；`ios/` 缺 Xcode 工程文件（见下方说明）。

```bash
# 0. 环境：Flutter 3.19+ / Dart 3.3+（stable）
flutter --version

# 1. 取依赖（本工程零第三方运行时依赖）
flutter pub get

# 2. 跑起来
flutter run -d chrome        # Web（最快看效果，支持鼠标拖拽滚动）
flutter run -d windows       # Windows 桌面（需 VS2022 + C++ 负载；本机还需开启「开发者模式」以支持插件符号链接）
flutter run -d android       # 真机/模拟器
flutter run -d ios           # 需先执行下一步

# 3. iOS：首次需要生成 Xcode 工程（Flutter 官方也建议如此初始化）
flutter create --platforms=ios --project-name luyu .
#    该命令只补 ios/Runner.xcodeproj 与资源目录，不会覆盖 lib/ 与 pubspec.yaml
flutter run -d ios

# 4. 检查与构建
flutter analyze
flutter test
flutter build web --release
flutter build apk --release
flutter build windows --release
#    Windows 产物在 build\windows\x64\runner\Release\，
#    exe 依赖同目录的 data\ 与 dll，分发时整目录打包，不能只发 exe。
#    本机无 Visual Studio 时该命令会报 "Unable to find suitable Visual Studio toolchain"，
#    此时用下面的 GitHub Actions 出包（windows-latest 自带工具链）。
```

### GitHub Actions

`.github/workflows/flutter.yml` 已经能出三种安装包，无需本地工具链：

| 触发 | 动作 |
| --- | --- |
| push main / PR | `flutter analyze` + `flutter test` + `flutter build web` |
| push main | 通过后自动部署 GitHub Pages 在线版（需在仓库设置里把 Pages 来源选成 Actions） |
| push tag `v*` | 额外构建 Windows exe 与 Android APK，自动创建 Release 并附三个安装包 |

打 tag 即发布：`git tag -a v0.3.0 -m "v0.3.0" && git push origin v0.3.0`。
第一次配置（Pages / Actions 权限 / 凭据）的完整步骤见 [docs/PUBLISH.md](docs/PUBLISH.md)。

---

## 3. 依赖策略（为什么这么少）

```yaml
dependencies:
  flutter: { sdk: flutter }
dev_dependencies:
  flutter_test: { sdk: flutter }
```

- **零第三方运行时依赖**。状态管理用 Flutter 自带的 `InheritedNotifier` + `ChangeNotifier`，
  路由用 Navigator 1.0 + 集中式工厂方法，图标用 Material Icons，字体用系统字体栈。
- 理由：① 面向东南亚中低端 Android 机型，包体与冷启动直接影响留存；② 首版是框架，
  依赖越少越不容易在半年后因版本漂移而编译不过；③ 没有网络层，也就不需要 dio/http；
  ④ 不引入 `flutter_lints`，用 `analysis_options.yaml` 内联严格规则，少一个 pub 依赖。
- **什么时候该加依赖**：需要本地持久化时加 `shared_preferences`；需要音频时加 `just_audio`（或
  `audioplayers`）；需要真实账号时加 `firebase_auth`。这些都在路线图里排好了。

### 状态管理的选择

| 方案 | 结论 |
| --- | --- |
| Provider / Riverpod | 成熟，但首版要额外依赖 + 心智成本 |
| Bloc | 对这个体量过重（9 个页面、2 个控制器） |
| **InheritedNotifier + ChangeNotifier（本工程）** | ✅ 零依赖、可测试、`context.settings` / `context.learning` 读起来像全局工具，替换成 Riverpod 时只需改 `AppScope` 一处 |

两个控制器职责明确、互不依赖：

- `SettingsController`：语言、主题模式（`ThemeMode`），变更即通知 `MaterialApp` 重建。
- `LearningController`：任务 / 场景 / 生词 / 小测结果，全部以 `Set` 与 `Map` 持有，派生值（今日进度、
  周时长、连续天数、掌握度）都是 getter，不存冗余状态。

---

## 4. 目录结构

```
app-dev/
├── analysis_options.yaml        # 严格但可落地的 lint（未引 flutter_lints）
├── pubspec.yaml                 # 只有 flutter + flutter_test
├── LICENSE                      # MIT
├── MATERIALS.md                 # 待补素材清单（插画 / 音频 / 头像 / 字体授权）
├── docs/
│   ├── DESIGN.md                # 设计规范：色彩 / 字体 / 间距 / 圆角 / 动效的取值与理由
│   ├── ASSETS.md                # 素材接入：目录、命名规范、替换步骤、验收清单
│   └── screenshots/             # 页面截图（深色主题，416×748）
├── content/
│   ├── source/luyu_content.xlsx # 课本结构化表格（改内容的唯一入口）
│   ├── source/raw.json          # 迁移中间产物
│   └── report/content_report.md # 最新一次构建的校验报告
├── tools/
│   ├── migrate_docx.py          # Word → xlsx
│   └── content_build.py         # xlsx → assets/content/*.json（+ 校验）
├── README.md
├── .github/workflows/flutter.yml
├── android/                     # Gradle 配置 + 矢量占位图标 + 启动底色
├── ios/                         # AppDelegate / Info.plist / Podfile（.xcodeproj 需 flutter create 生成）
├── web/                         # index.html（含首屏骨架）+ manifest.json
└── lib/
    ├── main.dart                # runApp(LuyuApp())
    ├── app.dart                 # MaterialApp + 主题 + AppScope + ContentScope 注入
    ├── content/                 # 内容层：契约、模型、校验、拼音体检、报告、加载器
    │   ├── content_schema.dart  # 版本号 / 板块与题型枚举 / 等级 / ID 与路径正则
    │   ├── content_models.dart  # ContentBundle 及 6 个板块模型（typed）
    │   ├── content_validator.dart  # E_* 错误 / W_* 警告（构建期与测试共用）
    │   ├── pinyin_check.dart    # 音节数 vs 汉字数体检
    │   └── content_repository.dart # rootBundle 读 assets/content/*.json
    ├── core/                    # 与 UI 无关的内核层
    │   ├── app_scope.dart       # InheritedNotifier + 两个 Controller + context 扩展
    │   ├── app_language.dart    # zh / en / ms
    │   ├── strings.dart         # 三语文案表（中文为主轴）
    │   ├── router.dart          # 集中式路由（Navigator 1.0）
    │   └── glyphs.dart          # 语义 → 图标的唯一映射
    ├── data/                    # 后续替换真实内容只改这里
    │   ├── models.dart          # Role / Scene / Vocab / QuizQuestion / TaskItem / QuizResult
    │   └── mock_data.dart       # 全部假数据（11 场景 / 33 词 / 20 题 / 今日任务）
    ├── design/                  # 设计系统
    │   ├── tokens.dart          # 色彩 / 间距 / 圆角 / 字阶 / 阴影 / 动效 + AppTheme
    │   └── widgets/             # 13 个基础组件（见下）
    └── features/                # 页面（每个功能一个目录）
        ├── onboarding/  shell/  home/  board/  detail/  oral/
        ├── courses/  lesson/  vocab/  quiz/  progress/
        └── profile/  settings/
```

### 设计系统组件清单（`lib/design/widgets/`）

`app_button.dart`（AppButton 5 变体 2 尺寸 / AppIconButton）· `app_card.dart`（AppCard 三色阶 + 阴影分级 / AppRule）·
`app_tag.dart`（AppTag 6 色调 / AppChoiceChip）· `app_progress.dart`（AppProgressBar / AppProgressRing）·
`app_list_tile.dart`（AppListTile / AppTileGlyph）· `app_dialog.dart`（AppDialog + showAppToast）·
`app_empty_state.dart` · `app_loading.dart`（AppSpinner / AppSkeleton / AppSkeletonList）·
`app_chrome.dart`（AppTopBar / AppBottomNav）· `section_header.dart`（+ MetricBlock）·
`placeholders.dart`（BrandMark / SceneCover / AvatarMark：全部代码绘制，无位图）·
`app_frame.dart`（ContentFrame / AppScrollView）· `app_device_frame.dart`（桌面端手机框外壳）。

---

## 5. 设计决策

> 完整的取值表（每个色值、字号、行高、时长、对比度实测）与取舍理由见
> [docs/DESIGN.md](docs/DESIGN.md)；本节只讲「为什么是这个方向」。

### 5.1 色彩：绿松石（terturquoise）+ 暖砂，而不是「热带插画绿」

| Token | 浅色 | 深色 | 用途 |
| --- | --- | --- | --- |
| `primary` | `#0F6F6B` | `#4FBDB2` | 品牌主色：海风绿松石，压饱和度，避免廉价荧光 |
| `primarySoft` | `#E4F1EE` | `#16302D` | 选中态、标签底 |
| `accent` | `#D97D4E` | `#E59A6E` | 强调：蜡染里的赭红，只用于「连续天数 / 待办」等少量点 |
| `clay` | `#A85B3C` | `#C97C5C` | 次级强调，用于引语与笔记竖线 |
| `canvas` | `#FBF7F0` | `#101614` | 暖白纸感 / 近黑墨绿，不是纯白纯黑 |
| `surface` | `#FFFFFF` | `#18201D` | 卡片 |
| `ink` | `#1F2A28` | `#EAF0EC` | 正文（对比度 ≥ 12:1） |

- **不用纯白与纯黑**：纸感暖白 + 墨绿黑，长时间阅读更不刺眼，也更接近「旅行手册」的材质。
- **单一强调色**：赭红只出现在「需要你注意」的地方（连续天数、未完成、危险操作），不做装饰。
- **语义色克制**：`success #2F7D5D`、`warning #B4762A`、`danger #B24A3A` 都压过饱和度，深色下提亮一档。
- 明暗两套是**分别手调**的，不是简单反相：深色下主色提亮到 `#4FBDB2` 并用 `#16302D` 做 soft 底，避免大面积高饱和。

### 5.2 排版：为非母语读者调的四个数字

| 场景 | 字号 | 行高 | 说明 |
| --- | --- | --- | --- |
| 正文 / 对话 | 16.5–19 px | **1.75** | 中英马混排时，拉丁字母与汉字基线差异大，行高窄了会「挤」 |
| 卡片标题 | 17–20 px | 1.45 | |
| 小标题 / 标签 | 12–13 px | 1.3 + `letterSpacing 0.6–1.4` | 小字号配字间距，中文也不糊 |
| 展示数字（成绩/指标） | 32–44 px | 1.0 | 用 w600，不用 w700（重了显廉价） |

- 字族：系统栈（iOS 的 SF/PingFang、Android 的 Roboto/Noto Sans SC）。**首版不引字体文件**，
  因为中文字体动辄 4–8 MB；正式版计划只嵌一个可变字重子集（见 `MATERIALS.md`）。
- 汉字不加字间距，拉丁字母在 ≤13px 时加 0.4–1.4 的字间距 —— 这是三语混排最容易忽略的一致性细节。

### 5.3 间距与形状：8pt 栅格 + 两层圆角

- 间距 scale：`2 4 8 12 16 20 24 32 40 56 72`，页面左右 `page = 20`，区块之间 `section = 28`。
- 圆角：**卡片类 14–20，控件类 6–10，胶囊 999**。大卡片用大圆角，避免「什么都是 12」的工具感。
- 阴影：两档（`soft` / `raised`），深色下自动换成低透明度 + 大扩散，因为黑色阴影在深底上不可见。
- 动效：`instant 90ms` / `fast 140ms` / `base 220ms` / `slow 340ms` / `page 380ms`，
  曲线 `easeOutCubic`（进场）、`easeInOutCubic`（状态）、`easeOutBack`（翻牌/弹层）。
  **不进场的元素不加动画**，避免「到处在动」的廉价感。

### 5.4 视觉母题：蜡染纹样做「分母」，不做「贴图」

页面里没有外链图片。封面、品牌标记、头像全部是 `CustomPainter` 画的：
同心弧线（蜡染的 cap 纹）、斜向细纹（编织）、半透明色块。它们只做**底纹**，
不抢文字的层级；换真实插画时替换 `SceneCover` 的 builder 即可（见第 7 节）。

---

## 6. 页面清单与截图

| # | 页面 | 文件 | 截图 |
| --- | --- | --- | --- |
| 1 | 启动引导 | `lib/features/onboarding/onboarding_page.dart` | `docs/screenshots/onboarding.png` |
| 2 | 首页 | `lib/features/home/home_page.dart` | `docs/screenshots/home.png` |
| 2.1 | 四板块内容浏览 | `lib/features/board/board_page.dart`（入口 `board_grid_page.dart`） | `docs/screenshots/board-expressions.png`、`dialogue-board.png`、`oral-board.png` |
| 2.2 | 内容详情（讲解 / 对话 / 表达） | `lib/features/detail/content_detail_page.dart` | `docs/screenshots/detail-guide.png`、`dialogue.png` |
| 2.3 | 口语闯关 | `lib/features/oral/oral_task_page.dart` | `docs/screenshots/oral-practice.png` |
| 3 | 场景课程列表（示例课） | `lib/features/courses/courses_page.dart` | `docs/screenshots/courses.png` |
| 5 | 生词卡 | `lib/features/vocab/vocab_page.dart` | `docs/screenshots/vocab.png` |
| 7 | 学习进度 | `lib/features/progress/progress_page.dart` | `docs/screenshots/progress.png` |
| 8 | 我的 | `lib/features/profile/profile_page.dart` | `docs/screenshots/profile.png` |
| 9 | 设置 | `lib/features/settings/settings_page.dart` | `docs/screenshots/settings.png` |
| 2.4 | 口语训练台 | `lib/features/practice/random_qa_page.dart`、`guide_practice_page.dart`、`itinerary_page.dart` | `docs/screenshots/practice-qa.png`、`practice-guide.png`、`practice-itinerary.png` |

口语训练台的三页共用 `lib/features/practice/widgets/practice_recorder.dart`（开始 / 结束 / 回放 / 再录，识别文字仅参考；`speech_to_text` 在 Web / Android 走系统识别，不可用时提示并只录音）与 `AnswerReveal`（示例答案 / 参考答案折叠）；跟读条 `follow_read_bar.dart`（示范音 / 录音 / 回放 / 本机对照打分）留在词语与短句训练：生词卡与表达详情。Web 端由 `web/luyu_audio.js` 提供 TTS 与录音，Android / Windows 由 `lib/audio/audio_platform_native.dart` 提供（`record` + `audioplayers` + `flutter_tts`）；路由切换时 `AudioRouteObserver` 立即停掉所有播放。

截图取自真实构建（`flutter build web --release` 后在 1280×800 视口实点各页面截取，
深色主题）：框内是 420 × 752 的手机屏，框外是品牌底色。视口窄于 600 时不出现手机框、
整屏铺满 —— 这一档由 `test/layout_test.dart` 的 414×896 用例守着（连同两档都不能有
`RenderFlex overflow`）。`courses` 仍是示例课时代截的，内容页以 `board-expressions` / `detail-guide` / `oral-practice` 为准。

![首页（1280×800，桌面端手机框）](docs/screenshots/home.png)

---

## 7. 素材替换指南

| 想替换 | 改哪里 | 怎么改 |
| --- | --- | --- |
| 课本内容（表达/讲解/对话/口语） | `content/source/luyu_content.xlsx` | 改表格后跑 1.1 的两条命令；不要直接改 `assets/content/*.json` |
| 场景封面插画 | `lib/design/widgets/placeholders.dart` 的 `SceneCover` | 用 `Image.asset` 包一层，`tone` 保留作为无图时的兜底 |
| 品牌标记 | 同上，`BrandMark` | 换成 SVG/PNG，注意 44×44 视觉重心 |
| 头像 | 同上，`AvatarMark` | 接真实头像 URL 时用 `CircleAvatar` + `NetworkImage`（届时放开 `pubspec` 的 http 缓存策略） |
| 界面文案 | `lib/core/strings.dart` | 键值表 `key: [中文, English, BM]`，三语齐了才算完成（内容数据的三语在 xlsx 里） |
| 示例课程 | `lib/data/mock_data.dart` | 只影响「场景课」占位链路；真实学习内容走 `assets/content/` |
| 配色 | `lib/design/tokens.dart` 的 `_light` / `_dark` 两个 `AppPalette` | 改一处，全应用生效；改完记得看深色对比度 |
| 图标 | `lib/core/glyphs.dart` | 语义 → IconData 的单点映射，页面里不直接写 `Icons.*` |

---

## 8. 路线图

**v0.2 — 让它有声音**
- [x] 浏览器端示范音（TTS）与录音回放（MediaRecorder），逐句跟读 + 本机打分（MFCC + DTW）
- [x] 移动端接 `just_audio` / `record`，把同一套 `RecorderPort` / `SpeechPlayer` 换成真实实现
- [x] 真实配音入库（演示版）：723 条由 Edge TTS 合成并登记进 `media.json`，`tools/tts_build.py` 可一键重跑
- [ ] 把演示音换成真人 / Azure 神经音（1.0 前维持 TTS 演示版，换音流程见 `MATERIALS.md` 第 2 节）
- [x] `shared_preferences` 启用（学习档案、设置与练习记录持久化）

**v0.3 — 让它有内容**
- [x] 真实课本内容入库：`assets/content/` JSON 包 + `tools/` 构建管线（642 条）
- [x] 内容扩容：讲解 24 篇 129 句、对话 12 场景 60 回合、口语 63 题、词表 300 词
- [x] 英文与马来文对照已由 `translations_en.json` / `translations_ms.json` 回填（机翻）；后续人工校对即可
- [x] 示例答案补齐（63 条口语任务；仍待教研人工定稿）
- [x] 口语练习的录音与回放（Web / Android / Windows 已完成）
- [x] HSK 1–2 词表对齐，生词卡按间隔重复（SRS）排期
- [x] 每个岗位 3 个真实工作场景（导游接机、前台入住、餐厅点单）

**v0.4 — 让它有反馈**
- [x] 本机跟读练习分（`lib/audio/scoring/`，MFCC + DTW，见 `docs/scoring.md`）
- [ ] 云端评测：按 `docs/plans/v0.2.0-follow-scoring.md` 作为可选开关，接入前不虚构精度
- [ ] 周报：本周场景完成、易错词、连续天数
- [ ] 离线包下载（按岗位/城市）

**工程向**
- [ ] `flutter_lints` + 更严格的 CI（`flutter test`、格式检查）
- [ ] 快照测试（golden）覆盖 9 个页面 × 明暗主题
- [ ] 国际化改用 `flutter_localizations` + ARB（当前 `Strings` 表可平滑迁移）

---

## 9. 已知限制

- **iOS 缺 `Runner.xcodeproj`**：二进制/工程文件无法手写，需执行一次 `flutter create --platforms=ios .`（README 第 2 节）。
- **Android 缺 `gradle-wrapper.jar`**：同理，`flutter build apk` 前由 Gradle 自动补齐，或执行一次 `flutter create --platforms=android .`。
- **Windows 音频依赖系统解码与 TTS**：示范音用 `audioplayers` 播 mp3，朗读走系统 `flutter_tts`；极精简的 Windows 镜像若缺 Media Foundation 组件，播放会静默失败并回退为文字提示。
- **Windows 本机构建需开启「开发者模式」**：`flutter build windows` 要创建插件符号链接，否则报 `Building with plugins requires symlink support`；CI 的 windows-latest 不受影响。
- **示范音是 TTS 演示版**：723 条 Edge TTS，仅供内测；正式发布前按 `MATERIALS.md` 第 2 节换真人或 Azure 音。
- **内容仍有待补**：63 条口语任务示例答案已补齐（编辑整理，仍待教研人工定稿）；英文与马来文对照由内置译文表回填（机翻），尚未经人工校对；口语闯关可用本机语音识别显示文字但不参与评分（依赖系统识别包，不可用时降级为仅录音）；跟读按参考音做本机对照分，口语闯关按语音时长、停顿时长与音量稳定性估算本机参考分；14 篇新讲解暂无专题配图；情景对话已配 12 张场景图，其他列表/卡片仍有图标位置。
- **讲解覆盖**：22 个景点 + 美食 + 手工艺 + 服务类共 24 篇（含槟城、马六甲、沙巴、砂拉越、吉兰丹、登嘉楼等）；医院/药房/银行等生活场景已作为情景对话入库，但讲解尚未覆盖全部州属。
- **动态字号仅三档**：设置 → 阅读提供 1.0 / 1.12 / 1.25 三档并即时生效，尚未跑 `MediaQuery.textScaler` 极端值或系统级无障碍字号。

---

## 10. 许可

MIT © 2026 Luyu Project Contributors。详见 [LICENSE](LICENSE)。
素材（字体、插画、配音）授权情况见 [MATERIALS.md](MATERIALS.md)。
