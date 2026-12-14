# 发布到 GitHub（一次性配置，之后全自动）

仓库里能做的都做好了：代码、内容包、测试、截图、发布说明、CI 自动出包。
只差**一次 GitHub 授权**——这台机器上没有现成凭据，`git push` 会失败。

## 1. 授权方式（选一种）

**A. 贴一个 PAT（最快）**

1. GitHub → Settings → Developer settings → Personal access tokens → **Fine-grained tokens** → Generate new token
2. Repository access 只选 `Tsi-K/luyu`；权限勾 **Contents: Read and write** + **Releases: Read and write**
3. 生成后把 `github_pat_...` 贴给助手，配置成 remote 凭据（或直接让助手用 API 推送）

**B. 本机登录后重试**

用 GitHub Desktop 或 `git credential-manager configure` 登录一次，助手直接 `git push`。

**C. 自己推**

```bash
cd app-dev
git remote set-url origin https://<用户名>:<PAT>@github.com/Tsi-K/luyu.git
git push -u origin main
git push origin v0.1.0     # 打 tag 才会触发 Release 流水线
```

> 仓库如果还没建：GitHub 新建 `Tsi-K/luyu`，**不要**初始化 README / .gitignore / LICENSE，
> 建好把地址告诉我即可。

## 2. 推送后会自动发生什么

`.github/workflows/flutter.yml` 已经写好了：

| 触发 | 做什么 |
| --- | --- |
| push main | analyze + test + 构建 web；成功后在 GitHub Pages 部署在线版 |
| push tag `v*` | 额外构建 **Windows exe** 与 **APK**，自动创建 Release 并附三个安装包 |
| PR | 只跑 analyze + test |

打 tag：

```bash
cd app-dev
git tag -a v0.1.0 -m "旅语 Luyu v0.1.0：首个框架版"
git push origin v0.1.0
```

Release 正文自动取 `docs/release-notes-v0.1.0.md`，资产是：

- `luyu-web-v0.1.0.zip` — 解压到任意静态目录，`python -m http.server` 即用
- `luyu-windows-v0.1.0.zip` — 解压后双击 `luyu.exe`（需与 `data/`、dll 同目录）
- `luyu-android.apk` — Android 安装包（首次安装需允许「未知来源」）

## 3. 需要你在网页上点两下的设置

- **Settings → Pages → Build and deployment → Source 选「GitHub Actions」**，在线版才有地址。
- **Settings → Actions → General → Workflow permissions** 选「Read and write permissions」，
  Release 作业才有权限创建 Release。

## 4. 本地已经备好的东西

- 3 个 commit（`main` 分支），`git status` 干净。
- `release/luyu-web-v0.1.0.zip`（13.4 MB）：本地可直接分发的 Web 成品。
- `docs/release-notes-v0.1.0.md`：Release 正文。
- `flutter analyze` 0 问题；`flutter test` 61 条全绿。

## 5. 常见卡点

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| `could not read Username` | 无凭据 | 按第 1 节配置 PAT |
| `Repository not found`（但仓库确实存在） | 仓库是 private 或 token 没勾 Contents | 改用 A 方式，勾对权限 |
| Release 作业失败 `Resource not accessible by integration` | Actions 权限是只读 | 第 3 节把 Workflow permissions 改成读写 |
| Pages 作业失败 `Get Pages site failed` | Pages 未启用或 Source 不是 Actions | 第 3 节设置 Pages |
| APK 作业失败在 `sdkmanager` 许可 | 自建 runner 的情况 | 本仓库用 ubuntu-latest，已带许可；自建时跑 `yes \| sdkmanager --licenses` |

## 6. 之后发新版本

```bash
# 1) 改内容：xlsx → python tools/content_build.py --check
# 2) 改版本号：pubspec.yaml version（可选）
# 3) 写 docs/release-notes-v0.2.0.md
git commit -am "feat: v0.2 ..."
git tag -a v0.2.0 -m "v0.2"
git push origin main v0.2.0
```

tag 一推，安装包与 Release 页面都由 Actions 生成，不需要本地 Flutter 环境。
