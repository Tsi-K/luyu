# 旅语 · 设计规范（DESIGN）

> **事实来源**：本文所有数值都来自 `lib/design/tokens.dart`。
> 文档与代码冲突时**以代码为准**，并顺手把本文改对 —— 设计规范一旦和代码不同步，
> 就会变成没人看的装饰品。
>
> 相关文档：[`README.md`](../README.md)（产品与技术总览）、[`MATERIALS.md`](../MATERIALS.md)（待采购素材）、[`ASSETS.md`](ASSETS.md)（素材接入规范）。

---

## 1. 设计原则

1. **像一本印刷考究的地方志，不像一个学习打卡 App。**
   面向马来西亚一线文旅从业者（导游、前台、民宿主），他们要的是「敢开口」的底气，
   不是积分与特效。所以版面安静、留白充足、层级用字重和色彩区分，不用大面积渐变和动效。
2. **颜色取自马来西亚的海岸与蜡染。**
   绿松石（Straits Teal）+ 暖砂（Warm Sand）+ 赤陶（Terracotta），底色是带一点暖调的纸白。
   不做「热带插画绿 + 高饱和橙」那套旅游 App 的默认视觉。
3. **一切常量走 token。**
   页面与组件不得硬编码颜色、间距、圆角、字号、时长；组件只引用语义名
   （`canvas` / `surface` / `ink` / `primary` …），不写十六进制。
4. **中文优先，兼顾三语混排。**
   字号比常见中文 App 大一档、行高 1.6–1.8，拼音与拉丁字母单独定义字间距，
   让汉字、拼音、英文、马来文在同一段里不打架。

---

## 2. 色彩

### 2.1 语义色板

两张色板分别手调，**不是简单反相**：深色下主色提亮、浅底变暗，避免大面积高饱和。

| Token | 语义 | Light `santai-light` | Dark `malam-dark` | 用在哪 |
| --- | --- | --- | --- | --- |
| `canvas` | 页面底色 | `#F6F2EA` | `#0E1413` | 页面背景（暖纸白 / 深墨绿黑） |
| `surface` | 卡片底 | `#FFFDF8` | `#161D1C` | 卡片、面板 |
| `surfaceMuted` | 次级底 | `#EFE9DE` | `#1D2524` | 输入框、未选中态、分组底 |
| `surfaceRaised` | 浮起底 | `#FFFEFA` | `#212A28` | 弹层、底部导航 |
| `line` | 描边 | `#E0D8C9` | `#2C3735` | 分隔线、卡片描边、输入框边 |
| `lineSoft` | 弱描边 | `#EDE7DB` | `#232D2B` | 列表内分隔线 |
| `ink` | 主文本 | `#1B2422` | `#F1EEE6` | 标题、正文主体 |
| `inkSecondary` | 次文本 | `#4A5755` | `#B9C3C0` | 说明、副标题 |
| `inkMuted` | 弱文本 | `#6B7876` | `#8B9894` | 拼音、计数、占位（**不用于正文**） |
| `inkInverse` | 反白文本 | `#F7F4EC` | `#12201E` | 深色块上的文字 |
| `primary` | 品牌主色 | `#0E6B66` | `#4FC0B4` | 主按钮、进度、选中态 |
| `primaryPressed` | 主色按下 | `#0A524E` | `#72D3C8` | 主按钮按下态 |
| `primarySoft` | 主色浅底 | `#DCEAE6` | `#1B3432` | 标签底、选中底 |
| `onPrimary` | 主色上文字 | `#FFFFFF` | `#06201D` | 主按钮文字 |
| `accent` | 辅色（暖砂） | `#C39A5F` | `#E0C08A` | 连续天数、待办等少量点缀 |
| `accentSoft` | 辅色浅底 | `#F3E7D2` | `#2C2419` | 徽章底 |
| `onAccent` | 辅色上文字 | `#2A1F10` | `#20180C` | 徽章文字 |
| `clay` | 强调（赤陶） | `#B4593C` | `#D98A6B` | 引语竖线、第二个指标 |
| `success` | 成功 | `#2E7D5B` | `#67C79A` | 答对、完成、第三指标 |
| `warning` | 提醒 | `#B0771C` | `#E0B45F` | 待复习、剩余题量 |
| `danger` | 危险 | `#B4472F` | `#E08A73` | 答错、破坏性操作 |
| `shadow` | 阴影基色 | `#1B2422` | `#000000` | 阴影取色（配 `fade()`） |

**为什么这样取色**

- **不用纯白 `#FFFFFF` 与纯黑 `#000000` 做底。** 纸感暖白 + 墨绿黑长时间阅读不刺眼，
  也更接近旅行手册的材质；纯白在夜间模式下会「发光」。
- **主色压饱和度。** `#0E6B66` 比常见的 `#00BCD4` 一类低饱和得多，放在大面积色块上不刺眼，
  又足够表达「海」的联想。
- **强调色克制。** `clay` / `accent` 只出现在「需要你注意」的地方（连续天数、未完成、引语），
  不做装饰性铺色，否则整屏都在喊。
- **深色是独立设计的一套。** 深色把 `primary` 提到 `#4FC0B4`、`primarySoft` 压到 `#1B3432`，
  因为深底上高饱和的大色块会视觉疲劳。

### 2.2 对比度（实测，WCAG 2.1 公式）

| 组合 | 比值 | 结论 |
| --- | --- | --- |
| Light `ink` / `canvas` | 14.2:1 | 远超 AA（4.5:1） |
| Light `inkSecondary` / `canvas` | 6.8:1 | 通过 AA |
| Light `inkMuted` / `canvas` | 4.1:1 | **略低于 AA**，仅用于拼音/计数等辅助信息（≥13.5px） |
| Light `primary` / `canvas` | 5.7:1 | 通过 AA（可作正文强调色） |
| Light `onPrimary` / `primary` | 6.3:1 | 主按钮文字通过 AA |
| Light `clay` / `canvas` | 4.2:1 | 装饰与图标可用，长文本不用 |
| Dark `ink` / `canvas` | 16.1:1 | 远超 AA |
| Dark `inkSecondary` / `canvas` | 10.3:1 | 通过 AA |
| Dark `inkMuted` / `canvas` | 6.2:1 | 通过 AA |

> 深色主题的弱文本反而更安全（6.2:1），浅色主题的 `inkMuted` 是这套色板里最紧的一处：
> 需要放长句时请改用 `inkSecondary`。

### 2.3 插画色阶 `CoverTone`（不参与语义配色）

代码绘制的封面 / 插画占位从 6 组**成对色**里取色，固定顺序、索引稳定
（`CoverPalette.byIndex(int)`，数据层用 `toneIndex` 存索引）：

| 索引 | 名称 | base | deep | wash |
| --- | --- | --- | --- | --- |
| 0 | `teal` | `#12786F` | `#07514C` | `#D9E9E4` |
| 1 | `sand` | `#C08A45` | `#8A5C24` | `#F3E4CC` |
| 2 | `clay` | `#B25B3E` | `#7E3A25` | `#F2DBD1` |
| 3 | `indigo` | `#3F5B8A` | `#26385C` | `#DEE4F0` |
| 4 | `moss` | `#5A7550` | `#37492F` | `#E2EADB` |
| 5 | `dusk` | `#6C5B7B` | `#453852` | `#E7E0EC` |

三色分工：`base` 主块、`deep` 深部（阴影/叠加）、`wash` 浅底（大面积留白）。
换真实插画时这组色仍保留，作为「图没加载出来」的兜底色。

### 2.4 用色规则

- 透明度一律走 `fade(color, 0~1)`（`tokens.dart` 顶部），**不要用 `withOpacity`**
  —— 后者在新版 Flutter 已弃用；`fade()` 内部用 `withAlpha`，3.x 全版本可用。
- 需要「同色不同浓」时派生，不要新造一个十六进制。
- 新增语义色必须同时补 light / dark 两套，并在本节表格登记。

---

## 3. 字体与字阶

### 3.1 字族策略

`AppType.family = null`、`AppType.displayFamily = null` —— **首版不嵌字体文件，跟随系统**：

| 平台 | 实际字族 | 说明 |
| --- | --- | --- |
| iOS | SF Pro / PingFang SC | 中文最稳 |
| Android | Roboto / Noto Sans SC | |
| Web | 系统无衬线 | 打包体积最小 |

理由：中文字体动辄 4–8 MB，首版引入会让 Web 首屏与安装包体积翻倍；
正式版只计划嵌一个做子集化的可变字重（见 `MATERIALS.md` §4）。
引入后把 `AppType.family` 改成 `'LvyuSans'`、`displayFamily` 改成衬线族即可全局生效，
页面代码不用动。

### 3.2 字阶（`AppType.textTheme`）

字号比常见中文 App 大一档；`height` 是倍数行高。

| TextTheme 槽位 | 字号 | 字重 | 行高 | 字距 | 用途 |
| --- | --- | --- | --- | --- | --- |
| `displayLarge` | 34 | w600 | 1.24 | 0.4 | 成绩大数字、启动页主标题 |
| `displayMedium` | 28 | w600 | 1.28 | 0.4 | 页面主标题 |
| `displaySmall` | 24 | w600 | 1.32 | 0.3 | 区块标题 |
| `headlineLarge` | 22 | w600 | 1.36 | 0.2 | 卡片大标题 |
| `headlineMedium` | 20 | w600 | 1.40 | 0.2 | 对话角色名 |
| `headlineSmall` | 18 | w600 | 1.44 | 0.2 | 卡片标题 |
| `titleLarge` | 17 | w600 | 1.50 | 0.2 | 列表主文本、按钮 |
| `titleMedium` | 16 | w600 | 1.50 | 0.2 | 小节标题 |
| `titleSmall` | 14.5 | w600 | 1.50 | 0.2 | 紧凑标题 |
| `bodyLarge` | 17 | w400 | 1.78 | 0.3 | 对话正文、长段落 |
| `bodyMedium` | 15.5 | w400 | 1.75 | 0.3 | 说明文字 |
| `bodySmall` | 13.5 | w400 | 1.66 | 0.25 | 注释、副标题 |
| `labelLarge` | 15 | w600 | 1.40 | 0.4 | 按钮文字 |
| `labelMedium` | 13 | w500 | 1.40 | 0.6 | 标签 |
| `labelSmall` | 11.5 | w500 | 1.40 | 0.8 | 徽章、eyebrow |

**为什么是这几个数**

- **正文行高 1.75–1.78。** 中英马混排时拉丁字母的 x-height 与汉字方块差异大，
  行高窄了会「挤成一片」；这是本套字阶里最关键的一个数字。
- **不用 w700。** 中文 w700 在低分辨率屏上会糊成一团，w600 已经足够拉开层级。
- **小字号配字距。** ≤13.5px 时给 0.25–0.8 的字距（`labelSmall` 到 0.8），中文小字才不糊；
  汉字大字（`hanzi`）反而给到 1.2，让单字有呼吸。

### 3.3 专用样式

| 方法 | 默认 | 用途 |
| --- | --- | --- |
| `AppType.pinyin(p, size: 13)` | w400 / 行高 1.45 / 字距 0.7 / `inkMuted` | 拼音注音，视觉上从属于汉字 |
| `AppType.hanzi(p, size: 26, weight: w500)` | 行高 1.45 / 字距 1.2 / `ink` | 生词卡、对话主句 |
| `AppType.eyebrow(p)` | 11 / w600 / 字距 1.6 / `inkMuted` | 英文/马来文全大写小标签 |

### 3.4 行长

正文容器由 `ContentFrame` 收敛宽度，手机上左右留 `AppSpace.page = 20`，
所以任何页面都不会出现一行 120 字的长句。

宽屏处理在应用外壳层，不再使用手机外框：

- 视口 ≥900 时由 `AppShell`（`lib/features/shell/app_shell.dart`）显示 232 宽的
  `AppSideRail`（品牌、四个导航入口、本机学习说明），内容区在右侧；
- 内容由 `ContentFrame` 居中收敛到 `contentMaxWidth = 1000`，`AppTopBar` 同步使用
  这一最大宽度；首页使用 `homeMaxWidth = 1080` 并在 ≥900 时切换为两栏；
- 视口 <900 时保持底部导航与单栏；引导页由 `onboardingMaxWidth = 760` 居中限宽。

`AppLayout.pagePadding`（= 20）仍是所有页面共用的水平边距。页面内部沿用同一套
间距与字号 token，侧栏模式只改变外壳与内容最大宽度，不做另一套数据。

---

## 4. 间距与栅格

`AppSpace` 是 **4pt 基线**的 t 恤码体系：

| Token | 值 | 典型用途 |
| --- | --- | --- |
| `xxs` | 2 | 图标与文字的贴合修正 |
| `xs` | 4 | 图标与文本 |
| `sm` | 8 | 行内元素、标签间距 |
| `md` | 12 | 卡片内元素间距 |
| `lg` | 16 | 卡片内边距 |
| `xl` | 20 | 卡片内边距（大）、按钮内边距 |
| `x2l` | 24 | 区块内边距 |
| `x3l` | 32 | 区块上下留白 |
| `x4l` | 40 | 首屏标题上方 |
| `x5l` | 56 | 空状态插画高度 |
| `x6l` | 72 | 引导页大留白 |
| `page` | 20 | 页面左右安全边距 |
| `section` | 28 | 相邻区块之间的呼吸距离 |

**规则**

- 只用上表的值，不出现 `13`、`18` 这类「看起来差不多」的数。
- 区块之间用 `section`（28）而不是 `x3l`（32）：28 比 32 更紧，长列表不会散架；
  真正的「章节分割」再用 32/40。
- 卡片内边距默认 `lg`，信息密度高的卡片（如设置项）降为 `md`。
- 页头、正文、底部导航共用 `AppLayout.pagePadding`：无返回键的页头**不得**插入
  额外占位，否则标题会退到 24，比正文多让 4px。

### 4.1 外壳与断点（`AppLayout`）

| Token | 值 | 说明 |
| --- | --- | --- |
| `sidebarBreakpoint` | 900 | ≥ 此值使用左侧导航栏，< 此值使用底部导航 |
| `sideRailWidth` | 232 | 左侧导航栏宽度 |
| `contentMaxWidth` | 1000 | `ContentFrame` 与顶栏的统一居中最大宽度 |
| `homeMaxWidth` | 1080 | 首页两栏布局的最大宽度 |
| `onboardingMaxWidth` | 760 | 引导页内容最大宽度 |
| `pagePadding` | 20 | 所有页面共用的水平边距（= `AppSpace.page`） |

---

## 5. 形状

### 5.1 圆角 `AppRadius`

| Token | 值 | 用途 |
| --- | --- | --- |
| `xs` | 6 | 小缩略图、输入框内元素 |
| `sm` | 10 | 按钮、输入框、小卡片 |
| `md` | 14 | 标准卡片 |
| `lg` | 20 | 大卡片、底部弹层 |
| `xl` | 28 | 引导页大卡、对话框 |
| `pill` | 999 | 胶囊标签、圆形按钮 |

预置 `BorderRadius`：`rXs` / `rSm` / `rMd` / `rLg` / `rXl` / `rPill`，以及只圆上两角的
`topLg`（底部弹层用）。

**规则**：大容器用大圆角、小控件用小圆角（卡片 14–20，控件 6–10）。
不要「什么都是 12」——统一圆角会让界面显得像工具而不是出版物。

### 5.2 描边 `AppStroke`

| Token | 值 | 用途 |
| --- | --- | --- |
| `hair` | 1 | 分隔线、卡片描边 |
| `thick` | 1.5 | 强调描边、进度条底 |
| `ring` | 2 | 选中环、焦点环 |

深色主题**优先用描边而不是阴影**区分层级（黑色阴影在深底上看不见，只会脏）。

---

## 6. 阴影与层级

`AppShadow.of(context, level: 0|1|2)`：

| level | Light | Dark |
| --- | --- | --- |
| `0` | 无 | 无 |
| `1`（默认） | `shadow 6%` blur 18 / y+6 ＋ `shadow 4%` blur 3 / y+1 | `black 45%` blur 24 / y+8 |
| `2`（浮起） | `shadow 10%` blur 32 / y+14 ＋ `shadow 5%` blur 6 / y+2 | `black 45%` blur 48 / y+16 |

**为什么是两档低对比大扩散**：靠「环境光」而不是「黑边」塑造层次，
这是印刷品的手感；一档阴影两三层叠黑边，立刻变成 2015 年的 Material 卡片。
深色下阴影几乎不可见，层级改由 `surfaceRaised` 的亮度差 + `line` 描边表达。

---

## 7. 动效

### 7.1 时长与曲线

| Token | 值 | 用途 |
| --- | --- | --- |
| `instant` | 90ms | 按下反馈、颜色过渡 |
| `fast` | 140ms | 小元素进出、图标切换 |
| `base` | 220ms | 默认：卡片展开、Toast |
| `slow` | 340ms | 大面积转场、页面内层级切换 |
| `page` | 380ms | 路由推入/推出 |

| Curve | 值 | 用途 |
| --- | --- | --- |
| `enter` | `Curves.easeOutCubic` | 元素进场 |
| `exit` | `Curves.easeInCubic` | 元素退场 |
| `emphasized` | `Curves.easeInOutCubic` | 状态变化、展开/收起 |
| `spring` | `Curves.easeOutBack` | 翻牌、弹层（少量回弹） |

### 7.2 使用规则

- **不进场的元素不加动画。** 首屏静态内容直接出现，只有「因为用户操作才出现」的元素才动。
- 一次交互只动一个层级：要么内容动，要么容器动，不要同时推两层。
- 时长跟着「移动距离」走：小元素 90–140ms，整屏 380ms，中间值不要乱用。
- 所有动画必须能被打断（用 `AnimatedX` 的隐式动画或 `AnimationController` + `forward`），
  不做「必须播完才能继续」的阻塞式动画。

### 7.3 页面转场（`pageTransitionsTheme`）

写在 `lib/design/app_theme.dart`，保持各平台的原生手感：

| 平台 | builder | 效果 |
| --- | --- | --- |
| Android | `ZoomPageTransitionsBuilder` | Material 3 的缩放淡入 |
| iOS / macOS | `CupertinoPageTransitionsBuilder` | 横向推入 + 前页视差 |
| Windows / Linux / Fuchsia | `FadeUpwardsPageTransitionsBuilder` | 上浮淡入 |

> **维护备注（Flutter 3.47+）**：`CupertinoPageTransitionsBuilder` 定义在
> `package:flutter/cupertino.dart`，`material.dart` 不再转出它 —— 因此
> `app_theme.dart` 顶部按名引入：`import 'package:flutter/cupertino.dart' show
> CupertinoPageTransitionsBuilder;`。它的构造函数是 `const`，可以直接放进
> `PageTransitionsTheme` 的 const map。若将来框架把这个 builder 迁走，
> 只需替换该文件的这两行，转场语义（iOS 横推）不变。

---

## 8. 图标

- 全部用内置 `Icons.*`（Apache 2.0，无额外文件、随树摇裁剪），
  **不引 SVG 图标包**（见 `MATERIALS.md` §5）。
- 语义键 → 图标的唯一映射在 `lib/core/glyphs.dart`（`glyphFor` / `themeGlyph`）。
  数据层只存字符串，替换视觉方案时只改这一个文件。
- 尺寸：正文行内 16–18，列表前导 22（`iconTheme` 默认），强调 24–28。
- 图标颜色跟文本走（`inkMuted` / `inkSecondary` / `primary`），不单独配色。

---

## 9. 无障碍与可用性

- 可点区域 ≥ 44×44（`AppButton` / `AppListTile` 已按此设置最小高度）。
- 语义标签：图片型占位（`SceneCover` / `AvatarMark`）用 `Semantics(label:)` 描述，
  装饰性图形标 `excludeSemantics: true`。
- 三语切换后布局不得溢出：文案表 `lib/core/strings.dart` 的马来文/英文普遍比中文长
  30–60%，任何定宽文本都要允许换行（`maxLines` 只在列表标题上用 1–2 行）。
- 深色主题必须单独走一遍：不要假设浅色下的对比度能直接继承。

---

## 10. 改设计时的流程

1. 改 `lib/design/tokens.dart`（唯一的常量来源）。
2. 若是新增语义色/新字阶，**同时**补 light 与 dark，并更新本文对应表格。
3. `flutter analyze` 必须 0 issue；`flutter build web --release` 必须通过。
4. 明暗 × 窄屏宽屏四种组合各截一张图，放进 `docs/screenshots/`；当前图集、来源与拍摄边界见 [`docs/screenshots/README.md`](screenshots/README.md)。
5. 若改动影响素材规格（尺寸、留白、风格），同步更新 `ASSETS.md` 与 `MATERIALS.md`。

---

## 11. 首页、板块与学习关系（v0.6.0）

这一版没有更换色板与字阶，而是重排了首屏的信息优先级，并把四个板块之间的教学先后显性化：

- **首页是一条学习路线，不是入口宫格**。从上到下：品牌刊头（Logo + 头像）→ 日期、问候、连续学习 → 继续上次的课 → 今日开口一句 → 四步学习路线（学表达 / 讲一段 / 进场景 / 开口说）→ 口语训练台 → 场景推荐 → 今日学习记录。每屏只保留一个主动作，旧的四宫格 `BoardGrid` 不再出现在首页。
- **编辑式头图与留白**。板块页顶部使用整幅讲解照片或代码绘制的色块头图，叠加标题、导语与学习进度；正文列表改用 `SectionHeader` + `AppCard` 分组，组间留 `AppSpace.section`，与首页节奏一致。没有对应照片的讲解继续由 `GuideThumb` 兜底。
- **「下一步」出现在内容结束的位置**。表达详情底部给关联对话 / 讲解入口，讲解详情底部给「去练这一篇」，对话页给同主题表达，口语题顶部给「这一题来自讲解」。这些入口由 `lib/content/learning_relations.dart` 推导，文案与路由集中在页面层，不改变内容 JSON 契约。
- **岗位与目标进入首页**。引导页保存的岗位决定「今日开口一句」所在分组与推荐顺序，每日目标分钟数进入今日学习卡的分母；未完成引导时使用默认值，不影响既有用户记录。
- **引导页用实景照片开场**。三页价值卡头图使用已有授权照片（`guide/klcc.jpg`、`scene/checkin.jpg`、`scene/dining.jpg`），叠加由深到浅的黑色渐变与图标徽标，照片加载失败时回退到 `SceneCover`。图片面积固定 232 高、`AppRadius.lg` 圆角，与后面的标题、正文保持 `AppSpace.x3l` 留白。
- **绝对不新增硬编码颜色**：新增卡片仍从 `AppPalette` 与 `AppCardTone` 取色，圆角用 `AppRadius`，间距用 `AppSpace`。板块头图上的文字覆盖必须落在图片暗部或半透明蒙层上，保证对比度。

---

## 12. 等级与岗位（v0.6.1）

- **一套分级语言**：内容源继续用 `A0 / A1 / A2`，界面显示统一为 `Pre-A1 · 起步 / A1 · 入门 / A2 · 基础`；映射与说明集中在 `lib/core/level_guide.dart`，不在页面里散写等级文案。
- **等级标准可查**：引导页、学习档案编辑器里的「查看等级标准」打开 `showLevelGuideSheet`，说明是面向本 App 的自我评估参考，不是 CEFR / HSK 官方认证；底部脚注说明 `Pre-A1` 是 A1 之前的起步阶段（源数据记作 A0），并注明 CEFR 描述参考欧洲委员会自我评估表。
- **岗位是学习入口，不是标签**：引导页与档案编辑都可改岗位，保存后写回 `AccountController` 与 `SettingsController`；个人页身份行显示 `岗位 · 城市 · 等级`，并出现「岗位短句」入口（`Routes.openRolePhrases`）。
- **岗位短句页**：`RolePhrasesPage` 复用内容详情页（播放 / 跟读 / 收藏一致），按 Pre-A1 / A1 / A2 分组展示该岗位 6 句；顶部有等级标准入口。首页「按你的岗位」卡展示 2 句今日句和 `已完成 / 6`，并倾斜「今日开口一句」与推荐对话的顺序；内容 / 音频均走同一条管线和学习记录。
- **首页与板块的等级标记**：岗位短句组显示 `A0–A2` 区间（由组内句子推导），普通分组与课程页显示单一级别；等级标签只用于理解与筛选，不锁定任何内容。
- **文档与素材口径**：文案使用 `684 条内容 / 384 条板块内容 / 765 条内容包音频`（0.8.8 起另加学院听辨与语音挑战 26 条，共 791 条随包音频），新岗位短句 42 句（7 岗位 × 6 句）；不再出现旧文档里的「Python 零依赖」或「64 条内容」等过时数字。

---

## 13. 交班台（v0.7.0，入口已由 §14 重构）

交班台是第一个不围绕「听—录—评分」展开的学习模块，界面重点是对话本身、可拼的话块和最后那张交班条：

- **首页墨色主卡**：沿用首页主卡的深墨渐变语言，左上「交班台 · 岗位」小标，右侧金色圆形箭头作为进入推荐值班卡的主行动，下方胶囊「值班台 · 3 张值班卡」进总览。卡内直接给当前岗位的下一个交班处境、钩子与「3 轮对话 / 1 张交班条 / 约 3 分钟」；已完成档位时换成勾选图标与「这一档已交过班 · 可再走一遍」，不堆数字。
- **值班台是档案柜而不是仪表盘**：顶部介绍与「已交出去 N 张交班条 · 只保存在这台设备里」一行；下面是 3 张 `AppCard` 值班卡，每张给出岗位 / 档位 / 情境标题 / 开场客人一句话，以及状态胶囊（未完成 / 已完成某档 / 查看最近交班条）。最近一次交班条只在有记录时出现，四栏直接展示，不做折叠。
- **值班卡页的三段式**：窄屏单栏依次是「简报与材料 → 对话（含便笺）→ 回应区」，宽屏在简报下分左右两栏，左对话右便笺；对话不再用大气泡堆满屏幕，客人/学习者气泡以描边与底色区分，客人反应随所选话块变化并即时插入。回应区的话块可多选（最多 2–3 块），选中高亮为主色描边并显示序号；便笺用浅色 `AppCard` 承载「要记住的信息」和「便笺里已有」，避免学习者来回翻聊天记录。
- **档位选择器**：A0 / A1 / A2 用 `AppChoiceChip` 并排，下方一行说明当前档位会拿到哪类话块（起步句 / 承接句 / 周全句）；切换档位会重开本轮，但保留已完成的档案。A2 不显示「安抚 / 问清 / 解释条件」标签，避免话块变成提示题。
- **交班条是一张可带走的纸**：完成页先给结果标题与说明，再展示四栏交接字段和一条「回到值班台」主按钮、「再走一遍」次按钮；四栏采用紧凑两列布局，长译文允许换行，手机上不出现孤字。交班条字段与用户刚才选出的四栏选项一致。
- **颜色与形状**：不新增色相；交班台卡使用 `AppCardTone.primary` / `surface`，深色下仍由 `AppCard` 自动换前景；话块高亮用 `AppPalette.primary` 与 `primarySoft`，危险提示沿用现有 `AppColorScheme.danger`，不自行写十六进制颜色。
- **文案**：面向学习者用「交班台 / 值班台 / 交班条 / 交接单」，面向客人用其身份（陈姐 / 阿明 / 林女士）而不是「NPC」；交班台原型提供中文与英文两套界面文案（`handover_copy.dart`），马来语界面暂以英文兜底，沿用内容层译文同一策略；中文优先短句，英文可略长但不得截断信息。

---

## 14. 交班台入口重构：双线值班图（v0.8.0）

v0.7.0 的旧三轮对话与交班条保留为兼容历史的「交班模式」，而新的主学习路径由 academy 的 13 站目录承载，交班台首页从「介绍新练法 + 平铺卡片 + 原型说明」改为**一张可操作的南洋中文通关图**。完整信息架构、国际三级文案、角色／复习数据模型及剩余工作见 [`plans/2026-12-18-v0.8.0-handover-ia-ux.md`](plans/2026-12-18-v0.8.0-handover-ia-ux.md)，本节只记已落地的视觉规则：

- **两张页签级别的线合成一张纸面大卡**：`01 岗位线` 为 8 枚可换行的圆角站点片（机场接机…应急求助），`02 地点线` 为 5 个相连编号站点（吉隆坡→槟城→马六甲→沙巴→砂拉越）。两线独立解锁、都是可选站点；同一时间只选中一站。地点线选中前的路线为绿松石实线，其余为纸色虚线。
- **状态不靠颜色单独表达**：岗位片 已选=绿松石实心并带圆点；已通关=勾；锁定=锁；每条线首站默认开放。地点站 已选=实心编号；已通关=勾圆；可开始=主色描边；锁定=锁。锁定站可点开读目标、CEFR 描述、地点/角色、钩子、阶段与先修条件，但**不渲染主按钮**，不制造死路。
- **当前站班前卡只给一个主行动**：卡内读 `context.academy` 的真实 `JourneyNode` 与星级：状态小标（可开始/进行中/已通关/待解锁）＋路线标＋标题＋副标题（含 A1/A2/B1 任务难度）＋地点·角色＋钩子＋可横滑的阶段轨迹（已过阶段带勾、星标与 1–3 数字）。可进入时唯一实心主按钮按状态为「开始闯关／继续闯关／再练一次，刷新星级／再走一遍」，进入 `Routes.openJourneyNode`。
- **页面不再存一份进度**：底部进度行直接读 `AcademyController` 的岗位线/地点线通关数、累计星数与连续天数；旧 `lvyu.shifts.v1` 的交班条只在非空时作为更弱的灰色历史行「已交出去 N 张交班条」，不参与 academy 解锁。
- **文化桥就是地点上的一句提醒**：选中站归属的城市（岗位站按 `node.place` 映射，如机场接机→吉隆坡、酒店入住→槟城、景点讲解→马六甲、应急求助→沙巴）决定底部「过桥一句」浅砂提示；点它或右上「文化桥」开底部弹层，先列当地卡再列通用卡。五张 `CultureBridgeCard` 全部中／英／马来文，是可立即使用的行为建议；弹层主按钮「去文化桥做一题」进入 academy 的 15 题案例页，不在本地复制题库。
- **阿游是全局随行浮标，不是入口宫格**：代码绘制的草帽导游头像（暖砂草帽、赤陶腰带与笑纹、绿松石马甲，无新图片依赖）＋名称徽标，挂在全局 `MaterialApp.builder` 的顶层 Overlay 之上。**v0.9.9 起默认停靠左下角小字上方、高亮关闭**：保留暖阳金强调色描边、1px 中性外轮廓与不透明名称牌，不画光晕；宽屏主框架与仍显示侧栏的二级页都停在左侧栏底部提醒条/标语上方约 110px，窄屏停在底部导航上方 12px 的左侧。默认位置不写回存档；用户拖动或方向键微调后才把归一化坐标写入 `AcademyController` 的 `mascotDx/mascotDy`，已保存位置仍优先，不强制搬动。设置页「阿游的浮窗外观」可主动开启高亮光环并调整大小（0.85–1.25×）、不透明度（0.55–1.0）与五套强调色。提示 / 聊天由 `AyouAssistantController` 与端侧 AI 服务驱动，见 `docs/AI.md`。
- **回炉入口按需出现**：`ShiftDeskPage` 的 `dueReviewCount` 可注入覆盖；默认实时读 `context.academy.dueReviewCount()`。为 0 时完全不占版面，大于 0 时在地图卡下方出现一张 `回炉站 · 今天 N 题` 的可点卡片，进入 `Routes.openReview`。旧生词 SRS 尚未合并到同一队列（见规格 §6.5）。
- **不再把实现细节放在学习现场**：首页深色主卡已改由 `context.academy` 驱动，整卡直达 `recommendedNode`，胶囊为「打开通关图 · 八岗五站」与「学习总览与错题本」；地图页删除旧「新练法」大卡、`_DeskNote` 原型说明与「只保存在这台设备里」尾注；任务页删除交班前的本机保存提示。新页面只保留学习向文案「卡住了？点开阿游，随时问一句」和回炉节奏解释。
- **组件与 token**：仅用现有 `AppCard`、`AppButton`、`AppTag` 及 `AppPalette` / `AppSpace` / `AppRadius` / `AppMotion` / `AppShadow`，无硬编码颜色。站点、岗位片、按钮均 ≥44 高；站点片带 `Semantics(button,selected,label)`；`AnimatedSwitcher`、`AnimatedContainer` 与浮标吸附尊重 `MediaQuery.disableAnimationsOf`。新页面导航/状态三语文案用页面内 `_text` + `L10nText`；节点标题、副标题、钩子、阶段名沿用 academy 的中文学习内容为主语言。阿游用 `ayouText`，不等同于旧 `handoverText` 的中英双语策略。
- **文件**：本轮交班台改造在 `lib/features/handover/shift_desk_page.dart`、`culture_bridge_catalog.dart`、`ayou_companion.dart`；数据/控制器/页面在 `lib/features/academy/`（由 academy 负责）；测试为 `test/features/handover/desk_journey_map_test.dart` 与兼容更新的 `shift_flow_test.dart`。已删除草稿 `pass_map_models.dart` / `pass_map_catalog.dart`，避免与真实 `kJourneyNodes` 目录形成两个事实来源。

---

## 15. 语音证据口径、更新说明与「我的」个人化（v0.9.6）

- **语音证据统一用原始 PCM**：此前 `SpeechEnergy.logFrames` 对 `current - 0.97 × previous` 的预加重结果取固定 log-RMS 门限，与 ASR「原始峰值 / 平均绝对值」判静音的口径不一致，偏安静或低频的真实讲话可能被识别出文字却在评分侧被误判无声。现在能量帧直接对原始 PCM 加 Hann 窗求 RMS；当有识别文字但能量仍不足时使用 `ScoreStatus.unverifiedSpeech`，原因说明音量过低 / 有效语音太短；`silent` 只用于同时没有可用文字的情况。结果卡不显示伪 0 分，只列事实和重录建议。
- **更新说明是排版后的可滚动阅读面板**：`ReleaseNotesView` 不露原始 Markdown 标记，用原生 `Text` / `RichText` / `Icon` / `InkWell` 呈现标题、列表、粗体、代码与链接；面板高度为屏高约 40%（180–320px）并内部滚动，外层弹窗保留下载进度与操作按钮。2026-12-20 语言口径回退后，Release 说明只维护中文单份（`docs/release-notes-${GITHUB_REF_NAME}.md`），README 与下载页才保留三语；组件对旧三语正文的按段解析与预览标签仅作兼容，不作为新发布说明要求。
- **「我的」身份与偏好**：身份卡用代码绘制的 8 款 `ProfileAvatar`（Material 图标 + CoverPalette 渐变，无上传）替代单一首字圆；头像、个性签名与每日目标存入 `LocalAccount` 可选字段（旧存档自动回退），首页右上头像复用同一份头像。学习偏好卡把每日目标、拼音、示范音语速与阿游提醒放到前面，全部沿用现有 `SettingsController` / `AyouAssistantController` 持久化状态，不复制第二份；右上角齿轮仍是完整设置入口。首次引导不展示可选个人化字段，保持短表单。

---

## 16. 界面提示三语与学习内容保留中文（v0.9.7）

- **分层规则**：可操作的内容（标题 / 眉标、按钮、空状态、提示、反馈、工具提示、读屏语义）跟界面语言走；练习的汉语本体（例句、拼音、词块、目标句、选项文本、脚本、对话正文及其正确答案）保持中文，避免把正在学说的句子一并翻译掉。内容中若出现中文示例，只把它嵌在三语指导句中，不替换示例。
- **基础训练营**：`foundation_l10n.dart` 以课程与步骤 id 索引英 / 马译文；未匹配 id 自动回退原文，不崩。6 课与加练步骤均映射，界面中文默认不变。自然长度按 `320–414` 宽与大字重新检查。
- **更新内容弹窗**：`WhatsNewDialog` 读取 `assets/release_notes/notes.md`（打包前由 `tools/sync_release_notes.py` 从当版中文说明复制原字节）。安装后离线可用；无 `GBK` / 替换字符软解码，非法 UTF-8 进入失败重试状态。Markdown 表格降为行、粗体与行内代码可读、长正文内部滚动。弹窗保留关闭按钮与返回，不拦截更新器下载进度。
- **例外**：内容加载错误页与纯排错反馈留给开发者；品牌式首页问候与日期，以及生词卡结束语沿用中文阅读语境。新界面不将开发者排错文案冒充用户学习提示。

---

## 17. 南洋手帖、四步会客与更新首开（v0.9.8）

- **品牌与颜色**：用户可见名称统一为旅语 Lvyu。默认预设 id 仍为 `santai`（旧偏好不失效），显示名「南洋手帖 / Jalan-Jalan」；纸面暖砂、深玉主色、宋吉金和赤陶构成亮色体系，暗色为夜玉。娘惹玫红 / 姜黄 / 咖啡棕只作装饰，不承载语义。设计源与色板记录留在 `design/`，应用运行时只用已随包的 PNG、代码纹样与现有授权实拍。
- **首页首用指引（v0.9.8 历史，v0.9.9 已替换）**：「初到旅语 · 四步会客」为不遮罩的内联卡，头部后展示。第 1 步今日一句，第 2 步课程四线，第 3 步闯关与进度，第 4 步阿游与「我的」；四张原创插画随步骤切换，标题用衬线，深玉底上保留高对比的浅文字与金色按钮。支持步骤点（触控 ≥44）与上一步 / 下一步 / 跳过 / 关闭；路由离开仍保留当前步，直到用户真正关闭才写 `lvyu.guide.home.v1.seen`。关闭之后只藏在「关于 → 初用指引」里可重开。
- **关于区块**：`ProfilePage` 的关于卡按「封面街屋 → 方印 / 口号 / 版本 → 起源段落 → 更新说明入口 → 初用指引」排列。关于卡不是独立长页，不伪造设计稿中未上线的内容数字卡。
- **更新说明与通告**：`assets/release_notes/notes.md` 为当前版本完整中文单语正文，由发布前脚本从 `docs/release-notes-vX.Y.Z.md` 按原字节同步。`UpgradeAnnouncementDialog` 只在旧版升级后首开弹一次，四张要点卡（更名、四步会客、视觉、后台下载）对应本版真实内容，底部可直接打开 `WhatsNewDialog` 完整说明。新装不弹并记录当前版本，后续版本按版本号差异提醒。入口没有留在账号与更新区，避免与「关于」重复。
- **后台更新的视觉**：低干扰的底部胶囊只展示阶段摘要、一条主操作与保持移动的迷你进度条；进度不播报每一块数据，以 10% 为读屏节流。窄屏右侧避让阿游，宽屏居中。明细用 `BackgroundUpdateDialog`（进度条、阶段说明、暂停 / 继续 / 取消 / 安装），失败只展示本地化分类，技术诊断留在状态对象和日志而非界面正文。
- **边界**：后台下载是应用进程内任务，能跨页面与弹窗存活并在重启后从暂停恢复；不冒充 Android 前台服务。应用被系统冻结或杀掉后不声称仍在下载；本地升级已完成会清掉旧任务和缓存，避免再次提示安装。

---

## 18. v0.9.9：聚光灯带路、自定义头像、阿游左下与身份对齐

- **导览从内联卡升级为 11 站全屏引导**：`showGuidedTour` 把 `GuidedTourOverlay` 插入阿游所注册的最外层 `Overlay`（`GuidedTourOverlayHost`），因而能覆盖桌面常驻侧栏、遮住交互并高亮左下角阿游；不是只覆盖 Navigator 正文的页面路由。`CustomPaint` 以 even-odd 磨砂遮罩挖出真实控件的圆角矩形，金边 + `_TourArrowPainter` 曲线箭头 + 自动避让屏边的 `_TourCard`。站点通过 `TourTargets` 静态锚点与嵌入页条件挂载量取实时矩形；`Scrollable.ensureVisible` 处理课程推荐整卡入画，懒加载的关于条目则从已挂载锚点迭代滚到底，显式 `scheduleFrame` 保证量取进入下一帧。自动切换首页/课程/闯关/进度/我的，最后揭晓阿游；导览期间控制器暂停 bubble、主动提醒，不覆盖用户设置。`PrefsGuidedTourStore` 以 `lvyu.guide.coachmark.v1.seen` 单独标记；保留 `showHomeGuideTour` 四步图文 BottomSheet 为「初用指引」回顾，关于新增「界面导览」随时重开。
- **自定义头像**：`avatar_media.dart` 用 `file_picker` 读取本机图片（上限 12MB）并由 `image` 做方向矫正、居中裁方、256×256 JPEG（quality 82，最多 512KB），Base64 存 `LocalAccount.customAvatar`；选择器保留 8 个预设并增加「我的照片 / 换一张照片 / 移除自定义头像」，仅存本机。半圆根因：22px 编辑徽标 `right:-2,bottom:-2` 伸出 `CircleBorder` 交互层且被 `Clip.antiAlias` 裁切；现徽标收进边界、交互 `Material` 不再裁剪，视觉与语义完整。损坏或超限自定义数据回退默认预设。
- **阿游位置**：宽屏默认左上移 110px（无论 shell 或仍见侧栏的 push 页），窄屏保持底栏上方左侧，不遮挡 `sideRail.note` / `sideRail.tagline`；保存位置仍优先。
- **更新说明与公告**：v0.9.9 公告四张要点卡更新为身份对齐、聚光灯导览、自定义头像、阿游位置；内置中文正文见 `assets/release_notes/notes.md`，与 `docs/release-notes-v0.9.9.md` 字节同步。关于保留四步图文回顾并新增聚光灯重开。
- **身份与迁移边界**：Windows 仅版本化安装器，Android `applicationId=my.lvyu.lvyu`，旧 Android 沙箱无法自动迁入；Windows 首次启动自动迁移旧 `%APPDATA%\Luyu\Luyu` 数据到 `%APPDATA%\Lvyu\Lvyu`，细节见 v0.9.9 发布说明。
- **视觉证据（v0.9.12 清理后）**：`docs/screenshots/` 只保留 18 张 v0.9.12 最终 Web 构建实拍（`v0912-*.png`，含个人快捷工具条桌面／390／360／320、外观快捷面板、四款汽水首页与亮暗、导览桌面与手机、关于／更新说明／公告）；旧 v0.9.11 截图已替换，`design/preview/shots/` 重复副本、v0.9.9/v0.9.10 旧截图、v0.9.8 蓝图 HTML 均已移除。当前规范与色板见 `design/v0910/themes/`、`design/tools/`。

---

## 19. v0.9.10：南洋汽水四款主题与第四站「会回话的草帽气泡」

- **第四站图标**：原 `guide-04-ayou.png` 是带完整五官/腮红/发丝的小人像，在 58×46 下细节发糊且冷浅绿底与前三张暖砂静物不一致。新图案用一个金色草帽 + 深玉对话气泡 + 三个奶白回话点构成两个大轮廓，帽带加入玫红与第一站大红花彩蛋，底色回到 `#F1E3C9` 暖砂；去掉写实脸部与碎点，让 58×46 仍清楚。运行时仍是 480×360 RGBA 原路径资源，SVG 源与设计副本同步；插画规范见 `design/v0910/guide-04-ayou-redesign.md`。
- **主题体系分为两组**：`AppThemeCollection.heritage`（`santai` 南洋手帖、`terracotta` 暖砂陶土、`indigo` 槟城靛蓝、`rose` 扶桑玫红，id/色值/派生规则不变）与 `fizz`（`mango` 芒果汽水、`telang` 蝶豆紫蓝、`pandan` 斑兰薄荷、`naga` 火龙粉紫）。`AppThemePreset` 增加 `collection`；`AppThemePresets.all` 保持经典在前、汽水在后，`inCollection` 供分组展示，`byId` 校验并回退默认。
- **汽水色板规则**：亮色为高饱和浅彩纸面 + 深饱和主色按钮/文字 + 少量撞色点睛；暗色为深彩色表面 + 霓虹主色 + 奶白正文。`primary` 同时承担实心按钮底色与文字/图标色，所以每一套的 `onPrimary` 均按 `primary` 对比度选定；正文、次级、弱文字、主色、按压态、强调标签、薄底标签等 38 组基础组合全部实测 ≥4.5:1（最低 4.53:1）；v0.9.11 再扩展 19 组多色组合（每套 57 对、8 套共 456 项）。tokens 与报告在 `design/v0910/themes/`，校验脚本在 `design/tools/`。
- **选择与持久化**：主题 id 仍存 `lvyu.settings.v1.themePreset`，不新增键；设置页和「我的 → 外观」都使用分组 `ThemePresetPicker`（左列经典/汽水，四列宽屏、两列窄屏、三语名称、≥44 触控区与语义选中）。「我的」主题面板改可滚动，矮屏大字号不会截掉第二组；切换即时生效，8 套全部可持久化往返。
- **通用可读性修复**：`AppTag` 的 clay/success/danger 薄底先与 `p.surface` 做 `Color.alphaBlend`，避免半透明叠色随父表面变化；handover 的 accentSoft 徽标/图标由 `onAccent` 改 `ink`，亮暗两套都清楚。v0.9.10 不改变默认主题，也不强制已有用户换肤。

---

## 20. v0.9.11：多彩汽水主题、自适应新手导览与后台下载浮窗

- **多彩汽水主题（mango / telang / pandan / naga）**：`AppPalette` 新增可空 `AppFizzTheme fizz`（`gradient/onGradient`、4 枚 `pops/onPops`、4 枚 `washes/onWashes`）；手帖经典四套与默认 `santai` 的 `fizz == null`，色值与视觉不变。四款汽水保留原 id、三语名称、分组与 `lvyu.settings.v1.themePreset` 持久化，从「同色系换皮」升级为同屏多色：
  - **焦点渐变卡**：首页「今日一句」与闯关主卡改用 `fizz.gradient` 三色渐变 + 右侧多色气泡；`AppTopBar` / `AppBarLite` 底部加 `FizzGradientBar`。
  - **对比色块卡**：首页三张主线卡分别用 `washes[0..2]` 作卡片底色、`onWashes` 作正文色，图标用 `pops` 实心徽章 + `onPops`；资料/设置/进度等处的 `AppTileGlyph` 按图标稳定分配四色实心徽章。
  - **多色导航与数据强调**：底部五项导航与桌面侧栏各有 `pop(i)` 图标色、`wash(i)` 选中底与 `onWash(i)` 选中图标；进度指标、四板块进度条、近七日柱状图、学习路线四行、闯关特色卡、首页连续学习徽章与主题选择器缩略色点分别使用多枚汽水色。
  - **氛围与纹样**：`FizzBackdrop`（`IgnorePointer` + `RepaintBoundary`）铺在 `AppScrollView`、课程与闯关列表背后，画多色薄雾、色团与几何彩纸屑；`NyonyaTileBand` 在汽水主题改用四枚汽水色，我的身份卡加 `FizzRibbon`。
  - **可读性**：每套 57 对（38 基础 + 19 多色）实测 WCAG AA，8 套共 456 项全部通过；色相测试保证同一套至少 2 枚 `pops` 与主色相差 ≥35°、整体最大色相差 ≥80°，8 套 `pops/gradient/washes` 组合唯一。`test/design/fizz_theme_test.dart`、`test/design/fizz_theme_screen_test.dart` 覆盖四主题 × 亮暗 × 372/390/414/桌面 × 五个一级页 + 设置页。
- **后台下载浮窗**：`UpdateStatusOverlay` 从固定底部胶囊升级为可交互浮窗：闲置 4.5s 自动收成只占小面积的迷你进度胶囊；点击迷你态、鼠标悬停或任务阶段变化（开始 / 暂停 / 待授权 / 就绪 / 失败等）按需展开，普通进度轮询不反复弹开；可拖动并夹在安全区（含窄屏 / 底部导航 / 阿游避让），归一化坐标写入 `lvyu.update.overlay.v1` 并按新尺寸还原；「关闭浮窗」只隐藏 UI，不调用取消/清除任务，右下角保留带进度环与百分比的恢复入口；重新打开后暂停 / 继续 / 重试 / 安装照常。明细弹窗与 `BackgroundUpdateManager` 状态机、断点续传不变。
- **自适应新手导览（11 站）**：保留高亮 + 箭头 + 说明卡；手机短屏按剩余空间自动选择完整卡（320）、紧凑卡（176，标题 + 可滚动正文 + 操作）或迷你说明条（68，标题单行 + 详情弹窗入口 + 操作），布局只选能完整放在目标上方或下方且不重叠的档位。每站先确保懒加载锚点已挂载（课程推荐、闯关地图、关于词条），再按卡片将要占用的上/下侧把目标滚到滚动视口边缘，失败时尝试另一侧；目标、卡片都在视口内，高亮与箭头继续用实测全局矩形。桌面仍用原有完整卡与避让规则。测试覆盖 360×640、390×844、412×915、414×896 全 11 站的目标 / 卡片在视口内且不相交，以及 360×640 第 5 站迷你条的完整说明弹窗。
- **设计目录清理**：移除 `design/v0910/{preview,archive,assets,tools}` 过程稿与重复副本、`design/preview/`（旧蓝图、画廊、重复截图）、`design/snippets`、`design/{brand,copy,integration}`、`FINAL_DESIGN_NOTES_V098.md` 以及 `docs/screenshots/v099-*.png`；再用 18 张 v0.9.11 真实截图替换 13 张 `v0910-*.png`，移除旧官网图 `web/product-guide04.png`（共移除 99 个旧文件）。保留 `design/assets/**` SVG/PNG、`design/tokens/**`、v0.9.10 插画与主题规范、最终 fizz tokens/报告与 `design/tools/{validate_design,validate_fizz_tokens}.py`，并同步更新 `design/README.md`、`design/v0910/README.md`、`docs/screenshots/README.md` 与本节。

---

## 21. v0.9.12：「我的」个人快捷工具条与导览任意起点高光

- **顶栏密度**：桌面 ≥900 用 `ProfileQuickBarMode.full`：外观与主题、语言、学习目标、更新状态四枚 46×46 热区（内部 36×36 圆角小邮票）+ 短竖线 + 设置齿轮；普通手机 360/390 用 `compact`：外观、语言、更新 + 齿轮；<360 或 `textScaler > 1` 用 `overflow`：「外观 + 更多」+ 齿轮，更多底部面板收纳语言/学习目标/更新。标题在左、工具簇只占右侧约 245px，不铺满。
- **主题化小邮票**：`fizz` 主题底用 `AppFizzTheme.wash(tone)`、图标 `onWash(tone)`、描边取 `pop(tone)` 淡化；手帖经典用 warning/primary/clay/success 以克制浅底呈现；齿轮用实心 `primary` + `onPrimary` 作稳定锚点，「更多」用中性 `surfaceMuted` 不参与彩色轮换。所有图标有 Tooltip、语义标签与提示、聚焦环、按压/悬停态，状态由图标+圆点/进度环+读屏文案共同表达，不只靠颜色。
- **快捷动作不是重复设置页**：外观底部面板把明暗三选一与 8 套主题色点预览放在同一处，点选即时生效，另给字号字体入口；语言复用现有三语面板；学习目标把页面滚到学习偏好卡并叠加 1800ms、不拦截点击的短高亮，尊重减弱动态；更新图标空闲预检一次，有新版显示小圆点，后台任务下载/暂停/校验/安装时显示进度环，点击仅恢复更新浮层、不打断任务。关于、初用指引、头像等高/低频内容仍留页内，不新增无功能的装饰图标。
- **导览第 8 站修复**：`TabScrollRegistry` 登记五个一级页纵向 controller；`_ensureTargetMounted` 在顶部锚点被懒加载回收时仍能取得滚动位置，未挂载时先回顶再逐屏找回；`_startTargetTracking` 连续 8 帧确认目标真实矩形稳定（最多 60 帧）后再用同一矩形绘制遮罩高光孔、箭头目标与卡片避让，消除 380ms 切页动效与 Web 滚动回弹／懒加载 extent 更新导致的过期高亮。新增 6 个回归覆盖桌面/Android 从关于底部重开及全部一级页深滚动偏移重开；11 站逐站断言 `真实目标 ≈ hole ≈ arrow.target` 且卡片不遮目标。
- **Android 更新下载**：更新检查/前台/后台下载默认走 `createUpdateHttpClient()`（Android 读 `ConnectivityManager.defaultProxy` 的 host:port，经既有 MethodChannel `getHttpProxy`；无代理/PAC/VPN 回退 DIRECT），并由 `sendUpdateDownloadRequest` 显式逐跳处理 GitHub HTTPS 302，每跳保留 `Range` 与 `Accept/UA/Accept-Encoding: identity`；APK 资产优先精确匹配 `lvyu-android-<version>.apk` 且拒绝非 HTTPS/错版本。设计上保留现有校验与安装流程，不降低 SHA/签名/版本门槛。

