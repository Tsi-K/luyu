# 旅语 Lvyu v0.9.8 · 创意/视觉整合清单（给实现 agent）

> **边界**：本包只新增 `lvyu-dev/design/**`；没有改 `lib/`、`test/`、`pubspec.yaml`、平台文件或 `assets/`。实现 agent 按自己的分支与命名迁移节奏选用即可。  
> **推荐阅读顺序**：本清单 → `brand/BRAND_GUIDELINES_V098.md` → `copy/COPY_DECK_V098.md` → `integration/UPDATE_UI_SPEC_V098.md`；视觉对照直接开 `preview/index.html`。

> **发布前修订（优先）**：最终已接入 `home.guide.*`、`about.whatsNew.*`、`update.bg.*`；升级公告为 v0.9.8 本版四项，完整说明入口在关于，Android 启动器图标已更新。下文出现的 `about.whatsNew096.*`、v0.9.6 公告与「旧占位图标」是设计阶段记录，已由最终实现替代。

---

## 0. 交付物地图

| 想找什么 | 打开哪里 |
| --- | --- |
| 一页看完整套设计（可交互） | [`../preview/index.html`](../preview/index.html) — 顶部锚点导航；首用卡片可点「下一步/上一步」；离线可用 |
| 一页总览的静态截图（1280×800） | [`../preview/shots/`](../preview/shots/)（`01-cover.png` … `08-update.png`） |
| 色彩/字体/图形/文化把关 | [`../brand/BRAND_GUIDELINES_V098.md`](../brand/BRAND_GUIDELINES_V098.md) |
| 要贴进代码的三语字符串 | [`../copy/strings_v098.kStrings.json`](../copy/strings_v098.kStrings.json) — 121 键，`key: [zh,en,ms]` |
| 完整中文文案与取舍、板块升级 | [`../copy/COPY_DECK_V098.md`](../copy/COPY_DECK_V098.md) |
| 更新后首次弹窗的 Markdown 亮点 | [`../copy/upgrade_highlights_v098.md`](../copy/upgrade_highlights_v098.md) |
| 后台下载状态、胶囊、失败分类 | [`UPDATE_UI_SPEC_V098.md`](UPDATE_UI_SPEC_V098.md) |
| 色值 JSON / CSS 变量 / 可复制 Dart | [`../tokens/`](../tokens/) 与 [`../snippets/lvyu_v098_palette.dart.txt`](../snippets/lvyu_v098_palette.dart.txt) |
| SVG 源与 PNG | [`../assets/`](../assets/)（logo / patterns / illustrations） |

---

## 0.1 与实现进度的对齐（交付时快照，先看这一节）

> **后续进展（最终）**：本节保留设计交付时的对接背景；其中提到的手机胶囊遮挡、progressRules 过承诺、首用第 3 步文案、升级公告头图/已读时机、首用卡宽度与触控点、about-cover/whats-new-hero 低分辨率、BrandMark/Web 图标，均已在最终实现中修复或大部分修复。**最终状态请以 [`../FINAL_DESIGN_NOTES_V098.md`](../FINAL_DESIGN_NOTES_V098.md) 为准**；仍剩 Android 启动器占位图标、我的页更新摘要动态化等非阻断项。

设计过程中，agent-2 已先行落地了部分界面。**不要用本包的 JSON/文档去覆盖现有 key 或新代码**；按下面对齐：

| 已落地（实现 agent） | 本包对应设计 | 建议动作 |
| --- | --- | --- |
| `home.guide.*` + `lib/features/home/home_guide_card.dart`（「初到旅语 · 四步会客」已接入，首页卡 + 我的重开 sheet） | `guide.*`（同义设计键）、四张 `guide_step_*.png`、`preview/index.html#guide` | 不重复加 `guide.*`。把现有卡片右侧/背景的 Material 图标升级为四张原创插画（PNG）即可显著更接近设计稿；把 `home.guide.step.3.body` 中「开口次数、时长」改为「练过的题、开口时长」（更贴合进度页真实数据）；末步按钮/关闭均写 seen 的行为已符合规范 |
| `upgrade.*` + `lib/features/profile/upgrade_announcement.dart`（当前内容：欢迎升级到 Lvyu v0.9.8 + 回看 v0.9.6 三项：语音评分、更新说明、「我的」） | 本包 `v098.*`（另一套更短的三亮点：新视觉/首用指引/后台更新） | **两套并存会冲突，只选一套文案**。若保留现有 v0.9.6 三项公告，可只换视觉：顶部图用 `whats-new-hero-1120.png`、沿用本包色板/圆角，内容仍读 `upgrade.*`；若要采用本设计稿三条亮点，改用 `v098.*` 并删除/改写 `upgrade.*` 引用。不要把我们的 `v098.*` 覆盖到 `upgrade.*`。`about.whatsNew096.*` 同理保留 |
| `update.bg.*` + `lib/features/profile/update_status_pill.dart`（含 UpdateStatusOverlay、各状态、按钮文案） | `update.dock.*`（设计同义键）、`UPDATE_UI_SPEC_V098.md`、`preview/index.html#update` | 不重复加 `update.dock.*`。保留现有 `update.bg.*`，只按规范校对/微调：① **手机胶囊位置有遮挡风险**：现有 `Positioned(left:16,right:16,bottom:82)` 居中最大宽 540，而阿游默认右下角约 64×74，会与右侧重叠；采用本包「左停靠、右侧留 ≥92（16+76）」或把胶囊抬到阿游上方，并加宽/窄屏测试。② 整颗 pill 是 `liveRegion:true` 且每次百分比重建都可能播报，建议只对 phase 变化或每 10% 档位播报，视觉进度仍实时。③ `update.bg.progressRules` 写「暂停、失败或重启后都可从已下载的位置继续」；请确认网络/校验失败也一定复用 `.part`，若可能从头重下，改为「支持断点续传；无法续传时会重新下载」。④ 现有单按钮快捷动作 + 点击胶囊开面板符合简化版（不必在胶囊上塞两个按钮）；取消留在面板即可 |
| `about.whatsNew096.*` / `about.slogan` / `about.origin` + `travel_motifs.dart` | `about.*` 完整关于页内容、`about-cover-1440.png` | 现有关于区块可保留 key；新建独立关于页时用 `about.*` 新键（不冲突）。如已有 `SongketMotif` 等自绘纹样，请与 Kisi 花砖保持「一屏一个主纹样」，别叠加过密；关于封面图可直接使用 `about-cover-1440.png` |
| `lib/design/travel_motifs.dart`、`update_scope.dart`、`background_update_manager.dart` 等新结构 | `tokens/`、`snippets/lvyu_v098_palette.dart.txt`、`UPDATE_UI_SPEC_V098.md` | 配色仍可直接取本包值；后台实现请按规范补查「冷启动 paused/ready 恢复」「安全失败不绕过」「loading/ready 持久化」「Ayou 避让」「liveRegion 节流」测试。本文中的状态/枚举名是设计语义，不要求与实现 re-name |

**对接结论**：新增的 `v098.*`、完整 `about.*`（除已有同名）与颜色/插画素材是当前最干净的增量；`home.guide.*`/`update.bg.*` 已经采用的优秀文案请保留，差异只做上面几处校正。若时间紧，先做「素材替换 + 配色 + 胶囊/runtime QA」比重新加一遍文案更划算。本节写于实现进行中，如果之后命名继续调整，以代码现状为准；不要为了对齐本文件回退已完成并测试通过的功能。

---

## 1. 优先级：先做能形成「一眼识别 + 首次体验」的，再做锦上添花

| 优先级 | 事项 | 为什么先做 | 前置/依赖 |
| --- | --- | --- | --- |
| **P0** | 名称/副标题切到 `旅语 Lvyu` + `马来西亚文旅中文`；新方印与应用图标 | 用户第一眼看到品牌；在首用卡片与关于页之前定稿 | agent-2 的迁移计划；平台启动器图标 |
| **P0** | 默认主题换为「南洋手帖」色值（保留 `santai` id） | 所有新界面共享颜色；改动集中 | `lib/design/tokens.dart`、预设派生、对比度测试 |
| **P0** | 首页「初到旅语 · 四步会客」卡（内含 4 张插画） | 首次使用信息架构；首选可感知的新体验 | `design/assets/illustrations/png/guide-*.png` + `guide.*` 文案 + seen 状态 |
| **P0** | 升级后首次亮点弹窗（每版一次） | 老用户知道发生了什么；仅 3 个可感知变化，避免大段日志 | 现有 `WhatsNewDialog` 保留；新增轻量 `UpgradeHighlightsDialog` 或等价组件；版本「上次看到」状态 |
| **P1** | 关于页（独立页或完整页面式面板） | 强化定位、品牌记忆、信任与版本入口 | `about-cover`、`about.*`、动态内容数量、更新/更新内容入口 |
| **P1** | 后台更新：控制器全局化 + 更新胶囊 + 状态/文案 | 复杂但价值高；需与现有 `AppUpdateController` 的下载/校验/签名逻辑严密对齐 | 先读 `UPDATE_UI_SPEC_V098.md`；不要把逻辑写进 UI 层 |
| **P1** | 核心板块轻量视觉/文案升级（路线、通关章、成长手账、身份卡摘要） | 让全应用不只有首页换了色，形成完整世界 | 时间允许再做，避免挤压 P0/P1 测试 |
| **P2** | 发布页/商店截图/宣传物料使用同一套设计稿 | 对外一致性 | 实际版本号与功能确定后再截图，保证真实 |

**给 agent-2 的进度同步**：`WhatsNew` 现有弹窗（完整说明）在 `lib/features/profile/whats_new_dialog.dart`；如果 v0.9.8 的亮点弹窗复用同名类，请勿破坏现有读取内置 Markdown 的测试。建议新类命名 `UpgradeHighlightsDialog`，内部按钮再调用已有 `WhatsNewDialog`。同样，现有 `UpdateDialog` 的「校验/失败/权限」已有可用文案与测试；我们主要是重排视觉、把主要动作命名得更清楚，并加上后台胶囊状态，不要回退已验证的安全检查。

---

## 2. 落地步骤 A：Token 与默认主题

1. 复制 [`../snippets/lvyu_v098_palette.dart.txt`](../snippets/lvyu_v098_palette.dart.txt) 中 `AppPalette.light` / `AppPalette.dark` 构造，替换 `lib/design/tokens.dart` 对应两段。
2. **不改字段名、不加必填参数、保留 preset id `santai`**；其它预设由 `_derive(base: AppPalette.light/dark…)` 自动沿用新纸色/墨色，无需改预设表。
3. 装饰色单独放在 design 侧 `LvyuDecorativeColors` 或 `CoverPalette` 的使用处；不要塞进 `AppPalette` 被当状态色用。若实现中更愿意用常量文件，可把它放到 `lib/design/brand_colors.dart`（由你决定）。
4. 更新可能存在的颜色断言/快照：旧色值测试要改成新值；特别检查 `inkMuted`（亮 4.83）与 `warning` 色值变化。
5. 字体：
   - 正文/按钮：继续沿用当前 `AppTheme` 与用户字体设置，不改默认用户偏好；
   - 新品牌展示组件：`TextStyle(fontFamily: 'NotoSerifSC', fontWeight: FontWeight.w600, …)`，行高按设计稿；英文展示数字可用 `Merriweather`/`Inter`（字体已在 `assets/fonts/` 与 `pubspec.yaml` 注册）。
   - 如果希望全新安装默认更接近设计稿，可把中文默认 body 设为 `NotoSansSC`、新装 display 用 `NotoSerifSC`，但**不要覆盖旧用户保存的字体设置**。
6. 圆角、间距、动效不新增 token：
   - 首用卡片/关于封面 `AppRadius.lg(20)` 到 `xl(28)`；更新胶囊 `16`（如无对应 token，用 `AppRadius.md(14)` 或加一个局部常量，不硬编码颜色）。
   - 步骤切换用 `AppMotion.fast/base`（140–220ms）并用 `AppMotion.resolve` 处理减弱动效。

**示例（新展示标题样式）**

```dart
// 局部建议：统一包成一个小组件/TextTheme 扩展，避免各页面重复写字族。
TextStyle brandDisplay(BuildContext context, {double size = 28}) =>
    context.tt.displayMedium!.copyWith(
      fontFamily: 'NotoSerifSC',
      fontWeight: FontWeight.w600,
      fontSize: size,
      height: 1.32,
      letterSpacing: 0.3,
      color: context.palette.ink,
    );
```

> 注意 `AppType.textTheme` 的 `displayMedium` 可能是 28/w600/行高 1.28；以上是示例，按你项目中的实际 helper 调整，不要因此改现有字阶。

---

## 3. 落地步骤 B：素材接入（不用新增 Flutter 依赖）

### 3.1 建议复制位置与映射

| 设计源 | 建议目标（实现 agent 可改名） | 使用处/尺寸 |
| --- | --- | --- |
| `design/assets/logo/png/lvyu-app-icon-1024.png` | 平台图标生成源；`assets/images/brand/lvyu_app_icon.png`（可选） | Android adaptive/legacy launcher、Windows ico、web icons/PWA/manifest。1024 PNG 也已在 `design/assets/logo/png/` |
| `design/assets/logo/png/lvyu-mark-512.png`、`192`、`64` | `assets/images/brand/` | 应用内 `BrandMark` 替代或作为回退；关于/欢迎弹窗 40–56px；app bar 24–34px。保留旧 CustomPainter 回退也可 |
| `design/assets/patterns/png/kisi-tile-ivory-480.png` | `assets/images/patterns/kisi_tile_ivory.png` | 深色/彩色卡底纹（不透明度 0.08–0.12），如首用卡、关于数字票、升级弹窗头图本身已 baked |
| `design/assets/patterns/png/kisi-tile-jade-480.png` | `assets/images/patterns/kisi_tile_jade.png` | 亮色卡/关于页/发布材料的淡纹（opacity 0.08–0.12） |
| `design/assets/illustrations/png/guide-01-speak.png` 等 4 张 | `assets/images/illustrations/` 下 `guide_step_1_speak.png`、`guide_step_2_route.png`、`guide_step_3_stamps.png`、`guide_step_4_ayou.png` | 首用卡右侧 88×66 圆角 14，`BoxFit.cover`；2x/3x 清晰。也可用于「我的→初用指引」重开入口 |
| `design/assets/illustrations/png/about-cover-1440.png`（或 `720` 给手机） | `assets/images/illustrations/about_cover.png` | 关于页 hero，约 720:420，高 200–320（桌面可更高）。用 `BoxFit.cover`；底部可加渐变遮罩保证文字可读 |
| `design/assets/illustrations/png/whats-new-hero-1120.png`（或 `560`） | `assets/images/illustrations/whats_new_hero.png` | 升级亮点弹窗 top，高 128–150，`BoxFit.cover`；主题切换时图片不用换 |

SVG 源保留在 `design/assets/` 供改色/导出高分辨率；如果以后引入 `flutter_svg`，可直接用 SVG，但本次不必须。

### 3.2 接入注意

- 在 `pubspec.yaml` 的 `flutter.assets` 注册**实际**新增目录（如果复用已有 `assets/images/guide/` 等目录则无需新增声明）；不要在 `design/` 下直接引用给 App 打包——那不是运行时资源目录。
- 图片装饰 `ExcludeSemantics` / `excludeFromSemantics: true`，语义由卡片/section 提供；alt 文案可由 `guide.sX.kicker` 等提供或直接读 `Semantics(label: ...)` 外层。
- PNG 为 RGBA；app icon 满版方形，由系统蒙版裁切；应用内标记是圆角方印透明外角。`lvyu-mark-mono.svg` 单色，仅特殊单色场景用。
- 平台图标：请按各平台现有生成方式更新（Android `mipmap-*`/adaptive foreground、Windows `.ico`、Web `icons/` 与 `manifest.json`、iOS AppIcon 若启用）。不要把 1024 PNG 直接改名为 `.ico` 使用；用你已有的图标生成脚本或设计工具转换。
- `design/` 内文件不会自动注册到 App，不会被 `flutter analyze`/测试误收集（它在 `lib/` `test/` 之外）。文档路径或 README 可链接到 `design/README.md`。

---

## 4. 落地步骤 C：首页首用指引卡（P0）

### 4.1 状态与持久化

建议新增独立 store/字段（名称按你项目规范）：

```dart
// 建议语义；如果你已经用别的 key，只需保证：读失败不显示死循环；写失败不影响使用。
const String homeGuideSeenKey = 'lvyu.guide.home.v1.seen';

Future<bool> shouldShowHomeGuide() async {
  final prefs = await SharedPreferences.getInstance();
  return !(prefs.getBool(homeGuideSeenKey) ?? false);
}
Future<void> markHomeGuideSeen() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(homeGuideSeenKey, true);
}

Future<void> replayHomeGuide() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(homeGuideSeenKey); // 只清除 seen，打开首页/回到首页后重新显示
}
```

> 若你已把偏好集中在一个 JSON 存档（如 settings store），把 `homeGuideSeen` 放进该存档；迁移旧键时别覆盖新键。**重开入口不要用「重置全部设置」实现。**

### 4.2 组件位置与显示逻辑

- 位置：`HomePage` 的一级入口主壳中，`header` 之后、`greetingBlock` 之前（或问候之后、今日卡之前）放 `HomeGuideCard`。它参与普通滚动布局，不做全屏遮罩、不抢焦点。手机与桌面两栏都应显示在左栏顶部；桌面若已进入今日卡，请看是否仍首屏可见，必要时在桌面也放左栏 header 下方。
- 首次安装：已看完原 `OnboardingPage` 进入首页且 `seen=false` → 显示卡片。
- 老用户升级：不重新走原 onboarding；首页内这张卡可以出现（seen 仍为 false），但**不要在升级亮点弹窗还开着时再叠加另一个模态框**。顺序：启动 → 升级亮点弹窗 → 关闭 → 看到首页内联卡片；用户点「跳过指引」或完成就记住。
- 读不到偏好（隐私模式/测试无插件）：按未看处理显示，点跳过/关闭时写失败不阻塞；不以异常中断首页。
- 卡片消失只隐藏自身，不影响其余首页；重新进入首页不再出现直到重开入口清除 seen。

### 4.3 交互细节

- 状态：`int _step = 0;` 四步数据为常量表（见 COPY_DECK §2 / JSON `guide.s1..s4.*` + 插画四张）。`PageStorage` 不需要；离开首页后重进保留 `_step` 与否都可，下次仍显示卡片直到 seen（建议简单保留组件状态即可）。
- 「下一步」：0→1→2→3；到 3 时按钮文字 `开始今天的练习`，点击只 `markSeen` + 隐藏卡片。不强行跳转。关闭 X / `跳过指引`：同样 `markSeen` + 隐藏。旧实现若把 X 与「下一步」都写 seen；本设计**只有完成或跳过时写**，普通翻页不写 seen。
- 步骤点：四个按钮，点击切到对应步；当前项显示胶囊 20×7/其余 6×7 点；提供 `Semantics(button: true, label: '查看第 n 步', selected: ...)`，触控区至少 40×40。
- 「上一步」：`_step==0` 禁用；可用透明度降低但不移除语义/保持可聚焦时标明 disabled。
- 动效：切换 `AnimatedSwitcher(duration: AppMotion.resolve(context, AppMotion.base))` 淡入 + `SlideTransition` 上移 6px；图片跟着淡入/交叉淡入即可；不要横向大滑页抢注意力。`disableAnimations` 时无动画。
- 无障碍：整卡外层 `Semantics(container: true, label: '初到旅语，四步会客')`；动态标题/正文所在组 `liveRegion: true` 或 `Semantics(liveRegion: true, ...)`；按钮用 FilledButton/TextButton 可达。
- 颜色：卡片深玉渐变（亮色下 `primary → primaryPressed`，暗色下用 `primarySoft → surfaceMuted` 并在暗背景使用亮色 `primary` 文字或保持原深色卡？**注意**：现有首页 today card 在暗色用 `primarySoft→surfaceMuted` 与 `ink` 文本。建议首用卡同样复用 `TodayHeroCard` 的明暗策略；若暗色用深玉底，cream 文本对比仍成立但卡片会融进夜色，保持一道 `line` 描边也可以。设计稿展示亮色；请在暗色下对照并优先保证对比度与边界）。按钮用金色：亮色卡上 `accent→onAccent` 对比 5.52；暗色若用浅底卡，请用 `primary→onPrimary` 按钮避免金底与米字冲突。

### 4.4 测试建议

- `home_guide_test.dart`：首次显示第 1 步；点下一步/上一点/点步骤点；末步按钮文字与关闭行为；点 X 或「跳过指引」后不见并持久化；重开入口清除 seen 后恢复第 1 步。暗色/亮色 smoke & 320 宽不溢出。
- Golden 不必全页；可只对卡片四步和暗色版本做 golden（若项目已有 golden 基础设施）。否则 widget test + 设备截图即可。

---

## 5. 落地步骤 D：关于页（P1）

### 5.1 结构（Flutter Widget 树建议）

```text
AboutPage (Scaffold, canvas)
 └ AppScrollView / CustomScrollView  (maxWidth 约 760–820，居中；手机水平 pagePadding 20)
    ├ AppTopBar（back + title about.title + 可选版本小胶囊）
    ├ _AboutHero (ClipRRect radius 24; Image.asset about_cover, fit cover; Stack gradient + 文案)
    ├ _AboutSubtitle（about.heroSubtitle + 可选英文副题）
    ├ _Mission（eyebrow + missionBody）
    ├ Column(_ValueCard x3)  // 01/02/03 初始色块，不新增 icon 依赖
    ├ _ContentTicket（深玉底、Kisi 纹；4 统计格，数量动态）
    ├ _VersionCard（App 方印 + about.versionEyebrow + v{version}；更新入口热行；其它入口条件显示）
    ├ localNote（小盾牌/本机图标）
    └ _AboutFooter（品牌标记 + about.footer + 版本）
```

入口：把 `ProfilePage` 的「关于旅语」区块卡片改成 `AppCard(onTap: () => Navigator.push(AboutPage.route))` 或底部 gear/列表入口进入；保留 Profile 卡片中的压缩概览也行，但不要两处维护两份不一致的版本信息。若不想加路由，可用全屏 `showModalBottomSheet(isScrollControlled: true)` 呈现同一 About 内容。**优先独立路由**（`Routes.about = '/about'`），方便关于页内「检查更新」「更新说明」打开各自弹窗/页面并返回。

### 5.2 数据与动态项

- 四格数字（建议直接现有数据）：
  - `content.expressions.itemCount`（或 `content.bundle.expressions.itemCount`，按现有 model API）→ 常用表达 264
  - `content.bundle.guide.scripts.length` → 讲解 48
  - `content.bundle.dialogue.scenes.length` → 情景 24
  - `content.bundle.oral.tasks.length` → 口语练习 126
  - 数据未加载时隐藏整个统计卡或显示 `—`；不要写死 264/48/24/126 到 UI 文案。发布前以实际包为准。
- 版本入口：
  - `about.versionNotes` 传入 `AppMeta.version` → `v0.9.8 更新说明`；点击打开亮点弹窗（或先 `WhatsNewDialog` 的轻量摘要，再由其「完整说明」进 marked Markdown）。如果只需一个目标，请按产品决定：**推荐「更新说明」先进入 `WhatsNewDialog` 当前版本完整说明**（因为离线可读是卖点）；亮点弹窗里的按钮才进完整说明。设计稿行为示意为示能，不必逐像素照搬。
  - 「检查更新」→ 复用 `_openUpdateDialog` / 全局更新面板；若有活动任务显示对应状态（见 UPDATE_UI_SPEC §3）。
  - 「查看完整更新记录」→ `WhatsNewDialog`（离线内置 Markdown）。
  - `about.source` → `launchUrl(AppMeta.repoUrl/releasesUrl)`；`about.licenses` → 现有 license 页面/弹窗，**若不存在不要显示或先实现**。可运行 `showLicensePage` 或读取现有注册。
- `about.localNote` 与 facts 需和实际一致：如果实现新增了云端同步/注册，请先更新文案；目前不需要登录。

### 5.3 无障碍/边界

- 封面图是装饰（`excludeFromSemantics: true`）；主标题/主张由真实文字节点读屏。若图片加载失败，容器保留深玉背景 + 标记 + 文案（fallback 仍好看）。
- 暗色揭示：封面是深玉图，两款主题通用；正文 surface/canvas 用语义色；不要给纸面加阴影堆叠。
- 字号放大到 200% 时，About 页各卡片纵向撑开可滚动；数字四列在很窄屏/大字号可换 2×2，不要硬挤。点 X/返回有 44 触控。

---

## 6. 落地步骤 E：升级后首次亮点弹窗（P0/P1）

### 6.1 何时显示（不与首用/更新检查叠加）

```dart
// 伪代码：比较「上次已读版本」与当前版本。使用项目现有的版本比较函数。
final seen = store.lastSeenWhatsNewVersion; // 例：'0.9.7'，来自旧 luyu.* 键的迁移视图
final current = AppMeta.version;            // 例：'0.9.8'
final onboarded = onboardingStore.isDone;
final isFreshInstall = seen == null;         // 没有历史版本记录
if (!onboarded) { /* 先走原 Onboarding，不弹亮点弹窗 */ }
else if (isFreshInstall) {
  // 新装或无法判断：不弹亮点，写 current 作为基线，走首页首用卡片
  store.lastSeenWhatsNewVersion = current;
} else if (compareVersions(seen, current) < 0) {
  // 老用户从较旧版本升级上来：首页第一帧可用后展示一次
  scheduleAfterFirstFrame(() => showUpgradeHighlights(seenVersion: seen, targetVersion: current));
}
```

**关键规则**

- 写回时机：用户点主按钮 / 次链接(查看完整说明) / X / 系统返回关闭亮点弹窗后写 `lastSeenWhatsNewVersion = AppMeta.version`。这样误关/杀进程未写回最多下次再见到一次，不会丢提示。
- **新安装**：没有旧版本记录，设基线为当前版本，不弹（避免第一次打开就连环弹窗）。
- **不要抢占启动帧**：等 `ContentLoadResult` 加载完且 Shell 挂载后再弹；不要在原 OnboardingPage 上弹。
- 若同一启动还有「发现新版本」更新检查，亮点弹窗优先（本地内容、无网络请求）；更新检查不自动弹窗，只进「我的」显示。
- 记录迁移：`luyu.*` 旧键若包含 lastSeen 版本，迁移到 `lvyu.*` 后继续用于比较；不要因为迁移把 `seen` 重置成 null 导致新老用户全弹或全不弹。新装没有旧键时按上面基线处理。
- 升级后首页内联首用卡仍可能出现一次（见 §4.2），两层不叠加模态：先关亮点弹窗，再看内联卡。

### 6.2 UI 结构

- 本设计稿方案使用 `v098.*` 文案与 `whats-new-hero` 图（若保留现有 `upgrade.*` 公告内容，只把图与样式替换，见 §0.1）；弹窗宽度手机 358–392、桌面最大约 420–480，`Dialog` 圆角 28、`insetPadding` 不要过窄，小屏可滚动。桌面可用 `Dialog`；手机可做接近全宽的圆角卡（不必底部拖拽，以免与底部导航/Ayou 混淆）。
- 顶部 132–150 高的 `Image.asset(whats_new_hero)` 横向铺满；右上 X 为浅奶白圆形按钮，在图上对比足够（注意暗色下也保留浅色按钮与深色图标）。
- 正文三亮点每项一个 37px 圆角图标块（玉/浅姜黄/浅玫红）+ 标题 + 2 行内说明；图标可用 Material Icons 对应（local_florist/explore/cloud_download）或自绘；颜色从 tokens/装饰色取。
- 主按钮 `v098.cta` 玉色实心高 46–48、圆角 14；次链接 `v098.secondary` 文本按钮打开现有完整说明；脚注 `v098.footnote` 用 inkMuted 10.5–11.5（≥AA）。不要同时放两个实心按钮。
- 动效：进入可用 `showGeneralDialog` 220–280ms 淡入 + 轻微上移；图片不自动播放动画；关闭按系统返回/点遮罩是否关闭由你决定（若点遮罩关闭，也写 seen；建议阻止意外遮罩关闭，只允许 X/按钮/返回，避免误触）。用 `AppMotion.resolve`。
- 无障碍：`Dialog` 有语义标签；主按钮初始 focus（桌面）；Esc/系统返回可关；滚动内容可读屏，不要只以图片传达要点。

### 6.3 测试建议

- Fresh install baseline: no highlights dialog；Onboarding done + old version 0.9.7 → shows once；再次挂载相同 version 不显示；关闭后 store 写 0.9.8。
- 点「查看完整更新说明」打开 `WhatsNewDialog`，完整说明读取失败仍可关闭返回亮点弹窗，不阻塞。
- `AppMeta.version` 注入：不要把 `0.9.8` 写死在新组件内容中（文案 key 用 `{version}`，标题里可无版本）。
- 长英文/马来文/大字号滚动无溢出；暗色对比；新装与升级路径的 store 迁移测试。

---

## 7. 落地步骤 F：后台更新下载（P1）

完整规范见 [`UPDATE_UI_SPEC_V098.md`](UPDATE_UI_SPEC_V098.md)。最小落地顺序：

1. **控制器提升**：`AppUpdateController`（或重构后的 `UpdateTaskController`）由 app-level 提供（在 `LvyuApp`/scope 中持有一个实例或在 `AppScope` 上层通过 InheritedNotifier 暴露），`UpdateDialog`、`ProfilePage` 更新条目、全局胶囊都观察同一实例；修复现有对话框每次 `_ownsController` 自建实例的问题。
2. **控制器补状态**：在 `AppUpdatePhase` 增加 `paused`、`readyToInstall`（或复用已有等价状态）；持久化 `{version, total, received, sha256, url, phase, partPath}` 等；冷启动恢复按规范 §1.1（downloading → paused，ready 保留，版本已升级则清理）。
3. **方法**：`startBackgroundDownload(info)`、`pause()`、`resume()`、`cancel()`、`retry()`、`installNow()` / `retryInstall()`、`onAppResumed()` 与现有逻辑对接；取消清理 `.part`；摘要/签名/Authenticode 校验保持原安全边界。
4. **弹窗**：把新版本面板改成规范 §3 版式；`starting download` 后关闭原更新弹窗或切为进度；动作按 `phase` 路由。
5. **全局胶囊**：在 `AppShell`/app overlay 层挂 `UpdateDock`。手机主壳底部导航上方左停靠，右边留阿游；桌面侧栏右下方左停靠；二级页可按规范只在主壳显示。用 `Semantics(liveRegion)`，节流百分比播报。
6. **Profile 摘要**：`profile_page.dart` 的更新条目读取同一状态（副标题替代单纯的「当前版本」），点击打开同一面板。加 `design/copy/strings_v098.kStrings.json` 新键。
7. **测试**：控制器暂停/继续/恢复/取消、冷启动暂停、待安装保留、权限与安全失败、无总长态、切换页面进度不丢、按钮幂等、宽窄屏/暗色/大字号。

---

## 8. 落地步骤 G：文案接入

1. 打开 [`../copy/strings_v098.kStrings.json`](../copy/strings_v098.kStrings.json)，先按 §0.1 对照已落地键，**只合并尚未存在且决定采用的新键**（目前主要是 `v098.*` 的备选弹窗文案，以及 `about.*` 新页面文案、`update.*` 的可选短标题）；不要盲目整表覆盖现有 `kStrings`。合并后同步任何翻译结构表/审计表（仓库可能有 `ui_text_localization_test` 要求三语完整、占位符一致）。
2. **替换**：`app.name` → `['旅语','Lvyu','Lvyu']`；`app.subtitle`、`app.tagline` 用 JSON 新版本。其它旧键（如 `profile.about`、`profile.aboutBody`、`update.*` 既有安全错误）不强删，避免不必要回归；关于页新内容走 `about.*`，旧卡若保留可继续用旧键或改成新键，但两者不要在同一屏重复相同段落。
3. **新增键分组**：`brand.*`、`v098.*`、`guide.*`（备选同义，现有 `home.guide.*` 已实现）、`about.*`、`update.dock.*`（备选同义，现有 `update.bg.*` 已实现）与 `update.failure.*.title` 等。合并前先跑重复 key 检查：除 `app.name/app.subtitle/app.tagline` 三个明确替换项外，其它设计键均有意避开 v0.9.7 基线；实现中已存在的 `upgrade.*` 不要被覆盖（见 §0.1）。
4. `context.tn` 占位符：键里用 `{version}` `{pct}` `{received}` `{size}` `{step}` `{n}`，传 Map 时用字符串值；`update.dock.downloadingUnknown` 等较长，英文/马来文在更新设置/系统字号大时会换行——胶囊在窄屏可只显示简版 `update.button.downloading` + 进度条/或省略版本，但完整信息留在面板与语义标签里。如果改用短文案，请在 JSON 补充 key 并保持三语同步，不要临时 hardcode。
5. 发布前校对：三亮点与实际实现一致（见 COPY_DECK §4.2）；数据数字动态；`version` 注入；旧的 `profile.about` 若仍出现品牌名「Luyu」需要按 agent-2 迁移方案同步为 `Lvyu`（用户可见处），但不必改兼容存储键内部命名。

---

## 9. 视觉验收：可直接做的检查

### 9.1 关键页面截图清单

在真机/桌面窗口各截一张，放在实现 PR 或测试输出里对照 `design/preview/index.html`：

1. 首页首用卡（第 1 步、最后一步、关闭后重开）+ 亮/暗
2. 关于页完整滚动（顶部 hero、三价值卡、数字票、版本卡、footer）+ 亮/暗
3. 升级亮点弹窗（进入、滚动到底、点查看完整说明、关闭后不再弹）+ 三种语言
4. 更新可用面板（有新版本）、下载中胶囊、暂停再继续、冷启动恢复、校验中、待安装、Android 权限、Windows 安装器已打开、失败、取消
5. 核心板块轻量升级（若做）：课程路线、闯关章、进度手账、我的摘要

### 9.2 代码风格/回归红线

- 不改 `docs/INFORMATION_ARCHITECTURE.md` 的五个一级入口顺序与职责；新指引只是帮助认识已有入口。
- 不引入新状态管理库/新字体/网络资源；学习记录、内容 schema、存档兼容性不变。
- 不修改设计稿目录里的文件当作运行时资源；`design/` 只是设计与素材源。
- 原有安全校验不降级：Windows Authenticode、Android 包名/签名/版本、SHA-256 仍必须验证，UI 文案不得让用户绕过。现有 `update.failure.*` 的长错误解释是安全沟通，不要为了「简洁」删掉。
- 语言测试：新组件在 zh/en/ms 切换后都通过 `context.t` 读取；内容里的中文例句/拼音保持中文。
- 图标不要与现有无意义混用：路线/章节/进度用 Material 语义图标；装饰只放品牌母题，不把花砖当按钮图标。
- 当新色值让某个原有组件的对比度下降（特别是 `accent` 当文字的旧用法），改为 `onAccent` / `warning` 深色或保留旧值仅调默认明暗纸底。可跑 `python design/tools/validate_tokens.py`（若提供）或按 §3.2 表复核。

---

## 10. 最小交付示例（给赶时间的实现路径）

如果时间只够做最小可见升级，按这个顺序也能成立：

1. **品牌 & 色彩（半天内）**：替换 `AppPalette` 两段 + `app.name/subtitle` + 用 `lvyu-app-icon` 生成平台图标 + 用 `lvyu-mark-512.png` 换掉应用内 `BrandMark`（或保留 painter，换成暖阳+双浪配色）。
2. **首用卡（1–1.5 天）**：`HomeGuideCard` 直接消费四张 `guide_step_*.png` + 4 步常量，写入 seen；重开入口先接到「我的 → 帮助与设置」；这是用户最容易感知的体验增量。
3. **升级亮点弹窗（0.5–1 天）**：若保留现有 `UpgradeAnnouncementDialog`，先换顶部 hero 图与样式（`whats-new-hero-1120.png`）；若要采用本包三亮点版，新增/替换组件时用 `v098.*` 并保留原 `WhatsNewDialog`；一次版本 seen，不破坏原完整说明弹窗。
4. **关于页（1 天）**：新增简单独立 `AboutPage`，hero 用 `about-cover-1440.png`，三价值卡 + 动态四数字 + 版本/更新入口 + 本机说明。
5. **后台更新胶囊（已有 controller 后 1–2 天）**：先做全局 controller 与状态机，后做 8 状态组件与测试；先保证暂停/继续/恢复/取消/错误不回归，再打磨动效。

完成后请把实际截图/测试结果与 `design/preview/shots/` 对照；若最终删改任何亮点文案（如未上线后台暂停），请在 `docs/release-notes-v0.9.8.md`、内置 `notes.md` 与 `strings_v098` 中同步，不要留下「说得到但做不到」的 UI 承诺。
