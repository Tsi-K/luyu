# 发布到 GitHub（已上线，之后全自动）

仓库已公开：<https://github.com/Tsi-K/lvyu>，在线版：<https://tsi-k.github.io/lvyu/>，发布页：<https://github.com/Tsi-K/lvyu/releases>。

## 1. 推送后自动发生什么

`.github/workflows/flutter.yml` 已写好：

| 触发 | 做什么 |
| --- | --- |
| push 到 `main` / `master` | 运行格式提示、analyze + test，并构建 Web、Windows（含安装包）与 Android；成功后部署 GitHub Pages 在线版 |
| Pull Request | 运行与上条相同的分析、测试与三端构建校验，不创建 Release、不部署 Pages |
| push tag `v*` | 三端构建通过后创建 Release 并附四个附件；不部署 Pages |

手动触发 `workflow_dispatch` 会运行分析、测试与三端构建；在 `main` / `master` 上触发时也会部署在线版，但不创建 Release。仓库的 `paths-ignore` 会跳过只改动 `docs/**` 或 `*.md` 的分支 push，因此仅在主分支改文档不会触发重新部署；需要更新在线版时请确认 `main` 上有代码或资源改动并查看 Actions 结果。

Release 正文只维护一份中文：`docs/release-notes-${GITHUB_REF_NAME}.md`（例如标签 `v0.9.6` 对应 `docs/release-notes-v0.9.6.md`）。标签作业直接把它作为 `body_path`，不再合并英 / 马译文；缺少对应文件会立刻失败，不会拿旧版说明顶上。README 与下载页继续提供三语，Release 说明保持单语。

应用的「我的 → 关于 → 更新说明」与升级后首开弹窗读取安装包内置的 `assets/release_notes/notes.md`（`WhatsNewDialog` 不联网）。每次修改或新增当版 `docs/release-notes-vX.Y.Z.md` 后，先在本机运行 `python tools/sync_release_notes.py vX.Y.Z`（或省略版本读取 `pubspec.yaml`），核对字节同步后再提交、打标签；弹窗离线可用、按严格 UTF-8 解码且不会截断。

v0.9.8 起 GitHub 仓库更名为 `Tsi-K/lvyu`。v0.9.9 的内置更新器只请求新仓库与当前版本的精确版本化资产，不再接受旧仓库回退；v0.9.7 及更早 Windows 客户端原本只认旧拼写的无版本别名，而 v0.9.9 不再上传这些别名，所以使用旧 Windows 启动器的用户需要手动从 [Releases](https://github.com/Tsi-K/lvyu/releases) 或下载页获取新版版本化安装包；旧 Android 客户端还受 applicationId 改变影响，不能覆盖安装，详见发布说明。

**附件命名（v0.9.9 起只保留版本化主附件）**：Release 作业从 `pubspec.yaml` 取版本号并校验 `v<version>` 与标签一致；只上传以下四个文件，不再生成 `luyu-windows-setup.exe` 或 `lvyu-windows-setup.exe` 兼容别名：

- `lvyu-android-<version>.apk` — Android 安装包（首次安装需允许「未知来源」）
- `lvyu-windows-setup-<version>.exe` — Windows 安装包（Inno Setup，推荐；安装在当前用户目录，可建开始菜单 / 桌面快捷方式）
- `lvyu-windows-<version>.zip` — 解压后双击 `lvyu.exe`（需与 `data/`、dll 同目录）
- `lvyu-web-<version>.zip` — 解压到任意静态目录，`python -m http.server` 即用

历史上已发布的 Release 附件保持原名不动，避免旧链接失效；不要把历史附件误当成 v0.9.9 的发布清单。官方下载页 <https://tsi-k.github.io/lvyu/download.html> 已迁入获认可的“南洋手帖 / Jalan-Jalan”版，源码在 `web/download.html`、`web/download.css`、`web/download.js`、`web/download.i18n.js`，字体、真实界面截图与随包示范音在 `web/download-assets/`（与 Flutter 生成的 `assets/` 分开）。`download.js` 先解析 `api.github.com/repos/Tsi-K/lvyu/releases/latest` 的四个精确版本附件，成功后同步封面与收尾设备 CTA、三语版本/日期/文件名/大小；内置的 v0.10.2 已核验快照（四个真实版本化附件及官方字节大小）让无 JavaScript 环境立即可用，API 不可用时保留该快照并把状态标为“已知正式版”，不指向过期旧附件。应用内更新只接受版本匹配的安装器、官方来源与 SHA-256；Android 新版 `applicationId` 为 `my.lvyu.lvyu`，旧 `my.luyu.luyu` 的私有数据不能自动迁入。

下载页支持简体中文、English、Bahasa Melayu：右上角切换，`?lang=zh|en|ms` 可直达，选择写入 `localStorage` 的 `lvyu.download.lang` 并更新标题、描述、可见文案、替代文本与无障碍标签。词典中的 `{version}`、`{releaseDate}`、`{windowsZipSize}`、`{webZipSize}` 等令牌由 `web/download.js` 用同一个已解析 Release 填充。README 以英文 `README.md` 为主入口，中文与马来文分别为 `README.zh-CN.md`、`README.ms.md`。

## 2. 发新版本

> 本地工程目录已从 `app-dev` 改名为 `lvyu-dev`。在 `lvyu-dev/` 根目录可运行 `python scripts/package_project.py` 生成干净源码包，构建 Web 后运行 `python scripts/package_project.py --web` 还会生成离线 Web 包与 SHA-256 校验文件；目录结构、包含的本地运行时与排除项见 [项目结构与打包说明](PROJECT_STRUCTURE.md)。

```bash
# 在仓库根目录执行；下列 vX.Y.Z 需替换为实际版本号
# 1) 如需更新内容：编辑 content/source/lvyu_content.xlsx，再运行 python tools/content_build.py
# 2) 同步修改 pubspec.yaml 的 version 与 lib/core/app_meta.dart 的 AppMeta.version
#    版本号统一用三段式（如 0.8.6+32 / AppMeta 0.8.6），tag 与 APK versionName 同源
# 3) 先写好 docs/release-notes-vX.Y.Z.md 并提交，再创建、推送同名标签
git add -A && git commit -m "release: vX.Y.Z"
git tag -a vX.Y.Z -m "vX.Y.Z"
git push origin main vX.Y.Z
```

tag 一推，四个附件与 Release 页面都由 Actions 生成，不需要本地 Flutter 环境。Windows 安装包由 CI 在 `windows-latest` 上安装 Inno Setup 后调用 `windows/installer/lvyu_setup.iss` 生成（版本号取自 `pubspec.yaml`）。

### Windows 桌面包校验（0.8.0 起）

端侧语音识别依赖 `sherpa_onnx_windows` 随插件提供的两枚原生库：`sherpa-onnx-c-api.dll`（C API）与 `onnxruntime.dll`（推理运行时，2.0.4 包内为 1.28.2）。Flutter 的 Windows 插件 CMake 会把它们拷到 `lvyu.exe` 同目录，安装版与免安装压缩包都会带上；**不能只分发 exe**。两枚 DLL 必须与 exe 同目录，Windows 才不会加载 `System32` 里可能存在的旧版 `onnxruntime.dll`。

CI 在 `flutter build windows --release` 之后、Inno Setup 之前运行 `tools/verify_windows_bundle.ps1`，检查：

- 可执行文件、Flutter 引擎、AOT 快照与 Flutter 资源齐全；
- `sherpa-onnx-c-api.dll`、`onnxruntime.dll` 存在且大小正常，并打印运行时文件版本；
- `data/flutter_assets/assets/audio` 至少 700 条示范音、`assets/images` 至少 20 张配图随包；
- `lvyu-windows.zip` 打包后再次确认两枚识别运行时 DLL 在压缩包内。

本地复现（需要 Windows + Visual Studio C++ 工具链）：

```powershell
flutter pub get
flutter build windows --release
pwsh -File tools/verify_windows_bundle.ps1
```

识别**模型**（默认 Paraformer-small 约 82 MB，可选 SenseVoice 约 240 MB）不随安装包、不进 git，首次使用时由 App 流式下载并做 SHA-256 校验，保存在 `%APPDATA%\Lvyu\Lvyu\asr_models\<模型 id>\`；下载一次后可离线识别，覆盖升级与卸载应用都不会清掉模型。可通过 `--dart-define=LVYU_ASR_MIRROR=https://your.mirror` 指定自建镜像。

### Android 签名与版本校验（0.8.1 起）

- `build-android` 在 `flutter build apk --release` 后运行 `tools/verify_android_signing.sh`，用 `apksigner` 校验唯一的发布证书指纹为 `8be4ff52e377a5c65c490b729b0e87648b3d9b284706c03d3400b9cc96b1ba7f`；误用 debug 证书或别的证书会直接阻断发布。证书可读 subject 仍保留历史名称 `CN=Luyu App, O=Luyu`，指纹校验和新的 `my.lvyu.lvyu` 安装身份不受该显示名称影响。
- 应用内更新器只接受更高 `versionCode`、相同包名 `my.lvyu.lvyu`、相同签名证书，以及 `versionName` 与 Release 版本逐字相等的 APK；因此每次发版必须递增 `pubspec.yaml` 的构建号（v0.9.16 为 `0.9.16+52`），并保持 `android/app/lvyu-release.p12` 不变。v0.9.9 更换 applicationId 后旧包不能在应用内覆盖安装，旧沙箱数据也不会自动迁入；保留旧应用与人工迁移边界见发布说明。
- **版本号只用三段式**：`pubspec.yaml`（如 `0.8.6+32`）同时生成 Android `versionCode` 与 `versionName`（`0.8.6`）；`AppMeta.version` 与 Release 标签（`v0.8.6`）必须逐字一致。不要使用四段热修号或另外维护 `lvyu.versionName` 覆盖：Flutter 从三段 pubspec 生成的 `versionName` 会与四段标签不一致，被原生安装器判为 `version_name_mismatch`（0.8.5.1 曾踩此问题；0.8.6 已移除覆盖并统一三段版本，`android_update_config_test.dart` 与 `app_version_test.dart` 锁定来源）。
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
| Windows 安装包没有生成 | 本机未安装 Inno Setup 6，或 `ISCC.exe` 不在默认目录 | 安装 Inno Setup 6 后运行 `ISCC.exe /DAppVersion=<版本> windows\installer\lvyu_setup.iss`；或直接用 CI 产物 |
| 下载页仍指向旧版本 | Pages 未重新部署或浏览器缓存 | 等 main 分支 Pages 作业结束后强刷下载页；下载页动态读取最新 Release，页面打开时会显示当前 tag |
