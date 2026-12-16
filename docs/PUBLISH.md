# 发布到 GitHub（已上线，之后全自动）

仓库已公开：<https://github.com/Tsi-K/luyu>，在线版：<https://tsi-k.github.io/luyu/>，发布页：<https://github.com/Tsi-K/luyu/releases>。

## 1. 推送后自动发生什么

`.github/workflows/flutter.yml` 已写好：

| 触发 | 做什么 |
| --- | --- |
| push main | analyze + test + 构建 web；成功后部署 GitHub Pages 在线版 |
| push tag `v*` | 额外构建 Windows 安装包 / zip、APK，创建 Release 并附四个附件 |
| PR | 只跑 analyze + test |

Release 正文取同名 `docs/release-notes-<tag>.md`，资产名固定（固定下载链接不随版本变化）：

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
cd app-dev
# 1) 改内容：改 content/source/luyu_content.xlsx → python tools/content_build.py
# 2) 改版本号：pubspec.yaml version 与 lib/core/app_meta.dart version 保持一致
# 3) 写 docs/release-notes-<tag>.md
git add -A && git commit -m "feat: v0.2.0 ..."
git tag -a v0.2.0 -m "v0.2.0"
git push origin main v0.2.0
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
