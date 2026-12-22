# 旅语 Lvyu v0.1.0

面向马来西亚文旅一线从业者（导游 / 酒店前台 / 民宿 / 景点讲解 / 餐饮）的职业中文学习 App，
第一个可运行、可继续补内容的框架版。

## 这个版本里有什么

- **175 条真实课本内容**：常用表达 30、导览讲解 10 篇 54 句、情景对话 4 场景 20 回合
  （6 组一问多答）、口语任务 31（随机问答 18 / 讲解练习 10 / 行程规划 3）、词表 40、游客画像 3。
- **完整学习链路**：引导页 → 首页四板块 → 板块浏览 → 内容详情（逐句/逐回合）→ 口语训练台
  （计时环 + 示范音 + 录音回放 + 三档跟读自评 + 6 分制自评面板）→ 学习进度。
- **三语混排**：中文为主轴，拼音 / 英文 / 马来文为辅；缺译文自动收起，不显示空壳。
- **明暗双主题 + 桌面端手机框**：视口 ≥600 时整应用收进 420 宽手机框，桌面截图即宣传图。
- **零第三方运行时依赖**：Flutter 3.50 / Dart 3.10。

## 下载哪个

| 文件 | 用途 |
| --- | --- |
| `lvyu-web-v0.1.0.zip` | 解压后任意静态服务器打开（`python -m http.server`），浏览器直接体验；Web 端示范音与录音可用 |
| `lvyu-windows-v0.1.0.zip` | Windows 免安装版，解压运行 `lvyu.exe` |
| `app-release.apk` | Android 6.0+ 安装包（debug 签名，测试用） |
| `Source code (zip)` | 源码；按 README「运行与构建」执行 `flutter pub get && flutter run` |

三个平台产物都由 GitHub Actions 在本 tag 上自动构建，构建日志见仓库 Actions 页。

## 已知限制

- 无持久化：刷新即清空，`shared_preferences` 在 v0.2 路线图里。
- 音频只在 Web 端可用（浏览器 TTS + MediaRecorder）；Android / iOS 走占位实现。
- 61 条内容警告：30 条常用表达缺英文/马来文对照、31 条口语示范答案仍是草稿（学生端不显示）；无真实配音与插图（`assets/content/media.json` 为空表，Web 示范音由浏览器 TTS 生成）。
- iOS 工程需执行一次 `flutter create --platforms=ios .` 生成。

## 校验

- `flutter analyze`：0 问题
- `flutter test`：61 条通过（内容契约 / 校验器 / 页面 / 布局三视口）
- 内容包：`python tools/content_build.py --check` → 175 条、0 错误

MIT © 2026 Lvyu Project Contributors
