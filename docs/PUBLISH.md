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
# 2) 同步修改 pubspec.yaml 的 version 与 lib/core/app_meta.dart 的 AppMeta.version
# 3) 先写好 docs/release-notes-vX.Y.Z.md 并提交，再创建、推送同名标签
git add -A && git commit -m "release: vX.Y.Z"
git tag -a vX.Y.Z -m "vX.Y.Z"
git push origin main vX.Y.Z
```

tag 一推，四个附件与 Release 页面都由 Actions 生成，不需要本地 Flutter 环境。Windows 安装包由 CI 在 `windows-latest` 上安装 Inno Setup 后调用 `windows/installer/luyu_setup.iss` 生成（版本号取自 `pubspec.yaml`）。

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
| Windows 安装包没有生成 | 本机未安装 Inno Setup 6，或 `ISCC.exe` 不在默认目录 | 安装 Inno Setup 6 后运行 `ISCC.exe /DAppVersion=<版本> windows\installer\luyu_setup.iss`；或直接用 CI 产物 |
| 下载页仍指向旧版本 | Pages 未重新部署或浏览器缓存 | 等 main 分支 Pages 作业结束后强刷下载页；下载按钮始终指向 `releases/latest` |
