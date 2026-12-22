# Windows 应用内更新（0.8.3+27）

0.8.2 及更早在 Windows 上点「检查更新」只会打开浏览器下载。0.8.3 起，已安装的
Windows 安装版在「我的 → 检查更新」发现更高版本后，走与 Android 一致的应用内流程：
检查到新版 → 应用内流式下载 → 进度 / 取消 → 长度 / SHA-256 校验 → 启动已校验的
Inno Setup 安装器。全程不打开浏览器；只有发布没有任何受支持的固定安装器别名
（`lvyu-windows-setup.exe` 或历史兼容别名 `luyu-windows-setup.exe`）时才回退到浏览器下载。

> 升级路径说明：0.8.2 及更早版本的 Windows 端还没有应用内更新器，需要手动安装一次
> 0.8.3 或更新版；之后的新版本才可由应用内直接调起安装器。

## 1. 流程与代码地图

| 层 | 位置 | 职责 |
| --- | --- | --- |
| 发布信息 | `lib/core/update_checker.dart` | 读 GitHub Releases `latest`（先查新仓库名，失败回退历史仓库名）；`ReleaseInfo.windowsInstallerUrl` 优先取无版本新别名 `lvyu-windows-setup.exe`，仅在缺失时回退到精确匹配的历史兼容别名 `luyu-windows-setup.exe`；`digest` 为 GitHub 计算的资产 SHA-256 |
| 控制器 | `lib/core/background_update_manager.dart`（v0.9.8+ 生产）/ `lib/core/app_update_controller.dart`（保留兼容） | 生产走应用级后台任务：持久化进度、暂停/继续、Range 断点续传、失败重试、重启恢复为暂停，校验完成后停在待安装并由用户确认；旧控制器保留原有流式下载、取消与自动调起安装行为供既有调用和回归测试使用 |
| Android 桥 | `ApkInstallBridge` / `MainActivity.kt` | 保持原样：APK 签名、包名、版本与安装权限流程不变 |
| Windows 桥接口 | `lib/core/windows_update_bridge.dart` | `WindowsInstallerBridge.verifyAndLaunch(WindowsInstallerRequest)`，测试注入 Fake |
| Windows 生产桥 | `lib/core/windows_update_bridge.dart` | 校验官方来源、固定文件位置、再次计算摘要、WinVerifyTrust、登记重启，再分离启动 Inno Setup |
| Win32 原生 | `lib/core/windows_authenticode_ffi.dart` | 仅 `dart:ffi`：`wintrust.dll!WinVerifyTrust`、`kernel32.dll!RegisterApplicationRestart`；不引入原生插件、不改 Windows runner C++ |
| 弹窗 | `lib/features/profile/update_dialog.dart` + `lib/core/strings.dart` | Android / Windows 共用进度条、百分比 / MB、取消、校验与安装状态；Windows 使用独立的三语安装提示与验签失败提示 |

1. **下载前预检（不联网、不落盘）**：Windows 只接受
   `https://github.com/Tsi-K/<repo>/releases/download/<tag>/<asset>`，其中 `<repo>` 为
   `lvyu` 或历史兼容 `luyu`，`<asset>` 精确匹配 `lvyu-windows-setup.exe` 或历史兼容
   `luyu-windows-setup.exe`（scheme、host、仓库、路径、固定文件名精确匹配，拒绝查询串、
   片段、用户信息、显式端口与其它任意 `.exe`）。
   同时必须存在合法的 64 位十六进制 SHA-256 摘要。缺少摘要 → `missingDigest`；
   其它来源 → `untrustedSource`。不会把 `lvyu-windows.zip` 当安装器。
2. **流式下载**：写入 `getTemporaryDirectory()/updates/lvyu-windows-setup.exe.<attempt>.part`，
   到达 / 本地校验失败只删除本次尝试自己的 `.part`。每次新尝试先清理 `updates/` 中旧的
   `.exe` 与 `.part`。取消会关闭流、清理 `.part`、不调起安装器，之后可立即重试。
3. **完整性**：逐块更新进度并计算 SHA-256；校验 `Content-Length`（超长立即中止、不足拒绝）、
   非空、GitHub 资产摘要。通过后原子改名为 `updates/lvyu-windows-setup.exe`。
4. **启动前复核**：`WindowsAuthenticodeInstallerBridge` 对磁盘文件再次计算 SHA-256，
   规范化路径确认仍是本应用临时目录下的固定文件，然后验签；任何一步失败都不启动进程。
5. **调起 Inno Setup**：不经过 shell、不打开浏览器；`Process.start(..., runInShell: false,
   mode: detached)` 直接执行已验证的安装器。`ok` 只表示安装器进程已启动，界面显示
   「安装程序已启动，请按提示完成更新。」，不代表安装已经完成。

## v0.9.8 品牌改名：三份 Windows 安装器与旧客户端边界

GitHub Release 的 Windows 安装器资产在 v0.9.8 起同时包含：

| 资产名 | 角色 |
| --- | --- |
| `lvyu-windows-setup-<version>.exe` | 新品牌带版本号主文件名 |
| `lvyu-windows-setup.exe` | v0.9.8+ 客户端优先查找的无版本新别名 |
| `luyu-windows-setup.exe` | **历史兼容别名**：旧拼写，不是新品牌名；v0.9.7 及更早 Windows 客户端 `ReleaseInfo.windowsInstallerUrl` 只识别这一个固定名字 |

- 工作流的 `Package assets` 从同一个已签名（当前为未商业签名）Inno 产物复制出三个文件，`Create GitHub Release` 的 `files:` 同时上传带版本号主文件、新别名与历史别名；三者内容逐字节相同，Release 摘要分别由 GitHub 生成。
- **旧客户端的路径限制**：已安装的 v0.9.7 Windows 客户端代码不会更新，仍请求
  `https://api.github.com/repos/Tsi-K/luyu/releases/latest`，从资产列表找
  `luyu-windows-setup.exe`，且 `isTrustedWindowsInstallerUrl` 只信任
  `github.com/Tsi-K/luyu/releases/download/.../luyu-windows-setup.exe`。旧仓库仍存在时历史别名可正常工作；v0.9.8 发布时已将仓库更名为 `Tsi-K/lvyu`。
- **更名后的旧客户端边界**：GitHub 仓库已从 `Tsi-K/luyu` 改名为 `Tsi-K/lvyu`，旧客户端请求的
  仓库 API 或 GitHub 重定向后的资产 URL 会落到新仓库路径；v0.9.7 的
  `isTrustedWindowsInstallerUrl` 只认旧仓库段 `luyu`，会把安装包判为 `untrustedSource`
  并回退浏览器下载。该限制已在旧客户端二进制中，无法由服务端补丁修复。v0.9.7 用户可手动从下载页或新 Release 更新；新 v0.9.8+ 客户端同时信任新旧仓库段与新旧别名，
  可正常使用应用内后台更新。

另：v0.9.8+ 的生产后台下载使用 `updates/lvyu-windows-setup.exe.download.part` → `updates/lvyu-windows-setup.exe`；
下文第 1 节关于 `.attempt.part` 与“下载完成自动调起安装”的描述属于保留的旧
`AppUpdateController` 回归路径，不再代表新后台任务的交互（新任务完成后显示待安装，由用户点「立即安装」）。

## 2. `lvyu_setup.iss` 与启动参数

`WindowsInstallerPolicy` 解析 Inno 的 `[Setup]` 字段；运行时使用与之同步的常量，
`test/core/windows_update_bridge_test.dart` 每次都会读取仓库里真实的 iss 并逐项比对，
iss 被改动而策略没跟上时测试直接失败。

| iss 指令 | 当前值 | 应用内更新的处理 |
| --- | --- | --- |
| `PrivilegesRequired` | `lowest` | 非管理员安装模式：用 `/SILENT` 只显示安装进度窗，不弹向导问题 |
| `PrivilegesRequiredOverridesAllowed` | `dialog` | 允许命令行覆写时显式传 `/CURRENTUSER`，保证静默路径不会走提权安装 |
| `CloseApplications` | `yes`（显式写出） | `/CLOSEAPPLICATIONS`：Inno 在静默模式下通过 Windows Restart Manager 关闭占用安装目录文件的旧进程 |
| `RestartApplications` | `yes`（显式写出） | `/RESTARTAPPLICATIONS`：安装完成后重启已被 Restart Manager 关闭且登记了重启的应用 |
| 系统重启 | — | 总是 `/NORESTART`；它只禁止重启整台电脑，不阻止上面重启应用 |

当前 iss 推导出的完整参数：

```
/SILENT /CURRENTUSER /CLOSEAPPLICATIONS /RESTARTAPPLICATIONS /NORESTART
```

- 不用 `/VERYSILENT`：保留安装进度窗，用户能看到正在更新。
- 不用 `/SUPPRESSMSGBOXES`：安装失败时保留 Inno 自己的错误提示。
- 不传 `/DIR`、`/LOG` 等额外参数：默认升级同一 AppId 的已有安装。
- 若将来 `PrivilegesRequired` 改为 `admin`，策略不再静默，而是保留 Inno 向导 / UAC
  让用户明确同意；若 `CloseApplications=no`，则不再传关闭 / 重启应用的参数。

`lvyu_setup.iss` 的 `[Files]` 使用 `recursesubdirs createallsubdirs` 递归打包整个
`build/windows/x64/runner/Release/`，所以后续随应用分发的端侧 AI 运行时 DLL 只要进入
Release 目录，就会同时进入安装版与免安装 zip。

### 重启应用

生产桥在启动安装器之前调用 `kernel32!RegisterApplicationRestart(null, 0)`，把当前进程
登记为可由 Restart Manager 重启的应用。Inno 以静默模式关闭旧进程 → 覆盖安装 →
`/RESTARTAPPLICATIONS` 触发重启新版本。登记返回失败不会阻塞安全更新，只是需要用户
手动重新打开应用。登记必须在旧进程被关闭前完成，因此放在验签、摘要全部通过之后、
真正启动安装器之前。

## 3. 信任模型（当前安装包未商业签名）

仓库当前没有购买 Windows 商业代码签名证书，CI 产出的 `lvyu-windows-setup.exe`
没有 Authenticode 签名。运行时用 Windows 自带 `WinVerifyTrust`
（`WINTRUST_ACTION_GENERIC_VERIFY_V2`）区分三种状态：

| 验签结果 | 处理 |
| --- | --- |
| `valid`（`S_OK`，证书链可信、签名完整、未过期） | 允许启动，诊断记为 `trust=authenticode`；同时仍要求官方来源与摘要匹配 |
| `unsigned`（`TRUST_E_NOSIGNATURE` 及旧系统的 `TRUST_E_SUBJECT_FORM_UNKNOWN` / `TRUST_E_PROVIDER_UNKNOWN`） | 仅当来源是官方 GitHub Release HTTPS 地址 **且** 文件摘要等于 GitHub Release API 的 `digest` 时放行，记为 `trust=trusted_source` |
| `invalid`（`TRUST_E_BAD_DIGEST`、证书不受信任 / 过期 / 吊销 / 显式不信任等）或 `unavailable`（调用异常、文件不可读、非 Windows） | 一律失败关闭，`untrustedSignature`，绝不启动 |

- 验签参数：`WTD_UI_NONE`、`WTD_REVOKE_NONE`、`WTD_CACHE_ONLY_URL_RETRIEVAL`，不联网做吊销
  查询，离线或受限网络下不会卡住；仍校验摘要、证书有效期与信任链。
- 摘要锚点来自 `api.github.com` 的 Release `digest`（`sha256:...`）。已实测本仓库 v0.8.2
  的四个资产均带 `digest`，其中 `lvyu-windows-setup.exe` 的摘要可被
  `ReleaseInfo.sha256ForUrl` 读取。若某次发布元数据缺少合法摘要，Windows 在联网下载前
  就拒绝并提示手动打开 Releases，不会退化为「只要 HTTPS 就执行」。
- 因此对**当前未签名安装包**，可执行性的锚点是「GitHub 官方仓库发布 + TLS + GitHub
  计算的 SHA-256」；一旦将来 CI 配置了可信代码签名证书，无需改 Dart 代码，运行时自动
  识别为 `valid` 并记录 `trust=authenticode`。自签名 / 不受信任证书不会通过。
- 这是应用层校验，不替代 SmartScreen 信誉，也不改变首次手动安装时系统可能出现的提示。
- 风险边界：若 GitHub 仓库/发布账号本身被攻破，攻击者可同时替换未签名安装包与摘要。
  这是没有商业签名证书时的固有限制；商业代码签名（以及把私钥放在 CI Secrets/HSM）
  是后续应补的供应链加固。

## 4. 失败提示与残留清理

| 场景 | 控制器失败分类 | 界面提示（中文） | 文件处置 |
| --- | --- | --- | --- |
| 网络中断 / 超时 | `network` | 下载失败：网络连接中断… | 关闭 sink，删除本次 `.part` |
| HTTP 非 200 | `server` | 下载失败：服务器返回异常… | 删除 `.part` |
| 长度不符 / 超长 / 空包 / SHA-256 不符 | `checksum` | 安装包校验失败（内容不完整或被篡改）… | 删除 `.part`；改名后的复检失败也会删除目标 `.exe` |
| 发布缺少合法摘要 | `missingDigest` | 发布信息缺少安装包的校验值…请打开 Releases 手动下载 | 不下载、不落盘 |
| 安装器地址非官方 Release | `untrustedSource` | 安装包来源不受信任…请打开 Releases 手动下载 | 不下载、不落盘 |
| Authenticode 无效 / 不受信任 / 校验不可用 | `untrustedSignature` | 安装包的数字签名无效或不受信任，已停止安装 | 删除已下载的安装包，`hasPendingInstall=false` |
| 安装器进程无法启动 / 桥异常 | `installerUnavailable` | 无法调起系统安装程序，请打开 Releases 手动下载 | 删除安装包，可重新点「下载并安装」 |
| 路径不是本应用临时文件 / 无法读写 | `storage` | 保存安装包失败，请检查存储空间后重试 | 删除残留 |
| 用户取消下载 | `cancelled` | 已取消下载 | 关闭流并删除 `.part`，不启动安装器 |

- 成功启动后安装包保留在临时目录，支持「重新调起安装」（例如用户提前关掉了安装进度窗）；
  下一次开始更新、应用下次更新尝试时会清理旧的 `.exe` 与 `.part`。
- 失败后「继续安装」不会复用已删除的文件；主按钮回到「下载并安装」，重新完整下载校验。
- 与 Android 的隔离：Android 仍走 `ApkInstallBridge` 与 `_promptInstall` 的权限 / 包名 /
  证书分支，文件名 `lvyu-<version>.apk`、`.apk` 清理范围与既有测试保持不变；Windows 的
  新分支不改 Kotlin、Manifest、Gradle。

## 5. 自动化验证与边界

已运行的验证（本机 Windows，Flutter 3.50.1 / Dart 3.14.0）：

- `flutter test` 聚焦更新模块 7 个文件，共 **42 例通过**（日志见 `build/agent15/`，构建产物目录不入库）：
  - `test/core/windows_update_controller_test.dart`：Windows 流式进度、只选 setup.exe、
    缺摘要 / 非法摘要 / 10 种非官方 URL 预检拒绝、摘要不符 / 截断 / 超长 / 空包 / HTTP 503 /
    断网后的清理、取消与重试、安装桥 6 种失败码 / 异常后的清理与重新下载、仅 zip 回退。
  - `test/core/windows_update_bridge_test.dart`：iss 契约与 admin / no-restart 变体推导、
    HRESULT 分类、生产桥的未签名可信来源 / 有效签名 / 无效签名 / 摘要复检 / 路径限定 /
    重启登记失败 / 进程启动异常 / 参数传递；真实 Win32 集成测试（仅 Windows 执行）。
  - `test/core/app_update_controller_test.dart`（8 例）、`test/core/update_checker_test.dart`、
    `test/core/android_update_config_test.dart`：Android 既有行为、竞态与配置契约继续通过。
  - `test/features/windows_update_dialog_test.dart`（3 例）与 `test/features/update_dialog_test.dart`
    （2 例）：Windows 进度 / 取消 / 启动成功文案、验签失败提示与清理、zip 回退不进安装桥；
    Android 原有授权流程保持通过。弹窗测试使用 `TargetPlatformVariant.only(windows)`，
    因此不依赖测试宿主机默认平台。
- **真实 WinVerifyTrust（Dart FFI，不是 mock）**：把系统已签名 DLL 复制到临时目录，
  `S_OK` → `valid`；翻转副本中一个字节 → `invalid`，HRESULT `0x80096010`
  （`TRUST_E_BAD_DIGEST`）；无签名占位 PE → `unsigned`，HRESULT `0x800B0003`；
  不存在的文件 → `unavailable`。
- **真实 RegisterApplicationRestart（Dart FFI）**：Windows 测试进程中返回 `S_OK`（true）。
- **真实分离进程启动**：用一次性探针把无害的标记程序放在临时 `updates/lvyu-windows-setup.exe`，
  生产桥在注入的「未签名」验签结果下走默认的 `Process.start(..., mode: detached,
  runInShell: false)`；探针实际运行并写出收到的参数，恰为策略要求的
  `/SILENT /CURRENTUSER /CLOSEAPPLICATIONS /RESTARTAPPLICATIONS /NORESTART`。
- **iss 编译**：用官方 Inno Setup 6.7.4 的 `ISCC.exe`（临时安装，不进仓库）
  对包含本轮修改的 iss 副本执行 `/DAppVersion=0.8.3`，`Successful compile` 退出码 0。
- **Inno 静默升级 + 自动重启实测**：在本机临时目录用同一份 iss（仅替换 AppId、
  安装目录、应用名以隔离测试）编译 v1.0.0 / v2.0.0 两个安装包与一个调用
  `RegisterApplicationRestart`、打开安装目录内负载文件的 WinForms 探针应用。v1 安装后启动
  旧版（PID 43760，读到 payload-1.0.0）；随后以策略参数
  `/SILENT /CURRENTUSER /CLOSEAPPLICATIONS /RESTARTAPPLICATIONS /NORESTART` 启动 v2：
  安装器约 1.1 秒后退出码 0，旧进程被 Restart Manager 关闭，磁盘 payload 变为
  payload-2.0.0，Windows 自动重启新进程（PID 7928）并记录读到 payload-2.0.0。
  测试安装已用自带卸载器卸载，临时文件已清理。
  （第一次用「只 Sleep、不泵消息」的探针时旧进程无法响应关闭，安装器一直等待；换成带
  顶层窗口与消息循环的 GUI 探针后通过——真实 Flutter 窗口有 Win32 消息循环，符合该前提。）

尚未在本机验证 / 需要 CI 与真机验收：

- 本机没有 Visual Studio C++ 工具链，未构建完整 Flutter Windows release 产物；没有可用的
  0.8.3 已发布版本，也没有做「真实 0.8.3 应用 → 后续版本」的覆盖升级。首次真实升级需在
  CI 产出安装包后，在 Windows 10/11 实机确认：Restart Manager 能关闭真实 Flutter 应用并
  重启为新版、应用数据/模型保留、提取到的安装器在正式 HTTPS 下载下摘要一致。
- 本机对 `api.github.com` 的访问需要绕过 Schannel 吊销检查（`curl --ssl-no-revoke`）；
  应用内 `package:http` 走 Dart TLS，仍需在真实网络验证。Release 资产摘要可在发布后由
  GitHub API 核对。
- Windows 安装包当前无商业 Authenticode 签名，真实发布的验签路径为
  `unsigned → trust=trusted_source`；`valid` 路径仅用系统已签名 DLL 对 FFI 做过实测，
  未对真实签名的本项目安装包端到端实测。未来签名后应重跑并确认真实安装包记录的诊断。
- CI `build-windows` 作业已增加一个 Windows 上运行更新相关测试的步骤，让真实
  WinVerifyTrust / RegisterApplicationRestart 集成测试在干净 runner 上持续执行。

## 6. Windows 端本地 AI 运行时随包支持（与端侧 AI 工程师协作）

端侧伴学模型走独立的 llama.cpp b13465 CPU 运行时（`lib/ai/llama_cpp_ffi.dart`），
不改 sherpa-onnx 的语音识别模型核心，也不与其 `onnxruntime.dll` 混用。本次在
Windows 打包/分发侧补齐以下支持：

- **获取与校验**：`tools/fetch_ai_runtime.py`（仅 Python 标准库）从官方
  `ggml-org/llama.cpp` 的 `b13465` release 下载
  `llama-b13465-bin-win-cpu-x64.zip`（27,690,439 字节，SHA-256
  `0561a1aa8ec8f4ae3417f272be7ff2b9071460ba9e2baefce8b48203cdd33be5`），校验整包后
  只按白名单解压 18 个 DLL（`llama.dll`、`ggml.dll`、`ggml-base.dll`、`libomp.dll`
  与 14 个 `ggml-cpu-*.dll` 微架构变体），逐文件复核大小与 SHA-256，并写入
  `LICENSE-LLVM-OpenMP` 与 `LICENSE-llama.cpp`（MIT）。输出固定在
  `windows/ai_runtime/win-x64/`；目录已完整时直接成功退出不触网，缺失/损坏时从
  `build/ai_runtime_cache/` 中已校验的 zip 重新解出。二进制是否入库由发版负责人决定；
  CI 每次构建前重新获取并校验。
- **CMake 随包分发**：`windows/CMakeLists.txt` 在配置阶段强要求上述四个核心 DLL 与
  至少一个 `ggml-cpu-*.dll`，缺失直接 `FATAL_ERROR`（提示先运行 fetch 脚本），不会
  产出「能编译但不能推理」的安装包。DLL 通过 `install(FILES ...)` 进入
  `${INSTALL_BUNDLE_LIB_DIR}`（即 `lvyu.exe` 同目录）；Flutter 的 Windows 构建默认
  执行 install（`CMAKE_VS_INCLUDE_INSTALL_TO_DEFAULT_BUILD`），`flutter build windows`
  完成后 Release 目录与 `flutter run -d windows` 都能找到 `<exeDir>/llama.dll`。
  许可证原件复制到 `Release/data/licenses/ai/`。
- **CI**：`build-windows` 作业在 `flutter test` 之后、`flutter build windows --release`
  之前执行 `python tools/fetch_ai_runtime.py`；`release` 作业打包 `lvyu-windows.zip`
  后再断言 zip 内含 `llama.dll`、`ggml-base.dll`、`libomp.dll`（原有 sherpa 两项断言保留）。
- **安装包**：`windows/installer/lvyu_setup.iss` 的 `[Files]` 已递归包含整个 Release
  目录，不需要也不应该单独列 DLL；安装版与免安装 zip 因而都携带完整 AI 运行时与许可证。
  覆盖更新时 Restart Manager 也会处理旧进程对 `llama.dll` / `ggml*.dll` 的占用。
- **已做的本地验证**：fetch 脚本幂等二次运行退出 0；移走一个 `ggml-cpu-x64.dll` 后重跑
  从已校验缓存恢复出逐字节相同的文件；在合成 Release 目录中放入真实 18 个 DLL 后
  `tools/verify_windows_bundle.ps1` 退出 0 并报告 `AI runtime present ... 14 ggml-cpu
  backend(s)`；删除 `llama.dll`、删除全部 CPU 变体、把 `ggml.dll` 截短为 100 字节时脚本
  分别以非零退出并给出明确错误；CI 在真实 Windows runner 上重新配置并编译完整工程，
  以验证 `windows/CMakeLists.txt` 的 AI 段安装项和 DLL 随包结果。
- **验证边界**：本机没有 Visual Studio C++ 工具链，未实际执行 `flutter build windows`
  或运行 CMake 的 Ninja/VS 生成器编译；真实 Windows 产物中 DLL 是否齐全由 CI 的
  `Verify Windows bundle` 与 release 打包断言兜底。模型文件不随安装包分发；端侧 AI
  推理质量、后台 isolate 与真实模型运行的证据由端侧 AI 的 `docs/AI.md` 记录。
