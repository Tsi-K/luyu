# Android 应用内更新（0.8.1+25；v0.9.9 身份对齐见下）

> **v0.9.9 当前规则（优先）**：`applicationId = "my.lvyu.lvyu"` 已与 `namespace`、Kotlin 包、全限定 `my.lvyu.lvyu.MainActivity`、MethodChannel `my.lvyu/updater` 和 FileProvider authority `${applicationId}.fileprovider`（运行时为 `my.lvyu.lvyu.fileprovider`）统一。这改变系统安装身份：旧的 `my.luyu.luyu` 应用与 v0.9.9 新包可以并存，但旧应用的私有 SharedPreferences/文件沙箱**不能由新包自动读取**，新安装不会自动搬迁学习记录。旧应用里若有需要保留的数据，请先不要卸载旧应用并关注后续人工迁移说明；v0.9.9 不宣称提供 Android 自动迁入。Windows 旧目录自动迁移是独立机制，见 [Windows 更新说明](WINDOWS_UPDATE.md)。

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
     `my.lvyu.lvyu`（与 applicationId / namespace 一致）、`longVersionCode`（API<28 为 `versionCode`）严格大于已安装版本、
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
- `androidx.core.content.FileProvider`：`authorities="${applicationId}.fileprovider"`（v0.9.9 起运行时 authority 为 `my.lvyu.lvyu.fileprovider`，与 Kotlin 的 `$packageName.fileprovider` 一致）；历史 `my.luyu.luyu` 包不会被新包覆盖、其旧数据也不会自动迁入、
  `exported=false`、`grantUriPermissions=true`，路径表 `res/xml/file_paths.xml` 只有
  `<cache-path name="updates" path="updates/"/>`，不暴露其它目录。
- `<queries>` 声明 `VIEW` + `application/vnd.android.package-archive`，供 Android 11+
  `resolveActivity` 检查系统安装器。
- `build.gradle.kts` 显式依赖 `androidx.core:core:1.13.1` 提供 FileProvider。

## 可持续更新与签名

- **v0.9.9 全面对齐为 `my.lvyu.lvyu`**：用户可见品牌、Dart 包、资源、`namespace = "my.lvyu.lvyu"`、Kotlin/Activity `my.lvyu.lvyu.MainActivity`、`applicationId = "my.lvyu.lvyu"`、MethodChannel `my.lvyu/updater` 与 FileProvider authority 全部一致。Manifest 的 Activity 写全限定名 `android:name="my.lvyu.lvyu.MainActivity"`；若写相对名 `.MainActivity`，Android 会按当前 applicationId 拼接，变更身份时必须重新核对实际类名。`android_update_config_test.dart` 锁定新 `applicationId`、namespace、全限定 Activity、Kotlin 包路径与五档品牌启动图标。历史说明：v0.9.8 曾为保留与 v0.9.7 的覆盖升级而把 applicationId 留在旧 `my.luyu.luyu`；v0.9.9 主动清理该兼容例外并承担旧沙箱不可自动迁入的边界，不能同时既改安装身份又让旧包自动沿用私有数据。
- 继续使用仓库内固定 `android/app/lvyu-release.p12`（PKCS12，alias `lvyu`），与 v0.1.3+
  已发布 APK 的 Lvyu App 证书一致（SHA-256
  `8B:E4:FF:52:E3:77:A5:C6:5C:49:0B:72:9B:0E:87:64:8B:3D:9B:28:47:06:C0:3D:34:00:B9:CC:96:B1:BA:7F`）。
  不能换 key，否则所有存量用户无法覆盖安装。
- `applicationId` 为 `my.lvyu.lvyu`（v0.9.9 起）；`versionCode` 与 `versionName` 都来自 `pubspec.yaml` 的三段版本（v0.9.9 为 `0.9.9+45` → code 45 / name `0.9.9`），`android/app/build.gradle.kts` 直接使用 `flutter.versionName`，`AppMeta.version` 与 Release 标签必须同为一个三段版本。每次发版必须递增构建号，tag 的版本名需与 APK `versionName` 逐字一致。v0.9.9 的应用内更新只接受包名 `my.lvyu.lvyu` 且签名一致、版本更高的新 APK；`my.luyu.luyu` 旧包不在此覆盖升级路径内。
- **版本号统一为三段，不再使用四段热修号**：0.8.5.1 曾使用四段 `0.8.5.1`，而 Flutter 从 pubspec 生成的 APK `versionName` 只有 `0.8.5`，原生安装器因此返回 `version_name_mismatch`（Dart 映射为“安装包与当前应用不匹配，已停止安装”）；0.8.5.2 曾临时用 `lvyu.versionName` 覆盖，0.8.6 已移除该属性与相关 Gradle 覆盖，恢复为 `versionName = flutter.versionName`。今后若需热修，按三段版本递增并使用新标签（如 `0.8.7`），不要引入四段号。
- v0.1.0–0.1.2 曾用各不相同的 debug 证书签名，无法覆盖升级到后续版本，也不在本应用内
  更新的可覆盖范围内（需卸载重装，会清本机数据）。v0.1.3–v0.1.8 虽 versionCode 同为 5，
  但签名与当前一致，code 25 严格更大，可直接覆盖升级到 0.8.1。
- 后续应把 key/口令迁到 CI Secrets（保持同一把 key），不要在当前版本更换证书；若将来
  需要 key rotation，保留 v2→v3 lineage 并先在真机验证。
- CI 在 `flutter build apk --release` 后运行 `tools/verify_android_signing.sh` 校验 APK
  的 v2 签名证书指纹，防止误签 debug 证书。

## 验证边界

- 已自动化：`test/core/android_update_config_test.dart` 锁定「新 `applicationId = my.lvyu.lvyu` + 同值 `namespace` + 全限定 Activity `my.lvyu.lvyu.MainActivity` + FileProvider authority」；`test/core/app_update_controller_test.dart`（进度、SHA-256、长度、HTTP/网络
  失败、取消清理、取消后立刻重试与旧控制器 dispose 后迟到清理隔离、权限恢复、原生错误映射）、`test/features/update_dialog_test.dart`
  （弹窗内进度与安装流程、授权后继续）、`test/core/android_update_config_test.dart`
  （Manifest/FileProvider/Gradle/Kotlin 契约静态检查）。
- 本机未安装 JDK / Android SDK，没有编译 APK，也没有 Android 真机冒烟；v0.9.9 的 `my.lvyu.lvyu` 新应用身份、旧沙箱不能自动迁入，以及真实安装器行为尚需 CI 产出的 APK 与真机确认；因此
  Kotlin 编译、Android 8/12+ 授权返回、厂商 ROM FileProvider 可读性、大文件下载与
  实际覆盖安装需在 CI 产出的 0.8.1+25 APK 上验收；CI 会编译、打包并校验签名，
  但自动化构建不能替代真机覆盖安装。

## v0.9.16 Android 更新资产名复核（2026-12-24）

复核问题：「应用内更新是不是把资产名识别成旧拼写 `luyu`，才导致下载失败？」

**结论：没有发现 `luyu` 被选中或被 `luyu` 过滤的证据；命名不是当前失败的解释。**

1. **选择器事实**：v0.8.1、v0.9.0、v0.9.4、v0.9.7、v0.9.8、v0.9.11、v0.9.14、v0.9.16 的
   `ReleaseInfo.downloadFor(UpdatePlatform.android)` 都使用同一规则：取 `assets` 中**第一个
   以 `.apk` 结尾**的地址。它既没有 `contains('luyu')`，也没有要求 `contains('lvyu')`。
   因此不会因为品牌改名而漏掉 `lvyu` 资产；反过来，若某次发布同时混入旧名 APK 或调试
   APK，这个「任意第一个」规则才可能选错。这是潜在加固点，不是已发生的 `luyu` 识别。
2. **真实发布证据**：GitHub `releases/latest` 当前为 `v0.9.16`，四个资产中只有一个 APK：
   `lvyu-android-0.9.16.apk`（260,616,353 字节，约 248.5 MiB），其余为 web / windows
   zip 与 `lvyu-windows-setup-0.9.16.exe`；没有任何包含 `luyu` 的资产名。
   `browser_download_url` 为
   `https://github.com/Tsi-K/lvyu/releases/download/v0.9.16/lvyu-android-0.9.16.apk`。
   复核时该地址 HEAD 返回 200、`Content-Type: application/vnd.android.package-archive`、
   `Content-Length` 同发布资产大小；Range `bytes=0-1023` 返回 206 与 ZIP 头 `PK`，跳转最终落在
   `release-assets.githubusercontent.com`。说明检查器最终拿到的是正确的 `lvyu` 资产 URL。
3. **CI 命名证据**：`.github/workflows/flutter.yml` 从标签 `v${VERSION}` 取版本并输出
   `android=lvyu-android-${VERSION}.apk`，把 `dist/android/app-release.apk` 复制为该名上传；
   `tools/verify_android_signing.sh` 校验签名。v0.9.8 起 Android / Web / Windows 资产统一为
   `lvyu-*`；v0.9.7 及以前发布的是 `luyu-*`，历史存在改名，但当前最新发布无旧名资产。
4. **下载与安装不认资产名**：Dart 侧把下载写入本机临时路径
   `.../updates/lvyu-<version>.apk.<attempt>.part`，成功后改名为本机 `lvyu-<version>.apk`；
   这个名字是代码固定生成的，不取自服务器 `Content-Disposition`。原生
   `verifyAndInstall(apkPath, expectedVersionName)` 只校验路径在 `cacheDir/updates` 内、
   包名 `my.lvyu.lvyu`、versionCode 严格变新、APK `versionName` 等于期望版本、签名证书一致、
   未知来源安装权限，之后才调起系统安装器；**不校验安装包文件名**。
5. **旧包名边界**：v0.9.8 及更早安装的是 `my.luyu.luyu` 旧应用身份，v0.9.9 起为
   `my.lvyu.lvyu`；Android 把两者当不同包，旧版数据不能自动迁入，旧版升级会安装成独立新应用，
   但这属于安装身份变更，不是下载器识别错名。v0.9.7 旧版自身的更新器仍按任意 `.apk` 取包，
   能取到最新 `lvyu-android-*.apk`；跨旧新包覆盖安装仍受 Android 包名规则限制。

**若真实设备仍下载失败，应定位阶段而不是改品牌过滤：**

| 现象 | 更可能发生在 | 要取得的信息 |
| --- | --- | --- |
| 「暂时查不到」/ 没有出现更新弹窗 | `UpdateChecker.latest/check` 的 HTTP 15 秒超时、非 200（含共享出口 IP 触发 GitHub 未认证 60 次/小时限制）、非 JSON、DNS/网络被拦；方法失败会返回 null | 是否能看到更新弹窗、设备时间/版本号、同一网络打开 Release 页是否可达 |
| 出现进度条后中断/失败 | 248.5 MiB 大文件的网络中断、代理/分流、GitHub→`release-assets.githubusercontent.com` 跳转、读取超时、存储空间不足、`Content-Length` 与 SHA-256 校验不符、任务取消 | 失败时界面完整文案、下载百分比与已收字节、`AppUpdateFailure` 类别/脱敏日志中的 HTTP 状态或错误码 |
| 下载 100% 后不能安装 | 未知来源安装权限、签名证书与旧 debug 签名不一致、包名/versionCode/versionName 不一致；原生失败码如 `permission_required`、`signature_mismatch`、`package_mismatch`、`version_name_mismatch`、`version_not_newer` | 系统是否弹出安装页、安装页提示、原生回调错误码；是否安装了 `my.luyu.luyu` 旧独立包 |
| 提示旧包数据不见 | 旧 `my.luyu.luyu` 与现 `my.lvyu.lvyu` 是两套私有沙箱，不是同包覆盖 | 是否从 v0.9.8 或更早跨大版本直接安装新包 |

**加固建议（尚未改动下载行为）**：当前「任意第一个 `.apk`」在单 APK 发布下工作正常；若未来
发布分架构 APK、旧别名或共存包，应把它改成按当前 release 版本精确优先
`lvyu-android-<version>.apk`，再兼容历史精确旧名，且绝不在官方 `lvyu` 存在时选中 `luyu`。
该改动只用于防止未来多 APK 选错，不应被当作本次真机下载失败的已验证修复；在未取得具体
失败阶段前，不改网络/下载链路，也不宣称失败已修复。
