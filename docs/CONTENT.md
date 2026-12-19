# 内容包说明（assets/content/）

App 运行时只读 `assets/content/*.json`，不读 docx / xlsx。JSON 由 `tools/` 管线生成，
手改会在下一次重建时被覆盖；需要改内容请改 `content/source/luyu_content.xlsx`，
再跑下面的命令。

```bash
# 只校验内容包（有错误时退出码 1，不写内容 JSON；会更新校验报告）
python tools/content_build.py --check

# 从 xlsx 重建内容 JSON + 校验报告
python tools/content_build.py            # 读 content/source/luyu_content.xlsx
```

运行需要 Python 3 及 `openpyxl`、`pypinyin`。`tools/migrate_docx.py` 仅用于早期 Word 底稿的一次性迁移，不属于日常流程，见〈从旧版 Word 底稿迁移〉。

## 现在的规模

| 文件 | 内容 | 条数 |
| --- | --- | --- |
| `expressions.json` | 常用表达（10 个基础通用 + 7 个岗位各 1 组 + 2 个「其他」 + 9 个 v0.9.3 新增通用组，共 28 组） | 264（通用 168 + 岗位 84 + 其他 12） |
| `guide.json` | 导览讲解（景点 / 美食 / 手工艺 / 服务，按句切分；48 篇都有专属图片） | 48 篇 / 258 句 |
| `dialogue.json` | 情景对话（原 12 个 + 寄存 / 票务 / 行程 / 设施 / 洗衣 / 维修 / 推荐 / 过敏 / 议价 / 退款 / 失物 / 天气） | 24 场景 / 120 回合，45 组一问多答 |
| `oral.json` | 口语任务：随机问答 80、讲解练习 40、行程规划 6 | 126 |
| `lexicon.json` | 词表（HSK 1–2 词汇 + 讲解关键词），拼音空格分词 | 300 |
| `media.json` | 媒体清单：`audio` 为内容 ID 到示范音路径的映射（当前 1239 条；含学院核心 26 条 + 加练 26 条）；`images` 为配图映射（当前为空，界面配图按条目标识由代码内映射读取） | — |
| `manifest.json` | 内容版本号 + 各模块 id 列表（加载校验锚点） | — |

合计 **1068 条条目**：四个学习板块共 768 条（264 + 258 + 120 + 126），词表 300 词。构建报告在 `content/report/content_report.md`，当前 `0 错误 / 2 警告`（2 条换汇语境的人民币货币提醒，沿用基础包；口语示例答案均已补齐）。分批新增语料可用 `python tools/import_v03.py` 幂等合入 xlsx。

### v0.9.3 增量内容源

在保留原 Excel 基础包不动的前提下，0.9.3 扩展内容以独立增量 JSON 放在 `content/source/`，由 `tools/content_build.py` 的 `merge_v093_content()` 合并、自动注音后再走原有校验与报告：

- `v093_expressions.json`：9 个现有通用组各补 2 句、7 个岗位组各补 6 句，并新增 12 个组（10 个通用 + 2 个其他），合计 +132 句。
- `v093_guides.json`：新增 24 篇 ×5–6 句，共 +129 句；其中 20 篇带 `practice: true`，自动派生 20 道 `gp.*` 讲解练习。
- `v093_dialogues.json`：新增 12 个话题 ×5 回合；自动按轮转抽取 40 个回合派生 `qa.041`–`qa.080`。
- `v093_oral.json`：新增 3 个 `itin.d/e/f` 行程规划，含全部约束。
- 每个表达组 / 对话 / 讲解 / 口语题都有 `audience`（`general` / `role` / `other`）与可选 `roleId`；旧岗位表达组自动归 `role`，新讲解按景点归 `role: guide`、手工与民俗归 `other`。
- 48 篇讲解与 24 个情景话题的图片映射在 `lib/content/guide_photo.dart` / `scene_photo.dart`；50 张新增图片版权见 `docs/IMAGE_CREDITS_V093.md`。
- 学院 13 关每关新增 2 步加练（`content/source/v093_academy.json` → `tools/build_academy_boosters.py` → `lib/features/academy/academy_boosters.dart`）；核心步数仍为 73，加练 26 步后总步数 99。`isNodeCleared` 只看核心步，旧存档不会被新加练反锁。

### 跨板块关系（不写入内容 JSON）

四个板块之间有教学先后，但内容模块本身不互相复制。关系全部集中在 `lib/content/learning_relations.dart` 的纯函数里，页面只负责展示入口：

- **常用表达 → 情景对话 / 导览讲解**：`checkin` / `room` / `dining` / `shopping` 四组表达对应同名话题对话；`tour`（导游带团）对应第一篇景点讲解。真实分组 id 带 `exp.` 前缀，关系函数会先归一为语义名。
- **情景对话 → 常用表达**：同主题对话会推荐该组表达的前 3 句。
- **导览讲解 → 口语闯关**：用讲解稿 slug 与 `guidePractice` 任务的 `sourceRef` 末尾片段对齐（当前 24 篇讲解中 20 篇有对应练习题）；`GuidePracticePage` 与 `OralTaskPage` 互相给出「去练这一篇 / 这一题来自讲解」入口。
- **内容种子用量**：首页「今日开口一句」从岗位推荐分组里取一句未完成的表达；岗位 / 水平 / 每日目标由引导页写入 `SettingsController` 并持久化。不改内容 JSON 结构，也不需要迁移学习记录。
- **岗位短句**：`07_岗位短句` 表按 `role_id`（guide / frontdesk / housekeeping / homestay / interpreter / fnb / retail）归组，构建后并入 `expressions.json` 的 16 个分组，组上带 `roleId` 字段、句上带 `sourceRef: role:<role_id>`。每个岗位 6 句，覆盖 A1 / A2 / B1 三级，同一套卡片、音频与跟读链路，不新增内容模块。

### 岗位短句表（`content/source/luyu_content.xlsx` · `07_岗位短句`）

列：`group_id, group_title, role_id, order, zh, pinyin, en, ms, level, source_ref`。
`group_id` 省略时按 `exp.role.<role_id>` 生成；`role_id` 不在 7 个岗位内报 `E_ROLE`；
每组等级由该组首先出现的 `level` 决定，界面按分组内句子的等级区间显示（如 `A1–B1`）。

## 字段约定（写 xlsx 时对照）

- **id**：`前缀.序号或 slug`，小写字母数字下划线，如 `exp.polite.003`、`gd.klcc`、`dlg.payment`、`qa.007`。
  一级模块 id 在 `manifest.json` 里登记；新增模块要同步 `manifest` 与 `_GROUPS` 映射（见 `tools/content_build.py`）。
- **level**：0.8.0 起为 CEFR 三级 `A1` / `A2` / `B1`（入门 / 基础 / 进阶）；旧 `A0` 或未知值会报 `E_LEVEL_UNKNOWN`。
  这是**任务难度标注**，按 CEFR 自我评估表与 Companion Volume 的 can-do 描述，从任务复杂度、语言复杂度、熟悉度、独立程度四项证据定级，**不是官方考试或语言能力认证**。完整依据、逐条例子与限制见 [分级依据](LEVEL_FRAMEWORK.md)。
  - `A1`：固定问候、自我介绍、单一需求与生存短句；零基础从 A1 启蒙营的拼音、声调和首批词句开始。
  - `A2`：常规事务中带具体信息的短交流，如入住、点餐、购物、问路、求助与简单报修。
  - `B1`：成段讲解、解释理由、处理投诉/过敏/延误等突发、多约束行程规划。
  v0.9.3 起四个学习板块共 768 条（常用表达 264、讲解 258 句、对话 120 回合、口语 126 题），词表 300 条不标等级；等级与翻译分布以重建后的 JSON 和 `content/report/content_report.md` 为准。扩展增量源、合并顺序与岗位 / 通用 / 其他标签规则见上一节。
  **迁移**：`tools/relevel_v08.py` 保存了逐条显式映射并可幂等重跑；它同时修正了 `exp.service.08/09` 两处把占位人名填进“联系电话/工作地点”的旧模板错误。旧学习档案的 `A0` 在读取时并入 `A1`，`A1/A2/B1` 不变。
  界面统一显示 `A1 · 入门 / A2 · 基础 / B1 · 进阶`（`lib/core/proficiency.dart` 的 `CefrLevel` 与 `lib/core/level_guide.dart`）；
  引导页、档案编辑、个人页与课程页的「查看等级标准」弹层说明来源与边界。等级用于筛选、提示与分组展示，不参与评分或解锁。
- **order**：同一父分组内唯一，重复报 `E_ORDER_DUPLICATE`。
- **三语**：`zh` 必填；`pinyin` 用空格分音节（`Nǐ hǎo`）；`en` / `ms` 可空，空则界面只显示中文
  并在报告里记 `W_EN_MISSING` / `W_MS_MISSING`。拼音音节数与汉字数差超过 1 会被 `pinyin_check` 标出。
- **dialogue 回合**：`answer_zh` 允许多条，一条回合出现多个回答即「一问多答」，
  界面上并列展示；没有回答的行报 `E_NO_ANSWER`。
- **oral 任务**：`type` ∈ `randomQa` / `guidePractice` / `itinerary`；参考时长按 `sampleAnswer` 的汉字 / 字母 / 数字数用 `OralScorer.expectedSeconds` 估算（约 2.2 字/秒），并按题型保底（随机问答 10s / 讲解练习 45s / 行程规划 90s），最终不超过 `target_sec`；`target_sec` 仅作答案为空时的回退。
  - `randomQa`：`prompt` 是问题，`answer` 是参考答案（当前 40 条均已补齐；仍可留空，界面会提示「参考答案待补充」）。
  - `guidePractice`：与本篇讲解共用 `gd.*` id，答案即讲解稿全文。
  - `itinerary`：`profile` 承载 `days / pax / startCity / interests / diet / budget`，`budget` 是
    `经济 / 中等 / 较高` 档位不是数字，避免把马币换算写死进内容。
- **结算口径**：`total / pass` 用 6 分制（内容 / 语言 / 流畅各 0–2，4 分及格）。
- **金额**：统一写「马币」，不要写「人民币 / 元」。`legacy_currency` 会拦截旧写法（`W_CURRENCY`），
  但报告里出现它说明内容源没洗干净。

## 校验码说明（`lib/content/content_validator.dart`）

`E_` 开头是错误（阻断发布，CI 退出码 1），`W_` 是警告（可以发布，进报告）。

| 前缀 | 含义 |
| --- | --- |
| `E_ID_FORMAT` / `E_ID_DUPLICATE` | id 不符合 `^[a-z0-9_.]+$` / 重复 |
| `E_LEVEL_UNKNOWN` / `E_ORDER_DUPLICATE` | 等级不在 A1/A2/B1 / 同级排序重复 |
| `E_GROUP_EMPTY` / `E_SCENE_EMPTY` | 模块或场景没有任何条目 |
| `E_NO_ANSWER` | 对话回合没有任何一条回答 |
| `E_KIND_UNKNOWN` / `E_TOPIC_UNKNOWN` | 讲解 kind / 对话 topic 不在约定枚举 |
| `E_ROLE` | 岗位短句的 `role_id` 不在 7 个岗位内 |
| `E_ORAL_TYPE` / `E_REF_DANGLING` | 口语类型未知 / 引用的讲解稿不存在 |
| `E_PROFILE_EMPTY` | 行程画像缺必填字段 |
| `E_MEDIA_PATH` | 音频/图片路径不符合 `assets/audio|images/` 约定 |
| `W_PINYIN_MISSING` / `W_PINYIN_MISMATCH` | 缺拼音 / 拼音音节数与汉字数差 > 1 |
| `W_EN_MISSING` / `W_MS_MISSING` | 缺英文 / 马来文译文（构建时先查 `content/source/translations_en.json` / `translations_ms.json` 回填） |
| `W_SOURCE_REF_MISSING` | 没有课本出处（`source_ref`） |
| `W_CURRENCY` | 检测到「人民币 / 元 / 块钱」等旧口径 |
| `W_KEYWORDS_FEW` | 讲解稿关键词少于 3 个 |
| `W_SENTENCE_LONG` | 讲解单句超过 40 字（App 单行读不完） |
| `W_SAMPLE_DRAFT` / `W_NO_SAMPLE` | 参考答案仍是草稿 / 没有参考答案 |
| `W_RUBRIC_INCOMPLETE` / `W_NO_MUST_INCLUDE` | 评分维度不全 / 随机问答没有必说要点 |

## 从旧版 Word 底稿迁移（非日常流程）

`tools/migrate_docx.py` 只保留用于早期 Word 底稿的一次性迁移，原始底稿不随仓库分发，正常维护不需要运行它；日常内容入口始终是 `content/source/luyu_content.xlsx`。脚本中的解析规则包括：

- 段落里的软换行（`<w:br/>`）会拆成独立行；全角数字先归一化再剥编号。
- 三个表格按列名认表头，不按列位置；空列补 `None` 而不是 `""`，避免等级落进出处列。
- 讲解稿按句号/问号切句，超过 46 字再在逗号处切，优先切在「您 / 我们 / 这里」等主语前。
- 产物：`content/source/raw.json`（解析原文，可 diff）与基础 `content/source/luyu_content.xlsx`（00–06 共 7 个 sheet）；当前工作簿另有 `07_岗位短句` 表，共 8 个 sheet。
- **不要对现有 xlsx 重跑 `migrate_docx.py`**：它只解析早期 Word 底稿，会覆盖后来用 `import_v03.py` 合入的增量内容与 `07_岗位短句`。脚本检测到已有 xlsx 会直接退出；确需重建底稿时先备份，并自行准备对应的 Word 底稿，再加 `--force`。

## 配音与示范音

`tools/tts_build.py` 按 `media.json` 的登记规则批量生成示范音，产物直接写进 `assets/audio/`：

```bash
# 只生成缺的那几条（幂等）
python tools/tts_build.py
# 换声音 / 全量重生成
python tools/tts_build.py --force --provider edge
```

- 文件命名 = 内容 id 把 `.` 换成 `_`（`gd.klcc.p1` → `gd_klcc_p1.mp3`），回填 `media.json.audio`。
- 音量与语速按角色区分：表达/问句 `XiaoxiaoNeural`、答句/讲解 `YunxiNeural`。
- 学院关卡：`tts_build.py` 从 `academy_catalog.dart` / `academy_places.dart` 提取 13 条听辨门 `ttsText` 与 13 条语音挑战 `targetZh`，以 `XiaoxiaoNeural`（-10%）生成 `academy_<stage_id>.mp3` 并登记为 `academy.<stageId>`；`StagePlayerPage` 优先播放它们，缺失才回退系统 TTS。
- 生成后跑一次 `python tools/content_build.py`，报告里 `audioMissingCount` 应为 0。

## 已知缺口

1. 2 条警告：沿用基础包的两条换汇语境「人民币」货币提醒（口径统一为 RM）；口语任务示例答案均已补齐，仍待教研人工定稿。
2. 1239 条示范音（内容包 1187 + 学院核心 26 + 加练 26）是 Edge TTS 演示版，音质仅供内测；正式发布前按 `MATERIALS.md` 第 2 节替换。
3. 讲解配图 48 张 + 情景对话场景配图 24 张（共 72 张）均来自 Wikimedia Commons（CC0 / CC BY / CC BY-SA）；原 22 张出处见 `docs/IMAGE_CREDITS.md`，v0.9.3 新增 50 张逐张记录在 `docs/IMAGE_CREDITS_V093.md`；全部讲解与情景话题均有配图。
4. 讲解未覆盖所有州属；诗巫、怡保等城市尚未入库。
5. 「南洋通关 · 阿游伴学」的关卡、角色扮演、文化桥与启蒙营内容位于 `lib/features/academy/` 的纯 Dart 目录文件；经典交班台的 3 张值班卡、回应话块与交接单字段位于 `lib/features/handover/shift_catalog.dart`。它们独立于 Excel 内容包，不计入 684 条与校验报告；若后续扩为大规模正式内容，可再拆出 schema 纳入 `content_build.py`。
