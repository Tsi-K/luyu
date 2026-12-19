# 发布到 GitHub（已上线，之后全自动）

仓库已公开：<https://github.com/Tsi-K/luyu>，在线版：<https://tsi-k.github.io/luyu/>，发布页：<https://github.com/Tsi-K/luyu/releases>。

## 1. 推送后自动发生什么

`.github/workflows/flutter.yml` 已写好：

| 触发 | 做什么 |
| --- | --- |
| push 到 `main` / `master` | 运行格式提示、analyze + test，并构建 Web、Windows（含安装包）与 Android；成功后部署 GitHub Pages 在线版 |
| Pull Request | 运行与上条相同的分析、测试与三端构建校验，不创建 Release、不部署 Pages |
| push tag `v*` | 三端构建通过后创建 Release 并附四个附件；不部署 Pages |

手动触发 `workflow_dispatch` 会运行分析、测试与三端构建；在 `main` / `master` 上触发时也会部署在线版，但不创建 Release。仓库的 `paths-ignore` 会跳过只改动 `docs/**` 或 `*.md` 的分支 push，因此仅在主分支改文档不会触发重新部署；需要更新在线版时请确认 `main` 上有代码或资源改动并查看 Actions 结果。

Release 正文取对应版本的 `docs/release-notes-<tag>.md`（例如 tag `v0.6.3` 对应 `docs/release-notes-v0.6.3.md`）；发布前请确认同名文件存在。未匹配到时工作流会回退到现有发布说明中字典序最后一份，不能当作目标版本的发布说明。资产名固定（固定下载链接不随版本变化）：

- `luyu-android.apk` — Android 安装包（首次安装需允许「未知来源」）
- `luyu-windows-setup.exe` — Windows 安装包（Inno Setup，推荐；安装在当前用户目录，可建开始菜单 / 桌面快捷方式）
- `luyu-windows.zip` — 解压后双击 `luyu.exe`（需与 `data/`、dll 同目录）
- `luyu-web.zip` — 解压到任意静态目录，`python -m http.server` 即用

固定下载链接（始终指向最新 Release）：

- Android：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-android.apk>
- Windows（安装版）：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows-setup.exe>
- Windows：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-windows.zip>
- Web：<https://github.com/Tsi-K/luyu/releases/latest/download/luyu-web.zip>

## 2. 发新版本

```bash
# 在仓库根目录执行；下列 vX.Y.Z 需替换为实际版本号
# 1) 如需更新内容：编辑 content/source/luyu_content.xlsx，再运行 python tools/content_build.py
# 2) 同步修改 pubspec.yaml 的 version、lib/core/app_meta.dart 的 AppMeta.version
#    与 android/gradle.properties 的 luyu.versionName（完整发布版本，四段热修如 0.8.5.2）
# 3) 先写好 docs/release-notes-vX.Y.Z.md 并提交，再创建、推送同名标签
git add -A && git commit -m "release: vX.Y.Z"
git tag -a vX.Y.Z -m "vX.Y.Z"
git push origin main vX.Y.Z
```

tag 一推，四个附件与 Release 页面都由 Actions 生成，不需要本地 Flutter 环境。Windows 安装包由 CI 在 `windows-latest` 上安装 Inno Setup 后调用 `windows/installer/luyu_setup.iss` 生成（版本号取自 `pubspec.yaml`）。

### Windows 桌面包校验（0.8.0 起）

端侧语音识别依赖 `sherpa_onnx_windows` 随插件提供的两枚原生库：`sherpa-onnx-c-api.dll`（C API）与 `onnxruntime.dll`（推理运行时，2.0.4 包内为 1.28.2）。Flutter 的 Windows 插件 CMake 会把它们拷到 `luyu.exe` 同目录，安装版与免安装压缩包都会带上；**不能只分发 exe**。两枚 DLL 必须与 exe 同目录，Windows 才不会加载 `System32` 里可能存在的旧版 `onnxruntime.dll`。

CI 在 `flutter build windows --release` 之后、Inno Setup 之前运行 `tools/verify_windows_bundle.ps1`，检查：

- 可执行文件、Flutter 引擎、AOT 快照与 Flutter 资源齐全；
- `sherpa-onnx-c-api.dll`、`onnxruntime.dll` 存在且大小正常，并打印运行时文件版本；
- `data/flutter_assets/assets/audio` 至少 700 条示范音、`assets/images` 至少 20 张配图随包；
- `luyu-windows.zip` 打包后再次确认两枚识别运行时 DLL 在压缩包内。

本地复现（需要 Windows + Visual Studio C++ 工具链）：

```powershell
flutter pub get
flutter build windows --release
pwsh -File tools/verify_windows_bundle.ps1
```

识别**模型**（默认 Paraformer-small 约 82 MB，可选 SenseVoice 约 240 MB）不随安装包、不进 git，首次使用时由 App 流式下载并做 SHA-256 校验，保存在 `%APPDATA%\Luyu\Luyu\asr_models\<模型 id>\`；下载一次后可离线识别，覆盖升级与卸载应用都不会清掉模型。可通过 `--dart-define=LUYU_ASR_MIRROR=https://your.mirror` 指定自建镜像。

### Android 签名与版本校验（0.8.1 起）

- `build-android` 在 `flutter build apk --release` 后运行 `tools/verify_android_signing.sh`，用 `apksigner` 校验唯一的签名证书为 `Luyu App`（SHA-256 `8be4ff52e377a5c65c490b729b0e87648b3d9b284706c03d3400b9cc96b1ba7f`）；误用 debug 证书会直接阻断发布。
- 应用内更新器只接受更高 `versionCode`、相同包名、相同签名证书，以及 `versionName` 与 Release 版本逐字相等的 APK；因此每次发版必须递增 `pubspec.yaml` 的构建号（0.8.1 为 `0.8.1+25`），并保持 `android/app/luyu-release.p12` 不变。不得为修复更新问题而更换现有证书，否则 v0.1.3+ 用户无法覆盖安装。
- **四段热修版本必须同步 `android/gradle.properties` 的 `luyu.versionName`**：pubspec 只支持三段版本（如 `0.8.5+31`），Android `versionName` 默认会是 `0.8.5`；而 Release 标签和 `AppMeta.version` 若是四段（如 `0.8.5.2`），旧版原生安装器的 `archive.versionName == expectedVersionName` 比较会失败并报“安装包与当前应用不匹配”。`android/app/build.gradle.kts` 已优先读取 `luyu.versionName`，发布前由 `android_update_config_test.dart` 检查它与 `AppMeta.version` 一致。0.8.5.1 即因遗漏此项而由 0.8.5.2 修复。
- 发布前由 CI 完成编译与签名校验；安装授权返回与系统安装器兼容性仍需在真机验收。实现说明见 [Android 应用内更新](ANDROID_UPDATE.md)。

## 3. 仓库设置（一次配好即可）

- Settings → Pages：Source 选「GitHub Actions」。
- Settings → Actions → General：Workflow permissions 选「Read and write permissions」。

## 4. 常见卡点

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| `could not read Username` | 本机无凭据 | 用 GitHub CLI 登录或配置 fine-grained PAT（Contents + Releases 读写） |
| Release 作业失败 `Resource not accessible by integration` | Actions 权限只读 | 第 3 节改为读写 |
| Pages 作业失败 `Get Pages site failed` | Pages 没启用或 Source 不是 Actions | 第 3 节设置 |
| Windows 本地 `flutter build windows` 报 symlink 权限 | 未开开发者模式 | 设置 → 隐私和安全性 → 开发者选项；或直接用 CI 产物 |
| `Verify Windows bundle` 报缺少 `sherpa-onnx-c-api.dll` / `onnxruntime.dll` | 依赖未拉取、生成插件列表过期，或运行时未随包 | 删除 `build/windows` 后重新 `flutter pub get` + `flutter build windows --release`；确认 `windows/flutter/generated_plugins.cmake` 的 `FLUTTER_FFI_PLUGIN_LIST` 含 `sherpa_onnx_windows` 后重跑校验脚本 |
| Windows 安装包没有生成 | 本机未安装 Inno Setup 6，或 `ISCC.exe` 不在默认目录 | 安装 Inno Setup 6 后运行 `ISCC.exe /DAppVersion=<版本> windows\installer\luyu_setup.iss`；或直接用 CI 产物 |
| 下载页仍指向旧版本 | Pages 未重新部署或浏览器缓存 | 等 main 分支 Pages 作业结束后强刷下载页；下载按钮始终指向 `releases/latest` |
