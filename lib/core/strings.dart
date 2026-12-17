import 'app_language.dart';

/// 三语文本容器。内容层（课程、生词、对话译文）都带三种语言，
/// 界面层按当前 [AppLanguage] 取用；中文永远作为主语言。
class L10nText {
  const L10nText({required this.zh, required this.en, required this.ms});

  final String zh;
  final String en;
  final String ms;

  String of(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return zh;
      case AppLanguage.en:
        return en.isNotEmpty ? en : zh;
      case AppLanguage.ms:
        return ms.isNotEmpty ? ms : (en.isNotEmpty ? en : zh);
    }
  }

  /// 除中文外的辅助译文（用于「中文 + 一行译文」的对照排版）
  String get aux {
    return en.isNotEmpty ? en : ms;
  }
}

/// 界面文案表。key 为语义化路径，值为 [中文, English, Bahasa Melayu]。
///
/// 说明：当前首版界面以中文为主，英/马文作为「已就绪的结构」提供，
/// 后续接入专业译者时只需替换本表，不影响任何页面代码。
const Map<String, List<String>> kStrings = <String, List<String>>{
  // 应用
  'app.name': <String>['旅语', 'Luyu', 'Luyu'],
  'app.tagline': <String>[
    '马来西亚旅游从业者的中文口语课',
    'Chinese speaking practice for Malaysia’s tourism front line',
    'Latihan bertutur bahasa Cina untuk barisan hadapan pelancongan Malaysia',
  ],
  'app.subtitle': <String>[
    '导游 · 酒店 · 民宿 · 餐饮 · 零售',
    'Guides · Hotels · Homestays · F&B · Retail',
    'Pemandu · Hotel · Homestay · F&B · Runcit',
  ],

  // 通用
  'common.next': <String>['下一步', 'Next', 'Seterusnya'],
  'common.back': <String>['上一步', 'Back', 'Kembali'],
  'common.skip': <String>['暂时跳过', 'Skip for now', 'Langkau buat masa ini'],
  'common.start': <String>['开始学习', 'Start learning', 'Mula belajar'],
  'common.continue': <String>['继续', 'Continue', 'Teruskan'],
  'common.done': <String>['完成', 'Done', 'Selesai'],
  'common.cancel': <String>['取消', 'Cancel', 'Batal'],
  'common.confirm': <String>['确认', 'Confirm', 'Sahkan'],
  'common.all': <String>['全部', 'All', 'Semua'],
  'common.retry': <String>['重试', 'Retry', 'Cuba lagi'],
  'common.minutes': <String>['分钟', 'min', 'minit'],
  'common.times': <String>['次', 'times', 'kali'],
  'common.words': <String>['词', 'words', 'perkataan'],
  'common.viewAll': <String>['查看全部', 'View all', 'Lihat semua'],
  'common.learned': <String>['已掌握', 'Learned', 'Dikuasai'],
  'common.today': <String>['今天', 'Today', 'Hari ini'],
  'common.week': <String>['本周', 'This week', 'Minggu ini'],
  'common.level': <String>['难度', 'Level', 'Tahap'],
  'common.pending': <String>['待接入', 'Pending', 'Belum tersedia'],

  // 导航
  'nav.home': <String>['首页', 'Home', 'Utama'],
  'nav.courses': <String>['场景课', 'Scenes', 'Senario'],
  'nav.progress': <String>['进度', 'Progress', 'Kemajuan'],
  'nav.profile': <String>['我的', 'Me', 'Saya'],
  'nav.railLabel': <String>['学习空间', 'Workspace', 'Ruang belajar'],
  'nav.railNote': <String>[
    '学习记录只保存在这台设备',
    'Progress stays on this device',
    'Kemajuan disimpan pada peranti ini'
  ],

  // 引导
  'onboard.title1': <String>[
    '把中文，\n用在真实的服务现场。',
    'Chinese that works\non the ground.',
    'Bahasa Cina yang\nboleh terus dipakai.',
  ],
  'onboard.body1': <String>[
    '从景点讲解到前台接待，每一课都对应一个真实工作场景。',
    'From site narration to front-desk check-in, every lesson maps to a real task.',
    'Daripada penerangan tempat menarik hingga daftar masuk hotel, setiap pelajaran berdasarkan tugasan sebenar.',
  ],
  'onboard.title2': <String>[
    '先选你的岗位，\n再选你的场景。',
    'Pick your role,\nthen your scene.',
    'Pilih peranan anda,\nkemudian senario anda.',
  ],
  'onboard.body2': <String>[
    '导游、前台、客房、民宿、餐饮、免税零售——内容按岗位组织。',
    'Guide, front desk, housekeeping, homestay, F&B or retail — organised by role.',
    'Pemandu, kaunter hadapan, housekeeping, homestay, F&B atau runcit — disusun mengikut peranan.',
  ],
  'onboard.title3': <String>[
    '零基础也能开口，\n每天十分钟。',
    'Start from zero,\nten minutes a day.',
    'Mula dari sifar,\nsepuluh minit sehari.',
  ],
  'onboard.body3': <String>[
    '词汇、对话、跟读、小测，一条线走完；进度自动记录。',
    'Vocabulary, dialogue, shadowing and quizzes in one line; progress is tracked.',
    'Kosa kata, dialog, ulangan dan kuiz dalam satu aliran; kemajuan direkodkan.',
  ],
  'onboard.pickRole': <String>[
    '你是哪一种岗位？',
    'Which role are you in?',
    'Apakah peranan anda?'
  ],
  'onboard.pickLevel': <String>[
    '目前的中文水平',
    'Your current Chinese level',
    'Tahap Bahasa Cina anda'
  ],
  'onboard.goal': <String>['每天的学习目标', 'Daily goal', 'Sasaran harian'],
  'onboard.enter': <String>['进入首页', 'Enter app', 'Masuk'],
  'onboard.language': <String>[
    '界面语言',
    'Interface language',
    'Bahasa antara muka'
  ],
  'onboard.tagGuide': <String>['景点讲解', 'Attraction guiding', 'Panduan tarikan'],
  'onboard.tagFront': <String>['前台接待', 'Front desk', 'Kaunter hadapan'],
  'onboard.tagServe': <String>[
    '餐饮推荐',
    'Food & drink service',
    'Perkhidmatan makanan'
  ],
  'onboard.tagScenes': <String>['{n} 个场景', '{n} scenes', '{n} senario'],
  'onboard.tagRoles': <String>['{n} 类岗位', '{n} roles', '{n} peranan'],
  'onboard.tagLevels': <String>['3 个难度', '3 levels', '3 tahap'],
  'onboard.tagPinyin': <String>['拼音对照', 'Pinyin support', 'Sokongan pinyin'],
  'onboard.tagShadow': <String>['跟读练习', 'Shadowing', 'Latihan ikut'],
  'onboard.tagQuiz': <String>['小测反馈', 'Quiz feedback', 'Maklum balas kuiz'],

  // 首页
  'home.greeting': <String>[
    '今天也一起练习',
    'Let’s practise today',
    'Mari berlatih hari ini'
  ],
  'home.todayTask': <String>['今日学习', 'Study today', 'Belajar hari ini'],
  'home.todayMinutes': <String>['学习时长', 'Study time', 'Masa belajar'],
  'home.todayActions': <String>['学习动作', 'Activities', 'Aktiviti'],
  'home.recordHint': <String>[
    '每日学习时长与动作数都来自本机真实学习记录，数据只保存在这台设备上。',
    'Daily minutes and activities come from real study actions saved on this device only.',
    'Masa dan aktiviti harian datang daripada rekod sebenar yang disimpan pada peranti ini sahaja.'
  ],
  'home.localOnly': <String>[
    '记录只保存在本机',
    'Saved on this device',
    'Disimpan pada peranti ini'
  ],
  'home.todayProgress': <String>['今日完成度', 'Today', 'Hari ini'],
  'home.resume': <String>[
    '继续上次的课',
    'Continue where you left',
    'Sambung pelajaran'
  ],
  'home.recommend': <String>['为你推荐', 'Recommended', 'Disyorkan'],
  'home.weekGoal': <String>['近七日学习', 'Last 7 days', '7 hari lepas'],
  'home.streak': <String>['连续学习', 'Streak', 'Berturut-turut'],
  'home.days': <String>['天', 'days', 'hari'],
  'home.allDone': <String>[
    '今天的任务已经全部完成',
    'All done for today',
    'Semua tugasan hari ini selesai'
  ],
  'home.todayLine': <String>[
    '今日开口一句',
    'One line for today',
    'Satu ayat hari ini'
  ],
  'home.todayLineHint': <String>[
    '听示范 · 跟读 · 在场景里用出去',
    'Listen, shadow, then use it in a scene',
    'Dengar, ikut, kemudian guna dalam senario'
  ],

  // 学习路线
  'home.route.kicker': <String>['学习路线', 'Learning path', 'Laluan belajar'],
  'home.route.title': <String>[
    '从一句，到开口',
    'From a line to real talk',
    'Dari satu ayat ke perbualan'
  ],
  'home.route.lead': <String>[
    '四步走：学一句、讲一段、进场景、开口闯关。',
    'Four steps: learn a line, tell a story, enter a scene, speak up.',
    'Empat langkah: belajar ayat, bercerita, masuk senario, bertutur.'
  ],
  'home.route.step1': <String>[
    '第一步 · 学表达',
    'Step 1 · Learn a line',
    'Langkah 1 · Belajar ayat'
  ],
  'home.route.step2': <String>[
    '第二步 · 讲一段',
    'Step 2 · Tell a story',
    'Langkah 2 · Bercerita'
  ],
  'home.route.step3': <String>[
    '第三步 · 进场景',
    'Step 3 · Enter a scene',
    'Langkah 3 · Masuk senario'
  ],
  'home.route.step4': <String>[
    '第四步 · 开口说',
    'Step 4 · Speak up',
    'Langkah 4 · Bercakap'
  ],
  'home.route.done': <String>[
    '已学 {done}/{total}',
    '{done}/{total} done',
    '{done}/{total} siap'
  ],

  // 课程
  'course.clearFilter': <String>['清空筛选', 'Clear filters', 'Kosongkan penapis'],
  'course.learned': <String>['已学', 'Learned', 'Dipelajari'],
  'course.audioReady': <String>['示范音已接入', 'Audio ready', 'Audio sedia'],
  'course.group.travel': <String>[
    '出行与接送',
    'Travel & transfers',
    'Perjalanan & pemindahan'
  ],
  'course.group.stay': <String>['住宿服务', 'Stay & hotel', 'Penginapan & hotel'],
  'course.group.dining': <String>['餐饮点单', 'Food & dining', 'Makanan & minuman'],
  'course.group.money': <String>[
    '购物与金融',
    'Shopping & money',
    'Membeli-belah & kewangan'
  ],
  'course.group.other': <String>['其他场景', 'Other scenes', 'Senario lain'],
  'course.title': <String>['场景课', 'Scene lessons', 'Pelajaran senario'],
  'course.subtitle': <String>[
    '按岗位与主题筛选',
    'Filter by role and theme',
    'Tapis mengikut peranan dan tema'
  ],
  'course.searchHint': <String>['搜索场景、关键词', 'Search scenes', 'Cari senario'],
  'course.empty': <String>[
    '没有找到相关场景',
    'No scenes found',
    'Tiada senario ditemui'
  ],
  'course.emptyHint': <String>[
    '换一个关键词，或把筛选清空试试。',
    'Try another keyword, or clear the filters.',
    'Cuba kata kunci lain atau kosongkan penapis.',
  ],

  // 情景课
  'lesson.objectives': <String>['本课目标', 'Objectives', 'Objektif'],
  'lesson.dialogue': <String>['情景对话', 'Dialogue', 'Dialog'],
  'lesson.phrases': <String>['常用表达', 'Key phrases', 'Frasa penting'],
  'lesson.pinyin': <String>['拼音', 'Pinyin', 'Pinyin'],
  'lesson.audioPending': <String>[
    '音频素材待接入',
    'Audio pending',
    'Audio belum tersedia'
  ],
  'lesson.practice': <String>['跟读练习', 'Shadowing', 'Latihan ulang'],
  'lesson.vocab': <String>['本课生词', 'Vocabulary', 'Kosa kata'],
  'lesson.quiz': <String>['做一个小测', 'Take a quiz', 'Ambil kuiz'],

  // 生词
  'vocab.title': <String>['生词卡', 'Word cards', 'Kad perkataan'],
  'vocab.add': <String>['收录词语', 'Add words', 'Tambah perkataan'],
  'vocab.addHint': <String>[
    '点选要收进生词本的词语，已收录的会打勾。',
    'Tap words to add them to your wordbook; saved ones are ticked.',
    'Ketik perkataan untuk masuk buku perkataan; yang disimpan bertanda.',
  ],
  'vocab.searchHint': <String>[
    '搜索中文或英文',
    'Search Chinese or English',
    'Cari Cina atau Inggeris'
  ],
  'vocab.noMatch': <String>[
    '没有匹配的词语',
    'No matching words',
    'Tiada perkataan sepadan'
  ],
  'vocab.added': <String>[
    '已收录 {n} 个词语',
    '{n} words saved',
    '{n} perkataan disimpan'
  ],
  'scenario.title': <String>[
    '岗位场景',
    'Work scenarios',
    'Senario kerja',
  ],
  'scenario.subtitle': <String>[
    '每个岗位三个真实工作场景',
    'Three real shifts per role',
    'Tiga senario kerja sebenar',
  ],
  'scenario.entry': <String>[
    '按岗位练：接机、入住、点单',
    'Practice by role',
    'Latihan ikut peranan',
  ],
  'common.rounds': <String>[
    '回合',
    'rounds',
    'pusingan',
  ],
  'vocab.dueSuffix': <String>[
    '个词待复习',
    'words due today',
    'perkataan perlu diulang',
  ],
  'vocab.reviewStart': <String>[
    '开始复习',
    'Start review',
    'Mula ulang kaji',
  ],
  'vocab.tap': <String>[
    '点击卡片查看释义',
    'Tap the card to reveal',
    'Ketik kad untuk makna'
  ],
  'vocab.known': <String>['认识了', 'Got it', 'Faham'],
  'vocab.review': <String>['再练一次', 'Review again', 'Ulang lagi'],
  'vocab.example': <String>['例句', 'Example', 'Contoh'],
  'vocab.progress': <String>['进度', 'Progress', 'Kemajuan'],

  // 小测
  'quiz.title': <String>['小测', 'Quiz', 'Kuiz'],
  'quiz.question': <String>['第 {n} 题', 'Question {n}', 'Soalan {n}'],
  'quiz.check': <String>['确认答案', 'Check answer', 'Semak jawapan'],
  'quiz.next': <String>['下一题', 'Next question', 'Soalan seterusnya'],
  'quiz.correct': <String>['回答正确', 'Correct', 'Betul'],
  'quiz.wrong': <String>['再想一想', 'Not quite', 'Belum tepat'],
  'quiz.finish': <String>['查看结果', 'See result', 'Lihat keputusan'],
  'quiz.result': <String>['本次成绩', 'Result', 'Keputusan'],
  'quiz.again': <String>['再测一次', 'Try again', 'Cuba lagi'],
  'quiz.backHome': <String>['返回场景', 'Back to scene', 'Kembali ke senario'],

  // 进度
  'progress.title': <String>['学习进度', 'Progress', 'Kemajuan'],
  'progress.totalTime': <String>['累计学习', 'Total time', 'Jumlah masa'],
  'progress.scenesDone': <String>['完成场景', 'Scenes done', 'Senario selesai'],
  'progress.wordsLearned': <String>[
    '掌握词汇',
    'Words learned',
    'Perkataan dikuasai'
  ],
  'progress.skills': <String>['四项能力', 'Four skills', 'Empat kemahiran'],
  'progress.weekly': <String>['近七日学习时长', 'Last 7 days', '7 hari lepas'],
  'progress.sceneList': <String>[
    '场景完成情况',
    'Scene completion',
    'Penyiapan senario'
  ],
  'progress.empty': <String>['还没有学习记录', 'No records yet', 'Belum ada rekod'],
  'progress.notStarted': <String>['未开始', 'Not started', 'Belum mula'],
  'progress.boardsHint': <String>[
    '打开详情即计入「已看」',
    'Opening a detail counts as seen',
    'Membuka butiran dikira dilihat'
  ],
  'progress.oral': <String>['口语训练', 'Spoken practice', 'Latihan lisan'],
  'progress.oralPractised': <String>[
    '练过的题',
    'Tasks practised',
    'Tugasan dilatih'
  ],
  'progress.oralSeconds': <String>['开口时长', 'Time speaking', 'Masa bertutur'],
  'progress.selfScore': <String>['自评均分', 'Avg self-score', 'Purata skor diri'],
  'progress.boards': <String>[
    '四大板块完成度',
    'Board completion',
    'Penyempurnaan papan'
  ],
  'progress.boardDone': <String>[
    '已看 {done} / {total}',
    'Seen {done} / {total}',
    'Dilihat {done} / {total}',
  ],
  'progress.follow': <String>['跟读训练', 'Shadowing', 'Latihan ikut'],
  'progress.followCount': <String>['跟读次数', 'Shadowing runs', 'Bilangan ikut'],
  'progress.followGrades': <String>[
    '自评分布（流利 / 一般 / 重来）',
    'Grades (smooth / okay / again)',
    'Gred (lancar / sederhana / ulang)',
  ],
  'settings.title': <String>['设置', 'Settings', 'Tetapan'],
  'settings.subtitle': <String>[
    '语言、外观、字号、语音与学习数据',
    'Language, appearance, text size, speech and data',
    'Bahasa, penampilan, saiz teks, suara dan data',
  ],
  'settings.backToProfile': <String>[
    '返回“我的”',
    'Back to Me',
    'Kembali ke Saya',
  ],
  'settings.audio': <String>['语音 · Audio', 'Audio', 'Audio'],
  'settings.pinyin': <String>['显示拼音', 'Show pinyin', 'Tunjuk pinyin'],
  'settings.pinyinHint': <String>[
    '讲解与对话上方显示拼音行',
    'Pinyin lines above guide and dialogue',
    'Baris pinyin di atas panduan dan dialog',
  ],
  'settings.speechRate': <String>[
    '示范音语速',
    'Sample speed',
    'Kelajuan audio contoh',
  ],
  'settings.speechRateHint': <String>[
    '浏览器语音合成；0.8 慢速适合刚开始跟读',
    'Browser speech synthesis; 0.8 is easier for beginners',
    'Sintesis suara pelayar; 0.8 lebih mudah untuk pemula',
  ],
  'settings.recognition': <String>[
    '语音识别文字',
    'Speech recognition',
    'Pengecaman pertuturan',
  ],
  'settings.recognitionHint': <String>[
    '把口头回答转成参考文字，不参与评分；关闭后只录音回放与自评。',
    'Turns your spoken answer into reference text, not scored. When off, only recording, playback and self-rating remain.',
    'Tukar jawapan lisan kepada teks rujukan, tidak dinilai. Jika ditutup, hanya rakaman, main semula dan penilaian diri.',
  ],
  'settings.asrGuideWeb': <String>[
    '网页版调用浏览器语音识别。请用 Chrome 或 Edge 在 HTTPS 或 localhost 打开并允许麦克风；Firefox 不支持，Chrome 的识别通常需要联网。',
    'The web build uses the browser speech API. Open it in Chrome or Edge on HTTPS or localhost and allow the microphone. Firefox is unsupported; Chrome recognition usually needs internet.',
    'Versi web menggunakan API pertuturan pelayar. Buka dalam Chrome atau Edge melalui HTTPS atau localhost dan benarkan mikrofon. Firefox tidak disokong; pengecaman Chrome biasanya memerlukan internet.',
  ],
  'settings.asrGuideAndroid': <String>[
    'Android 版调用系统语音识别，需要启用 Google 语音服务（或厂商识别服务）并安装中文语言包；部分国内机型没有该服务时不可用。',
    'Android uses the system speech service. Enable Google speech services (or the vendor recognizer) and install Chinese language data. Some models without it are unsupported.',
    'Android menggunakan perkhidmatan pertuturan sistem. Aktifkan perkhidmatan suara Google (atau vendor) dan pasang data bahasa Cina. Sesetengah model tanpa perkhidmatan ini tidak disokong.',
  ],
  'settings.asrGuideApple': <String>[
    'iOS / macOS 使用系统听写服务，请在系统设置中启用听写并允许麦克风。',
    'iOS / macOS use the system dictation service. Enable dictation and microphone access in system settings.',
    'iOS / macOS menggunakan perkhidmatan imlak sistem. Aktifkan imlak dan akses mikrofon dalam tetapan sistem.',
  ],
  'settings.asrGuideDesktop': <String>[
    'Windows / Linux 桌面版暂不提供语音识别，录音回放与自评不受影响；需要识别文字时请使用网页版（Chrome / Edge）或 Android 版。',
    'The Windows / Linux desktop build does not provide speech recognition yet; recording, playback and self-rating still work. Use the web build (Chrome / Edge) or Android for transcripts.',
    'Binaan desktop Windows / Linux belum menyediakan pengecaman pertuturan; rakaman, main semula dan penilaian diri tetap berfungsi. Gunakan versi web (Chrome / Edge) atau Android untuk transkrip.',
  ],
  'settings.asrProbe': <String>[
    '检测本机语音识别',
    'Check on this device',
    'Uji pada peranti ini',
  ],
  'settings.asrProbing': <String>['检测中…', 'Checking…', 'Menyemak…'],
  'settings.asrAvailable': <String>[
    '本机语音识别可用（仍需允许麦克风）',
    'Speech recognition is available (microphone permission still required)',
    'Pengecaman pertuturan tersedia (kebenaran mikrofon masih diperlukan)',
  ],
  'settings.asrUnavailable': <String>[
    '本机语音识别不可用',
    'Speech recognition unavailable on this device',
    'Pengecaman pertuturan tidak tersedia pada peranti ini',
  ],
  'settings.reading': <String>['阅读 · Reading', 'Reading', 'Bacaan'],
  'settings.textSizeHint': <String>[
    '调整整个应用的文字大小；设大后卡片和按钮会自动换行。',
    'Adjust text size across the app; cards and buttons wrap automatically.',
    'Laraskan saiz teks seluruh aplikasi; kad dan butang akan melipat baris.',
  ],
  'settings.textSizeStandard': <String>['标准', 'Standard', 'Standard'],
  'settings.textSizeLarge': <String>['大', 'Large', 'Besar'],
  'settings.textSizeXLarge': <String>['特大', 'Extra large', 'Sangat besar'],
  'settings.textSizePreview': <String>[
    '预览：您好，请问需要什么帮助？',
    'Preview: Hello, how can I help you?',
    'Pratonton: Helo, apa yang boleh saya bantu?',
  ],
  'settings.mic': <String>['麦克风权限', 'Microphone', 'Mikrofon'],
  'settings.micHint': <String>[
    '录音只留在本机浏览器内存，不上传、不落盘',
    'Audio stays in this browser tab; never uploaded',
    'Audio kekal dalam pelayar ini; tidak dimuat naik',
  ],
  'settings.micRetry': <String>['重新授权', 'Retry', 'Cuba lagi'],
  'settings.micDenied': <String>[
    '浏览器拒绝了麦克风。点「重新授权」再试一次；仍失败时检查地址栏左侧的站点权限。',
    'The browser blocked the microphone. Tap retry; if it still fails, check the site permissions in the address bar.',
    'Pelayar menyekat mikrofon. Cuba lagi; jika gagal, semak kebenaran laman.',
  ],
  'settings.clearRecordings': <String>[
    '清除我的录音',
    'Clear my recordings',
    'Padam rakaman saya',
  ],
  'settings.clearRecordingsHint': <String>[
    '清空录音、自评与跟读统计（内容阅读进度保留）',
    'Clears recordings, self-scores and shadowing stats (reading progress stays)',
    'Padam rakaman, skor diri dan statistik ikut (kemajuan bacaan kekal)',
  ],
  'settings.clearShort': <String>['清除', 'Clear', 'Padam'],
  'settings.clearRecordingsDone': <String>[
    '已清除录音与自评',
    'Recordings and self-scores cleared',
    'Rakaman dan skor diri dipadam',
  ],
  'settings.aboutSection': <String>['关于 · About', 'About', 'Tentang'],
  'settings.assets': <String>['素材', 'Assets', 'Aset'],
  'settings.assetsValue': <String>[
    '代码绘制插图与 Edge TTS 合成配音（可替换）',
    'Drawn illustrations and Edge TTS synthesised audio (replaceable)',
    'Ilustrasi lukisan dan audio sintesis Edge TTS (boleh diganti)',
  ],
  'settings.persistHint': <String>[
    '学习记录与设置保存在本机，可随时重置。',
    'Progress and settings are stored on this device and can be reset.',
    'Kemajuan dan tetapan disimpan pada peranti ini dan boleh diset semula.',
  ],
  'settings.contentVersion': <String>[
    '内容版本',
    'Content version',
    'Versi kandungan'
  ],

  // 我的
  'profile.title': <String>['我的', 'Me', 'Saya'],
  'profile.role': <String>['岗位', 'Role', 'Peranan'],
  'profile.language': <String>['界面与译文语言', 'Language', 'Bahasa'],
  'profile.languageHint': <String>[
    '中文始终是学习目标语，这里切换的是辅助译文。',
    'Chinese stays the learning language; this switches the helper translation.',
    'Bahasa Cina kekal bahasa sasaran; ini menukar terjemahan bantuan.',
  ],
  'profile.theme': <String>['外观', 'Appearance', 'Penampilan'],
  'profile.themeSystem': <String>['跟随系统', 'System', 'Ikut sistem'],
  'profile.themeLight': <String>['浅色', 'Light', 'Cerah'],
  'profile.themeDark': <String>['深色', 'Dark', 'Gelap'],
  'theme.presetTitle': <String>[
    '配色主题',
    'Colour palette',
    'Palet warna',
  ],
  'theme.preset.santai': <String>[
    '海岸绿松',
    'Coastal teal',
    'Teal pesisir',
  ],
  'theme.preset.terracotta': <String>[
    '暖砂陶土',
    'Warm terracotta',
    'Terakota hangat',
  ],
  'theme.preset.indigo': <String>[
    '槟城靛蓝',
    'Penang indigo',
    'Indigo Pulau Pinang',
  ],
  'theme.preset.rose': <String>[
    '扶桑玫红',
    'Hibiscus rose',
    'Mawar sepat',
  ],
  'profile.textSize': <String>['正文字号', 'Text size', 'Saiz teks'],
  'profile.savedWords': <String>[
    '我的生词本',
    'My wordbook',
    'Senarai perkataan saya'
  ],
  'profile.emptyTitle': <String>[
    '还没有收录生词',
    'No words saved yet',
    'Belum ada perkataan disimpan'
  ],
  'profile.emptyMessage': <String>[
    '在「生词本」里点「收录词语」把想背的词加进来；跟读、复习时点「认识了」也会自动收录。',
    'Open Wordbook and tap “Add words” to save words to review. Marking a word as known also saves it.',
    'Buka Senarai perkataan dan tekan “Tambah perkataan” untuk menyimpan perkataan ulang kaji.'
  ],
  'profile.emptyAction': <String>[
    '去生词本',
    'Open wordbook',
    'Buka senarai perkataan'
  ],
  'profile.preferences': <String>['偏好设置', 'Preferences', 'Tetapan pilihan'],
  'profile.about': <String>['关于旅语', 'About Luyu', 'Tentang Luyu'],
  'profile.aboutBody': <String>[
    '旅语是一个职业中文学习工具：内容按岗位与场景组织，目前为测试版，使用演示语料与合成配音。',
    'Luyu is a vocational Chinese learning tool. Content is organised by role and scene; this is a test build with demo material and synthesised audio.',
    'Luyu ialah alat pembelajaran Bahasa Cina vokasional. Kandungan disusun mengikut peranan dan senario; ini versi ujian dengan bahan demo dan audio sintesis.',
  ],
  'profile.reset': <String>['重置学习记录', 'Reset progress', 'Set semula kemajuan'],
  'account.section': <String>[
    '账号与更新',
    'Account & updates',
    'Akaun & kemas kini'
  ],
  'account.later': <String>['稍后再说', 'Maybe later', 'Nanti dulu'],
  'account.none': <String>['未创建', 'No profile', 'Belum dicipta'],
  'account.title': <String>['学习档案', 'Study profile', 'Profil belajar'],
  'account.create': <String>['创建学习档案', 'Create profile', 'Cipta profil'],
  'account.edit': <String>['编辑档案', 'Edit profile', 'Sunting profil'],
  'account.name': <String>['怎么称呼你', 'Your name', 'Nama anda'],
  'account.city': <String>['所在城市', 'City', 'Bandar'],
  'account.level': <String>['当前中文水平', 'Chinese level', 'Tahap Cina'],
  'account.save': <String>['保存', 'Save', 'Simpan'],
  'account.saved': <String>[
    '档案已保存在本机',
    'Saved on this device',
    'Disimpan pada peranti ini'
  ],
  'account.missing': <String>[
    '还没有创建，点这里填写',
    'Not created yet — tap to fill in',
    'Belum dicipta — ketik untuk isi'
  ],
  'account.privacy': <String>[
    '只保存在本机，不上传、不需要手机号或邮箱。',
    'Stored on this device only. No phone or email needed.',
    'Disimpan pada peranti ini sahaja.'
  ],
  'update.title': <String>['检查更新', 'Check for updates', 'Semak kemas kini'],
  'update.current': <String>['当前版本', 'Current version', 'Versi semasa'],
  'update.latest': <String>['最新版本', 'Latest version', 'Versi terkini'],
  'update.upToDate': <String>[
    '已经是最新版本',
    'You are up to date',
    'Anda sudah terkini'
  ],
  'update.unreachable': <String>[
    '暂时查不到发布信息，可打开 Releases 看看',
    'Could not reach release info — open Releases',
    'Tidak dapat capai maklumat — buka Releases'
  ],
  'update.download': <String>['去下载', 'Download', 'Muat turun'],
  'update.openReleases': <String>[
    '打开 Releases',
    'Open Releases',
    'Buka Releases'
  ],
  'update.webHint': <String>[
    '网页版刷新页面即为最新；需要离线包可下载 zip。',
    'Refresh the page for the newest web build, or download the zip.',
    'Muat semula halaman untuk versi terkini.'
  ],
  'update.notes': <String>['更新内容', 'What is new', 'Apa yang baharu'],
  'profile.resetBody': <String>[
    '将清除本机保存的课程进度、生词、测验与跟读记录，此操作不可恢复。',
    'Clears saved progress, words, quiz and shadowing records on this device. This cannot be undone.',
    'Memadam kemajuan, perkataan, kuiz dan rekod ikut yang disimpan pada peranti ini. Tidak boleh dibatalkan.',
  ],
  'profile.resetDone': <String>[
    '学习记录已重置',
    'Progress reset',
    'Kemajuan telah diset semula'
  ],
  'profile.version': <String>['版本', 'Version', 'Versi'],

  // --- 四板块（内容包） ------------------------------------------------------
  'board.section': <String>['课程内容', 'Course content', 'Kandungan kursus'],
  'board.more': <String>['查看全部', 'See all', 'Lihat semua'],
  'board.expressions.title': <String>[
    '先声夺人',
    'Opening Lines',
    'Pembuka Bicara'
  ],
  'board.expressions.kicker': <String>[
    '常用表达',
    'Everyday expressions',
    'Ungkapan harian'
  ],
  'board.expressions.lead': <String>[
    '九组高频句，从打招呼到应急',
    'Nine sets of everyday lines, from greetings to emergencies',
    'Sembilan set ayat harian, daripada sapaan hingga kecemasan',
  ],
  'board.guide.title': <String>[
    '循声入胜',
    'Following the Story',
    'Mengikut Cerita'
  ],
  'board.guide.kicker': <String>['导览讲解', 'Guided narration', 'Naratif pemandu'],
  'board.guide.lead': <String>[
    '二十四篇讲解稿，跟读成段',
    'Twenty-four scripts, read them into paragraphs',
    'Dua puluh empat skrip, baca hingga berperenggan',
  ],
  'board.dialogue.title': <String>['对答如流', 'Give and Take', 'Soal Jawab'],
  'board.dialogue.kicker': <String>[
    '情景对话',
    'Situational dialogues',
    'Dialog situasi'
  ],
  'board.dialogue.lead': <String>[
    '十二个场景，一问多答',
    'Twelve scenes, many ways to answer',
    'Dua belas senario, pelbagai jawapan',
  ],
  'board.oral.title': <String>['声入人心', 'Voiced Confidence', 'Keyakinan Suara'],
  'board.oral.kicker': <String>['口语闯关', 'Speaking drills', 'Latihan bertutur'],
  'board.oral.lead': <String>[
    '临场应变，练到能开口',
    'Think on your feet, out loud',
    'Latih spontan, bersuara',
  ],
  'board.unit.items': <String>['句', 'lines', 'baris'],
  'board.unit.scripts': <String>['篇', 'scripts', 'skrip'],
  'board.unit.exchanges': <String>['回合', 'turns', 'pusingan'],
  'board.unit.tasks': <String>['题', 'tasks', 'tugasan'],
  'board.unit.scenes': <String>['个场景', 'scenes', 'senario'],
  'board.next': <String>['接下来', 'Next step', 'Seterusnya'],
  'board.next.cta': <String>[
    '去下一站',
    'Go to next step',
    'Pergi ke langkah seterusnya'
  ],

  // 内容类型与对话主题
  'guide.kind.attraction': <String>['景点', 'Attractions', 'Tarikan'],
  'guide.kind.specialty': <String>[
    '特产',
    'Local specialties',
    'Produk tempatan'
  ],
  'guide.kind.food': <String>['美食', 'Food', 'Makanan'],
  'guide.kind.craft': <String>['手工艺', 'Crafts', 'Kraf tangan'],
  'guide.kind.service': <String>['服务', 'Service', 'Perkhidmatan'],
  'topic.directions': <String>['问路', 'Directions', 'Arah tuju'],
  'topic.payment': <String>['付款', 'Payment', 'Bayaran'],
  'topic.time': <String>['时间', 'Time', 'Masa'],
  'topic.food': <String>['点菜', 'Ordering food', 'Memesan makanan'],
  'topic.checkin': <String>['入住', 'Check-in', 'Daftar masuk'],
  'topic.room': <String>['客房', 'Room', 'Bilik'],
  'topic.dining': <String>['用餐', 'Dining', 'Makan'],
  'topic.shopping': <String>['购物', 'Shopping', 'Membeli-belah'],
  'topic.pickup': <String>['接送', 'Pickup', 'Ambil'],
  'topic.taxi': <String>['打车', 'Taxi', 'Teksi'],
  'topic.clinic': <String>['看诊', 'Clinic', 'Klinik'],
  'topic.bank': <String>['银行', 'Bank', 'Bank'],
  'board.dialogue.group.a1': <String>[
    'A1 · 日常开口',
    'A1 · Everyday',
    'A1 · Harian'
  ],
  'board.dialogue.group.a2': <String>[
    'A2 · 进阶应对',
    'A2 · Advanced',
    'A2 · Lanjutan'
  ],

  // --- 详情页 ---------------------------------------------------------------
  'detail.meaningEn': <String>['英文', 'English', 'Bahasa Inggeris'],
  'detail.meaningMs': <String>['马来语', 'Malay', 'Bahasa Melayu'],
  'detail.translationPending': <String>[
    '译文待补，先听中文',
    'Translation pending — start with the Chinese',
    'Terjemahan belum sedia — mula dengan Cina',
  ],
  'detail.keywords': <String>['关键词', 'Keywords', 'Kata kunci'],
  'detail.sentences': <String>['讲解稿', 'Script', 'Skrip'],
  'detail.exchanges': <String>['对话', 'Dialogue', 'Dialog'],
  'detail.question': <String>['问', 'Ask', 'Tanya'],
  'detail.answer': <String>['答', 'Answer', 'Jawab'],
  'detail.answerOptions': <String>[
    '可替换答句',
    'Other ways to answer',
    'Jawapan pilihan'
  ],
  'detail.listen': <String>['听一遍', 'Listen', 'Dengar'],
  'detail.playing': <String>['播放中', 'Playing', 'Sedang main'],
  'detail.playUnavailable': <String>[
    '当前设备无法播放这段素材',
    'Audio cannot be played on this device',
    'Audio tidak dapat dimainkan pada peranti ini',
  ],

  // --- 口语练习 -------------------------------------------------------------
  'oral.random': <String>['随机问答', 'Random Q&A', 'Soal jawab rawak'],
  'oral.guide': <String>['讲解练习', 'Narration practice', 'Latihan naratif'],
  'oral.itinerary': <String>['游客画像', 'Visitor profiles', 'Profil pelawat'],
  'oral.mustInclude': <String>['必须说到', 'Must include', 'Wajib sebut'],
  'oral.targetSec': <String>['目标时长', 'Target length', 'Sasaran detik'],
  'oral.second': <String>['秒', 's', 'saat'],
  'oral.sampleHidden': <String>[
    '示例答案已隐藏：先自己说一遍，再对照',
    'Sample answer hidden — say it once yourself first',
    'Jawapan contoh disembunyi — cuba dulu sendiri',
  ],
  'oral.samplePending': <String>[
    '示例答案待教研审校，暂不显示',
    'Sample answer is under review and hidden',
    'Jawapan contoh dalam semakan, disembunyi',
  ],
  'oral.rubric': <String>['评分维度', 'How you are scored', 'Kriteria penilaian'],
  'oral.start': <String>['开始录音', 'Start recording', 'Mula merakam'],
  'oral.locked': <String>[
    '先完成一次游客画像',
    'Finish a visitor profile first',
    'Siapkan satu profil pelawat dahulu',
  ],

  // --- 跟读 ----------------------------------------------------------------
  'follow.demo': <String>['示范音', 'Sample audio', 'Audio contoh'],
  'follow.record': <String>['跟读', 'Record', 'Rakam'],
  'follow.stop': <String>['停止', 'Stop', 'Henti'],
  'follow.mine': <String>['听我的', 'My take', 'Rakaman saya'],
  'follow.training': <String>[
    '跟读训练',
    'Shadowing practice',
    'Latihan ikut sebut'
  ],
  'follow.stopMine': <String>['停止播放', 'Stop', 'Hentikan'],
  'follow.unsupported': <String>[
    '此环境没有麦克风，先听示范音跟读',
    'No microphone here — follow the sample audio',
    'Tiada mikrofon di sini — ikut audio contoh',
  ],
  'follow.recorded': <String>[
    '已录 {n} 秒',
    'Recorded {n}s',
    'Dirakam {n}s',
  ],
  'follow.gradeGood': <String>['很流利', 'Smooth', 'Lancar'],
  'follow.gradeOk': <String>['一般', 'Okay', 'Sederhana'],
  'follow.gradeRetry': <String>['再来一次', 'Again', 'Cuba lagi'],
  'follow.graded': <String>[
    '已记录自评：{g}',
    'Self-grade saved: {g}',
    'Gred sendiri: {g}',
  ],
  'follow.recordAgain': <String>['再读一遍', 'Read again', 'Baca semula'],
  'follow.asrTitle': <String>[
    '你说的话（识别结果）',
    'What you said (recognized)',
    'Apa yang anda sebut (dikenali)'
  ],
  'follow.asrListening': <String>['正在听写…', 'Listening…', 'Mendengar…'],
  'follow.asrOff': <String>[
    '这台设备暂时无法识别语音，仍可录音回放和自评',
    'Speech recognition is unavailable here — recording, playback and self-rating still work',
    'Pengecaman pertuturan tidak tersedia di sini — rakaman, main balik dan penilaian kendiri masih berfungsi'
  ],
  'follow.asrDisabled': <String>[
    '语音识别已关闭，可在 设置 → 语音 中开启',
    'Speech recognition is off — enable it in Settings → Audio',
    'Pengecaman pertuturan dimatikan — aktifkan dalam Tetapan → Audio'
  ],
  'follow.asrEmpty': <String>[
    '还没有识别到文字，可以靠近麦克风再说一遍',
    'No words recognized yet — try again a little closer to the microphone',
    'Belum ada perkataan dikenali — cuba lagi lebih dekat dengan mikrofon'
  ],
  'follow.asrNote': <String>[
    '文字由系统语音服务识别，仅供参考',
    'Transcribed by your device voice service — reference only',
    'Ditaip oleh perkhidmatan suara peranti — rujukan sahaja'
  ],
  'score.overall': <String>['综合', 'Overall', 'Keseluruhan'],
  'score.pron': <String>['发音', 'Sounds', 'Sebutan'],
  'score.integrity': <String>['完整度', 'Complete', 'Kelengkapan'],
  'score.fluency': <String>['流利度', 'Flow', 'Kelancaran'],
  'score.working': <String>['正在评分…', 'Scoring…', 'Menilai…'],
  'score.unavailable': <String>[
    '这段录音暂时无法打分，先用自评',
    'Scoring unavailable for this clip — use the quick rating',
    'Penilaian tidak tersedia — guna gred pantas',
  ],
  'score.retry': <String>['重新录制', 'Record again', 'Rakam semula'],
  'score.localNote': <String>[
    '本机评分·仅供参考',
    'On-device · reference',
    'Setempat · rujukan'
  ],
  'score.tip.good': <String>[
    '很稳，保持这个节奏',
    'Steady — keep this pace',
    'Stabil — kekalkan rentak ini',
  ],
  'score.tip.syllable': <String>[
    '个别音节再清楚一点',
    'A few syllables could be clearer',
    'Beberapa suku kata kurang jelas',
  ],
  'score.tip.slow': <String>[
    '放慢一点，把每个字说完整',
    'Slow down and finish each word',
    'Perlahan sedikit, habiskan setiap perkataan',
  ],
  'score.tip.complete': <String>[
    '句子好像没说完，跟读完整句',
    'Looks like the sentence was cut — read the whole line',
    'Nampak ayat terpotong — baca penuh',
  ],

  // --- 练习台 --------------------------------------------------------------
  'practice.section': <String>['口语训练', 'Speaking practice', 'Latihan lisan'],
  'practice.randomQa': <String>['随机问答', 'Quick questions', 'Soalan pantas'],
  'practice.randomQaHint': <String>[
    '游客随口一问，限时作答',
    'A visitor asks, you answer on the clock',
    'Pelawat bertanya, anda jawab mengikut masa',
  ],
  'practice.guide': <String>['讲解练习', 'Narration practice', 'Latihan naratif'],
  'practice.guideHint': <String>[
    '照着讲解稿，说成一段',
    'Narrate the script as one piece',
    'Naratif skrip sebagai satu perenggan',
  ],
  'practice.itinerary': <String>[
    '行程规划',
    'Itinerary planning',
    'Rancang itinerari'
  ],
  'practice.itineraryHint': <String>[
    '按游客画像搭行程、给报价',
    'Build an itinerary from a visitor profile',
    'Bina itinerari daripada profil pelawat',
  ],
  'practice.openAll': <String>['全部', 'All', 'Semua'],
  'practice.sample': <String>['看示例答案', 'Show sample', 'Lihat contoh'],
  'practice.hide': <String>['收起', 'Hide', 'Sembunyi'],
  'practice.selfScore': <String>['给自己打个分', 'Rate yourself', 'Nilai sendiri'],
  'practice.passLine': <String>[
    '达标线 {n} / 6',
    'Pass line {n}/6',
    'Garis lulus {n}/6',
  ],
  'practice.rubricIncomplete': <String>[
    '评分标准待教研补全，先按当前描述自评',
    'Rubric is incomplete — self-assess with what is shown',
    'Rubrik belum lengkap — nilai dengan yang ada',
  ],
  'practice.content': <String>['内容', 'Content', 'Kandungan'],
  'practice.language': <String>['语言', 'Language', 'Bahasa'],
  'practice.fluency': <String>['流利', 'Fluency', 'Kefasihan'],
  'practice.start': <String>['开始说', 'Start', 'Mula'],
  'practice.again': <String>['再录一次', 'Record again', 'Rakam semula'],
  'practice.recording': <String>['录音中…', 'Recording…', 'Merakam…'],
  'practice.recognizing': <String>['正在识别…', 'Listening…', 'Mendengar…'],
  'practice.asrTitle': <String>[
    '识别文字（仅供参考）',
    'Recognized text (reference only)',
    'Teks dikenali (rujukan sahaja)',
  ],
  'practice.asrOff': <String>[
    '本机语音识别不可用：仍可录音回放并自评',
    'Speech recognition unavailable: recording, playback and self-rating still work',
    'Pengecaman pertuturan tidak tersedia: rakaman, main balik dan penilaian kendiri masih boleh digunakan',
  ],
  'practice.asrDisabled': <String>[
    '已关闭语音识别文字：仍可录音回放并自评（可在 设置 → 语音 中开启）',
    'Speech recognition is turned off: recording, playback and self-rating still work (enable it in Settings → Audio)',
    'Pengecaman pertuturan dimatikan: rakaman, main balik dan penilaian kendiri masih berfungsi (aktifkan dalam Tetapan → Audio)',
  ],
  'practice.guideMeta': <String>[
    '参考约 {sec} 秒 · {chars} 字 · 关键词 {keywords} 个',
    'About {sec}s · {chars} chars · {keywords} keywords',
    'Kira-kira {sec}s · {chars} aksara · {keywords} kata kunci',
  ],
  'practice.finish': <String>['说完了', 'Done', 'Selesai'],
  'practice.next': <String>['下一题', 'Next', 'Seterusnya'],
  'practice.shuffle': <String>['换一题', 'Another', 'Soalan lain'],
  'practice.mustInclude': <String>['要说到', 'Mention', 'Sebutkan'],
  'practice.question': <String>[
    '第 {n} 题 / 共 {total} 题',
    'Question {n} of {total}',
    'Soalan {n} daripada {total}',
  ],
  'practice.elapsed': <String>['用时 {n} 秒', 'Took {n}s', 'Ambil {n}s'],
  'practice.recordedNote': <String>[
    '录音只留在本次会话，刷新即清空',
    'Recordings live in this session only',
    'Rakaman kekal dalam sesi ini sahaja',
  ],
  'practice.keywords': <String>['关键词', 'Keywords', 'Kata kunci'],
  'practice.scriptPeek': <String>['讲解稿', 'Script', 'Skrip'],
  'practice.planTitle': <String>[
    '行程框架',
    'Itinerary outline',
    'Rangka itinerari'
  ],
  'practice.priceTitle': <String>['报价参考', 'Price reference', 'Rujukan harga'],
  'practice.markDone': <String>['标记为已练', 'Mark practised', 'Tanda selesai'],
  'practice.done': <String>['已练过', 'Practised', 'Sudah dilatih'],
  'practice.denied': <String>[
    '需要麦克风才能录音',
    'Microphone needed to record',
    'Perlu mikrofon untuk merakam',
  ],
  'practice.pax': <String>['{n} 人', '{n} pax', '{n} orang'],
  'practice.days': <String>['{n} 天', '{n} days', '{n} hari'],
  'practice.budget': <String>['预算 RM {n}', 'Budget RM {n}', 'Bajet RM {n}'],
  'practice.budgetLabel': <String>['预算', 'Budget', 'Bajet'],
  'practice.interests': <String>['兴趣', 'Interests', 'Minat'],
  'practice.diet': <String>['饮食', 'Diet', 'Diet'],
  'practice.startCity': <String>['从 {c} 出发', 'From {c}', 'Dari {c}'],

  // --- 新增：共三个组 / 共享标签 ----------------------------------------------
  'detail.scriptOf': <String>['讲解', 'Script', 'Skrip'],
  'detail.meaning': <String>['释义', 'Meaning', 'Makna'],
  'detail.scriptTitle': <String>['讲解稿', 'Narration', 'Skrip naratif'],
  'detail.dialogueTitle': <String>['实战对话', 'Dialogue', 'Dialog'],
  'detail.related': <String>['同类表达', 'Similar phrases', 'Ungkapan serupa'],
  'detail.useIt': <String>['学完，用出去', 'Put it to use', 'Gunakan'],
  'detail.useItHint': <String>[
    '把这一句带到接下来的内容里，换一种方式再练一遍。',
    'Carry this line into what comes next and practise it another way.',
    'Bawa ayat ini ke langkah seterusnya dan latih dengan cara lain.'
  ],
  'detail.relatedInContext': <String>[
    '这个场景里会用到的句子',
    'Lines you will use here',
    'Ayat yang akan digunakan di sini'
  ],
  'detail.practiceScript': <String>[
    '去练这一篇',
    'Practise this script',
    'Latih skrip ini'
  ],
  'detail.practiceScriptHint': <String>[
    '把这一篇讲解，在口语闯关里说成一段。',
    'Turn this script into a spoken answer in the drill.',
    'Jadikan skrip ini jawapan lisan dalam latihan.'
  ],
  'oral.questionNo': <String>['第 {n} 题', 'Question {n}', 'Soalan {n}'],
  'oral.practiceStart': <String>['开始练习', 'Start practice', 'Mula latihan'],
  'oral.practiceStop': <String>['结束练习', 'Finish', 'Tamat'],
  'oral.scriptLink': <String>['这一题来自讲解', 'From the script', 'Daripada skrip'],
  'oral.practiceRate': <String>[
    '练习完，给自己打分',
    'Rate your own attempt',
    'Nilai cubaan anda'
  ],
  'oral.practiceHint': <String>[
    '点开始后计时并录音，按目标时长大声说一遍；说完会自动生成参考分，并可回放自己的录音。',
    'Start the timer and recording, then speak aloud for the target length. A reference score is generated automatically and you can replay your recording.',
    'Mula pemasa dan rakaman, kemudian bercakap kuat sepanjang tempoh sasaran. Skor rujukan dijana secara automatik dan rakaman boleh dimain semula.',
  ],
  'oral.dim.content': <String>['内容', 'Content', 'Kandungan'],
  'oral.dim.language': <String>['语言', 'Language', 'Bahasa'],
  'oral.dim.fluency': <String>['流利', 'Fluency', 'Kefasihan'],
  'oral.scoreTotal': <String>['本次得分', 'Your score', 'Skor anda'],
  'oral.scorePass': <String>['达到过关线', 'Passed', 'Lulus'],
  'oral.scoreKeep': <String>['再练一次', 'Try again', 'Cuba lagi'],
  'oral.scoreSaved': <String>[
    '已记录本次练习。',
    'Attempt saved.',
    'Percubaan disimpan.',
  ],
  'oral.hitCount': <String>[
    '说到 {n}/{total} 个要点',
    'Covered {n}/{total} points',
    '{n}/{total} perkara disebut'
  ],
  'oral.submit': <String>['提交自评', 'Submit rating', 'Hantar penilaian'],
  'oral.sampleReveal': <String>['示例答案', 'Sample answer', 'Jawapan contoh'],
  'oral.auto.recordHint': <String>[
    '录音只保存在本机；说完可以回放自己的录音。',
    'Recordings stay on this device; replay your own take after speaking.',
    'Rakaman disimpan pada peranti ini; main semula rakaman anda selepas bercakap.',
  ],
  'oral.auto.recording': <String>['录音中…', 'Recording…', 'Merakam…'],
  'oral.auto.analyzing': <String>[
    '正在分析录音…',
    'Analysing recording…',
    'Menganalisis rakaman…',
  ],
  'oral.auto.title': <String>[
    '本机参考分',
    'On-device reference',
    'Rujukan pada peranti',
  ],
  'oral.auto.disclaimer': <String>[
    '根据说话时长、停顿与音量稳定度估算，仅供参考，不评判用词与语法。',
    'Estimated from speaking time, pauses and volume steadiness. For reference only; wording and grammar are not judged.',
    'Anggaran berdasarkan tempoh, jeda dan kestabilan suara. Untuk rujukan sahaja; perkataan dan tatabahasa tidak dinilai.',
  ],
  'oral.auto.duration': <String>['时长匹配', 'Length', 'Tempoh'],
  'oral.auto.fluency': <String>['流利度', 'Fluency', 'Kefasihan'],
  'oral.auto.steadiness': <String>['声音稳定', 'Steadiness', 'Kestabilan suara'],
  'oral.auto.playMine': <String>[
    '回放我的录音',
    'Play my recording',
    'Main rakaman saya',
  ],
  'oral.auto.stopMine': <String>['停止播放', 'Stop', 'Hentikan'],
  'oral.auto.retry': <String>['再录一次', 'Record again', 'Rakam semula'],
  'oral.auto.finish': <String>[
    '完成，查看示范',
    'Done, show sample',
    'Selesai, tunjuk contoh',
  ],
  'oral.auto.unavailable': <String>[
    '录音太短或无法解析，请再说一次（录音需至少 1 秒）。',
    'The recording is too short or could not be read. Please try again (at least 1 second).',
    'Rakaman terlalu pendek atau tidak dapat dibaca. Sila cuba lagi (sekurang-kurangnya 1 saat).',
  ],
  'oral.auto.hintGood': <String>[
    '节奏稳、停顿少，继续保持这个状态。',
    'Steady pace with few pauses — keep it up.',
    'Rentak stabil, sedikit jeda — teruskan.',
  ],
  'oral.auto.hintShort': <String>[
    '说得有点短，试着按目标时长把内容展开一些。',
    'A little short — try speaking closer to the target length.',
    'Sedikit pendek — cuba bercakap hampir dengan tempoh sasaran.',
  ],
  'oral.auto.hintPause': <String>[
    '中间停顿偏长，可以先把要点连起来说，再补细节。',
    'There is a long pause — try linking your points first, then add detail.',
    'Terdapat jeda panjang — cuba sambungkan isi utama dahulu, kemudian tambah butiran.',
  ],
  'oral.auto.hintLong': <String>[
    '说得比较久，看看能不能用更短的时间说明白。',
    'Longer than target — see if you can say it more concisely.',
    'Lebih panjang daripada sasaran — cuba nyatakan dengan lebih ringkas.',
  ],
  'oral.auto.hintSteady': <String>[
    '音量不太稳定，靠近麦克风、保持均匀语速试试。',
    'Volume varies a lot — move closer to the mic and keep an even pace.',
    'Kelantangan tidak sekata — dekatkan mikrofon dan kekalkan rentak.',
  ],
  'oral.auto.hintSilent': <String>[
    '没有检测到说话声，检查麦克风后再说一遍。',
    'No speech detected — check your microphone and try again.',
    'Tiada suara dikesan — semak mikrofon dan cuba lagi.',
  ],

  // --- 分级与岗位（v0.6.1）---------------------------------------------------
  'level.guide.title': <String>[
    '分级标准',
    'Level guide',
    'Panduan tahap',
  ],
  'level.guide.intro': <String>[
    '旅语用三个等级标记练习难度，参照 CEFR 自我评估描述，并结合文旅岗位场景写成可以直接开口练的句子。',
    'Luyu marks practice difficulty with three levels, based on the CEFR self-assessment descriptors and written as ready-to-practise lines for tourism roles.',
    'Luyu menandakan tahap latihan dengan tiga peringkat, berdasarkan penerangan penilaian kendiri CEFR dan ditulis sebagai ayat sedia untuk dilatih bagi peranan pelancongan.',
  ],
  'level.a0.short': <String>['Pre-A1', 'Pre-A1', 'Pra-A1'],
  'level.a0.name': <String>['起步', 'Getting started', 'Permulaan'],
  'level.a0.desc': <String>[
    '能听懂并说出单句、常用服务用语；不认识汉字也可以借助拼音开口。',
    'Understand and say single sentences and everyday service phrases; pinyin support helps you start before reading characters.',
    'Memahami dan menyebut ayat tunggal serta frasa perkhidmatan harian; sokongan pinyin membantu anda bermula.',
  ],
  'level.a1.short': <String>['A1', 'A1', 'A1'],
  'level.a1.name': <String>['入门', 'Beginner', 'Permulaan'],
  'level.a1.desc': <String>[
    '能围绕熟悉的日常和岗位场景，用完整短句完成简单问答。',
    'Hold simple question-and-answer exchanges in familiar everyday and workplace situations using short complete sentences.',
    'Bertanya jawab mudah dalam situasi harian dan tempat kerja yang biasa menggunakan ayat pendek yang lengkap.',
  ],
  'level.a2.short': <String>['A2', 'A2', 'A2'],
  'level.a2.name': <String>['基础', 'Elementary', 'Asas'],
  'level.a2.desc': <String>[
    '能就工作与旅行中的常见情境说明情况、提出请求，并听懂稍长的表达。',
    'Explain situations and make requests in common work and travel settings, and follow slightly longer speech.',
    'Menjelaskan keadaan dan membuat permintaan dalam situasi kerja dan perjalanan biasa, serta memahami pertuturan yang lebih panjang.',
  ],
  'level.guide.footnote': <String>[
    'Pre-A1 是进入 A1 之前的起步阶段（内容源与旧版代码里记作 A0），不等同于 CEFR 正式等级。CEFR 等级描述参考欧洲委员会（Council of Europe）自我评估表。',
    'Pre-A1 is a starter stage before A1 (recorded as A0 in the content source and older code) and is not a formal CEFR level. CEFR descriptors follow the Council of Europe self-assessment grid.',
    'Pre-A1 ialah peringkat permulaan sebelum A1 (direkodkan sebagai A0 dalam sumber kandungan dan kod lama) dan bukan tahap rasmi CEFR. Penerangan CEFR merujuk grid penilaian kendiri Majlis Eropah.',
  ],
  'level.guide.close': <String>['知道了', 'Got it', 'Faham'],
  'account.role': <String>['岗位', 'Role', 'Peranan'],
  'account.roleHint': <String>[
    '换岗位后，首页的岗位短句与推荐顺序会跟着调整。',
    'Changing your role adjusts the job phrases and recommendation order on Home.',
    'Menukar peranan akan menyesuaikan frasa pekerjaan dan susunan cadangan di Laman Utama.',
  ],
  'account.levelGuide': <String>[
    '查看等级标准',
    'View level guide',
    'Lihat panduan tahap',
  ],
  'profile.rolePhrases': <String>['岗位短句', 'Job phrases', 'Frasa pekerjaan'],
  'rolePhrases.title': <String>['岗位短句', 'Job phrases', 'Frasa pekerjaan'],
  'rolePhrases.lead': <String>[
    '把最常用的岗位句练顺，遇到客人时不慌。',
    'Practise the lines you use most so you feel ready when a guest arrives.',
    'Latih ayat pekerjaan yang paling kerap digunakan supaya anda lebih yakin ketika melayan tetamu.',
  ],
  'rolePhrases.count': <String>['{n} 句', '{n} lines', '{n} ayat'],
  'rolePhrases.empty': <String>[
    '这个岗位还没有短句',
    'No job phrases yet',
    'Belum ada frasa pekerjaan',
  ],
  'rolePhrases.emptyHint': <String>[
    '可以在内容源里为这个岗位补充句子。',
    'You can add lines for this role in the content source.',
    'Anda boleh menambah ayat untuk peranan ini dalam sumber kandungan.',
  ],
  'rolePhrases.levelDone': <String>[
    '{done}/{total} 句练过',
    '{done}/{total} practised',
    '{done}/{total} dilatih',
  ],
  'home.rolePhrases.kicker': <String>[
    '按你的岗位',
    'For your role',
    'Ikut peranan anda'
  ],
  'home.rolePhrases.title': <String>[
    '{role} · 岗位短句',
    '{role} · Job phrases',
    '{role} · Frasa pekerjaan',
  ],
  'home.rolePhrases.lead': <String>[
    '先练最常用的现场用语，点开就能听示范。',
    'Start with the lines you use most — open one to hear a model.',
    'Mulakan dengan ayat yang paling kerap digunakan — buka untuk mendengar contoh.',
  ],
  'home.rolePhrases.action': <String>['去练', 'Practise', 'Latih'],
  'board.expressions.roleTag': <String>['我的岗位', 'My role', 'Peranan saya'],
  'courses.levelGuide': <String>['等级说明', 'Level guide', 'Panduan tahap'],
};

/// 轻量文案查找器（不引入 intl / flutter_localizations，保持零依赖）。
class Strings {
  const Strings(this.language);

  final AppLanguage language;

  String t(String key) {
    final List<String>? row = kStrings[key];
    if (row == null || row.length < 3) {
      return key;
    }
    return row[language.index];
  }

  /// 带占位符的文案，例如 `quiz.question` = '第 {n} 题'
  String tn(String key, Map<String, String> values) {
    String result = t(key);
    values.forEach((String k, String v) {
      result = result.replaceAll('{$k}', v);
    });
    return result;
  }
}
