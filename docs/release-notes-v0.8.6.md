# 旅语 Luyu v0.8.6

> 后续修复：v0.8.7 修掉了本版新增焦点环在 Android / Windows 点按后留下的蓝框，弱化收起按钮，并让宽屏侧栏在所有二级页面继续常驻、为二级页返回按钮保留阿游安全区。

这一版恢复统一的三段版本号，并修两处桌面体验：左侧栏不再拖着一根长滚动条，还能收起/展开；阿游悬浮头像在深浅背景里更醒目，尺寸、透明度、配色和高亮都能在设置里调整。

## 1. 版本号统一三段，不再用四段热修号

- `pubspec.yaml` 为 **`0.8.6+32`**，`AppMeta.version` 为 **`0.8.6`**，Release 标签为 **`v0.8.6`**；Android APK 的 `versionCode=32`、`versionName=0.8.6` 全部由这一个三段版本生成。
- 移除 0.8.5.2 临时加入的 `android/gradle.properties` 的 `luyu.versionName` 与 Gradle 覆盖，`android/app/build.gradle.kts` 恢复为 `versionName = flutter.versionName`。今后不再支持四段热修版本；需要热修时按三段版本递增并使用新标签。
- 已装 0.8.4（code 28）、0.8.5.1（code 30）或 0.8.5.2（code 31）的用户都可在应用内升级到 v0.8.6：标签版本与 APK `versionName` 都为 `0.8.6`，`versionCode` 严格更大，签名证书不变，无需卸载。
- 新增的版本测试锁定 `AppMeta.version` 必须等于 pubspec 的三段版本、Gradle 只从 Flutter 取 `versionName`，且工程不再配置 `luyu.versionName`。

## 2. 桌面侧栏：去掉常驻长滚动条，增加展开 / 收起按钮

- 根因：侧栏为 `SingleChildScrollView` 的最小内容高度只扣了 40px，但上下内边距实际是 24 + 20 = 44px，内容始终比视口多 4px；再加上桌面默认会给可滚动区域绘制滚动条，于是看起来有一根贯穿侧栏的长滑条。
- 现在最小内容高度按实际内边距精确计算，常规窗口下内容恰好铺满、不产生滚动；同时用 `ScrollConfiguration(scrollbars: false, overscroll: false)` 关闭侧栏自动滚动条，只有极矮窗口才可滚动且不画长滑条。
- 侧栏右上角新增 **收起侧栏 / 展开侧栏** 按钮（`sideRail.toggle`，三语 Tooltip 与读屏标签）：展开宽度仍是 232px；收起后为 76px 的图标栏，只保留品牌、导航图标、当前项高亮和提示入口，正文获得更多宽度；再点一次恢复文字标签与原宽度。提示入口与每个导航项都有 Tooltip / 无障碍名称，折叠期间仍可切换页面。
- 状态保存在主框架当前会话中：切换标签、进入子页面再返回仍保持收起/展开选择。

## 3. 阿游浮窗更醒目，并可调外观

- **默认高光**：悬浮头像增加外圈高亮光环、加粗强调色圆环、两层柔和光晕和实色名称徽标，默认「暖阳金」在深色和浅色主题下都能与背景区分；提示气泡也使用同一强调色描边、标题图标、高亮阴影，透明度与配色同步。关闭高亮后仍保留强调色描边和实色名称徽标。
- **设置入口**：新增「设置 → 阿游的浮窗外观」，与悬浮层共用同一个 `AyouFloatBadge` 做实时预览：
  - 浮窗大小滑块：85%–125%，步进 5%，默认 100%；影响悬浮头像、徽标和气泡定位边界；
  - 不透明度滑块：55%–100%，步进 5%，默认 100%；只作用于悬浮头像和提示气泡，**对话面板保持正常大小和不透明**，不影响读取；
  - 强调色：暖阳金 / 松石绿 / 珊瑚橙 / 紫藤 / 天空蓝 5 种，选中态与每个色块都有名称 Tooltip / 读屏标签；
  - 高亮光环开关：默认开启；
  - 恢复默认：一键回到 100% / 100% / 暖阳金 / 高亮开启。
- **持久化**：外观写入原助手存档 `luyu.assistant.v1` 的 `floatScale / floatOpacity / floatPalette / floatHighlight`，重启后恢复；损坏、类型错误或旧版缺失字段回退默认，不阻断启动。设置页改动会即时作用于全局浮层（贴在设置页下方的悬浮头像也会同步变化）。
- 原有拖动、键盘微调、点按展开、读屏语义与弹窗避让保持；尺寸变化后重新夹取到屏幕安全边界，缩放后的悬浮层仍可拖动点击。

## 验证与升级

- `flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **472 passed / 1 skipped / 0 failed**；本地 `flutter build web --release` 成功。
- 新增回归覆盖：桌面侧栏无 `Scrollbar`、收起后宽度 76 且名称隐藏、正文宽度增加、Tooltip 与再次展开；阿游外观默认值 / 范围校验 / 存档恢复 / 损坏回退、面板滑块 / 色块 / 开关 / 恢复默认与实时预览、三语窄屏不溢出、全局浮标与气泡按设置更新；三段版本来源与 Android 构建不再使用四段覆盖。
- Windows 安装版 / 免安装版、Android APK 与 Web 包由发布 CI 构建并校验签名；本机没有 Android SDK 与 Visual Studio C++ 工具链，侧栏与阿游高亮的实际桌面渲染、Android 真机升级安装仍需以 CI 产物和设备验收为准。默认跳过的 1 条是需 `LUYU_AI_LIVE=1` 的 live 用例，此前已开启验证并通过。
- Windows 0.8.3 及更新版本、Android 0.8.1 及更新版本可在「我的 → 检查更新」应用内升级；更早的 Windows 版本需手动安装一次新版。

## 下载

- Windows 安装版：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows-setup.exe>
- Windows 免安装版：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows.zip>
- Android 安装包：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-android.apk>
- 网页版：<https://tsi-k.github.io/luyu/>
