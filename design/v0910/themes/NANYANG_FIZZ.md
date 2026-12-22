# 南洋汽水 / Nanyang Fizz · v0.9.10 主题创意方向

> **创意命题**：把马来西亚街边冰室的四杯颜色，装进旅语的界面。
> 南洋手帖是老师傅的纸感笔记——温暖、稳、耐读；南洋汽水是下课/下班后和同事去 mamak 档喝的那杯冰饮——明亮、冒泡、有点想笑。两者不打架：一个管日常的安心，一个管「今天也敢开口」的好心情。

![南洋汽水四款主题亮暗预览](../preview/nanyang-fizz-board.png)

> 上图是可离线打开的 [`preview/nanyang-fizz.html`](../preview/nanyang-fizz.html) 的概念预览，界面为说明配色用途的**模拟稿，不是上线截图**。最终运行时实现由 UI 设计师 agent-25 完成于 `lib/design/theme_presets.dart`、主题选择器与测试；本文档与 tokens 已逐一对照最终代码，**代码是唯一运行时事实来源**。

---

## 1. 从参考图取什么、不取什么

参考图吸引人的不是某个具体 App 的版式，而是四件事：**大块的紫蓝/明黄/薄荷/粉紫、几乎发光的纯色、圆润的胶囊形、以及「汽水一样往上冒」的年轻劲儿**。旅语的版本只提炼这份色彩情绪，再从本地日常重新命名、配对与落地：

| 参考图给的启发 | 旅语的原创翻译 | 刻意不采用 |
| --- | --- | --- |
| 紫蓝 + 柠檬黄：聪明、电光感 | **蝶豆紫蓝**：蝶豆花遇青柠由蓝变紫的南洋饮料记忆；亮色是薰衣草牛奶纸面，暗色是午夜靛紫与霓虹黄 | 不做参考图的茄子形角色、皇冠、眼睛或任何吉祥物轮廓 |
| 明黄 + 亮绿：晴天、活力 | **芒果汽水**：成熟芒果黄的整页纸面，配皇家紫的意外撞色；暗色变茄紫夜色里的霓虹芒果与蜜桃 | 不照搬参考图的柠檬黄底绿条界面、按钮位置或插画 |
| 薄荷绿：清爽、治愈 | **斑兰薄荷**：把薄荷/斑兰的凉意铺成三层纸面，深松绿稳住操作；暗色是雨后松林的荧光薄荷 | 不做成通用「绿色健康 App」，不堆写实斑兰叶或椰子剪贴画 |
| 粉紫：甜、表达欲、庆祝 | **火龙粉紫**：火龙果奶昔粉与深玫紫；暗色霓虹玫粉配明黄、薰衣草紫，像果籽星芒 | 不复制参考图粉紫角色、名字、品牌字样、图表或屏幕构图 |

**保留旅语的骨架**：四套只是配色预设（AppPalette）与选择器分组；字体、组件体系、间距、触控面积与原有四套「手帖经典」不变。新主题用色大胆，但正文仍回到高对比墨色，语义状态色只在各自表面通过 AA。

---

## 2. 四款风味一览（以最终实现名为准）

| id | 中文名 | English / Bahasa Melayu | 一句话情绪 | 亮色主导 | 暗色主导 |
| --- | --- | --- | --- | --- | --- |
| `telang` | **蝶豆紫蓝** | Blue pea violet · Ungu bunga telang | 挤一滴青柠，黄昏就从蓝变成了紫。 | 薰衣草牛奶底 + 深蝶豆紫蓝按钮；柠檬黄/莓紫点睛 | 午夜靛紫底 + 霓虹柠檬黄主操作；薄荷青/亮粉气泡 |
| `mango` | **芒果汽水** | Mango fizz · Soda mangga | 把今天的好天气，开瓶装进杯子。 | 整页熟芒果黄纸面 + 皇家紫按钮；珊瑚/深松青对比 | 茄紫夜色 + 霓虹芒果黄主操作；蜜桃珊瑚/汽水青 |
| `pandan` | **斑兰薄荷** | Pandan mint · Pudina pandan | 一口凉风，把紧绷的句子慢慢念顺。 | 三层薄荷冰沙纸面 + 深松绿按钮；柠檬黄/莓粉 | 深松林翡翠 + 霓虹薄荷主操作；柠檬黄/西瓜粉 |
| `naga` | **火龙粉紫** | Dragonfruit punch · Soda buah naga | 晚霞也要冒个泡，今天的小进步值得被看见。 | 火龙果奶昔粉纸面 + 深玫紫按钮；明黄/电光靛紫 | 茄紫酒夜色 + 霓虹玫粉主操作；明黄/长春花紫 |

应用内分组标题：中文 **南洋汽水** / English **Nanyang fizz** / Bahasa Melayu **Soda Nanyang**（`theme.group.fizz`）。四款名称与 `theme.preset.{mango,telang,pandan,naga}` 三语一致。

---

## 3. 每款的方向、配色与视觉要点

配色字段全部沿用既有 `AppPalette` 的 22 个角色。完整精确值见 [`nanyang-fizz.tokens.json`](nanyang-fizz.tokens.json)；下表列最能定义气质的色与它们**实际如何分工**。

### 01 · 蝶豆紫蓝 `telang` · Blue pea violet

**情绪**：微醺暮色、好奇、聪明的俏皮、夜间学习的专注。像蝶豆花气泡水被挤进一滴青柠，从蓝紫过渡到紫红的那个瞬间。

| 角色 | 亮色（`telang-fizz-light`） | 暗色（`telang-fizz-dark`） |
| --- | --- | --- |
| 纸面/底 `canvas` | `#EDE8FF` 薰衣草牛奶 | `#130D40` 午夜靛紫 |
| 主色 `primary` / `onPrimary` | `#4C2BD6` 电光蝶豆紫 / `#FFFFFF` | `#FFE04D` 霓虹柠檬黄 / `#1E134D` |
| 辅色 `accent` / `onAccent` | `#FFC83D` 柠檬黄 / `#2A1B00` | `#66F2D2` 薄荷青 / `#05332D` |
| 第三强调 `clay` | `#AB1474` 莓紫 | `#FF86D0` 亮粉 |
| 情绪表面 | `primarySoft #DED4FF`、`accentSoft #FFF0BF` | `primarySoft #3A2A96`、`surface #1D1560` |

**视觉要点**

- 亮色保留紫蓝主调，但把大块高饱和放在底色、卡片与标签浅底上；蝶豆紫在按钮与选中文字上够深、够稳。柠檬黄与莓紫只占约一成，像柠檬皮与花青素。
- 暗色是一次漂亮的反色惊喜：靛紫夜幕上，**黄色反而成为 primary 主按钮色**，薄荷青接手辅色，亮粉点题。这让人想到汽水在暗光下更像霓虹灯牌。
- 形状与点子：圆泡大小渐变、略像液面的进度、圆角 20–28 的「汽水杯」卡；可少量用紫→蓝低对比渐变于 hero 或徽章，不铺正文。

### 02 · 芒果汽水 `mango` · Mango fizz

**情绪**：晴朗、元气、直球式开心、上午第一节课的轻盈。像把一整杯芒果冰沙端到太阳底下，杯壁挂着小水珠。

| 角色 | 亮色（`mango-fizz-light`） | 暗色（`mango-fizz-dark`） |
| --- | --- | --- |
| 纸面/底 `canvas` | `#FFF1B8` 熟芒果黄 | `#26123D` 紫茄夜 |
| 主色 `primary` / `onPrimary` | `#5B21B6` 皇家紫 / `#FFFFFF` | `#FFD43B` 霓虹芒果黄 / `#2B1800` |
| 辅色 `accent` / `onAccent` | `#F2644A` 珊瑚汽水橙 / `#3A110A` | `#FF9678` 蜜桃珊瑚 / `#3B0D05` |
| 第三强调 `clay` | `#066A60` 深松青 | `#5CE6C2` 汽水青 |
| 情绪表面 | `surfaceMuted #FFE99B`、`primarySoft #FFE79B`、`accentSoft #FFE6DB` | `primarySoft #4E2B70`、`surface #351B52`、`accentSoft #5C2B3A` |

**视觉要点**

- 这是四款里最反直觉也最出彩的撞色：**整页芒果黄纸面配皇家紫按钮**，再用珊瑚橙与深松青压成三色复古汽水标。黄不是零星点缀，而是第一眼就充满屏幕的晴天气氛。
- 暗色把紫茄底与霓虹芒果黄对撞，保留夏日冰饮的甜，但把「亮光」交给按钮、选中态、标签与小数字，像夜市灯牌。
- 形状与点子：药丸按钮、柠檬放射圆、向上冒的小气泡；可选用小星芒/果粒做完成庆祝（一次 180–240ms 轻弹，不循环、不遮正文）。本版只实现配色与选择器，不把这些装饰强加进正文界面。

### 03 · 斑兰薄荷 `pandan` · Pandan mint

**情绪**：清爽、松弛、刚洗完脸的清醒、温柔但不软塌。像热带午后一阵带斑兰叶香的凉风，把刚背不顺的句子吹顺。

| 角色 | 亮色（`pandan-fizz-light`） | 暗色（`pandan-fizz-dark`） |
| --- | --- | --- |
| 纸面/底 `canvas` | `#DAFAEA` 薄荷冰沙 | `#062A25` 深松林 |
| 主色 `primary` / `onPrimary` | `#056C5A` 深松绿 / `#FFFFFF` | `#5CF2C6` 荧光薄荷 / `#032B20` |
| 辅色 `accent` / `onAccent` | `#FFD43B` 柠檬黄 / `#332200` | `#FFE066` 柠檬黄 / `#332400` |
| 第三强调 `clay` | `#B31960` 莓粉 | `#FFC2DA` 西瓜粉 |
| 情绪表面 | `surfaceMuted #C2F3DD`、`primarySoft #B4F1D2`、`accentSoft #FFF2BD` | `surface #0D3A32`、`primarySoft #145245`、`accentSoft #3D4A22` |

**视觉要点**

- 亮色把「薄荷」交给三层纸面：`#DAFAEA → #C2F3DD → #B4F1D2`，深浅有呼吸；真正压住按钮与文字的深松绿是斑兰叶汁的颜色，足够浓才让整屏清爽不轻浮。柠檬黄与莓粉是糖浆和果粒，甜度刚好。
- 暗色是雨后深松林的翡翠夜色，霓虹薄荷做主操作，柠檬黄与西瓜粉做暖色对比；不是笼统的「绿色暗黑」。
- 形状与点子：大圆角加柔和波浪切口的卡片、液面式进度、跟读波形；适合做呼吸引导、连续学习日历的点亮态。气泡上浮建议只做 8–12px / 220ms 一次，不持续摇晃。

### 04 · 火龙粉紫 `naga` · Dragonfruit punch

**情绪**：外放、浪漫、敢于开口、庆祝每个小胜利。像把晚霞和火龙果一起放进潘趣酒碗，甜美里带一点电光，适合把「我今天说对了一句」变成值得被看见的事。

| 角色 | 亮色（`naga-fizz-light`） | 暗色（`naga-fizz-dark`） |
| --- | --- | --- |
| 纸面/底 `canvas` | `#FFE4F1` 火龙果奶昔粉 | `#241033` 茄紫酒夜 |
| 主色 `primary` / `onPrimary` | `#A81B79` 深玫紫 / `#FFFFFF` | `#FF7AD9` 霓虹玫粉 / `#380027` |
| 辅色 `accent` / `onAccent` | `#FFD447` 明黄 / `#3A2400` | `#FFE066` 明黄 / `#332400` |
| 第三强调 `clay` | `#5B2ED6` 电光靛紫 | `#BDA8FF` 长春花紫 |
| 情绪表面 | `surfaceMuted #FFD0E8`、`primarySoft #FFC2E0`、`accentSoft #FFF2BE` | `surface #341848`、`primarySoft #5A2068`、`accentSoft #4D2B3A` |

**视觉要点**

- 亮色不是单粉，而是奶昔粉纸面托深玫紫，再加明黄的小太阳与靛紫的冷电，甜而不腻；深玫紫用于主按钮与强调文字，白字清晰。
- 暗色把霓虹玫粉点亮在茄紫夜幕，明黄与薰衣草/长春花紫像果籽星芒。`accentSoft #4D2B3A` 特意选偏紫的暗玫瑰底色，比偏棕的暗黄更衬茄紫，也保证薄底上的墨字对比。
- 形状与点子：贴纸式成就徽章、较粗的圆角、星芒/果籽小亮点；适合成就卡、连续打卡里程碑、口语高光句。庆祝可考虑 6–8 粒星芒一次散开 240ms，不循环、不遮内容；仍属后续可选动效建议。

---

## 4. 从灵感色到可上线：兼容实现说明

这是本次协作里很重要的一次设计收敛，记录在此避免后来者误读早期概念稿。

1. **创意初稿**为了更接近参考图的高饱和，曾提出亮色也用亮黄/亮薄荷/亮粉作实心 `primary`，并额外定义 `primaryText`、`onClay`、渐变等角色。
2. **UI 设计师的架构约束**：全应用约 311 处把 `p.primary` 同时用作「实心按钮/进度底色（配 `onPrimary`）」与「浅底上的小字/图标色」，`AppPalette` 没有 `primaryText`。新增一套主题若让亮色 `primary` 变亮黄/亮薄荷，就会让大量现有控件的着色文字对比失效；若改组件则远超本次范围。
3. **最终落地策略（正确且更克制）**：
   - **亮色模式 = 深而饱和的 primary + 彩色纸面**。按钮/选中文字安全，明黄、薄荷、奶昔粉由 `canvas`、`surfaceMuted`、`primarySoft` 等大面积底色承担。比如芒果亮的明黄来自 `#FFF1B8/#FFE99B`，主行动交给皇家紫 `#5B21B6`。
   - **暗色模式 = 深饱和彩色底 + 霓虹 primary**。亮主色只配深色 `onPrimary`，既有组件无需知道自己正在用哪套主题。
   - 四套全部写为显式 `AppPalette`（不套用经典套的 `_derive`），所以 22 个角色可分别手调；`clay` 在暗色可以转成亮粉/薄荷/薰衣草等汽水质感的点睛色。
4. **本目录只做设计源与验证，不重复改业务代码**：`design/v0910/themes/nanyang-fizz.tokens.json` 沿用的是真正存在的 22 个 `AppPalette` 字段；176 个值已对照最终 `lib/design/theme_presets.dart` 全部一致。`preview/nanyang-fizz.html` 的亮/暗色变亦同步最终值（含 5 个最后微调：芒果亮 success `#0A6A4E`、芒果暗 danger `#FF99A7`、蝶豆亮 danger `#AA2144`、斑兰暗 clay `#FFC2DA`、斑兰暗 danger `#FFC4CC`；火龙暗 accentSoft `#4D2B3A`）。

### 对比度验证

运行：

```bash
python design/v0910/tools/validate_fizz_tokens.py
```

对每套亮/暗色检查 38 对：正文/次级/辅助文字在 canvas、surface、surfaceMuted、surfaceRaised；primary/primaryPressed 着于 canvas/surface/surfaceMuted/primarySoft；onPrimary 压在 primary 与 primaryPressed；legacy inkInverse 压在 primary；onAccent 压在 accent；ink 与 inkMuted 压在 accentSoft；clay/success/warning/danger 在 canvas/surface/surfaceMuted。8 套 × 38 = **304 项全部通过**，结果见 [`CONTRAST_REPORT.txt`](CONTRAST_REPORT.txt)。

| 预设 | primary / onPrimary | primary / canvas | 全套最低一项（仍 ≥4.5） |
| --- | --- | --- | --- |
| 蝶豆紫蓝 · 亮 | 8.00:1 | 6.70:1 | 4.65:1（success / surfaceMuted） |
| 蝶豆紫蓝 · 暗 | 12.76:1 | 13.82:1 | 4.59:1（inkMuted / accentSoft） |
| 芒果汽水 · 亮 | 8.98:1 | 7.92:1 | 5.30:1（warning / surfaceMuted） |
| 芒果汽水 · 暗 | 11.94:1 | 11.92:1 | 6.32:1（danger / surfaceMuted） |
| 斑兰薄荷 · 亮 | 6.37:1 | 5.71:1 | 4.99:1（primary / primarySoft） |
| 斑兰薄荷 · 暗 | 10.93:1 | 10.96:1 | 5.60:1（inkMuted / surfaceRaised） |
| 火龙粉紫 · 亮 | 6.78:1 | 5.69:1 | 4.53:1（primary / primarySoft） |
| 火龙粉紫 · 暗 | 7.55:1 | 7.55:1 | 4.91:1（primary / primarySoft） |

> 该脚本是设计包的独立复核，不等于 Flutter 测试。实际实现、组件修复与 `flutter test` 由 agent-25 负责，最终以 `lib/design/theme_presets.dart`、`test/core/theme_presets_test.dart`、`test/design/fizz_theme_test.dart` 及 lead 的整合结果为准。

### 实现版附带的通用可读性修复（agent-25，非本设计目录改动）

做高饱和主题时顺手暴露了三个与主题无关的旧对比问题，UI 设计师已在组件层修复，并确认未改经典四套令牌：

1. `AppTag` 的 clay/success/danger 薄底原是把 `fade(color, α)` 半透明叠在父容器上，父底一变对比就跌破 4.5；现改为 `Color.alphaBlend(fade(color, α), p.surface)` 的不透明薄底，标签在 canvas/surfaceMuted 等任意父底上更稳。
2. `lib/features/handover/shift_desk_page.dart` 原把 `onAccent`（给实心 accent 按钮的深字）误用于 `accentSoft` 薄底，暗色下几乎不可读；现改用 `p.ink`。
3. `lib/features/handover/shift_task_page.dart` 同类问题，同样 `onAccent → p.ink`。

这些是 UI 设计师在其写入范围内的实现改动，本报告仅记录以便发布说明/回归排查；不要在经典主题里再回退。

---

## 5. 体验与内容边界：年轻，但不幼稚；活泼，但不吵

- **对谁活泼**：旅语面向成人文旅从业者。年轻感应像「下班后一起喝汽水」的平等、有精神，不是把用户当小孩。文案仍然短、具体、有礼貌；主题名可以俏皮，功能标题/错误提示不跟着卖萌。
- **比例原则**：原文案/纸面在长阅读里占主导；高饱和色负责导航选中、主按钮、关键卡片和庆祝，不把所有正文都染成彩字。四款亮色的大面积彩色纸面是情绪主角，暗色把霓虹收进控件与点睛。
- **图标与 Mascot**：阿游、大红花、旅语方印与第四站新草帽气泡继续是品牌资产；汽水系列只在色彩上借季节感。不引入参考图的任何角色、品牌、图标或校园/组织制服。
- **文化尊重**：蝶豆花、斑兰、芒果、火龙果都是东南亚日常饮食的亲切切入点，不把它们异域化，不用「热带天堂」文案；四款名称三语由 `kStrings` 管理，马来语用正式拼写。
- **无障碍**：所有关键组合通过 AA（多数 AAA）；颜色从不是唯一状态标识，选中态同时有边框/形状/文字。装饰气泡、星芒为纯装饰，应排除在语义树外；可选动效遵循系统减弱动态设置，不做自动无限循环。
- **可扩展**：若未来允许修改组件层，可再考虑主题专属 hero 渐变、圆泡图案、庆祝星芒与更圆润的造型；当前不把「概念特效」说成已上线功能。

---

## 6. 本主题包文件与复现

```text
design/v0910/
├─ themes/
│  ├─ NANYANG_FIZZ.md               ← 本文：创意方向、命名、情绪、视觉、落地差异
│  ├─ nanyang-fizz.tokens.json      ← 4 主题 × 亮暗 × 22 角色的最终实现值（176 值已对代码）
│  └─ CONTRAST_REPORT.txt           ← 304 项对比检验摘要
├─ preview/
│  ├─ nanyang-fizz-board.png        ← 1440×2790 完整概念板（本文顶部）
│  └─ nanyang-fizz.html             ← 离线概念板源文件；使用项目内置 Noto/Inter 字体
└─ tools/
   └─ validate_fizz_tokens.py       ← 标准库校验脚本；只读
```

重新生成概念板：用 Chrome/Edge 无头模式打开 HTML，视口 `1440×2790`、`device-scale-factor=1`，等待本地字体加载即可截图。该板是设计沟通材料，不加入 Flutter 资源，也不增加包体。

*颜色属于界面，轻盈属于心情；愿每一套汽水都让开口这件事更像一件值得期待的小事。*
