# 旅语 Lvyu v0.9.8 · 品牌与视觉方向

## 南洋手帖 · Jalan-Jalan Lvyu

> 一句话：**把马来西亚的日常，做成一本会开口的中文手帖。**
> 本文件只定义 v0.9.8 的创意与视觉增量；现有 `lib/design/tokens.dart` 的组件契约、`docs/DESIGN.md` 的字阶/间距与 `docs/INFORMATION_ARCHITECTURE.md` 的五个一级入口保持有效。

---

## 1. 为什么是「南洋手帖」

v0.9.7 的旅语已经安静、清楚、像一本地方志：绿松石、暖砂、赤陶与纸白建立了很好的阅读底色。但它对「马来西亚」的表达还停留在抽象的海岸色与蜡染联想；用户第一眼能看到「学习工具 / 中文」，未必能马上认出「这是为我每天工作的马来西亚现场准备的」。

v0.9.8 不推翻这套底子，而是在上面加一层更具体的日常：

| 从（v0.9.7） | 到（v0.9.8） |
| --- | --- |
| 海岸、蜡染的抽象联想 | 五脚基街屋、百叶窗、花砖、咖啡店圆桌与拉茶——每天路过的马来西亚 |
| 通用的“好读、克制” | 温暖、可亲、有地方记忆；像一位肯教你的前辈，而不是另一门网课 |
| 品牌标记只是波浪与圆点 | 玉色南洋方印：暖阳、两层海浪、若隐若现的 Kisi 花砖；加上明确的「马来西亚文旅中文」描述 |
| 功能入口正确但偏工具 | 用「会客、路线、通关章、手账、邮戳明信片」把学习动作讲成一个有人情味的故事 |

**目标用户的三个瞬间**

1. **1 秒认出**：玉色/暖砂 + 大红花/花砖 + 一句「马来西亚文旅中文」，不靠猜。
2. **3 秒产生兴趣**：骑楼街景、咖啡店圆桌、通关小票与「四步会客」让人想点开看看。
3. **10 秒敢开始**：第一句已经选好，听、跟、用，三步就走完；不要求先学完一本词典。

---

## 2. 品牌名称、语气与文字规范

| 项目 | 规范 |
| --- | --- |
| 品牌名 | 中文 **旅语**；英文与马来文 **Lvyu**（仅首字母大写，不写 LVYU、Lvyu App、Luyu） |
| 技术标识 | Dart 包名 `lvyu`；类名 `LvyuApp`；存储键前缀 `lvyu.*`；资源文件名 `lvyu_*` |
| 字标组合 | `旅语 Lvyu`（中文与拉丁之间留 1 个空格；中文用 NotoSerifSC SemiBold，拉丁用 Merriweather SemiBold 略斜或正体，字距 1.2） |
| 品牌描述 | 中文「马来西亚文旅中文」；EN “Mandarin for Malaysian tourism”；MS “Cina untuk pelancongan Malaysia” |
| 品牌主张 | 中文「开口，就是风景。」；EN “Say it. Open doors.”；MS “Cakap, pintu terbuka.” |
| 产品一句话 | 面向马来西亚文旅一线人员的中文口语课/手册；不是通用汉语词典，也不是旅游攻略 |

### 2.1 语气：温暖、务实、像前辈

- **对谁说**：导游/领队、前台、客房、民宿、餐饮、零售等一线从业者；可能零基础，也可能是想接住中文客人的熟练员工。尊重他们的经验，不把他们当小孩或游客。
- **怎么说**：短句、动词开头、具体到场景。例如「先练今天这一句，再去忙。」「每一区都从一句开始，不必一次学完。」「可随时跳过，也能在『我的』重看。」
- **不说什么**：幼稚卖萌（「宝宝们」）、焦虑营销（「再不学就晚了」）、夸大承诺（「七天流利」）、异域化惊叹（「神秘热带」「奇妙国度」）。
- **轻量本地语气**：可在庆祝、按钮、页脚极少量出现 `Jom`（走吧）、`Selamat datang`（欢迎光临）、`Terima kasih`（谢谢）。同一页面最多一处，不把马来语当装饰纹理；所有功能操作都必须有三语完整表达。
- **内容边界**：界面提示跟当前语言走；要练的中文句子、拼音、讲解正文保留中文（与 v0.9.7 的三语审计一致）。字体选择、字号与主题偏好不被品牌升级重置。

---

## 3. 色彩：暖砂纸上的娘惹南洋

### 3.1 语义色（直接替换 `AppPalette` 默认值）

| Token（角色） | 亮色 `jalan-jalan-light` | 暗色 `malam-jalan-dark` | 用在哪 |
| --- | --- | --- | --- |
| `canvas` | `#F7F1E6` | `#0C1514` | 页面底：暖米纸 / 深墨绿夜 |
| `surface` | `#FFFCF6` | `#14201E` | 卡片、面板 |
| `surfaceMuted` | `#EFE6D6` | `#1B2A27` | 输入框、分组底、未选中 |
| `surfaceRaised` | `#FFFDF8` | `#1F2E2B` | 弹层、底部导航、更新胶囊 |
| `line` / `lineSoft` | `#DFD2BE` / `#ECE2D1` | `#2F433E` / `#223531` | 描边 / 弱分隔 |
| `ink` | `#1B2422` | `#F4EFE4` | 主文本 |
| `inkSecondary` | `#455350` | `#BECBC5` | 说明、副标题 |
| `inkMuted` | `#5E6D69` | `#92A39D` | 拼音、计数、占位；亮色从 4.1 提到 4.83，比旧版更稳 |
| `inkInverse` | `#F7F2E7` | `#0E2421` | 反白文本 |
| `primary` / `primaryPressed` | `#0C6B64` / `#084E49` | `#5AC9B9` / `#7BDCCB` | 主按钮、进度、选中、深色焦点卡 |
| `primarySoft` | `#D9EBE3` | `#163632` | 主色浅底、提示条 |
| `onPrimary` | `#FFFFFF` | `#04231F` | 主色上文字 |
| `accent` / `accentSoft` / `onAccent` | `#C08A3E` / `#F6E5C6` / `#2A1B08` | `#E6B86D` / `#2E2518` / `#231607` | 姜黄：金句高亮、今日入口、需要被看见的小面积；不作正文色 |
| `clay` | `#B8553A` | `#F0906D` | 大红花/赤陶强调：引语竖线、第二指标、装饰 |
| `success` / `warning` / `danger` | `#2C7858` / `#8E5F14` / `#B23F2C` | `#6ECF9E` / `#E5B55B` / `#EE937B` | 语义状态专用，不挪作装饰 |
| `shadow` | `#142A26` | `#000000` | 阴影取色 |

**仅装饰色**（不进 `AppPalette`，不进正文；只用于插画、色块、花砖与小面积图形）：

| 名字 | 亮色 | 暗色 | 说明 |
| --- | --- | --- | --- |
| 娘惹玫红 `rose` | `#C1494B` | `#F08A8C` | 大红花、节庆/更新弹窗、插画花瓣 |
| 姜黄 `turmeric` | `#D99A2B` | `#EFC76B` | 暖阳、封口章、进度高光 |
| 咖啡棕 `kopi` | `#6F4A32` | `#C99B78` | 咖啡店圆桌、木门、邮票线条 |
| 奶白 `cream` | `#FFF7E8` | `#FFF1D9` | 深底上的反白图形 |
| 花砖砂 `tileSand` | `#F1E3C9` | `#2E2518` | 小插画底 |

**用色比例**：纸/面约 70%，玉色深浅约 20%，姜黄/赤陶/玫红合计 ≤10%。当一屏已经有一张深玉色焦点卡时，其余卡片留在纸面，不要再叠第二块重色。
**保留 preset id `santai`**，只更新它的 light/dark 取值，避免已保存的主题偏好失效；其它 terracotta / indigo / rose 预设不动。
> 实现注记：agent-2 最终将两份色板的 `name` 定为 `jalan-jalan-light` / `malam-jalan-dark`，**preset id 仍是 `santai`**、默认 swatches 已同步；色值与上表逐项一致。装饰色落在 `lib/design/travel_palette.dart`（`TravelPalette.rose/turmeric/kopi`），可用代码图案见 `lib/design/travel_motifs.dart`。

### 3.2 实测对比（WCAG 2.1）

| 前景 / 背景 | 亮色 | 暗色 | 结论 |
| --- | --- | --- | --- |
| ink / canvas | 14.13 | 16.16 | AAA |
| inkSecondary / canvas | 7.17 | 11.07 | AAA |
| inkMuted / canvas | 4.83 | 7.01 | AA 正文；亮色终于过 AA |
| primary / canvas | 5.66 | 9.26 | AA |
| onPrimary / primary | 6.36 | 8.29 | AA / AAA |
| onAccent / accent | 5.52 | 9.62 | AA |
| success·warning·danger / canvas | 4.75 / 4.92 / 5.13 | 9.78 / 9.79 / 8.03 | 全部 AA+ |
| clay / canvas | 4.25 | 7.87 | **亮色只用于≥18.66px 粗体或装饰，不用于长正文** |
| accent / canvas | 2.69 | 10.10 | 亮色只作装饰/底；文字用 onAccent 或 warning/clay 的深色版 |
| 装饰 rose / canvas | 4.32 | 7.70 | 亮色只做图形，不承担关键小字 |

完整数值见 [`../tokens/lvyu_v098.tokens.json`](../tokens/lvyu_v098.tokens.json)，可复制片段见 [`../snippets/lvyu_v098_palette.dart.txt`](../snippets/lvyu_v098_palette.dart.txt)。

---

## 4. 字体：宋体讲故事，黑体把事说清

全部沿用仓库已有的 OFL 字体（`assets/fonts/`），**不新增网络字体、不引入 CDN**。

| 角色 | 字体 | 建议字重/用法 |
| --- | --- | --- |
| 中文展示/品牌标题 | `NotoSerifSC`（思源宋体） | 600；关于页/升级弹窗大标题、引导卡标题、金句、里程碑。比正文大 6–12px，行高 1.24–1.42 |
| 中文正文/操作 | `NotoSansSC`（思源黑体） | 400 / 600；正文 15.5–17 / 行高 1.75；小字 12–13.5 行高 1.6+；按钮 14–15 / 600 |
| 拉丁展示 | `Merriweather` | 600；只用于 Lvyu 字标、`V0.9.8` 版本眉标、数字氛围（不要用于长英文正文） |
| 英文界面 | `Inter` | 400 / 600；版本号、MB/% 等读数与英文 UI |
| 马来文界面 | `NotoSans`（或保留用户所选的 Andika） | 400 / 600；变音符号完整 |

**执行建议**：新增一组品牌展示样式（`brandDisplay` 等）强制中文标题使用 NotoSerifSC，正文与组件继续走用户选择的界面字体；或者在全新安装的默认设置中将中文默认设为「思源宋体用于标题 + 思源黑体用于正文」。已有用户的字体偏好必须保留。大标题可用 `AppType` 现有 34/28/24；正文字号与行高保持 v0.9.7。

**排印细则**

- `Lvyu` 只首字母大写；字标中不要拉伸、描边、加投影。眉标全大写只用于拉丁（`TENTANG LVYU`、`V0.9.8`）。
- 中文标题字距 0.4–1.2，正文 0.25–0.3；拼音用 `inkMuted`、字距 0.7；不要把拼音做得比汉字更抢眼。
- 一屏最多一个衬线大标题 + 一个数字层级；正文不用全大写拉丁，不用斜体中文。

---

## 5. 图形语言：街巷印记 / Jejak Jalanan

五个可复用母题，建议每屏只挑一个主角：

1. **玉色方印（标记）**：圆角方印里暖阳 + 两道海浪 + 低对比 Kisi 花砖；延续旧标记的品牌资产，同时更像一枚可盖在旅行手帖上的章。
2. **Kisi 花砖纹**：原创四瓣花、双层菱格、四角圆弧砖；只做固定重复底纹，透明度 8–14%。不要覆盖在正文小字下；不要声称是某族群神圣纹样。
3. **小票与邮戳（纪念时刻）**：虚线撕口、打孔、圆邮戳、齿孔邮票。只出现在首用/升级/通关/关于等情绪节点，不放到所有卡片上，避免装饰通胀。
4. **百叶窗与五脚基（建筑）**：水平百叶、骑楼拱廊、山花与花砖、暖灯窗；用于关于页/引导页主插画，代替通用热带叶子或双子塔单图腾。
5. **咖啡店圆桌与拉茶（生活）**：大理石纹圆桌、陶瓷杯、拉茶玻璃杯、蒸汽；少量出现在街景或加载/空状态小图中，暗示「坐下慢慢练」而非快节奏打卡。

**动效规范**

- 用 `AppMotion.instant/fast/base`：步骤切换 180–220ms 淡入上移 6px；邮票/章可按压 `scale 0.96 → 1.0` 与 `rotate -4° → 0°` 用 `Curves.easeOutBack` 轻回弹一次；不要脉冲无限循环或彩纸自动播放。
- 下载进度允许「海浪下载图标」在 downloading 时轻轻起伏；暂停后静止；校验用标准 spinner。
- 所有装饰动效必须经 `AppMotion.resolve` 或在系统减弱动态效果时归零；进度与状态变化同时有文字，不只靠动画/颜色。

---

## 6. 马来西亚文旅元素：用日常，不用刻板印象

### 可用（有辨识度、不过度）

| 元素 | 用法 | 注意 |
| --- | --- | --- |
| 骑楼/店屋、五脚基、百叶窗 | 关于页主封面、首用小插画 | 做风格化原创概括，不宣称还原某一栋受保护建筑；保留拱廊、木百叶与花砖的层次 |
| 南洋花砖/通风砖几何 | Kisi 底纹、分隔、角标 | 自创四瓣花与菱格组合；不直接扫描/描摹具体受版权保护的老砖 |
| 大红花（Bunga Raya） | 小插画、印章、点缀 | 五瓣 + 黄蕊已够识别；不要把它做成国徽/国旗替代品 |
| 咖啡店/麻麻档/茶室意象 | 圆桌、kopi 杯、拉茶、蒸汽、吊灯 | 食物只做氛围，不把任何族群简化为「都卖某道菜」；不滥用地标美食贴纸 |
| 多语并置 | 界面中/EN/MS；可极少用 Jom、Selamat datang | 马来文务必拼写正确，不拿其他语言冒充马来文 |
| 地理广度 | 课程已有的 KL、Penang、Melaka、Sabah、Sarawak 等地名与真实照片 | 马来西亚不只半岛/不只吉隆坡；Sabah & Sarawak 在闯关地点线与内容中已有位置，宣发与插画也不省略 |

### 避免

- **官方标志与活动美术**：国旗、国徽、Tourism Malaysia / Malaysia Truly Asia / Visit Malaysia 标志、吉祥物、官方宣传照与口号，未获书面许可不放进产品、应用图标或宣传物料；可以参考其 tourism 精神，但不复制造型、配色组合或字样。
- **宗教与神圣符号**：不把清真寺穹顶、佛像、兴都教神像、可兰经经文等当背景装饰；课程内容涉及宗教场所时用已有实景照片与尊重的文字。
- **族群服饰与身体**：不把纱笼、宋谷、卡达山/伊班传统服饰当万圣节式装饰；不画「所有马来西亚人都一样」。如果画人物，给出不同肤色与当代工作服（如现有 Ayou 讲解员草帽与玉色衬衫）。
- **受保护传统纹样**：不直接复制具体蜡染厂牌、Songket、Wau、原住民图腾并称作自己的设计；用原创几何语言致敬「花砖/百叶/街屋」的公共日常。
- **异域化/单一化**：不用「神秘、原始、天堂」等词；不把马来西亚等同「热带沙滩 + 双子塔」；不把娘惹文化等同全部马来西亚华人或全体马来西亚人。

---

## 7. 资产清单（全部原创，可用于 v0.9.8）

| 文件 | 规格 | 建议位置 |
| --- | --- | --- |
| `assets/logo/lvyu-mark.svg` + `png/lvyu-mark-512/192/64.png` | 圆角方印，透明外角 | 应用内 `BrandMark`、首页/关于/欢迎弹窗；PNG 直接替换或作为 fallback |
| `assets/logo/lvyu-app-icon.svg` + `png/lvyu-app-icon-1024/512/192.png` | 满版方形，中央 66% 安全区 | 启动器图标、网页 favicon、PWA manifest、社交分享图底图 |
| `assets/logo/lvyu-mark-mono.svg` + `png/lvyu-mark-mono-512.png` | 单色 currentColor/单色 PNG | 小尺寸单色水印、打印/高对比模式；不要用在彩色主视觉替代正常标记 |
| `assets/patterns/kisi-tile.svg` / `kisi-tile-ivory.svg` + `png/png 480px` | 120 逻辑像素无缝平铺（480 PNG），透明底 | 自定义 `CustomPainter`/网页背景/深玉色卡片底纹；建议透明度 8–14% |
| `assets/illustrations/guide-01-speak.svg` … `guide-04-ayou.svg` + `png/*.png`（480×360，2×） | 240:180 圆角小插画 | 首用卡片右侧 88×66（2×/3×屏用 480px PNG 足够），或设置页/帮助页图标 |
| `assets/illustrations/about-cover.svg` + `png/about-cover-1440/720.png` | 1440×840（720:420 = 12:7） | 关于页封面 `BoxFit.cover`，可带文字遮罩；也可用于发布页 hero |
| `assets/illustrations/whats-new-hero.svg` + `png/whats-new-hero-1120/560.png` | 1120×360 宽幅 | 升级后首次弹窗顶部（高约 128–150，`cover`）；更新面板也可复用 |
| `tokens/lvyu_v098.css` / `.tokens.json` / `snippets/lvyu_v098_palette.dart.txt` | CSS 变量 / 结构化 token / 可复制 Dart 常量 | 预览、官网、Flutter token 更新 |
| `preview/index.html` | 可离线打开的设计稿（含交互首用卡片） | 交付审阅、开发对照、录制演示 |

**Flutter 接入建议（不新增依赖）**

- Flutter 默认不解析 SVG 资源：优先使用已导出的 PNG（`assets/images/brand/`、`assets/images/onboarding/`）或引入自绘 `CustomPainter` 重现。**不要为这组素材强行新增 `flutter_svg` 依赖**，除非你本来就计划用它。
- 建议最终资源目录（由实现 agent 决定，不与 `design/` 混用）：`assets/images/brand/`（标记、app icon）、`assets/images/illustrations/`（引导/关于/更新）、`assets/images/patterns/`（Kisi PNG）。命名全小写 + 下划线，比如 `lvyu_mark.png`、`guide_step_speak.png`、`about_cover.png`、`whats_new_hero.png`、`kisi_tile_ivory.png`；记得在 `pubspec.yaml` 注册目录。
- `about-cover` 像素宽 720 时显示 720 逻辑宽需 1440 版保持 2×清晰；手机 350 逻辑宽用 720 版足够，若同一资源用于桌面宽 720，请用 1440 版。
- 隐藏装饰图 `ExcludeSemantics`/`excludeFromSemantics`，语义由容器标题与正文承担；不要把花砖纹重复朗读。

---

## 8. 可用的网络素材与外部参考

**结论：v0.9.8 不需要新增任何网络图片。** 现有 `assets/images/guide/` 与 `assets/images/scene/` 已包含 48 篇讲解与 24 个情景使用的真实照片，版权与署名见 `docs/IMAGE_CREDITS.md`、`docs/IMAGE_CREDITS_V093.md`；沿用它们并保留 attribution 即可。新增的只是自绘矢量插画、图案与 token，没有额外第三方授权。

若发布页/商店素材需要额外真实照片或背景资料：

| 来源 | 链接 | 用途与许可注意 |
| --- | --- | --- |
| 现有仓库图片与版权表 | [`docs/IMAGE_CREDITS.md`](../../docs/IMAGE_CREDITS.md) | 最优先；CC0 / CC BY / CC BY-SA，已记录作者、许可与是否缩放；继续保留署名与相同许可要求 |
| Tourism Malaysia 官网 | https://www.tourism.gov.my/ | 目的地名称、旅游语境核对；**不**直接取用 logo、宣传图、吉祥物、活动视觉 |
| Malaysia.travel（Malaysia Truly Asia） | https://www.malaysia.travel/ | 同上；可参考其多族群、多目的地并存的信息广度，不复制口号/标志 |
| Wikimedia Commons | https://commons.wikimedia.org/ | 需要更多地点/食物/街景照片时优先；逐张核对作者、许可（CC0/CC BY/CC BY-SA/PD）、署名与是否需同许可发布；新增条目写入 `docs/IMAGE_CREDITS_V098.*` |
| 现有字体 OFL 文本 | `assets/fonts/licenses/`、[`docs/FONTS.md`](../../docs/FONTS.md) | 继续使用内置 NotoSerifSC/NotoSansSC/Inter/Merriweather/NotoSans/Andika，不引外链字体 |

不建议从搜索引擎图片、社交媒体、Pinterest 或旅游宣传册直接截取素材；版权和品牌授权不明确，也会让视觉语言失去原创辨识度。

---

## 9. 验收标准（视觉）

- [ ] 新用户在 3 秒内能从启动/首页读出「旅语 Lvyu + 马来西亚文旅中文」；旧名称 `Luyu` 不在用户可见 UI 中出现（迁移兼容代码/log/包名除外，由实现 agent 负责）。
- [ ] 亮/暗两套默认主题全部用上述语义色；没有硬编码颜色散落在页面里；对比度表关键组合通过 AA。
- [ ] 首用卡片、关于页、升级弹窗至少各使用一个原创品牌母题，但正文页面不加厚重装饰；Kisi 底纹不在正文区高于 14% 透明度。
- [ ] 所有新增文案三语齐全（JSON keys 对照），中文保留学习内容不翻译；安放位置与手机/桌面/大字号不溢出。
- [ ] 新资产均可在无网络时加载；不新增依赖；源 SVG 与 PNG 均在 `design/assets/` 可追溯。
- [ ] 文化与版权检查：无官方标志/宗教符号/受保护传统纹样复制；关于页与插画覆盖 Sabah/Sarawak 的存在感；语气尊重成年从业者。
