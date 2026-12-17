# 旅语 Luyu — 职业中文学习 App

> 面向马来西亚文旅一线从业者的**职业中文**学习应用：导游与领队、酒店前台与客房、民宿、景点讲解、餐饮、免税零售。
> 从一句高频口语出发，讲成一段导览、放进一个工作场景，最后在口语闯关里说出来。内容、示范音、跟读评分与学习记录都在本机完成。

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
  <img src="docs/screenshots/desktop-home.png" alt="旅语桌面版首页：左侧导航栏与两栏学习内容" width="860">
</p>

<p align="center">
  <img src="docs/screenshots/home.png" width="228" alt="首页：今天从一句话开始">
  <img src="docs/screenshots/board-expressions.png" width="228" alt="常用表达：按场景分组">
  <img src="docs/screenshots/detail-guide.png" width="228" alt="讲解稿：拼音 + 逐句">
</p>

<p align="center">
  <img src="docs/screenshots/onboarding.png" width="170" alt="引导页：先选岗位与等级">
  <img src="docs/screenshots/profile.png" width="170" alt="我的：岗位与等级一目了然">
  <img src="docs/screenshots/role-phrases.png" width="170" alt="岗位短句：按等级分组，可听可跟读">
  <img src="docs/screenshots/level-guide.png" width="170" alt="等级标准：Pre-A1 / A1 / A2 能做什么">
</p>

---

## 0. 直接下载用

不想跑代码？打开 **[下载页](https://tsi-k.github.io/luyu/download.html)**，按设备点一个大按钮。也可以直接点下面的固定链接（永远指向最新 Release）：

| 平台 | 一键下载 | 怎么用 |
| --- | --- | --- |
| **Windows** | **[↓ luyu-windows-setup.exe](https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows-setup.exe)** | 安装版（推荐）：双击安装，默认装在当前用户目录，可创建开始菜单 / 桌面快捷方式。也可以下载 **[免安装版 luyu-windows.zip](https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows.zip)**，解压后双击 `luyu.exe`；首次打开若被 SmartScreen 拦，点「更多信息 → 仍要运行」 |
| **Android** | **[↓ luyu-android.apk](https://github.com/Tsi-K/luyu/releases/latest/download/luyu-android.apk)** | 手机上点开下载，允许「安装未知应用」，装完即用 |
| **网页** | **[直接打开在线版](https://tsi-k.github.io/luyu/)** | 示范音、录音、跟读打分都在本机跑，不上传；若开启「识别文字」，浏览器语音服务通常需要联网（见下方隐私说明）。`luyu-web.zip` 需在解压目录起静态服务（如 `python -m http.server`），双击 `index.html` 打不开是浏览器安全限制 |

## 1. 它为谁做、做成了什么

**使用者是谁**：在马来西亚带团、接待入住、讲解景点、上菜点单、推荐商品的一线人员。多数人的中文够用但不熟练，需要在真实工作里「敢开口」；学习时间碎、设备性能一般，也不想被一套打卡游戏绑住。

**做成什么样**：

- **一条能走通的学习路线**：首页不再把四个模块摆成并列的四宫格，而是给出一条「从一句，到开口」的路线——学一句（常用表达）→ 讲一段（导览讲解）→ 进场景（情景对话）→ 开口闯关（口语闯关）。每个板块列表底部和详情页都会给出下一步的去处，例如学完「入住」表达可去同名情景对话，讲完国油双峰塔可以去练对应的口语题；口语题也会标明「这一题来自讲解」并链接回去。
- **首页先给今天能做的三件小事**：基于当前岗位推荐「今日开口一句」，可直接听示范、跟读、进入关联板块；接着是学习路线、口语训练台、场景推荐和今日学习记录。
- **引导信息真的会留在首页**：引导页选的岗位、输入水平、每日目标会持久化，首页按岗位调整开口句和表达分组顺序，今日学习卡以每日目标为分母。
- **等级看得懂，岗位改得了**：源数据里的 `A0` 统一显示为 `Pre-A1 · 起步`，A1 / A2 为入门 / 基础；引导页与学习档案都可查看「等级标准」、随时改岗位与水平。个人页的「岗位短句」按该岗位 6 句话（Pre-A1 / A1 / A2 各 2 句）可听、可跟读；7 个岗位共 42 句，全部配好示范音。
- **四套配色主题 × 明暗双主题**：海岸绿松 / 暖砂陶土 / 槟城靛蓝 / 扶桑玫红，全部可配浅色或深色；颜色、阴影与圆角来自设计 token，不散落硬编码。
- **三语混排**：中文为主轴，英文与马来文为辅助释义；拼音随句保留标点与数字；界面可在引导页与设置里切换语言。
- **本机优先**：没有账号、后端与上传。学习档案、设置、进度、生词和 SRS 排期全部存在本机（Web 为 `localStorage`，原生为 `shared_preferences`）；录音只在本机用于评分与回放。应用主动联网仅用于「检查更新」读取 GitHub Releases 和点击下载链接；若你在「设置 → 语音」开启「识别文字」，该段语音会交给设备/浏览器的系统语音服务转写（Chrome / Edge 网页版通常需要联网，可能由浏览器厂商处理音频），关闭后仍可正常录音、回放与自评。识别文字不参与评分，也不写入学习记录。

### 1.1 现在能做什么

| 能力 | 状态 | 说明 |
| --- | --- | --- |
| 引导页 | ✅ | 3 页价值卡 + 1 页设置（岗位 / 水平 / 每日目标 / 界面语言）；等级可展开标准说明；完成即进入首页并记住选择 |
| 首页 | ✅ | 品牌刊头、日期与问候、继续上次的课、「今日开口一句」、按你的岗位（岗位短句卡）、四步学习路线、口语训练台、场景推荐、今日学习与近七日记录 |
| 四个学习板块 | ✅ | 常用表达 / 导览讲解 / 情景对话 / 口语闯关；板块页有整幅头图、学习进度、导语和按语义分组的列表 |
| 岗位短句 | ✅ | 7 个岗位各 6 句（Pre-A1 / A1 / A2 各 2 句），并入常用表达，共用播放 / 跟读 / 记录；个人页「岗位短句」与首页推荐进入 |
| 内容规模 | ✅ | 384 条板块内容 + 300 词词表：132 句表达（9 个通用组 + 7 个岗位组）、24 篇讲解（129 句）、12 场景对话（60 回合，44 组一问多答）、63 道口语题（40 随机问答 / 20 讲解练习 / 3 行程规划）、300 词 HSK 1–2 词表；765 条示范音（约 15 MB）；22 张授权照片（10 张讲解 + 12 张情景） |
| 内容详情 | ✅ | 讲解稿逐句（拼音 / 英 / 马、生词命中、逐句播放）、对话逐回合（一问多答并列）、表达同类句；表达与词语的 Hero 只保留一个「听一遍」，下方跟读条不再重复放示范音；页面给出下一步练习入口 |
| 跨板块关系 | ✅ | 表达↔对话↔讲解↔口语题之间的跳转集中在 `lib/content/learning_relations.dart`，不新增内容字段 |
| 口语练习 | ✅ | 随机问答 / 讲解练习 / 行程规划：示范音、录音回放条、本机语音识别文字（仅参考）、时长 / 流利 / 稳定三维参考分与三项自评（内容 / 语言 / 流畅） |
| 跟读评分 | ✅ 本机 | 表达、词卡与讲解稿可听示范、录音、回放并给出本机参考分（MFCC + DTW 对照示范音）；跟读录音后还会显示系统识别文字（仅参考，不参与评分、不写入记录；不可用时说明原因）；仅作练习参考，不是考试分，口径见 `docs/scoring.md` |
| 场景课与岗位场景 | ✅ | 12 组情景对话按等级与主题筛选、搜索；四个岗位视角各 3 个真实工作场景，点开进入对应情景对话 |
| 生词与复习 | ✅ | 300 词表；生词本收录与 1 / 2 / 4 / 7 天间隔重复复习，进度持久化 |
| 进度 / 我的 / 设置 | ✅ | 连到真实学习记录；学习档案可改称呼 / 城市 / 岗位 / 水平，含等级标准；「我的」页顶栏齿轮与偏好设置卡片的「设置」进入设置页（顶栏返回箭头 + 底部「返回“我的”」）；设置含语言、配色主题、拼音、语速、字号、语音识别、检查更新与重置 |
| 字号与语音识别设置 | ✅ | 标准 / 大字 / 特大（1.0 / 1.12 / 1.25）三档实时生效并持久化；识别文字开关、按平台的识别服务说明与一键检测，不可用时自动退回「只录音 + 回放」 |
| 桌面端外壳 | ✅ | 视口 ≥900 使用左侧导航栏，内容居中且正文最大 1000 宽，首页两栏；<900 保持底部导航与单栏。引导页内容最大 760 宽并居中；不再使用手机外框 |
| 本机持久化 | ✅ | 学习档案、设置与全部学习记录写入本机，设置页可重置；「检查更新」读 GitHub Releases 最新版本 |
| 内容管线 | ✅ | Word → Excel → JSON 可重复构建；当前 684 条条目（384 板块内容 + 300 词表）、0 错误、2 条货币口径警告；另有 `tools/import_v03.py` 幂等导入分批语料 |

### 1.2 为什么是现在这种界面

- **阅读优先的编辑式版面**：面向非母语读者，正文行高 1.6–1.8，中文标题用较重的字重建立层级，拼音 / 英文 / 马来文用次级墨色，避免信息打架。
- **暖纸底 + 海岸绿松 + 暖砂赤陶**：取自马来西亚海岸与蜡染的颜色关系，不用高饱和旅游 App 的默认绿橙；深色主题独立手调，不是简单反相。
- **一条主线，而不是四宫格**：首页与板块页都明确回答「下一步学什么」，减少在四个平行入口之间反复犹豫。
- **克制的动效与触控尺寸**：动效只用于播放、进度与页面进入；卡片与按钮按移动端 44px 以上触控目标设计，文字放大到「特大」仍保持可读。
- **完整的规范落点**：所有颜色、间距、圆角、字号、动效常量在 `lib/design/tokens.dart`，其余规则见 [docs/DESIGN.md](docs/DESIGN.md)；2026-12 的首页 / 板块 / 关系重构也记录在 `CHANGELOG.md` 的 v0.6.0。

---

## 2. 内容从哪里来

课本原始内容在仓库外的 `04_作业文档/APP内容开发.docx`（不随仓库分发）。App 运行时只读 `assets/content/*.json`，不手改 JSON：

```bash
# ① 仅首次：Word → 原始底稿表格（生成后只改 xlsx；已有 xlsx 时默认拒绝覆盖）
python tools/migrate_docx.py      # 产物：content/source/luyu_content.xlsx（基础 7 张表 00–06）

# ② 表格 → App 直接读取的 JSON 包（同时产出校验报告）
python tools/content_build.py     # 产物：assets/content/*.json + content/report/content_report.md

# ③ 只校验不写文件
python tools/content_build.py --check
```

当前构建结果：**684 条条目、0 错误、2 条警告**（两条均为换汇语境的「人民币」货币口径提醒，明细在 `content/report/content_report.md`）。其中板块内容 384 条、词表 300 条；英文与马来文对照由 `content/source/translations_en.json` / `translations_ms.json` 按中文回填（机翻，待校对）。

> **不要对现有 xlsx 重跑 `migrate_docx.py`。** 它只解析 docx 原始底稿（30 句表达 / 10 篇讲解等），会丢掉之后用 `tools/import_v03.py` 合入的增量内容以及岗位短句；现在脚本检测到已有 xlsx 会直接拒绝，确需重建底稿必须备份后加 `--force`。日常改内容只编辑 `content/source/luyu_content.xlsx`，其中 `07_岗位短句` 表按 `role_id` 维护 7 个岗位，重跑 `python tools/content_build.py` 即可。

- **内容 ID 是跨版本契约**（`exp.polite.001`、`gd.klcc`、`dlg.payment`、`qa.011`、`vocab.v021`），改文案可以，改 ID 会让学习记录对不上。规则见 `lib/content/content_schema.dart`，schema 测试会拦住不合规 ID。
- **跨板块关系不写进 JSON**：`lib/content/learning_relations.dart` 用表达组 / 话题 / 讲解稿 slug 推导「学完这组表达去哪段对话」「哪篇讲解有口语题」，测试直接覆盖真实内容包。
- **图片与字体**：10 张讲解配图 + 12 张情景配图来自 Wikimedia Commons（CC0 / CC BY / CC BY-SA），逐张出处、作者与许可见 [docs/IMAGE_CREDITS.md](docs/IMAGE_CREDITS.md)。14 篇新讲解暂无专题配图，由代码绘制的 `GuideThumb` / 色块占位兜底。界面不嵌字体文件，跟随系统字体栈。
- **岗位短句**：`07_岗位短句` 表 7 个岗位各 6 句（共 42 句），构建时带 `roleId` 并入 `expressions.json`，等级覆盖 A0 / A1 / A2；界面显示为 Pre-A1 · 起步 / A1 · 入门 / A2 · 基础，字段与校验规则见 [docs/CONTENT.md](docs/CONTENT.md)。
- **示范音**：765 条全部由 Edge TTS 合成（表达 / 问句 Xiaoxiao，答句 / 讲解 Yunxi），共约 15 MB，脚本 `tools/tts_build.py`。这是**演示音质**；换真人或 Azure 神经音后再按 `MATERIALS.md` 第 2 节替换。
- **跟读与口语评分的口径与限制**见 [docs/scoring.md](docs/scoring.md)（练习参考分，不是考试分）。

---

## 3. 运行与构建

环境：**Flutter 3.50.1 / Dart 3.14.0**（`pubspec.yaml` 的下限声明为 Flutter 3.19 / Dart 3.3；CI 固定使用 3.50.1）。

```bash
flutter --version
flutter pub get

# 运行
flutter run -d chrome        # Web（最快看效果）
flutter run -d windows       # Windows 桌面（需 VS2022 + C++ 负载）
flutter run -d android       # 真机 / 模拟器

# 检查与构建
flutter analyze
flutter test
flutter build web --release
flutter build apk --release
flutter build windows --release   # 需 Visual Studio 工具链；无本地工具链时用 GitHub Actions
```

> 本机验证命令均为上述本地环境。CI 在 `windows-latest` 上自带 Visual Studio，因此 Windows 安装包由 CI 出；`ios/` 目录目前只含基础工程文件，尚未配置签名与发布，不在本次支持平台内。

### GitHub Actions

`.github/workflows/flutter.yml` 负责三种平台安装包与在线版，无需本地工具链：

| 触发 | 动作 |
| --- | --- |
| push main / PR | `flutter analyze` + `flutter test` + 构建 Web / Windows（含安装包）/ Android（PR 只校验，不发布） |
| push main | 通过后自动部署 GitHub Pages 在线版（需在仓库设置里把 Pages 来源选成 Actions） |
| push tag `v*` | 额外打包 Windows 安装包、Windows zip、Android APK、Web zip，自动创建 Release 并附四个附件 |

打 tag 即发布：`git tag -a v0.6.3 -m "v0.6.3" && git push origin v0.6.3`。首次配置（Pages / Actions 权限 / 凭据）的完整步骤见 [docs/PUBLISH.md](docs/PUBLISH.md)。Release 正文取同名 `docs/release-notes-v0.6.3.md`，附件名固定为 `luyu-windows-setup.exe`、`luyu-android.apk`、`luyu-windows.zip`、`luyu-web.zip`。

---

## 4. 依赖策略

```yaml
dependencies:
  audioplayers: ^6.8.1      # 示范音播放与录音回放
  flutter_tts: ^4.2.5       # 缺示范音时的系统 TTS 兜底
  http: ^1.5.0              # 检查更新读取 GitHub Releases
  path_provider: ^2.1.6     # 原生端录音文件目录
  record: ^7.2.0            # 本机录音（WAV，平台实现）
  shared_preferences: ^2.5.3 # 本机设置与学习记录持久化
  speech_to_text: 7.5.0     # 本机语音识别文字（仅参考）
  url_launcher: ^6.3.1      # 打开下载页 / APK / 外链
dev_dependencies:
  flutter_test: { sdk: flutter }
```

- **状态管理仍然零第三方依赖**：`InheritedNotifier` + `ChangeNotifier`，路由用 Navigator 1.0 + 集中式工厂方法，图标用内置 Material Icons，字体用系统字体栈。
- **只引入能力类插件**：录音、播放、语音识别、持久化这些无法只靠 Flutter SDK 完成的能力用成熟插件；不引入状态管理框架、UI 组件库或网络封装层。
- **取舍**：面向中低端 Android 机型与离线场景，包体和冷启动重要；能力插件通过 `lib/audio/audio_port.dart` 的接口与 Fake 实现隔离，测试不触碰平台通道。`shared_preferences` / `http` 等也都是可替换的窄接口（`JsonStore`、`UpdateChecker`）。
- **什么时候再加依赖**：需要云同步 / 账号时再引入后端与认证；需要真实图片素材时按 `MATERIALS.md` 采购与接入，而不是先加图片库。

### 状态管理的选择

| 方案 | 结论 |
| --- | --- |
| Provider / Riverpod | 成熟，但要额外依赖与学习成本 |
| Bloc | 对这个体量偏重 |
| **InheritedNotifier + ChangeNotifier（本工程）** | ✅ 零第三方状态库、可测试；`context.settings` / `context.learning` / `context.audio` 都是窄入口，未来替换只需改 `AppScope` |

- `SettingsController`：语言、主题、配色预设、拼音、语速、字号、语音识别、引导页保存的岗位 / 水平 / 每日目标。
- `LearningController`：完成项、跟读 / 口语成绩、学习记录、生词与 SRS 排期，派生值都是 getter，不存冗余状态。
- `AccountController`：本机学习档案（称呼 / 城市 / 岗位 / 水平）。

---

## 5. 目录结构

```
app-dev/
├── analysis_options.yaml        # 严格 lint（未引 flutter_lints）
├── pubspec.yaml                 # 运行时依赖见上表
├── LICENSE                      # MIT
├── MATERIALS.md                 # 素材现状与待补清单（插画 / 音频 / 头像 / 字体授权）
├── README.md
├── CHANGELOG.md                 # 各版本变更
├── docs/
│   ├── DESIGN.md                # 设计规范：色彩 / 字体 / 间距 / 圆角 / 动效
│   ├── CONTENT.md               # 内容结构、字段与校验规则
│   ├── ASSETS.md                # 素材接入规范与验收清单
│   ├── IMAGE_CREDITS.md         # Wikimedia 图片出处与许可
│   ├── PUBLISH.md               # 发布与 CI 配置
│   ├── scoring.md               # 跟读与口语评分口径
│   ├── release-notes-v*.md      # 各版本 Release 正文
│   └── screenshots/             # 页面截图
├── content/
│   ├── source/luyu_content.xlsx # 课本结构化表格（改内容的入口）
│   ├── source/raw.json          # 迁移中间产物
│   └── report/content_report.md # 最新校验报告
├── assets/
│   ├── content/                 # 构建后的 JSON 内容包
│   ├── audio/                   # 765 条示范音
│   └── images/{guide,scene}/    # 22 张授权照片
├── lib/
│   ├── main.dart / app.dart     # 入口、生命周期与统一停声
│   ├── audio/                   # 播放 / 录音 / 识别端口、平台实现、评分算法
│   ├── content/                 # 模型、校验、仓库、内容关系
│   ├── core/                    # 控制器、设置、账号、路由、字符串、更新检查
│   ├── design/                  # tokens、主题、可复用组件
│   ├── features/                # onboarding / home / board / detail / practice / oral / courses / progress / profile / settings / vocab / shell
│   └── data/                    # 旧的占位数据（不参与主链路）
├── test/                        # 单元、组件、布局与内容测试
├── web/                         # index.html、download.html、luyu_audio.js
├── android/ · windows/ · ios/   # 平台工程（windows/installer/luyu_setup.iss 为安装包脚本）
└── tools/                       # 内容、音频与特征构建脚本
```

### 页面地图

| 页面 | 入口 | 说明 |
| --- | --- | --- |
| 引导页 | 首次启动 | 岗位 / 水平 / 每日目标 + 语言设置、等级标准 |
| 首页 | 启动后默认 | 继续学习、今日开口一句、按你的岗位、学习路线、口语训练台、场景推荐、今日学习 |
| 四板块页 | 学习路线 / 首页入口 / 底部「场景课」等 | 头图 + 进度 + 分组内容 |
| 内容详情 | 板块列表项 | 讲解 / 对话 / 表达详情，下一步入口 |
| 口语练习页 | 随机问答 / 讲解练习 / 行程规划 | 录音回放、识别文字、参考分、自评 |
| 场景课 / 岗位场景 | 底部「场景课」/ 推荐 | 情景对话筛选与岗位视角 |
| 进度 / 我的 / 设置 | 底部导航 / 首页头像 | 真实记录、档案、岗位短句、外观、语音、更新与重置 |
| 岗位短句 | 我的 / 首页岗位卡 | 当前岗位 6 句按 Pre-A1 / A1 / A2 分组，共用内容详情与跟读记录 |
| 生词本 | 我的 | 300 词表、收录、SRS 复习 |

---

## 6. 本机数据与隐私

- **不设账号、不连后端**：没有登录、埋点、广告或云端同步；学习档案只在本机。
- **录音只在本机**：跟读与口语录音存于应用临时目录（Web 在内存 / 浏览器侧），评分与回放完成后不保留到云端；离开页面、切后台或路由切换会停止播放 / 录音 / 识别（见 v0.5.3）。
- **联网只发生在两处**：设置里的「检查更新」读取 GitHub Releases API；点击下载 / 仓库链接时由系统浏览器打开。内容、图片、示范音全部随安装包离线提供。
- **权限**：Android 仅按使用场景申请麦克风；不申请通讯录、位置或存储全盘权限。

---

## 7. 测试与质量

```bash
flutter analyze     # No issues
flutter test        # 135 个测试全部通过（当前）
```

- 覆盖内容 schema / 校验 / 管线报告、学习统计、SRS、主题、设置持久化、跟读与口语评分算法、阅读页录音等本机能力；
- 组件测试与 `test/layout_test.dart` 覆盖多宽高布局与边界，`test/features/` 覆盖首页、板块、详情、练习、口语、场景、设置等页面；
- `test/support/harness.dart` 注入 Fake 录音 / 播放入口，不触碰平台通道；新增的 `learning_relations_test.dart` 与 `settings_profile_test.dart` 使用真实内容包验证关系与引导设置持久化。
- 当前 CI 仅以 `flutter analyze` 与 `flutter test` 为门禁；格式检查为提示、不阻塞构建。

---

## 8. 素材缺口与下一步

素材的**现状**与**采购规格**统一写在 [MATERIALS.md](MATERIALS.md)，这里只列会影响体验的几项：

- 14 篇新讲解缺专题照片（当前使用代码绘制缩略图）；引导页已用现有实景照片，其余插画、空状态插画尚未采购。
- 765 条示范音为 Edge TTS 演示版，正式发布前需换真人录音或 Azure 神经音，并做母语者审听。
- 字体使用系统字体栈；若要多端统一字形，需按 OFL 许可做子集化嵌入。
- 内容侧：2 条换汇 / 货币口径尚待教研统一为 RM，英文与马来文译文为机翻待校对；讲解尚未覆盖所有州属。

路线图（按优先级）：

- [x] 真实课本内容入库与可重复构建（384 条板块内容 + 300 词表）
- [x] 765 条示范音、22 张授权照片、本机跟读与口语参考分
- [x] v0.5.x 录音可靠性、字号、识别设置与情景配图
- [x] v0.6.0 首页 / 板块改版、四步学习路线、跨板块「下一步」关系、引导设置持久化
- [x] v0.6.1 等级标准与 Pre-A1 显示统一、岗位可编辑、7 个岗位 × 6 句短句与示范音
- [x] v0.6.2 详情页单一播放入口、跟读识别文字、桌面宽屏布局与 Windows 安装版
- [x] v0.6.3 设置页明确入口（我的页齿轮 / 偏好设置卡片）与顶栏、底部返回路径
- [ ] 替换演示音与补全讲解图片（素材到位后接 `MATERIALS.md` 与 `docs/ASSETS.md`）
- [ ] 教研定稿译文与货币口径
- [ ] 真机录音兼容性复测（不同 Android 机型 / 浏览器）
- [ ] 可选：云同步与账号（当前明确不做，保持本机优先）

---

## 9. 常见问题

**为什么网页版要起本地服务？**
Flutter Web 的静态资源请求与 `luyu_audio.js` 依赖同源 HTTP；直接双击 `index.html` 会被浏览器的 `file://` 安全策略拦住。在线版 <https://tsi-k.github.io/luyu/> 已托管在 HTTPS，打开即用。

**跟读分和口语分是官方成绩吗？**
不是。跟读分对比示范音的音高 / 频谱特征，口语分按时长、流式与稳定度估算，都是本机练习参考；识别文字只用于提示，不参与评分。详见 `docs/scoring.md`。

**为什么内容源里写 A0，界面显示 Pre-A1？**
`A0` 是早期内容源与代码保存的起步等级代号。界面统一显示为 `Pre-A1 · 起步`，并在引导页 / 学习档案的「查看等级标准」中解释三个等级；这是本 App 的自我评估参考，不等同于 CEFR 正式等级。

**岗位选错了怎么办？**
首次引导选的是默认推荐；进入「我的 → 学习档案」可以改称呼、城市、岗位和水平。保存后首页的岗位短句、开口句与推荐顺序会跟着更新，学习记录不受影响。

**录完音麦克风还亮着吗？**
v0.5.3 起在 Android 使用非通话音频路径（不切蓝牙 SCO、不申请音频焦点），并在页面退出、路由切换、切后台时统一停掉录音 / 播放 / 识别。若仍遇到具体机型问题，欢迎带机型与系统版本反馈。

**怎么贡献新内容或新素材？**
内容改 `content/source/luyu_content.xlsx` 后跑 `python tools/content_build.py`，不要手改 `assets/content/*.json`；素材按 `MATERIALS.md` 与 `docs/ASSETS.md` 的规格与许可要求提交，并在 `docs/IMAGE_CREDITS.md` 登记来源。

---

## 10. 许可与致谢

- 代码以 [MIT License](LICENSE) 开源。
- 22 张讲解 / 情景照片来自 Wikimedia Commons，逐张作者与许可见 [docs/IMAGE_CREDITS.md](docs/IMAGE_CREDITS.md)；使用或再分发时请保留署名与许可信息。
- 示范音为 Edge TTS 合成的演示内容（非真人录音）；内容素材与课本原文版权归原权利人所有。
- 感谢 Flutter 社区与上述插件作者；第三方依赖许可见各自仓库。

## 11. 参与

- 发现内容错误：请在 Issue 里标注内容 ID（如 `gd.klcc`、`dlg.room`）与所在句子。
- 发现界面 / 录音问题：请注明平台（Web / Android / Windows）、机型或浏览器版本与复现步骤。
- 提交前本地跑 `flutter analyze` 与 `flutter test`；内容改动额外跑 `python tools/content_build.py --check`。
- 发布新版本按 [docs/PUBLISH.md](docs/PUBLISH.md) 改版本号、补 release notes、打 tag。
