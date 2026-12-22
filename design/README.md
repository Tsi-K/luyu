# 旅语 Lvyu v0.9.8 · 「南洋手帖」创意与视觉设计包

> **主题**：马来西亚文旅中文学习 —— 一眼认出，愿意靠近。
> **方向**：*南洋手帖 · Jalan-Jalan Lvyu*。把 v0.9.7 已有的纸感编辑风格，推进为可触摸的马来西亚日常：暖砂纸、海峡玉、姜黄与娘惹玫红；五脚基骑楼、百叶窗、Kisi 花砖、大红花、咖啡店圆桌与邮戳明信片。
> **范围**：设计阶段只新增 `app-dev/design/**`，未修改 `lib/`、`test/`、`pubspec.yaml`、平台文件或 `assets/`；实际接入由实现 agent（agent-2）完成（见下方接入状态）。设计与文案均已做成可直接采用的形式。
>
> **最终状态（2026-12-22 发布前复核）**：新明暗 AppPalette、默认 swatches、TravelPalette、四张会客插画、1440 版关于封面、1120 版升级公告头图、Windows / Web / Android 品牌图标、应用内新方印 BrandMark、后台更新胶囊避让与断点续传文案均已接入。发布前审核将升级公告改为本版 v0.9.8 四项真实更新（更名、首用指引、南洋手帖、后台下载），完整说明入口移到「我的 → 关于」，并为后台任务补上旧版清理与 Windows 恢复校验。**设计稿是概念蓝图，最终上线形态和差异见 [`FINAL_DESIGN_NOTES_V098.md`](FINAL_DESIGN_NOTES_V098.md)**；关于以「我的」内关于卡呈现，不是独立长页。以源码与 [v0.9.8 发布说明](../docs/release-notes-v0.9.8.md) 为准。

![南洋手帖 v0.9.8 设计总览](preview/shots/01-cover.png)

## 30 秒看懂

| 用户问题 | 设计回答 | 在哪里看 |
| --- | --- | --- |
| 一眼认出这是马来西亚的吗？ | 新方印 + 「马来西亚文旅中文」+ 暖砂/娘惹南洋色板 + 原创骑楼街景封面；不是只有双子塔或热带叶子 | `preview/shots/01-cover.png`、`assets/illustrations/about-cover.svg` |
| 第一次打开，我该从哪里开始？ | 首页内联「初到旅语 · 四步会客」卡：先开口 → 走路线 → 去闯关 → 叫阿游；可跳过、可重开，不遮首页 | `preview/shots/03-guide.png`、交互稿 `preview/index.html#guide` |
| 它和专业学习有什么关系？ | 关于页写成一本手册的「版权页」：使命、三件坚持、动态内容数字、版本入口；语气尊重成年从业者 | `preview/shots/05-about.png`、`06-about-detail.png` |
| 老用户升级后怎么知道变了什么？ | 每版一次的明信片式亮点弹窗，说明更名、首用指引、新视觉与从容更新；完整说明在「我的 → 关于」 | `preview/shots/07-upgrade.png` |
| 下载更新时我不敢离开页面怎么办？ | 后台下载、可暂停/继续、启动恢复；全局胶囊 8 个状态 + 检查更新面板；先安抚、再定位、给下一步 | `preview/shots/08-update.png`、`integration/UPDATE_UI_SPEC_V098.md` |
| 设计能直接落地吗？ | 121 个三语字符串键（zh/en/ms）、亮暗 token 实测对比、SVG + PNG 多尺寸、接入清单与测试建议 | 下方索引 |

## 文件索引

```text
design/
├─ README.md                          ← 你在这里
├─ FINAL_DESIGN_NOTES_V098.md         ← 最终设计说明：设计稿 vs 最终实现逐项对照、R1–R8 处理状态、验收清单
├─ brand/
│  └─ BRAND_GUIDELINES_V098.md       品牌策略、语气、色/字/图形语言、文化把关、网络素材、验收
├─ tokens/
│  ├─ lvyu_v098.tokens.json          亮/暗语义色 + 装饰色 + 字体 + 几何/动效参考 + 对比度记录
│  ├─ lvyu_v098.css                  CSS 变量（预览、发布页、原型共用；@media 减弱动效）
├─ snippets/
│  └─ lvyu_v098_palette.dart.txt     可复制到 lib/design/tokens.dart 的 AppPalette 亮/暗常量
├─ copy/
│  ├─ strings_v098.kStrings.json     三语定稿：key → [zh, en, ms]（121 键：3 替换 + 118 新增）
│  ├─ COPY_DECK_V098.md              中文全文、取舍、各核心板块轻量升级建议、验收
│  └─ upgrade_highlights_v098.md     升级亮点 Markdown（发布说明/商店摘要可直接裁用）
├─ assets/
│  ├─ logo/                          lvyu-mark / lvyu-app-icon / lvyu-mark-mono 的 SVG + PNG
│  ├─ patterns/                      Kisi 花砖无缝平铺（玉色线稿 / 奶白线稿）SVG + 480px PNG
│  └─ illustrations/                 guide-01…04 四张小插画、about-cover、whats-new-hero 的 SVG + PNG
├─ preview/
│  ├─ index.html                     可离线打开的完整设计稿（首用卡可点下一步/上一步/关闭重开）
│  └─ shots/                         1280×800 设计稿截图 01–08 + 03b 首用第 2 步交互态 + 10/11 集成后真实 Web 构建截图（浅色首页/关于）
├─ integration/
│  ├─ INTEGRATION_CHECKLIST_V098.md  按优先级的接入步骤、素材落位、状态/测试建议、最小路径
│  └─ UPDATE_UI_SPEC_V098.md         后台下载状态机、胶囊布局、8 状态表、失败分类、验收
└─ tools/
   └─ validate_design.py             校验对比度、文案三语/占位符、必要素材与 HTML 旧名残留
```

## 怎么看

1. **直接看设计稿**：用浏览器打开 [`preview/index.html`](preview/index.html)（推荐桌面窗口宽 ≥ 1100）。完全离线，字体用 `assets/fonts/`，图片用本目录相对路径。顶部导航可跳转到六个章节；首用卡片可以点「下一步/上一步/步骤点/关闭/重看」。
2. **只读静态图**：看 [`preview/shots/`](preview/shots/) 的 11 张 PNG（1280×800，含 `03b-guide-step2.png` 交互态，以及集成后真实 Web 构建的 `10-app-home-v098.png`、`11-app-about-v098.png`）。真实首页截图包含集成阶段补上的宽屏双子塔明信片相框与「南洋手帖」预设显示名。
3. **拿去写代码**：先看 [`integration/INTEGRATION_CHECKLIST_V098.md`](integration/INTEGRATION_CHECKLIST_V098.md) 的优先级表和「最小交付示例」；它链接到每项具体规格。
4. **只需文案**：直接用 [`copy/strings_v098.kStrings.json`](copy/strings_v098.kStrings.json) 的 `[zh,en,ms]`；`app.name/app.subtitle/app.tagline` 是替换，其余为新增。没有从旧 `kStrings` 删任何键。
5. **只需素材**：用 `assets/**/png/` 的 PNG；SVG 留作改色与高分辨率导出源。**Flutter 不内置 SVG 解析，不为本包新增依赖。**

## 给实现 agent 的最小接入摘要

- **品牌**：`app.name` → `['旅语','Lvyu','Lvyu']`；副标题 → `马来西亚文旅中文`；字标写作 `旅语 Lvyu`（`Lvyu` 只首字母大写；技术 id/包名路径按你的 `lvyu` 迁移）。
- **配色**：替换 `AppPalette.light/dark`；**保留 preset id `santai`**。亮/暗值见 `snippets/lvyu_v098_palette.dart.txt`。`inkMuted` 亮色对比度从旧 4.1 提升到 4.83；新增玫红/姜黄/咖啡只作装饰色，不放进 `AppPalette` 当语义色。
- **字体**：沿用内置 `NotoSerifSC`（展示/金句）、`NotoSansSC`（正文）、`Merriweather`（拉丁展示）、`Inter`（读数/英文）、`NotoSans`（马来文）。不加载网络字体、不覆盖用户已保存的字体偏好。
- **首用卡**：标题建议「初到旅语 · 四步会客」（理由：用户是本地从业者，不是游客）。放在首页头部之后、问候/今日卡附近；纯内联，不遮罩；四步文案/四张插画/交互与 seen 建议见 `COPY_DECK` §2 与接入清单 §4。重开在「我的 → 帮助与设置 → 初用指引」。
- **升级亮点弹窗**：只在「已看过旧版、现在升到 v0.9.8」时弹一次；新装不弹；不与首用遮罩叠加；本设计稿文案使用独立命名空间 `v098.*`（**避免与实现里已占用的 `upgrade.*` 冲突**），顶部图 `whats-new-hero-1120.png`；主按钮关闭并记录已读版本；次链接打开现有完整说明。保留 `WhatsNewDialog` 的完整离线 Markdown 能力。
- **关于页**：独立页/整页；封面 `about-cover-1440.png`（720:420）；三价值卡；四数字从内容包动态读取（不要写死 264/48/24/126）；更新说明标题 `v{version} 更新说明` 由 `AppMeta.version` 注入；如需单独 v0.9.6 专题复用同一 key 传入 0.9.6；不渲染无目标的装饰链接。
- **后台更新**：控制器提升到 app 级共享；`paused`、`readyToInstall` 等语义状态新增或映射；冷启动未完成任务恢复为 paused/ready（不谎称 downloading）；安全校验失败绝不提供绕过。胶囊吸附位置、8 状态与失败映射见 `UPDATE_UI_SPEC_V098.md`。
- **发布前**：升级亮点三条（新视觉、首用指引、后台下载）须与实际上线功能一致；若某功能未上线，同时改 JSON、亮点 Markdown 与发布说明。

## 质量校验

```powershell
# 在 app-dev 目录下：
python design/tools/validate_design.py
```

会检查：

- 亮/暗关键文本与状态色对比度（AA/AAA）；
- `strings_v098.kStrings.json` 每键恰好三语非空、占位符三语一致、关键 key 齐全；
- 必要 SVG/PNG 资产存在。

本包交付前已运行，见最终报告。PNG 导出由 SVG 光栅化得到（RGBA）；设计稿 HTML 已在 Chromium 中截图为 `preview/shots/`，并验证首用卡交互。

## 接入后的真实状态与边界

- **设计包与实现分离**：`design/` 保留完整设计意图、源素材与备选文案；实际 Flutter 代码在 `lib/`（由 agent-2 负责）。最终已落地的是核心子集，**不要把设计稿里的全部画面当作上线截图**。
- **已实现**：新亮/暗 AppPalette（实际 name `jalan-jalan-light` / `malam-jalan-dark`，preset id 仍 `santai`）、默认 swatches、TravelPalette 装饰色、四张 `guide-0*.png` 用于首页四步会客卡（桌面限宽 780、步骤点触控≈44）、1440 版 `about-cover.png` 用于我的→关于卡封面、1120 版 `whats-new-hero.png` 用于升级公告头图（响应式高 172/118、opacity .96、Songket .05）、Windows `.ico`、Web icons/favicon/manifest/首屏色与 Android 五档位图启动图标、应用内 `BrandMark` 新方印 PNG、更新胶囊窄屏左侧停靠让位阿游、仅每 10% 播报、断点续传文案三语修正、首用第 3 步三语准确性修正、升级公告关闭后才写已读。详见 [`FINAL_DESIGN_NOTES_V098.md`](FINAL_DESIGN_NOTES_V098.md) §1–§2。
- **最终实现差异**：升级公告采用本版四项重点（更名、四步会客、新首页、后台下载），未采用 `v098.*` 三亮点备选，头图、配色与丝带保留。关于最终为「我的」内关于卡（封面、色带、口号、起源、本版更新说明入口、重开指引），不是独立长页；三价值卡、动态数字与完整 footer 未上线。课程路线、闯关护照章、进度手账为后续蓝图。
- **最终处理状态**：R1、R2、R3、R5 已修复；发布前审核补齐 R4 的 Android 启动器（五种密度品牌位图、Manifest 指向 `mipmap/ic_launcher`，移除旧占位矢量）；R6 仍为可选低优先；R7、R8 记录为范围决策。新增旧版本缓存清理与 Windows 过期任务校验。最终实际 Web 构建、Flutter 测试与 CI 结果以仓库验证与 Release 为准。
- **键名约定**：当前实现用 `home.guide.*`、`about.origin` / `about.slogan` / `about.whatsNew.*`、`upgrade.*`（本版公告）、`update.bg.*`。本包 `guide.*` / `update.dock.*` 是设计同义备选；`v098.*` 是未上线三亮点备选。**不要整表覆盖现有 kStrings**。
- **资产与素材**：插画均原创风格化表达，不复制官方旅游标志/国旗国徽/宗教符号/受保护传统纹样；对外宣传前仍建议做文化审读。网络素材建议见 `brand/BRAND_GUIDELINES_V098.md` §8：优先用仓库已有且已记版权的照片，本次没有下载新的第三方图片。
- **测试说明**：发布前审核独立运行了全量 Flutter 测试、静态分析与真实 Web 构建；当前测试数与详细范围以 [v0.9.8 发布说明](../docs/release-notes-v0.9.8.md) 和 CI 结果为准。

---

**旅语 Lvyu · 开口，就是风景。**  
*Say it. Open doors. · Cakap, pintu terbuka.*
