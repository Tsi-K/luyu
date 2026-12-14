# 素材接入规范（ASSETS）

> 本文只讲**怎么接**：目录、命名、替换步骤、验收。
> 采购什么、每类素材的规格与授权，见 [`MATERIALS.md`](../MATERIALS.md)；
> 视觉取值（色板、圆角、字号）见 [`DESIGN.md`](DESIGN.md)。

---

## 1. 现状：首版零素材

首版**不含任何图片、字体或音频文件**（`assets/` 目录尚未创建，`pubspec.yaml` 里的
`assets:` / `fonts:` 段是注释状态）。所有视觉元素由代码绘制：

| 视觉元素 | 现在的实现 | 替换入口 |
| --- | --- | --- |
| 场景封面 | `SceneCover`（`CustomPainter`：6 种几何母题 × 6 组色阶） | `lib/design/widgets/placeholders.dart` |
| 品牌标记 | `BrandMark`（波浪 + 落日圆点 + 绿松石渐变） | 同上 |
| 头像 | `AvatarMark`（首字母 + 色阶底） | 同上 |
| 图标 | 内置 `Icons.*`（Apache 2.0，随树摇裁剪） | `lib/core/glyphs.dart` |
| 字体 | 系统字族（`AppType.family = null`） | `lib/design/tokens.dart` |

好处：包体最小、Web 首屏最快、离线可用、没有版权风险。
代价：封面辨识度靠色块，正式上线前建议至少补齐 §3 的 P0 三类。

---

## 2. 目录结构（唯一权威版）

`pubspec.yaml` 里注释掉的路径就是这一套；**新增目录时必须同时加进 pubspec**，
否则 Flutter 不会打包，运行期会报 `Unable to load asset`。

```
assets/
├── images/
│   ├── covers/                 # 场景封面 16:9
│   │   ├── scene_georgetown.webp
│   │   └── scene_georgetown@2x.webp   # 可选：高清变体
│   ├── illustrations/          # 引导页 / 空状态插画
│   │   ├── onboard_1.webp
│   │   └── empty_favorite.webp
│   ├── avatars/                # 角色与默认头像 1:1
│   │   ├── role_guide.webp
│   │   └── avatar_default.webp
│   └── brand/                  # 品牌标记（矢量源文件也放这里）
│       ├── logo_44.webp
│       ├── logo_1024.png
│       └── logo.svg            # 只在设计稿里用，不进 App 包
├── audio/
│   ├── dialogue/               # 对话逐句配音
│   │   ├── dlg_georgetown_01.mp3
│   │   └── dlg_georgetown_02.mp3
│   ├── vocab/                  # 生词发音
│   │   └── vocab_batu.mp3
│   └── sfx/                    # 交互音效
│       ├── sfx_correct.mp3
│       ├── sfx_wrong.mp3
│       └── sfx_complete.mp3
└── fonts/
    ├── LuyuSans-Regular.ttf
    ├── LuyuSans-Medium.ttf
    └── LuyuSans-SemiBold.ttf
```

> `MATERIALS.md` 里的 `assets/illustrations/...` 是简写，实际落位统一为
> `assets/images/illustrations/...`；以本节为准。

---

## 3. 命名规范

### 3.1 通用规则

1. **全小写 + 下划线**，只用 `a-z 0-9 _`；禁止空格、中文、大写、括号、`#`、`+`。
   （Android 的 asset 路径大小写敏感，Windows/macOS 不敏感 —— 用大写只会在真机上炸。）
2. **`类型_对象[_变体]` 三段式**：类型前缀让文件在扁平列表里自带分类，对象用数据层 id。
3. **对象 id 必须与代码里的 id 一致**（`Scene.id` / `Vocab.id` / `Role.id`），
   例如场景 `georgetown` → `scene_georgetown.webp`，不写标题、不译成英文标题。
4. **序号补零两位**（`_01`、`_02`），保证字典序 = 播放顺序。
5. **不带版本后缀**（不要 `_v2`、`_final`、`_new`）。要换图直接覆盖同名文件，
   旧文件进 git 历史即可。
6. **语言不进文件名**：配音语种固定中文普通话；将来有多语配音时用
   `dlg_georgetown_01_ms.mp3` 这种**尾缀**，不要改前缀。

### 3.2 各类型前缀

| 前缀 | 素材 | 示例 | 关联字段 |
| --- | --- | --- | --- |
| `scene_` | 场景封面 16:9 | `scene_melaka.webp` | `Scene.id` |
| `onboard_` | 引导页配图 3:4 | `onboard_2.webp` | 引导页序号 |
| `empty_` | 空状态插画 1:1 | `empty_no_result.webp` | 页面语义 |
| `role_` | 岗位头像 1:1 | `role_frontdesk.webp` | `Role.id` |
| `avatar_` | 用户头像 | `avatar_default.webp` | — |
| `logo_` | 品牌标记 | `logo_44.webp` | — |
| `dlg_` | 对话配音 | `dlg_klcc_03.mp3` | `Scene.id` + 行号 |
| `vocab_` | 生词发音 | `vocab_checkin.mp3` | `Vocab.id` |
| `sfx_` | 交互音效 | `sfx_correct.mp3` | 答对 / 答错 / 完成 |

### 3.3 分辨率变体

优先用**单文件 WebP**（一张图走所有倍率）。确实需要多倍率时用 Flutter 的变体目录约定，
目录名带倍率、文件名不变：

```
assets/images/covers/scene_klcc.webp        # 1x 基准
assets/images/covers/2.0x/scene_klcc.webp   # 2x
assets/images/covers/3.0x/scene_klcc.webp   # 3x
```

> 变体目录**不需要**在 pubspec 里单独声明，声明父目录即可。

### 3.4 体积预算

| 类型 | 单文件上限 | 说明 |
| --- | --- | --- |
| 封面图 | ≤ 200 KB | 16:9、≥1600×900 源图压到 WebP q82 |
| 插画 | ≤ 150 KB | 透明底用 WebP 带 alpha |
| 头像 | ≤ 60 KB | 512×512 足够，圆形容器内安全 |
| 配音单条 | ≤ 120 KB | mono / 48kHz 源 → 96kbps MP3 或 64kbps AAC |
| 音效 | ≤ 30 KB | ≤ 300ms，−18 LUFS 归一化 |
| 字体 | ≤ 1.5 MB | 必须子集化（常用 3500 字 + 教材用字） |
| **整个 `assets/`** | **≤ 16 MB** | 超过就要考虑按场景分组按需下载（见 §6） |

---

## 4. 接入步骤

### 第 1 步：建目录、放文件

按 §2 建目录，按 §3 命名。这一步只动文件系统，不改代码。

### 第 2 步：在 `pubspec.yaml` 声明

把注释段替换成实际声明（**只声明用到的目录**，声明整个 `assets/` 会把设计稿源文件也打进包）：

```yaml
flutter:
  uses-material-design: true

  assets:
    - assets/images/covers/
    - assets/images/illustrations/
    - assets/images/avatars/
    - assets/images/brand/

  fonts:
    - family: LuyuSans
      fonts:
        - asset: assets/fonts/LuyuSans-Regular.ttf
        - asset: assets/fonts/LuyuSans-Medium.ttf
          weight: 500
        - asset: assets/fonts/LuyuSans-SemiBold.ttf
          weight: 600
```

音频目录等真正接播放器时再声明（`assets/audio/dialogue/` 等），避免包体提前膨胀。

### 第 3 步：替换占位组件（调用方不用改）

`lib/design/widgets/placeholders.dart` 里的三个 widget 都保持了「对外签名不变、
内部换实现」的形状，所以**只要改这三个类，8 个页面的调用点一行都不用动**。

`SceneCover`：把 `CustomPaint` 换成 `Image.asset`，并保留 `tone` 作为兜底
（图没加载出来时仍然是一块有设计感的色块，而不是灰色破图）：

```dart
@override
Widget build(BuildContext context) {
  final String asset = 'assets/images/covers/scene_$_sceneId.webp';
  return ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: SizedBox(
      width: width,
      height: height,
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        // 加载失败 / 图片缺失 → 退回原来的代码绘制版
        errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
            CustomPaint(painter: _CoverPainter(tone: tone, variant: variant)),
        // 加载中显示同色 wash 底，避免白闪
        frameBuilder: (BuildContext context, Widget child, int? frame, bool sync) =>
            sync ? child : ColoredBox(color: tone.wash, child: child),
      ),
    ),
  );
}
```

`SceneCover` 现在只接 `tone` / `variant`，**不知道是哪门课**。
要按场景取图，二选一：

- **推荐**：给 `SceneCover` 加一个可选 `String? assetId`，调用点传 `scene.id`
  （`home_page.dart` / `courses_page.dart` / `lesson_page.dart` / `progress_page.dart`
  共 5 处调用）。
- 省事：保持现状，按 `Scene.theme` 取图（`scene_siteStory.webp` 这种），
  一门主题一张图 —— 但同一主题的多门课会长得一样，只适合过渡期。

`BrandMark` / `AvatarMark` 同理：内部换 `Image.asset`，对外参数（`size` / `tone` /
`initials` / `toneIndex`）保持不变。

### 第 4 步：字体（可选）

改 `lib/design/tokens.dart` 两行即可全局生效，页面代码不用动：

```dart
class AppType {
  static const String? family = 'LuyuSans';        // 原来是 null
  static const String? displayFamily = 'LuyuSans'; // 想用衬线标题就换成 'Noto Serif SC'
}
```

同时要确认字重映射：`AppType._style` 里用到 `w400 / w500 / w600`，
所以字体至少要提供 Regular(400)、Medium(500)、SemiBold(600) 三档，
否则字重会被合成（发虚）。

### 第 5 步：验证

```bash
export PATH="/c/Users/Admin/.flutter-sdk/flutter/bin:$PATH"
cd app-dev

flutter pub get
flutter analyze                 # 必须 0 issue
flutter build web --release     # 必须出 build/web
flutter run -d chrome           # 抽查：图不白闪、暗色不刺眼、切三语不溢出
```

重点看四件事：

1. **没有 `Unable to load asset`** —— 有的话就是 pubspec 少声明了目录，或文件名大小写不符。
2. **首帧不白闪** —— `frameBuilder` 的 `tone.wash` 底色是否生效。
3. **深色主题** —— 亮图在 `#0E1413` 底上刺眼时，加 8% 黑色蒙层（`fade(Colors.black, 0.08)`）。
4. **包体** —— `flutter build web --release` 的 `build/web` 目录总大小，
   以及 `assets/` 子目录的实际体积是否落在 §3.4 预算内。

---

## 5. 音频接入（v0.2 已接入，以下为最初的设计约定）

首版没有播放器。接入时建议：

1. 引 `just_audio`（唯一的第三方依赖，需同步修改 `pubspec.yaml` 的依赖策略注释）。
2. 文件名映射用 **`Scene.id` + 行号**（`dlg_<sceneId>_<nn>.mp3`），不要用文案哈希 ——
   文案改了音频不该断链。
3. 生词音频按 `Vocab.id` 命名（`vocab_<id>.mp3`）。`Vocab.id` 目前是全局唯一的短 slug，
   接入前先跑一遍去重校验（见 §7 的脚本）。
4. 音频与 UI 解耦：只暴露 `playLine(sceneId, index)` / `playVocab(vocabId)` 两个接口，
   页面不直接碰文件路径。

---

## 6. 分包与按需下载（素材超过预算时）

`assets/` 超过 16 MB 以后不要再往主包里塞，按场景拆成内容包：

```
assets/content/v1/
├── manifest.json          # 版本号 + 每个场景的图片/音频清单 + 校验和
├── georgetown/…
└── melaka/…
```

主题化的地址应该是 `MockData` → `ContentRepository`，页面只认 `Scene.id`。
这条在 README 的路线图里对应 v0.3「内容后台化」，不要把这条写死进页面。

---

## 6.5 内容 JSON（已落地）

真实内容已经过一次管线，产物在 `assets/content/`：

```
assets/content/
├── expressions.json   # 30 句，按 exp.polite / exp.intro / exp.service 分组
├── guide.json         # 10 篇讲解，54 句
├── dialogue.json      # 4 场景 20 回合（含一问多答）
├── oral.json          # 18 随机问答 + 10 讲解练习 + 3 行程规划
├── lexicon.json       # 40 词
├── manifest.json      # schema 版本与条目计数
└── media.json         # audio 188 条已登记（TTS 演示版）；10 张讲解配图已入 assets/images/guide/
```

页面不读 Excel，只认这些 JSON；`docs/CONTENT.md` 记录了 xlsx 列约定与构建命令。
新增素材时**只改 `content/source/*.xlsx` 与 `media.json`**，再跑 `python tools/content_build.py`，
页面代码不需要动。示范音可由 `python tools/tts_build.py` 一键生成并自动登记。

## 7. 命名与完整性校验

放素材之前/之后各跑一次（只依赖 Python 标准库）：

```python
import os, re, sys

ROOT = "assets"
BAD = re.compile(r"[^a-z0-9_.\-/]")   # 允许小写、数字、下划线、点、连字符、斜杠
ok = True
for dirpath, _, files in os.walk(ROOT):
    for f in files:
        rel = os.path.join(dirpath, f).replace("\\", "/")
        if BAD.search(rel):
            print("命名不合规:", rel); ok = False
        if os.path.getsize(os.path.join(dirpath, f)) > 200 * 1024 and not f.endswith(".ttf"):
            print("单文件超 200KB:", rel)
sys.exit(0 if ok else 1)
```

再检查「数据里有的 id，素材里是否都有」：遍历 `MockData.scenes` 的 `id`，
确认 `assets/images/covers/scene_<id>.webp` 存在；`MockData.vocab` 同理。
缺图不要静默，构建期打印出来。

---

## 8. 常见坑

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| 运行期 `Unable to load asset` | pubspec 没声明目录 / 文件名大小写不符 | 声明父目录；全部改小写 |
| 只在 Android 真机炸 | Windows 文件系统大小写不敏感，Android 敏感 | 统一小写 + 下划线 |
| 包体突然涨 5 MB | 声明了整个 `assets/`，把设计稿源文件打进去了 | 只声明子目录，源文件移到 `design/` 之外 |
| Web 上换了图还是旧图 | Service Worker / 浏览器缓存 | 硬刷新；发布时改 `web/index.html` 的版本号 |
| 图糊 | 只提供 1x 且被拉伸到 2x/3x | 提供 16:9 大图或 `2.0x/3.0x` 变体 |
| 深色下刺眼 | 亮底插画直接贴上去 | 8% 暗色蒙层 / 提供深色版插画 |
| 字体生效但字重不对 | 只给了 Regular | 补 500/600 两档，或在 `_style` 里只用到已有的字重 |

---

## 9. 验收清单

- [ ] 文件命名全部符合 §3.1（小写、下划线、id 对齐、序号补零）
- [ ] `pubspec.yaml` 只声明了实际用到的子目录
- [ ] `flutter analyze` 0 issue，`flutter build web --release` 通过
- [ ] 首页 / 课程列表 / 对话 / 进度四处封面显示正常，无白闪、无破图
- [ ] 深色主题抽查 3 页，亮图已加蒙层
- [ ] 三语切换后文本不溢出（马来文 / 英文比中文长 30–60%）
- [ ] `assets/` 总体积 ≤ 16 MB，单图 ≤ 200 KB，字体 ≤ 1.5 MB
- [ ] 授权文件归档到 `docs/licenses/`（字体、插画、配音、真人肖像）
- [ ] 更新 [`MATERIALS.md`](../MATERIALS.md) 里对应条目的勾选状态
