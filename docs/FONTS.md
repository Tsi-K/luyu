# 离线界面字体（0.8.1）

旅语 0.8.1 起在「设置 → 分语言字体」为中文、英文、马来文各提供 3 个选项：
系统默认 + 2 款随安装包分发的 SIL Open Font License 1.1 字体。所有内置字体都在
`assets/fonts/`，不联网加载，首次安装后即可离线使用。

| 界面语言 | 选项 | 字体族 | 上游（Google Fonts / github.com/google/fonts） | 字重 |
| --- | --- | --- | --- | --- |
| 中文 | 系统默认 | 平台系统字体 | — | — |
| 中文 | 思源黑体 | `NotoSansSC` | `ofl/notosanssc` | 400 / 600 |
| 中文 | 思源宋体 | `NotoSerifSC` | `ofl/notoserifsc` | 400 / 600 |
| 英文 | System | 平台系统字体 | — | — |
| 英文 | Inter | `Inter` | `ofl/inter` | 400 / 600 |
| 英文 | Merriweather | `Merriweather` | `ofl/merriweather` | 400 / 600 |
| 马来文 | Sistem | 平台系统字体 | — | — |
| 马来文 | Noto Sans | `NotoSans` | `ofl/notosans` | 400 / 600 |
| 马来文 | Andika | `Andika` | `ofl/andika` | 400 / 700 |

英文与马来文同用拉丁字母；Inter / Merriweather 保留完整拉丁字库，Noto Sans /
Andika 覆盖马来文变音符号（如 `ā ē ī ō ū`）。Noto Sans SC 与 Noto Serif SC 原版每款
17–25 MB，`tools/build_fonts.py` 只保留 GB2312 常用字、仓库 Dart/JSON 文本与标点
共约 8000 码位，并把变量字体实例化为静态字重（Noto Sans SC 两档各约 2.4 MB，
Noto Serif SC 两档各约 3.3 MB）；拉丁六款合计约 5 MB。缺字时仍会回退到系统字体。

授权文本随仓库与安装包分发：`assets/fonts/licenses/OFL-*.txt`。原始字体不提交，
只留在 `build/font_src/`；维护时按 `tools/build_fonts.py` 顶部说明下载并重新生成。

## 行为与持久化

- 每个语言的选择分别保存在设置存档 `luyu.settings.v1` 的 `fonts` 字段：
  `{"zh":"noto-serif-sc","en":"inter","ms":"andika"}`；旧存档没有该字段时全部为
  `system`，未知值回退到系统默认，不会因升级损坏。
- 当前界面语言选中的字体通过 `AppTheme.forPreset(fontFamily:, fontFamilyFallback:)`
  应用到 Material 3 的整套 `textTheme` / `primaryTextTheme`，标题、正文、按钮、
  弹窗、引导页全局生效；其他语言选中的内置字体会作为缺字回退（例如英文界面里的
  中文句子用「中文」一栏选的字体）。
- 设置页每组都有当前界面标识与即时预览；切换语言后全局主题立即换成该语言所选字体。
- 回归测试：`test/design/font_picker_test.dart`、`test/core/persistence_test.dart`。
