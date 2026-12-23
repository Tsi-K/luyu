# 旅语 Lvyu · 设计资料索引

> **当前设计事实来源**：运行时代码在 `lib/design/`（`tokens.dart`、`theme_presets.dart`、`app_theme.dart`、`widgets/`），界面规范见 [`docs/DESIGN.md`](../docs/DESIGN.md)；当前版本的真实 Web 构建截图在 [`docs/screenshots/`](../docs/screenshots/README.md)。本目录只保留设计源素材、最终 tokens、主题/插画规范与只读校验脚本。

## 这里保留什么

```text
design/
├─ README.md                          ← 你在这里：保留范围、清理记录与校验入口
├─ assets/                            ← 运行时/设计源 SVG + PNG：logo、花砖、四张引导插画、关于封面、公告头图
├─ tokens/                            ← 手帖基础 token 记录（lvyu_v098.tokens.json / .css）
├─ tools/
│  ├─ validate_design.py              ← 基础 token 对比度 + 关键资产存在性校验
│  └─ validate_fizz_tokens.py         ← 南洋汽水 8 套色板 WCAG 校验：304 项基准 + 152 项多色扩展 = 456 项
└─ v0910/
   ├─ README.md                       ← v0.9.10 插画与主题交付索引（已按清理结果更新）
   ├─ guide-04-ayou-redesign.md       ← 第四站「会回话的草帽气泡」插画规范
   └─ themes/
      ├─ NANYANG_FIZZ.md              ← 南洋汽水主题规范：v0.9.10 创意方向 + v0.9.11 AppFizzTheme 多彩升级
      ├─ nanyang-fizz.tokens.json     ← 4 主题 × 亮暗 × 22 基础角色 + multicolor 多色角色，与代码逐值同步
      └─ CONTRAST_REPORT.txt          ← validate_fizz_tokens.py 的 UTF-8 输出（456 项全部通过）
```

## v0.9.11 设计目录清理记录

- **已移除的中间稿 / 重复件（连同被替代的 v0910 截图与旧官网图共 99 个已跟踪旧文件）**：`design/v0910/preview/`（概念板 PNG、离线 HTML、58px 与尺寸证明图）、`design/v0910/archive/`（旧版插画归档）、`design/v0910/assets/`（与 `design/assets/illustrations/` 重复的 480/960 PNG 与 SVG 副本）、`design/v0910/tools/` 下的一次性光栅化与制板脚本、`design/preview/`（v0.9.8 蓝图 HTML、v0.9.9 截图画廊与 37 张重复截图副本）、`design/snippets/`（已被 `lib/design/tokens.dart` 取代的旧色板片段）、`design/brand/`、`design/copy/`、`design/integration/`、`FINAL_DESIGN_NOTES_V098.md`（v0.9.8 过程蓝图 / 文案 / 接入记录，已由 `docs/DESIGN.md` 与发布说明取代），以及 `docs/screenshots/v099-*.png`（旧版历史截图，当前版本只保留 `v0910-*.png` 13 张）。
- **保留并更新的内容**：`design/assets/**` 的 SVG 与 PNG（运行时资源源 / 导出母版与校验对象）、`design/tokens/**` 基础 token、v0.9.10 插画与主题规范、最终 fizz tokens 与对比报告、两个只读校验脚本。
- **未改动**：历史发布说明 `docs/release-notes-v0.9.9.md`、`docs/release-notes-v0.9.10.md` 以及所有业务运行时资源（`assets/images/**`、`assets/audio/**`、`assets/content/**` 等）均未删除；v0.9.11 的版本、CHANGELOG、发布说明与当前截图由 lead 收尾更新。
- 校验脚本 `design/tools/validate_design.py` 原本会读取已删除的 v0.9.8 蓝图 HTML 与备选文案 JSON；清理后改为只校验基础 token 对比度、记录值与 10 项关键设计资产，文案/界面回归由 Flutter 的 `test/features/ui_text_localization_test.dart` 等测试负责。

## 南洋汽水 · v0.9.11 多色升级速览

四款汽水主题 `mango`（芒果汽水）、`telang`（蝶豆紫蓝）、`pandan`（斑兰薄荷）、`naga`（火龙粉紫）保留原 id、三语名称、分组、持久化与亮暗基础色板；在 `AppPalette` 上新增 `AppFizzTheme fizz`（手帖经典四套与默认 `santai` 为 `null`，视觉不变），让同一屏同时出现：

- **主色 + 对比色块**：首页三张主线卡分别用三枚不同 `washes` 色块底（配各自 `onWashes` 正文色），卡片图标用实心 `pops` 徽章；
- **多色渐变 / 几何装饰**：首页「今日一句」与闯关主卡改用 3+ 色 `gradient`，页头底部 `FizzGradientBar`、每张滚动页背后的 `FizzBackdrop` 色团与几何彩纸屑、我的身份卡与弹窗的 `FizzRibbon` 四段色带；
- **多色导航 / 图标 / 徽章**：底部五项导航与桌面侧栏各有独立 `pop(i)` 图标色和 `wash(i)` 选中底；设置、我的、闯关等处的 `AppTileGlyph` 按图标稳定分配四色实心徽章；进度指标、学习路线四行、近七日柱状图与闯关特色卡各用不同汽水色；主题选择器为每款汽水画 4 枚色点；
- **可读性**：所有文字 / 图标 / 实心块 / 浅色块 / 渐变组合实测 WCAG AA，详见 [`v0910/themes/NANYANG_FIZZ.md`](v0910/themes/NANYANG_FIZZ.md) 与 [`CONTRAST_REPORT.txt`](v0910/themes/CONTRAST_REPORT.txt)。

## 校验命令（在 `lvyu-dev` 根目录）

```bash
python design/tools/validate_design.py
python design/tools/validate_fizz_tokens.py
flutter test --no-pub test/design/fizz_theme_test.dart test/design/fizz_theme_screen_test.dart
```

**旅语 Lvyu · 开口，就是风景。**
