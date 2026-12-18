# 本机口语与跟读评分说明（v0.8.1 起）

> 本机练习参考分，不是普通话水平测试或官方口语考试的替代品。分数只用于在同一设备、同一环境下和自己比较。

## 1. 跟读评分（示范音声学相似 + 端侧 ASR 读音内容 + 流利）

旧实现只用原始 MFCC DTW 距离与时长比：TTS 示范音与真人嗓音/设备不同时距离很大，正确朗读的「发音 / 完整度」会被直接压成 0（只剩流利度一点分，综合约 14）。0.8.1 起 `lib/audio/scoring/follow_scorer.dart` 改为：

1. 录音转成 16 kHz 单声道 PCM，提取 MFCC 与能量，与示范音特征做 DTW 对齐，得到距离 `d`；
2. **声学相似**经指数校准并带下限：`acoustic = 55 + 45 × exp(-d / 5.5)`（距离 0 约 100，距离 8 约 66，距离 14 约 58；不会把不同嗓音判 0），逐音节条也按同一曲线校准；
3. **读音内容**复用 `OralText`：端侧 ASR 终稿与目标句（`targetText ?? reference.text`）做不带声调拼音对齐，同音字不算错，漏字 / 错字 / 多字分别计数，内容分 = 对齐 F1 × 100；没有可用文字时为 `null`（未测）；
4. **流利**：长停顿（≥0.85 s）、有效发声占比、语速（识别音节数 ÷ 有效发声秒数，约 1.3–4.8 音节/秒不扣分，过快/过慢软扣分）；不使用绝对时长，也不使用参考音频的 `durationMs`；
5. 综合分：有 ASR 文字时 `0.50 × 内容 + 0.20 × 声学 + 0.30 × 流利`；无 ASR 时只按 `0.45 × 声学 + 0.55 × 流利` 计算并封顶 **60**。

| 维度 | 看什么 | full 权重 |
|---|---|---:|
| 读音内容 | 端侧识别文字与目标句的拼音对齐：命中/漏/错/多音节，同音不算错；未取得文字时显示「本次未测」 | 50% |
| 声学相似 | 与示范音的校准 DTW 相似度（带 55 分下限）；只作音色与节奏的辅助证据，不单独决定好坏 | 20% |
| 流利度 | 长停顿、有效发声占比、语速合理性；绝对时长不计分 | 30% |

- **ASR 命中目标 + 声学一般**：例如内容 100、声学 58、流利 90 → 综合约 88，不会因 raw MFCC 距离大被判低分。
- **念错内容**：即使声学与示范完全一致（100），内容 0 时综合最高约 50，不会高分。
- **无 ASR（无模型 / 加载失败 / 识别失败 / 空文字 / 仅填充词 / 识别开关关闭）**：`FollowScore.mode=acousticOnly`、`content=null`、`pronunciation/integrity` 兼容 getter 也为 `null`（不伪装成 0 分），综合封顶 60、可信度「低」，结果卡显示「跟读 · 仅声学估算」「读音内容 · 本次未测」，并建议到 设置 → 语音 下载模型后再测；录音回放与识别失败说明保留。
- **等终稿再合并评分**：`FollowReadBar` 录音停止后先显示「正在评分…」，等待端侧 ASR 终稿（旧识别器用 `stop()` 结果），再把终稿传给 `FollowScorer`；ASR 失败/无模型/关闭时传 `null` 降级，不拿部分结果冒充终稿。
- **参考时长无关**：`FollowScore` 不使用 `reference.durationMs`，同一录音只改 `durationMs`（同一参考特征帧）得分完全相同。
- **兼容**：`FollowScorer.score(wavBytes:, reference:)` 原参数仍可调用（自动降级为 `acousticOnly`）；`FollowScore` 旧构造参数 `pronunciation / integrity` 仍被接受并映射到 `content`，旧调用不会编译失败。

结果用统一结果卡展示：主分、可信度（内容覆盖 + 综合分）、三维证据（命中/漏/错/多、DTW 距离、有效发声/停顿/语速）与 1–2 条可执行建议。时长只作为「说了 X 秒」的事实记录，不计分。

示范音特征来自 `tools/score_features.py` 离线生成（`assets/content/features/guide_mfcc.json`，765 条）；示范音全部是 Edge TTS 合成音，不是真人录音。

## 2. 口语闯关 / 讲解练习评分（ASR 文本 + 拼音对齐 + 声学）

`lib/audio/scoring/oral_scorer.dart` + `oral_text.dart` 用于随机问答、讲解练习、行程规划，以及 `PracticeRecorder` 接入的练习页。

### 2.1 三个可解释维度

| 维度 | 计算 | full 模式权重 |
|---|---|---:|
| 内容覆盖 | 端侧 ASR 文本与参考示例 / 要点的**不带声调拼音**对齐；同音字不算错词，近音（zh/z、ch/c、sh/s、in/ing、en/eng、ang/an 及编辑距离 1）按 0.6 计；漏词、错词、冗余分别计数。有要点时总分 = 70% 序列 F1 + 30% 要点词袋覆盖率；否则只用 F1 | 50% |
| 声学表现 | 提供参考音频特征时：70% × DTW 匹配分 + 30% × 音量稳定度；没有参考音频时只评音量稳定度（有声段能量波动、低音量惩罚），并标记 `acousticReferenceMatched=false` | 20% |
| 流利度 | 75% × 停顿/有效发声占比（只惩罚 ≥0.85 s 的长停顿与过少发声）+ 25% × 语速合理性（识别音节数 ÷ 有效发声秒数；约 1.3–4.8 音节/秒不扣分，过快/过慢软扣分） | 30% |

- **绝对时长不参与公式**：录音总时长、题目参考时长 `targetSec` 只出现在结果卡「录音事实」里并注明不计分。同一段话在 `targetSec=3` 与 `targetSec=45` 的题目下得分相同；短而完整的回答不会因为比参考示例短而被扣分。
- **数字与中英混读**：先把阿拉伯数字转成中文读法（452 → 四百五十二、8.2 → 八点二），再转拼音，因此 SenseVoice 的「452米」与 Paraformer 的「四百五十二米」等价。
- **填充词**：`嗯/啊/呃/额/唔/哎/哦/噢` 不当作冗余内容；停顿与语流另算。
- **可解释输出**：`OralScore` 提供 `overall / content / acoustic / steadiness / fluency / mode / speakingSeconds / totalSeconds / targetSeconds / longestPause / pauseCount / articulationRate / expectedTokens / matchedTokens / exactTokens / nearTokens / missingTokens / wrongTokens / extraTokens / keywordCoverage / keywordsTotal / keywordsHit / missingWords / wrongWords / extraWords / acousticReferenceMatched / hintKey`。UI 用 `lib/features/oral/widgets/oral_result_card.dart` 映射到 `ScoreResultCard`。

### 2.2 降级与边界

| 情况 | 行为 |
|---|---|
| 录音 < 1.0 秒或不是可解析 WAV | `OralScorer.score` 返回 `null`，页面提示「录音太短或无法解析」，不记分、不标记已练 |
| 全程无声 / 几乎无声 | 返回 0 分与 `oral.auto.hintSilent`；结果卡不渲染分数，只提示检查麦克风 |
| 无模型 / 模型加载失败 / 识别失败 / 识别文字为空 / 识别开关关闭 / 只有填充词 | `mode=acousticOnly`，`content=null`（显示「本次未测」，不是 0 分），总分 = min(65, 55%×声学 + 45%×流利)，可信度标「低」，建议下载模型后再测 |
| 有识别文字但题目没有参考示例与要点 | 同样按 `acousticOnly` 处理，不伪造内容分 |
| 参考示例为空但有关键词 | 用要点拼接作内容对齐参考 |
| 提供了 `ReferenceItem` 参考特征 | `acoustic` 启用 DTW 匹配并标记 `acousticReferenceMatched=true` |

> 当前内置口语题没有逐题 TTS 参考音频，因此线上口语/讲解评分默认走「音量稳定度」作为声学表现（`acousticReferenceMatched=false`），内容覆盖由端侧 ASR 文字/拼音对齐承担；DTW 参考匹配能力已实现并有单测，后续补齐参考特征即可启用。

### 2.3 接入范围

- 口语闯关 `OralTaskPage`：录音结束等待端侧转写（或旧识别器终稿）后评分，展示结果卡；点「完成，查看示范」进入示范阶段后，**自己的识别文字、回放按钮与评分卡仍保留**，只有「再练一次」才重置。
- 讲解练习 `GuidePracticePage`、随机问答 `RandomQaPage`、行程规划 `ItineraryPage`：通过 `PracticeRecorder(task: ..., onScore: ...)` 接入同一套评分；自动分写入 `recordFollowScore`，未手动打自评时「标记为已练」用自动分折算 0–6 分。手动 `RubricPanel` 保留为可选的「我的自评」。
- 自动评分依赖端侧 ASR 模型；模型未下载或识别关闭时，录音、回放与「仅声音估算」仍可用。

## 3. 校准与验证

- 自动化：`test/audio/oral_scorer_test.dart`（内容匹配、同音字、漏词/错词/冗余、参考时长不影响分数、短而完整不低分、无文字封顶、长停顿、语速、静音、短音频、讲解要点与数字读法、DTW 参考匹配、折算）；`test/audio/follow_scorer_test.dart`（正确识别 + 原始 MFCC 距离大仍 ≥80、念错内容不能高分、同音/漏字/冗余、无 ASR 封顶且内容为 null、同一录音不同 `durationMs` 同分、长停顿、旧参数兼容、短/坏 WAV）；`test/features/oral/oral_auto_score_test.dart`、`test/features/oral/oral_result_card_test.dart`、`test/features/practice/practice_pages_test.dart`、`test/features/follow_read/*`（终稿等待、无模型/关闭识别降级、查看示范保留录音/识别/回放、结果卡证据与建议对应）。
- 未做真人多口音 WER / 相关性校准：权重与阈值是基于信号设计与合成音频单测的工程初值，不是经过大规模真人标注验证的心理测量参数；上线后应收集匿名化分数分布再校准，不宣称与考试分数等效。
- 识别文字可能出错，拼音对齐只能容忍同音/近音误差；不同 ASR 模型（Paraformer / SenseVoice）标点、数字与英文输出差异会影响内容分，结果卡已标注可信度与「仅供参考」。

## 4. 怎么改

- 换参考特征：`python tools/score_features.py`（依赖 soundfile / scipy / numpy）。
- 调权重与阈值：`lib/audio/scoring/oral_scorer.dart` 顶部常量、`oral_text.dart` 近音权重与 `_fuzzy`。
- 改结果卡展示：`lib/features/oral/widgets/oral_result_card.dart` 与 `lib/design/widgets/score_result_card.dart`。
- 内容更新后若新增拼音多音字问题，先核对 `pinyin` 包输出；`OralText` 已处理繁转简、全角转半角、数字读法、英文词整体 token。
