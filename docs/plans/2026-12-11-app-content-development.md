# 旅语 Lvyu · 新内容落地开发计划

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 把 `04_作业文档/APP内容开发.docx` 里的四大板块教学内容，落进已建好的 Flutter 工程：内容变成可校验的结构化 JSON，9 个页面重排为「常用表达 / 导览讲解 / 情景对话 / 口语练习」四条主线，并让跟读录音—回放真正可用（当前环境只能跑 Web）。

**Architecture:** 三层分离。①**内容层** `lib/content/`：JSON 内容包 + 纯 Dart 模型 + 校验器，页面只认模型不认 JSON；②**能力层** `lib/audio/`：录音/播放/示范音定义成三个端口（Port），测试用 Fake，Web 用零依赖的 `dart:js_interop` + 一段 JS 桥接实现，将来换 `record`/`just_audio` 只改一个 `audio_web.dart`；③**页面层** `lib/features/`：现有 9 页改造成 4 板块 + 1 个通用内容详情页 + 3 个口语练习页。内容源是 Excel（用户可离线编辑），构建脚本产出 JSON，Dart 校验器在测试里二次把关。

**Tech Stack:** Flutter 3.50.1 / Dart 3.14.0（SDK 在 `C:\Users\Admin\.flutter-sdk`）；运行时零第三方依赖（现有约束不变）；Web 端录音用浏览器 `MediaRecorder`，示范音用 `speechSynthesis` 占位；内容构建用 Python 3.12 + openpyxl（本机已装）；测试用 `flutter test`。

---

## 0. 阅读约定与基线

**路径约定**：本文所有路径相对仓库根 `中文教材与教学资源/`；所有命令默认在 `lvyu-dev/` 下执行。

**环境准备**（Git Bash；`cmd`/PowerShell 用 `flutter.bat`）：

```bash
export PATH="/c/Users/Admin/.flutter-sdk/flutter/bin:$PATH"
flutter --version    # Flutter 3.50.1 • Dart 3.14.0
```

**徽章含义**（每个 Task 标题后标注）：

| 徽章 | 含义 |
| --- | --- |
| 🟢 | 不依赖任何新素材，现在就能做完并验收 |
| 🟡 | 结构可做，但内容/文案只能填占位，等素材才能验收 |
| 🔴 | 阻塞：缺素材或缺你的决策，动工会返工 |

**已实测的基线**（2026-12-11）：

```bash
cd lvyu-dev && flutter test
# 00:02 +11: All tests passed!
flutter devices
# Windows (desktop) / Chrome (web) / Edge (web) —— 没有 Android 设备、没有 iOS
```

`lvyu-dev/` 现状：`lib/` 33 个 Dart 文件、`test/` 2 个测试文件（11 个用例）、`docs/ASSETS.md` 已有素材命名规范、`MATERIALS.md` 已有采购清单、`pubspec.yaml` 零运行时依赖且 `assets:` 段仍为注释。`flutter analyze` 未见报错。

**测试脚手架约定**：从 Task 2 起会反复用到三个包装器，统一放在 `lvyu-dev/test/support/harness.dart`，不要每个测试各写一份：

| 助手 | 作用 |
| --- | --- |
| `wrapWithContent(Widget child, {required ContentBundle bundle})` | 注入 `ContentScope` + `MaterialApp`（带 `AppTheme`） |
| `wrapWithAudio(Widget child, {RecorderPort? recorder})` | 注入 `AudioScope`，默认 `FakeRecorder` |
| `wrapWithLearning(LearningController controller, Widget child)` | 注入 `AppScope`，用于进度/设置类测试 |

`testBundle` 是 `test/fixtures/content/minimal_bundle.json` 解析出来的 `ContentBundle`，再加 1 个讲解稿、1 个对话场景、1 个行程画像，够覆盖所有形态。

**任务总览**：

| # | 任务 | 徽章 | 预估 |
| --- | --- | --- | --- |
| 1 | 内容契约：schema 常量与 ID 规则 | 🟢 | 20 min |
| 2 | 内容模型：`ContentBundle.fromJson` | 🟢 | 40 min |
| 3 | 校验器（错误级）：重复 ID / 空字段 / 悬空引用 | 🟢 | 40 min |
| 4 | 校验器（警告级）+ 拼音检查 + 完整性报告 | 🟢 | 45 min |
| 5 | 内容源：docx → Excel → JSON 构建管线 | 🟡 | 90 min |
| 6 | 资源声明 + 启动预加载 + 失败降级 | 🟢 | 30 min |
| 7 | 首页四板块入口 | 🟢 | 40 min |
| 8 | 板块页 + 路由 | 🟢 | 45 min |
| 9 | 通用内容详情页（三种形态） | 🟢 | 70 min |
| 10 | 音频端口 + Fake + 状态机 | 🟢 | 50 min |
| 11 | 跟读条 UI（Fake 驱动） | 🟢 | 60 min |
| 12 | Web 录音与示范音（零依赖） | 🟡 | 80 min |
| 13 | 随机问答页 | 🟢 | 50 min |
| 14 | 讲解练习页 | 🟢 | 50 min |
| 15 | 行程推荐页 | 🟢 | 55 min |
| 16 | 进度/设置改造 + 素材缺失降级 | 🟢 | 55 min |
| 17 | 文档与验收 | 🟢 | 40 min |

---

## 1. 资料盘点：有什么、缺什么、谁能补（对应问题 1）

### 1.1 实测条目清单

用 `python-docx` 打开原文件核对：`APP内容开发.docx` 有 142 个段落、3 张表（表1 `5×5`、表2 `6×3`、表3 `5×2`）。逐条数下来：

| 板块 | 子板块 | 条目数 | 形态 | 备注 |
| --- | --- | --- | --- | --- |
| 常用表达 | 礼貌用语 | 12 句 | 单句 | 与大纲一致 |
| | 自我介绍 | 6 句 | 单句，含省略号 | 「我的名字叫…」需补完整例句 |
| | 工作服务 | 12 句 | 单句 | 与大纲一致 |
| 导览讲解 | 景点 | **5 段** | 150–250 字长段 | ⚠️ 大纲写 6 段，实际只有 5 段（表2 共 6 行含表头） |
| | 特产 | 5 段 | 150–230 字长段 | 肉骨茶 / 沙爹 / 娘惹菜 / 猫山王 / 锡器 |
| 情景对话 | 问路 / 支付 / 时间 / 饮食 | 20 组问答 | 一问一答或一问多答，共 **26 条答句** | 含 6 组「一问多答」 |
| 口语练习 | 随机问答 | 18 题 | 只有题干 | 无答案、无难度、无归类 |
| | 讲解练习 | 10 题 | 关键词提示 | 5 景点 + 5 特产，与讲解段落对应 |
| | 行程推荐 | 3 个画像 | 游客自述 | 无参考答案、无评分要点 |

合计 **91 个可学条目**、中文正文 2942 字（实测）。按跟读句切分后，需要示范音约 **116 条**（30 句常用表达 + 46 条对话句 + 约 40 个讲解句）。

### 1.2 结构性缺陷（我可以直接改，不需要你提供素材）

这些是「资料本身写错了」，导入时按统一规则修掉即可，**不占用你的时间，但需要你知情**：

| # | 问题 | 证据 | 处理规则 |
| --- | --- | --- | --- |
| S1 | 表1 第 5 列重复：「工作服务」出现两次、「行程推荐」出现两次 | 表1 行 2、行 5 | 视为 4 板块 × 12 子板块，重复列丢弃 |
| S2 | 章节编号断裂：正文只有「三、常见情景对话」「四、口语练习」，前面两大板块没有「一、二、」 | 提取文本 L70、L121 | 导入时按板块重排编号，原文编号不入库 |
| S3 | 列表编号错乱：问路只有「1、」；支付从无编号直接跳到「5、」；时间只有「1、」；饮食缺「3、」 | L72–L120 | 一律按出现顺序重编 `order`，不信任原文数字 |
| S4 | 「三座城市分别待几天」答案是「吉隆坡两天、亚庇三天」，只答了两座 | L103–L104 | 标为 `answer_incomplete`，等教研补槟城（见 1.3 A4） |
| S5 | 支付第 5 题写「漆器可以便宜点吗」，全文没有漆器，特产里是「锡器」 | L94 vs L67 | 按「锡器」处理，同时在报告里列出待你确认 |
| S6 | 讲解练习的猫山王只有 2 个关键词（「水果之王」「彭亨州」），其余 9 题都是 4–5 个 | L150 | 从讲解段落补足 4 个，补的标 `draft` |
| S7 | 随机问答第 8、9 题把答案写进题干：「（很近）」「（很远）」 | L130–L131 | 拆成 `answerKey.mustInclude`，题干去掉括号 |
| S8 | 讲解段落是「逗号一路到底」的长句，没有句级边界 | 表2 全部 5 段 | 按语义切成 3–4 个跟读句（切分点由我标注，教研可改） |
| S9 | 「我的名字叫…」「您可以叫我……」占位省略号 | L29–L30 | 补成可朗读的完整句（如「我的名字叫阿里」），标注为示例句 |

### 1.3 字段缺口（这才是真正卡住开发的部分）

| # | 缺什么 | 资料现状 | 谁能补 | 阻塞谁 |
| --- | --- | --- | --- | --- |
| A1 | **第 6 段景点讲解** | 只有 5 段 | **你/甲方定**（建议补马六甲，正好呼应游客 B「历史专业」画像） | 内容完整性；不阻塞开发 |
| A2 | **全库拼音（2942 字 / 约 600 个音节）** | 0 条 | **我**：脚本生成（pypinyin）+ 人工校对轻声/变调/多音字 | 跟读显示、生词卡 |
| A3 | **英文释义** | 0 条 | **我**出初稿 → 英语母语者润色 | 三语切换 |
| A4 | **马来语释义** | 0 条 | **只能马来语母语者**（我出的稿不能直接上线） | 🔴 上线（不阻塞开发，可先隐藏 BM 选项） |
| A5 | **随机问答 18 题的参考答案** | 只有题干 | **我**出 draft（标 `draft: true`，学生端不显示）→ 教研审定 | 自评、评分 |
| A6 | **讲解练习 10 题的范例稿 + 时长要求** | 只有关键词 | **我**出 draft + 建议时长（60–90s）→ 教研审 | 讲解练习页 |
| A7 | **行程推荐 3 个画像的参考答案与评分要点** | 只有画像 | **我**出 draft（路线/餐厅/天数分配）→ 教研审 | 行程推荐页 |
| A8 | **难度分级** | 无 | **我**按规则初判（A0 ≤8 字单句 / A1 9–20 字问答 / A2 段落讲解）→ 教研确认 | 筛选、进度 |
| A9 | **生词表** | 现有 33 词是旧 mock，与新内容无关 | **我**从新文本抽（目标 60–80 词）→ 教研审 | 生词卡、小测 |
| A10 | **小测题库** | 现有 20 题是旧 mock | **我**按新内容重出（目标 40 题：听力理解/选词/搭配） | 小测页 |
| A11 | **货币单位** | 「35 元」「13 元人民币/斤」「10 元」混用 | **你拍板**（建议统一 RM，见 1.5） | 对话文案、支付场景 |
| A12 | **术语统一** | 服务台/售票处/前台混用 | **教研**定一张术语表 | 文案一致性 |
| A13 | **游客画像的图片/语音** | 资料写「通过图片、语音等形式提供」 | 见 1.4，**我建议改成结构化画像卡** | 行程推荐页 |

### 1.4 素材缺口，以及两处「资料写了但没法落地」的地方

| # | 素材 | 需要量 | 谁能给 | 状态 |
| --- | --- | --- | --- | --- |
| M1 | 跟读示范音（普通话，男女声各一） | 约 116 条，合计 9–12 分钟 | 专业录音（播音级，需母语审听） | 🔴 没有 |
| M2 | 景点/特产照片 | 10 张（16:9） | 拍摄或正版图库，需授权 | 🔴 没有 |
| M3 | 交互音效（对/错/完成） | 3 条 | 可后补，或先用系统触感替代 | 🟡 可缓 |
| M4 | TTS 方案授权 | — | **你拍板**：浏览器 TTS 占位 vs 商用 TTS（Azure/讯飞） | 🔴 需决策 |
| M5 | 录音权限与隐私文案 | 1 段 | 我写 → 法务按 PDPA 2010 确认 | 🟡 可先写 |

**两处真要命的地方，处理方案如下：**

**（1）讲解练习「根据关键词提示或图片提示内容进行讲解」——图片不存在。**

不要因此停摆。关键词提示已经齐了（10 组，每组 2–5 个词），这本身就是可用的脚手架。方案：**关键词优先，图片作为增强**。做一个 `MediaSlot` 组件：有图显示图 + 关键词浮层；无图时退回「关键词卡 + 现有 `SceneCover` 代码绘制封面」，视觉上不露馅（`SceneCover` 本来就是为占位设计的）。这样 Task 14 不需要等图，图片到位后只改 `media.json` 一行。

**（2）行程推荐「通过图片、语音等形式提供游客画像」——图片和语音都没有。**

建议**改成结构化画像卡**，理由不是「省事」，而是教学上更对：这个任务的训练目标是「理解并满足游客需求」，需要学生抓住的是人数、天数、出发地、兴趣、忌口、预算这 6 个约束；图片和语音反而让信息不可回看、不可对比。卡片形态：顶部一句自述（原文照录）+ 下方 6 个约束 chip + 「重听/朗读」按钮（用浏览器 TTS 读自述，正式版换录音）。**这条需要你点头**（见第 6 节决策 3）。

### 1.5 补充后的内容规范（写进 JSON 的硬约束）

| 维度 | 规范 | 校验方式 |
| --- | --- | --- |
| 拼音 | 带调符号（`nǐ hǎo`），不写数字调；轻声不标（`ma`）；按词空格切分；专名连写首字母大写（`Zhōngguó`）；标点用空格替代 | 校验器：含汉字 → 错误；音节数与汉字数偏差 >1 → 警告 |
| 三语对照 | 每条必须有 `zh`；`pinyin`/`en`/`ms` 允许为空但必须记 `translationStatus: pending` | 警告级，汇总进完整性报告 |
| 难度 | A0：≤8 字单句、可整句跟读；A1：9–20 字、含时间/数字/方位；A2：≥60 字段落、需组织 | 枚举校验 + 字数启发式警告 |
| 参考答案 | `answerKey.mustInclude`（3–6 个必含信息点，字符串数组，用于自动打勾）+ `sampleAnswer`（完整示范）+ `draft` 标记 | `draft: true` 的答案**不出现在学生端** |
| 评分要点 | 三维各 0/1/2 分：内容覆盖（mustInclude 命中率）、语言准确（语法/量词/敬语）、流利度（停顿/语速）。满分 6，4 分通过 | 结构校验：三维必须齐全 |
| 货币 | 统一 **RM（令吉）**，数值存 `priceRm: 35`，展示为 `RM 35`；确需人民币参考时另存 `priceCnyApprox` 并在 UI 标「≈」；对话里的「多少人民币」改为「多少马币」 | 正则扫描「元/人民币/块」→ 报告告警 |
| 编号 | 不信任原文数字，一律按出现顺序生成 `order`（1 起，组内唯一） | 校验器：`order` 重复 → 错误 |
| 溯源 | 每条带 `sourceRef`（如 `docx:L53`），评审能回到原文 | 构建脚本自动写入 |

### 1.6 补充优先级与负责人

| 优先级 | 事项 | 负责人 | 何时要 |
| --- | --- | --- | --- |
| P0 | 拼音、难度、随机问答答案 draft、讲解范例 draft、生词表、题库 | 我 | Task 5 之前 |
| P0 | 马来语翻译 | 马来语母语者 | 上线前（可先隐藏 BM） |
| P1 | 第 6 段景点、货币口径、术语表、漆器/锡器确认 | 你 / 教研 | Task 5 之前给结论 |
| P1 | 英文润色 | 英语母语者 | 上线前 |
| P2 | 示范音 116 条、景点图 10 张、音效 3 条 | 录音棚 / 摄影 / 采购 | Task 12 之后，越早越好 |
| P3 | 语音评测（ASR 打分） | 待定 | 本期不做，只做自评 |

---

## 2. 开发思路（对应问题 2）

### 2.1 九页 → 四板块的映射

| 现有文件 | 处置 | 具体改动 |
| --- | --- | --- |
| `lvyu-dev/lib/features/onboarding/onboarding_page.dart` | **保留，小改** | 岗位从 7 类收敛到资料覆盖的 4 类（导游/讲解员、餐饮服务、酒店前台、零售）；等级 A0/A1/A2 不动 |
| `lvyu-dev/lib/features/shell/app_shell.dart` | **保留** | 4 个 tab 不变：首页 / 学习 / 进度 / 我的 |
| `lvyu-dev/lib/features/home/home_page.dart` | **改造** | 问候与今日任务保留；「场景推荐」整段换成**四板块入口网格**（4 张卡，带条目数与完成度）；续学卡改为指向最近学过的内容条目 |
| `lvyu-dev/lib/features/courses/courses_page.dart` | **改造 → 学习总览** | 双维筛选从「主题 × 等级」改为「板块 × 难度」；搜索保留；列表项从 `Scene` 改为 `ContentItem`；路由 `/courses` 不变（避免深链失效） |
| `lvyu-dev/lib/features/lesson/lesson_page.dart` | **改造 → 通用内容详情页** | 一个页面渲染三种形态：`phraseGroup`（常用表达）、`guideScript`（讲解，段落+关键词+图槽）、`dialogueScene`（一问多答）；保留「目标/表达/生词/小测」骨架，新增**跟读条** |
| `lvyu-dev/lib/features/vocab/vocab_page.dart` | **保留** | 数据源从 `MockData.vocab` 切到 `lexicon.json`；翻牌/收藏/复习队列逻辑不动 |
| `lvyu-dev/lib/features/quiz/quiz_page.dart` | **保留 + 扩展** | 选择题逻辑不动；新增 `openAnswer` 题型（参考答案 + 三维自评），供随机问答复用 |
| `lvyu-dev/lib/features/progress/progress_page.dart` | **改造** | 四项能力条改为四板块完成度；新增跟读次数、录音时长、连续天数 |
| `lvyu-dev/lib/features/profile/profile_page.dart` | **保留** | 只改文案与统计口径 |
| `lvyu-dev/lib/features/settings/settings_page.dart` | **改造** | 新增：拼音显示开关、示范音语速、录音权限说明与「清除我的录音」、内容版本号 |
| `lvyu-dev/lib/data/mock_data.dart` | **废弃（运行时不加载）** | 11 场景 / 33 词 / 20 题搬进 `lvyu-dev/test/fixtures/legacy_content.json` 当回归样例；`MockData` 只留 `roles` 与学习者元信息 |
| `lvyu-dev/lib/data/models.dart` | **拆分** | 旧 `Scene/Vocab/QuizQuestion` 迁到 `lib/content/content_models.dart` 的新模型；`Role` 留下 |

**新增 6 个页面/组件：**

| 文件 | 作用 |
| --- | --- |
| `lvyu-dev/lib/features/boards/board_page.dart` | 板块页：一个板块下的子板块列表（如「情景对话」→ 问路/支付/时间/饮食） |
| `lvyu-dev/lib/features/practice/oral_practice_page.dart` | 口语练习入口：三个 tab（随机问答 / 讲解练习 / 行程推荐） |
| `lvyu-dev/lib/features/practice/random_qa_page.dart` | 随机抽题 → 计时作答 → 参考答案 → 自评 |
| `lvyu-dev/lib/features/practice/guide_practice_page.dart` | 关键词提示 → 计时讲解 → 范例稿 → 自评 |
| `lvyu-dev/lib/features/practice/itinerary_page.dart` | 游客画像卡 → 规划 → 参考路线 → 评分要点 |
| `lvyu-dev/lib/features/follow_read/follow_read_bar.dart` | 跟读条：示范音 / 录音 / 回放 / 自评，可嵌在详情页任意段落 |

### 2.2 跟读录音与回放：四个方案，以及为什么选「端口 + 零依赖 Web」

| 方案 | 依赖 | 本机可验证 | 工作量 | 风险 |
| --- | --- | --- | --- | --- |
| A. `record` + `just_audio` + `flutter_tts` | 5 个直接依赖 + 约 20 个传递依赖 | ❌ 没 Android SDK / 没 Xcode，移动端一行都验不了 | 小 | 装上了却只能证明 web 能用；Android 权限、iOS `Info.plist`、插件注册全在盲区 |
| B. 零依赖 Web（`dart:js_interop` + 一个 JS 文件） | 0 | ✅ Chrome/Edge 立刻可验 | 中（约 250 行） | 只能跑 Web；`MediaRecorder` 在 iOS Safari 输出 mp4，需分支处理 |
| C. 只做 Fake，不接真麦克风 | 0 | ✅ | 小 | 演示时录不了音，「跟读」等于没做 |
| D. 自建平台通道（MethodChannel + 原生代码） | 0（但要写 Java/Swift） | ❌ 同上，且手写 `android/`、缺失 `ios/` 工程 | 大 | 最差选项：三端各写一遍，还验不了 |

**决策：走 B，但先把 A 的接口留出来。**

- 定义三个端口：`SpeechPlayer`（示范音）、`RecorderPort`（录音/回放）、`PermissionGate`。业务代码只依赖端口，`flutter test` 注入 `FakeAudioPort`，测试确定性 100%。
- Web 实现放 `lvyu-dev/lib/audio/platform/audio_web.dart`，通过条件导入 `if (dart.library.js_interop)` 切换；VM 上自动落到 `audio_stub.dart`，所以 `flutter test` 不会因为 `dart:js_interop` 编译失败。
- 真正碰浏览器的只有 `lvyu-dev/web/lvyu_audio.js`（MediaRecorder + `URL.createObjectURL` + `speechSynthesis`），Dart 侧只做一层薄封装。
- **迁移触发条件**（写进 README，免得以后忘）：① 拿到 Android SDK 或 Mac + Xcode；② 需要把录音存到本地文件（Web 只能存 IndexedDB/内存）；③ 需要离线 TTS。满足任一条，就把 `audio_web.dart` 换成 `record`/`just_audio` 适配器 —— 页面代码零改动。
- 示范音的诚实说明：`speechSynthesis` 的 `zh-CN` 音色在 Windows Chrome 上可用，但**达不到对外汉语教学的播音级要求**，只能当「素材到位前的占位」。UI 上要标注「示范音（临时）」，避免被当成成品验收。

录音与回放的实现细节（Task 12 会写全）：

1. `navigator.mediaDevices.getUserMedia({audio: true})` → 需要 `https` 或 `localhost`；`flutter run -d chrome` 是 localhost，可用。首帧要给「为什么需要麦克风」的说明（PDPA 要求）。
2. `MediaRecorder` 收 `dataavailable` 分片，`stop()` 后拼 `Blob` → `URL.createObjectURL` → `Audio` 播放 → **播完必须 `revokeObjectURL`**，否则连续跟读 20 句就漏 20 个 blob（Web 上这是最常见的隐性内存泄漏）。
3. 录音只存在内存（`Uint8List`），本期不落盘；「清除我的录音」= 释放当前 clip + 清空会话列表。
4. 对比回放：示范音 → 我的录音 → 再听示范，支持 0.8× 慢放（`audio.playbackRate`），这是影子跟读的核心交互。

### 2.3 内容数据：docx 怎么变成 JSON，以及怎么防错

```
04_作业文档/APP内容开发.docx        ← 只读语料，不参与构建
        │  tools/migrate_docx.py（一次性，我已跑）
        ▼
lvyu-dev/content/source/lvyu_content.xlsx   ← 唯一编辑入口（Excel/WPS 离线可改）
        │  tools/content_build.py（校验 + 生成）
        ▼
lvyu-dev/assets/content/*.json + lvyu-dev/content/report/content_report.md
        │  flutter test（Dart 校验器二次把关）
        ▼
        运行时 ContentRepository
```

**为什么是 Excel 而不是 CSV 或 Markdown：** 长段讲解里有逗号、引号、换行，CSV 一编辑就串列；Markdown 对非技术编辑者不友好且难做下拉约束。Excel 能冻结表头、做数据验证下拉、按列上色，用户双击就能改，还能「另存为 CSV」进 git。

**工作簿结构**（`lvyu-dev/content/source/lvyu_content.xlsx`，7 个工作表）：

| 工作表 | 粒度 | 关键列 |
| --- | --- | --- |
| `00_说明` | — | 填写规则、字段字典、校验状态、版本号 |
| `01_常用表达` | 一行一句 | `group_id, order, zh, pinyin, en, ms, level, source_ref` |
| `02_导览讲解` | 一行一个跟读句 | `script_id, kind, city, paragraph_order, zh, pinyin, en, ms, level` |
| `03_情景对话` | 一行一句（问或答） | `scene_id, exchange_id, role(prompt/answer), order, zh, pinyin, en, ms` |
| `04_口语练习` | 一行一题 | `task_id, type, prompt_zh, sample_answer, must_include, target_sec, level` |
| `05_游客画像` | 一行一画像 | `profile_id, days, pax, start_city, interests, diet, budget, sample_route` |
| `06_词表` | 一行一词 | `vocab_id, zh, pinyin, pos, en, ms, example_zh, ref_id` |

**防错六条**（每条都对应一个具体机制，不是口号）：

1. **ID 不允许手填**：`id` 由构建脚本按「前缀 + 分组 + 两位序号」生成，Excel 里那一列是灰色只读。改文案不会断链，改分组才会。
2. **枚举用下拉**：`level`（A0/A1/A2）、`board`、`dialogTopic`、`kind` 四列设数据验证，只能选不能打字，选错立刻红框。
3. **必填列上色**：`zh` 列淡黄底 + 批注写明「必填，中文原文」。空值不阻塞保存，但构建会失败。
4. **构建即报错，精确到单元格**：`tools/content_build.py` 发现空值/重复 ID/悬空引用时 `exit 1`，输出 `03_情景对话 第 12 行 C 列 answer_zh 为空`，不产出半成品 JSON。
5. **Dart 侧二次校验**：即使有人绕过脚本手改 JSON，`test/content/contract_test.dart` 也会红。这是 CI 门槛，也是「内容即代码」的落点。
6. **一次提交一件事**：改内容只提交 `.xlsx` + 生成的 `assets/content/*.json` + `content_report.md`，三者同 commit，diff 可读。

**谁能离线编辑**：

| 角色 | 能改什么 | 用什么 | 不需要装什么 |
| --- | --- | --- | --- |
| 你 / 教研 | 中文原文、难度、参考答案、评分要点 | Excel / WPS / LibreOffice | 不需要 Flutter、不需要 Python |
| 我 | 结构、拼音、校验规则、构建脚本 | 脚本 + git | — |
| 马来语母语者 | **只填 `ms` 列**（我给一张只含待译行的子表，避免误改结构） | Excel | 同上 |
| 英语润色 | **只填 `en` 列** | Excel | 同上 |

**JSON 产物**（`lvyu-dev/assets/content/`）：`manifest.json`（版本 + 模块清单）+ `expressions.json` + `guide.json` + `dialogue.json` + `oral.json` + `lexicon.json` + `media.json`。素材路径单独放 `media.json`（`{"audio": {"<itemId>": "assets/audio/..."}, "images": {...}}`），这样**录音棚交一批音频，只改一个文件就能点亮**，不用碰内容 JSON。

单条数据长这样（`expressions.json` 片段）：

```json
{
  "schemaVersion": 1,
  "groups": [
    {
      "id": "exp.polite",
      "board": "expressions",
      "title": { "zh": "礼貌用语", "en": "Politeness", "ms": "Sopan santun" },
      "level": "A0",
      "order": 1,
      "items": [
        {
          "id": "exp.polite.01",
          "order": 1,
          "zh": "你好",
          "pinyin": "nǐ hǎo",
          "en": "Hello",
          "ms": "Helo",
          "level": "A0",
          "translationStatus": "ready",
          "sourceRef": "docx:L16"
        }
      ]
    }
  ]
}
```

对话的「一问多答」用 `answers` 数组承载，天然支持资料里的 6 组多答：

```json
{
  "id": "dlg.directions.01",
  "prompt": { "zh": "请问去双子塔怎么走？", "pinyin": "qǐng wèn qù shuāng zǐ tǎ zěn me zǒu" },
  "answers": [
    { "id": "dlg.directions.01.a1", "zh": "沿着这条路一直走，在第二个路口右转就到了。", "pinyin": "…" }
  ]
}
```

### 2.4 里程碑

| 里程碑 | 内容 | 时间 | 依赖 |
| --- | --- | --- | --- |
| M0 | 内容契约 + 模型 + 校验器（Task 1–4） | 12-11 → 12-12 | 无 |
| M1 | 内容源与构建管线，首版 JSON 落地（Task 5–6） | 12-13 → 12-14 | M0；中文结构由我生成 |
| M2 | 四板块导航与详情页（Task 7–9） | 12-15 → 12-17 | M1（JSON 在，字段可空） |
| M3 | 跟读录音闭环（Task 10–12） | 12-18 → 12-20 | M2；麦克风权限手测 |
| M4 | 口语练习三页 + 进度/设置（Task 13–16） | 12-21 → 12-23 | M2；答案 draft 由我出 |
| M5 | 内容与素材补齐后复验（拼音校对、BM 翻译、116 条音频、10 张图） | 等你 | 🔴 外部 |
| M6 | 持久化（进度、录音、收藏）与上架准备 | 待定 | 需插件决策 |

---

## 3. 任务分解

> 每个 Task 的 Step 都是 2–5 分钟能做完的一个动作。命令在 `lvyu-dev/` 下执行，输出为实测或按当前代码可推得的形态。

### Task 1：内容契约（schema 常量与 ID 规则） 🟢

**为什么**：先把「合法的内容长什么样」写成代码，后面所有模型、校验、构建脚本都引用它，避免三处各写一份规则。

**Files:**
- Create: `lvyu-dev/lib/content/content_schema.dart`
- Test: `lvyu-dev/test/content/schema_test.dart`

**Step 1：写失败的测试（3 min）**

```dart
// lvyu-dev/test/content/schema_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/content/content_schema.dart';

void main() {
  test('id 规则接受四类合法 id，拒绝中文与大写', () {
    expect(ContentSchema.isValidId('exp.polite.01'), isTrue);
    expect(ContentSchema.isValidId('gd.klcc.p1'), isTrue);
    expect(ContentSchema.isValidId('dlg.directions.01.a1'), isTrue);
    expect(ContentSchema.isValidId('itin.a'), isTrue);
    expect(ContentSchema.isValidId('礼貌用语'), isFalse);
    expect(ContentSchema.isValidId('Exp.Polite.01'), isFalse);
  });

  test('难度枚举只有三档', () {
    expect(ContentSchema.levels, <String>{'A0', 'A1', 'A2'});
  });
}
```

**Step 2：跑一次，确认红灯（2 min）**

Run: `flutter test test/content/schema_test.dart`
Expected: 编译失败 `Error: Couldn't resolve the package 'lvyu' ... content_schema.dart`（文件还不存在）

**Step 3：写最小实现（4 min）**

```dart
// lvyu-dev/lib/content/content_schema.dart
/// 内容契约：所有内容层代码只认这里的常量。
class ContentSchema {
  ContentSchema._();

  static const int version = 1;

  static const Set<String> levels = <String>{'A0', 'A1', 'A2'};
  static const Set<String> boardIds = <String>{
    'expressions', 'guide', 'dialogue', 'oral',
  };
  static const Set<String> dialogueTopics = <String>{
    'directions', 'payment', 'time', 'food',
  };
  static const Set<String> guideKinds = <String>{'attraction', 'specialty'};

  /// 允许的前缀：exp 常用表达 / gd 讲解 / dlg 对话 / qa 随机问答
  /// gp 讲解练习 / itin 行程 / vocab 词条
  static final RegExp _id = RegExp(
    r'^(exp|gd|dlg|qa|gp|itin|vocab)\.[a-z0-9_]+(\.[a-z0-9_]+)*$',
  );

  /// 音频路径必须落在 assets/audio 下，扩展名只允许 mp3/m4a。
  static final RegExp audioPath = RegExp(
    r'^assets/audio/[a-z0-9_/]+\.(mp3|m4a)$',
  );

  static bool isValidId(String value) => _id.hasMatch(value);
}

/// 四大板块。全部页面与统计都以它为主键，不用字符串到处传。
enum BoardId { expressions, guide, dialogue, oral }

extension BoardIdX on BoardId {
  String get l10nKey => 'board.${name}';
}

class ContentFormatException implements Exception {
  const ContentFormatException(this.path, this.message);
  final String path;
  final String message;
  @override
  String toString() => 'ContentFormatException($path): $message';
}
```

**Step 4：跑绿（2 min）**

Run: `flutter test test/content/schema_test.dart -r expanded`
Expected: `+2: All tests passed!`

**Step 5：提交（1 min）**

```bash
git add lib/content/content_schema.dart test/content/schema_test.dart
git commit -m "feat(content): 内容契约与 ID/难度枚举，作为模型与校验器的唯一来源"
```

---

### Task 2：内容模型与 `ContentBundle.fromJson` 🟢

**为什么**：页面要的是强类型对象；解析失败要能指出「哪个文件、哪个字段」，而不是一句 `type 'Null' is not a subtype`。

**Files:**
- Create: `lvyu-dev/lib/content/content_models.dart`
- Create: `lvyu-dev/test/fixtures/content/minimal_bundle.json`
- Create: `lvyu-dev/test/support/harness.dart`（`item()` / `groupWith()` / `buildBundle()` / `guideTask()` 四个构造助手，后面每个测试都用）
- Test: `lvyu-dev/test/content/models_test.dart`

**Step 1：写 fixture（4 min）**

`lvyu-dev/test/fixtures/content/minimal_bundle.json` 只需覆盖每种形态一条，字段与 2.3 节一致（`manifest` 不必放进来，这里直接测单模块）：

```json
{
  "schemaVersion": 1,
  "groups": [
    {
      "id": "exp.polite",
      "board": "expressions",
      "title": { "zh": "礼貌用语", "en": "Politeness", "ms": "Sopan santun" },
      "level": "A0",
      "order": 1,
      "items": [
        { "id": "exp.polite.01", "order": 1, "zh": "你好", "pinyin": "nǐ hǎo",
          "en": "Hello", "ms": "Helo", "level": "A0" }
      ]
    }
  ]
}
```

**Step 2：写失败的测试（5 min）**

```dart
// lvyu-dev/test/content/models_test.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/content/content_models.dart';

Map<String, dynamic> _fixture() => jsonDecode(
      File('test/fixtures/content/minimal_bundle.json').readAsStringSync(),
    ) as Map<String, dynamic>;

void main() {
  test('解析常用表达分组与条目', () {
    final ExpressionModule module = ExpressionModule.fromJson(_fixture());
    expect(module.groups, hasLength(1));
    expect(module.groups.first.items.first.zh, '你好');
    expect(module.groups.first.items.first.pinyin, 'nǐ hǎo');
  });

  test('字段缺失时抛 ContentFormatException 并带上路径', () {
    final Map<String, dynamic> json = _fixture();
    (json['groups'] as List<dynamic>)[0]['items'][0].remove('zh');
    expect(
      () => ExpressionModule.fromJson(json),
      throwsA(isA<ContentFormatException>()
          .having((ContentFormatException e) => e.path, 'path',
              contains('items[0].zh'))),
    );
  });
}
```

**Step 3：跑一次，确认红灯（2 min）**

Run: `flutter test test/content/models_test.dart`
Expected: 编译失败（`content_models.dart` 不存在）

**Step 4：写模型（10 min）**

`lvyu-dev/lib/content/content_models.dart` 的骨架（字段与 JSON 一一对应，全部 `final`，构造函数 `const` 以便测试与缓存）：

```dart
import 'content_schema.dart';

/// 三语文本。允许 en/ms 为空（未翻译），但 zh 必填。
class L10n {
  const L10n({required this.zh, this.pinyin = '', this.en = '', this.ms = ''});
  final String zh;
  final String pinyin;
  final String en;
  final String ms;

  factory L10n.fromJson(Map<String, dynamic> json, String path) {
    final Object? zh = json['zh'];
    if (zh is! String || zh.trim().isEmpty) {
      throw ContentFormatException('$path.zh', '中文原文不能为空');
    }
    return L10n(
      zh: zh,
      pinyin: json['pinyin'] as String? ?? '',
      en: json['en'] as String? ?? '',
      ms: json['ms'] as String? ?? '',
    );
  }

  bool get hasTranslation => en.isNotEmpty && ms.isNotEmpty;
}

class ContentItem {
  const ContentItem({
    required this.id,
    required this.order,
    required this.text,
    required this.level,
    this.sourceRef = '',
  });
  final String id;
  final int order;
  final L10n text;
  final String level;
  final String sourceRef;
}

class ExpressionGroup {
  const ExpressionGroup({
    required this.id,
    required this.title,
    required this.level,
    required this.order,
    required this.items,
  });
  final String id;
  final L10n title;
  final String level;
  final int order;
  final List<ContentItem> items;
}

class ExpressionModule {
  const ExpressionModule({required this.groups});
  final List<ExpressionGroup> groups;
  factory ExpressionModule.fromJson(Map<String, dynamic> json) { /* 逐层解析，路径按 groups[$i].items[$j] 拼接 */ }
}
```

同文件继续放 `GuideScript`（`paragraphs: List<ContentItem>` + `keywords` + `city` + `kind` + `cover`）、`DialogueScene`（`exchanges: List<Exchange>`，`Exchange.answers: List<Answer>`）、`OralModule`（`randomQuestions: List<RandomQuestion>` / `guideTasks: List<GuideTask>` / `itineraryTasks: List<ItineraryTask>`）、`GuideTask`（`scriptId` 外键 + `keywords` + `targetSec`）、`ContentBundle`（聚合 + `allItems` + 按 id 索引的 `Map<String, ContentItem> byId` + `List<ContentItem> itemsOf(BoardId)`）。

**Step 5：跑绿（2 min）**

Run: `flutter test test/content/models_test.dart -r expanded`
Expected: `+2: All tests passed!`

**Step 6：提交（1 min）**

```bash
git add lib/content/content_models.dart test/fixtures/content/minimal_bundle.json test/content/models_test.dart
git commit -m "feat(content): 内容模型与 JSON 解析，字段缺失可定位到具体路径"
```

---

### Task 3：校验器（错误级） 🟢

**为什么**：内容错一次，学生就看到一次错。把「重复 ID、空原文、悬空引用、答案越界」变成测试红灯，比人工肉眼靠谱。

**Files:**
- Create: `lvyu-dev/lib/content/content_validator.dart`
- Test: `lvyu-dev/test/content/validator_errors_test.dart`

**Step 1：先定 issue 结构（2 min）**

```dart
// lvyu-dev/lib/content/content_validator.dart（片段）
enum IssueSeverity { error, warning }

class ContentIssue {
  const ContentIssue({
    required this.severity,
    required this.code,
    required this.path,
    required this.message,
  });
  final IssueSeverity severity;
  final String code;   // duplicate_id / empty_zh / dangling_ref ...
  final String path;   // expressions.groups[0].items[1].id
  final String message;
}
```

**Step 2：写失败的测试（6 min）**

```dart
// lvyu-dev/test/content/validator_errors_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/content/content_validator.dart';

void main() {
  test('重复 id 报错并定位到第二个', () {
    final ContentBundle bundle = buildBundle(
      expressions: <ExpressionGroup>[
        groupWith(<ContentItem>[item('exp.polite.01'), item('exp.polite.01')]),
      ],
    );
    final List<ContentIssue> issues = ContentValidator.validate(bundle);
    final ContentIssue issue =
        issues.firstWhere((ContentIssue i) => i.code == 'duplicate_id');
    expect(issue.severity, IssueSeverity.error);
    expect(issue.path, contains('items[1]'));
  });

  test('讲解练习引用不存在的讲解稿 → dangling_ref', () {
    final ContentBundle bundle = buildBundle(
      guideTasks: <GuideTask>[guideTask(scriptId: 'gd.not_exist')],
    );
    expect(
      ContentValidator.validate(bundle)
          .map((ContentIssue i) => i.code),
      contains('dangling_ref'),
    );
  });

  test('空中文原文是错误，空译文只是警告', () {
    final ContentBundle bundle = buildBundle(
      expressions: <ExpressionGroup>[
        groupWith(<ContentItem>[item('exp.polite.01', zh: '你好', en: '')]),
      ],
    );
    final List<ContentIssue> issues = ContentValidator.validate(bundle);
    expect(issues.any((ContentIssue i) => i.code == 'empty_zh'), isFalse);
    expect(issues.any((ContentIssue i) => i.code == 'missing_translation'), isTrue);
  });
}
```

**Step 3：跑一次，确认红灯（2 min）**

Run: `flutter test test/content/validator_errors_test.dart`
Expected: 编译失败（`ContentValidator` 未定义）

**Step 4：实现五条错误规则（10 min）**

```dart
static List<ContentIssue> validate(ContentBundle bundle) {
  final List<ContentIssue> issues = <ContentIssue>[];
  final Map<String, String> seen = <String, String>{}; // id -> 首次出现的 path

  void checkId(String id, String path) {
    if (!ContentSchema.isValidId(id)) {
      issues.add(ContentIssue(
        severity: IssueSeverity.error, code: 'bad_id', path: path,
        message: 'id "$id" 不符合命名规则',
      ));
    }
    final String? first = seen[id];
    if (first != null) {
      issues.add(ContentIssue(
        severity: IssueSeverity.error, code: 'duplicate_id', path: path,
        message: '与 $first 重复',
      ));
    } else {
      seen[id] = path;
    }
  }
  // 规则 1：id 合规 + 全局唯一（checkId 同时管两条）
  // 规则 2：zh 为空 → empty_zh
  // 规则 3：en/ms 为空 → missing_translation（warning）
  // 规则 4：引用型字段 → dangling_ref（guideTask.scriptId、vocab.refId、itinerary.sampleRoute 里的 id）
  // 规则 5：answerIndex 越界、exchanges 为空、title 在组内重复 → 各自 code
  return issues;
}
```

**Step 5：跑绿（2 min）**

Run: `flutter test test/content/validator_errors_test.dart -r expanded`
Expected: `+3: All tests passed!`

**Step 6：提交（1 min）**

```bash
git add lib/content/content_validator.dart test/content/validator_errors_test.dart
git commit -m "feat(content): 校验器错误级规则（重复ID/空原文/悬空引用/越界）"
```

---

### Task 4：校验器（警告级）+ 拼音检查 + 完整性报告 🟢

**为什么**：缺翻译、缺拼音、缺音频不该让构建崩，但必须让人看见「还差多少」。这份报告就是 M5 的验收单。

**Files:**
- Create: `lvyu-dev/lib/content/pinyin_check.dart`
- Create: `lvyu-dev/lib/content/content_report.dart`
- Modify: `lvyu-dev/lib/content/content_validator.dart`
- Test: `lvyu-dev/test/content/completeness_test.dart`

**Step 1：写失败的测试（5 min）**

```dart
test('拼音里混入汉字 → warning pinyin_has_hanzi', () {
  expect(PinyinCheck.issuesFor('ni3 hao3 你好'), isNotEmpty);
  expect(PinyinCheck.issuesFor('nǐ hǎo'), isEmpty);
});

test('音节数与汉字数偏差大于 1 → warning pinyin_syllable_mismatch', () {
  expect(PinyinCheck.issuesFor('nǐ hǎo'), isEmpty);          // 2 字 2 音节
  expect(PinyinCheck.issuesFor('nǐ'), isNotEmpty);           // 2 字 1 音节
});

test('报告统计缺失项', () {
  final String md = ContentReport.markdown(issues, bundle);
  expect(md, contains('缺少拼音'));
  expect(md, contains('缺少马来语'));
  expect(md, contains('缺少音频'));
});
```

**Step 2：跑一次，确认红灯（2 min）**

Run: `flutter test test/content/completeness_test.dart`
Expected: 编译失败（`PinyinCheck` 未定义）

**Step 3：实现拼音检查（6 min）**

```dart
// lvyu-dev/lib/content/pinyin_check.dart
class PinyinCheck {
  static final RegExp _hanzi = RegExp(r'[\u4e00-\u9fff]');
  /// 带调符号的元音 + 普通拼音字母，都是合法字符
  static final RegExp _legal = RegExp(r"^[a-zA-Zāáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜüńňǹ\s'·]+$");

  static List<String> issuesFor(String pinyin) {
    final List<String> issues = <String>[];
    if (pinyin.isEmpty) return issues;
    if (_hanzi.hasMatch(pinyin)) issues.add('pinyin_has_hanzi');
    if (!_legal.hasMatch(pinyin)) issues.add('pinyin_illegal_char');
    return issues;
  }

  static int syllableCount(String pinyin) =>
      pinyin.trim().split(RegExp(r'\s+')).where((String s) => s.isNotEmpty).length;
}
```

调用点再比对 `hanziCount(text.zh)` 与 `syllableCount(text.pinyin)`，偏差 >1 记 `pinyin_syllable_mismatch`（警告，不拦构建：数字、专名、儿化会天然不一致）。

**Step 4：实现报告（6 min）**

`ContentReport.markdown(...)` 输出四段：总览（条目数/错误数/警告数）、按类型分组的缺失统计（拼音 N 条、英文 N 条、马来语 N 条、音频 N 条、图片 N 条）、错误明细表（路径 + 说明）、以及「下一步谁做什么」清单（直接引用 1.6 的优先级表）。

**Step 5：跑绿 + 看报告（3 min）**

Run: `flutter test test/content/completeness_test.dart -r expanded`
Expected: `+3: All tests passed!`

**Step 6：提交（1 min）**

```bash
git add lib/content/pinyin_check.dart lib/content/content_report.dart lib/content/content_validator.dart test/content/completeness_test.dart
git commit -m "feat(content): 警告级校验、拼音检查与内容完整性报告"
```

---

### Task 5：内容源与构建管线（docx → Excel → JSON） 🟡

**为什么**：这是整条链子的咽喉。你后续所有改内容都在这张 Excel 上做，所以它的列、校验、报错信息必须先立住。

> 🟡 说明：结构、脚本、JSON 骨架今天就能完成；`en`/`ms`/拼音/答案会以「空值 + draft」落地，等素材与审校才算完成。

**Files:**
- Create: `lvyu-dev/tools/migrate_docx.py`（一次性）
- Create: `lvyu-dev/tools/content_build.py`
- Create: `lvyu-dev/content/source/lvyu_content.xlsx`（脚本产物，入库）
- Create: `lvyu-dev/content/source/README.md`
- Create: `lvyu-dev/content/report/content_report.md`（脚本产物，入库）
- Create: `lvyu-dev/assets/content/manifest.json` 等 7 个 JSON（脚本产物，入库）
- Modify: `lvyu-dev/pubspec.yaml`（声明 `assets/content/`，见 Task 6）

**Step 1：写迁移脚本的骨架（8 min）**

`lvyu-dev/tools/migrate_docx.py` 只做三件事：用 `python-docx` 读 3 张表与 142 个段落 → 按「板块/子板块/条目」切分 → 写入 7 个工作表的行。关键点：

- 段落切分靠状态机：遇到 `（1）礼貌用语`、`（2）自我介绍`、`支付`、`（3）时间` 这类标题行就切组；标题识别用「短行 + 命中已知子板块名」，不靠编号（原文编号是坏的）。
- 每条带 `source_ref`：写 `docx:L53` 这种行号，评审能回去对照。
- 讲解段落原样入库为**一个** `paragraph`，句级切分留给 Step 3 的人工标注列 `split_after`（默认空，我先按语义填）。

**Step 2：跑迁移，生成工作簿（5 min）**

Run: `python tools/migrate_docx.py --src "../04_作业文档/APP内容开发.docx" --out content/source/lvyu_content.xlsx`
Expected:

```
读取段落 142 / 表格 3
01_常用表达   30 行
02_导览讲解   10 段（5 景点 + 5 特产）
03_情景对话   46 行（20 问 + 26 答）
04_口语练习   28 行（18 随机问答 + 10 讲解任务）
05_游客画像   3 行
06_词表       0 行（待抽取）
已写入 content/source/lvyu_content.xlsx
```

**Step 3：给工作簿加防错（10 min）**

用 openpyxl 加：表头冻结（`freeze_panes = "A2"`）、列宽、必填列淡黄底、`level/board/kind` 三列 `DataValidation` 下拉、`00_说明` 表写字段字典与填写规则、`id` 列灰色只读提示（`.protection` + 批注）。

**Step 4：写构建脚本（12 min）**

`lvyu-dev/tools/content_build.py`：读 xlsx → 生成 id（不读 id 列）→ 组装 7 个 JSON → 跑 12 条结构校验（空值、重复、引用、路径、枚举、货币词扫描）→ 写 `content/report/content_report.md` → 任一错误 `sys.exit(1)`。

**Step 5：先让它失败一次，确认报错可读（3 min）**

Run: `python tools/content_build.py`
Expected（故意留空的马来语列不拦，留空的 `zh` 要拦）:

```
✗ 03_情景对话 第 12 行 C 列 zh 为空
✗ 04_口语练习 第 7 行 G 列 must_include 为空
共 2 处错误，未生成 JSON
```

**Step 6：补齐中文列后重跑（5 min）**

Run: `python tools/content_build.py`
Expected:

```
校验通过：0 错误 / 约 300 条警告
  缺拼音 91 条 ｜ 缺英文 91 条 ｜ 缺马来语 91 条 ｜ 缺音频 116 条（按跟读句计）
写出 assets/content/manifest.json …
写出 content/report/content_report.md
（具体数字以实际构建输出为准；这里只保证形态一致）
```

**Step 7：提交（2 min）**

```bash
git add tools/migrate_docx.py tools/content_build.py content/ assets/content/
git commit -m "feat(content): docx 迁移为可离线编辑的 Excel，并构建出首版结构化 JSON"
```

---

### Task 6：资源声明 + 启动预加载 + 失败降级 🟢

**为什么**：JSON 在 `assets/` 里，不声明就不会被打包；加载失败要有可读的界面，不能白屏。

**Files:**
- Modify: `lvyu-dev/pubspec.yaml`
- Create: `lvyu-dev/lib/content/content_repository.dart`
- Create: `lvyu-dev/lib/content/content_scope.dart`
- Modify: `lvyu-dev/lib/app.dart`
- Create: `lvyu-dev/lib/features/content_error/content_error_page.dart`
- Test: `lvyu-dev/test/content/repository_asset_test.dart`

**Step 1：声明资源（2 min）**

`pubspec.yaml` 的 `flutter:` 段加：

```yaml
  assets:
    - assets/content/
```

（`assets/audio/`、`assets/images/` 等真正有文件时再加，避免空目录报错。）

**Step 2：写失败的测试（4 min）**

```dart
// lvyu-dev/test/content/repository_asset_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('能从真实资源包读出 manifest 与四个模块', () async {
    final ContentRepository repo = ContentRepository();
    final ContentBundle bundle = await repo.load();
    expect(bundle.schemaVersion, ContentSchema.version);
    expect(bundle.expressionGroups, isNotEmpty);
    expect(bundle.dialogueScenes, hasLength(4));
    expect(ContentValidator.validate(bundle)
        .where((ContentIssue i) => i.severity == IssueSeverity.error), isEmpty);
  });
}
```

**Step 3：跑一次，确认红灯（3 min）**

Run: `flutter test test/content/repository_asset_test.dart`
Expected: `Unable to load asset: "assets/content/manifest.json"`（Task 5 若未跑过）

**Step 4：实现仓库（8 min）**

```dart
class ContentRepository {
  ContentRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;
  final AssetBundle _bundle;
  ContentBundle? _cache;

  Future<ContentBundle> load() async {
    final ContentBundle? cached = _cache;
    if (cached != null) return cached;
    final Map<String, dynamic> manifest = await _readJson('assets/content/manifest.json');
    // 按 manifest.modules 逐个读取，再 join media.json
    return _cache = ContentBundle.fromManifest(manifest, modules: loaded, media: media);
  }

  Future<Map<String, dynamic>> _readJson(String path) async {
    final String raw = await _bundle.loadString(path);
    return jsonDecode(raw) as Map<String, dynamic>;
  }
}
```

**Step 5：接进 app 启动（6 min）**

`lvyu-dev/lib/app.dart` 用 `FutureBuilder<ContentBundle>` 包住 `MaterialApp`，三态：加载中（现有 `AppLoading`）、失败（`ContentErrorPage`：说明 + 重试 + 「查看内容检查方法」）、成功（注入 `ContentScope` 后进 shell）。`ContentScope` 仿现有 `AppScope` 的 `InheritedWidget` 写法。

**Step 6：跑绿（3 min）**

Run: `flutter test test/content/repository_asset_test.dart -r expanded`
Expected: `+1: All tests passed!`

**Step 7：提交（1 min）**

```bash
git add pubspec.yaml lib/content/content_repository.dart lib/app.dart lib/features/content_error/content_error_page.dart test/content/repository_asset_test.dart
git commit -m "feat(content): 资源声明、启动预加载与加载失败降级页"
```

---

### Task 7：首页四板块入口 🟢

**为什么**：主页是四大板块的入口。现在首页只有「场景推荐」，跟新资料对不上。

**Files:**
- Create: `lvyu-dev/lib/features/home/widgets/board_grid.dart`
- Modify: `lvyu-dev/lib/features/home/home_page.dart:153-172`（原「场景推荐」段）
- Test: `lvyu-dev/test/features/home_boards_test.dart`

**Step 1：写失败的测试（4 min）**

```dart
testWidgets('首页出现四张板块卡，点击进入对应板块', (WidgetTester tester) async {
  await tester.pumpWidget(wrapWithContent(const HomePage(), bundle: testBundle));
  await tester.pumpAndSettle();
  for (final String label in <String>['常用表达', '导览讲解', '情景对话', '口语练习']) {
    expect(find.text(label), findsOneWidget);
  }
  await tester.tap(find.text('情景对话'));
  await tester.pumpAndSettle();
  expect(find.byType(BoardPage), findsOneWidget);
});
```

**Step 2：跑一次，确认红灯（2 min）**

Run: `flutter test test/features/home_boards_test.dart`
Expected: `Expected: exactly one matching node ... '常用表达'`

**Step 3：写板块卡（8 min）**

`board_grid.dart`：`GridView.count(crossAxisCount: 2, childAspectRatio: 1.35, ...)`，四张 `AppCard`，每张含：图标（沿用 `lib/core/glyphs.dart` 的语义 key）、板块名、`12 组 / 30 句` 这类计数、右下角完成度环（复用 `AppProgressRing`）。色阶用 `CoverPalette.all` 的 teal/sand/clay/indigo，与现有封面同一套。

**Step 4：替换首页那一段（5 min）**

把 `SectionHeader(title: context.t('home.recommend'))` 到 `_SceneMiniCard` 列表整段换成：

```dart
SectionHeader(
  title: context.t('home.boards'),
  kicker: context.t('home.boardsKicker'),
),
const SizedBox(height: AppSpace.md),
const BoardGrid(),
```

`strings.dart` 补三个键：`home.boards`（四大板块）、`home.boardsKicker`（今天想练哪一块）、`board.itemCount`（{n} 个练习）。

**Step 5：跑绿（3 min）**

Run: `flutter test test/features/home_boards_test.dart -r expanded`
Expected: `+1: All tests passed!`

**Step 6：提交（1 min）**

```bash
git add lib/features/home/ lib/core/strings.dart test/features/home_boards_test.dart
git commit -m "feat(home): 首页改为四大板块入口，移除旧场景推荐"
```

---

### Task 8：板块页 + 路由 🟢

**为什么**：四板块 → 十二子板块 → 条目，这一层现在不存在；没有它，首页的卡点进去是空的。

**Files:**
- Create: `lvyu-dev/lib/features/boards/board_page.dart`
- Create: `lvyu-dev/lib/features/boards/board_sections.dart`（四个板块的配置表：图标、色阶、子板块顺序）
- Modify: `lvyu-dev/lib/core/router.dart`（加 `openBoard`）
- Test: `lvyu-dev/test/features/board_page_test.dart`

**Step 1：写失败的测试（4 min）**

```dart
testWidgets('情景对话板块列出四个子板块，条目数与内容一致', (WidgetTester tester) async {
  await tester.pumpWidget(wrapWithContent(const BoardPage(board: BoardId.dialogue)));
  await tester.pumpAndSettle();
  expect(find.text('问路'), findsOneWidget);
  expect(find.text('支付'), findsOneWidget);
  expect(find.text('时间'), findsOneWidget);
  expect(find.text('饮食'), findsOneWidget);
});
```

**Step 2：跑一次，确认红灯（2 min）**

Run: `flutter test test/features/board_page_test.dart`
Expected: 编译失败（`BoardPage` 未定义）

**Step 3：写配置表（6 min）**

`board_sections.dart` 用 `const` 表描述四板块（不放业务逻辑，纯展示配置）：

```dart
const Map<BoardId, BoardSpec> kBoardSpecs = <BoardId, BoardSpec>{
  BoardId.expressions: BoardSpec(
    titleKey: 'board.expressions',
    toneIndex: 0,
    iconKey: 'quote',
    sections: <SectionSpec>[
      SectionSpec(id: 'exp.polite', titleKey: 'board.expressions.polite'),
      SectionSpec(id: 'exp.intro', titleKey: 'board.expressions.intro'),
      SectionSpec(id: 'exp.service', titleKey: 'board.expressions.service'),
    ],
  ),
  // guide / dialogue / oral 同理
};
```

**Step 4：写页面（10 min）**

`BoardPage`：`AppTopBar` + 板块说明一行 + 子板块分组列表，每组一个 `SectionHeader` + 条目行（复用 `_SceneRow` 的行样式，抽成 `ContentRow`）。口语练习板块的第三组「行程推荐」点进去是 `ItineraryPage`，其余进 `LessonPage`。

**Step 5：接路由（4 min）**

```dart
// router.dart
static const String board = '/board';
static Future<void> openBoard(BuildContext context, BoardId board) =>
    Navigator.of(context).push<void>(
      _material<void>(BoardPage(board: board), '$board/${board.name}'),
    );
```

**Step 6：跑绿（3 min）**

Run: `flutter test test/features/board_page_test.dart -r expanded`
Expected: `+1: All tests passed!`

**Step 7：提交（1 min）**

```bash
git add lib/features/boards/ lib/core/router.dart test/features/board_page_test.dart
git commit -m "feat(board): 四板块页、子板块配置表与路由"
```

---

### Task 9：通用内容详情页（三种形态） 🟢

**为什么**：现有 `LessonPage` 只认 `Scene`。新内容有三种形态：句子组、长段讲解、一问多答对话。一个页面三种骨架，比三个页面少一半维护量。

**Files:**
- Modify: `lvyu-dev/lib/features/lesson/lesson_page.dart`
- Create: `lvyu-dev/lib/features/lesson/widgets/phrase_group_body.dart`
- Create: `lvyu-dev/lib/features/lesson/widgets/guide_script_body.dart`
- Create: `lvyu-dev/lib/features/lesson/widgets/dialogue_body.dart`
- Modify: `lvyu-dev/lib/core/router.dart`（`openLesson` 参数从 `sceneId` 改为 `itemId`）
- Test: `lvyu-dev/test/features/lesson_kinds_test.dart`

**Step 1：写失败的测试（5 min）**

```dart
testWidgets('讲解形态显示段落、关键词与跟读条', (WidgetTester tester) async {
  await tester.pumpWidget(wrapWithContent(const LessonPage(itemId: 'gd.klcc')));
  await tester.pumpAndSettle();
  expect(find.textContaining('452'), findsWidgets);
  expect(find.byType(FollowReadBar), findsWidgets);
});

testWidgets('对话形态显示一问多答', (WidgetTester tester) async {
  await tester.pumpWidget(wrapWithContent(const LessonPage(itemId: 'dlg.directions.01')));
  await tester.pumpAndSettle();
  expect(find.textContaining('第二个路口'), findsOneWidget);
});
```

**Step 2：跑一次，确认红灯（2 min）**

Run: `flutter test test/features/lesson_kinds_test.dart`
Expected: 编译失败（`FollowReadBar` 未定义 —— Task 11 才建，本步可先断言 `GuideScriptBody`）

**Step 3：拆三个 body（15 min）**

- `phrase_group_body.dart`：句子列表，每行「中文（大字）+ 拼音（灰小字）+ 译文（可开关）+ 跟读按钮」，点击行整句朗读。
- `guide_script_body.dart`：封面（`MediaSlot`，无图退回 `SceneCover`）→ 城市 chip + 时长 → 段落列表（每段一个跟读条）→ 关键词 chips → 「去讲解练习」按钮。
- `dialogue_body.dart`：把现有 `_DialogueBubble` 迁过来，`answers` 多于 1 条时显示「另一种说法」展开。

**Step 4：改造页面壳（10 min）**

`LessonPage(itemId)` 构造：从 `ContentScope.of(context).bundle.byId(itemId)` 取条目 → 按 `kind` 分派 body → 底部固定「跟读一次」「做个小测」。保留原有的封面、目标、生词三段（生词改为从 `lexicon` 反查）。

> 兼容提示：`openLesson(context, String sceneId)` 的签名不改，只把参数语义从「场景 id」放宽为「任意内容 id」。这样 `home_page.dart`、`courses_page.dart`、`progress_page.dart` 里 5 处调用点一行都不用动；旧 `Scene` 相关调用在 Task 16 统一清理。

**Step 5：跑绿（3 min）**

Run: `flutter test test/features/lesson_kinds_test.dart -r expanded`
Expected: `+2: All tests passed!`

**Step 6：回归全量（3 min）**

Run: `flutter test`
Expected: `All tests passed!`（原有 11 个用例里依赖旧 `Scene` 的会红，按需改写为 fixture 版本）

**Step 7：提交（1 min）**

```bash
git add lib/features/lesson/ lib/core/router.dart test/features/lesson_kinds_test.dart
git commit -m "feat(lesson): 详情页支持句子组/讲解/对话三种形态"
```

---

### Task 10：音频端口 + Fake + 状态机 🟢

**为什么**：录音这东西一旦直接写进 Widget，就没法测、也没法换实现。先把接口和状态机钉死。

**Files:**
- Create: `lvyu-dev/lib/audio/audio_port.dart`
- Create: `lvyu-dev/lib/audio/audio_fake.dart`
- Create: `lvyu-dev/lib/audio/audio_scope.dart`
- Test: `lvyu-dev/test/audio/recorder_state_test.dart`

**Step 1：定义端口（6 min）**

```dart
// lvyu-dev/lib/audio/audio_port.dart
enum RecorderState { idle, requestingPermission, denied, recording, recorded, playing, error }

class RecordingClip {
  const RecordingClip({required this.bytes, required this.mime, required this.duration});
  final Uint8List bytes;
  final String mime;        // 'audio/webm' / 'audio/mp4'
  final Duration duration;
}

abstract interface class RecorderPort {
  Stream<RecorderState> get state;
  Future<bool> ensurePermission();
  Future<void> start();
  Future<RecordingClip?> stop();
  Future<void> play(RecordingClip clip);
  Future<void> stopPlayback();
  Future<void> dispose();
}

abstract interface class SpeechPlayer {
  bool get supportsTts;
  Future<void> speak(String text);
  Future<void> stop();
}
```

**Step 2：写失败的测试（6 min）**

```dart
test('状态机：idle → recording → recorded → playing → idle', () async {
  final FakeRecorder recorder = FakeRecorder();
  final List<RecorderState> seen = <RecorderState>[];
  recorder.state.listen(seen.add);

  await recorder.start();
  expect(await recorder.stop(), isNotNull);
  await recorder.play(recorder.lastClip!);
  await recorder.stopPlayback();
  await Future<void>.delayed(Duration.zero);

  expect(seen, <RecorderState>[
    RecorderState.recording,
    RecorderState.recorded,
    RecorderState.playing,
    RecorderState.idle,
  ]);
});

test('权限被拒时进入 denied，且之后 start 不会录音', () async {
  final FakeRecorder recorder = FakeRecorder(grantPermission: false);
  expect(await recorder.ensurePermission(), isFalse);
  await recorder.start();
  expect(recorder.current, RecorderState.denied);
});
```

**Step 3：跑一次，确认红灯（2 min）**

Run: `flutter test test/audio/recorder_state_test.dart`
Expected: 编译失败（`FakeRecorder` 未定义）

**Step 4：实现 Fake（8 min）**

`audio_fake.dart`：`StreamController<RecorderState>.broadcast()`，`start` 之后 0 毫秒就给个 1.2 秒的假 clip（`Uint8List(2048)`），`play` 用 `Timer` 模拟 300ms 播放。全部同步可控，测试不依赖真实时间（用 `fakeAsync` 或 `await Future<void>.delayed(Duration.zero)`）。

**Step 5：跑绿（3 min）**

Run: `flutter test test/audio/recorder_state_test.dart -r expanded`
Expected: `+2: All tests passed!`

**Step 6：注入（4 min）**

`audio_scope.dart` 仿 `AppScope`：`InheritedWidget` 持 `RecorderPort` + `SpeechPlayer`，默认注入 Fake（保证任何页面在测试里都能跑），在 `main.dart` 里按平台换成真实实现（Task 12）。

**Step 7：提交（1 min）**

```bash
git add lib/audio/ test/audio/recorder_state_test.dart
git commit -m "feat(audio): 录音/示范音端口、Fake 实现与状态机测试"
```

---

### Task 11：跟读条 UI（Fake 驱动） 🟢

**为什么**：这是整个产品的核心交互。先在没有麦克风的情况下把交互跑顺，接真麦克风时只换端口。

**Files:**
- Create: `lvyu-dev/lib/features/follow_read/follow_read_bar.dart`
- Create: `lvyu-dev/lib/features/follow_read/follow_read_controller.dart`
- Test: `lvyu-dev/test/features/follow_read_test.dart`

**Step 1：写失败的测试（6 min）**

```dart
testWidgets('点录音进入录音态，停止后可回放，回放中显示波形态', (WidgetTester tester) async {
  await tester.pumpWidget(wrapWithAudio(const FollowReadBar(text: '你好', audioAsset: null)));
  await tester.tap(find.byKey(const Key('follow.record')));
  await tester.pump();
  expect(find.textContaining('录音中'), findsOneWidget);

  await tester.tap(find.byKey(const Key('follow.record')));
  await tester.pump();
  expect(find.byKey(const Key('follow.play')), findsOneWidget);

  await tester.tap(find.byKey(const Key('follow.play')));
  await tester.pump();
  expect(find.byKey(const Key('follow.stop')), findsOneWidget);
});

testWidgets('没有示范音时显示「示范音待接入」而不是禁用整个条', (WidgetTester tester) async {
  await tester.pumpWidget(wrapWithAudio(const FollowReadBar(text: '你好', audioAsset: null)));
  await tester.pumpAndSettle();
  expect(find.text('示范音待接入'), findsOneWidget);
  expect(find.byKey(const Key('follow.record')), findsOneWidget);
});
```

**Step 2：跑一次，确认红灯（2 min）**

Run: `flutter test test/features/follow_read_test.dart`
Expected: 编译失败（`FollowReadBar` 未定义）

**Step 3：写控制器（8 min）**

`FollowReadController extends ChangeNotifier`：持有 `RecorderPort`、`TextEditingController`-式的计时器、`List<RecordingClip>`（本次会话）。方法：`playSample()`、`toggleRecord()`、`playMine()`、`reset()`、`grade(int 0..2)`。所有状态变化 `notifyListeners()`，Widget 只读。

**Step 4：写跟读条（12 min）**

一行三态布局（高度 56，避免跟内容抢空间）：

```
[▶ 示范音 0:03]  [● 录音]  [▶ 我的录音]  [↺ 重录]  [跟得上｜有点卡｜再来一次]
```

- 录音中：按钮变 `■ 停止`，右侧显示 0.0s 计时 + 红色呼吸点（`AnimatedBuilder` + `Curves.easeInOut`，不用第三方）。
- 无 `audioAsset`：示范音位置显示灰字「示范音待接入」，但**录音按钮保持可用** —— 学生仍可自己读、自己听。
- 自评三档存进 `LearningController`，用于进度页「跟读次数 / 自评分布」。

**Step 5：跑绿（3 min）**

Run: `flutter test test/features/follow_read_test.dart -r expanded`
Expected: `+2: All tests passed!`

**Step 6：提交（1 min）**

```bash
git add lib/features/follow_read/ test/features/follow_read_test.dart
git commit -m "feat(follow-read): 跟读条交互与自评，暂用 Fake 录音端口"
```

---

### Task 12：Web 录音与示范音（零依赖） 🟡

**为什么**：环境只能跑 Web。用 `dart:js_interop` + 一个 JS 文件就能拿到真麦克风，不用引插件。

> 🟡 说明：能录能放能听 TTS 即达标；「示范音音质」要等真正录音（M5）。

**Files:**
- Create: `lvyu-dev/web/lvyu_audio.js`
- Create: `lvyu-dev/lib/audio/platform/audio_web.dart`
- Create: `lvyu-dev/lib/audio/platform/audio_stub.dart`
- Create: `lvyu-dev/lib/audio/audio_factory.dart`（条件导入）
- Modify: `lvyu-dev/lib/main.dart`
- Modify: `lvyu-dev/web/index.html`（引入 `<script src="lvyu_audio.js" defer></script>`）
- Test: `lvyu-dev/test/audio/factory_test.dart`（VM 上必须拿到 stub）

**Step 1：写 JS 桥（12 min）**

`lvyu-dev/web/lvyu_audio.js`（约 120 行，纯浏览器 API）：

```js
window.lvyuAudio = (() => {
  let stream = null, recorder = null, chunks = [], audio = null, url = null;
  return {
    async start() {
      stream = await navigator.mediaDevices.getUserMedia({ audio: true });
      const mime = MediaRecorder.isTypeSupported('audio/webm;codecs=opus')
        ? 'audio/webm;codecs=opus' : 'audio/mp4';
      recorder = new MediaRecorder(stream, { mimeType: mime });
      chunks = [];
      recorder.ondataavailable = (e) => e.data.size && chunks.push(e.data);
      recorder.start();
      return mime;
    },
    async stop() {
      const blob = await new Promise((resolve) => {
        recorder.onstop = () => resolve(new Blob(chunks, { type: recorder.mimeType }));
        recorder.stop();
      });
      stream.getTracks().forEach((t) => t.stop());
      return await blob.arrayBuffer();
    },
    play(bytes) {
      this.revoke();
      url = URL.createObjectURL(new Blob([bytes]));
      audio = new Audio(url);
      audio.play();
      return audio.duration || 0;
    },
    stopPlayback() { if (audio) { audio.pause(); audio.currentTime = 0; } },
    revoke() { if (url) { URL.revokeObjectURL(url); url = null; } },  // 关键：不 revoke 会漏内存
    speak(text, rate) {
      if (!('speechSynthesis' in window)) return false;
      const u = new SpeechSynthesisUtterance(text);
      u.lang = 'zh-CN'; u.rate = rate || 0.9;
      speechSynthesis.cancel(); speechSynthesis.speak(u);
      return true;
    },
    stopSpeak() { if ('speechSynthesis' in window) speechSynthesis.cancel(); },
  };
})();
```

**Step 2：写 Dart 侧（10 min）**

```dart
// lvyu-dev/lib/audio/platform/audio_web.dart
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import '../audio_port.dart';

@JS('lvyuAudio')
external JSObject get _bridge;

class WebRecorder implements RecorderPort {
  // start(): _bridge.callMethod('start'.toJS) 的 Promise → toDart
  // stop(): 拿 ArrayBuffer → Uint8List.fromList(bytes.toDart.asUint8List())
}
```

`audio_stub.dart` 提供同名类但全部抛 `UnsupportedError('仅 Web 支持录音')`；`audio_factory.dart`：

```dart
import 'platform/audio_stub.dart'
    if (dart.library.js_interop) 'platform/audio_web.dart' as impl;

RecorderPort createRecorder() => impl.createRecorder();
```

**Step 3：跑一次 VM 测试，确认 stub 生效（3 min）**

Run: `flutter test test/audio/factory_test.dart -r expanded`
Expected: `+1: All tests passed!`（测试断言 `createRecorder()` 返回的是 stub，且调用 `start()` 抛 `UnsupportedError`）

**Step 4：跑 Web 全量测试（3 min）**

Run: `flutter test`
Expected: `All tests passed!`（`dart:js_interop` 不会进 VM 编译，说明条件导入切对了）

**Step 5：真机手测（8 min）**

Run: `flutter run -d chrome`
手测清单：① 点录音 → 浏览器弹麦克风授权 → 允许；② 说 3 秒 → 停止 → 点回放，能听到自己；③ 连录 10 次后看 DevTools Memory，blob 数不增长；④ 点示范音，听到普通话（系统音色）；⑤ 关掉麦克风权限重试，出现「需要麦克风权限」说明而不是崩。

**Step 6：构建校验（5 min）**

Run: `flutter build web --release`
Expected: `✓ Built build/web`（若 `dart.library.js_interop` 条件键在 wasm 下不成立，改用 `dart.library.html` 并重跑本步）

**Step 7：提交（2 min）**

```bash
git add web/lvyu_audio.js web/index.html lib/audio/ test/audio/factory_test.dart
git commit -m "feat(audio): Web 端 MediaRecorder 录音与 speechSynthesis 示范音（零依赖）"
```

---

### Task 13：随机问答页 🟢

**为什么**：18 道题现在只是文本。要变成「抽题 → 准备 10 秒 → 作答 60 秒 → 看参考答案 → 自评」。

**Files:**
- Create: `lvyu-dev/lib/features/practice/random_qa_page.dart`
- Create: `lvyu-dev/lib/features/practice/widgets/timer_ring.dart`
- Create: `lvyu-dev/lib/features/practice/widgets/answer_reveal.dart`
- Modify: `lvyu-dev/lib/core/router.dart`
- Test: `lvyu-dev/test/features/random_qa_test.dart`

**Step 1：写失败的测试（5 min）**

```dart
testWidgets('抽题后显示题干，倒计时结束自动进入参考答案', (WidgetTester tester) async {
  await tester.pumpWidget(wrapWithContent(const RandomQaPage(topic: 'payment')));
  await tester.pumpAndSettle();
  expect(find.byType(TimerRing), findsOneWidget);
  await tester.tap(find.byKey(const Key('qa.reveal')));
  await tester.pumpAndSettle();
  expect(find.textContaining('参考答案'), findsOneWidget);
});

testWidgets('draft 答案不展示给学生，只显示信息点清单', (WidgetTester tester) async {
  await tester.pumpWidget(wrapWithContent(const RandomQaPage(questionId: 'qa.draft.01')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('qa.reveal')));
  await tester.pumpAndSettle();
  expect(find.textContaining('待教研审定'), findsOneWidget);
});
```

**Step 2：跑一次，确认红灯（2 min）**

Run: `flutter test test/features/random_qa_test.dart`
Expected: 编译失败（`RandomQaPage` 未定义）

**Step 3：写计时环（6 min）**

`TimerRing`：`CustomPainter` 画 270° 弧 + 中央秒数，`AnimationController` 驱动；剩 10 秒变赭红。不引任何图表库。

**Step 4：写主体（10 min）**

流程四步，用 `PageView` 或 `AnimatedSwitcher`（推荐后者，状态更好控）：
① 抽题（题干 + 拼音 + 难度 chip + 「换一题」）；② 准备 10s（可跳过）；③ 作答（计时 60s + 跟读条录音 + 「我说完了」）；④ 参考答案（`mustInclude` 清单逐条打勾 + `sampleAnswer` 或「待教研审定」+ 三维自评）。

**Step 5：接路由与入口（4 min）**

`/practice/random`；`OralPracticePage` 的「随机问答」卡进入。支持 `topic` 过滤（问路/支付/时间/饮食），也支持「全部混合抽」。

**Step 6：跑绿（3 min）**

Run: `flutter test test/features/random_qa_test.dart -r expanded`
Expected: `+2: All tests passed!`

**Step 7：提交（1 min）**

```bash
git add lib/features/practice/ lib/core/router.dart test/features/random_qa_test.dart
git commit -m "feat(practice): 随机问答（抽题/计时/参考答案/自评）"
```

---

### Task 14：讲解练习页 🟢

**为什么**：10 组关键词是资料里最扎实的部分，但「看图讲解」没有图。用关键词卡 + 可选图槽，今天就能上线。

**Files:**
- Create: `lvyu-dev/lib/features/practice/guide_practice_page.dart`
- Create: `lvyu-dev/lib/design/widgets/media_slot.dart`（Task 16 也会用，先建）
- Test: `lvyu-dev/test/features/guide_practice_test.dart`

**Step 1：写失败的测试（5 min）**

```dart
testWidgets('关键词全部显示，讲解计时到 90 秒自动结束', (WidgetTester tester) async {
  await tester.pumpWidget(wrapWithContent(const GuidePracticePage(scriptId: 'gd.klcc')));
  await tester.pumpAndSettle();
  for (final String kw in <String>['标志', '452米', '观景台']) {
    expect(find.text(kw), findsWidgets);
  }
  expect(find.textContaining('90'), findsOneWidget);
});

testWidgets('没有图片时用关键词卡兜底，不显示破图', (WidgetTester tester) async {
  await tester.pumpWidget(wrapWithContent(const GuidePracticePage(scriptId: 'gd.klcc')));
  await tester.pumpAndSettle();
  expect(find.byType(MediaSlot), findsOneWidget);
  expect(find.text('图片待补'), findsOneWidget);
});
```

**Step 2：跑一次，确认红灯（2 min）**

Run: `flutter test test/features/guide_practice_test.dart`
Expected: 编译失败（`GuidePracticePage` 未定义）

**Step 3：写 MediaSlot（6 min）**

```dart
/// 图片槽位：有图显示图（带授权标注），无图退回代码绘制封面 + 「图片待补」。
/// 这是整个工程里唯一允许「素材缺失时降级」的组件，别在页面里各写一份。
class MediaSlot extends StatelessWidget {
  const MediaSlot({super.key, required this.imageAsset, required this.fallback, this.radius = AppRadius.lg});
  final String? imageAsset;
  final Widget fallback;   // 通常是 SceneCover
  ...
}
```

**Step 4：写练习页（10 min）**

布局：顶部 `MediaSlot`（16:9）→ 关键词 chips（可点掉，点掉表示「用到了」）→ 90 秒倒计时环 → 跟读条（录音）→ 「看范例」抽屉（`sampleAnswer`，`draft` 时显示「待教研审定」）。

**Step 5：跑绿（3 min）**

Run: `flutter test test/features/guide_practice_test.dart -r expanded`
Expected: `+2: All tests passed!`

**Step 6：提交（1 min）**

```bash
git add lib/features/practice/guide_practice_page.dart lib/design/widgets/media_slot.dart test/features/guide_practice_test.dart
git commit -m "feat(practice): 讲解练习（关键词脚手架 + 图槽降级 + 计时）"
```

---

### Task 15：行程推荐页 🟢

**为什么**：3 个画像要变成「看得清约束、交得出方案、评得了分」的任务，而不是一段散文。

**Files:**
- Create: `lvyu-dev/lib/features/practice/itinerary_page.dart`
- Create: `lvyu-dev/lib/features/practice/widgets/profile_card.dart`
- Create: `lvyu-dev/lib/features/practice/widgets/rubric_panel.dart`
- Test: `lvyu-dev/test/features/itinerary_test.dart`

**Step 1：写失败的测试（5 min）**

```dart
testWidgets('画像卡展示六个约束：人数/天数/出发地/兴趣/忌口/预算', (WidgetTester tester) async {
  await tester.pumpWidget(wrapWithContent(const ItineraryPage(profileId: 'itin.a')));
  await tester.pumpAndSettle();
  expect(find.byType(ProfileCard), findsOneWidget);
  for (final String label in <String>['人数', '天数', '出发地', '兴趣', '饮食', '预算']) {
    expect(find.text(label), findsWidgets);
  }
});
```

**Step 2：跑一次，确认红灯（2 min）**

Run: `flutter test test/features/itinerary_test.dart`
Expected: 编译失败（`ItineraryPage` 未定义）

**Step 3：写画像卡（8 min）**

自述原文放顶部（可「朗读」，走 `SpeechPlayer`），下面 6 个 chip 从结构化字段渲染（不是从文本里正则猜）。**这解决了「通过图片、语音提供画像」无法落地的问题**：信息可回看、可对比，训练目标（理解并满足需求）反而更清楚。

**Step 4：写作答区 + 评分面板（10 min）**

作答区分三段填空：`行程安排`（逐日）/ `餐厅推荐` / `特别照顾`（过敏、小孩、预算）。评分面板三维各 0/1/2，带文字描述；提交后显示总分与「参考答案」（draft 时显示占位）。

**Step 5：跑绿（3 min）**

Run: `flutter test test/features/itinerary_test.dart -r expanded`
Expected: `+1: All tests passed!`

**Step 6：提交（1 min）**

```bash
git add lib/features/practice/itinerary_page.dart lib/features/practice/widgets/ test/features/itinerary_test.dart
git commit -m "feat(practice): 行程推荐（结构化画像 + 分段作答 + 三维评分）"
```

---

### Task 16：进度/设置改造 + 素材缺失降级 🟢

**为什么**：新内容有了四个板块和录音，进度页还在按旧的四项能力统计，会永远显示 0。

**Files:**
- Modify: `lvyu-dev/lib/features/progress/progress_page.dart:104-146`（四项能力段）
- Modify: `lvyu-dev/lib/features/settings/settings_page.dart`
- Modify: `lvyu-dev/lib/core/app_scope.dart`（`LearningController` 加 `followReadCount`、`recordedSeconds`、`selfGrades`）
- Modify: `lvyu-dev/lib/core/strings.dart`
- Test: `lvyu-dev/test/features/progress_test.dart`

**Step 1：写失败的测试（5 min）**

```dart
testWidgets('进度页显示四板块完成度与跟读次数', (WidgetTester tester) async {
  final LearningController learning = LearningController()
    ..markItemDone('exp.polite.01')
    ..recordFollowRead(seconds: 6, grade: 2);
  await tester.pumpWidget(wrapWithLearning(learning, const ProgressPage()));
  await tester.pumpAndSettle();
  expect(find.text('跟读'), findsOneWidget);
  expect(find.textContaining('1'), findsWidgets);
});
```

**Step 2：跑一次，确认红灯（2 min）**

Run: `flutter test test/features/progress_test.dart`
Expected: 编译失败（`recordFollowRead` 未定义）

**Step 3：改控制器（6 min）**

`LearningController` 增加：`Set<String> doneItems`、`Map<String, int> selfGrades`、`int recordedSeconds`；`courseProgress` 改为按板块聚合（`Map<BoardId, double>`）。全部内存态（持久化留 M6）。

**Step 4：改进度页（8 min）**

四项能力条 → 四板块条（常用表达 / 导览讲解 / 情景对话 / 口语练习），每条带「已完成 / 总数」；下方新增「跟读」三指标：次数、累计时长、自评分布（跟得上/有点卡/再来一次 的横向条）。

**Step 5：改设置页（8 min）**

新增四行：`拼音显示`（开关，存内存）、`示范音语速`（0.8× / 0.9× / 1.0×，走 `SpeechPlayer`）、`麦克风权限说明`（点开一段说明 + 重试授权）、`清除我的录音`（清空会话 clip，二次确认弹窗复用 `AppDialog`）。底部显示 `内容版本 2026.12.11-m1 · schema 1`。

**Step 6：跑绿 + 全量（4 min）**

Run: `flutter test`
Expected: `All tests passed!`

**Step 7：提交（1 min）**

```bash
git add lib/features/progress/ lib/features/settings/ lib/core/app_scope.dart lib/core/strings.dart test/features/progress_test.dart
git commit -m "feat(progress): 四板块进度与跟读统计；设置页加拼音/语速/录音管理"
```

---

### Task 17：文档与验收 🟢

**为什么**：下一个人（或三个月后的你）需要知道内容从哪来、录音为什么是 Web 实现、素材到了怎么点亮。

**Files:**
- Modify: `lvyu-dev/README.md`（能力表加「四大板块」「跟读录音」，路线图更新）
- Modify: `lvyu-dev/MATERIALS.md`（补 116 条音频、10 张图的具体清单与命名）
- Modify: `lvyu-dev/docs/ASSETS.md`（补 `assets/content/` 与 `media.json` 的说明）
- Create: `lvyu-dev/docs/CONTENT.md`（内容管线、Excel 编辑规则、构建命令、校验规则）
- Create: `lvyu-dev/CHANGELOG.md`

**Step 1：写 CONTENT.md（10 min）**

把第 2.3 节的内容搬过去并补：Excel 七张表的列字典、六条防错机制的对应实现位置、`content_build.py` 的报错码表、谁改哪一列的角色表。

**Step 2：更新 README 能力表（4 min）**

把「音频/语音识别 ⛔️ 未接入」改成「跟读录音 ✅（Web）/ 示范音 🟡 占位」，并加一行「内容源：Excel → JSON，见 docs/CONTENT.md」。

**Step 3：更新 MATERIALS.md（5 min）**

音频从「55 条对话 + 33 词」改为「116 条跟读示范音（30 句 + 46 对话句 + 40 讲解句）」，列出 10 张图的清单（5 景点 + 5 特产），标注 `media.json` 的映射方式。

**Step 4：跑最终验收（4 min）**

```bash
flutter analyze          # Expected: No issues found!
flutter test             # Expected: All tests passed!
flutter build web --release   # Expected: ✓ Built build/web
```

**Step 5：提交（1 min）**

```bash
git add README.md MATERIALS.md docs/ASSETS.md docs/CONTENT.md CHANGELOG.md
git commit -m "docs: 内容管线、素材清单与录音方案说明"
```

---

## 4. 验收标准

| 维度 | 标准 | 怎么验 |
| --- | --- | --- |
| 内容 | 91 个条目全部在 JSON 里，错误 0，警告项有清单 | `flutter test test/content/` + `content/report/content_report.md` |
| 结构 | 四大板块 → 12 子板块 → 条目，三层可达 | 手点：首页 → 板块 → 条目 |
| 跟读 | 录音、回放、重录、自评四态可用；无权限有说明 | Chrome 手测（Task 12 Step 5 清单） |
| 稳健 | 内容缺字段时页面降级不白屏 | 故意删一个 `zh` 跑 `flutter test`，看是否红 |
| 性能 | Web 首屏 < 3s，JSON 总体积 < 300KB | DevTools Network + `du -sh assets/content` |
| 兼容 | 414×896 与 1280×800 两档无溢出 | `flutter test test/layout_test.dart` |
| 文档 | 新人能按 CONTENT.md 改一条内容并跑通构建 | 让一个人照做一遍 |

---

## 5. 风险登记

| 风险 | 概率 | 影响 | 应对 |
| --- | --- | --- | --- |
| 马来语翻译迟迟不到位 | 高 | 上线延期 | 先隐藏 BM 选项（`AppLanguage.ms` 保留但不展示），内容层照常支持 |
| 示范音 116 条录音排期长 | 高 | 跟读体验打折 | TTS 占位 + UI 诚实标注；先录 30 句高频句（礼貌用语 + 问路） |
| `speechSynthesis` 在某些环境无中文音色 | 中 | 示范音无声 | 检测 `getVoices()`，无 `zh` 时按钮置灰并提示「设备未安装中文语音」 |
| iOS Safari 的 `MediaRecorder` 输出 mp4 | 中 | 回放兼容问题 | 记录 mime，播放时用 `Blob(type)` 原样回放；不转码 |
| 内容 JSON 被手改绕过构建 | 中 | 线上脏数据 | Dart 校验器 + 启动时 `validate()` 失败即进错误页 |
| Excel 被多人同时编辑产生冲突 | 低 | 内容丢失 | 约定「一次一人编辑」，改完立刻 commit；或改用在线表格后导出 |

---

## 6. 需要你拍板的 5 件事（按紧急度）

1. **第 6 段景点讲解放哪个？** 资料只有 5 段（双峰塔 / 独立广场 / 丹绒亚路 / 东姑阿都拉曼 / 侨生博物馆），大纲写 6 段。我建议补**马六甲**（历史城区，正好对上游客 B「历史专业、预算不多」的画像）。不补也能上线，只是「景点」这一栏是 5 不是 6。
2. **货币用 RM 还是人民币？** 现在「35 元」「13 元人民币/斤」「10 元」混着写。建议统一 RM（`priceRm: 35`，展示 `RM 35`），游客问句里的「多少人民币」改成「多少马币」。这条影响所有支付类对话和 18 道随机问答里的 5 道。
3. **行程推荐的游客画像，接受改成结构化卡片吗？** 原文写「通过图片、语音等形式提供」，但两者都没有。我建议改成「自述原文 + 6 个约束 chip + 朗读按钮」。不接受的话，这个模块要等图片和录音，排期至少推两周。
4. **示范音先上线 TTS 占位，还是等真人录音？** TTS 能立刻让跟读闭环可用，但音质达不到对外汉语教学标准。建议「先占位、界面标注临时」，真人录音到了直接替换文件（`media.json` 改一行）。
5. **马来语翻译谁来做、什么时候能给？** 这是唯一我无法替代的环节。建议先按「BM 隐藏、中英先行」发内部版，等母语者审完再开 BM 开关。

---

## 附：不依赖新素材 vs 阻塞在等素材

**现在就能做完并验收（🟢，Task 1–4、6–11、13–17）**
内容契约与校验、JSON 管线骨架、四板块导航、三种详情页、跟读交互（Fake）、三个口语练习页、进度与设置、文档。

**结构可做但验收要等素材（🟡，Task 5、12）**
Excel 内容源（中文列齐，译文/拼音/答案待补）、Web 录音（能录能放，示范音是 TTS 占位）。

**阻塞（🔴，M5）**
116 条真人示范音、10 张景点/特产图、马来语与英文审校、第 6 段景点、货币口径确认。这些不影响代码推进，只影响「能不能对外交付」。
