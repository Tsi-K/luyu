# 旅语 Lvyu v0.9.12 — 个人快捷工具条、导览第 8 站高光修复与 Android 更新下载

发布日期：2026-12-23 · 版本 `0.9.12+48`（Android versionCode 48）· 内容、音频、图片与学习记录 schema 仍为 1

这一版完成三件具体的事：把「我的」顶栏从单个设置齿轮升级为一排彩色个人快捷工具；修复从页面底部重看新手指引时第 8 站没有高光的定位问题；排查并加固 Android 应用内更新的下载链路，让请求正确经过系统代理与 GitHub 重定向。

## 1. 「我的」顶栏：个人快捷工具条

方案不是把顶栏塞满，而是只放高频、可一眼认出的动作，低频内容留在页内。

### 布局与密度

- **桌面宽屏（≥900）**：外观与主题、语言、学习目标、更新状态四枚快捷图标 + 短竖线分隔 + 设置齿轮。整簇只占顶栏右侧约 245px。
- **Android 常规宽度（360 / 390）**：常驻外观、语言、更新状态 + 齿轮；学习目标留在宽屏。
- **极窄屏（<360）或大字号（textScale > 1）**：降级为「外观 + 更多」+ 齿轮；「更多」底部面板收纳语言、学习目标与更新状态，避免挤压与溢出。

### 视觉

- 每个入口是 **46×46** 热区，内部为 36×36 的圆角「小邮票」；不再是一排灰色线框。
- 南洋汽水主题用 `AppFizzTheme.wash(tone)` 浅彩底、`onWash(tone)` 图标前景与 `pop(tone)` 淡化描边；手帖经典使用克制的暖金、主色、赤陶、成功绿语义色。
- 齿轮用实心 `primary` 底 + `onPrimary` 图标作稳定锚点，保留原 `profile.settingsAction` 键与设置页入口；「更多」用中性底，不参与彩色轮换。
- 每个按钮有 Tooltip、`Semantics(button)` 标签与提示、可见焦点环、按压回弹与悬停高亮；读屏直接读出「外观与主题」「语言」「学习目标」「检查更新／有可用更新 vX／后台下载阶段与百分比」「完整设置」等，不依赖颜色传达状态。

### 每个图标做什么

| 图标 | 行为 |
| --- | --- |
| 外观与主题 | 打开底部面板：浅色／深色／跟随系统三选一即时生效；现有 8 套主题色点预览即时切换；可继续进入「字号与字体」现有面板。 |
| 语言 | 沿用现有三语底部面板，点选后界面与工具条文案立即切换并持久化。 |
| 学习目标（桌面） | 滚动到页内「学习偏好」卡，把它滚入视口并叠加 1800ms 的短高亮描边；不新增重复的面板，不阻挡点击，支持减弱动态效果；卡未构建时先回顶逐屏找回。 |
| 更新状态 | 空闲时点击检查更新；打开「我的」时后台预检一次，有新版本显示小圆点并在提示中写明版本；从更新弹窗得到的检查结果也会回写。后台任务下载／暂停／校验／安装／就绪中时，图标叠加进度环，标签使用现有阶段摘要；点击只恢复并展开更新浮窗，不打断任务。 |
| 设置齿轮 | 打开现有完整设置页，行为不变。 |

相关代码：`lib/features/profile/profile_quick_tools.dart`（新增组件与外观／语言／更多面板）、`lib/features/profile/profile_page.dart`、`lib/core/update_availability.dart`、`lib/features/profile/update_dialog.dart`、`lib/features/profile/update_status_pill.dart` 的 `UpdateOverlayController.restore()` 信号、`lib/app.dart` 的 scope 注入及三语 `profile.quick.*` 共 19 个新键。

顺带修正：大字号 + 英文界面时底部导航标签换行导致的 3px 纵向溢出，现由 `AppBottomNav` 对标签做单行等比缩小；常规字号布局不变。

## 2. 新手指引第 8 站无高光：根因与修复

### 根因

1. `AppShell` 用 `IndexedStack` 常驻五个一级页，`ProfilePage` 的 `ListView` 会保留上次深滚动位置。
2. 用户停在「我的」页面底部并从关于重开指引时，顶部的第 8 站目标 `TourTargets.profileIdentity` 已被懒加载列表回收（unmount），不再在 widget tree 里。
3. 旧 `_ensureTargetMounted` 只尝试 `step.scrollFallback` 与当前 tab 顶部锚点 `tabAnchor` —— 第 8 站二者都指向已卸载的 `profileIdentity`，拿不到 `Scrollable`，循环 32 帧没有滚动，目标始终未构建。
4. `_measureTarget` 读不到真实 `globalRect`，高亮孔矩形与箭头目标都为空，表现为这一站只有磨砂遮罩和说明卡、没有高光。
5. 另有一个隐患：深滚动位置不在底部时，旧逻辑会继续向下扫而永远找不到上方目标；切页有 380ms 的淡入／横移动效，只量一帧会把高亮与箭头画在动效中途的位置。

**这不是第 8 站目标不存在，也不是该页不支持导览；它只在长列表的顶部目标被回收后重开时出现。** 从页面最底部重开是最稳定的复现路径。

### 修复

- 新增 `lib/core/tab_scroll_registry.dart`：五个一级页把自己的纵向 `ScrollController` 登记给导览；`AppScrollView` 支持外部 controller 与 `tourTab`，`CoursesPage` 与 `AcademyPageScaffold` 一并接入。
- `GuidedTourOverlay._ensureTargetMounted` 在锚点全部被回收时从登记表取得当前 tab 的滚动位置；目标未挂载时无论当前位于哪一段偏移，都先回到顶部再逐屏向下扫，直到目标重新构建。
- 新增 `_startTargetTracking`：目标测量后逐帧追踪真实矩形，连续 **8 帧**稳定（或最多 60 帧安全上限）才停止；遮罩 `hole`、箭头目标与高亮区域都以稳定后的同一真实矩形为准，消除切页动效偏移。Web 实测又发现一个更隐蔽的回弹时序：`BouncingScrollPhysics` 在刚对齐后可能回弹到实际滚动边界，懒加载列表的 `maxScrollExtent` 也会随布局更新；早先「两帧稳定即停」会在回弹开始前过早停表，留下偏移的高亮孔。延长到连续 8 帧稳定后，真实 Web 构建中高亮已完整套住今日卡。
- 高亮孔、箭头、步骤号、说明卡避让继续基于实测矩形绘制，不写死坐标。

### 回归测试

`test/features/guided_tour_test.dart` 从 8 个用例扩展到 **14 个**：新增桌面 1280×800、Android 360×640 与 390×844 下从「我的 → 关于」底部重开的 3 个用例；以及 1280×800、360×640、390×844 下五个一级标签全部保留深滚动偏移后从首页重开的 3 个用例。逐站断言 11 站都满足「真实目标矩形 → 遮罩高亮孔 → 箭头目标一致」、箭头起点贴着卡片、卡片不遮挡目标。

## 3. Android 更新下载排查与修复

### 先确认事实

- GitHub Release API 返回最新 `v0.9.11`；Android 资产 `lvyu-android-0.9.11.apk` 存在，大小 **259,866,465 bytes**，`content_type=application/vnd.android.package-archive`，GitHub digest 为 `sha256:965fb4e4f8c12344ea29ef484e3f4dbeed00300e32998f608c26c19803e23467`，下载地址为官方的 `https://github.com/Tsi-K/lvyu/releases/download/v0.9.11/lvyu-android-0.9.11.apk`。
- 下载地址不直接返回文件：`HEAD` / `GET` 首先 **302 Found** 到 `https://release-assets.githubusercontent.com/...` 的短时签名地址。跟随并带 `Range: bytes=0-1023` 实测返回 **206 Partial Content**、`Content-Range: bytes 0-1023/259866465`、正确 APK MIME 与文件名，`Accept-Ranges: bytes`。
- 拆检实发 v0.9.11 APK 内 `lib/arm64-v8a/libapp.so`：没有旧 R2／workers.dev／r2.dev／写死的旧下载链接，只有 GitHub API 与动态资产地址读取代码；Android 权限 `INTERNET`、`REQUEST_INSTALL_PACKAGES`、FileProvider 与安装校验配置齐全。
- 所以 **不是 Release 资产缺失、不是 URL 写错、不是旧域名或旧 `luyu` 拼写残留，也不是 GitHub 拒绝应用下载**。旧代码在本机普通直连下也能实际下载、暂停并按 Range 续传。

### 最符合「浏览器能高速下、应用内失败」的根因

1. **应用内 HTTP 默认直连，不读取 Android 系统 HTTP 代理**。Flutter/Dart 的 `HttpClient` 默认 `DIRECT`；浏览器与系统下载器会读取 Wi-Fi／企业网络配置的系统代理。若设备通过系统代理访问 GitHub，就会出现浏览器正常高带宽下载 Release、旅语应用内却连接失败的不对称。这是排查中能确定的最主要代码层薄弱点。
2. **跨域重定向与续传头依赖底层隐式处理**。旧代码让 `http.Client` 自动跟随 `github.com → release-assets.githubusercontent.com`，无法保证每一跳都重新带上 `Range`、`Accept`、`User-Agent`，也没有显式拒绝被中间网络降级到明文 HTTP。
3. **资产按 API 返回顺序取第一个 `.apk`**。v0.9.11 只有一个 APK，所以不是本次直接失败点；但 Release 中若混入旧版／调试包会下错，一并收紧。

由于没有用户那台设备的网络抓包或应用错误详情，不能把第 1 点绝对断定为该设备的唯一原因；但 1、2 两项正是浏览器／系统下载器与旧应用 HTTP 栈的真实差异，本次都已修复。

### 修复内容

- **显式重定向**：新增 `lib/core/update_download_request.dart`。`sendUpdateDownloadRequest` 逐跳处理 `301/302/303/307/308`，最多 5 跳；每一跳重新发送 `Accept: application/octet-stream`、固定 `User-Agent: Lvyu-Updater/<version>`、`Accept-Encoding: identity`，断点续传时每一跳都保留 `Range: bytes=<offset>-`。只允许 HTTPS（含重定向后的 `Location`），拒绝明文降级、缺少 Location 或过多跳数；错误详情只显示 scheme/host/path，不泄露签名查询串。
- **Android 系统代理**：新增 `lib/core/update_http_client.dart`。Android 上通过既有 `my.lvyu/updater` 的 `getHttpProxy` 原生方法读取 `ConnectivityManager.defaultProxy` 的 `host:port`，只为更新请求设置 `HttpClient.findProxy`；无代理、PAC 脚本、VPN/TUN、非 Android 或测试环境安静回退 DIRECT。Native 实现位于 `MainActivity.kt`，未新增权限，未改 Manifest。
- **统一接入**：`UpdateChecker`（检查）、`AppUpdateController`（前台下载）、`BackgroundUpdateManager`（后台下载）默认都使用同一代理客户端与显式重定向；断点续传经过 302 后仍带 Range。持久化仍保存稳定的 `github.com` 资产 URL，不保存会过期的签名地址。
- **精准选包**：`ReleaseInfo.androidApkAssetNameFor(version)` 优先精确匹配 `lvyu-android-<version>.apk`；拒绝版本不匹配的 `lvyu-android-<other>.apk`／`luyu-android-<other>.apk` 与非 HTTPS 下载地址；保留历史无版本别名测试夹具兼容。
- **校验强度不降低**：SHA-256 与 GitHub digest、Content-Length／Content-Range、空包、包名 `my.lvyu.lvyu`、versionName 与签名证书检查全部保留；暂停／续传／错误分类／安装桥不变。

### 验证与边界

- 新增 `test/core/update_download_request_test.dart`，扩展 `update_checker_test.dart`、`app_update_controller_test.dart`、`background_update_manager_test.dart`、`android_update_config_test.dart`。`flutter test --no-pub test/core`：**116 passed**；更新器定向回归与浮窗测试通过。
- 通过真实网络探针验证：官方 API → 302 → release-assets，`Range: bytes=1000000-` 收到 `206` 和正确 `Content-Range`；真实后台管理器探针在 554,983 字节暂停后发送 Range，经 302 后第二跳返回 206 并继续增长到 2,221,656 字节。本机到 GitHub 约 120–220 KB/s，未在本机跑完整个 260 MB；完整包下载、校验、安装由单元／组件测试与 CI 构建覆盖。
- **仍需真机确认的边界**：本机没有 Android SDK/JDK，`MainActivity.getHttpProxy` 由 CI 的 APK 构建验证 Kotlin 编译；实体 Android 上的系统代理、下载完成、SHA、授权与安装回调仍需真机走一遍。系统代理仅支持 `host:port`，**PAC 自动脚本与需要认证的代理**不会自动处理；若设备是 DNS 污染、分应用 VPN 白名单把旅语排除、或只有浏览器内置 DoH/VPN 能访问 `release-assets.githubusercontent.com`，应用内仍可能直连失败，此时可继续使用「打开 Releases」通过浏览器高速下载 APK 安装；要定位这一类设备需要提供具体错误详情与网络环境。

## 4. 版本、验证与附件

- 版本 `0.9.12+48`，Android `versionCode 48`；`applicationId = my.lvyu.lvyu`、课程/音频/图片/学习记录 schema 不变；旧版用户首开公告更新为四项（快捷工具条、第 8 站高光修复、Android 下载代理/重定向、精准选包与顶栏状态），公告已读记为 `0.9.12`，全新安装不弹。
- 本地验证：`flutter analyze --no-pub --no-fatal-infos` **无问题**；`flutter test --no-pub` **672 passed / 1 skipped / 0 failed**（跳过项仍需显式开启的在线模型 live 测试；较 v0.9.11 新增 32 个用例，其中导览 6、快捷工具条 14、更新下载相关 12）；`flutter build web --release --no-pub`、基础设计校验、456 项 fizz 对比度检查通过；新增 `profile_quick_tools_test.dart` 14 个组件用例与 `update_download_request_test.dart`。
- 发布附件仍是四个版本化主文件：`lvyu-android-0.9.12.apk`、`lvyu-web-0.9.12.zip`、`lvyu-windows-0.9.12.zip`、`lvyu-windows-setup-0.9.12.exe`。
- 当前真实 Web 构建截图在 `docs/screenshots/v0912-*.png` 与 `docs/screenshots/README.md`；历史 v0.9.11 截图已替换，仓库只保留当前事实源。
