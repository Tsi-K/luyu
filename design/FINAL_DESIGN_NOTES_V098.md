# 旅语 Lvyu v0.9.8 · 最终设计说明与实现对照

> **As-built review** · 2026-12-22 · 创意/视觉：agent-1；实现：agent-2。**复核更新：agent-2 已按第一轮校验修复 R1–R5；本文件为最终修订版。**
> 本文件记录「设计稿 → 最终落地」的真实差异、已验收项、范围取舍与后续建议，供发布审阅与以后迭代查阅。
> 本次校验只读 `lib/`、`test/`、`pubspec.yaml`、`assets/`；agent-1 **没有改动任何 lib/test/pubspec/assets 文件**，只更新了 `design/` 文档、名称与校验记录。`design/` 是设计源与说明，不是 app 运行时依赖。

---

## 1. 最终落地的设计

> **发布前审核修订（优先于下文早期复核表）**：升级首开最终展示**本版 v0.9.8 四项更新**（更名、四步会客、新首页、后台下载），完整说明入口移到「我的 → 关于 → 更新说明」（`about.whatsNew.*`、`profile.about.whatsNew`）；账号与更新区不再保留永久更新条目。Android 启动图标已换成五档新品牌位图并移除旧占位矢量。后台任务新增升级完成清理、Windows 持久化来源/摘要校验。下文 2.2/2.3 中「v0.9.6 三项」「about.whatsNew096」等表格为早期记录，以源码、`docs/release-notes-v0.9.8.md` 与实测为准。

**主题**：南洋手帖 · Jalan-Jalan Lvyu。品牌为 `旅语 Lvyu`，副标题「马来西亚文旅中文」，v0.9.8 版本 `0.9.8+44`。

### 1.1 色彩与字体（已逐项核对）

| 项目 | 最终实现 | 与设计稿一致性 |
| --- | --- | --- |
| 默认亮色 `AppPalette.light` | `name: 'jalan-jalan-light'`，22 个语义色字段 | **与设计 token 22/22 完全一致**（agent-1 用脚本逐字段比对；只改了色板内部 name） |
| 默认暗色 `AppPalette.dark` | `name: 'malam-jalan-dark'`，22 个语义色字段 | **22/22 完全一致** |
| 默认主题 id | `AppThemePresets.defaultId = 'santai'`，默认三色 swatches `#0C6B64 / #C08A3E / #B8553A` | 保留旧 id，旧用户设置不失效；其它 terracotta/indigo/rose 预设仍由新 base 派生 |
| 装饰色 | `lib/design/travel_palette.dart` → `TravelPalette.rose/turmeric/kopi`（亮暗成对）；`travel_motifs.dart` 内含同样的装饰色用于 `NyonyaTileBand` | 颜色正确；`TravelPalette` 目前主要被 `travel_theme_test.dart` 引用，业务 UI 尚未直接引用该类（不阻断） |
| 关键对比度 | 亮色 ink/canvas 14.13、inkMuted/canvas 4.83、primary/canvas 5.66、onPrimary/primary 6.36；暗色 ink/canvas 16.16、inkMuted/canvas 7.01 | 达到或超过设计阈值；`test/design/travel_theme_test.dart` 有测试断言 |
| 字体 | 首用卡/升级/关于使用 `NotoSerifSC` 600；正文、按钮沿用内置 Noto/Inter/Merriweather | 未新增网络字体或依赖；用户已有字体偏好未被重置 |

> 备注：`design/tokens/lvyu_v098.tokens.json` 与 `snippets/lvyu_v098_palette.dart.txt` 已同步为最终的 `jalan-jalan-light` / `malam-jalan-dark`；preset id 仍为 `santai`。

### 1.2 图形与素材（已核对 SHA-256）

| 素材 | 最终 app 内位置 | 核对结果 |
| --- | --- | --- |
| 四步会客插画 | `assets/images/travel/guide-01-speak.png` … `guide-04-ayou.png` | 与 `design/assets/illustrations/png/guide-0*.png` **哈希完全一致** |
| 关于页封面 | `assets/images/travel/about-cover.png` | **已修正**：与 `design/.../about-cover-1440.png` 哈希一致（1440×840，163KB），已在 15:50 后复核 |
| 升级公告头图 | `assets/images/travel/whats-new-hero.png` | **已修正**：与 `design/.../whats-new-hero-1120.png` 哈希一致（1120×360，134KB） |
| 代码绘制纹样 | `lib/design/travel_motifs.dart`：`SongketMotif`（原创八瓣星菱格）、`NyonyaTileBand`（娘惹花砖色带） | 实现用代码纹样替代了 PNG Kisi 平铺；不增加包体，颜色取自南洋装饰色。`Songket` 为代码原创几何概括，并非复制具体织物图案。设计源 Kisi SVG/PNG 保留作设计系统备选 |
| 应用图标/平台 | Windows `app_icon.ico` 已重生成；Web `web/icons/Icon-192/512/1024.png`、`manifest.json`、`index.html` favicon（PNG）与 `theme-color #0C6B64`、首屏亮/暗骨架色已更新；Android `drawable/launcher_icon.xml` 仍是旧占位矢量 | Windows/Web 已对齐；**仅 Android 自适应图标仍为旧占位（见 §4 R4）**；iOS 不在本次范围 |
| 应用内 `BrandMark` | **已修正**：改为随包 `assets/images/travel/brand-mark.png`（与 `design/assets/logo/png/lvyu-mark-192.png` 哈希一致）并用 `ClipRRect`；加载失败仍回退原 CustomPainter | 已完成统一；新方印用于所有使用 `BrandMark` 的界面 |

---

## 2. 设计稿 ↔ 最终实现逐项对照

图例：**✅ 对齐** · **🟡 已落地但形式不同（接受/待确认）** · **⚪ 范围取舍未做** · **⚠️ 建议修**

### 2.1 首页首用指引「初到旅语 · 四步会客」

| 设计点 | 最终实现（文件/行为） | 状态 |
| --- | --- | --- |
| 卡片标题/4 步顺序与中文定稿 | `home_guide_card.dart` + `home.guide.eyebrow/step.1..4.*`；先开口→走路线→去闯关→叫阿游；第 3 步最终用「练过的题、开口时长与掌握的内容」，英马同步 | ✅ 对齐 |
| 四张原创插画 | `_stepArt` 指向 `assets/images/travel/guide-0*.png`，每步切换，`excludeFromSemantics`，出错回退图标 | ✅ 素材一致；🟡 展示为顶部左侧 52×42 小主图，不是设计稿右侧 88×66 大图（故事感稍弱，可保留） |
| 深玉渐变 + 金色 CTA + 衬线标题 + 纹样 | `DecoratedBox` 渐变 `#084E49→#0C6B64→#128579`、金边、`SongketMotif(opacity 0.16, cell 30)`、标题 `NotoSerifSC`、金色 FilledButton | ✅ 风味一致；使用代码 Songket 纹而非 Kisi PNG |
| 内联不遮罩、头部之下 | `home_page.dart`：header → 24 间距 → `Align(centerLeft)` + `ConstrainedBox(maxWidth: 780)` 包住 `HomeGuideCard` → LayoutBuilder | ✅ 内联；**已修正桌面宽度**：卡片限制 780 左对齐，手机自然撑满，桌面行宽舒适（R3 已修） |
| 下一步 / 上一步 / 步骤点 / 末步仅关闭 | 全部实现；第 1 步不显示上一步；末步 `home.guide.finish` 关闭；步骤点 key `home.guide.dot.1..4`；步骤点垂直 padding 已增至 18.5 → 触控高度约 44 | ✅ 行为对齐；🟡 上一步为隐藏而非禁用（可接受）；**触控区已修正**（R3 已修） |
| 关闭 X / 跳过指引 / 末步写入 seen | `HomeGuideCard._close` 写 `lvyu.guide.home.v1.seen`；X、跳过、完成都走 `_close`；普通翻页不写 | ✅ 对齐 |
| 重开入口 | 我的 → 关于卡片内 `profile.about.reopenGuide` → `showHomeGuideTour` 底部 sheet（只读回顾，不改 seen；关闭只 pop） | ✅ 已落地；位置在「关于」卡片内，不在独立「帮助与设置」小节 |
| 减弱动效 | `AnimatedSize` / `AnimatedSwitcher` / 点切换在 `disableAnimations` 时 Duration.zero | ✅ 对齐 |
| 无障碍 | 步骤点/按钮有语义；切换动画不抢焦点；但触摸区偏小（见 R3） | 🟡 基本对齐 |

### 2.2 升级后首次弹窗

| 设计点 | 最终实现 | 状态 |
| --- | --- | --- |
| 文案内容 | **按 lead 需求保留 v0.9.6 三项真实更新**（语音评分、更新说明更好读、「我的」焕新）+「欢迎升级到旅语 Lvyu v0.9.8」+ 新名字说明；保留原 `upgrade.*` 键 | 🟡 有意的范围决定；未采用 `v098.*` 三亮点备选（新视觉/首用指引/后台更新）。两套不要混用 |
| 头图/视觉 | `UpgradeAnnouncementDialog`：**已修正**为 `LayoutBuilder` 响应式头图：宽度 ≥480 时高 172、<480 时 118；使用 1120px 高分辨率 `whats-new-hero.png`、opacity 0.96、SongketMotif 降至 0.05；保留左→右深色渐变与标题 `NotoSerifSC`；关闭按钮加深色半透明底（`#66000000`）；底部 `NyonyaTileBand(5)` + 三项 `_UpgradePoint` | ✅ 代码复核已按建议修正（R2 已修）；最终 Flutter 实际截图仍建议实现方/lead 真机确认一次 |
| 每版一次 & 新装不弹 | `UpgradeAnnouncementStore` 键 `lvyu.upgrade.lastAnnouncedVersion.v1`；`shouldAnnounce` 要求存在旧品牌存档前缀（`LegacyStorageKeys.prefix`）且未公告当前版；`UpgradeAnnouncementGate` 首帧后调用 | ✅ 行为对齐 |
| 不可点遮罩关闭 | `barrierDismissible: false`，右上 X / 主按钮可关 | ✅ 对齐 |
| 查看完整说明 | `upgrade.viewNotes` → 关闭公告 → 打开 `WhatsNewDialog(displayVersion: '0.9.6')`；内置 `assets/release_notes/notes.md` 仍是 v0.9.6（标题 `# 旅语 Lvyu v0.9.6`），文案与内容一致 | ✅ 一致（待最终发布说明若切到 v0.9.8 需同步更新此链路与标题；目前发布包 notes 为 0.9.6） |
| 写已读时机 | **已修正**：`maybeShowUpgradeAnnouncement` 先检查 `context.mounted` → `await showDialog`（用户关闭后）→ 再 `await store.markAnnounced()`；注释说明弹窗未渲染即退出时下次仍提醒；测试同步改为关闭后验证 | ✅ 与规范一致（R5 已修） |
| 旧账号迁移/新装 | 迁移由 `legacy_keys.dart` 处理；新装没有旧前缀不弹；`test/features/v098_home_and_upgrade_test.dart` 覆盖仅旧存档公告一次、新装不弹、再进不弹 | ✅ 源码与测试定义对齐 |

> 设计备选 `v098.*`（三亮点）仍完整保存在 `copy/strings_v098.kStrings.json` 与设计稿预览；若未来需要改成「v0.9.8 三个新体验」公告，可直接替换内容，不需要重新设计。

### 2.3 关于页（最终为「我的 → 关于」内的升级区块）

| 设计点 | 最终实现（`profile_page.dart` 约 555–716 行） | 状态 |
| --- | --- | --- |
| 独立 AboutPage / 全屏关于页 | 未新建路由/页面；仍为 Profile 中的「关于」`AppCard` | ⚪ 范围取舍；保留了简单直达 |
| 封面街景插画 | `about-cover.png` **已换成 1440×840 高分辨率版**，在 `AspectRatio(720/420)`、圆角 `AppRadius.md`、`excludeFromSemantics`、加载失败隐藏 | ✅ 结构与清晰度均已对齐（R1 已修） |
| 娘惹色带/品牌标记/口号 | `NyonyaTileBand(6)` + `BrandMark(40)`（已用新方印 PNG）+ `about.slogan`「开口，就是风景。」衬线 clay 色 + 版本号 | ✅ 已落地，品牌标记与设计一致 |
| 品牌故事/使命 | `about.origin`（KL/槟城/马六甲/沙巴）+ 既有 `profile.aboutBody`；完整使命/三价值卡（从现场出发、三种语言一本手册、离线读记录在本机）未迁入 | 🟡 用更短的「起源」替换长使命；三价值卡 ⚪ 未做 |
| 内容数字票（264/48/24/126，动态） | 未出现在关于卡内 | ⚪ 未做（首页/课程仍按真实数据工作） |
| v0.9.6 更新说明入口 | `profile.about.whatsNew096` 高亮卡 → `_openWhatsNewDialog(context, version: '0.9.6')` | ✅ 对齐 lead 要求（`about.whatsNew096.*`） |
| 初用指引重开 | 卡片底部 `profile.about.reopenGuide` → `showHomeGuideTour` | ✅ 已落地 |
| 检查更新/完整记录/GitHub/开源许可/本机说明/页脚 | 检查更新与更新内容入口仍在「账号与更新」Card，不在关于卡内重复；GitHub/许可/本机说明/footer 未出现在关于卡 | 🟡 信息仍在，但关于页不再有本地记录说明；后续可加一段 `about.localNote` 即可 |

**结论**：关于页在 v0.9.8 实际是「有文旅封面、娘惹色带、品牌口号、起源故事、v0.9.6 亮点入口、首用指引重开」的轻量升级卡，不是设计稿的完整长页。这保证改动小、风险低；完整页版本可作为 v0.9.9+ 的路线图，不需要重做设计。

### 2.4 后台更新下载

| 设计点 | 最终实现 | 状态 |
| --- | --- | --- |
| 应用级单例、离开弹窗/切页不中断 | `lib/core/background_update_manager.dart`：`UpdateScope` 挂在应用根；`BackgroundUpdateManager extends ChangeNotifier`；单例持久化 `lvyu.update.task.v1`，`.part` 在缓存 `updates/`；暂停/失败/重启后按 HTTP Range 续传，不支持 Range 自动从头；校验失败删残包重下 | ✅ 设计语义实现（超出静态 UI，含真实恢复逻辑） |
| 状态模型 | `BackgroundUpdatePhase { idle, downloading, paused, verifying, ready, installing, waitingForPermission, installPrompted, failed, cancelled }` | ✅ 比设计稿的 8 个可见状态更完整地覆盖 |
| 冷启动恢复不谎报下载中 | 进程内后台任务；系统挂起/杀进程后下次恢复为 paused/已暂停，由用户点继续；`update.bg.restored`、`needsRestart` 文案覆盖两种恢复 | ✅ 对齐 |
| 手机位置不给阿游遮挡 | `update_status_pill.dart` `UpdateStatusOverlay`：`left:16`，`right: wide ? 16 : 92`，`bottom: wide ? 20 : 82`，居中最大宽 540 | ✅ 已按建议修正（比我们要求的 `right:92` 更宽屏更舒展） |
| 桌面位置 | 宽屏底部居中 maxWidth 540，bottom20；实测分析在 900–1280 宽不会碰到右下角阿游（居中区域远离右侧）；但**没有为带固定底部操作栏的二级页（如关卡结算）单独避让**的逻辑，属于全局 overlay | 🟡 主壳与常见页面 OK；建议真机/宽屏核对关卡结算页底部按钮与 Filled 胶囊是否重叠（上次 code review 未见排除逻辑，可后续关注） |
| 胶囊视觉 | `surfaceRaised` + elevation8 + 边线 + 左侧 5px 状态色条 + 36 图标块 + 标题两行省略 + 进度条；按 phase 着色（primary/warning/success/danger/inkMuted）；每相位一个快捷动作（暂停/继续/重试/立即安装/去授权/知道了） | ✅ 风格一致；取消/次要操作在点击后的 `BackgroundUpdateDialog` 中，和规范允许的简化版一致 |
| 读屏节流 | 去掉整条 liveRegion；仅 `Semantics(liveRegion: state.phase != downloading || state.percent % 10 == 0)` 包住摘要 | ✅ 修复到位；10% 倍数多次重建通常不会重复播报，仍建议实际 TalkBack 验证 |
| 进度与按钮 | 下载/暂停/校验显示 4px 迷你进度条，校验不确定态；FilledButton 36–40 高（有默认最小点击区域）；`paused` 实心 warning/accent 色；`ready` 用 primary 实心；`failed` OutlinedButton 重试 | ✅ 语义与可读性成立；🟡 视觉按钮高度 36 小于设计推荐的 44，需真机确认 Material tap target 仍≥44 无障碍 |
| 背景说明/断点续传文案 | `update.bg.backgroundHint`、`progressRules` 已改为「支持断点续传；无法续传时会重新下载完整安装包，当前版本不受影响」（三语对应），与 manager 行为一致 | ✅ 修正到位 |
| 新版本/可用面板 | 更新弹窗改为 `BackgroundUpdateManager` 入口；后台明细 `BackgroundUpdateDialog` 有进度条、百分比/已接收 MB、摘要、三语文案、NyonyaTileBand | ✅ 基本对齐；设计稿的「三条亮点摘要」未加入（仍按 release notes/原弹窗展示），无碍使用 |
| 「我的」入口动态摘要 | 账号与更新里的检查更新条目仍是固定 `当前版本 v0.9.8`，未按设计稿显示「正在后台下载/待安装」摘要；活动胶囊可见，点击可开明细 | ⚪ 未做，低优先级一致性；可后续用 `backgroundUpdateSummary` 替换副标题 |
| 失败分类 | UI 仍复用 `AppUpdateFailure` 完整分类与 `update.failure.*` 原详细文案；胶囊标题 `update.bg.failed` + 详细原因；安全校验逻辑在 manager 中 | ✅ 语义保留；安全类仍不可绕过（以测试定义检查，未发现绕过入口） |

### 2.5 其它板块

- 首页「今日开口一句」焦点卡：加入淡化的真实课程照片（Petronas 图，22%/16%）+ 深玉渐变 + `SongketMotif(0.16)`，保留原有句/拼音/译文层级；实现了「深玉 + 纹样」方向的一部分，未影响可读性优先级。
- 课程路线、闯关护照章、进度成长手账、我的身份引语：设计稿属于**概念蓝图**，最终 v0.9.8 未实现这些额外视觉改造（也没有改信息架构）；它们仍可作为后续版本路线图，不应被当作已上线功能宣传。
- 全局：默认新色板影响所有页面；旧的背景/纸面色、语义色统一跟随新 token。未发现新硬编码破坏关键对比的问题（新增硬编码颜色均在深玉底/装饰插画上，文字仍用浅奶白/金/墨色）。

---

## 3. 设计稿预览与最终产物的区别一览

| 设计稿里看到的 | 最终 v0.9.8 真实状态 |
| --- | --- |
| 单独全屏「关于旅语」长页（hero 叠字、使命、三价值卡、数字票、完整版本卡、footer） | 我的 → 关于卡：NyonyaTileBand + 街景封面 + 方印/口号/版本 + 起源 + v0.9.6 入口 + 重开指引（轻量升级） |
| 升级弹窗三条「新视觉 / 首用指引 / 后台更新」 | 实际为「欢迎升级到 Lvyu v0.9.8」+ v0.9.6 三项更新（语音评分/更新说明/我的），头图与新配色已采用 |
| 首用卡右侧 88×66 插画、金色底部按钮 | 实际 52×42 插画位于标题左，正文全宽，金色按钮；机制/文案一致 |
| 后台更新胶囊「取消/稍后」等两枚按钮并排 | 实际胶囊只显示一枚按 phase 决定的主按钮；完整操作在点开的 `BackgroundUpdateDialog` 内（取消/继续/重试/稍后/知道了等） |
| 关于页数字 264/48/24/126 | 关于卡未展示；内容数量仍可从内容包动态读，以后若加请勿写死 |
| 全平台新 icon | Windows `.ico`、Web favicon/icons/manifest/主题色与首屏骨架、应用内 `BrandMark` 均已换成新方印/新配色；**仅 Android `drawable/launcher_icon.xml` 仍是旧占位矢量**；iOS 不在本次迁移范围 |

这些差异不影响已承诺给用户的 v0.9.8 核心体验（品牌色、首用卡、关于封面/口号、真实 v0.9.6 说明回看、后台更新），但发布说明/宣传截图应使用**最终实现**的实际画面，不要把设计稿当成已上线截图。

---

## 4. 复核发现与最终处理状态

> 第一轮只读校验（15:47）提出的 R1–R5，agent-2 已于第二轮全部响应。下表为 **15:50 之后重新读取最终代码/文件哈希的复核结果**。R2 的最终 Flutter 画面仍建议由实现方/lead 用一次真机截图做最后视觉确认，不把代码修正等同于截图验收。

| 编号 | 优先级 | 第一轮发现（位置） | 最终处理（已复核） | 状态 |
| --- | --- | --- | --- | --- |
| R1 | P1 · 零代码 | about-cover 为 720×420、whats-new-hero 为 560×180，高分屏发糊 | `assets/images/travel/about-cover.png` 现值 163,152B，与 `design/.../about-cover-1440.png` **哈希一致**；`whats-new-hero.png` 134,043B，与 `whats-new-hero-1120.png` **哈希一致** | ✅ **已修** |
| R2 | P1 · 视觉 | hero 固定 118 高在 560 宽下过度裁切；opacity .72 + SongketMotif .22 叠在含纹样的图上 | `upgrade_announcement.dart` 改为 LayoutBuilder：宽≥480→高 172，<480→118；图 opacity 0.96；`SongketMotif` 降至 0.05；关闭按钮加 `#66000000` 深色底；1120 原图已接入 | ✅ **代码已修**；建议最终截图视觉确认 |
| R3 | P2 · 版式/无障碍 | 首用卡桌面横跨约 1040；步骤点触控仅约 31px 高 | `home_page.dart` 外层 `Align(centerLeft)` + `ConstrainedBox(maxWidth: 780)`；步骤点 padding 改为 `vertical: 18.5, horizontal: 3`，触控高度≈44；插画保持 52×42（属于可接受的设计实现差异） | ✅ **已修** |
| R4 | P3 · 品牌一致性 | Android/Web 图标、Web 主题/首屏色、应用内 BrandMark 仍是旧版 | `BrandMark` 改用 `assets/images/travel/brand-mark.png`（与 `lvyu-mark-192.png` 哈希一致），fallback 保留旧 painter；Web favicon 改 PNG 新图标、`manifest` 增 192/512/1024、`theme-color #0C6B64`、首屏亮 `#F7F1E6`/暗 `#0C1514` 与新配色；**仅 Android `drawable/launcher_icon.xml` 仍为旧占位矢量** | 🟡 **大部分已修**；剩 Android 自适应图标（非阻断） |
| R5 | P3 · 边界 | markAnnounced 在弹窗显示前写入 | `maybeShowUpgradeAnnouncement` 现在 `await showDialog` 关闭后再 `markAnnounced`，并保留 mounted 检查；测试同步 | ✅ **已修** |
| R6 | P3 · 一致性 | 「我的 → 检查更新」副标题固定当前版本，不显示后台任务状态 | 仍固定为当前版本；活动状态在全局胶囊可见，点击可打开明细；`backgroundUpdateSummary()` 已存在，可在后续版本复用 | ⚪ 保留为可选优化（低优先，不阻断） |
| R7 | P3 · 清理 | TravelPalette 未被业务 UI 直接引用；Kisi 平铺 PNG 未进 app；部分设计文案未用 | agent-2 明确保留 TravelPalette 作为装饰 token 与测试用途，motifs 内暂用常量；Kisi 是设计系统备选，app 用代码绘制的 SongketMotif/NyonyaTileBand。无需强行引用 | ✅ 记录为有意决策，不视为缺陷 |
| R8 | P3 · 范围 | 关于长页、三价值卡、动态数字、课程路线/闯关护照章/进度手账未上线 | 设计稿保留为路线图/设计资产；最终说明与 README 已明确实际为「关于升级卡」子集，不对外宣称未上线蓝图 | ✅ 预期已对齐 |

**结论**：第一轮提出的 P1/P2 与低风险边界项均已在实现中处理完毕（R1–R3、R5；R4 只剩 Android 启动器图标）；没有阻断发布的未一致性项。发布方仅需在真实构建上完成一次截图/CI 验收即可。

---

## 5. 验证记录（诚实版）

- **设计包校验**：`python design/tools/validate_design.py` 通过（18 组对比度、121 个三语键、10 项关键资产）。预览截图 `02-direction.png`、`08-update.png` 已随最终色板名称重拍，其余截图沿用已验证版本。
- **代码级比对**：用 Python 逐字段解析 `lib/design/tokens.dart` 的 `AppPalette.light/dark` 与 `design/tokens/lvyu_v098.tokens.json` → 各 22/22 字段一致，name 已同步为 `jalan-jalan-light` / `malam-jalan-dark`。素材 SHA-256 复核：4 张 guide PNG、`about-cover`（1440 版）、`whats-new-hero`（1120 版）、`brand-mark.png`（lvyu-mark-192）均与 design 源一致；Windows `.ico`、Web `Icon-192/512/1024.png` 与 manifest 更新均已核对；Android 启动器仍为旧占位矢量。
- **行为/测试定义审阅**：已阅读 `test/design/travel_theme_test.dart`（默认明暗色对比度、保留 `santai`、装饰色/6 个新资源存在与 pubspec 注册）与 `test/features/v098_home_and_upgrade_test.dart`（首用四步/上一步/下一步/关闭/持久化、窄屏胶囊给阿游留位与明细操作、升级公告仅旧存档一次/新装不弹、关于 v0.9.6 入口与重开指引）；另有 `test/core/background_update_manager_test.dart`。这些测试由实现 agent 编写，**agent-1 尝试本地复跑 targeted tests 时 Flutter wrapper 未在 4 分钟内返回输出，已终止该后台任务，未独立取得测试 pass/fail 结果**；因此本文件不声称「测试通过」，只记录其存在与断言内容。请以 lead/agent-2 的最终 CI/测试输出为准。
- **视觉实测**：设计稿 HTML 在 Chromium 完成截图与首用卡交互验证（见 `preview/shots/`）；**最终 Flutter 页面的最新截图 agent-1 未生成**（`build/agent2-shots*` 为 14:52–15:14 的旧版，早于 15:20+ 的设计接入），第二轮 R1–R5 的复核基于最新代码/哈希/配置读取；R2 的视觉观感仍建议实现方/lead 用实际构建截图确认。
- **范围声明**：agent-1 仅修改 `design/`；最终复核对照 agent-2 回复后的代码状态（约 15:50）。之后若有新改动，以最终代码为准。

---

## 6. 发布前最终检查（可勾选）

- [x] R1 高分辨率两图已替换（哈希与 design 1440/1120 版一致，已复核）。
- [ ] R2 升级公告头图在 360 宽手机、560 逻辑宽桌面、2× 屏各截一张；代码已改（172/118 高、opacity .96、Songket .05、深色关闭底），待最终视觉确认。
- [x] R3 桌面首用卡宽度限制 780 左对齐、手机步骤点触控区≈44（代码已复核）。
- [x] R4 Web/Windows/BrandMark 已换新；Android 自适应图标仍可后续更新（不阻断）。
- [x] R5 升级公告已改为关闭后写已读（代码已复核，测试已同步）。
- [ ] 发布说明/商店截图只写实际功能：新品牌色与材质、首用卡、关于卡封面/v0.9.6 说明入口/重开指引、后台更新断点续传与避让；不宣称完整关于长页或课程路线/护照章等未上线蓝图。
- [ ] `assets/release_notes/notes.md` 与内置 v0.9.6 说明仍匹配升级公告的「回看 v0.9.6 完整说明」；发布正式 v0.9.8 notes 时同步版本/入口。
- [ ] Android 启动器图标（`drawable/launcher_icon.xml` 仍为旧占位矢量）是否纳入 v0.9.8 或明确延期。
- [ ] 最终 CI 全绿（含新增 flutter tests）与窗口缩放/200% 字号截图。

---

## 7. 资产维护约定（给后来者）

- **要改品牌色**：只改 `lib/design/tokens.dart` 的 `AppPalette.light/dark`；同步更新 `design/tokens/*` 与此说明。不要把玫红/姜黄/咖啡/玉色装饰放进语义色表中当状态色。
- **要加新插画**：SVG 源文件放 `design/assets/illustrations/`，导出 PNG 到 `design/assets/illustrations/png/`，再复制到 `assets/images/travel/`；避免只把低分辨率版本放进 app（R1 教训）。插画均原创；外部照片须继续登记 `docs/IMAGE_CREDITS*.md` 并保留署名。
- **要改首用/关于/公告文案**：首用改 `home.guide.*`（三语）；公告内容当前改 `upgrade.*`；关于起源改 `about.origin`。`v098.*` 是另一套备选亮点，不要与 `upgrade.*` 同时显示。任何 UI 文案改动都要同时更新 zh/en/ms。
- **要保持的调性**：暖砂纸、玉色为底；金色只点题；父子孙纹样不叠三层以上（R2 的教训）；不用幼儿园化彩带、连续打卡焦虑与官方旅游标志。

**设计源码与验证入口**：`design/README.md` · `design/preview/index.html` · `design/tools/validate_design.py` · 本文件。
