# 旅语 Lvyu v0.9.11 — 不再挡路的浮窗与导览，真正多色的南洋汽水

发布日期：2026-12-23 · 版本 `0.9.11+47`（Android versionCode 47）· 内容、音频、图片与学习记录 schema 仍为 1

这一版集中处理手机上的三件「挡路」小事，并回应上一版主题「大部分界面还是一个颜色」的反馈：后台更新浮窗可以自动收起、拖动和关闭而不停下载；新手指引在小屏自动改用紧凑卡或迷你说明条，避开高亮目标；四款南洋汽水主题重新设计为同屏多色。同时清理了仓库里大量过程稿与重复设计文件。

## 1. 后台更新浮窗：自动收起、可拖、可关，下载不停

原来的浮窗是固定在页面下方的一张常驻卡片，桌面大屏影响不大，但在 Android 手机会持续占据页面底部，挡住阅读与操作。现在 `UpdateStatusOverlay` 是一个会主动让路的状态化浮窗：

- **闲置 4.5 秒自动收起**为带进度环与百分比的小胶囊。点一下或鼠标悬停即可展开；下载、暂停、待授权、就绪、失败等任务阶段变化会按需展开提醒，但普通进度轮询不会反复弹开。
- **整张浮窗可拖动**，移动时按屏幕安全区与底部导航、阿游的避让区域夹取位置，窄屏不会拖到无法触达的屏幕外；位置以归一化坐标保存在 `lvyu.update.overlay.v1`，重新挂载后还原并再次校验边界。
- **新增关闭按钮**：只隐藏浮窗 UI，不调用任务的 `cancel` / `dismiss`，后台下载和进度继续；隐藏时右下角保留带进度环／百分比的恢复入口，任务阶段变化仍会更新它，但不会强行把浮窗弹回来。
- 点击恢复入口后，暂停／继续、重试、待授权／安装等原有操作照常可用；关闭 UI 不等于取消下载，也不会丢失已下载进度或改变安装流程。

改动位于 `lib/features/profile/update_status_pill.dart` 与三语 `lib/core/strings.dart`；新增 `test/features/update_status_overlay_test.dart` 覆盖闲置收起与悬停／阶段展开、关闭后继续任务并可恢复四类操作、拖动边界与位置持久化。

## 2. 新手指引：保留高亮与箭头，小屏说明卡不再挡住目标

11 站的磨砂遮罩、真实控件高亮、金色描边、曲线箭头与步骤说明全部保留；桌面仍使用原完整卡。Android 等短屏按目标与说明卡剩余的空间，自动选择三种密度：

| 模式 | 高度 | 内容 |
| --- | --- | --- |
| 完整卡 | 320 | 桌面原版：标题、正文、提示胶囊、步骤进度与上一步／下一步／跳过 |
| 紧凑卡 | 176 | 标题与步骤进度、可滚动正文、底部操作按钮 |
| 迷你说明条 | 68 | 单行标题＋下一步等操作；可打开「查看完整说明」弹层阅读全文（弹层画在导览自身 Stack 内，不依赖 Navigator） |

布局与滚动同时做了配套修复：

- **先让目标挂载**：课程推荐、闯关地图、关于词条等懒加载目标尚未构建时，先抓住所在页的 `Scrollable` 逐屏滚动直到目标挂载并完成布局。
- **按卡片侧精确对齐**：根据说明卡将占用的上方或下方空间，把目标滚到滚动视口合适边缘；首选一侧被滚动边界挡住时，翻到另一侧重试。固定目标（顶栏齿轮、阿游浮标）不强行滚动。
- **实测高亮与箭头位置**：所有尺寸仍基于目标真实全局矩形测量，遮罩镂空、金色高亮、箭头和步骤号不会因卡片模式或滚动而错位。
- 新增组件测试覆盖 **360×640、390×844、412×915、414×896** 四种 Android 视口下的全部 11 站：逐站断言目标与卡片都在视口内且互不相交、箭头／步骤号／下一步存在、无溢出；360×640 第 5 站另验证迷你说明条可打开完整说明层；原桌面、414 与自动首开／重开测试继续通过。

改动位于 `lib/features/guide/guided_tour.dart`、`lib/core/strings.dart` 与 `test/features/guided_tour_test.dart`。

## 3. 南洋汽水四款主题重设计：同屏多色，不再一套色铺到底

`mango` 芒果汽水、`telang` 蝶豆紫蓝、`pandan` 斑兰薄荷、`naga` 火龙粉紫 保留原 id、中文／English／Bahasa Melayu 名称、分组、默认值、持久化与亮暗两套基础色板；「手帖经典」四套与默认 `santai` 的 `fizz == null`，色值、推导规则与视觉完全不变。

本次在 `AppPalette` 上新增可选 `AppFizzTheme fizz`（`lib/design/tokens.dart`），为每套汽水亮暗色板提供显式多色角色：多段 `gradient` / `onGradient`、四颗实心 `pops` / `onPops`、四块浅彩 `washes` / `onWashes`。四款主题不再是「同一个主色铺满整页」，而是同一屏里同时出现多组协调的汽水色：

- **首页「今日一句」**：三色以上渐变焦点卡、多色装饰气泡与多色点阵，不再是单色深绿。
- **三条主线与学习内容**：首页三张主线卡各用不同的浅彩 `washes` 底，配实心 `pops` 图标徽章；连续学习徽章用汽水实心色。
- **两套导航**：底部五项导航与桌面侧栏各按索引分配独立的图标色 `pop(i)`、选中药丸底 `wash(i)` 与选中图标前景 `onWash(i)`；每页选中色都不同，不再只有一种高亮绿。
- **进度与闯关**：三项指标、四板块进度条／图标、近七日柱状图、学习路线四行、闯关特色卡与主题选择器预览点分别使用不同汽水色。
- **全局装饰与卡片**：每张滚动页背后的 `FizzBackdrop` 多色薄雾、色团与几何彩纸屑（`IgnorePointer` 纯装饰）；顶栏底部渐变饰条、`SectionHeader` 四色渐变竖条、`AppTileGlyph` 四色实心徽章、`NyonyaTileBand` 四枚汽水色，以及「我的」身份卡与弹层的 `FizzRibbon` 色带。
- **亮暗都可用**：四款 × 亮暗共 8 套色板；新增多色前景／背景组合全部实测对比度。校验由每套 38 对扩展到 57 对（19 对多色），共 **456 项全部通过（304 项基线 + 152 项多色扩展）**，最低 4.53:1。另测试色相多样性、8 套组合唯一性，以及四主题 × 亮暗 × 372×820 / 390×844 / 414×896 / 1280×800 × 五个一级页与设置页的真实渲染无溢出。

核心改动：`lib/design/tokens.dart`、`lib/design/theme_presets.dart`、新组件 `lib/design/widgets/fizz_decor.dart`，以及首页、课程、闯关、进度、我的、侧栏、顶栏、卡片、图标徽章、主题选择器等文件；规范与最终 tokens／报告在 `design/v0910/themes/`，校验脚本 `design/tools/validate_fizz_tokens.py`。

## 4. 设计目录清理：只保留最终事实源

仓库中不再保留一次性中间稿与重复件，发布前共移除 **99 个**已跟踪旧文件：

- 移除 `design/v0910/{preview,archive,assets,tools}`：过程概念板 PNG／离线 HTML、58px 与尺寸证明、旧版插画归档、与设计源重复的 480/960 PNG，以及一次性制板／渲染脚本。
- 移除整目录 `design/preview/`（旧蓝图 HTML、v0.9.9 画廊、重复截图副本）、`design/snippets/`、`design/{brand,copy,integration}/`、`design/FINAL_DESIGN_NOTES_V098.md`，以及 `docs/screenshots/v099-*.png` 24 张旧版历史图（以上设计目录清理 85 个）。
- 发布前再以 **18 张 v0.9.11 真实构建截图** `docs/screenshots/v0911-*.png` 替换全部 13 张 `v0910-*.png` 旧界面截图；移除已过时的 `web/product-guide04.png`，并把官网 `product-tour.png`、`product-courses.png`、`product-themes.png` 换成当前真实界面（合计再移除 14 个文件，新增当前截图 18 张）。
- **保留** `design/assets/**` 运行时／设计源 SVG 与 PNG（logo、花砖、四张引导插画、关于封面、公告头图）、基础 token 记录、更新后的 v0.9.10/v0.9.11 主题与图标规范、fizz tokens 与对比报告、两个只读校验脚本，以及当前版本真实 Web 构建截图。业务资源、发布说明、版本内置说明没有被清理动作改动。
- `design/tools/validate_design.py` 重写为不依赖已删蓝图 HTML／文案 JSON，只校验基础 token 对比度与 10 项关键设计资产；`validate_fizz_tokens.py` 移至 `design/tools/`。相关文档与链接同步更新，清理后 `design/` 约 0.9 MB（39 个文件）。

## 5. 升级、发布与验证

- 版本 `0.9.11+47`，Android `versionCode 47`；`applicationId = my.lvyu.lvyu`、课程/音频/图片/学习记录 schema 不变；更新公告已读版本改为 `0.9.11`，旧版用户首开后只提示一次，全新安装不弹。
- 发布附件仍只有四个版本化主文件：`lvyu-android-0.9.11.apk`、`lvyu-web-0.9.11.zip`、`lvyu-windows-0.9.11.zip`、`lvyu-windows-setup-0.9.11.exe`。
- 本地验证：`flutter analyze --no-pub --no-fatal-infos` **无问题**；`flutter test --no-pub` **640 passed / 1 skipped / 0 failed**（跳过项为需显式开启的在线模型 live 测试；新增 18 个用例）；`python design/tools/validate_design.py` 通过；`python design/tools/validate_fizz_tokens.py` **456 项全部通过**；`flutter build web --release --no-pub` 成功，并在 Chromium Web 构建上实测新主题、导览、浮窗与升级公告。
- 当前版本真实截图在 `docs/screenshots/v0911-*.png` 与索引 `docs/screenshots/README.md`；历史 v0.9.9 / v0.9.10 截图与过程演示稿已按要求清理，不再随仓库分发。
- **验证边界**：Android 360/390/412/414 视口适配由 Flutter 组件测试覆盖，拖拽／关闭继续下载由状态机与组件测试覆盖；本机未接实体 Android 设备，原生 APK／Windows 安装包由 tag CI 构建校验。
