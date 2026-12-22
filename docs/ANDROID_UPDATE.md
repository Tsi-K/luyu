# Android 应用内更新（0.8.1+25）

0.8.0 及更早的「检查更新」只把 APK 链接交给浏览器；0.8.1 起 Android 安装包可在
应用内完成「检测 → 下载 → 校验 → 调起系统安装」。其它平台沿用打开下载链接；
Windows 安装版自 0.8.3 起有独立的 Inno Setup 应用内更新流程，见
[Windows 应用内更新](WINDOWS_UPDATE.md)，不复用本文的 APK 桥与权限分支。

## 流程

1. `lib/core/update_checker.dart` 读取 GitHub Releases `latest`，按语义版本比较
   `AppMeta.version`；解析资产的 `digest`（`sha256:...`）供完整性校验。
2. `lib/core/app_update_controller.dart` 用 HTTP 流式把 `downloadFor(android)` 的 APK
   写入 `getTemporaryDirectory()/updates/lvyu-<version>.apk.<attempt>.part`，逐块更新进度，
   支持取消；按 `Content-Length` 与 GitHub 资产 SHA-256 校验后原子改名为 `.apk`。
   每次尝试使用独立的 `.part` 文件名，旧任务取消后的迟到清理只删除自己的临时文件，
   不会误删立刻重试的新任务正在写入的 `.part`；状态/安装回调带生命周期校验，
   `dispose` 后的迟到回调也不会改写新任务状态。下载失败、长度/摘要不符、取消都会清理
   本次尝试的 `.part`；每次新下载先清理旧缓存 APK 与残留 `.part`。
3. `lib/features/profile/update_dialog.dart` 显示当前/最新版本、更新说明、下载进度条、
   百分比与 MB、取消下载、校验/调起安装状态。下载完成后自动调起安装；无权限时显示
   「继续安装」并在应用回到前台时（`WidgetsBindingObserver.resumed`）自动重试。
4. 原生桥 `my.lvyu/updater`（`MainActivity.kt`）：
   - `canRequestPackageInstalls`：Android 8+ 查询未知来源安装权限；
   - `openInstallPermissionSettings`：打开「安装未知应用 → 旅语」，失败回退应用详情；
   - `verifyAndInstall`：仅接受 `cacheDir/updates/` 下的 canonical 文件 →
     `PackageManager.getPackageArchiveInfo` 解析 APK → 校验 packageName 为运行时稳定安装标识
     `my.luyu.luyu`（不是新 namespace）、`longVersionCode`（API<28 为 `versionCode`）严格大于已安装版本、
     `versionName` 等于 Release 版本、APK 签名证书集合与当前应用
     `signingInfo.apkContentsSigners`（API<28 为 `signatures`）的 SHA-256 完全一致 →
     再用 `FileProvider.getUriForFile` + `ACTION_VIEW` + `application/vnd.android.package-archive`
     + `FLAG_GRANT_READ_URI_PERMISSION` 调起系统安装器。
   - 签名不一致返回 `signature_mismatch`，不会启动安装器；界面会提示 0.1.0–0.1.2
     旧签名用户先备份、卸载旧版再重装 0.8.1+。

## Manifest / FileProvider / 权限

- `android.permission.INTERNET`：语音模型与 APK 下载（与 ASR 修复共用；release 包也生效）。
- `android.permission.REQUEST_INSTALL_PACKAGES`：Android 8+ 申请安装未知应用。
- `android.permission.RECORD_AUDIO`：既有跟读录音。
- `androidx.core.content.FileProvider`：`authorities="${applicationId}.fileprovider"`（因 `applicationId` 保持稳定旧值，运行时 authority 仍为 `my.luyu.luyu.fileprovider`，与 Kotlin 的 `$packageName.fileprovider` 一致）、
  `exported=false`、`grantUriPermissions=true`，路径表 `res/xml/file_paths.xml` 只有
  `<cache-path name="updates" path="updates/"/>`，不暴露其它目录。
- `<queries>` 声明 `VIEW` + `application/vnd.android.package-archive`，供 Android 11+
  `resolveActivity` 检查系统安装器。
- `build.gradle.kts` 显式依赖 `androidx.core:core:1.13.1` 提供 FileProvider。

## 可持续更新与签名

- **v0.9.8 安装身份与源码身份分离（兼容性必要条件）**：用户可见品牌、Dart 包、资源与源码目录全部迁到 Lvyu；Android 侧 `namespace = "my.lvyu.lvyu"`，Kotlin/Activity 类为 `my.lvyu.lvyu.MainActivity`，MethodChannel 为 `my.lvyu/updater`。但 `applicationId` 是不可变的安装身份，必须保留原值 `my.luyu.luyu`，才能让已安装 v0.9.7 及更早版本的用户直接覆盖升级，沿用本机数据，并在升级后首次打开看到已保存旧键迁移与本版更新公告。Manifest 中 Activity 必须写全限定名 `android:name="my.lvyu.lvyu.MainActivity"`；若写相对名 `.MainActivity`，Android 会按旧 `applicationId` 拼成 `my.luyu.luyu.MainActivity`，导致启动崩溃/找不到类。`android_update_config_test.dart` 同时锁定稳定 `applicationId`、新 `namespace`、全限定 Activity 名、新 Kotlin 包路径与五档品牌启动图标，任何一项都不要随品牌文案“顺手”改掉。
- 继续使用仓库内固定 `android/app/lvyu-release.p12`（PKCS12，alias `lvyu`），与 v0.1.3+
  已发布 APK 的 Lvyu App 证书一致（SHA-256
  `8B:E4:FF:52:E3:77:A5:C6:5C:49:0B:72:9B:0E:87:64:8B:3D:9B:28:47:06:C0:3D:34:00:B9:CC:96:B1:BA:7F`）。
  不能换 key，否则所有存量用户无法覆盖安装。
- `applicationId` 保持 `my.luyu.luyu`；`versionCode` 与 `versionName` 都来自 `pubspec.yaml` 的三段版本（0.8.6 为 `0.8.6+32` → code 32 / name `0.8.6`），`android/app/build.gradle.kts` 直接使用 `flutter.versionName`，`AppMeta.version` 与 Release 标签必须同为一个三段版本。每次发版必须递增构建号，tag 的版本名需与 APK `versionName` 逐字一致。
- **版本号统一为三段，不再使用四段热修号**：0.8.5.1 曾使用四段 `0.8.5.1`，而 Flutter 从 pubspec 生成的 APK `versionName` 只有 `0.8.5`，原生安装器因此返回 `version_name_mismatch`（Dart 映射为“安装包与当前应用不匹配，已停止安装”）；0.8.5.2 曾临时用 `lvyu.versionName` 覆盖，0.8.6 已移除该属性与相关 Gradle 覆盖，恢复为 `versionName = flutter.versionName`。今后若需热修，按三段版本递增并使用新标签（如 `0.8.7`），不要引入四段号。
- v0.1.0–0.1.2 曾用各不相同的 debug 证书签名，无法覆盖升级到后续版本，也不在本应用内
  更新的可覆盖范围内（需卸载重装，会清本机数据）。v0.1.3–v0.1.8 虽 versionCode 同为 5，
  但签名与当前一致，code 25 严格更大，可直接覆盖升级到 0.8.1。
- 后续应把 key/口令迁到 CI Secrets（保持同一把 key），不要在当前版本更换证书；若将来
  需要 key rotation，保留 v2→v3 lineage 并先在真机验证。
- CI 在 `flutter build apk --release` 后运行 `tools/verify_android_signing.sh` 校验 APK
  的 v2 签名证书指纹，防止误签 debug 证书。

## 验证边界

- 已自动化：`test/core/android_update_config_test.dart` 锁定「稳定 `applicationId = my.luyu.luyu` + 新 `namespace = my.lvyu.lvyu` + 全限定 Activity `my.lvyu.lvyu.MainActivity`」；`test/core/app_update_controller_test.dart`（进度、SHA-256、长度、HTTP/网络
  失败、取消清理、取消后立刻重试与旧控制器 dispose 后迟到清理隔离、权限恢复、原生错误映射）、`test/features/update_dialog_test.dart`
  （弹窗内进度与安装流程、授权后继续）、`test/core/android_update_config_test.dart`
  （Manifest/FileProvider/Gradle/Kotlin 契约静态检查）。
- 本机未安装 JDK / Android SDK，没有编译 APK，也没有 Android 真机冒烟；因此
  Kotlin 编译、Android 8/12+ 授权返回、厂商 ROM FileProvider 可读性、大文件下载与
  实际覆盖安装需在 CI 产出的 0.8.1+25 APK 上验收；CI 会编译、打包并校验签名，
  但自动化构建不能替代真机覆盖安装。
