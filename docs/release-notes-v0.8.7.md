# 旅语 Luyu v0.8.7

> 后续调整：v0.8.8 起首页头像不再推入独立「我的」，而是直接切换主框架「我的」标签（侧栏 / 底栏选中态随之切换，不需要返回键）；独立 `ProfilePage(embedded: false)` 的返回修复仍保留。

这一版集中修复 Android / Windows 上的阿游焦点蓝框，弱化侧栏收起按钮，让桌面侧栏在二级页面中继续常驻，并排查了设置页返回按钮偶尔“消失”的来源。

## 1. Android / Windows：阿游不再出现异常蓝框

- **根因**：0.8.6 给阿游浮标加了一圈 `p.primary` 蓝色键盘焦点描边。浮标点按时会 `requestFocus()`，方便随后用方向键移动；Android 触屏和 Windows 鼠标点按都会让浮标保持焦点，而 Windows 桌面默认又是传统高亮模式，于是点一下阿游就留下一圈蓝框。这个描边不是高亮光环，也不是主题配色。
- **修复**：记录焦点是否由指针（手指 / 鼠标）请求，只有真正通过键盘导航获得焦点、且处于传统键盘高亮模式时才显示焦点环。触屏或鼠标点按 / 拖动后不显示；键盘方向键等操作后显示中性 `ink` 色细环（不再用蓝色 `primary`），再次用鼠标或手指按下立即隐藏。图标仍可在点按后用方向键微调，读屏 `Semantics.focused` 状态保持正确。
- 回归测试覆盖：Android / 触屏模式点击后无焦点环；Windows 传统高亮模式下鼠标点按后仍无焦点环；按下方向键后显示中性焦点环；再次点按后静默隐藏。

## 2. 侧栏收起按钮更安静

- 展开时右上角原先是一个 44×44、填充浅色的方形按钮，存在感太强。现改为 **32×32 无底色的小号弱化箭头**（`chevron_left / chevron_right`，默认 `inkMuted` 色，仅悬停时出现很轻的提示底），Tooltip 与读屏标签保留；收起后同样是无框小图标。
- 常规高度仍不画侧栏滚动条；收起宽度 76px、展开 232px。

## 3. Windows 等宽屏：进入二级页面后侧栏继续常驻

- **结构调整**：新增 `AppDesktopFrame`（位于 `MaterialApp.builder` 中、根 `Navigator` 外侧）与共享的 `ShellNavigationController`。宽屏（≥900px）下侧栏由外壳框架常驻绘制，`AppShell` 只负责一级页面与窄屏底部导航；设置、课程、题目、详情等所有 push 出来的二级页面右侧继续带同一个侧栏。
- **行为**：
  - 在设置 / 子页面里仍可直接点「首页 / 通关 / 进度 / 我的」：先切换到对应主标签，再回到根主框架，不在旧标签上继续叠页；
  - 二级页里折叠侧栏仍停留在当前页面，只改变正文宽度；折叠状态跨二级页、跨标签保持；
  - 引导页 / 加载页尚未挂载主框架时不显示侧栏；低于 900px 的手机式布局保持底部导航；
  - 桌面外壳拥有稳定 `GlobalKey`，切换字号、主题或语言触发整树重建时，当前标签、页面状态与折叠状态不丢失。
- 原有阿游全局浮层、读屏语义、桌面布局居中与内容最大宽度继续工作。

## 4. 首页头像进入「我的」后无法返回（“设置页偶尔没有返回”的真正原因）

- **根因**：`ProfilePage` 的 `embedded` 参数默认是 `true`，用于主框架一级标签隐藏顶栏返回键；但首页右上角头像调用 `Routes.openProfile()` 时使用了默认构造 `const ProfilePage()`，把独立推入的「我的」也当成内嵌标签，顶栏因此没有返回按钮。用户从头像进入这个“主页”，再进设置：设置页本身有返回键，但返回后落在一个没有返回键的「我的」，看起来就是“设置页偶尔没有返回按钮”。设置页 `AppTopBar(back: true)` 与 `maybePop` 本身一直是无条件渲染的。
- **修复**：`ProfilePage` 默认改为 `embedded = false`（独立页面默认带返回），主框架 `AppShell` 显式使用 `ProfilePage(embedded: true)`，`Routes.openProfile` 显式构造 `const ProfilePage(embedded: false)`；首页头像加上 `home.avatar` 定位 key。这样首页头像 → 独立「我的」→ 设置 → 返回「我的」→ 返回首页每一级都有返回键。
- **防御性加固**：阿游全局浮标可拖到任意位置且会持久化，虽然它不是本次返回键缺失的根因，但可能遮住顶栏。现非主框架路由为顶栏预留 96 逻辑像素，浮标最多停在顶栏下方；回归测试仍覆盖把它拖到左上后不压顶栏、返回键可见可点。

## 验证与升级

- `flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **476 passed / 1 skipped / 0 failed**；本地 `flutter build web --release` 成功。
- 新增 / 更新回归：触屏与 Windows 鼠标焦点环隐藏及键盘焦点环、焦点环中性色、侧栏按钮尺寸 ≤34、二级页常驻且可收起 / 展开、语言与特大字号下返回键一致存在、宽屏与手机首页头像进入独立「我的」后返回键存在且能返回首页、从该「我的」进设置再逐层返回、阿游顶部安全区、侧栏导航回到主框架对应标签；既有 9 页响应式布局同步改为“二级页也扣侧栏宽度”。
- 版本为 `0.8.7+33` / `AppMeta.version=0.8.7`，继续使用三段版本号；Windows / Android / Web 产物由发布 CI 构建并校验。本机没有 Android SDK 与 Visual Studio C++ 工具链，真机视觉与真实系统安装仍以实际设备验收为准。
- Windows 0.8.3 及更新版本、Android 0.8.1 及更新版本可在「我的 → 检查更新」应用内升级。

## 下载

- Windows 安装版：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows-setup.exe>
- Windows 免安装版：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows.zip>
- Android 安装包：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-android.apk>
- 网页版：<https://tsi-k.github.io/luyu/>
