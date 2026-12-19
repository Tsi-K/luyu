# 旅语 Luyu v0.8.9

> 后续调整：v0.9.0 移除了阿游浮标自带的独立焦点环，改为由 Tab 开启的统一品牌焦点框；v0.8.9 的“鼠标点过后按 Ctrl / Alt 不产生内部白环”继续成立。

这一版修复两个桌面端交互问题：主页卡片多个点击区没有可感知反馈；Windows 上按 Ctrl / Alt 仍会让阿游浮标冒出白色圆环。

## 1. 主页卡片各点击区都有明确反馈

- **根因**：
  - 「南洋通关」大卡片和下方两个胶囊入口都用裸 `GestureDetector`，没有涟漪、悬停、按下缩放或指针光标；
  - 「今日开口一句」卡片虽已有 `InkWell`，但涟漪只有 10% 透明度且没有按压 / 悬停状态，点击右上角箭头等位置时几乎看不出反馈；
  - 同一张卡片内整卡进入关卡、两个胶囊分别进入双线通关图和通关总览，却看不出哪些区域可点、是否点中。
- **修复**：
  - 今日卡与通关卡改为 `Material + Ink/InkWell`，增加悬停轻微放大（1.004× / 1.003×）、按下缩回（0.992×）、更明显的涟漪与高亮，并保留键盘焦点色透明（不再触发白框）。
  - 按下态由 `Listener` 在指针按下的当帧驱动，不等待 Tap 判定；点击整卡任意位置（包括右上角箭头、底部行动行、右侧箭头圆钮）都会进入对应页面并有同一套按压反馈。
  - 两个胶囊从 `GestureDetector` 改为独立的 `InkWell` + `_TapPulse`：按下缩到 0.97×、涟漪与悬停高亮、读屏按钮语义、`StadiumBorder` 裁剪；`home.shiftDeskLink` 仍进入双线通关图（交班台），`home.academyOverview` 仍进入通关总览 / 错题本，互不误触。
- **回归测试**：鼠标移到今日卡右上箭头 → 悬停放大；按下 → 同帧缩回；松开进入表达详情页。通关卡箭头同样验证悬停 / 按下并进入关卡播放器；两个胶囊分别断言 `InkWell` 有非透明涟漪与悬停反馈并进入各自目标页。

## 2. Windows 按 Ctrl / Alt 不再出现阿游白环

- **根因**：0.8.7 给阿游浮标加了“键盘导航才显示的中性焦点环”（深色主题下 `p.ink` 为近白色）。但 `_onDockKey` 在判断按键前就清掉了 `_focusRequestedByPointer`；鼠标点过阿游后按 Ctrl、Alt、Shift 等修饰键，会把焦点误判成键盘导航，于是画出白色圆环。
- **修复**：`_onDockKey` 现在只对浮标真正的操作 / 导航键（Enter、Space、C、Escape、方向键）清指针来源；Ctrl / Alt / Shift / Meta 等修饰键与系统快捷键直接忽略，不改变焦点来源。鼠标 / 触屏点过阿游后，按住 Ctrl 或 Alt 不会再出现白环；真正用方向键操作后仍显示中性细环，再次鼠标 / 手指按下立即隐藏。
- **回归测试**：在 Windows 传统高亮模式下鼠标点按阿游后依次发送 CtrlLeft、AltLeft，断言无焦点环；再发送方向键才出现中性环，并验证再次点按隐藏。

## 验证与升级

- `flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **481 passed / 1 skipped / 0 failed**；`flutter build web --release` 成功。
- 新增 `test/features/home_card_feedback_test.dart`，并扩展 `ayou_global_assistant_test.dart` 的 Ctrl / Alt 回归。
- 版本 `0.8.9+35` / `AppMeta.version=0.8.9`，继续三段版本号；Windows / Android / Web 产物由发布 CI 构建并校验签名，真实 Windows 按键手感与主页点击反馈仍以桌面实际运行为最终验收。
- Windows 0.8.3 及更新版本、Android 0.8.1 及更新版本可在「我的 → 检查更新」应用内升级。

## 下载

- Windows 安装版：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows-setup.exe>
- Windows 免安装版：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows.zip>
- Android 安装包：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-android.apk>
- 网页版：<https://tsi-k.github.io/luyu/>
