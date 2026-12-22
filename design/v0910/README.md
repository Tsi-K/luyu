# 旅语 Lvyu v0.9.10 · 设计手记索引

本目录是 Whimsy Injector（agent-24）在 v0.9.10 的设计交付：**第四站引导插画重设计**与**「南洋汽水」四套主题创意方向**。不修改 `lib/`、`test/`、`pubspec.yaml`；运行时业务代码与主题实现由 UI 设计师 agent-25 负责，色值已与其最终代码同步核对。

## 先看这三张

| 看什么 | 图片 / 文件 | 说明 |
| --- | --- | --- |
| 新第四站长什么样、为何这样改 | [`preview/guide-04-ayou-board.png`](preview/guide-04-ayou-board.png) | 1440×2500 完整设计板：旧版/新版、四张家族并排、放回 58×46 深玉卡片的实际大小模拟。 |
| 它真的缩到 58×46 还清楚吗 | [`preview/guide-04-ayou-size-proof.png`](preview/guide-04-ayou-size-proof.png) | 1280×872：四张原图 1:1 近似运行时像素 + 最近邻 400% 放大证据。 |
| 四款新主题亮暗一起是什么气质 | [`preview/nanyang-fizz-board.png`](preview/nanyang-fizz-board.png) | 1440×2790：南洋汽水系列四款的概念板（亮色彩色纸面 + 暗色霓虹，模拟界面非上线截图）。 |

对应的离线 HTML：[`preview/guide-04-ayou.html`](preview/guide-04-ayou.html)、[`preview/nanyang-fizz.html`](preview/nanyang-fizz.html)。

## 落地结果速览

- **已替换运行时第四站插画**：`assets/images/travel/guide-04-ayou.png`，480×360 RGBA、67,663 bytes（旧 18,725 bytes）。同步更新设计源 `design/assets/illustrations/guide-04-ayou.svg` 与 `design/assets/illustrations/png/guide-04-ayou.png`。文件路径、名字、尺寸、比例不变；`lib/features/home/home_guide_card.dart` 的 `_stepArt[3]` 无需改动，58×46 `BoxFit.cover` 与圆角裁剪可直接显示。
- **新概念「会回话的草帽气泡」**：把阿游的金色草帽戴在深玉色对话气泡上；奶白三点是它正在回话；帽带是娘惹玫红 + 宋吉金滚边/菱格；第一站的大红花别在帽带上。暖砂底 `#F1E3C9` 与前三张统一，所有细节围绕小尺寸识别做减法。找不到四张之外的新素材、没有外部角色/品牌。
- **新增四套主题方向「南洋汽水 / Nanyang fizz」**：`mango` 芒果汽水、`telang` 蝶豆紫蓝、`pandan` 斑兰薄荷、`naga` 火龙粉紫。UI 设计师已落地为 AppPalette 预设与分组选择器；本目录的 [`themes/nanyang-fizz.tokens.json`](themes/nanyang-fizz.tokens.json) 含 4 主题 × 亮暗 × 22 个真实角色，**176 个值已对照 `lib/design/theme_presets.dart` 全部一致**。独立校验 8 套 × 38 对 = **304 项全部通过**，见 [`themes/CONTRAST_REPORT.txt`](themes/CONTRAST_REPORT.txt)。

## 文件树

```text
design/v0910/
├─ README.md                           ← 你在这里：交付索引与速览
├─ guide-04-ayou-redesign.md           ← 插画完整设计说明：定位、诊断、概念、造型、尺寸验证
├─ assets/guide-04-ayou/
│  ├─ guide-04-ayou.svg                ← 可编辑矢量源（与 design/assets 同步）
│  ├─ guide-04-ayou-480.png            ← 2× 导出 = 运行时资源
│  └─ guide-04-ayou-960.png            ← 4× 高清母版，仅设计预览/宣传
├─ archive/
│  ├─ guide-04-ayou-v099.svg           ← 旧版矢量（仅追溯，不打包）
│  └─ guide-04-ayou-v099.png           ← 旧版 PNG（设计板对比用，不打包）
├─ themes/
│  ├─ NANYANG_FIZZ.md                  ← 创意方向：命名、情绪、配色、视觉、实现收敛记录
│  ├─ nanyang-fizz.tokens.json         ← 最终实现色板（22 角色 × 8 色板）与创意文案元数据
│  └─ CONTRAST_REPORT.txt              ← 对比校验输出
├─ preview/
│  ├─ guide-04-ayou-board.png          ← 插画设计板
│  ├─ guide-04-ayou.html               ← 插画设计板离线源
│  ├─ guide-04-ayou-size-proof.png     ← 四张 1:1 与 400% 放大证据
│  ├─ guide-04-ayou-58px-proof.png     ← 设计板内嵌的 4× 像素细节
│  ├─ nanyang-fizz-board.png           ← 南洋汽水概念板
│  └─ nanyang-fizz.html                ← 概念板离线源（@font-face 走仓库内置字体）
└─ tools/
   ├─ render_illustration.py           ← SVG → RGBA PNG，写回运行时与设计包副本
   ├─ make_proof_sheet.py              ← 生成小尺寸证据图
   └─ validate_fizz_tokens.py          ← 校验最终色板对比（只读）
```

## 复现 / 校验命令（在 `lvyu-dev` 根目录）

```bash
python design/v0910/tools/render_illustration.py
python design/v0910/tools/make_proof_sheet.py
python design/v0910/tools/validate_fizz_tokens.py
python design/tools/validate_design.py
```

说明：前两个工具需 Pillow 与本机 Chrome/Edge；`validate_fizz_tokens.py` 只用标准库。修改 `lib/`、`test/`、`pubspec.yaml` 的是其他 agent（UI 设计师实现主题、lead 统筹版本）；本目录本身没有对业务代码的改动。发布前整合测试以 lead 的最终结果为准。

**旅语 Lvyu · 开口，就是风景。**
