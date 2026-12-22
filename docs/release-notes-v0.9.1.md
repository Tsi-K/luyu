# 旅语 Lvyu v0.9.1

这一版让切换与悬停反馈更连贯，为语音挑战补上可解释的本机参考分，并让每一处示范读音都能暂停、继续，在开始录音时自动让位给麦克风。

## 1. 导航与交互动效

- **底部导航高亮滑动**：选中高亮从每个标签各自动画改为独立药丸，切换一级标签时沿横向滑到新位置；图标用淡入 + 轻微缩放切换，文字颜色与字重同步过渡。
- **桌面侧栏高亮滑动**：侧栏选中块沿纵向滑到新标签，展开与收起共用同一组坐标；折叠后只保留图标与 Tooltip，不丢当前标签。
- **鼠标悬停与按下**：底部 / 侧栏导航项悬停时出现柔和的品牌色底（侧栏另加轻微横向偏移与图标色强调），并轻微放大；按下缩回 0.96–0.97 倍，松开恢复。手型光标、读屏语义与原有点击目标均保留。
- **页面切换与细节**：一级标签切换时页面做一次短促的淡入 + 横向轻移，方向跟随标签顺序，底层仍是 `IndexedStack`，滚动位置、录音与输入状态不丢。评分卡维度条增加从左到右的填充动画。所有 `AppMotion` 新动效在系统开启「减弱动态效果」时直接落到终态。

## 2. 语音挑战评分

- **统一评分能力**：`PracticeRecorder` 新增可选 `referenceText` / `scoringKeywords` / `scoringTargetSeconds`，没有 `OralTask` 也能走与口语闯关相同的 `OralScorer` 本机评分。
- **语音挑战三维参考分**：录音结束、端侧离线 ASR 给出终稿后，用「内容对齐 45% + 要点覆盖 25% + 流利节奏 30%」对照目标句、关键词与有效发声 / 停顿 / 语速，结果卡标题为「语音挑战 · 本机参考分」，显示各维得分、权重、证据与最多两条可执行建议，并把最高参考分记录到学习档案。它仍只依据文字与节奏，不比较音色、声调或声学相似度，也不冒充教师评分。
- **诚实未出分**：模型未下载、识别关闭、无可用终稿、全程无声或录音太短时，不显示数字分数、不写 0 分或封顶低分，只显示「语音挑战 · 本次未出分」、录音事实与下一步建议（例如先下载离线模型）。
- **星级流程保留**：原有的识别文字、回放、自评 3 星 / 2 星与错题回炉继续保留；本机参考分帮助练习，不替代学习者自评。完成后也会回显本次参考分。

## 3. 示范音暂停 / 继续与录音自动停播

- **播放器能力**：`SpeechPlayer` 新增 `paused`、`pause()`、`resume()`。
  - 随包 mp3 素材用 `audioplayers` 暂停 / 继续，保持播放位置；
  - Android / iOS / macOS 的 `flutter_tts` 通过回调状态机与暂停后再次朗读同一文本续播；
  - Web 桥新增 `pauseTts / resumeTts / pauseAsset / resumeAsset`，并让 `stopTts / stopAsset` 正确结束在途 Promise；
  - Windows 桌面后端改为 `System.Speech.SpeechSynthesizer.SpeakAsync`，PowerShell 子进程在朗读循环中从标准输入接收 `PAUSE / RESUME`，停止时仍直接终止子进程，不依赖有缺陷的 WinRT 插件。
- **统一按钮状态机**：新增 `SpeechPlaybackToggle`，自动处理空闲 / 启动 / 播放 / 暂停、同一时刻只播一段、切到另一段时停掉上一段、组件销毁时停播。播放中按钮显示声波与「暂停」，暂停后换成播放三角与「继续播放」，继续不会重新调用开始回调或从头朗读。表达详情、讲解稿 / 对话详情、跟读条、随机问答、讲解练习、关卡听示范、启蒙营、错题回炉的控制按钮均已接入。
- **开始录音自动停播**：跟读条、口语练习 / 语音挑战 / 讲解练习 / 随机问答 / 行程共用的录音条，以及口语题页面在启动麦克风前都会 `await` 停掉当前示范音（包括已暂停的会话），避免麦克风与朗读重叠；开始录音后，对应的示范音按钮回到空闲态。
- **新增三语文案**：`audio.pause / audio.resume / audio.paused`。

## 验证与升级

- `flutter analyze --no-fatal-infos` 无问题；全量 `flutter test --no-pub` **509 passed / 1 skipped / 0 failed**；`flutter build web --release` 成功。
- 版本 `0.9.1+37` / `AppMeta.version=0.9.1`（三段版本号）；主分支与标签 CI 构建 Windows / Android / Web 产物并校验签名。
- 真实扬声器下的暂停位置、浏览器语音合成暂停差异与手机 TTS 交互仍以目标设备实际运行验收为准；本地自动化覆盖端口状态机、按钮 / 页面行为与后端静态契约。
- Windows 0.8.3+、Android 0.8.1+ 可在「我的 → 检查更新」应用内升级。

## 下载

- Windows 安装版：<https://github.com/Tsi-K/lvyu/releases/latest/download/lvyu-windows-setup.exe>
- Windows 免安装版：<https://github.com/Tsi-K/lvyu/releases/latest/download/lvyu-windows.zip>
- Android 安装包：<https://github.com/Tsi-K/lvyu/releases/latest/download/lvyu-android.apk>
- 网页版：<https://tsi-k.github.io/lvyu/>
