# 旅语 Luyu v0.8.8

> 后续修复：v0.8.9 进一步修复 Windows 上阿游浮标在 Ctrl / Alt 修饰键后出现白环的问题，并为首页今日卡、通关卡与两个胶囊补齐即时按压 / 悬停 / 涟漪反馈。

这一版处理六件事：桌面上按 Ctrl / Alt 出现的白框、侧栏标题的双下划线、首页头像的导航逻辑、语音挑战示范音、外文界面的中文提示，以及情景对话里“可替换答句”的真正交互。

## 1. 按住 Ctrl / Alt 不再闪白框

- **根因**：Flutter 在收到键盘按键后会切到键盘可见焦点模式。窗口有聚焦控件时，默认 `focusColor` 会在控件上叠一层白色（深色主题为 12% 白）焦点块；侧栏导航项等 `InkWell` 就可能看起来像突然多出一个白框。
- **修复**：`AppTheme` 统一把 `focusColor` 设为透明，消除 Ctrl / Alt 触发的默认白块；桌面侧栏的每个导航项、底部导航与侧栏折叠按钮也显式使用透明焦点色，悬停 / 按下反馈保留。
- 回归测试锁定主题焦点色透明、侧栏 `InkWell` 焦点色为空或透明，不再依赖默认白色。

## 2. “学习空间 / WORKSPACE”不再有双下划线

- **根因**：0.8.7 把侧栏挪到 Navigator 外侧后，侧栏缺少 `Material` / 正常 `DefaultTextStyle` 祖先，分组标题继承了 Flutter 的兜底文字样式（红色双下划线）；由于颜色、字号已被显式覆盖，只剩那条奇怪的下划线。
- **修复**：侧栏整体包进透明 `Material`，同时 `AppType.eyebrow` 明确 `decoration: TextDecoration.none`。测试断言合并后的标题样式不含 `underline` 与 `double`。

## 3. 首页头像直接切到侧栏「我的」标签

- **行为调整**：不再从首页推入独立 `ProfilePage`。点击头像调用 `ShellNavigationController.select(3)`，与点侧栏 / 底部导航的「我的」完全一致：标签在原位切换，桌面侧栏高亮「我的」，手机底部导航高亮「我的」，不压入新路由，也不需要二级返回键。
- `Route.openProfile` / `ProfilePage(embedded: false)` 的独立页返回仍保留作其他独立入口的保险；主框架的「我的」标签继续显式 `embedded: true`。
- 宽屏与手机测试改为断言头像切换后 `IndexedStack.index == 3`、`Navigator.canPop() == false`，并验证从「我的」再回首页。

## 4. 语音挑战示范音：真正播放神经语音 mp3

- **为什么听起来人机**：内容包里的 765 条示范音本来就是 Edge TTS（Xiaoxiao / Yunxi 神经语音）生成的 mp3；但关卡播放器的「听示范 / 播放示范音」按钮此前直接调用系统 TTS（Windows 的 PowerShell / System.Speech，Android 的 flutter_tts），没有走 `media.json` 里的离线音频，所以声音机械。
- **修复**：
  - 扩展 `tools/tts_build.py`，从 `academy_catalog.dart` 与 `academy_places.dart` 提取 8 个岗位关 + 5 个地点关的 **13 条听辨门 `ttsText` + 13 条语音挑战 `speaking.targetZh`**（共 26 条），用 Edge TTS `zh-CN-XiaoxiaoNeural`（语速 -10%）重新合成；生成 `assets/audio/academy_*.mp3` 并登记到 `assets/content/media.json`（791 条音频）。
  - `StagePlayerPage` 的示范音按钮现在先按 `academy.<stageId>` 查媒体表并调用 `playAsset()` 播放随包 mp3；只有资源缺失、格式不支持或播放失败时才回退系统 TTS。听辨门与语音挑战共用这一路径。
- 测试覆盖全部 26 条音频已登记且文件非空；点击语音挑战示范音播放 `academy_job_checkin_speaking.mp3` 而不是调用 `speak()`；听辨门同理。音频仍是合成演示音，后续可替换真人录音。

## 5. 外文界面的中文提示本地化（语音挑战等）

- **根因**：学院内容目录与关卡播放器是后加的独立 Dart 数据，界面文案大量硬编码中文，没有接入 `AppLanguage`。
- **修复**：
  - 新增 `academy_l10n.dart`：关卡类型标签 / 提示、13 个节点名、13 个语音挑战的提示与发音建议都提供英 / 马双语；其余关卡按类型显示对应语言的操作提示。
  - `StagePlayerPage` 的操作文案全部三语化：顶部标题、别名 / 副标题、关卡说明、听 / 播示范按钮、计时环（`进行中 / 目标 / Target / Sasaran`）、提示卡、轮到你开口、录音识别反馈、自评按钮、完成提示、再练 / 完成栏等；`TimerRing` 也接入共享字符串表。
  - `JourneyNodePage` 与 `AcademyHomePage` 的标题、阶段列表标签、状态、入口说明、统计标签、报告 / 徽章标题也接入三语；中文目标句、拼音、关键词、备选答句和内容详解仍保留中文作为学习内容。
- 新测试在英文与马来文下打开酒店入住语音挑战，断言标题、提示、发音建议、计时环、Start / Mula、自评与界面文案均为对应语言，中文目标句仍显示；同时修复了马来文连续学习标签过长导致的 4.3px 溢出。

## 6. “可替换答句”现在真的可切换

- **原来看起来像什么**：情景对话把每个备选答句同时竖排成多个气泡，只在第二个气泡上方标一行「可替换答句」，没有选择动作；用户不知道它到底有什么用，也无法“替换”。
- **现在的交互**：
  - 每个回合默认只显示一句当前答句气泡；有多句备选时，在问句和答句之间显示「可替换答句 / Switch reply / Tukar jawapan」和「答法 1 / Reply 1 / Balasan 1…」胶囊按钮。
  - 点击任一「答法」立即把当前答句气泡替换为该句：中文、拼音、英文、气泡 id 与播放音频都切换为选中项；默认选中答法 1，返回 / 重进页面恢复默认。
  - 点当前气泡仍播放所选答句自己的 mp3，并在该气泡上显示声波动效；不再同时堆叠多个备选气泡。
- 回归测试覆盖默认只显示主答句、切到答法 2 后内容与音频 id 都替换且旧气泡移除、切回答法 1、三种答法依次替换、英文标签与右锚布局、暗色主题和不同宽度不溢出。

## 验证与升级

- `flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **480 passed / 1 skipped / 0 failed**；`flutter build web --release` 成功。
- 新增 / 更新测试：侧栏下划线与焦点色、首页头像切标签（宽屏 / 手机）、语音挑战与听辨门播放神经语音、全部 26 条学院音频登记、英文 / 马来文语音挑战文案、马来文长度边界、可替换答句切换与播放、英文 / 暗色布局。默认跳过的 1 条是需 `LUYU_AI_LIVE=1` 的 live 模型用例。
- 版本为 `0.8.8+34` / `AppMeta.version=0.8.8`，继续三段版本号；Windows / Android / Web 产物由发布 CI 构建并校验签名；真实桌面按键、真机音频听感与安装仍以设备验收为准。
- Windows 0.8.3 及更新版本、Android 0.8.1 及更新版本可在「我的 → 检查更新」应用内升级。

## 下载

- Windows 安装版：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows-setup.exe>
- Windows 免安装版：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows.zip>
- Android 安装包：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-android.apk>
- 网页版：<https://tsi-k.github.io/luyu/>
