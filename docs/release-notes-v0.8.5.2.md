# 旅语 Luyu v0.8.5.2

这一版只修 Android 应用内更新：从 v0.8.4 / v0.8.5.1 检查更新到最新版时，不再出现“安装包与当前应用不匹配，已停止安装”。

## 原因

v0.8.5.1 首次使用了四段热修版本号 **0.8.5.1**（`AppMeta.version`、GitHub Release 标签和更新检查都是 0.8.5.1），但 APK 里的原生产物 `versionName` 仍由 Flutter 从 `pubspec.yaml` 的 `0.8.5+30` 生成，只有 **0.8.5**。

Android 安装器在调起系统安装前会做严格校验：新 APK 的 `versionName` 必须与 Release 的版本名**逐字相等**。旧版原生检查比较的是 `0.8.5` 与 `0.8.5.1`，不相等就返回 `version_name_mismatch`；Dart 把它映射为“安装包与当前应用不匹配，已停止安装”。所以这不是签名证书、包名、下载内容或 SHA-256 的问题，也不需要卸载或更换签名；只需要让 APK 的 `versionName` 与发布版本真正一致。

## 修复

- Android Gradle 新增完整版本来源：`android/gradle.properties` 的 `luyu.versionName=0.8.5.2`，`android/app/build.gradle.kts` 优先用它作为 `versionName`（没有配置时才回退 Flutter 值）。`versionCode` 仍由 `pubspec.yaml` 的构建号 31（`0.8.5+31`）生成，严格大于 0.8.4 的 28 和 0.8.5.1 的 30。
- 对外与更新检查版本 `AppMeta.version = 0.8.5.2`，标签 `v0.8.5.2`，APK 的 `versionName` 同步为 **0.8.5.2**。
- 因此：
  - 已装 0.8.4 的用户：旧原生检查收到更新版本 0.8.5.2，APK 内也是 0.8.5.2，匹配；`versionCode` 31 > 28；同一把 Luyu App 证书，可覆盖升级。
  - 已装 0.8.5.1 的用户：`versionCode` 31 > 30，版本名一致，可覆盖升级。
  - 不需要卸载旧版；若更新弹窗已停在旧错误，等 v0.8.5.2 发布后重新点「检查更新」即可。
- 发布流程同步更新：以后使用四段热修号时必须同时改 `AppMeta.version`、`android/gradle.properties` 的 `luyu.versionName` 与 Release 标签，不能再只改其中一处。新增的静态测试会检查三者一致，并由 CI 构建实际 APK。

## 验证与升级

- `flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **467 passed / 1 skipped / 0 failed**；本地 `flutter build web --release` 成功。
- 发布 CI 构建 Windows 安装包 / Android APK，并校验签名证书；发布后核对实际 APK 的 `versionName=0.8.5.2`、`versionCode=31`、签名指纹与 Release 附件摘要。本机没有 Android SDK，真机点击安装与系统安装器界面的最终确认仍需在设备上验收。
- Windows 0.8.3 及更新版本、Android 0.8.1 及更新版本可在「我的 → 检查更新」应用内升级；更早的 Windows 版本需手动安装一次新版。

## 下载

- Windows 安装版：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows-setup.exe>
- Windows 免安装版：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows.zip>
- Android 安装包：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-android.apk>
- 网页版：<https://tsi-k.github.io/luyu/>
