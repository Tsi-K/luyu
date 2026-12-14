# 更新日志

## v0.1.3 — 本机跟读打分、逐句讲解练习与真实配图（2026-12-14）

这一版解决「练口语到底练得怎么样」和「讲解页一张图都没有」两件事：

- **本机跟读打分**：录完一段，16k 单声道 PCM → MFCC（与离线脚本同参）→
  DTW 对齐参考示范音，给出综合分（发音 60% + 完整 22% + 流利 18%）
  和逐音节条。分数只取决于自己，不是模型编的；Windows 与网页旧浏览器保留三档自评兜底。
- **逐句跟读讲解练习**：讲解练习页可以点句子切换范句，跟读评分按这一句匹配
  `assets/content/features/guide_mfcc.json`（188 条参考特征，覆盖讲解 / 对话 / 问答 / 表达）。
- **真实配图**：10 个讲解专题各配一张真实照片，出处与许可逐张写在
  `docs/IMAGE_CREDITS.md`（CC0 / CC BY / CC BY-SA）；讲解练习页顶部直接显示。
- **细节**：iOS / Android 录音改为 16kHz WAV，网页录音走 PCM 通道，
  评分历史取最高分；进度页跟读次数照旧累计。

## v0.1.2 — 情景课接真内容，学习档案与检查更新（2026-12-14）

把「看起来能用」的地方补成「真的能用」：

- **情景课换成真实内容**：首页底栏的「场景课」不再跳模板期的 mock 课程页，
  改为读取 `assets/content/dialogue.json` 的 4 组情景对话，支持搜索、主题与等级筛选，
  点开任意一组进入详情页逐句听示范音。
- **随机问答补上「听一遍」**：18 道题都有 `qa.NNN.q` 示范音（总数增至 188 条），
  听不清时可先听再答。
- **本地学习档案**：我的 → 学习档案，填称呼 / 城市 / 水平即可；只存本机
  （Web 用 localStorage，原生用 shared_preferences），不上传、不需要手机号邮箱。
- **检查更新**：我的 → 检查更新，读取 GitHub Releases 最新版本并与当前构建比较；
  Android / Windows 给出对应安装包直链，网页版提示刷新页面。
- **引导页只出现一次**：完成后写入 `luyu.onboarded.v1`，之后启动直接进主框架。
- 新增依赖 `http`、`shared_preferences`、`url_launcher`。
- 新增 `docs/plans/v0.2.0-follow-scoring.md`：跟读打分的实现方案（本地练习分优先，云端可选）。
- 放开 `AppMeta.version` 单一维护点；`flutter test` 72 个通过。

版本号遵循「框架版用 0.1.x」的约定；内容包与代码同一仓库，发布时一起打 tag。

## v0.1.1 — 手机端可听可说（2026-12-14）

把示范音与跟读从 Web 推到三端：

- 130 条示范音（30 表达 + 46 对话 + 54 讲解）入库，安装包离线可用。
- Android 原生实现：`audioplayers` 播 mp3、`flutter_tts` 兜底、`record` 录音回放；
  录音只写本机临时目录，不上传。
- Web 同步支持逐句点读；详情页新增「听一遍」。
- 桌面版仍为占位实现（0.1.x 的承诺面是 Web + 移动端）。
- 配合 `tools/tts_build.py` 可一条命令重生成全部示范音。

## v0.1.0 — 首个可用框架版（2026-12）

第一个可运行、可下载、可继续补内容的版本。目标读者是来华 / 在马的旅游从业者
（导游、酒店前台、餐厅服务），界面语言中文为主轴，英文 / 马来文为辅助释义。

### 内容

- 课本内容入库：`04_作业文档/APP内容开发.docx` → `content/source/luyu_content.xlsx`
  → `assets/content/*.json`，共 **175 条**：常用表达 30、导览讲解 10 篇 54 句、
  情景对话 4 场景 20 回合（6 组一问多答）、口语任务 31（随机问答 18 / 讲解练习 10 / 行程规划 3）、
  词表 40、游客画像 3。
- 可重复执行的管线：`tools/migrate_docx.py` + `tools/content_build.py`，
  带 `--check` 与逐条校验报告（当前 0 错误 / 69 条翻译待补警告）。
- 三语字段贯通：中文 / 拼音 / 英文 / 马来文；缺译文时界面自动收起对应行，不显示空壳。

### 学习链路

- 首页四板块（常用表达 / 导览讲解 / 情景对话 / 口语闯关）+ 今日任务勾选。
- 板块浏览页与内容详情页：讲解逐句（拼音、译文、生词命中）、对话逐回合（一问多答并列）、表达同类句。
- **口语训练台**（本次新增）：
  - 随机问答：目标时长计时环、开口说、参考答案折叠、6 分制三维自评（内容 / 语言 / 流畅）、下一题。
  - 讲解练习：按讲解稿逐句跟读，计时环 + 自评。
  - 行程规划：从游客画像（人数 / 天数 / 出发城市 / 兴趣 / 预算档位）拼出行程骨架，再口述。
  - 所有页面接入 `FollowReadBar`：示范音（Web 用浏览器 TTS）、录音回放（Web 用 MediaRecorder）、
    三档跟读自评；不支持录音的端会明确提示，不假装录音。
- 学习进度页新增口语统计：练过的题、累计开口时长、自评均分。

### 工程

- Flutter 3.50 / Dart 3.10，零第三方运行时依赖；`flutter analyze` 无问题，61 条测试全绿。
- 设计系统：tokens + 15 个基础组件，明暗双主题，桌面端 420 宽手机框（视口 ≥600 时启用）。
- Web 音频桥：`web/luyu_audio.js`（getUserMedia + MediaRecorder + speechSynthesis），
  通过 `lib/audio/audio_platform_web.dart` 调用；其它端走 `Fake` 实现，接口一致。
- 内容校验：`ContentValidator` 19 类检查 + `ContentReport` 生成完整性报告，CI 跑 `--check`。
- 文档：`docs/DESIGN.md`（设计决策）、`docs/CONTENT.md`（内容契约）、`docs/ASSETS.md`（素材清单）、
  `docs/MATERIALS.md`（待补录音/插画）、`MATERIALS.md`。
- CI：GitHub Actions 跑 analyze + test + build web，并在 windows-latest 出 Windows 包。

### 已知限制

- 无持久化：重启即清空（`shared_preferences` 在路线图）。
- 音频为浏览器 TTS / 录音，Android / iOS 尚未接 `just_audio` 与 `record`，走占位实现。
- 69 条译文、18 条口语参考答（14 条草稿）待教研补；无真实配音。
- iOS 缺 `Runner.xcodeproj`，需执行一次 `flutter create --platforms=ios .`。
