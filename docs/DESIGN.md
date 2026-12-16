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
引入后把 `AppType.family` 改成 `'LuyuSans'`、`displayFamily` 改成衬线族即可全局生效，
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
4. 明暗 × 窄屏宽屏四种组合各截一张图，放进 `docs/screenshots/`。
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
- **文档与素材口径**：文案使用 `684 条内容 / 384 条板块内容 / 765 条音频`，新岗位短句 42 句（7 岗位 × 6 句）；不再出现旧文档里的「Python 零依赖」或「64 条内容」等过时数字。
