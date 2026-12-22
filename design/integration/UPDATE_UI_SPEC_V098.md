# 旅语 Lvyu v0.9.8 · 后台更新下载 UI 规范

> 对应设计稿：[`../preview/index.html#update`](../preview/index.html)（可离线打开）；三语字符串：`../copy/strings_v098.kStrings.json` 的 `update.*`；现有控制器：`lib/core/app_update_controller.dart`。  
> 本文把「后台下载/暂停/继续/续传/恢复/待安装」翻译成 UI 状态、位置、动作与验收点。状态枚举命名是建议，具体以实现 agent 的重构为准，**语义必须一一覆盖**。

---

## 1. 产品定义与原则

- **这里说的「后台」**：下载期间用户可以关掉更新弹窗、切换一级页面、继续学习；应用进程被系统回收或用户主动退出后下载会停止，下次启动恢复未完成任务（`.part` 续传）并从暂停/待安装等状态继续。**不是**系统级常驻通知、也不是关掉应用还偷偷下载。
- 任何时刻用户能看到「哪个版本、在做什么、完成多少、下一步是什么、当前版本是否安全可用」。
- 只有一步主动作最突出；次要动作（取消/稍后/查看原因）不抢主按钮。
- 不虚假完成：下载完成 ≠ 已安装；调用安装器 ≠ 安装成功；失败不责备用户；安全校验类失败不提供绕过。

### 1.1 状态机（UI 语义）

```text
available(发现新版本)
   │ 点「后台下载更新」
   ▼
downloading ──暂停──▶ paused ──继续──▶ downloading
   │                    │
   ├─取消────▶ cancelled（清理 .part + 元数据，toast，回 available）
   ├─网络/服务/存储错误──▶ failed（可重试）
   ▼ 下载+摘要完成
verifying（短暂锁定，不可取消/暂停）
   ├─校验/摘要失败──▶ failed（安全类：不绕过，不自动重试）
   ├─签名/来源/包不匹配──▶ failed
   ▼
readyToInstall（持久化待安装；可「立即安装」或「稍后」保留胶囊）
   │ 立即安装
   ├─ Android 无权限 ─▶ waitingForPermission ─(授权返回)─▶ installing
   ├─ Windows 验签通过 ─▶ installing（调起安装器）
   ▼
installing ─▶ installPrompted（系统安装程序/界面已打开；等待用户完成）
```

**冷启动恢复规则（建议）**

| 持久化状态 | 重启后 UI 状态 | 行为 |
| --- | --- | --- |
| 无任务 / 已取消 / 无安装包 | 不显示胶囊 | 正常启动；更新检查按原逻辑 |
| `downloading` 元数据 + `.part` 存在 | **paused**（不是 downloading） | 胶囊「更新下载已暂停 · xx%」→ 继续/取消；可带 `update.recovered` 提示「上次的更新下载到 xx%，要继续吗？」。禁止冷启动后谎称仍在下载，除非后台任务真的已重新建立连接 |
| `verifying` 时进程被杀 | paused 或重新校验（不算 ready） | 最稳妥：保留文件为 paused，点继续时重新校验；ready 必须经过完整校验后写入 |
| `readyToInstall` | readyToInstall | 胶囊「vX 已准备好，可以安装」；校验文件仍存在且摘要匹配，否则回到可重试失败 |
| `waitingForPermission` | waitingForPermission / paused | 显示「还需允许安装应用」+ 去设置，回到应用后自动继续 |
| `installPrompted` | 可重新展示「安装程序已打开」或若已升级则版本比较自动清除 | 不把旧任务当新版本；如果 App 版本已 ≥ 目标版本，清理任务与临时文件 |
| `failed` | 视产品可选持久化或显示一次 | 不无限重试、不自动重装；风险类保持错误直到用户主动操作 |

`.part` 与元数据要一起保留或清理：取消/放弃后不残留可被误装的半文件；重试支持 Range 续传时校验 ETag/Last-Modified/摘要，续传不合法则从 0 重新下载并在胶囊显示 `正在后台下载 · 0%` 或 `正在重新下载…`（控制器已有 attempt 机制，UI 不假设旧百分比有效）。

---

## 2. 入口与信息架构

| 入口 | 行为 |
| --- | --- |
| 我的 → 检查更新 | 打开更新面板（见 §3）。有活动任务时，条目摘要显示状态（如「正在后台下载 v0.9.8 · 38%」/「已暂停 · 38%」/「v0.9.8 可以安装」），点击打开同一任务面板 |
| 全局更新胶囊（有任务时） | 主体点击 → 打开更新面板；快捷按钮直接触发一个动作（暂停/继续/立即安装/去设置/查看原因）。同一时刻只显示一个胶囊/一条任务 |
| 新版本可用弹窗 | 从旧版本检查更新得到 `newer=true` 时显示。开始下载后关闭此弹窗（或切换为进度视图），由全局胶囊接管 |
| 我的 → 更新内容 | 仍打开完整离线发布说明（`WhatsNewDialog`），与下载状态无关；离线可读 |
| 升级后首次亮点弹窗 | 升级完成后仅一次；里面「查看完整更新说明」指向 `WhatsNewDialog`。与更新胶囊不存在冲突（升级完成后旧任务已结束） |

---

## 3. 「发现新版本」更新面板

设计稿见 `preview/index.html#update` 左侧。尺寸：手机 Dialog/BottomSheet 宽约 358–390、圆角 24–28；桌面最大宽 440–480 居中。内容（从上到下）：

1. **头**：品牌方印 44 + 眉标 `发现新版本`（clay 11.5 / 600 字距 .11em）+ 标题 `v{version} 已可以更新`（衬线 21–22 / 600）；右上关闭 X（34–44 触控，Esc 可关）。
2. **版本路径条**：玉色纸底圆角 12，`当前 v0.9.7 → 最新 v0.9.8`，右侧 `安装包约 86 MB`。大小来自 release 资产 `size`；未知时显示 `安装包大小将在开始下载后显示`。
3. **这一版有什么不同**：三条短亮点（标题+一句说明），不是整篇 Markdown。可使用本包新增的 `v098.h1..h3.title/body`，为控制高度在面板里可只显示短句（见设计稿）。若上线时保留现有 `upgrade.*`（v0.9.6 三项语音/说明/个人页亮点）也可直接复用；两套键不要互相覆盖。完整日志走「查看完整更新说明」。
4. **后台说明条**（浅玉底 primarySoft，圆角 13）：云下载图标 + `旅语会在后台下载；你可以合上弹窗继续学习。退出应用会暂停下载，下次打开可继续。`
5. **操作**：主按钮 Filled/玉色 `后台下载更新`（下载图标，高 44–48，圆角 13–14）；下方一行左 `稍后再说`，右 `查看完整更新说明`（文字链）。若平台/版本不支持应用内下载，走既有降级逻辑（打开 Releases/下载页文案保留）。

**面板在活动任务状态下的显示**：顶部同样版本卡；中间换成大进度区（见 §4 的标题/副文案，字号可提升至 16–20）；同一套动作。若从胶囊打开，可不重复三亮点，直接显示状态、详细信息（已接收/总量、当前阶段）与按钮；底部可折叠「查看完整更新说明」。不要同时弹两个 Dialog。

**关闭后再次检查更新**：`downloading/paused/verifying/readyToInstall/installing/waitingForPermission/installPrompted` 时打开面板显示任务当前态，而不是重新提供一个会重复下载的「后台下载更新」按钮。`failed` 显示错误详情与重试/打开 Releases。`cancelled` 后回 available。

---

## 4. 全局更新胶囊：版式与 8 个状态

### 4.1 位置、尺寸与避让

**手机（宽 < 900，底部导航可见）**

- 贴在底部导航上方 12，左右各 16；为了不和默认停在右下角的阿游浮标（约 64×74，底边距 12+呼吸间隔）重叠，主壳一级页面采用**左侧停靠的紧凑胶囊**：`left: 16`，`right: 16 + 76 = 92`（如屏宽 390 → 宽 282；360 → 252；在 320 小屏建议只显示一行短标题 + 单按钮，不显示副文案/进度条可保留 3px 条）。
- 白/纸 `surfaceRaised`、描边 `line`、圆角 16、最小高 56、左边 3px 语义色条（可用 Container 前景 border，不用阴影）。内部：32–36 图标块 + 主标题（12.5–13，600，最多 2 行）+（中等宽度时）副文案 11 / 一行 + 可选 3px 进度条 + 右侧最多 2 个按钮。按钮最小触控 44：视觉小的按钮用 padding/ConstrainedBox 扩大命中区，或用 `IconButton`。
- 弹层/键盘打开（`viewInsets.bottom > 0`）时隐藏胶囊但下载继续；键盘收起恢复。灯箱流程（如语音权限）同理。
- 独立页面（带返回箭头的二级页，尤其含固定底部操作栏的关卡结算页）：**不覆盖固定 CTA**。两种可接受实现：① 胶囊只在主壳五个一级入口显示，二级页下载继续、进度持久化，返回后看到；② 全局显示但避让底部操作栏与阿游，放在更高位置，且绝不遮挡返回按钮。优先 ①，简单且不与现有 Ayou 障碍登记打架。若产品要求全局可见，需把胶囊作为新的 bottom overlay 障碍登记进 Ayou 的 `bottomReserve` 逻辑与有小键盘/固定底栏的页面。

**桌面/宽屏（≥ 900）**

- 不遮挡左侧栏与阿游：停在内容区左下 `left: sideRailWidth + 24`（侧栏折叠时 `collapsedWidth + 24`），`bottom: 20 + safeBottom`；最大宽 420–460。若在某独立全屏页无侧栏，`left: 24`。
- 背景 surfaceRaised、1px 描边、圆角 16；不要悬浮大卡片遮住表单或主 CTA。关闭后能再打开。

**统一组件结构**

```text
┌─▎[icon 35]  主标题（状态 + 版本/百分比）        [次按钮][主动作] ┐
│            副文案（一句解释/下一步）                              │
│            ━━━━━━━━━━━━━ 3px（仅下载/暂停/待安装可用）              │
└────────────────────────────────────────────────────────────────┘
  ↑3px 语义色条：primary 下载/校验 · warning 暂停/需授权 · success 待安装/已打开 · danger 失败 · line 取消
```

**按钮优先级**：

- 下载中：`暂停` 实心玉色 + `取消` 文字次要（或窄屏只留暂停，取消在面板里）。
- 暂停：`继续` 实心姜黄字/浅姜黄底（warning accentSoft + onAccent 文字；不要用黄色当正文色）+ `取消` 文字。
- 待安装：`立即安装` 实心 success 绿白字 + `稍后` 文字。Windows 与 Android 相同语义。
- 需要权限：`去设置` 浅姜黄实底。打开安装器/已提示：`知道了` 文字。
- 失败：如果可重试 `重试下载` 实心 danger 或玉色主按钮（推荐 danger 仅作条/图标，主按钮仍用玉色避免焦虑；设计稿示意用 danger 可接受，但用 primary 也合规）；`查看原因` 文字打开面板。安全类改为 `打开 Releases` + `查看原因`。
- 取消：无按钮，toast/中性条 2–4 秒消失；再检查更新可见 available。

### 4.2 状态总表

| # | 状态（建议枚举） | 条色 | 图标 | 标题（zh 定稿） | 副文案（zh） | 可执行动作 | 无障碍/备注 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 01 | `downloading` | primary | 下载浪花轻动 | `正在后台下载 v{version} · {pct}%`；总长未知：`正在后台下载 v{version} · 已接收 {received} MB` | `约 {size} MB · 可继续使用旅语`（总长未知可省） | 暂停 · 取消 | 进度条 `value: progress`，百分比文本每秒最多更新 2 次；live region 只在状态切换时播报，不逐 % 打断 |
| 02 | `paused` | warning | 暂停双竖条（静止） | `更新下载已暂停 · {pct}%`；未知总长：`已下载 {received} MB` | `已暂停，随时可以继续。退出应用后，下次打开可继续。`；冷启动恢复可先显示 `上次的更新下载到 {pct}%，要继续吗？` | 继续 · 取消 | 保留进度条显示 38% 但颜色 warning；不可让用户以为后台仍在高速下载 |
| 03 | `verifying` | primary | spinner | `正在校验安装包，请稍候…` | `完整性与来源核对中，请不要关闭旅语。` | 无（短暂锁定） | 不可暂停/取消；进度条可变为不确定态；完成后自动到 ready 或 failed |
| 04 | `readyToInstall` | success | 对勾/封口章 | `v{version} 已准备好，可以安装` | `下载已完成。安装前不会改动当前版本。` | 立即安装 · 稍后 | 稍后只关胶囊/折叠，不删除文件，不清任务；任务可持久化。点立即安装按平台走安装流程 |
| 05 | `waitingForPermission`（Android） | warning | 手机/盾牌 | `还需允许安装应用` | `在系统设置中允许旅语安装应用，返回后会自动继续。` | 去设置 | 从设置返回 App 时重新检查权限；授权则继续安装，拒绝则提供去设置/取消；不无限循环弹权限页 |
| 06 | `installing` / `installPrompted` | primary → success | spinner → 对勾 | `正在打开安装程序…` → `安装程序已打开，按提示完成更新。` | `安装完成后，重新打开旅语即可使用新版。` | `知道了`（关闭胶囊本轮提示即可，不清文件直到应用版本变化或安装流程结束） | Windows 验签后调起 Inno Setup / Android 调起系统安装器；用「已打开」而非「已安装」 |
| 07 | `failed` | danger | 警示三角 | 分类标题（见 §5） | 首行安抚：`更新未完成，当前版本仍可正常使用。` + 详情在面板显示原 `update.failure.*` | 可重试类：`重试下载` + `查看原因`；权限：`去设置`；安全类：`打开 Releases` + `查看原因` | 失败时暂停动效；详情保留诊断但不直接展示堆栈给普通用户；read code 可隐藏 |
| 08 | `cancelled` | 中性 line | × | `更新下载已取消，当前版本不受影响。` | `已清理本次未完成的安装包。想更新时，随时可以重新下载。`（toast 可只显示标题） | 无；2–4 秒自动收起 | 不标红、不读成错误；清理 `.part`+元数据；再打开更新面板回到 available |

**下载中未知总长**：进度条用 indeterminate 动画（或静态 Hatch 纹理），文字必须用 `已接收 {received} MB` 而不是 0%。待有 Content-Length 或恢复后切换确定进度。百分比四舍五入到整数，例如 `((progress)*100).round()`；已接收/总量保留 1 位小数 MB（沿用现有 `_mb`）。

**校验中按钮锁定**：`verifying` 阶段不能暂停或取消；胶囊 UI 不给按钮。若进程退出，重启按 §1 恢复。`installing` 调起系统安装器后自动进 `installPrompted`，无需用户再点一次 Windows；Android 权限不足走 waitingForPermission。

### 4.3 百分比与读屏

- 视觉文本保持「38%」，进度条 `Semantics(value: '38%')` 或 `LinearProgressIndicator(value: ...)`；外层胶囊用一个合并语义节点 `label: '更新状态'` + liveRegion polite。避免每秒多次 announcements：仅在 phase 或 10% 档位变化时更新 liveRegion 文案；视觉仍可平滑更新。
- 暂停/继续按钮要有 44×44 触控区（Material `IconButton` 默认 48 即可），视觉按钮高 31 也要外包命中区；相邻按钮间距 ≥8；文字按钮与主按钮不能只靠颜色区分，要文字本身说明动作。
- 错误用 `assertive` 播报一次标题 + 安抚句；权限指引要读出「在系统设置中允许旅语安装应用…」。
- 所有状态颜色与文案双编码；深色模式用 `malam-jalan-dark`（`AppPalette.dark`）对应变量，warning #E5B55B、success #6ECF9E、danger #EE937B 在深底≥7:1；黑底不使用亮白大块。

---

## 5. 失败分类与文案映射（结合现有 `AppUpdateFailure`）

> 标题与三语取自 JSON `update.failure.*.title`；安抚句 `update.reassurance`；具体原因沿用现有 `lib/core/strings.dart` 的 `update.failure.*`（这些已有三语，不重写、不删诊断）。UI 可组合：标题 + 安抚句 + 具体原因。

| failure 枚举 | 标题 key（新增） | 现有详细说明 key | 主动作 | 说明 |
| --- | --- | --- | --- | --- |
| `network` | `update.failure.network.title` 下载中断了 | `update.failure.network` | 重试下载 | 从 `.part` 续传；若 Range 不可用则从头；百分比回到真实值 |
| `server` | `update.failure.server.title` | `update.failure.server` | 重试下载 | 可稍后 |
| `storage` | `update.failure.storage.title` | `update.failure.storage` | 重试下载 / 查看原因 | 检查可用空间后重试；不循环自动重试 |
| `checksum` | `update.failure.checksum.title` | `update.failure.checksum` | 重试下载 | 删除损坏临时文件后重新下载；可附加打开 Releases |
| `permission` | `update.failure.permission.title` | `update.failure.permission` | 去设置（提供/重试） | Android 权限流程；授权后返回自动继续；拒绝保留解释 |
| `signatureMismatch` | `update.failure.signature.title` | `update.failure.signature` | 打开 Releases | 不重试安装，不绕过；保留旧版学习记录提示按现有说明 |
| `untrustedSignature` | `update.failure.untrustedSignature.title` | `update.failure.untrustedSignature` | 打开 Releases | Windows Authenticode 失败，不绕过 |
| `missingDigest` | `update.failure.missingDigest.title` | `update.failure.missingDigest` | 打开 Releases | 发布元数据缺摘要，应用内更新停止 |
| `untrustedSource` | `update.failure.untrustedSource.title` | `update.failure.untrustedSource` | 打开 Releases | 非官方源，不绕过 |
| `packageMismatch` | `update.failure.package.title` | `update.failure.package` | 打开 Releases | 不重试安装 |
| `notNewer` | `update.failure.notNewer.title` | `update.failure.notNewer` | 重试下载 / 打开 Releases | 可能缓存/元数据异常；不当作安装成功 |
| `installerUnavailable` | `update.failure.installer.title` | `update.failure.installer` | 打开 Releases | 安装器无法启动 |
| `missingAsset` | `update.failure.missingAsset.title` | `update.failure.missingAsset` | 打开 Releases | 非崩溃类提示；保留既有浏览下载能力 |
| `unsupported` | `update.failure.unsupported.title` | `update.failure.unsupported` | 打开下载页 | Web 等平台照旧 |
| `unknown` | `update.failure.unknown.title` | `update.failure.unknown` | 重试下载 / 打开 Releases | 不显示原始 exception 给用户；详情仅日志/诊断面板 |

**安全性原则**：凡是 `signatureMismatch` / `untrustedSignature` / `missingDigest` / `untrustedSource` / `packageMismatch` / `notNewer`，都不提供「忽略校验继续安装」。失败后当前已安装版本必须仍可正常打开与学习，下载临时文件不进入可安装路径。

**检查更新失败（不是下载失败）**：`更新服务暂时没连上` 的现有 key `update.unreachable` 保留意思；可加标题 `这次没连上更新服务` + 正文 + `再试一次` / `打开 Releases`。不要显示为任务失败的红色胶囊，因为没有任务；也不影响离线使用。

---

## 6. 桌面/手机具体交互细节

1. **开始**：点「后台下载更新」→ 按钮立刻进入 loading/disabled，避免双击重复建任务；面板可关闭；胶囊出现「正在后台下载 · 0%」。若首包响应很快失败，胶囊展示失败态而不是闪回 available。
2. **切换一级页面**：胶囊全局显示、进度不断；控制器提升到应用级作用域（类似 `/core/app_scope.dart` 的全局状态或独立 `UpdateScope`），不能挂在单页 State 里随页面 dispose。弹窗只是观察同一 `AppUpdateController`，不再各自 new 一个下载器（现有 `UpdateDialog` `_ownsController` 逻辑需要重构，由实现 agent 处理）。
3. **回到「我的」**：更新条目摘要读取同一状态；避免同时显示「当前版本 v0.9.7」而不提正在下载 v0.9.8 的冲突，可写标题 `检查更新` 副标题 `正在后台下载 v0.9.8 · 38%`；下载完成后 `v0.9.8 已准备好，可以安装`。
4. **暂停/继续**：`暂停` 后当前连接优雅取消但保留 `.part`；状态变 paused 并持久化；`继续` 用 Range 或重新下载；按钮点击期间短暂 disabled，防连点。暂停不是取消，不删文件。
5. **稍后**：`readyToInstall` 时点 `稍后` 只收起当前胶囊呈现为更紧凑一行（或让用户从「我的」进入），不清任务；下次启动仍显示待安装。
6. **取消**：仅 downloading/paused/readyToInstall 且未进入系统安装阶段时可取消；取消后删除 `.part` 与任务，显示中性 toast；取消按钮不放在「立即安装」旁边造成误触，间距≥8，文字弱化。若未来加确认弹窗只针对已下载完成的大包，现阶段不必。
7. **安装**：`readyToInstall` → `立即安装` →（Windows）验签通过调起安装器 → `installPrompted`；（Android）无权限 → `waitingForPermission` → 设置页返回 `onAppResumed` 自动继续 → `installing` → `installPrompted`。App 版本更新后清理任务与临时文件；系统重启后按元数据与版本比较防陈旧提示。
8. **安装器提示关闭**：`知道了` 只关本轮胶囊；如果用户没完成安装又回到 App，仍可在「我的 → 检查更新」看到 `readyToInstall` 或 `安装程序已打开` 并重新调起；不要把文件删除直到应用版本变化或用户取消。
9. **删除/清理**：取消、校验失败重新下载、成功升级后清理 `.part`/旧元数据；任务元数据与状态原子写入，避免半写 JSON 导致启动误判（实现 agent 负责）。

---

## 7. 验收清单（可写入 widget/state 测试）

- [ ] 下载中关闭 UpdateDialog 或切换 5 个一级页面，进度持续递增；重新打开更新面板/我的看到同一状态与同一进度。
- [ ] 下载中点暂停：网络请求停止、保留 `.part` 与百分比，文案切到 paused，继续后从断点恢复或合法重下；不显示 negative/超过 100%。
- [ ] 总长度未知（`totalBytes=0`）时下载中/暂停态文案使用已接收 MB，不显示 `0%` 为完成或 `NaN`。
- [ ] 校验阶段按钮不可点；校验失败不进入 ready；摘要/签名/来源/包不匹配时不出现绕过入口。
- [ ] 下载/校验中杀进程重启：不显示 downloading；显示 paused 或重新校验；ready 仍保留；新版本已是当前版本时清理任务不再提示。
- [ ] Android 权限：拒绝 → 说明与去设置；授权返回自动继续；重复返回不重复弹两个系统请求。
- [ ] Windows 安装器调起成功显示「安装程序已打开」，不显示「已安装完成」；点稍后保留 ready 胶囊；知道了后可在我的再次调起。
- [ ] 取消后 toast 中性，任务与临时文件清理，检查更新回到 available；取消不被记为错误。
- [ ] 300% 字号/窄屏（320 宽）胶囊标题、按钮不溢出，主要动作可点；键盘/底部固定栏不被盖住；Ayou 默认右下角不被遮。
- [ ] 深色主题所有状态颜色与图标清晰；减弱动态效果开启时浪花/spinner 遵循系统或至少不引起不适（进度改用静态文本更新 + 系统 spinner 语义）。
- [ ] 所有新文案三语通过 `context.t` / `context.tn`；无硬编码中文。
