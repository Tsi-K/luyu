# 本机跟读评分说明

## 它在做什么

1. 录一段 3–60 秒的普通话，前端统一转成 **16 kHz 单声道 PCM**：
   - Web：`getUserMedia` + `AudioContext`（`web/luyu_audio.js`），线性重采样到 16k；
   - Android / iOS：`record` 直接录成 16kHz WAV；
   - Windows：与 Android 共用 `record` 录成 16kHz WAV（v0.1.4 起接入）。
2. `lib/audio/scoring/mfcc.dart` 提取 25ms 窗 / 10ms 步长 / 26 Mel / 13 维 MFCC 与每帧能量，
   逐句倒谱均值归一化（CMN）。
3. `lib/audio/scoring/dtw.dart` 做带 Sakoe-Chiba 带宽（max(20, 0.3×max(n,m))）的动态时间规整，
   得到对齐路径、路径均距、完整率、速度斜率。
4. `follow_scorer.dart` 汇总为三项分：

   | 维度 | 计算 | 权重 |
   |---|---|---|
   | 发音 | 100 − 14 × 参考路径均距 | 60% |
   | 完整 | 覆盖率与时长比扣分 | 22% |
   | 流利 | 100 − 45·|ln(时长比)| − 15·|斜率偏差| | 18% |

   综合分低于 0.6 秒的录音直接提示「太短」，不硬打分。

5. 参考特征来自 `tools/score_features.py` 离线生成（与 Dart 侧同参数），
   导出 int8 量化 + base64 到 `assets/content/features/guide_mfcc.json`（723 条，约 4.1 MB）；内容更新后重跑 `python tools/score_features.py`（依赖 `soundfile` + `scipy`）。
   参考音全部来自 Edge TTS，不是真人录音，因此分数是**练习参考分**。

## 口语闯关的本机参考分（没有参考音频时）

`lib/audio/scoring/oral_scorer.dart` 对口语闯关的录音做纯声学估算，不解码文字：

| 维度 | 计算 | 权重 |
|---|---|---|
| 时长匹配 | 有效说话秒数 ÷ 参考时长，过短按幂次扣分，超长最多扣 12 | 35% |
| 流利度 | 100 起算；发声帧占比 < 0.5 时最多扣 20；只有 ≥0.85s 的长停顿才扣分（每个 3 分起，超过部分每 0.1s 加扣 0.6，最多 13 分）；正常换气与句间停顿不扣分 | 40% |
| 声音稳定 | 100 − 22 × 有效段能量标准差（限制 45–100），音量偏低再 ×0.85 | 25% |

**参考时长**：`OralScorer.expectedSeconds(task)` 取示例答案的汉字 / 字母 / 数字数，按约 132 字/分钟（2.2 字/秒）估算并取整（下限 4 秒、上限 480 秒）；再按题型保底：随机问答 10 秒、讲解练习 45 秒、行程规划 90 秒。示例答案为空的题退回 `targetSec`，有 `targetSec` 时最终时长不超过它（`targetSec` 小于保底时以保底为准）。

**语音识别**：口语闯关可选调用 `speech_to_text`（浏览器 / Android / Windows 的具体能力因平台而异，Windows 需要系统语音识别与对应语言包，浏览器通常需要 Chrome/Edge 与联网识别服务）显示识别文字；文字仅作参考展示，**不参与评分**。设置 → 语音可关闭识别文字（仅录音 + 回放），并可一键检测本机识别服务；不可用时自动降级为只录音 + 回放。

录音短于 1 秒或不是 16-bit PCM WAV 时返回「无法解析」并提示重录；全程无声给 0 分并提示检查麦克风。
界面明确标注「本机参考分 · 不评判用词与语法」，结果记入跟读最佳分并折算 0–6 分记入练习记录。

## 它不是什么

- 不是普通话水平测试或官方测评的替代品，不对外主张分数与考试等效；口语闯关参考分不评判内容、词汇、语法与发音准确度；
- 不做声调单独打分（目前合在发音分里），也不识别人声以外噪声；
- 分数在同一设备同一环境下横向可比，跨设备（不同麦克风）会有偏差。

## 怎么改

换参考特征：`python tools/score_features.py`（依赖 soundfile / scipy / numpy）。
调权重：`lib/audio/scoring/follow_scorer.dart` 顶部常量。
云端评测：`docs/plans/v0.2.0-follow-scoring.md` 给了 A/B/C 三种接法与开关位，未接入前不要宣传。
