# v0.1.3 — 本机跟读打分与讲解配图

## 新增

- 跟读打分：录完立刻在本机算出发音、完整、流利三项与综合分，逐音节条显示哪句不准。
- 讲解练习逐句跟读：先点句子，再跟读，按句评分；参考特征覆盖全部 188 条示范音。
- 10 个讲解专题的真实配图（Wikimedia Commons，许可与作者逐个列于 `docs/IMAGE_CREDITS.md`）。

## 修复

- 讲解练习页的 follow strip 之前只能三档自评，现在匹配到示范音即走评分。
- 网页录音改用 PCM 通道，兼容 MediaRecorder 不可用的浏览器；iOS / Android 录成 16kHz WAV。

## 已知限制

- Windows 桌面端音频仍为占位（录放音未接 `just_audio` / `record`）。
- 跟读分是「练习参考分」，不是考试评分；不要用它对外宣称可替代官方测评。
- 云端评测未接；`docs/plans/v0.2.0-follow-scoring.md` 保留方案与开关位。
