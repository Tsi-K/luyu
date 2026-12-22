# 旅语 Lvyu v0.9.9 — 高亮带路、自定义头像与旧数据迁移

发布日期：2026-12-22 · 版本 `0.9.9+45`（Android versionCode 45）· 内容、音频、图片与学习记录 schema 仍为 1

这一版主要做四件事：把首次使用指引从一张内联说明卡升级为真正圈出界面、带箭头和说明卡的分步导览；让头像除了预设图标还能用自己本机的一张照片；清理上一版为兼容而留下的旧命名和安装器别名；把旧版 Windows 启动器 `luyu.exe` 与新版 `lvyu.exe` 落到两个独立账号里的问题修好，并自动迁回学习记录。

## 1. 兼容清理与身份对齐

- **Windows 安装包只保留版本化主文件**：Release 不再上传 `luyu-windows-setup.exe` 或 `lvyu-windows-setup.exe` 无版本别名。v0.9.9 只上传 `lvyu-windows-setup-0.9.9.exe`（以及独立的 Android APK、Web ZIP、Windows 便携 ZIP）。Inno Setup 直接生成带版本号的安装器；应用内更新只接受与本 Release 版本逐字匹配的安装器 URL、官方 `Tsi-K/lvyu` 仓库、有效 SHA-256 和可信签名规则。
- **旧仓库回退移除**：`UpdateChecker` 只请求 `Tsi-K/lvyu`，不再在失败时回退旧仓库名；Windows 更新桥的可信来源白名单也只匹配新仓库与精确版本化资产。
- **Android `applicationId` 对齐**：从 `my.luyu.luyu` 改为 `my.lvyu.lvyu`，与 namespace、品牌、Kotlin 包和安装器身份一致；versionCode 45、versionName 0.9.9，仍使用同一把发布证书，证书 subject 中的历史名称不影响签名。
- **Android 数据说明（重要）**：Android 的安装包名改变后系统把它视为新应用，旧 `my.luyu.luyu` 的私有沙箱无法由新包直接读取；系统不支持跨 applicationId 自动搬运 SharedPreferences。选择升级到官方新包前，如旧版里有重要学习记录，请先保留旧应用直至确认迁移方案；v0.9.9 不宣称提供 Android 自动迁移。Windows 的旧数据则可以自动迁入（见第 2 节）。
- 同一把 Android 发布证书继续保持；签名校验仍检查安装包包名、versionCode、versionName 和证书摘要，避免把不匹配的包当成更新安装。

## 2. Windows 旧数据与模型自动迁移

**为什么会有两个账号**：Windows 的 `path_provider_windows` 把应用支持目录算作 `%APPDATA%\<CompanyName>\<ProductName>`。v0.9.7 可执行文件的版本资源写的是 `Luyu`，数据落在 `%APPDATA%\Luyu\Luyu\shared_preferences.json`；v0.9.8 把版本资源改为 `Lvyu`，路径变成 `%APPDATA%\Lvyu\Lvyu\...`。同时单实例互斥量也改成了 `Lvyu.Desktop.SingleInstance`，所以两份旧/新启动器可以同时运行，各自读写不同目录，看起来就是两个互不相关的账号。旧目录里的 `flutter.luyu.*` / `flutter.lvyu.*` 键迁移只会在同一个文件内生效，跨目录并没有发生过。

**v0.9.9 的处理**：`main()` 在 `runApp` 前、任何 `SharedPreferences` 首次读取前调用一次 `WindowsLegacyDataMigrator.runForCurrentUser()`：

1. 只读旧根 `%APPDATA%\Luyu\Luyu\shared_preferences.json`，把早期 `flutter.luyu.*` 键转换成 `flutter.lvyu.*`；若同一文件里已经有 canonical `flutter.lvyu.*` 新值，以新值为准，不复制旧键名到新目录。
2. 与当前 `%APPDATA%\Lvyu\Lvyu\shared_preferences.json` 合并：旧目录里真实累积的账号、学习进度、课程、闯关、设置与助手记录优先；旧目录没有的新键（例如新版导览已看状态）保留。当前文件中已有的内容会先原样备份到 `%APPDATA%\Lvyu\Lvyu\shared_preferences.before-v099-migration.json`，避免误丢 v0.9.8 期间产生的记录。
3. 将旧 `ai_models` / `asr_models` 目录移动到新目录（仅在目标为空时移动，不覆盖已下载的新模型；同卷 rename 不复制 1 GB 数据）。
4. 成功后把旧目录整体归档为 `%APPDATA%\Luyu\Luyu.before-lvyu-v099`（若同名归档已存在则加时间戳），并写 `%APPDATA%\Lvyu\Lvyu\.luyu-to-lvyu-migration-v099.done` 一次性标记。若旧进程仍占用文件导致归档失败，学习记录已经在 Lvyu 目录迁移完成，旧目录可手动移除；以后不会重复覆盖新账号。
5. 迁移失败或旧目录不存在时不阻断启动；目标目录和旧目录均保持原样，下次可再试。迁移在正式应用启动路径上运行，失败不会弹英文技术堆栈。

用户只需运行新版 `lvyu.exe` 一次，旧账号会出现在当前 Lvyu 数据中；随后可删除旧 `luyu.exe`，只保留新启动器。档内没有自动卸载任意路径的旧可执行文件，避免误删其他安装；官方后续 Release 也不再分发无版本旧别名。

## 3. 高亮 + 箭头 + 卡片的新手导览

- 原首页内联「四步会客」卡不再在首次进入时展开，避免占用首屏；改为全屏带路导览：半透明遮罩只留出当前真实控件，金色圆角高亮框 + 弯曲箭头 + 位于附近且不挡目标的安全纸面说明卡。高亮矩形从实时布局读取，随宽屏侧栏、手机底部导航、字号和滚动位置变化，不是固定图画。
- 共 11 站，自动切换一级栏目与滚动到目标：① 首页「今日一句」；② 首页三条主线卡；③ 课程的四条路线；④ 按岗位推荐情景课；⑤ 闯关的伴学主卡；⑥ 双线通关图与更多练法；⑦ 进度指标；⑧ 我的身份卡与自定义头像；⑨ 设置入口；⑩ 关于的更新说明与指引入口；⑪ 默认停在左下角小字的阿游。每站有「上一步 / 下一步 / 跳过 / 关闭」、进度条与站数。
- 导览期间阿游先隐藏、不调度主动提醒；最后一站短暂显示并成为高亮对象，结束后恢复原显示与提醒规则，不修改用户的静音或外观设置。
- 首次进入主框架时在档案面板和升级公告都关闭后自动开始一次；已看过不重复。在「我的 → 关于」保留原四步图文回顾（`初到旅语 · 四步会客` 底部弹层），并新增「界面导览」可随时重看聚光灯带路，完成或跳过会记录 `lvyu.guide.coachmark.v1.seen`。该键与旧内联卡的 `lvyu.guide.home.v1.seen` 分开，升级用户也能看到新导览。
- 全流程中／英／马三语、键盘可操作的按钮与语义标签，减少动态效果时不做多余等待。

## 4. 阿游默认位置与头像

- **阿游默认位置**：从右下角移到左下角小字上方。宽屏主框架中左贴安全边，停在侧栏底部提示条与标语上留出约 110 px 的净空，实测浮标底边高于提示条和标语；不再压住侧栏文字，也不进入正文区。窄屏在底部导航上方 12 px 的左侧。只改默认，不覆盖用户手动拖过的持久化位置；方向键/拖动保存的逻辑仍保留。
- **头像右下角为什么是半圆**：`ProfileAvatar` 的编辑徽标（22 px 圆形铅笔）原来用 `right:-2, bottom:-2` 伸出头像圆边界，而外层 `Material(shape: CircleBorder, clipBehavior: Clip.antiAlias)` 把墨迹外的部分裁掉，于是只剩右下角一弯青色半圆，铅笔图标也不完整。现在徽标完整叠在头像圆内（`right:0,bottom:0`）且交互 `Material` 不再裁剪溢出，右下角显示完整的编辑徽标；头像仍保持圆形。
- **自定义头像**：原有 8 个内置预设保留；新增从本机选照片。支持 Windows、Android 与 Web 的系统文件/图片选择器（`file_picker`），接受 JPG/PNG/WebP 等可解码图片，原图上限 12 MB。使用 `image` 包在本地处理：按 EXIF 方向矫正 → 居中裁成正方形 → 缩到 256×256 → 高质量 JPEG，压成 Base64 存入 `lvyu.account.v1`。头像立即出现在首页和「我的」，可跨重启保留，可换图、恢复预设或移除自定义照片；只在当前设备保存，不上传服务器，不新增网络权限或上传接口。错误只显示本地化提示（格式无法读取/图片超过 12 MB），不暴露技术堆栈。
- 「更换头像」与编辑档案共用同一套选图/移除逻辑；自定义头像正常显示在身份卡、选择器和首页右上。头像文件损坏或被截断时回退到默认内置图标，不阻断账号加载。

## 5. 依赖、截图与文档

- 新增运行时依赖 `file_picker 13.6.3` 与 `image 4.13.1`（均运行于本机，只用于用户主动选头像时的文件读取和压缩）。锁文件已更新。
- 产品页 `web/product-home.png`、`product-courses.png`、`product-dialogue.png` 与设计证据截图将统一以 v0.9.9 真实构建重拍，画面包含带箭头导览、自定义头像与阿游新位置；下载页用版本化安装器的链接，不再展示任何无版本别名。
- 更新说明仍采用中文单语 Markdown，放在「我的 → 关于」；本版发布后首次打开会弹一次 v0.9.9 本版亮点（身份对齐、聚光灯导览、自定义头像、阿游新位置），去「关于」可读完整正文。`assets/release_notes/notes.md` 与本文件字节同步；发布正文来自本文件。

## 6. 验证与边界

- 本地验证目标：`flutter analyze --no-pub --no-fatal-infos` 无问题；`flutter test --no-pub` 全量 **610 passed / 1 skipped / 0 failed**（跳过项为需显式开启的在线模型 live 测试）；`flutter build web --release` 通过；`python design/tools/validate_design.py` 通过；CI 负责 Android / Windows 构建与签名、产物校验。
- 本版测试新增/更新覆盖：高亮导览 11 站切换与持久化、关于重看、自定义头像的格式归一化/持久化/移除/半圆修复、阿游桌面和手机默认位置不遮挡且尊重拖动位置、Windows 迁移的混合键/冲突/备份/归档/幂等/失败保护、版本化更新资产及拒绝无版本别名/旧仓库/错版本 URL、Android 新 applicationId 与签名配置。
- **诚实边界**：高亮与阿游位置在真实 Flutter Web 构建和自动化 widget 测试中核对；不宣称本机真机 Android 或 Windows 安装器全流程实测，原生产物由 tag CI 构建校验。Android 更换 applicationId 后的旧沙箱数据不能自动迁入，已在第 1 节明确；Windows 迁移只针对旧 ProductName 路径的已安装数据，Web 仍由同源 localStorage 与旧用户键回退读取。
