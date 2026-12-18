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
  'common.backButton': <String>['返回', 'Back', 'Kembali'],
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
  'nav.academy': <String>['通关', 'Journey', 'Misi'],
  'nav.progress': <String>['进度', 'Progress', 'Kemajuan'],
  'nav.profile': <String>['我的', 'Me', 'Saya'],
  'nav.railLabel': <String>['学习空间', 'Workspace', 'Ruang belajar'],
  'nav.railNote': <String>[
    '今天也练一句，现场更从容',
    'One line a day, more ease on the floor',
    'Satu ayat sehari, lebih tenang di tempat kerja'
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
    '每天练一点，把学过的句子带进下一次值班。',
    'A little practice each day brings the lines into your next shift.',
    'Sedikit latihan setiap hari membawa ayat yang dipelajari ke syif seterusnya.'
  ],
  'home.localOnly': <String>[
    '今天，又向前一步',
    'One step further today',
    'Satu langkah lagi hari ini'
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
    '示范音语速；0.8 慢速适合刚开始跟读',
    'Sample audio speed; 0.8 is easier for beginners',
    'Kelajuan audio contoh; 0.8 lebih mudah untuk pemula',
  ],
  'settings.recognition': <String>[
    '语音识别文字',
    'Speech recognition',
    'Pengecaman pertuturan',
  ],
  'settings.recognitionHint': <String>[
    '把口头回答转成文字，用于口语、讲解与跟读的本机参考评分和回显；首次使用需先下载离线模型。关闭后只保留录音回放与仅声学估算。',
    'Turns your spoken answer into text for on-device reference scoring and display in speaking, guide and shadowing practice. Download the offline model first. When off, recording, playback and acoustic-only estimates remain.',
    'Tukar jawapan lisan kepada teks untuk skor rujukan pada peranti dan paparan dalam latihan bertutur, panduan serta ikut bacaan. Muat turun model luar talian dahulu. Jika ditutup, rakaman, main semula dan anggaran akustik sahaja kekal.',
  ],
  'settings.asrGuideWeb': <String>[
    '网页版在浏览器内离线识别：首次使用会下载所选模型，校验后保存在本次页面内存里（刷新后需重新载入）；请允许麦克风并在 HTTPS 或 localhost 打开。',
    'The web build recognises speech offline inside the browser. On first use it downloads the chosen model, verifies it and keeps it in this page’s memory (reload after refresh). Allow the microphone and open via HTTPS or localhost.',
    'Versi web mengenal pasti pertuturan secara luar talian dalam pelayar. Pada penggunaan pertama ia memuat turun model pilihan, mengesahkannya dan menyimpannya dalam memori halaman ini (muat semula selepas muat ulang). Benarkan mikrofon dan buka melalui HTTPS atau localhost.',
  ],
  'settings.asrGuideAndroid': <String>[
    'Android 版在本机离线识别：首次使用需联网下载所选模型到应用私有目录，校验后之后断网也能识别；请允许麦克风。',
    'Android recognises speech offline on this device. The first use downloads the chosen model into the app’s private storage and verifies it; after that it works without a network. Allow the microphone.',
    'Android mengenal pasti pertuturan secara luar talian pada peranti ini. Penggunaan pertama memuat turun model pilihan ke storan peribadi aplikasi dan mengesahkannya; selepas itu ia berfungsi tanpa rangkaian. Benarkan mikrofon.',
  ],
  'settings.asrGuideApple': <String>[
    'iOS / macOS 版在本机离线识别：首次使用需联网下载所选模型到应用私有目录，校验后之后可离线使用；请允许麦克风。',
    'iOS / macOS recognise speech offline on this device. The first use downloads and verifies the chosen model in the app’s private storage; afterwards it works offline. Allow the microphone.',
    'iOS / macOS mengenal pasti pertuturan secara luar talian pada peranti ini. Penggunaan pertama memuat turun dan mengesahkan model pilihan dalam storan peribadi aplikasi; selepas itu ia berfungsi luar talian. Benarkan mikrofon.',
  ],
  'settings.asrGuideDesktop': <String>[
    'Windows / Linux 桌面版在本机离线识别：首次使用需联网下载所选模型到用户数据目录（不写安装目录），校验后断网也能识别；录音回放与自评不受影响。',
    'The Windows / Linux desktop build recognises speech offline on this device. The first use downloads and verifies the chosen model in your user data folder (not the install folder); afterwards it works offline. Recording, playback and self-rating still work.',
    'Binaan desktop Windows / Linux mengenal pasti pertuturan secara luar talian pada peranti ini. Penggunaan pertama memuat turun dan mengesahkan model pilihan dalam folder data pengguna (bukan folder pemasangan); selepas itu ia berfungsi luar talian. Rakaman, main semula dan penilaian diri tetap berfungsi.',
  ],
  'settings.asrProbe': <String>[
    '检测模型是否就绪',
    'Check model readiness',
    'Semak kesediaan model',
  ],
  'settings.asrProbing': <String>['检测中…', 'Checking…', 'Menyemak…'],
  'settings.asrAvailable': <String>[
    '识别模型已就绪，可以离线转写（仍需允许麦克风）',
    'Recognition model is ready for offline transcription (microphone permission still required)',
    'Model pengecaman sedia untuk transkripsi luar talian (kebenaran mikrofon masih diperlukan)',
  ],
  'settings.asrUnavailable': <String>[
    '识别模型尚未就绪：请先在上方下载所选模型',
    'Recognition model is not ready yet — download the selected model above first',
    'Model pengecaman belum sedia — muat turun model pilihan di atas dahulu',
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
  'font.title': <String>[
    '分语言字体',
    'Fonts by language',
    'Jenis huruf mengikut bahasa',
  ],
  'font.subtitle': <String>[
    '中、英、马来文各三款 · 随包离线可用',
    'Three choices each for Chinese, English and Malay · bundled offline',
    'Tiga pilihan setiap satu untuk Cina, Inggeris dan Melayu · disertakan luar talian',
  ],
  'font.hint': <String>[
    '为三种语言各选一款字体。界面使用该语言时全局生效，下方预览即时可见；全部随包离线可用。',
    'Pick a typeface for each language. It applies across the app whenever the interface uses that language; previews update instantly. All fonts are bundled offline.',
    'Pilih jenis huruf untuk setiap bahasa. Ia dipakai di seluruh aplikasi apabila antara muka menggunakan bahasa itu; pratonton dikemas kini serta-merta. Semua font disertakan luar talian.',
  ],
  'font.current': <String>['当前界面', 'Current', 'Semasa'],
  'font.preview': <String>['预览', 'Preview', 'Pratonton'],
  'font.system': <String>['系统默认', 'System', 'Sistem'],
  'font.group.zh': <String>['中文', 'Chinese', 'Cina'],
  'font.group.en': <String>['英文', 'English', 'Inggeris'],
  'font.group.ms': <String>['马来文', 'Bahasa Melayu', 'Bahasa Melayu'],
  'font.zh.sans': <String>['思源黑体', 'Noto Sans SC', 'Noto Sans SC'],
  'font.zh.serif': <String>['思源宋体', 'Noto Serif SC', 'Noto Serif SC'],
  'font.en.inter': <String>['Inter', 'Inter', 'Inter'],
  'font.en.merriweather': <String>[
    'Merriweather',
    'Merriweather',
    'Merriweather',
  ],
  'font.ms.notoSans': <String>['Noto Sans', 'Noto Sans', 'Noto Sans'],
  'font.ms.andika': <String>['Andika', 'Andika', 'Andika'],
  'font.sample.zh': <String>[
    '旅语 · 从一句你好，到从容应对每一场接待。',
    '旅语 · 从一句你好，到从容应对每一场接待。',
    '旅语 · 从一句你好，到从容应对每一场接待。',
  ],
  'font.sample.en': <String>[
    'Luyu · Clear words for every visitor you welcome.',
    'Luyu · Clear words for every visitor you welcome.',
    'Luyu · Clear words for every visitor you welcome.',
  ],
  'font.sample.ms': <String>[
    'Luyu · Bahasa yang jelas untuk setiap tetamu.',
    'Luyu · Bahasa yang jelas untuk setiap tetamu.',
    'Luyu · Bahasa yang jelas untuk setiap tetamu.',
  ],
  'settings.mic': <String>['麦克风权限', 'Microphone', 'Mikrofon'],
  'settings.micHint': <String>[
    '录音用于回放与练习反馈，请对着麦克风清楚作答',
    'Recordings are used for playback and practice feedback',
    'Rakaman digunakan untuk main semula dan maklum balas latihan',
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
    '图文并茂的职业中文课程与示范发音',
    'Illustrated vocational Chinese lessons with model pronunciation',
    'Pelajaran Bahasa Cina vokasional bergambar dengan sebutan contoh',
  ],
  'settings.persistHint': <String>[
    '调整会立即生效；如需重新开始，可在下方重置学习记录。',
    'Changes apply immediately. If you want a fresh start, reset your progress below.',
    'Perubahan berkuat kuasa serta-merta. Untuk mula semula, set semula kemajuan di bawah.',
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
    '旅语是一个职业中文学习工具：内容按岗位与真实服务场景组织，从零基础到独立兜底，陪你一步步开口。',
    'Luyu is a vocational Chinese learning tool. Lessons follow real roles and service scenes, from first words to handling difficult moments on your own.',
    'Luyu ialah alat pembelajaran Bahasa Cina vokasional. Pelajaran mengikut peranan dan senario perkhidmatan sebenar, daripada perkataan pertama hingga menangani situasi sukar.',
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
    '档案已更新',
    'Profile updated',
    'Profil dikemas kini'
  ],
  'account.missing': <String>[
    '还没有创建，点这里填写',
    'Not created yet — tap to fill in',
    'Belum dicipta — ketik untuk isi'
  ],
  'account.privacy': <String>[
    '填写后可以随时回来修改，让我们更懂你的学习需要。',
    'You can come back and change this any time so recommendations fit you better.',
    'Anda boleh mengubahnya bila-bila masa supaya cadangan sesuai dengan anda.'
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
  'update.downloadInstall': <String>[
    '下载并安装',
    'Download & install',
    'Muat turun & pasang',
  ],
  'update.noAssetHint': <String>[
    '本次发布暂未提供 Android 安装包，可打开 Releases 查看。',
    'No Android package in this release yet — open Releases to check.',
    'Pakej Android belum tersedia dalam keluaran ini — buka Releases untuk menyemak.',
  ],
  'update.downloading': <String>[
    '正在下载 {pct}% · {received} / {total} MB',
    'Downloading {pct}% · {received} / {total} MB',
    'Memuat turun {pct}% · {received} / {total} MB',
  ],
  'update.downloadingUnknown': <String>[
    '正在下载 · 已接收 {received} MB',
    'Downloading · {received} MB received',
    'Memuat turun · {received} MB diterima',
  ],
  'update.cancelDownload': <String>[
    '取消下载',
    'Cancel download',
    'Batal muat turun',
  ],
  'update.verifying': <String>[
    '正在校验安装包…',
    'Verifying package…',
    'Mengesahkan pakej…',
  ],
  'update.installing': <String>[
    '正在调起系统安装程序…',
    'Opening system installer…',
    'Membuka pemasang sistem…',
  ],
  'update.permissionHint': <String>[
    '请在系统设置中允许“旅语”安装未知应用，返回后会自动继续。',
    'Allow Luyu to install unknown apps in system settings; we will continue when you return.',
    'Benarkan Luyu memasang aplikasi tidak diketahui dalam tetapan sistem; kami akan teruskan apabila anda kembali.',
  ],
  'update.installPrompted': <String>[
    '已打开系统安装界面，请按提示完成安装。',
    'The system installer is open — follow the prompts to finish.',
    'Pemasang sistem dibuka — ikut arahan untuk selesai.',
  ],
  'update.installAgain': <String>[
    '重新调起安装',
    'Open installer again',
    'Buka pemasang semula',
  ],
  'update.continueInstall': <String>[
    '继续安装',
    'Continue installing',
    'Teruskan memasang',
  ],
  'update.cancelled': <String>[
    '已取消下载',
    'Download cancelled',
    'Muat turun dibatalkan',
  ],
  'update.button.downloading': <String>[
    '下载中 {pct}%',
    'Downloading {pct}%',
    'Memuat turun {pct}%',
  ],
  'update.button.verifying': <String>[
    '校验中…',
    'Verifying…',
    'Mengesahkan…',
  ],
  'update.button.installing': <String>[
    '正在安装…',
    'Installing…',
    'Memasang…',
  ],
  'update.failure.unsupported': <String>[
    '当前平台仅支持打开下载页。',
    'This platform only supports opening the download page.',
    'Platform ini hanya menyokong membuka halaman muat turun.',
  ],
  'update.failure.missingAsset': <String>[
    '发布页暂时没有可用的 Android 安装包。',
    'This release has no Android package available yet.',
    'Keluaran ini belum mempunyai pakej Android yang tersedia.',
  ],
  'update.failure.network': <String>[
    '下载失败：网络连接中断，请检查网络后重试。',
    'Download failed: the connection was interrupted. Check your network and try again.',
    'Muat turun gagal: sambungan terputus. Semak rangkaian dan cuba lagi.',
  ],
  'update.failure.server': <String>[
    '下载失败：服务器返回异常，请稍后重试。',
    'Download failed: the server returned an error. Try again later.',
    'Muat turun gagal: pelayan mengembalikan ralat. Cuba lagi nanti.',
  ],
  'update.failure.checksum': <String>[
    '安装包校验失败（内容不完整或被篡改），请重新下载。',
    'Package verification failed (incomplete or altered) — download it again.',
    'Pengesahan pakej gagal (tidak lengkap atau diubah) — muat turun semula.',
  ],
  'update.failure.storage': <String>[
    '保存安装包失败，请检查存储空间后重试。',
    'Could not save the package. Check free storage and try again.',
    'Gagal menyimpan pakej. Semak ruang storan dan cuba lagi.',
  ],
  'update.failure.permission': <String>[
    '尚未允许安装未知应用，请授权后再试。',
    'Permission to install unknown apps is not granted yet.',
    'Kebenaran memasang aplikasi tidak diketahui belum diberikan.',
  ],
  'update.failure.signature': <String>[
    '安装包签名与当前版本不一致，已停止安装。若你使用的是 0.1.0–0.1.2 早期版本，请先备份学习记录，再卸载重装 0.8.1 或更新版。',
    'The package signature does not match this app — installation stopped. If you are on an early 0.1.0–0.1.2 build, back up your progress, uninstall it, then install 0.8.1 or later.',
    'Tandatangan pakej tidak sepadan dengan aplikasi ini — pemasangan dihentikan. Jika anda menggunakan binaan awal 0.1.0–0.1.2, sandarkan kemajuan, nyahpasang, kemudian pasang 0.8.1 atau lebih baharu.',
  ],
  'update.failure.package': <String>[
    '安装包与当前应用不匹配，已停止安装。',
    'The package does not match this app — installation stopped.',
    'Pakej tidak sepadan dengan aplikasi ini — pemasangan dihentikan.',
  ],
  'update.failure.notNewer': <String>[
    '安装包版本不高于当前版本，已停止安装。',
    'The package is not newer than the installed version — installation stopped.',
    'Pakej tidak lebih baharu daripada versi dipasang — pemasangan dihentikan.',
  ],
  'update.failure.installer': <String>[
    '无法调起系统安装程序，请打开 Releases 手动下载。',
    'Could not open the system installer — open Releases to download manually.',
    'Tidak dapat membuka pemasang sistem — buka Releases untuk muat turun manual.',
  ],
  'update.failure.unknown': <String>[
    '更新失败，请重试或打开 Releases。',
    'Update failed — try again or open Releases.',
    'Kemas kini gagal — cuba lagi atau buka Releases.',
  ],
  'profile.resetBody': <String>[
    '将清除课程进度、生词、测验与跟读记录，此操作不可恢复。',
    'Clears your progress, words, quiz and shadowing records. This cannot be undone.',
    'Memadam kemajuan, perkataan, kuiz dan rekod ikut anda. Tidak boleh dibatalkan.',
  ],
  'profile.resetDone': <String>[
    '学习记录已重置',
    'Progress reset',
    'Kemajuan telah diset semula'
  ],
  'profile.version': <String>['版本', 'Version', 'Versi'],

  /// 主导航把第二个位置留给「通关 · 阿游伴学」后，场景课仍从首页推荐区直达。
  'home.sceneCourses': <String>[
    '全部场景课',
    'All scenes',
    'Semua senario',
  ],
  'academy.map': <String>['双线通关图', 'Route map', 'Peta laluan'],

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
    '文字由本机离线模型识别，仅供参考，可能有误',
    'Transcribed offline by an on-device model — reference only, may contain errors',
    'Ditranskrip secara luar talian oleh model pada peranti — rujukan sahaja, mungkin ada kesilapan'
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
  'score.tooShort': <String>[
    '太短了，至少读 0.6 秒再试',
    'Too short — read for at least 0.6 seconds',
    'Terlalu pendek — baca sekurang-kurangnya 0.6 saat',
  ],
  'score.formant': <String>[
    '这段录音无法解析，请重新录一遍',
    'This recording could not be read — please record again',
    'Rakaman ini tidak dapat dibaca — sila rakam semula',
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
  'score.tip.noAsr': <String>[
    '这次没有可用的识别文字，只评了声学相似与停顿，没有核对读的内容',
    'No transcript was available, so only acoustic similarity and pauses were scored — the words read were not checked',
    'Tiada transkripsi tersedia, jadi hanya kesamaan akustik dan jeda dinilai — perkataan yang dibaca tidak diperiksa',
  ],
  'score.tip.silent': <String>[
    '没有检测到说话声，检查麦克风后重新读一遍',
    'No speech detected — check your microphone and read again',
    'Tiada suara dikesan — semak mikrofon dan baca semula',
  ],
  'score.kind.follow': <String>['跟读 · 本机参考分', 'Shadowing · On-device reference', 'Ikut sebut · Rujukan peranti'],
  'score.kind.followAcousticOnly': <String>['跟读 · 仅声学估算', 'Shadowing · Sound-only estimate', 'Ikut sebut · Anggaran suara sahaja'],
  'score.follow.content': <String>['读音内容', 'Words & sounds', 'Kandungan sebutan'],
  'score.follow.acoustic': <String>['声学相似', 'Acoustic match', 'Kesamaan akustik'],
  'score.follow.contentMeaning': <String>[
    '端侧识别文字与目标句的拼音对齐：同音字不算错，漏字、错字、多字分别统计；没识别到文字时显示未测，不当作 0 分。',
    'Pinyin alignment between the on-device transcript and the target sentence; homophones are not errors, while missing, wrong and extra syllables are counted. Shows “not measured” when no transcript is available, not zero.',
    'Penjajaran pinyin antara transkripsi pada peranti dan ayat sasaran; homofon tidak dikira salah, manakala suku kata tertinggal, salah dan lebihan dikira. Dipaparkan “tidak diukur” jika tiada transkripsi, bukan sifar.',
  ],
  'score.follow.acousticMeaning': <String>[
    '与示范音的声学特征相似度（DTW，经校准并保留下限）；只作音色与节奏的辅助证据，不同嗓音不会因此被直接判 0。',
    'Acoustic similarity to the model (calibrated DTW with a floor); auxiliary evidence for timbre and rhythm only, so a different voice is not driven to zero.',
    'Kesamaan akustik dengan contoh (DTW terkalibrasi dengan had bawah); bukti sampingan untuk warna suara dan rentak sahaja, suara berbeza tidak dijatuhkan ke sifar.',
  ],
  'score.follow.pronMeaning': <String>[
    '字音与声调像不像示范；用声学特征和示范音逐段比对。',
    'How closely your sounds and tones match the model; acoustic features are aligned to the sample audio.',
    'Sejauh mana bunyi dan nada anda menyerupai contoh; ciri akustik dijajarkan dengan audio contoh.',
  ],
  'score.follow.completeMeaning': <String>[
    '整句读到多少；按有声段与参考的相对覆盖，不是绝对说得久。',
    'How much of the whole sentence you covered; based on voiced overlap relative to the model, not absolute time.',
    'Berapa banyak ayat diliputi; berdasarkan litupan bersuara relatif kepada contoh, bukan tempoh mutlak.',
  ],
  'score.follow.flowMeaning': <String>[
    '长停顿、有效发声占比与语速（识别音节数 ÷ 有效发声秒数）；绝对时长与参考时长都不计分。',
    'Long pauses, voiced ratio and pace (recognised syllables ÷ voiced seconds); neither absolute nor reference duration is scored.',
    'Jeda panjang, nisbah suara dan kelajuan (suku kata dikenali ÷ saat bersuara); tempoh mutlak dan tempoh rujukan tidak dinilai.',
  ],
  'score.follow.confHigh': <String>[
    '录音完整、和示范音很接近，这个参考分可以放心用。',
    'Complete recording and close to the model — you can rely on this reference score.',
    'Rakaman lengkap dan hampir menyerupai contoh — skor rujukan ini boleh dipercayai.',
  ],
  'score.follow.confMedium': <String>[
    '录音可用，但和示范音仍有差距，分数供参考。',
    'The recording is usable, but there is still a gap from the model; use the score as a guide.',
    'Rakaman boleh digunakan, tetapi masih ada jurang dengan contoh; gunakan skor sebagai panduan.',
  ],
  'score.follow.confLow': <String>[
    '读音内容只覆盖了一部分目标句，分数只作大概参考。',
    'Only part of the target sentence was matched; treat the score as a rough guide.',
    'Hanya sebahagian ayat sasaran dipadankan; anggap skor sebagai panduan kasar.',
  ],
  'score.follow.confNoAsr': <String>[
    '本次没有可用识别文字，只评了声学相似与停顿，没有核对读的内容。',
    'No transcript was available, so only acoustic similarity and pauses were scored; what you read was not checked.',
    'Tiada transkripsi tersedia, jadi hanya kesamaan akustik dan jeda dinilai; apa yang dibaca tidak diperiksa.',
  ],
  'score.follow.confTip': <String>[
    '在安静环境靠近麦克风，听完示范后一次读完整句。',
    'Move closer to the microphone in a quiet place and read the whole line in one go after listening.',
    'Dekatkan mikrofon di tempat tenang dan baca seluruh ayat sekali jalan selepas mendengar contoh.',
  ],
  'score.follow.evidencePronNone': <String>[
    '各音节都较接近示范',
    'All syllables are fairly close to the model',
    'Semua suku kata agak hampir dengan contoh',
  ],
  'score.follow.evidencePronSome': <String>[
    '逐音节对比：{n} 个音节低于 60 分',
    'Syllable comparison: {n} syllables below 60',
    'Perbandingan suku kata: {n} suku kata bawah 60',
  ],
  'score.follow.evidenceComplete': <String>[
    '整句覆盖 {v} 分（相对示范，不是绝对时长）',
    'Sentence coverage {v}/100 (relative to the model, not absolute duration)',
    'Liputan ayat {v}/100 (relatif kepada contoh, bukan tempoh mutlak)',
  ],
  'score.follow.evidenceFlow': <String>[
    '有效发声 {s} 秒 · 最长停顿 {p} 秒 · 语速约 {r} 音节/秒',
    'Voiced {s}s · longest pause {p}s · about {r} syllables/s',
    'Bersuara {s}s · jeda terpanjang {p}s · kira-kira {r} suku kata/s',
  ],
  'score.follow.evidenceContent': <String>[
    '命中 {matched}/{total} 个音节 · 漏 {missing} · 错 {wrong} · 多 {extra}',
    'Matched {matched}/{total} syllables · missing {missing} · wrong {wrong} · extra {extra}',
    'Padan {matched}/{total} suku kata · tertinggal {missing} · salah {wrong} · lebihan {extra}',
  ],
  'score.follow.evidenceContentNotMeasured': <String>[
    '未取得可用识别文字，本次未核对读音内容',
    'No usable transcript, so the words read were not checked this time',
    'Tiada transkripsi boleh guna, jadi perkataan yang dibaca tidak diperiksa kali ini',
  ],
  'score.follow.evidenceAcoustic': <String>[
    '与示范音 DTW 距离 {d}，校准后声学相似 {v} 分（不同嗓音不会直接判 0）',
    'DTW distance to the model {d}; calibrated acoustic similarity {v}/100 (a different voice is not driven to zero)',
    'Jarak DTW kepada contoh {d}; kesamaan akustik terkalibrasi {v}/100 (suara berbeza tidak dijatuhkan ke sifar)',
  ],
  'score.follow.evidenceAcousticNoRef': <String>[
    '没有可用的参考声学特征，本次未做声学匹配',
    'No reference acoustic features available; acoustic matching was not run',
    'Tiada ciri akustik rujukan; padanan akustik tidak dijalankan',
  ],
  'score.follow.wholeSentence': <String>['整句', 'the whole sentence', 'seluruh ayat'],
  'score.follow.suggestContentTitle': <String>[
    '把目标句读完整、读准',
    'Read the whole target sentence accurately',
    'Baca ayat sasaran dengan lengkap dan tepat',
  ],
  'score.follow.suggestContentBody': <String>[
    '对照「{words}」：先听一遍示范，再分短句跟读两遍，最后连起来读完整句。',
    'Check “{words}”: listen to the model, shadow it twice in short chunks, then read the whole sentence.',
    'Semak “{words}”: dengar contoh, ikut sebut dua kali dalam bahagian pendek, kemudian baca ayat penuh.',
  ],
  'score.follow.suggestAcousticTitle': <String>[
    '让声音更贴近示范',
    'Bring your voice closer to the model',
    'Dekatkan suara anda dengan contoh',
  ],
  'score.follow.suggestAcousticBody': <String>[
    '先听一遍示范，模仿它的重音和停顿；靠近麦克风用稳定音量再读一次，不必刻意变嗓音。',
    'Listen to the model and imitate its stress and pauses; move closer to the mic and read again at a steady volume — no need to imitate its timbre.',
    'Dengar contoh dan tiru tekanannya serta jeda; dekatkan mikrofon dan baca semula dengan kelantangan sekata — tidak perlu meniru warna suaranya.',
  ],
  'score.follow.suggestNoAsrTitle': <String>[
    '下次把读音内容也测上',
    'Measure the words next time',
    'Ukur kandungan sebutan lain kali',
  ],
  'score.follow.suggestNoAsrBody': <String>[
    '到 设置 → 语音 下载离线识别模型后再读一遍；这次只评了声学相似与停顿，没有核对读的内容。',
    'Download the offline model in Settings → Audio and read again; this time only acoustic similarity and pauses were scored, not the words.',
    'Muat turun model luar talian dalam Tetapan → Audio dan baca semula; kali ini hanya kesamaan akustik dan jeda dinilai, bukan perkataannya.',
  ],
  'score.follow.suggestPronTitle': <String>[
    '把 {n} 个音节读清楚',
    'Sharpen {n} syllables',
    'Perjelas {n} suku kata',
  ],
  'score.follow.suggestPronBody': <String>[
    '回放示范，圈出低分音节，放慢跟读两遍再录一次。',
    'Replay the model, circle the low-scoring syllables, read them slowly twice, then record again.',
    'Main semula contoh, bulatkan suku kata skor rendah, baca perlahan dua kali, kemudian rakam lagi.',
  ],
  'score.follow.suggestCompleteTitle': <String>[
    '跟读完整句，别提前停',
    'Read the whole sentence — don’t stop early',
    'Baca ayat penuh — jangan berhenti awal',
  ],
  'score.follow.suggestCompleteBody': <String>[
    '先听完示范，再从头到尾读完；漏掉的部分会拉低完整度。',
    'Listen to the model first, then read from start to finish; missing parts lower completeness.',
    'Dengar contoh dahulu, kemudian baca dari awal hingga akhir; bahagian tertinggal menurunkan kelengkapan.',
  ],
  'score.follow.suggestFlowTitle': <String>[
    '放慢一点，把每个字说完整',
    'Slow down and finish each word',
    'Perlahan sedikit dan habiskan setiap perkataan',
  ],
  'score.follow.suggestFlowBody': <String>[
    '跟上示范的节奏，长句中间先换气，不要抢拍。',
    'Follow the model’s rhythm, breathe between long phrases, and avoid rushing.',
    'Ikut rentak contoh, bernafas antara frasa panjang, dan elak tergesa-gesa.',
  ],
  'score.follow.suggestGoodTitle': <String>[
    '保持这个节奏，再试一次更快',
    'Keep this rhythm and try once more',
    'Kekalkan rentak ini dan cuba sekali lagi',
  ],
  'score.follow.suggestGoodBody': <String>[
    '这次很接近示范；可以再录一遍，试着更自然连贯。',
    'This was close to the model; record once more and aim for a more natural flow.',
    'Kali ini hampir dengan contoh; rakam sekali lagi dan cuba lebih semula jadi.',
  ],
  'score.follow.footnote': <String>[
    '本机跟读练习参考分，不是考试评分；读音内容按端侧识别文字的拼音近似比对，可能有误；示范音为合成语音，分数只用于与自己比较。',
    'An on-device shadowing practice reference, not an exam score. Word content is compared approximately by pinyin from the on-device transcript and may contain errors; the model audio is synthetic. Compare only with yourself.',
    'Rujukan latihan ikut sebut pada peranti, bukan skor peperiksaan. Kandungan perkataan dibandingkan secara anggaran melalui pinyin daripada transkripsi pada peranti dan mungkin tersilap; audio contoh ialah suara sintetik. Bandingkan hanya dengan diri sendiri.',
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
    '说完点「说完了」，可以回放自己的录音再调整。',
    'Tap Done speaking to replay your recording and refine it.',
    'Tekan Selesai bercakap untuk main semula rakaman anda.',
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
    '本机练习参考分，不是考试评分；识别文字可能有误，内容按拼音近似比对。',
    'An on-device practice reference, not an exam score. Transcripts may contain errors; content is compared approximately by pinyin.',
    'Rujukan latihan pada peranti, bukan skor peperiksaan. Transkripsi mungkin tersilap; kandungan dibandingkan secara anggaran melalui pinyin.',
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
  'oral.auto.hintNoAsr': <String>[
    '这次没有可用的识别文字，只评了声音表现与停顿，没有核对内容；到 设置 → 语音 下载离线模型后再试会更完整。',
    'No transcript was available, so only sound delivery and pauses were scored — content was not checked. Download the offline model in Settings → Audio for a fuller result.',
    'Tiada transkripsi tersedia, jadi hanya penyampaian suara dan jeda dinilai — kandungan tidak diperiksa. Muat turun model luar talian dalam Tetapan → Audio untuk keputusan lebih lengkap.',
  ],
  'oral.auto.hintMissing': <String>[
    '有些示例要点没说到，先对照漏掉的字词补成短句，再连起来说一遍。',
    'Some key points were missing — turn the missing words into short sentences, then link them together.',
    'Beberapa isi utama tidak disebut — jadikan perkataan yang tertinggal ayat pendek, kemudian sambungkan.',
  ],
  'oral.auto.hintWrong': <String>[
    '有几处说法和示例不一致，回放自己的录音，对照标出的词放慢再读一遍。',
    'A few words differed from the sample — replay your recording and slowly read the marked words again.',
    'Beberapa perkataan berbeza daripada contoh — main semula rakaman dan baca perlahan perkataan yang ditanda.',
  ],
  'oral.auto.hintExtra': <String>[
    '多说了些和要点无关的内容，试着围绕要点用更短的句子说清楚。',
    'There was extra content off the key points — try saying it more concisely around the key points.',
    'Ada kandungan tambahan di luar isi utama — cuba nyatakan dengan lebih ringkas mengikut isi utama.',
  ],
  'oral.auto.hintFast': <String>[
    '说得偏快，容易吞字；每个字多留半拍，先求清楚再求快。',
    'A little fast — leave a little more space for each syllable; clarity first, then speed.',
    'Sedikit cepat — beri ruang lebih untuk setiap suku kata; kejelasan dahulu, kemudian kelajuan.',
  ],
  'oral.auto.hintSlow': <String>[
    '语速偏慢、字与字隔得较开，可以按要点先连成短句，再逐步提速。',
    'A little slow and choppy — link the key points into short phrases, then build up speed.',
    'Sedikit perlahan — sambungkan isi utama menjadi frasa pendek, kemudian tingkatkan kelajuan.',
  ],
  'oral.auto.content': <String>['内容覆盖', 'Content coverage', 'Liputan kandungan'],
  'oral.auto.acoustic': <String>['声学表现', 'Sound delivery', 'Penyampaian suara'],
  'oral.auto.contentMeaning': <String>[
    '参考示例与要点说到多少；同音字不算错，漏词、错词、冗余分别统计。',
    'How much of the sample and key points you covered; homophones are not errors, while omissions, wrong words and extras are counted separately.',
    'Sejauh mana contoh dan isi utama disebut; homofon tidak dikira salah, manakala tertinggal, salah sebut dan lebihan dikira berasingan.',
  ],
  'oral.auto.acousticMeaning': <String>[
    '有参考音时按声学特征匹配；没有参考音时只看音量稳定与发声质量，不评价内容对错。',
    'Matched against reference audio when available; otherwise only volume steadiness and voice quality are measured, not content accuracy.',
    'Dipadankan dengan audio rujukan jika ada; jika tiada, hanya kestabilan kelantangan dan kualiti suara diukur, bukan ketepatan kandungan.',
  ],
  'oral.auto.fluencyMeaning': <String>[
    '长停顿、有效发声占比与语速是否适合这段内容；绝对说了多久不计分。',
    'Long pauses, voiced ratio and whether the pace suits the content; absolute speaking time is not scored.',
    'Jeda panjang, nisbah suara dan kesesuaian rentak dengan kandungan; tempoh mutlak tidak dinilai.',
  ],
  'oral.auto.kind': <String>['口语闯关 · 本机参考分', 'Speaking drill · On-device reference', 'Latihan bertutur · Rujukan peranti'],
  'oral.auto.kindAcousticOnly': <String>['口语闯关 · 仅声音估算', 'Speaking drill · Sound-only estimate', 'Latihan bertutur · Anggaran suara sahaja'],
  'oral.auto.kindGuide': <String>['讲解练习 · 本机参考分', 'Guide practice · On-device reference', 'Latihan panduan · Rujukan peranti'],
  'oral.auto.kindGuideAcousticOnly': <String>['讲解练习 · 仅声音估算', 'Guide practice · Sound-only estimate', 'Latihan panduan · Anggaran suara sahaja'],
  'oral.auto.bandHigh': <String>['很稳', 'Very steady', 'Sangat stabil'],
  'oral.auto.bandGood': <String>['不错', 'Good', 'Bagus'],
  'oral.auto.bandKeep': <String>['继续练', 'Keep practising', 'Teruskan latihan'],
  'oral.auto.bandStart': <String>['先打基础', 'Build the basics', 'Bina asas dahulu'],
  'oral.auto.confHigh': <String>[
    '录音清楚、内容已核对，这个参考分可以放心用。',
    'Clear recording and checked content — you can rely on this reference score.',
    'Rakaman jelas dan kandungan disemak — skor rujukan ini boleh dipercayai.',
  ],
  'oral.auto.confMedium': <String>[
    '录音可用，但识别文字可能有小误差，分数供参考。',
    'The recording is usable, but the transcript may contain small errors; use the score as a guide.',
    'Rakaman boleh digunakan, tetapi transkripsi mungkin ada ralat kecil; gunakan skor sebagai panduan.',
  ],
  'oral.auto.confLow': <String>[
    '本次只评了声音表现，没有核对说的内容。',
    'Only sound delivery was scored this time; what you said was not checked.',
    'Hanya penyampaian suara dinilai kali ini; kandungan yang disebut tidak diperiksa.',
  ],
  'oral.auto.confTip': <String>[
    '在安静环境靠近麦克风、一次说完，结果会更可信。',
    'Move closer to the microphone in a quiet place and finish in one go for a more reliable result.',
    'Dekatkan mikrofon di tempat tenang dan habiskan dalam satu cubaan untuk keputusan lebih dipercayai.',
  ],
  'oral.auto.factSpoke': <String>['说了 {s} 秒', 'Spoke for {s}s', 'Bercakap {s} saat'],
  'oral.auto.factRef': <String>['参考示例约 {s} 秒（不计分）', 'Sample is about {s}s (not scored)', 'Contoh kira-kira {s}s (tidak dinilai)'],
  'oral.auto.factRate': <String>['语速约 {n} 音节/分', 'About {n} syllables/min', 'Kira-kira {n} suku kata/min'],
  'oral.auto.factPause': <String>['最长停顿 {s} 秒', 'Longest pause {s}s', 'Jeda terpanjang {s}s'],
  'oral.auto.factCoverage': <String>['说到 {a}/{b} 个要点', 'Covered {a}/{b} key points', '{a}/{b} isi utama disebut'],
  'oral.auto.factMode': <String>['内容未测（没有可用识别文字）', 'Content not measured (no transcript)', 'Kandungan tidak diukur (tiada transkripsi)'],
  'oral.auto.evidenceContent': <String>[
    '命中 {matched}/{total} 个音节 · 漏 {missing} · 错 {wrong} · 多 {extra}',
    'Matched {matched}/{total} syllables · missing {missing} · wrong {wrong} · extra {extra}',
    'Padan {matched}/{total} suku kata · tertinggal {missing} · salah {wrong} · lebihan {extra}',
  ],
  'oral.auto.evidenceAcousticRef': <String>[
    '已与参考音做声学匹配；音量稳定度 {steady}',
    'Acoustically matched to reference audio; volume steadiness {steady}',
    'Dipadankan secara akustik dengan audio rujukan; kestabilan kelantangan {steady}',
  ],
  'oral.auto.evidenceAcousticNoRef': <String>[
    '本次没有参考音，只评音量稳定与发声质量',
    'No reference audio this time — only volume steadiness and voice quality are measured',
    'Tiada audio rujukan kali ini — hanya kestabilan kelantangan dan kualiti suara diukur',
  ],
  'oral.auto.evidenceFluency': <String>[
    '有效发声 {s} 秒 · 最长停顿 {p} 秒 · 语速约 {r} 音节/秒',
    'Voiced {s}s · longest pause {p}s · about {r} syllables/s',
    'Bersuara {s}s · jeda terpanjang {p}s · kira-kira {r} suku kata/s',
  ],
  'oral.auto.suggestContentTitle': <String>['补上没提到的要点', 'Add the missing points', 'Tambah isi yang tertinggal'],
  'oral.auto.suggestContentBody': <String>[
    '漏了「{words}」。先给每个词各造一句短句，再连起来说一遍。',
    'Missing “{words}”. Make one short sentence for each word, then say them together.',
    'Tertinggal “{words}”. Bina satu ayat pendek untuk setiap perkataan, kemudian sebut bersama.',
  ],
  'oral.auto.suggestWrongTitle': <String>['把说错的词读准', 'Read the wrong words clearly', 'Sebut perkataan salah dengan jelas'],
  'oral.auto.suggestWrongBody': <String>[
    '回放对照「{words}」，放慢跟读两遍再录一次。',
    'Replay and compare “{words}”, read them slowly twice, then record again.',
    'Main semula dan bandingkan “{words}”, baca perlahan dua kali, kemudian rakam lagi.',
  ],
  'oral.auto.suggestPauseTitle': <String>['把长停顿接起来', 'Link the long pause', 'Sambungkan jeda panjang'],
  'oral.auto.suggestPauseBody': <String>[
    '最长停了 {s} 秒；先用「第一…第二…最后…」列 3 个关键词，再连着说一遍。',
    'The longest pause was {s}s. List three keywords with “first… second… finally…”, then say them in one go.',
    'Jeda terpanjang {s}s. Senaraikan tiga kata kunci dengan “pertama… kedua… akhirnya…”, kemudian sebut sekali jalan.',
  ],
  'oral.auto.suggestFastTitle': <String>['放慢一点，把字说清', 'Slow down and articulate', 'Perlahankan dan sebut jelas'],
  'oral.auto.suggestFastBody': <String>[
    '说得偏快；跟读时每个字多留半拍，先求清楚再求快。',
    'A little fast — leave a little more space for each syllable; clarity first, then speed.',
    'Sedikit cepat — beri ruang lebih untuk setiap suku kata; kejelasan dahulu, kemudian kelajuan.',
  ],
  'oral.auto.suggestSlowTitle': <String>['稍微连贯一点', 'Make it a little more fluent', 'Jadikan lebih lancar'],
  'oral.auto.suggestSlowBody': <String>[
    '语速偏慢；先按要点连成短句，再逐步提速。',
    'A little slow — link the key points into short phrases, then build up speed.',
    'Sedikit perlahan — sambungkan isi utama menjadi frasa pendek, kemudian tingkatkan kelajuan.',
  ],
  'oral.auto.suggestExtraTitle': <String>['删掉多余的内容', 'Trim the extra content', 'Buang kandungan lebihan'],
  'oral.auto.suggestExtraBody': <String>[
    '「{words}」不是这题要说的，先围绕要点说短句。',
    '“{words}” is not needed for this task — keep short sentences around the key points.',
    '“{words}” tidak diperlukan untuk tugasan ini — kekalkan ayat pendek sekitar isi utama.',
  ],
  'oral.auto.suggestAcousticTitle': <String>['下次把内容也测上', 'Measure content next time', 'Ukur kandungan juga lain kali'],
  'oral.auto.suggestAcousticBody': <String>[
    '到 设置 → 语音 下载离线识别模型后再录一次；现在先按声音稳定和停顿练。',
    'Download the offline model in Settings → Audio and record again; for now, focus on steady voice and pauses.',
    'Muat turun model luar talian dalam Tetapan → Audio dan rakam lagi; buat masa ini, fokus pada suara stabil dan jeda.',
  ],
  'oral.auto.suggestGoodTitle': <String>['保持这个状态', 'Keep this up', 'Kekalkan ini'],
  'oral.auto.suggestGoodBody': <String>[
    '用同样的节奏练下一题，或把刚才的答案换一种说法。',
    'Practise the next task at the same pace, or say your answer another way.',
    'Latih tugasan seterusnya dengan rentak sama, atau sebut jawapan dengan cara lain.',
  ],
  'oral.auto.suggestAcousticLowTitle': <String>[
    '把声音放稳、靠近麦克风',
    'Steady your voice and move closer to the mic',
    'Stabilkan suara dan dekatkan mikrofon',
  ],
  'oral.auto.suggestAcousticLowBody': <String>[
    '先深吸一口气，靠近麦克风用同样的音量说完；不用追求快，先让每个字都清楚。',
    'Take a breath, move closer to the microphone and speak at an even volume. Don’t rush — make every syllable clear first.',
    'Tarik nafas, dekatkan mikrofon dan bercakap dengan kelantangan sekata. Jangan tergesa-gesa — pastikan setiap suku kata jelas dahulu.',
  ],
  'oral.auto.footnote': <String>[
    '本机练习参考分，不是考试评分；识别文字可能有误，内容按拼音近似比对。',
    'An on-device practice reference, not an exam score. Transcripts may contain errors; content is compared approximately by pinyin.',
    'Rujukan latihan pada peranti, bukan skor peperiksaan. Transkripsi mungkin tersilap; kandungan dibandingkan secara anggaran melalui pinyin.',
  ],
  'oral.auto.mySelfScore': <String>['我的自评 {n} / {max}', 'My self-rating {n} / {max}', 'Penilaian kendiri saya {n} / {max}'],

  // --- 分级与岗位（v0.6.1）---------------------------------------------------
  'level.guide.title': <String>[
    '分级标准',
    'Level guide',
    'Panduan tahap',
  ],
  'level.guide.intro': <String>[
    '旅语按欧洲语言共同参考框架（CEFR）的 can-do 描述，把练习任务分为 A1 入门、A2 基础、B1 进阶三级；它说明课程难度，不是官方考试或认证。零基础内容放在 A1 的启蒙营里。',
    'Luyu tags practice tasks as A1, A2 or B1 using CEFR can-do descriptors. These levels describe lesson demand, not an official exam or certificate. Complete-beginner lessons sit inside the A1 starter camp.',
    'Luyu menandakan tugasan sebagai A1, A2 atau B1 berdasarkan deskriptor can-do CEFR. Tahap ini menerangkan tahap kesukaran pelajaran, bukan peperiksaan rasmi. Pelajaran untuk pemula sepenuhnya berada dalam kem A1.',
  ],
  'level.a1.short': <String>['A1', 'A1', 'A1'],
  'level.a1.name': <String>['入门', 'Starter', 'Permulaan'],
  'level.a1.desc': <String>[
    '能听懂并说出熟悉的问候、自我介绍和固定服务短句；在对方放慢语速、愿意重复时完成简单问答。零基础从拼音、声调和第一批生存词句学起。',
    'Handle familiar greetings, self-introductions and fixed service phrases; answer simple questions when the other person speaks slowly and helps. Complete beginners start with pinyin, tones and first survival words.',
    'Mengendalikan sapaan, pengenalan diri dan frasa perkhidmatan tetap; menjawab soalan mudah apabila rakan bercakap perlahan. Pemula bermula dengan pinyin, nada dan perkataan asas.',
  ],
  'level.a2.short': <String>['A2', 'A2', 'A2'],
  'level.a2.name': <String>['基础', 'Elementary', 'Asas'],
  'level.a2.desc': <String>[
    '能就入住、点餐、购物、问路、就医等常规情境完成几步简单交流：说明需要、询问价格时间、处理常见问题并作简短解释。',
    'Complete short routine exchanges in check-in, ordering, shopping, directions or a clinic: state needs, ask about prices and times, solve everyday problems and give brief explanations.',
    'Menyelesaikan pertukaran rutin di kaunter, restoran, kedai, arah atau klinik: menyatakan keperluan, bertanya harga dan masa, menangani masalah harian serta memberi penerangan ringkas.',
  ],
  'level.b1.short': <String>['B1', 'B1', 'B1'],
  'level.b1.name': <String>['进阶', 'Intermediate', 'Pertengahan'],
  'level.b1.desc': <String>[
    '能连贯介绍一处景点、美食或文化，应对投诉、过敏、航班延误等突发状况，并说明安排的理由；能规划多要素行程并独立兜底。',
    'Give a connected introduction to a site, dish or tradition, handle unexpected complaints, allergies or delays, explain reasons for a plan, and design an itinerary with several constraints.',
    'Menerangkan tempat, makanan atau tradisi secara bersambung, menangani aduan, alahan atau kelewatan, menjelaskan sebab sesuatu rancangan dan menyusun itinerari dengan beberapa kekangan.',
  ],
  'level.guide.footnote': <String>[
    '依据：欧洲委员会 CEFR 自我评估表与 Companion Volume 的 can-do 描述；旅语按任务复杂度、语言复杂度、熟悉度与独立程度为每条语料定级。分级只用于推荐与筛选，不是官方测评，也不解锁内容。',
    'Basis: Council of Europe CEFR self-assessment grid and Companion Volume can-do descriptors. Luyu rates each item by task demand, language complexity, familiarity and independence. Levels guide recommendations only; they are not certification or locks.',
    'Asas: grid penilaian kendiri CEFR dan deskriptor can-do Companion Volume Majlis Eropah. Luyu menilai setiap item berdasarkan kerumitan tugasan, bahasa, kebiasaan dan kemandirian. Tahap hanya panduan, bukan pensijilan atau kunci.',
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
    '先从常用表达练起，更多岗位短句正在准备中。',
    'Start with everyday expressions while more job phrases are being prepared.',
    'Mulakan dengan ungkapan harian sementara lebih banyak frasa pekerjaan disediakan.',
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

  // --- 端侧离线语音识别（模型管理 / 加载进度 / 错误提示） ---------------------
  'asr.model.title': <String>[
    '离线识别模型',
    'Offline recognition model',
    'Model pengecaman luar talian',
  ],
  'asr.model.hint': <String>[
    '选一个模型下载到本机。录音和识别文字只在本机处理，不会上传；首次使用需联网下载模型。',
    'Pick a model to download to this device. Audio and recognised text stay on-device and are never uploaded; only the model download needs a network connection.',
    'Pilih model untuk dimuat turun ke peranti ini. Audio dan teks yang dikenali kekal pada peranti dan tidak dimuat naik; hanya muat turun model memerlukan rangkaian.',
  ],
  'asr.model.webHint': <String>[
    '网页版把模型保存在本次页面的内存里，刷新后需重新载入；同一个标签页内切换模型不会重复下载已下载的模型。',
    'The web build keeps models in this page’s memory, so a refresh needs a reload; within the same tab a downloaded model is not fetched again.',
    'Versi web menyimpan model dalam memori halaman ini, jadi muat ulang memerlukan pemuatan semula; dalam tab yang sama model yang telah dimuat turun tidak diambil lagi.',
  ],
  'asr.model.paraformer.title': <String>[
    '轻量模型 · Paraformer',
    'Lightweight · Paraformer',
    'Ringan · Paraformer',
  ],
  'asr.model.paraformer.desc': <String>[
    '中文为主，约 82 MB，下载快、占用低；适合手机、网页和日常短句。',
    'Chinese-focused, about 82 MB; quick to download and light to run — good for phones, the web and short answers.',
    'Fokus bahasa Cina, kira-kira 82 MB; pantas dimuat turun dan ringan — sesuai untuk telefon, web dan jawapan pendek.',
  ],
  'asr.model.sensevoice.title': <String>[
    '高精度模型 · SenseVoice',
    'Higher accuracy · SenseVoice',
    'Lebih tepat · SenseVoice',
  ],
  'asr.model.sensevoice.desc': <String>[
    '普通话为主，兼顾英语、粤语等，约 240 MB；自带标点、数字规范化和语种识别，转写稍慢。',
    'Best for Mandarin with some English and Cantonese, about 240 MB; adds punctuation, number normalisation and language detection, a little slower.',
    'Terbaik untuk Mandarin serta sedikit bahasa Inggeris dan Kantonis, kira-kira 240 MB; menambah tanda baca, normalisasi nombor dan pengesanan bahasa, sedikit perlahan.',
  ],
  'asr.model.approxSize': <String>[
    '约 {mb} MB',
    'about {mb} MB',
    'kira-kira {mb} MB',
  ],
  'asr.model.inUse': <String>['当前使用', 'In use', 'Sedang digunakan'],
  'asr.model.installed': <String>['已下载', 'Downloaded', 'Telah dimuat turun'],
  'asr.model.notInstalled': <String>['未下载', 'Not downloaded', 'Belum dimuat turun'],
  'asr.model.recommended': <String>['推荐', 'Recommended', 'Disyorkan'],
  'asr.action.download': <String>[
    '下载并使用',
    'Download and use',
    'Muat turun dan guna',
  ],
  'asr.action.use': <String>['使用此模型', 'Use this model', 'Guna model ini'],
  'asr.action.redownload': <String>[
    '重新下载',
    'Download again',
    'Muat turun semula',
  ],
  'asr.action.remove': <String>['删除模型', 'Remove model', 'Padam model'],
  'asr.action.cancel': <String>['取消', 'Cancel', 'Batal'],
  'asr.status.connecting': <String>[
    '正在连接模型下载源…',
    'Connecting to the model host…',
    'Menyambung ke hos model…',
  ],
  'asr.status.downloading': <String>[
    '正在下载识别模型 {pct}%（{received}/{total} MB）',
    'Downloading recognition model {pct}% ({received}/{total} MB)',
    'Memuat turun model pengecaman {pct}% ({received}/{total} MB)',
  ],
  'asr.status.loading': <String>[
    '正在加载本地识别模型…',
    'Loading the on-device model…',
    'Memuatkan model pada peranti…',
  ],
  'asr.status.transcribing': <String>[
    '正在离线转写…',
    'Transcribing offline…',
    'Mentranskrip secara luar talian…',
  ],
  'asr.error.noModel': <String>[
    '还没有下载识别模型：请到 设置 → 语音 下载（约 82 MB 起）。',
    'No recognition model downloaded yet — get one in Settings → Audio (from about 82 MB).',
    'Belum ada model pengecaman dimuat turun — dapatkan satu dalam Tetapan → Audio (dari kira-kira 82 MB).',
  ],
  'asr.error.download': <String>[
    '模型下载失败：请检查网络后重试，或在 设置 → 语音 里换个模型。',
    'Model download failed — check your connection and try again, or pick another model in Settings → Audio.',
    'Muat turun model gagal — semak sambungan anda dan cuba lagi, atau pilih model lain dalam Tetapan → Audio.',
  ],
  'asr.error.checksum': <String>[
    '模型文件校验未通过，可能下载损坏：请在 设置 → 语音 中重新下载。',
    'The model file failed its integrity check — download it again in Settings → Audio.',
    'Fail model gagal semakan integriti — muat turun semula dalam Tetapan → Audio.',
  ],
  'asr.error.storage': <String>[
    '模型文件保存或删除失败：请检查磁盘空间与写入权限。',
    'Could not save or remove the model file — check disk space and write permission.',
    'Gagal menyimpan atau memadam fail model — semak ruang cakera dan kebenaran tulis.',
  ],
  'asr.error.unsupported': <String>[
    '这次录音的格式无法离线识别（需要 PCM WAV）；仍可回放与自评。',
    'This recording’s format cannot be recognised offline (PCM WAV is required); playback and self-rating still work.',
    'Format rakaman ini tidak boleh dikenali secara luar talian (memerlukan PCM WAV); main semula dan penilaian kendiri tetap berfungsi.',
  ],
  'asr.error.engineLoad': <String>[
    '本地识别引擎加载失败：可在 设置 → 语音 重新下载模型，或继续录音回放与自评。',
    'The on-device engine failed to load — re-download the model in Settings → Audio, or keep recording, playing back and self-rating.',
    'Enjin pada peranti gagal dimuatkan — muat turun semula model dalam Tetapan → Audio, atau teruskan rakaman, main semula dan penilaian kendiri.',
  ],
  'asr.error.decode': <String>[
    '识别过程中出错：录音仍可回放与自评，可以再试一次。',
    'Something went wrong while transcribing — you can still play back and self-rate, or try again.',
    'Ralat semasa mentranskrip — anda masih boleh main semula dan menilai sendiri, atau cuba lagi.',
  ],
  'asr.error.noSpeech': <String>[
    '没有识别到说话内容：请靠近麦克风、说得清楚一些再试。',
    'No speech recognised — move closer to the microphone, speak clearly and try again.',
    'Tiada pertuturan dikenali — dekatkan mikrofon, bercakap dengan jelas dan cuba lagi.',
  ],
  'asr.error.cancelled': <String>['已取消。', 'Cancelled.', 'Dibatalkan.'],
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
