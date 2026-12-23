# 旅语 Lvyu · v0.9.10 设计交付与 v0.9.11 更新索引

本目录保留 v0.9.10「第四站草帽气泡插画」与「南洋汽水 Nanyang Fizz」主题的设计规范、最终色值 tokens 与对比报告；四项汽水主题已在 **v0.9.11** 升级为真正同屏多色的 `AppFizzTheme` 系统（见 [NANYANG_FIZZ.md](themes/NANYANG_FIZZ.md)）。

> **v0.9.11 目录清理说明**：概念板 PNG、离线 HTML、尺寸证明图、旧版归档、重复的插画副本与过程脚本属于设计中间稿，已从仓库移除；真实上线截图只保留在 [`docs/screenshots/`](../../docs/screenshots/README.md) 的当前版本图集中。运行时与设计源 SVG / PNG 仍完整保留在 [`design/assets/`](../assets/)，校验脚本统一放在 [`design/tools/`](../tools/)。

## 保留的交付

| 内容 | 文件 | 说明 |
| --- | --- | --- |
| 第四站插画规范 | [`guide-04-ayou-redesign.md`](guide-04-ayou-redesign.md) | 「会回话的草帽气泡」：金色草帽 + 深玉对话气泡 + 三个奶白回话点，58×46 仍清楚；运行时资源为 `assets/images/travel/guide-04-ayou.png`，设计源与导出留在 `design/assets/illustrations/`。 |
| 南洋汽水主题规范 | [`themes/NANYANG_FIZZ.md`](themes/NANYANG_FIZZ.md) | 四款汽水的命名、情绪、配色分工、`AppFizzTheme` 多色角色、组件接入与无障碍规则。 |
| 最终色值 tokens | [`themes/nanyang-fizz.tokens.json`](themes/nanyang-fizz.tokens.json) | 4 主题 × 亮暗 × 22 个基础 `AppPalette` 角色 = 176 个值，另加每套色板的 `multicolor`（渐变、`pops/onPops`、`washes/onWashes`）。与 `lib/design/theme_presets.dart`、`lib/design/tokens.dart` 同步。 |
| 对比报告 | [`themes/CONTRAST_REPORT.txt`](themes/CONTRAST_REPORT.txt) | WCAG 2.1：每套 38 对基础组合（304 项基准）+ 19 对多色组合（152 项扩展）= 8 套共 **456 项**全部通过。 |

## 四款主题一览（id / 中文 / English / Bahasa Melayu）

| id | 中文名 | English | Bahasa Melayu | v0.9.11 多色组合（亮 / 暗） |
| --- | --- | --- | --- | --- |
| `mango` | 芒果汽水 | Mango fizz | Soda mangga | 芒果黄 + 皇家紫 + 珊瑚橙 + 松青 / 茄紫夜色 + 霓虹芒果黄 + 汽水青 + 蜜桃 |
| `telang` | 蝶豆紫蓝 | Blue pea violet | Ungu bunga telang | 薰衣草 + 电光靛紫 + 柠檬黄 + 莓红 / 午夜靛蓝 + 霓虹黄 + 薄荷青 + 亮粉 |
| `pandan` | 斑兰薄荷 | Pandan mint | Pudina pandan | 薄荷 + 深松绿 + 柠檬黄 + 西瓜粉 / 深林翡翠 + 荧光薄荷 + 柠檬黄 + 冰蓝 |
| `naga` | 火龙粉紫 | Dragonfruit punch | Soda buah naga | 火龙果粉 + 深玫紫 + 明黄 + 电光紫 / 茄紫夜 + 霓虹玫粉 + 明黄 + 长春花紫 |

手帖经典四套（`santai` 南洋手帖、`terracotta` 暖砂陶土、`indigo` 槟城靛蓝、`rose` 扶桑玫红）保持原色值与单色派生规则，`fizz == null`，视觉不变；默认 id 仍是 `santai`。

## 复现 / 校验命令（在 `lvyu-dev` 根目录）

```bash
python design/tools/validate_design.py          # 基础手帖 token 对比度 + 关键设计资产
python design/tools/validate_fizz_tokens.py     # 8 套汽水色板 × 57 对 = 456 项
flutter test --no-pub test/design/fizz_theme_test.dart test/design/fizz_theme_screen_test.dart
```

`validate_fizz_tokens.py` 只读标准库，`CONTRAST_REPORT.txt` 即其输出。Flutter 侧以 `lib/design/theme_presets.dart`、`lib/design/tokens.dart`、`lib/design/widgets/fizz_decor.dart` 与测试为准。

**旅语 Lvyu · 开口，就是风景。**
