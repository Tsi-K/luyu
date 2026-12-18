# 素材清单 · MATERIALS

当前已接入 **22 张授权照片**（10 张讲解配图 + 12 张情景配图，来源与许可见 `docs/IMAGE_CREDITS.md`）、
**765 条 Edge TTS 演示音**与 **300 词词表**；引导页已使用已有实景照片，其余封面、空状态插画与品牌插画仍是代码绘制占位
（`CustomPainter` + 色块 + Material 图标）。0.8.1 起随包内置 6 款 SIL OFL 1.1
离线界面字体（授权文本在 `assets/fonts/licenses/`，详见 `docs/FONTS.md`）。包体离线可用，已有素材均登记来源。

下面仍是需要继续补齐 / 替换的素材清单。每条都写了**规格**和**落位**，交付时按此验收。

---

## 1. 插画（优先级 P0）

| # | 素材 | 数量 | 规格 | 落位 |
| --- | --- | --- | --- | --- |
| 1.1 | 场景封面：景点讲解 / 餐饮 / 行程 / 礼仪 / 服务 | 5 | 16:9，≥1600×900，PNG/WebP，边缘留 12% 安全区 | `assets/illustrations/scene_<theme>.webp` → 替换 `SceneCover` |
| 1.2 | 引导页配图（3 页价值说明） | 3（v0.6.0 已用实景照片，定制插画可选） | 3:4 竖版，≥1200×1600 | `assets/images/guide/klcc.jpg`、`scene/checkin.jpg`、`scene/dining.jpg` |
| 1.3 | 空状态插画（无收藏 / 无结果 / 完成） | 3 | 1:1，≥800×800，单色可换 | `assets/illustrations/empty_*.webp` |
| 1.4 | 品牌标记 | 1 | SVG 矢量，44×44 与 1024×1024 两版 | 替换 `BrandMark` |

| 1.5 | 内容插图：景点/美食/手工艺/服务 24 篇 | 10 已有 + 14 待补 | 16:9，≥1600×900（美食/手工艺 1:1 亦可） | 已有：`gd_klcc` / `gd_merdeka` / `gd_tanjungaru` / `gd_tunkuabdulrahman` / `gd_peranakan` / `gd_bakkutteh` / `gd_satay` / `gd_nyonya` / `gd_musangking` / `gd_pewter`；待补：`gd_penanghill` / `gd_georgetown` / `gd_kekloksi` / `gd_stadthuys` / `gd_jonker` / `gd_kinabalu` / `gd_kuching` / `gd_nasilemak` / `gd_laksa` / `gd_tehtarik` / `gd_batik` / `gd_songket` / `gd_batuferringhi` / `gd_afamosa`，media.json `images` 键为脚本 id。已有图片的来源与许可逐张记在 `docs/IMAGE_CREDITS.md` |
| 1.6 | 情景对话场景配图（12 个话题） | 12 已有 | 16:9，≥1200×800，JPEG，单张 ≤ 350 KB | 已有：`assets/images/scene/<topic>.jpg`（directions / payment / time / food / checkin / room / dining / shopping / pickup / taxi / clinic / bank）；来源与许可见 `docs/IMAGE_CREDITS.md` 情景配图一节 |

> 风格要求：与现有 tokens 同一色系（绿松石 + 暖砂 + 赭红点缀），扁平 + 轻微肌理，
> **不要**卡通人物大特写、不要 3D 渲染、不要写实照片堆叠 —— 会立刻破坏「专业文旅」的定位。
> 建议统一由一位插画师出一套，混搭风格比没有插画更糟。

## 2. 音频（优先级 P0）

当前 684 条条目（384 条板块内容 + 300 词词表）里，可配音的句子共 **765 条**：常用表达 132 句（通用 90 + 岗位短句 42）+ 对话 164 条（60 问句 + 104 答句）
+ 讲解句 129 句 + 随机问答 40 题 + 词表 300 词。命名与映射写在 `assets/content/media.json`：

```json
{ "audio": { "exp.polite.01": "assets/audio/exp_polite_01.mp3" } }
```

| # | 素材 | 数量 | 规格 | 落位 |
| --- | --- | --- | --- | --- |
| 2.1 | 常用表达示范音 | 132（通用 90 + 岗位短句 42） | 24kHz mono MP3，单条 ≤ 8s | `assets/audio/exp_<group>_<nn>.mp3`，键 = 内容 id |
| 2.2 | 对话示范音 | 164 | 同上；问句与每个答句各一条 | `assets/audio/dlg_<scene>_<exchange>_<q-a1-a2>.mp3` |
| 2.3 | 讲解句示范音 | 129 | 同上；语速 0.95×，句间留 350ms | `assets/audio/gd_<slug>_p<n>.mp3` |
| 2.4 | 随机问答题干示范音 | 40 | 同上 | `assets/audio/qa_<id>.mp3`，键 = 内容 id |
| 2.5 | 词表读音 | 300 | 同上，单条 ≤ 4s | `assets/audio/vocab_v<nnn>.mp3` |
| 2.6 | 交互音效（可选） | 3 | ≤ 300ms，归一化到 −18 LUFS | 答对 / 答错 / 完成 |

> 落地方式：把音频放进 `assets/audio/`，在 `media.json` 的 `audio` 表登记 id → 路径；
> 页面按 id 查询，缺条目时回落到浏览器 TTS。录音要求**普通话播音级**，AI 朗读需母语者审听。
>
> **当前状态（演示版已生成）**：765 条全部由 Edge TTS 合成，共约 15 MB，脚本 `tools/tts_build.py`：
> 表达/问句用 `zh-CN-XiaoxiaoNeural`（女声，-10%），答句/讲解用 `zh-CN-YunxiNeural`（男声）。
> 详情页已接「点句子即播」，Web 端走 `luyu_audio.js` 的 `Audio`，缺条目回落浏览器 TTS。
> 这版音质只够内测演示——正式发布前请按上表替换为真人 / Azure 神经音（脚本 `--provider azure` 可直连），
> 换音后跑 `python tools/tts_build.py --force && python tools/content_build.py` 即可。

## 3. 头像与人物（优先级 P1）

| # | 素材 | 数量 | 规格 |
| --- | --- | --- | --- |
| 3.1 | 角色头像（导游 / 前台 / 客房 / 民宿主 / 讲解员 / 服务员 / 收银） | 7 | 1:1，≥512×512，圆形容器内安全 |
| 3.2 | 用户默认头像 | 3 | 同上，可用于性别/无性别三种 |
| 3.3 | 真人照片（如需） | — | **必须**有肖像权书面授权，且注明可否用于商业宣传 |

## 4. 字体授权（v0.8.1 已落地）

0.8.1 起设置页为中文、英文、马来文各提供「系统默认 + 2 款随包字体」：思源黑体 /
思源宋体、Inter / Merriweather、Noto Sans / Andika，全部为 SIL OFL 1.1，授权文本
位于 `assets/fonts/licenses/`，生成方式与子集范围见 `docs/FONTS.md`。后续仍需注意：

| 用途 | 建议 | 授权 | 注意事项 |
| --- | --- | --- | --- |
| 中文正文 | Noto Sans SC / 思源黑体 | SIL OFL 1.1（可商用、可嵌入） | 全量 4–8MB，**必须做子集化**（仅常用 3500 字 + 教材用字） |
| 拉丁/马来文 | Inter / Source Sans 3 | SIL OFL 1.1 | 需含 `ā ē ī ō ū` 与 `ng'` 组合 |
| 展示标题（可选） | 一款有书法感的衬线（如 Noto Serif SC） | OFL | 只用于大字号标题，控制体积 |
| 数字/指标 | Inter tabular figures | OFL | 成绩页数字等宽更整齐 |

> ⚠️ 商业字体（如方正、汉仪、Adobe Fonts）需按**使用人数 / 嵌入方式**单独购买授权，
> 且部分协议禁止 App 内嵌。采购前先确认「移动应用嵌入」这一项。

## 5. 图标

| 来源 | 授权 | 现状 |
| --- | --- | --- |
| Material Icons（内置 `Icons.*`） | Apache 2.0 | ✅ 已使用，无额外文件 |
| 自定义行业图标（免税店、登机口、行李寄存…） | 需自制或购买 | ⏳ 待补，放入 `assets/icons/` 并改为 `SvgPicture` |

## 6. 文案与审校（优先级 P0）

| 项 | 说明 |
| --- | --- |
| 中文教材用语 | 需**普通话母语者 + 对外汉语教学背景**审校，尤其量词、敬语、行业术语 |
| 马来文翻译 | 需**马来语母语者**审校（当前 `Strings` 表中的 BM 为占位译文，仅保证结构） |
| 英文翻译 | 需母语级润色，避免「中式英语」 |
| 拼音 | 需逐字校对（含轻声、变调），建议用 `pinyin-pro` 类工具生成后再人工核对 |
| 行业术语 | 与马来西亚本地用法对齐（如「柜台」vs「前台」，「打包」vs「外带」） |

## 7. 合规与法务

- **PDPA 2010（马来西亚个人数据保护法）**：一旦接入账号、录音或位置，需隐私政策 + 数据留存说明。
- **录音类功能**（跟读评分）：需在首次使用时明确授权，并说明音频是否上传云端。
- **图片**：景点照片需确认拍摄许可；寺庙、清真寺内部通常禁止拍摄或需特别授权。
- **教材内容**：若引用现有教材例句，确认版权；自编例句优先。

## 8. 素材替换检查清单

- [ ] 所有图片为 WebP，单张 ≤ 200KB，总计 ≤ 4MB
- [ ] 所有音频为单声道、已归一化，总计 ≤ 12MB
- [ ] 字体已子集化，单个 ≤ 1.5MB
- [ ] 每张图片在深色主题下不刺眼（必要时加 8% 暗色蒙层）
- [ ] 三语文案齐备，无 `Strings` 键缺失告警
- [ ] 授权文件归档到 `docs/licenses/`
