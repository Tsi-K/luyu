# 旅语 Lvyu v0.9.8 — 南洋手帖、四步会客与后台更新

发布日期：2026-12-22 · 版本 `0.9.8+44`（Android versionCode 44）· 内容、音频、图片与学习记录 schema 仍为 1

这一版把应用名统一为 **Lvyu**，把首页变成一眼能认出的马来西亚文旅中文手帖：暖砂纸底、娘惹花砖、深玉与宋吉金，左栏问候，右栏课程路线。首次进入首页会有四步会客指引；升级后第一次打开会先看到本版更新说明，完整的说明常驻「我的 → 关于」。应用内更新新增进程内后台下载：关闭弹窗仍继续，支持暂停、续传、重启恢复。

## 1. 从 Luyu 到 Lvyu：全仓库改名

- **用户可见和源码命名**：Dart 包名与全部 import 改为 `lvyu`；应用根类为 `LvyuApp`；Web 音频桥改为 `web/lvyu_audio.js` / `window.lvyuAudio`；Android 编译期 namespace 为 `my.lvyu.lvyu`，源码包目录与 Activity 为 `my.lvyu.lvyu.MainActivity`，更新桥 MethodChannel 为 `my.lvyu/updater`；Windows 可执行文件、安装器脚本、安装目录与单实例互斥量改为 `lvyu.exe` / `lvyu_setup.iss` / `Lvyu`；iOS 显示名、Web manifest、HTML 标题与 Open Graph / 下载页三语、README、版本说明、CI 产物与源码内引用同步更名。GitHub 仓库已更名为 `Tsi-K/lvyu`，旧 GitHub 仓库与 Release 链接会重定向；GitHub Pages 随仓库更名换到 `https://tsi-k.github.io/lvyu/`，旧 Pages 路径不再提供服务。
- **品牌素材**：新应用印章与浪纹标志替换旧字标，用于首页、关于、Web favicon / PWA icons、Windows `.ico` 与 Android 启动器图标；Android 不再是旧占位矢量。
- **本机数据完整保留**：现行持久化键统一为 `lvyu.*`。`PrefsJsonStore`、`PrefsAccountStore`、`PrefsOnboardingStore` 在首次读取新键缺失时复制旧 `luyu.*` 值并继续使用；新键已存在时不被旧值覆盖，写入或清空时清理旧键。
- **必要的兼容例外（不是漏改）**：① Android `applicationId` 仍是 `my.luyu.luyu`——这是系统识别安装身份的依据，保留它才能让 v0.9.7 及更早用户同签名覆盖升级并保留数据；Manifest 的 Activity 已写全限定新类名，运行时 FileProvider authority 继续随 `applicationId` 一致。② 发布同时提供新固定名 `lvyu-windows-setup.exe`、带版本号的 `lvyu-windows-setup-0.9.8.exe` 与历史兼容别名 `luyu-windows-setup.exe`，供旧客户端识别；签名证书指纹保持 `8BE4FF52…F001BA7F` 不变。③ `UpdateChecker` 先查新仓库，失败再回退旧仓库。旧 Windows 客户端因自身可信来源校验只接受旧仓库路径，仓库改名后可能改走浏览器下载；先升级到 v0.9.8 后即可使用新来源与新别名。Android 沿用同包名、同签名、更高 versionCode / 匹配的 versionName，可直接覆盖安装。

## 2. 首页首次使用指引：「初到旅语 · 四步会客」

- 首页顶部在后端加载、问候之后内联展示四步导览，不遮罩、不挡住今日一句。四步分别说明：**今日开口一句**（听示范、跟读、用回岗位）；**课程**（常用表达 → 导览讲解 → 情景对话 → 口语训练）；**闯关与进度**（每日任务、岗位与城市两条通关线、练习记录与成长）；**阿游与「我的」**（提问和提示、头像入口、岗位与每日目标、检查更新）。
- 每步有独立的原创插画、标题、正文、要点签与「第 n / 4 步」；可以点步骤点、上一步 / 下一步、右上角关闭或「跳过指引」。看完最后一步只收起卡片，不强行切换页面。
- 关闭状态写入 `lvyu.guide.home.v1.seen`，之后不再打扰；「我的 → 关于 → 初用指引」可重新打开只读回顾弹层。全流程支持中 / 英 / 马三语、减少动态效果与读屏语义。

## 3. 更新说明搬到「关于」并在更新后首开显示

- **入口在「我的 → 关于」**：关于卡片换新文旅封面（马六甲风格街屋与五脚基）、娘惹花砖色带、口号「开口，就是风景。」、缘起短文，以及 **更新说明** 高亮卡（`v0.9.8 · 改名、初用指引、南洋手帖与后台更新`）；点击用内置严格 UTF-8 的完整 Markdown 说明，离线可读、内部可滚动。上一版放在「账号与更新」里的更新内容条目已移除，不再重复。
- **升级后首开弹窗**：本机已有上一版（旧 `luyu.*` 存档，或已记录的版本号早于本版）时，首帧后弹一次 `UpgradeAnnouncementDialog`，列出本版四项重点：更名旅语 Lvyu、四步会客、南洋手帖般的首页、更新后台下载。可关闭、点「开始体验」或直接打开完整更新说明；展示结束才写入 `lvyu.upgrade.lastAnnouncedVersion.v1`，同一版本再次打开不再重复。全新安装不会立即被公告打断，但会静默记下当前版本，下一版仍能按版本变化提醒。
- **内容源**：`assets/release_notes/notes.md` 与 `docs/release-notes-v0.9.8.md` 逐字节同步（`python tools/sync_release_notes.py` 默认读取 `pubspec.yaml` 当前版本），不联网、不改写、不含替换字符。更新检查弹窗仍可打开同一份完整说明，旧三语正文的兼容解析保留。

## 4. 南洋手帖视觉：让「马来西亚文旅中文」一眼可认

- **默认主题**：沿用 `santai` 预设 id（旧偏好不丢失），名称改为「南洋手帖 / Jalan-Jalan」。默认亮色为暖砂纸面 `#F7F1E6`、深玉主色 `#0C6B64`、赤陶 `#B8553A`、宋吉金 `#C08A3E`；暗色为夜玉 `#0C1514` / `#5AC9B9`。新增娘惹玫红、姜黄与咖啡棕装饰色，仅用于插画、纹样与局部点缀，不承载正文语义；正文与背景对比度通过测试。
- **首页**：宽屏今日一句卡叠加淡化实拍与深玉渐变，右侧用暖白明信片相框嵌入已列版权的吉隆坡国油双峰塔照片（CC BY 2.0，James Kerwin；出处见 `docs/IMAGE_CREDITS_V093.md`），窄屏保留宋吉菱纹与「吉隆坡 · 双子塔」地点行；品牌副标题明确为「马来西亚文旅中文」。
- **插画与纹样**：新增四张会客插画、关于街屋封面与更新公告明信片头图，均为本项目原创新绘，源文件留在 `design/`；应用内纹样由代码绘制。本次不新增第三方运行时图库、字体或网络依赖，素材随包离线可用。
- **全平台图标与色板**：Windows `.ico`、Web favicon 与 PWA 图标、Android 五种密度启动器图标及应用内 `BrandMark` 统一为新方印；全局纸面、表面、墨色与强调色更新，原有字体偏好、主题模式与配色预设继续可用。

## 5. 应用内更新：进程内后台下载与可靠续传

- **应用根共享任务**：`BackgroundUpdateManager` 通过 `UpdateScope` 注入整棵树、由 `LvyuApp` 持有。检查更新弹窗使用它，关闭弹窗或切页后任务继续；全局更新胶囊在底部导航上方（窄屏为右下阿游留位，宽屏底部居中），显示百分比、阶段并可快捷暂停 / 继续 / 重试 / 安装 / 知道了。点击胶囊经根 Navigator 的 Overlay 打开 `BackgroundUpdateDialog`，可查看进度、失败原因、取消或继续。
- **持久化与重启**：任务状态写入 `lvyu.update.task.v1`。下载写入缓存 `updates/` 的 `.part`，暂停、网络失败与重新打开应用后按已有字节带 `Range` 续传；服务器返回 206 时校验 `Content-Range` 起点并追加，忽略 Range 返回 200 时从头覆写；完成校验 Content-Length / SHA-256 后改名进入待安装。系统杀进程或挂起后恢复为已暂停，由用户继续；不谎称仍在后台下载。若恢复出的目标版本已完成升级（不再新于当前版本），自动清掉旧任务与残留文件，避免新版本反复提示「待安装」。
- **安全与边界**：下载结束不自动静默安装；用户点安装后仍由 Android 原生桥校验安装身份、包名、versionCode、versionName 与证书签名，或由 Windows 桥核对官方 HTTPS Release 来源、SHA-256、路径与 Authenticode 后启动安装器。恢复的 Windows 任务在续传 / 重试前重新检查来源与摘要，缺失摘要无法绕过。**这里的后台是应用进程内任务，不是 Android 前台服务或系统级下载管理器**；系统冻结或终止进程后需要用户回到应用继续，离线不能下载。Web 与未支持平台仍走浏览器下载。

## 6. 验证与发布

- `pubspec.yaml` 为 `0.9.8+44`，`AppMeta.version = 0.9.8`，Android versionCode 44；版本名校验、同签名证书与旧存档迁移均有自动化测试。`flutter analyze --no-pub --no-fatal-infos` 无问题；全量 `flutter test --no-pub`：**596 passed / 1 skipped / 0 failed**（跳过项为需显式开启的在线模型 live 测试）；`flutter build web --release` 通过；`python design/tools/validate_design.py` 通过；release keystore 实际解密核对旧 / 新证书 SHA-256 一致。
- 新增 / 更新测试：`rename_migration_test.dart`（旧键复制、新键优先、清旧键）、`background_update_manager_test.dart`（进度、暂停、Range 续传、重启恢复、旧版本任务清理、Windows 缺摘要不下载、摘要失败清理、手动安装）、`update_dialog_test.dart`（下载中主动关闭更新弹窗后任务继续保持运行）、`v098_home_and_upgrade_test.dart`（四步指引、升级公告按版本一次、全新安装记录版本、关于入口与本版完整说明）、`travel_theme_test.dart`（明暗对比度、素材与全部文案三语非空）、`android_update_config_test.dart`（稳定 applicationId、新 namespace、全限定 Activity 与品牌启动图标）、`whats_new_dialog_test.dart`（内置 v0.9.8 完整说明可读、无乱码、滚动与重试）、`release_site_content_test.dart`（新仓库名、三份安装器资产与内置说明逐字节一致）。
- 原生 Windows / Android 安装包由标签 CI 构建并校验；本机未做真机系统安装器交互或 Android 前台服务；跨设备覆盖安装、首开感知、后台续传与安装授权需以实际产物和真机验收为准。
- Release 正文仍只维护中文单语 `docs/release-notes-v0.9.8.md`，README 与下载页保留三语。仓库、下载页与发布资产统一使用 Lvyu / lvyu 新名称。
