# 旅语 Lvyu v0.9.0

这一版把桌面窗口、卡片裁切和纯键盘无障碍模式做成完整体验，并统一了卡片、头像与焦点的视觉交互语言。

## 1. Windows 窗口增加最小尺寸限制

- 新增 `windows/runner/window_limits.h`：窗口逻辑最小尺寸 **1000×640**（96dpi）。
- Win32 `Win32Window::MessageHandler` 响应 `WM_GETMINMAXINFO`，按当前窗口所在显示器 DPI 换算最小跟踪尺寸，并读取 `GetMonitorInfoW` 的工作区大小做上限保护；小屏幕上不会要求超出工作区的最小尺寸。
- `main.cpp` 的初始窗口尺寸同样遵守最小限制（且不超过工作区），最大化 / 正常缩放仍交给系统；窗口不会再缩成 150px 宽的细条导致侧栏、卡片和底部导航被挤压。
- 静态契约测试锁定最小尺寸常量、`WM_GETMINMAXINFO`、DPI / 工作区保护和初始尺寸下限；Windows 编译由标签 CI 的 `build-windows` 验证。

## 2. 推荐卡不再越界绘制

- **根因**：主页「为你推荐」横向 `ListView` 与讲解练习的横向选项列表使用了 `clipBehavior: Clip.none`。在桌面两栏布局的窄右栏里，横向卡片会画到所属栏外、压到相邻内容或页面边缘。
- **修复**：两处横向列表改用 `Clip.hardEdge` 并在列表尾部留出少量呼吸间距；卡片自身保留圆角和 `AppCard(clip: true)`。1280×1100 两栏与 1000×750 单栏视口都验证 `ListView` / `Viewport` 的裁切行为与页面边界；源码契约测试禁止这两处再回到 `Clip.none`。

## 3. 纯键盘无障碍模式（Tab 开启、鼠标退出）

- 新增 `AppKeyboardFocusRegion`（位于 `MaterialApp.builder` 所有页面之上）：
  - **默认不显示任何焦点框**；按 Ctrl / Alt / Shift 等修饰键不会开启。
  - **只有按下 Tab（含 Shift+Tab）才进入纯键盘模式**；Tab / Shift+Tab 仍交给 Flutter 默认焦点遍历处理，焦点可在按钮、链接、输入框、侧栏、阿游浮标之间移动，Enter / Space 可激活。
  - 焦点框由 `KeyboardFocusRingPainter` 绘制：围绕当前主焦点控件的圆角 **品牌主色描边 + 柔和外发光**（浅色 / 深色主题和彩色卡片上都清晰，但不再使用刺眼的白 / 黑默认框），并随焦点移动、页面滚动、窗口缩放重绘。
  - **鼠标移动、滚轮或指针按下立即退出**键盘模式并移除焦点框，恢复原来的键鼠模式；再次按 Tab 可重新开启。
  - 焦点节点没有可用矩形、焦点在根作用域或已离屏时自动跳过，不会留下空框。
- **简化阿游浮标**：移除 0.8.7–0.8.9 自带的独立白 / 蓝焦点环及相关指针来源判断；Tab 进入纯键盘模式时由统一品牌焦点框包住阿游，鼠标点按后不会出现任何内部描边或白环。原有方向键微调、Enter 展开、C 聊天、拖动、语义标签全部保留。
- **低调提示**：设置页底部（重置按钮与持久化说明下方）新增小号 11px、低对比度键盘图标 + 一行提示「键盘操作：按 Tab 显示焦点框，移动或点击鼠标即退出」，提供英 / 马双语；不进入主流程、不抢眼。
- **回归测试**：默认无焦点框；Ctrl / Alt 无焦点框；首次 Tab 显示品牌色框且 `focusRect()` 有效；再次 Tab 焦点节点变化、焦点框跟随；鼠标移动移除；指针按下移除后再次 Tab 可恢复；设置页提示存在且字号 ≤ 11.5；阿游不再产生内部焦点环。

## 4. 美学与交互统一

- 推荐卡横向滚动被正确裁切后，右侧留白和卡片圆角不再被截断，两栏布局更干净。
- `AppCard` 的点击态从 6% / 3% 提升为 5% 悬停 / 11% 涟漪 / 6% 高亮，并统一关闭默认焦点色；列表、入口卡和表单卡片的按压反馈更明确但不过度抢眼。
- 首页头像从裸 `GestureDetector` 改为圆形 `Material + InkWell` + `_TapPulse`：悬停 / 按下有品牌色涟漪与 0.97× 回弹，并带「我的」Tooltip。
- 键盘焦点框采用主题主色与柔光双层描边，与卡片、阿游高亮同一套品牌语言；普通键鼠、触屏用户看不到任何多余焦点框。

## 验证与升级

- `flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **487 passed / 1 skipped / 0 failed**；`flutter build web --release` 成功。
- 版本 `0.9.0+36` / `AppMeta.version=0.9.0`（三段版本号）；Windows / Android / Web 产物由发布 CI 构建并校验签名。真实 Windows 窗口拖拽限制、键盘 Tab 手感与视觉观感仍以桌面实际运行验收为准。
- Windows 0.8.3 及更新版本、Android 0.8.1 及更新版本可在「我的 → 检查更新」应用内升级。

## 下载

- Windows 安装版：<https://github.com/Tsi-K/lvyu/releases/latest/download/lvyu-windows-setup.exe>
- Windows 免安装版：<https://github.com/Tsi-K/lvyu/releases/latest/download/lvyu-windows.zip>
- Android 安装包：<https://github.com/Tsi-K/lvyu/releases/latest/download/lvyu-android.apk>
- 网页版：<https://tsi-k.github.io/lvyu/>
