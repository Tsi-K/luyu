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
  'app.name': <String>['旅语', 'Lvyu', 'Lvyu'],
  'app.tagline': <String>[
    '开口，就是风景。马来西亚文旅一线人员的中文口语课。',
    'Say it. Open doors. Mandarin for Malaysia’s tourism front line.',
    'Cakap, pintu terbuka. Cina untuk barisan hadapan pelancongan Malaysia.',
  ],
  'app.subtitle': <String>[
    '马来西亚文旅中文',
    'Mandarin for Malaysian tourism',
    'Cina untuk pelancongan Malaysia',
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
  'nav.courses': <String>['课程', 'Courses', 'Kursus'],
  'nav.academy': <String>['闯关', 'Challenges', 'Cabaran'],
  'nav.progress': <String>['进度', 'Progress', 'Kemajuan'],
  'nav.profile': <String>['我的', 'Me', 'Saya'],
  'nav.railLabel': <String>['学习空间', 'Workspace', 'Ruang belajar'],
  'nav.railCollapse': <String>[
    '收起侧栏',
    'Collapse sidebar',
    'Runtuhkan bar sisi'
  ],
  'nav.railExpand': <String>['展开侧栏', 'Expand sidebar', 'Kembangkan bar sisi'],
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

  // 首页 → 三大功能模块入口
  'home.modules.kicker': <String>[
    '功能地图',
    'How the app fits together',
    'Peta fungsi',
  ],
  'home.modules.title': <String>[
    '三条主线，各管一件事',
    'Three areas, one job each',
    'Tiga bahagian, satu tugas masing-masing',
  ],
  'home.modules.lead': <String>[
    '学内容去「课程」，闯关练去「闯关」，看成长去「进度」。',
    'Learn in Courses, practise in Challenges, track growth in Progress.',
    'Belajar di Kursus, berlatih di Cabaran, pantau kemajuan di Kemajuan.',
  ],
  'home.module.courses.title': <String>[
    '课程 · 系统学内容',
    'Courses · Learn the material',
    'Kursus · Pelajari kandungan',
  ],
  'home.module.courses.subtitle': <String>[
    '常用表达、导览讲解、情景对话、口语训练，以及可筛选的情景课。',
    'Everyday expressions, guided narration, situational dialogues, speaking tasks and filterable scene lessons.',
    'Ungkapan harian, naratif pemandu, dialog situasi, latihan lisan dan pelajaran senario yang boleh ditapis.',
  ],
  'home.module.academy.title': <String>[
    '闯关 · 带着任务练',
    'Challenges · Practise with goals',
    'Cabaran · Berlatih dengan sasaran',
  ],
  'home.module.academy.subtitle': <String>[
    '地理闯关地图、每日任务、角色扮演、文化桥、错题回炉与零基础启蒙营。',
    'Geographic journey map, daily tasks, role play, culture bridge, review queue and beginner foundations.',
    'Peta cabaran geografi, tugasan harian, main peranan, titian budaya, ulang kaji dan kem asas.',
  ],
  'home.module.progress.title': <String>[
    '进度 · 看清成长',
    'Progress · See your growth',
    'Kemajuan · Lihat perkembangan',
  ],
  'home.module.progress.subtitle': <String>[
    '学习时长、四大板块完成度、口语统计、徽章册与阿游学习报告。',
    'Study time, board completion, speaking stats, badges and Ayou’s learning report.',
    'Masa belajar, penyiapan bahagian, statistik lisan, lencana dan laporan Ayou.',
  ],
  'home.module.courses.meta': <String>[
    '{n} 项内容 · 4 个板块',
    '{n} items · 4 boards',
    '{n} item · 4 bahagian',
  ],
  'home.module.academy.meta': <String>[
    '今日任务 {done}/3 · 待回炉 {due} 题',
    'Today {done}/3 · {due} to review',
    'Hari ini {done}/3 · {due} untuk diulang',
  ],
  'home.module.progress.meta': <String>[
    '累计 {minutes} 分钟 · 连续 {days} 天',
    '{minutes} min total · {days}-day streak',
    '{minutes} min keseluruhan · {days} hari berturut-turut',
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
  'course.title': <String>['课程', 'Courses', 'Kursus'],
  'course.subtitle': <String>[
    '四条学习路线，按自己的节奏系统学',
    'Four study tracks, learn at your own pace',
    'Empat laluan belajar, ikut rentak anda sendiri'
  ],
  'course.recommendKicker': <String>[
    '按你的岗位',
    'For your role',
    'Untuk peranan anda',
  ],
  'course.recommendTitle': <String>[
    '推荐情景课',
    'Recommended scene lessons',
    'Pelajaran senario disyorkan',
  ],
  'course.scenesKicker': <String>['情景课', 'Scene lessons', 'Pelajaran senario'],
  'course.scenesTitle': <String>[
    '全部情景课',
    'All scene lessons',
    'Semua pelajaran senario',
  ],
  'course.scenesSubtitle': <String>[
    '按主题、等级筛选；也可按岗位查看',
    'Filter by theme and level, or browse by role',
    'Tapis mengikut tema dan tahap, atau ikut peranan',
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
  // 情景对话浏览器（独立页）
  'scenario.browser.results': <String>[
    '找到 {n} 个情景',
    '{n} scenes found',
    '{n} senario ditemui',
  ],
  'scenario.browser.topic': <String>['主题', 'Topic', 'Topik'],
  'scenario.browser.audience': <String>['适用人群', 'Audience', 'Khalayak'],
  'scenario.browser.level': <String>['等级', 'Level', 'Tahap'],
  'scenario.browser.allLevels': <String>['全部等级', 'All levels', 'Semua tahap'],
  'scenario.browser.allTopics': <String>['全部主题', 'All topics', 'Semua topik'],
  'scenario.browser.clearSearch': <String>[
    '清除搜索',
    'Clear search',
    'Kosongkan carian',
  ],
  'scenario.browser.modeAll': <String>[
    '全部情景',
    'All scenes',
    'Semua senario',
  ],
  'scenario.browser.modeRole': <String>['按岗位', 'By role', 'Ikut peranan'],
  'scenario.browser.modeLabel': <String>['浏览方式', 'View', 'Paparan'],
  'scenario.browser.filtersLabel': <String>[
    '搜索与筛选',
    'Search and filters',
    'Carian dan penapis',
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
  'progress.growth': <String>[
    '闯关成长',
    'Challenge growth',
    'Perkembangan cabaran'
  ],
  'progress.growthHint': <String>[
    '双线通关的徽章与阿游学习报告',
    'Badges from the dual-track journey and Ayou’s report',
    'Lencana laluan dua dan laporan Ayou',
  ],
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
    '学习与外观、阿游、语音模型、数据与关于',
    'Learning & appearance, Ayou, voice & models, data & about',
    'Pembelajaran & penampilan, Ayou, suara & model, data & tentang',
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
    '把口头回答转成文字，用于口语、讲解与跟读的本机参考评分和回显；首次使用需先下载离线模型。关闭后仍可录音回放，但本次不会出参考分。',
    'Turns your spoken answer into text for on-device reference scoring and display in speaking, guide and shadowing practice. Download the offline model first. When off, you can still record and replay, but no reference score is given.',
    'Tukar jawapan lisan kepada teks untuk skor rujukan pada peranti dan paparan dalam latihan bertutur, panduan serta ikut bacaan. Muat turun model luar talian dahulu. Jika ditutup, anda masih boleh merakam dan main semula, tetapi tiada skor rujukan diberikan.',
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
  'settings.textSizeSmall': <String>['小号', 'Small', 'Kecil'],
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
    'Lvyu · Clear words for every visitor you welcome.',
    'Lvyu · Clear words for every visitor you welcome.',
    'Lvyu · Clear words for every visitor you welcome.',
  ],
  'font.sample.ms': <String>[
    'Lvyu · Bahasa yang jelas untuk setiap tetamu.',
    'Lvyu · Bahasa yang jelas untuk setiap tetamu.',
    'Lvyu · Bahasa yang jelas untuk setiap tetamu.',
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
  // 我的 · 顶栏个人快捷工具条与面板
  'profile.quick.appearance': <String>[
    '外观与主题',
    'Appearance & theme',
    'Penampilan & tema',
  ],
  'profile.quick.appearanceHint': <String>[
    '明暗模式点选分段即可切换，8 套配色主题从下拉菜单选择，选中即生效。',
    'Tap the segmented control for light or dark, or pick one of the 8 colour themes from the drop-down. Both apply instantly.',
    'Ketik kawalan bersegmen untuk cerah atau gelap, atau pilih satu daripada 8 tema warna dalam menu jatuh. Kedua-duanya serta-merta.',
  ],
  'profile.quick.appearanceMode': <String>[
    '明暗模式',
    'Light or dark',
    'Mod cerah atau gelap',
  ],
  'profile.quick.appearancePresetHint': <String>[
    '8 套配色主题 · 展开下拉菜单选择，换肤即时生效',
    '8 colour themes · open the drop-down and pick one to re-theme instantly',
    '8 tema warna · buka menu jatuh dan pilih satu untuk menukar tema serta-merta',
  ],
  'profile.quick.appearanceTypographyHint': <String>[
    '调整字号与字体，即时预览',
    'Adjust text size and font with live preview',
    'Laraskan saiz teks dan fon dengan pratonton langsung',
  ],
  'profile.quick.language': <String>['语言', 'Language', 'Bahasa'],
  'profile.quick.goal': <String>['学习目标', 'Study goal', 'Sasaran belajar'],
  'profile.quick.goalHint': <String>[
    '打开每日学习目标选择',
    'Choose your daily study goal',
    'Pilih sasaran belajar harian',
  ],
  'profile.quick.update': <String>[
    '检查更新',
    'Check for updates',
    'Semak kemas kini',
  ],
  'profile.quick.updateChecking': <String>[
    '正在检查更新…',
    'Checking for updates…',
    'Menyemak kemas kini…',
  ],
  'profile.quick.updateIdle': <String>[
    '点击检查是否有新版本',
    'Tap to check for a new version',
    'Ketik untuk menyemak versi baharu',
  ],
  'profile.quick.updateAvailable': <String>[
    '有可用更新',
    'Update available',
    'Kemas kini tersedia',
  ],
  'profile.quick.updateAvailableVersion': <String>[
    '有可用更新 v{version}',
    'Update v{version} available',
    'Kemas kini v{version} tersedia',
  ],
  'profile.quick.updateAvailableHint': <String>[
    '点击查看新版本',
    'Tap to view the new version',
    'Ketik untuk melihat versi baharu',
  ],
  'profile.quick.updateRestoreHint': <String>[
    '点击恢复更新浮窗',
    'Tap to restore the update panel',
    'Ketik untuk memaparkan semula panel kemas kini',
  ],
  'profile.quick.more': <String>[
    '更多快捷工具',
    'More shortcuts',
    'Pintasan lain',
  ],
  'profile.quick.moreHint': <String>[
    '展开收纳的快捷工具',
    'Show the shortcuts that did not fit',
    'Tunjukkan pintasan yang tidak muat',
  ],
  'theme.presetTitle': <String>[
    '配色主题',
    'Colour palette',
    'Palet warna',
  ],
  'theme.group.heritage': <String>[
    '手帖经典',
    'Journal classics',
    'Klasik jurnal',
  ],
  'theme.group.fizz': <String>[
    '南洋汽水',
    'Nanyang fizz',
    'Soda Nanyang',
  ],
  'theme.preset.santai': <String>[
    '南洋手帖',
    'Jalan-Jalan',
    'Jalan-Jalan',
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
  'theme.preset.mango': <String>[
    '芒果汽水',
    'Mango fizz',
    'Soda mangga',
  ],
  'theme.preset.telang': <String>[
    '蝶豆紫蓝',
    'Blue pea violet',
    'Ungu bunga telang',
  ],
  'theme.preset.pandan': <String>[
    '斑兰薄荷',
    'Pandan mint',
    'Pudina pandan',
  ],
  'theme.preset.naga': <String>[
    '火龙粉紫',
    'Dragonfruit punch',
    'Soda buah naga',
  ],
  'profile.textSize': <String>['正文字号', 'Text size', 'Saiz teks'],
  'profile.typography': <String>[
    '字号与字体',
    'Text size & font',
    'Saiz teks & fon',
  ],
  'profile.typographyHint': <String>[
    '正文字号四档与当前界面语言的三款字体直接平铺，一点即换，预览随之更新。',
    'The four text sizes and three fonts for the current interface language are laid out directly — one tap to switch, with a live preview.',
    'Empat saiz teks dan tiga fon bahasa antara muka semasa dipaparkan terus — sekali ketik untuk menukar, dengan pratonton langsung.',
  ],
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
    '去生词本收录想背的词',
    'Open Wordbook to save words',
    'Buka Senarai perkataan untuk simpan perkataan',
  ],
  'profile.emptyAction': <String>[
    '去生词本',
    'Open wordbook',
    'Buka senarai perkataan'
  ],
  'profile.preferences': <String>['偏好设置', 'Preferences', 'Tetapan pilihan'],
  'profile.editProfile': <String>['编辑资料', 'Edit profile', 'Sunting profil'],
  'profile.avatar': <String>['头像', 'Avatar', 'Avatar'],
  'profile.avatarHint': <String>[
    '选一个代表你的小图标，或从本机照片选一张；会同时显示在首页与「我的」。',
    'Pick an icon that feels like you, or choose a photo from this device. It appears on Home and Me.',
    'Pilih ikon yang mewakili anda, atau pilih foto daripada peranti ini. Ia dipaparkan di Utama dan Saya.',
  ],
  'profile.avatarCustom': <String>['自定义头像', 'Custom avatar', 'Avatar tersuai'],
  'profile.avatarPhotoOption': <String>['我的照片', 'My photo', 'Foto saya'],
  'profile.avatarPick': <String>[
    '从照片选择',
    'Choose a photo',
    'Pilih foto',
  ],
  'profile.avatarReplace': <String>[
    '换一张照片',
    'Replace photo',
    'Ganti foto',
  ],
  'profile.avatarRemove': <String>[
    '移除自定义头像',
    'Remove custom photo',
    'Buang foto tersuai',
  ],
  'profile.avatarUploading': <String>[
    '正在处理…',
    'Processing…',
    'Sedang diproses…',
  ],
  'profile.avatarStoredLocally': <String>[
    '照片只保存在这台设备上，不会上传。',
    'Your photo stays on this device and is never uploaded.',
    'Foto hanya disimpan pada peranti ini dan tidak dimuat naik.',
  ],
  'profile.avatarTooLarge': <String>[
    '图片超过 12 MB，请换一张小一点的。',
    'That image is over 12 MB. Try a smaller one.',
    'Imej melebihi 12 MB. Cuba yang lebih kecil.',
  ],
  'profile.avatarInvalid': <String>[
    '这张图片无法读取，请换一张 JPG、PNG 或 WebP 照片。',
    'That image could not be read. Try a JPG, PNG or WebP photo.',
    'Imej itu tidak dapat dibaca. Cuba foto JPG, PNG atau WebP.',
  ],
  'profile.changeAvatar': <String>['更换头像', 'Change avatar', 'Tukar avatar'],
  'profile.avatarSaved': <String>[
    '头像已更新',
    'Avatar updated',
    'Avatar dikemas kini'
  ],
  'profile.avatarCropTitle': <String>[
    '调整头像',
    'Adjust avatar',
    'Laraskan avatar',
  ],
  'profile.avatarCropHint': <String>[
    '拖动照片调整位置，双指或滑杆缩放',
    'Drag to reposition; pinch or use the slider to zoom',
    'Seret untuk mengalih; cubit atau guna peluncur untuk mengezum',
  ],
  'profile.avatarCropReset': <String>[
    '重置裁切',
    'Reset crop',
    'Tetapkan semula potongan',
  ],
  'profile.avatarCropZoomIn': <String>[
    '放大',
    'Zoom in',
    'Zum masuk',
  ],
  'profile.avatarCropZoomOut': <String>[
    '缩小',
    'Zoom out',
    'Zum keluar',
  ],
  'profile.avatarCropZoomValue': <String>[
    '缩放 {n}%',
    'Zoom {n}%',
    'Zum {n}%',
  ],
  'profile.avatarCropViewportLabel': <String>[
    '头像裁切预览：拖动平移，双指或滑杆缩放，圆形框内即最终效果',
    'Avatar crop preview: drag to reposition, pinch or use the slider to zoom. The circle shows the final result.',
    'Pratonton potongan avatar: seret untuk mengalih, cubit atau guna peluncur untuk mengezum. Bulatan menunjukkan hasil akhir.',
  ],
  'profile.avatarCropLivePreview': <String>[
    '头像裁切实时预览',
    'Live avatar crop preview',
    'Pratonton potongan avatar langsung',
  ],
  'profile.bioEmpty': <String>[
    '写一句个性签名，让学习档案更像你。',
    'Add a one-line personal note to make this profile yours.',
    'Tambah nota peribadi satu baris untuk memperibadikan profil anda.',
  ],
  'profile.bioSaved': <String>[
    '个性签名已更新',
    'Personal note updated',
    'Nota peribadi dikemas kini',
  ],
  'profile.learningPrefs': <String>[
    '学习偏好',
    'Learning preferences',
    'Pilihan pembelajaran',
  ],
  'profile.dailyGoal': <String>[
    '每日学习目标',
    'Daily study goal',
    'Sasaran belajar harian'
  ],
  'profile.dailyGoalValue': <String>[
    '每天 {n} 分钟',
    '{n} minutes a day',
    '{n} minit sehari',
  ],
  'profile.dailyGoalSaved': <String>[
    '每日目标已设为 {n} 分钟',
    'Daily goal set to {n} minutes',
    'Sasaran harian ditetapkan kepada {n} minit',
  ],
  'profile.showPinyin': <String>['显示拼音', 'Show pinyin', 'Tunjukkan pinyin'],
  'profile.showPinyinHint': <String>[
    '在讲解、对话与表达中显示拼音辅助；关闭后仍可听示范。',
    'Show pinyin support in scripts, dialogues and expressions. Demo audio still works when off.',
    'Tunjukkan bantuan pinyin dalam skrip, dialog dan ungkapan. Audio demo masih berfungsi apabila dimatikan.',
  ],
  'profile.speechRate': <String>[
    '示范音语速',
    'Demo audio speed',
    'Kelajuan audio demo',
  ],
  'profile.speechSlow': <String>[
    '0.8× 慢速跟读',
    '0.8× slow shadowing',
    '0.8× ikut sebut perlahan'
  ],
  'profile.speechStandard': <String>[
    '0.9× 标准语速',
    '0.9× standard pace',
    '0.9× rentak standard'
  ],
  'profile.speechNatural': <String>[
    '1.0× 自然语速',
    '1.0× natural pace',
    '1.0× rentak semula jadi'
  ],
  'profile.ayouReminder': <String>[
    '阿游主动提醒',
    'Ayou proactive reminders',
    'Peringatan aktif Ayou'
  ],
  'profile.ayouReminderOn': <String>[
    '已开启',
    'On',
    'Didayakan',
  ],
  'profile.ayouReminderOff': <String>[
    '已静音',
    'Muted',
    'Disenyapkan',
  ],
  'profile.joinedDays': <String>[
    '已加入 {n} 天',
    'Day {n} with Lvyu',
    'Hari ke-{n} bersama Lvyu'
  ],
  'profile.goalMinutes': <String>['{n} 分钟/天', '{n} min/day', '{n} min/hari'],
  'profile.about': <String>['关于旅语', 'About Lvyu', 'Tentang Lvyu'],
  'profile.aboutBody': <String>[
    '旅语是一个职业中文学习工具：内容按岗位与真实服务场景组织，从零基础到独立兜底，陪你一步步开口。',
    'Lvyu is a vocational Chinese learning tool. Lessons follow real roles and service scenes, from first words to handling difficult moments on your own.',
    'Lvyu ialah alat pembelajaran Bahasa Cina vokasional. Pelajaran mengikut peranan dan senario perkhidmatan sebenar, daripada perkataan pertama hingga menangani situasi sukar.',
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
  'account.avatar': <String>['选择头像', 'Choose avatar', 'Pilih avatar'],
  'account.bio': <String>[
    '个性签名（选填）',
    'Personal note (optional)',
    'Nota peribadi (pilihan)'
  ],
  'account.goal': <String>[
    '每日学习目标',
    'Daily study goal',
    'Sasaran belajar harian'
  ],
  'account.goalMinutes': <String>['{n} 分钟/天', '{n} min/day', '{n} min/hari'],
  'account.level': <String>['当前中文水平', 'Chinese level', 'Tahap Cina'],
  'account.save': <String>['保存', 'Save', 'Simpan'],
  'account.saved': <String>['档案已更新', 'Profile updated', 'Profil dikemas kini'],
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
  'update.whatsNew': <String>[
    '更新内容',
    'What’s new',
    'Perubahan terkini',
  ],
  'update.whatsNewMini': <String>[
    '完整更新内容',
    'Full release notes',
    'Nota keluaran penuh',
  ],
  'update.whatsNewBuiltInShort': <String>[
    '完整更新内容 · 离线可读',
    'Full release notes · available offline',
    'Nota keluaran penuh · boleh dibaca luar talian',
  ],
  'update.whatsNewVersion': <String>[
    'v{version} · 完整更新说明',
    'v{version} · Full release notes',
    'v{version} · Nota keluaran penuh',
  ],
  'update.whatsNewLink': <String>[
    '查看完整更新内容',
    'View full release notes',
    'Lihat nota keluaran penuh',
  ],
  'update.whatsNewBuiltIn': <String>[
    '随安装包内置，无需联网也能完整阅读',
    'Built into the app — read it in full without a connection',
    'Terbina dalam aplikasi — boleh dibaca penuh tanpa Internet',
  ],
  'update.whatsNewFailed': <String>[
    '更新内容读取失败，请重试。',
    'Could not load the release notes. Please try again.',
    'Gagal memuatkan nota keluaran. Sila cuba lagi.',
  ],
  'update.whatsNewClose': <String>['关闭', 'Close', 'Tutup'],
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
    'Allow Lvyu to install unknown apps in system settings; we will continue when you return.',
    'Benarkan Lvyu memasang aplikasi tidak diketahui dalam tetapan sistem; kami akan teruskan apabila anda kembali.',
  ],
  'update.installPrompted': <String>[
    '已打开系统安装界面，请按提示完成安装。',
    'The system installer is open — follow the prompts to finish.',
    'Pemasang sistem dibuka — ikut arahan untuk selesai.',
  ],
  'update.installPromptedWindows': <String>[
    '安装程序已启动，请按提示完成更新。',
    'The installer has started — follow its prompts to finish the update.',
    'Pemasang telah dimulakan — ikut arahannya untuk menyelesaikan kemas kini.',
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
  'update.failure.untrustedSignature': <String>[
    '安装包的数字签名无效或不受信任，已停止安装。',
    'The installer\'s digital signature is invalid or not trusted — installation stopped.',
    'Tandatangan digital pemasang tidak sah atau tidak dipercayai — pemasangan dihentikan.',
  ],
  'update.failure.missingDigest': <String>[
    '发布信息缺少安装包的校验值，已停止应用内更新；请打开 Releases 手动下载。',
    'The release has no checksum for the installer — in-app update stopped. Open Releases to download manually.',
    'Keluaran ini tiada nilai semakan untuk pemasang — kemas kini dalam aplikasi dihentikan. Buka Releases untuk muat turun secara manual.',
  ],
  'update.failure.untrustedSource': <String>[
    '安装包来源不受信任，已停止应用内更新；请打开 Releases 手动下载。',
    'The installer source is not trusted — in-app update stopped. Open Releases to download manually.',
    'Sumber pemasang tidak dipercayai — kemas kini dalam aplikasi dihentikan. Buka Releases untuk muat turun secara manual.',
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
  'academy.map': <String>['地理闯关地图', 'Journey map', 'Peta cabaran'],
  'academy.daily.title': <String>[
    '阿游的每日任务',
    'Daily tasks with Ayou',
    'Tugasan harian Ayou',
  ],
  'academy.daily.progress': <String>[
    '已完成 {done}/3 · 约 8 分钟',
    '{done}/3 done · about 8 min',
    '{done}/3 selesai · kira-kira 8 minit',
  ],
  'academy.daily.remainingOne': <String>[
    '今日任务还差 1 项：{tasks}。',
    'You have 1 daily task left: {tasks}.',
    'Tinggal 1 tugasan harian: {tasks}.',
  ],
  'academy.daily.remainingMany': <String>[
    '今日任务还差 {count} 项：{tasks}。',
    'You have {count} daily tasks left: {tasks}.',
    'Tinggal {count} tugasan harian: {tasks}.',
  ],
  'academy.daily.allDone': <String>[
    '今日三项任务全部完成，真棒！明天再来继续打卡。',
    'All three daily tasks are complete — well done! Come back tomorrow to keep going.',
    'Ketiga-tiga tugasan hari ini selesai — tahniah! Kembali esok untuk meneruskan.',
  ],

  // --- 四板块（内容包） ------------------------------------------------------
  'board.section': <String>['课程内容', 'Course content', 'Kandungan kursus'],
  'board.more': <String>['查看全部', 'See all', 'Lihat semua'],
  'board.expressions.title': <String>[
    '常用表达',
    'Everyday Expressions',
    'Ungkapan Harian'
  ],
  'board.expressions.kicker': <String>[
    '先声夺人',
    'Opening Lines',
    'Pembuka Bicara'
  ],
  'board.expressions.lead': <String>[
    '高频短句，从打招呼到各岗位现场表达',
    'High-frequency lines, from greetings to front-line service',
    'Ayat kerap guna, daripada sapaan hingga perkhidmatan barisan hadapan',
  ],
  'board.guide.title': <String>['导览讲解', 'Guided Narration', 'Naratif Pemandu'],
  'board.guide.kicker': <String>[
    '循声入胜',
    'Following the Story',
    'Mengikut Cerita'
  ],
  'board.guide.lead': <String>[
    '成段讲解稿，从景点看点到美食与手艺',
    'Spoken presentations, from attraction highlights to food and crafts',
    'Pembentangan lisan, daripada tarikan hingga makanan dan kraf',
  ],
  'board.dialogue.title': <String>[
    '情景对话',
    'Situational Dialogues',
    'Dialog Situasi'
  ],
  'board.dialogue.kicker': <String>['对答如流', 'Give and Take', 'Soal Jawab'],
  'board.dialogue.lead': <String>[
    '真实服务场景，先听懂再选一句自然回应',
    'Real service settings: understand first, then choose a natural reply',
    'Situasi perkhidmatan sebenar: fahami dahulu, kemudian pilih jawapan semula jadi',
  ],
  'board.oral.title': <String>['口语训练', 'Speaking Practice', 'Latihan Lisan'],
  'board.oral.kicker': <String>['声入人心', 'Voiced Confidence', 'Keyakinan Suara'],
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
  'board.expressions.count': <String>[
    '{groups} 组 · {items} 句',
    '{groups} sets · {items} lines',
    '{groups} set · {items} baris',
  ],
  'board.guide.count': <String>[
    '{scripts} 篇 · {sentences} 句',
    '{scripts} scripts · {sentences} lines',
    '{scripts} skrip · {sentences} baris',
  ],
  'board.dialogue.count': <String>[
    '{scenes} 个场景 · {exchanges} 回合',
    '{scenes} scenes · {exchanges} turns',
    '{scenes} senario · {exchanges} pusingan',
  ],
  'board.oral.count': <String>[
    '{tasks} 题 · 3 类练习',
    '{tasks} tasks · 3 practice types',
    '{tasks} tugasan · 3 jenis latihan',
  ],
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
  'detail.answerOptions': <String>['可替换答句', 'Switch reply', 'Tukar jawapan'],
  'detail.answerOption': <String>['答法 {n}', 'Reply {n}', 'Balasan {n}'],
  'detail.listen': <String>['听一遍', 'Listen', 'Dengar'],
  'detail.playing': <String>['播放中', 'Playing', 'Sedang main'],
  'audio.pause': <String>['暂停', 'Pause', 'Jeda'],
  'audio.resume': <String>['继续播放', 'Resume', 'Sambung'],
  'audio.paused': <String>['已暂停', 'Paused', 'Dijeda'],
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
    '读音对齐和表达节奏都不错',
    'Word alignment and delivery pace both look good',
    'Penjajaran perkataan dan rentak penyampaian kedua-duanya baik',
  ],
  'score.tip.complete': <String>[
    '目标句有漏读，先补上漏掉的字词',
    'Some words in the target were missed — fill them in',
    'Ada perkataan sasaran tertinggal — lengkapkan',
  ],
  'score.tip.syllable': <String>[
    '有几处字词和原句读得不一样',
    'A few words differed from the target sentence',
    'Beberapa perkataan berbeza daripada ayat sasaran',
  ],
  'score.tip.extra': <String>[
    '多读了一些目标句以外的字词',
    'A few extra words were added beyond the target',
    'Ada perkataan tambahan di luar ayat sasaran',
  ],
  'score.tip.fast': <String>[
    '语速偏快，放慢一点把字读清',
    'A little fast — slow down for clearer words',
    'Sedikit cepat — perlahankan untuk sebutan lebih jelas',
  ],
  'score.tip.slow': <String>[
    '语速偏慢，试着把字词连成短语',
    'A little slow — try linking words into phrases',
    'Sedikit perlahan — cuba sambungkan perkataan menjadi frasa',
  ],
  'score.tip.pause': <String>[
    '句中有停顿偏长，试着把短语接起来',
    'A pause ran long — try linking the phrases',
    'Ada jeda yang panjang — cuba sambungkan frasa',
  ],
  'score.tip.noAsr': <String>[
    '没有可用的识别文字，无法核对读音，本次不出分；到 设置 → 语音 下载离线模型后再测。',
    'No transcript was available, so the words could not be checked and no score is given. Download an offline model in Settings → Audio and try again.',
    'Tiada transkripsi tersedia, jadi perkataan tidak dapat diperiksa dan tiada markah diberikan. Muat turun model luar talian dalam Tetapan → Audio dan cuba lagi.',
  ],
  'score.tip.noReference': <String>[
    '没有可对照的目标文本，本次不出分。',
    'There is no target text to compare against, so no score is given.',
    'Tiada teks sasaran untuk dibandingkan, jadi tiada markah diberikan.',
  ],
  'score.tip.silent': <String>[
    '没有检测到足够的说话声，检查麦克风后重新录一遍。',
    'Not enough speech was detected — check your microphone and record again.',
    'Tidak cukup suara dikesan — semak mikrofon dan rakam semula.',
  ],
  'score.tip.unverifiedSpeech': <String>[
    '识别到了文字，但录音音量过低或有效语音太短，无法可靠分析停顿与语速；靠近麦克风、用正常音量重录一遍。',
    'Text was recognised, but the recording is too quiet or has too little voiced audio to analyse pauses and pace reliably. Move closer to the microphone and record again at a normal volume.',
    'Teks dikesan, tetapi rakaman terlalu perlahan atau audio bersuara terlalu pendek untuk menganalisis jeda dan rentak dengan yakin. Dekatkan mikrofon dan rakam semula dengan kelantangan biasa.',
  ],
  'score.kind.follow': <String>[
    '跟读 · 本机参考分',
    'Shadowing · On-device reference',
    'Ikut sebut · Rujukan peranti'
  ],
  'score.kind.followUnscored': <String>[
    '跟读 · 本次未出分',
    'Shadowing · No score this time',
    'Ikut sebut · Tiada markah kali ini'
  ],
  'score.follow.content': <String>[
    '读音对齐',
    'Word alignment',
    'Penjajaran sebutan'
  ],
  'score.follow.fluency': <String>[
    '流利节奏',
    'Flow & pace',
    'Kelancaran & rentak'
  ],
  'score.follow.contentMeaning': <String>[
    '端侧识别文字与目标句按不带声调的拼音对齐：同音字不算错，近音按部分命中，漏读、读错、多读分别计数；不比较音色、声调或声学相似度。',
    'Aligns the on-device transcript with the target by tone-free pinyin: homophones are not errors, near sounds earn partial credit, and missing, wrong and extra words are counted separately. Voice timbre, tone and acoustic similarity are not compared.',
    'Menjajarkan transkripsi pada peranti dengan ayat sasaran melalui pinyin tanpa nada: homofon bukan kesilapan, bunyi hampir diberi kredit separa, dan perkataan tertinggal, salah dan lebihan dikira berasingan. Warna suara, nada dan kesamaan akustik tidak dibandingkan.',
  ],
  'score.follow.flowMeaning': <String>[
    '停顿与有效发声占比占 65%，语速合理性占 35%；正常换气不扣分，绝对时长和参考时长都不计分，也不评音色或音量。',
    'Pauses and voiced ratio make up 65%; pace suitability makes up 35%. Normal breaths are not penalised, absolute and reference durations are not scored, and timbre or loudness is not judged.',
    'Jeda dan nisbah suara menyumbang 65%; kesesuaian rentak 35%. Bernafas secara normal tidak dihukum, tempoh mutlak dan rujukan tidak dinilai, dan warna suara atau kelantangan tidak diadili.',
  ],
  'score.follow.confHigh': <String>[
    '目标句识别充分，读音对齐和节奏都有足够证据，这个参考分可信。',
    'The target was recognised well, with enough evidence for both word alignment and pace; this reference score is reliable.',
    'Ayat sasaran dikenali dengan baik, dengan bukti cukup untuk penjajaran perkataan dan rentak; skor rujukan ini boleh dipercayai.',
  ],
  'score.follow.confMedium': <String>[
    '能识别出部分目标内容，但重合有限，结果只作大致参考。',
    'Part of the target was recognised, but the overlap is limited; treat the result as a rough guide.',
    'Sebahagian ayat sasaran dikenali, tetapi pertindihan terhad; anggap keputusan ini sebagai panduan kasar.',
  ],
  'score.follow.confLow': <String>[
    '识别文字与目标句重合很少，或录音较短，可能是漏读，也可能是识别误差；建议重录。',
    'The transcript overlaps little with the target, or the recording is short. This may be a missed reading or a recognition error; please record again.',
    'Transkripsi kurang bertindih dengan ayat sasaran, atau rakaman pendek. Ini mungkin bacaan tertinggal atau ralat pengecaman; sila rakam semula.',
  ],
  'score.follow.confTip': <String>[
    '在安静环境靠近麦克风，听完示范后一次读完整句。',
    'Move closer to the microphone in a quiet place and read the whole line in one go after listening.',
    'Dekatkan mikrofon di tempat tenang dan baca seluruh ayat sekali jalan selepas mendengar contoh.',
  ],
  'score.follow.evidenceContent': <String>[
    '完全命中 {exact}/{total} 个音节 · 近音 {near} · 漏 {missing} · 错 {wrong} · 多 {extra}',
    'Exact {exact}/{total} syllables · near {near} · missing {missing} · wrong {wrong} · extra {extra}',
    'Tepat {exact}/{total} suku kata · hampir {near} · tertinggal {missing} · salah {wrong} · lebihan {extra}',
  ],
  'score.follow.evidenceFlow': <String>[
    '有效发声 {s} 秒 · 最长停顿 {p} 秒（偏长 {n} 次） · 语速约 {r} 音节/秒',
    'Voiced {s}s · longest pause {p}s ({n} long) · about {r} syllables/s',
    'Bersuara {s}s · jeda terpanjang {p}s ({n} panjang) · kira-kira {r} suku kata/s',
  ],
  'score.follow.suggestMissingTitle': <String>[
    '补上漏掉的字词',
    'Fill in the missing words',
    'Lengkapkan perkataan yang tertinggal',
  ],
  'score.follow.wholeSentence': <String>[
    '目标句',
    'the target sentence',
    'ayat sasaran',
  ],
  'score.follow.suggestMissingBody': <String>[
    '这次漏了「{words}」。先听示范，把漏掉的部分读两遍，再从头连读整句。',
    'You missed “{words}”. Listen to the model, read the missed part twice, then read the whole sentence from the start.',
    'Anda tertinggal “{words}”. Dengar contoh, baca bahagian itu dua kali, kemudian baca seluruh ayat dari awal.',
  ],
  'score.follow.suggestWrongTitle': <String>[
    '把读错的字词改过来',
    'Correct the words you read differently',
    'Betulkan perkataan yang tersalah baca',
  ],
  'score.follow.suggestWrongBody': <String>[
    '「{words}」和目标句不一致。对照原句读准这些词，再整句跟读两遍。',
    '“{words}” differed from the target. Read these words accurately against the sentence, then shadow the whole line twice.',
    '“{words}” berbeza daripada ayat sasaran. Baca perkataan ini dengan tepat berdasarkan ayat, kemudian ikut sebut seluruh ayat dua kali.',
  ],
  'score.follow.suggestExtraTitle': <String>[
    '去掉多读的字词',
    'Drop the extra words',
    'Buang perkataan lebihan',
  ],
  'score.follow.suggestExtraBody': <String>[
    '这次多读了「{words}」。先按目标句逐词指读一遍，再录音，不额外加词。',
    'You added “{words}”. Point and read the target word by word once, then record again without adding words.',
    'Anda menambah “{words}”. Tunjuk dan baca ayat sasaran perkataan demi perkataan sekali, kemudian rakam semula tanpa menambah perkataan.',
  ],
  'score.follow.suggestPauseTitle': <String>[
    '把长停顿接起来',
    'Link the long pause',
    'Sambungkan jeda panjang',
  ],
  'score.follow.suggestPauseBody': <String>[
    '最长停了 {s} 秒。把目标句分成两三个短语，先连贯读好一组，再一组接一组读完。',
    'The longest pause was {s}s. Split the target into two or three phrases, read each smoothly, then join them.',
    'Jeda terpanjang {s}s. Bahagikan ayat sasaran kepada dua atau tiga frasa, baca setiap satu dengan lancar, kemudian sambungkan.',
  ],
  'score.follow.suggestFastTitle': <String>[
    '放慢一点，把字读清',
    'Slow down and articulate',
    'Perlahankan dan sebut dengan jelas',
  ],
  'score.follow.suggestFastBody': <String>[
    '语速偏快容易吞字。每个字多留半拍，先读清楚，再逐步接近自然语速。',
    'Going fast can swallow syllables. Give each syllable a little more room; aim for clarity first, then a natural pace.',
    'Terlalu cepat boleh menelan suku kata. Beri setiap suku kata ruang lebih; utamakan kejelasan dahulu, kemudian rentak semula jadi.',
  ],
  'score.follow.suggestSlowTitle': <String>[
    '把字连成短语，再逐步提速',
    'Link words into phrases, then build speed',
    'Sambungkan perkataan menjadi frasa, kemudian tingkatkan kelajuan',
  ],
  'score.follow.suggestSlowBody': <String>[
    '语速偏慢、字和字隔得较开。先按词连读，熟练后整句连起来读。',
    'The pace is slow and words are separated. Read word groups together first, then join the whole line once comfortable.',
    'Rentaknya perlahan dan perkataan terpisah. Baca kelompok perkataan bersama dahulu, kemudian sambungkan seluruh ayat setelah lancar.',
  ],
  'score.follow.suggestGoodTitle': <String>[
    '保持这个状态',
    'Keep this up',
    'Kekalkan prestasi ini',
  ],
  'score.follow.suggestGoodBody': <String>[
    '读音对齐和节奏都不错。可以再录一遍，试着读得更自然。',
    'Word alignment and pace are both good. Record once more and aim to sound more natural.',
    'Penjajaran perkataan dan rentak kedua-duanya baik. Rakam sekali lagi dan cuba bunyi lebih semula jadi.',
  ],
  'score.follow.footnote': <String>[
    '本机跟读练习参考分，不是考试评分，也不评价音色、声调或声学相似度；读音对齐按端侧识别文字的去声调拼音近似比对，识别错误会影响结果。',
    'An on-device shadowing practice reference, not an exam score. It does not judge timbre, tone or acoustic similarity; word alignment compares tone-free pinyin from the on-device transcript, so recognition errors can affect the result.',
    'Rujukan latihan ikut sebut pada peranti, bukan skor peperiksaan. Ia tidak menilai warna suara, nada atau kesamaan akustik; penjajaran perkataan membandingkan pinyin tanpa nada daripada transkripsi pada peranti, jadi ralat pengecaman boleh mempengaruhi keputusan.',
  ],
  'score.unscored.factRecorded': <String>[
    '录音 {s} 秒',
    'Recording {s}s',
    'Rakaman {s}s',
  ],
  'score.unscored.factVoiced': <String>[
    '检测到发声 {s} 秒（不计分）',
    'Speech detected for {s}s (not scored)',
    'Suara dikesan selama {s}s (tidak dinilai)',
  ],
  'score.unscored.followNoTranscript': <String>[
    '没有可用的识别文字，无法核对读音内容，因此本次不出分；录音和回放仍然保留。',
    'No usable transcript was recognised, so the words read could not be checked and no score is given. Your recording and playback are kept.',
    'Tiada transkripsi berguna dikesan, jadi perkataan yang dibaca tidak dapat diperiksa dan tiada markah diberikan. Rakaman dan main semula anda disimpan.',
  ],
  'score.unscored.oralNoTranscript': <String>[
    '没有可用的识别文字，无法核对内容与要点，因此本次不出分；录音和回放仍然保留。',
    'No usable transcript was recognised, so content and key points could not be checked and no score is given. Your recording and playback are kept.',
    'Tiada transkripsi berguna dikesan, jadi kandungan dan isi utama tidak dapat diperiksa dan tiada markah diberikan. Rakaman dan main semula anda disimpan.',
  ],
  'score.unscored.noReference': <String>[
    '这道题缺少可对照的参考文本或要点，无法核对内容，因此本次不出分。',
    'This task has no reference text or key points to check against, so no score is given.',
    'Tugasan ini tiada teks rujukan atau isi utama untuk dibandingkan, jadi tiada markah diberikan.',
  ],
  'score.unscored.silent': <String>[
    '这段录音里几乎没有检测到说话声，无法分析内容与节奏，因此本次不出分。',
    'Almost no speech was detected in this recording, so content and pace cannot be analysed and no score is given.',
    'Hampir tiada suara dikesan dalam rakaman ini, jadi kandungan dan rentak tidak dapat dianalisis dan tiada markah diberikan.',
  ],
  'score.unscored.unverifiedSpeech': <String>[
    '已识别到文字，但录音音量过低或有效语音太短，无法可靠分析停顿与语速，因此本次不出分；录音与回放仍然保留。',
    'Text was recognised, but the recording is too quiet or has too little voiced audio to analyse pauses and pace reliably, so no score is given. Your recording and playback are kept.',
    'Teks dikesan, tetapi rakaman terlalu perlahan atau audio bersuara terlalu pendek untuk menganalisis jeda dan rentak dengan yakin, jadi tiada markah diberikan. Rakaman dan main semula anda disimpan.',
  ],
  'score.unscored.downloadTitle': <String>[
    '开启识别或下载离线模型后再测',
    'Turn on recognition or download an offline model, then try again',
    'Hidupkan pengecaman atau muat turun model luar talian, kemudian cuba lagi',
  ],
  'score.unscored.downloadBody': <String>[
    '到 设置 → 语音 开启文字识别；还没有模型就点「离线识别模型」下载。准备好后再录一遍，模型只在本机运行。',
    'Go to Settings → Audio and turn on speech recognition. If no model is installed yet, download an offline recognition model there. Then record again; the model runs on this device.',
    'Pergi ke Tetapan → Audio dan hidupkan pengecaman pertuturan. Jika belum ada model, muat turun model pengecaman luar talian di situ. Kemudian rakam semula; model berjalan pada peranti ini.',
  ],
  'score.unscored.silentTitle': <String>[
    '检查麦克风后重新录一遍',
    'Check your microphone and record again',
    'Semak mikrofon dan rakam semula',
  ],
  'score.unscored.silentBody': <String>[
    '靠近麦克风，在安静环境里用正常音量把内容说完整。',
    'Move closer to the microphone and say the whole answer at a normal volume in a quiet place.',
    'Dekatkan mikrofon dan sebut keseluruhan jawapan dengan kelantangan biasa di tempat tenang.',
  ],
  'score.unscored.practiceFollowTitle': <String>[
    '先回放，再对照示范练一遍',
    'Replay, then practise along with the model',
    'Main semula, kemudian berlatih bersama contoh',
  ],
  'score.unscored.practiceFollowBody': <String>[
    '回放自己的录音，听一遍示范音并跟着读两遍；录音秒数只作记录，不代表说得好坏。',
    'Play back your recording, listen to the model and shadow it twice. Recorded seconds are a log only, not a judgement.',
    'Main semula rakaman anda, dengar contoh dan ikut sebut dua kali. Saat rakaman hanya catatan, bukan penilaian.',
  ],
  'score.unscored.practiceOralTitle': <String>[
    '先回放，再对照示例练一遍',
    'Replay, then practise against the sample answer',
    'Main semula, kemudian berlatih dengan jawapan contoh',
  ],
  'score.unscored.practiceOralBody': <String>[
    '回放自己的录音，对照示例答案或要点重新组织一遍；准备好了再录音。',
    'Play back your recording, reorganise your answer against the sample or key points, then record when ready.',
    'Main semula rakaman anda, susun semula jawapan berdasarkan contoh atau isi utama, kemudian rakam apabila bersedia.',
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
  'timer.running': <String>['进行中', 'In progress', 'Sedang berjalan'],
  'timer.target': <String>[
    '目标 {target}',
    'Target {target}',
    'Sasaran {target}'
  ],
  'timer.semantics': <String>[
    '已用 {elapsed}，目标 {target}',
    'Elapsed {elapsed}, target {target}',
    'Berlalu {elapsed}, sasaran {target}',
  ],
  'settings.keyboardHint': <String>[
    '键盘操作：按 Tab 显示焦点框，移动或点击鼠标即退出',
    'Keyboard navigation: press Tab to show focus outlines; move or click the mouse to exit',
    'Navigasi papan kekunci: tekan Tab untuk memaparkan fokus; gerakkan atau klik tetikus untuk keluar',
  ],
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
    '内容和节奏都不错，继续保持这个状态。',
    'Content and pace both look good — keep it up.',
    'Kandungan dan rentak kedua-duanya baik — teruskan.',
  ],
  'oral.auto.hintNoAsr': <String>[
    '没有可用的识别文字，无法核对内容与要点，本次不出分；到 设置 → 语音 开启识别或下载离线模型后再录一遍。',
    'No usable transcript was recognised, so content and key points could not be checked and no score is given. In Settings → Audio, turn on recognition or download an offline model, then record again.',
    'Tiada transkripsi berguna dikesan, jadi kandungan dan isi utama tidak dapat diperiksa dan tiada markah diberikan. Dalam Tetapan → Audio, hidupkan pengecaman atau muat turun model luar talian, kemudian rakam semula.',
  ],
  'oral.auto.hintNoReference': <String>[
    '这道题缺少可对照的参考文本或要点，无法核对内容，本次不出分。',
    'This task has no reference text or key points to check against, so no score is given.',
    'Tugasan ini tiada teks rujukan atau isi utama untuk dibandingkan, jadi tiada markah diberikan.',
  ],
  'oral.auto.hintSilent': <String>[
    '没有检测到足够的说话声，检查麦克风后重新说一遍。',
    'Not enough speech was detected — check your microphone and try again.',
    'Tidak cukup suara dikesan — semak mikrofon dan cuba lagi.',
  ],
  'oral.auto.hintUnverifiedSpeech': <String>[
    '识别到了文字，但录音音量过低或有效语音太短，无法可靠分析停顿与语速，本次不出分；靠近麦克风、用正常音量重录一遍。',
    'Text was recognised, but the recording is too quiet or has too little voiced audio to analyse pauses and pace reliably, so no score is given. Move closer to the microphone and record again at a normal volume.',
    'Teks dikesan, tetapi rakaman terlalu perlahan atau audio bersuara terlalu pendek untuk menganalisis jeda dan rentak dengan yakin, jadi tiada markah diberikan. Dekatkan mikrofon dan rakam semula dengan kelantangan biasa.',
  ],
  'oral.auto.hintMissing': <String>[
    '有些内容没说到，先对照漏掉的字词补成短句，再连起来说一遍。',
    'Some content was missing — turn the missed words into short sentences, then link them together and say it again.',
    'Sebahagian kandungan tidak disebut — jadikan perkataan yang tertinggal ayat pendek, kemudian sambungkan dan sebut semula.',
  ],
  'oral.auto.hintWrong': <String>[
    '有几处说法和参考示例不一致，对照标出的词放慢再说一遍。',
    'A few words differed from the sample — read the marked words slowly and say the answer again.',
    'Beberapa perkataan berbeza daripada contoh — baca perkataan yang ditanda dengan perlahan dan sebut jawapan semula.',
  ],
  'oral.auto.hintExtra': <String>[
    '多说了些偏离参考内容的话，试着围绕要点用更短的句子说清楚。',
    'There was extra content beyond the reference — try saying it more concisely around the key points.',
    'Ada kandungan tambahan di luar rujukan — cuba nyatakan dengan lebih ringkas mengikut isi utama.',
  ],
  'oral.auto.hintPoints': <String>[
    '有些要点没说到，先给每个漏掉的要点各说一句，再连起来说完整。',
    'Some key points were missing — say one short sentence for each missing point, then link them together.',
    'Beberapa isi utama tidak disebut — sebut satu ayat pendek untuk setiap isi yang tertinggal, kemudian sambungkan.',
  ],
  'oral.auto.hintPause': <String>[
    '中间停顿偏长，可以先把要点连成短句说，再补细节。',
    'There is a long pause — try linking your key points in short sentences first, then add detail.',
    'Terdapat jeda panjang — cuba sambungkan isi utama dalam ayat pendek dahulu, kemudian tambah butiran.',
  ],
  'oral.auto.hintFast': <String>[
    '说得偏快，容易吞字；每个字多留半拍，先求清楚再求快。',
    'A little fast — leave a little more space for each syllable; clarity first, then speed.',
    'Sedikit cepat — beri ruang lebih untuk setiap suku kata; kejelasan dahulu, kemudian kelajuan.',
  ],
  'oral.auto.hintSlow': <String>[
    '语速偏慢、字词隔得较开；先把要点连成短句，再逐步连贯起来。',
    'A little slow and separated — link key points into short phrases first, then make them flow.',
    'Sedikit perlahan dan terpisah — sambungkan isi utama menjadi frasa pendek dahulu, kemudian jadikan lebih lancar.',
  ],
  'oral.auto.content': <String>[
    '内容对齐',
    'Content alignment',
    'Penjajaran kandungan'
  ],
  'oral.auto.keyPoints': <String>[
    '要点覆盖',
    'Key-point coverage',
    'Liputan isi utama'
  ],
  'oral.auto.fluency': <String>['流利节奏', 'Flow & pace', 'Kelancaran & rentak'],
  'oral.auto.contentMeaning': <String>[
    '端侧识别文字与参考示例按不带声调的拼音对齐：同音字不算错，近音按部分命中，漏词、错词、多词分别计数；不比较音色、声调或声学相似度。',
    'Aligns the on-device transcript with the sample by tone-free pinyin: homophones are not errors, near sounds earn partial credit, and missing, wrong and extra words are counted separately. Timbre, tone and acoustic similarity are not compared.',
    'Menjajarkan transkripsi pada peranti dengan contoh melalui pinyin tanpa nada: homofon bukan kesilapan, bunyi hampir diberi kredit separa, dan perkataan tertinggal, salah dan lebihan dikira berasingan. Warna suara, nada dan kesamaan akustik tidak dibandingkan.',
  ],
  'oral.auto.keyPointsMeaning': <String>[
    '题目要求涵盖的要点里，识别文字实际说到了多少：逐要点算字词覆盖率，覆盖到 75% 记为说到；识别的是同音字也计入，不要求逐字照念示例。',
    'How many required key points appear in the recognised words. Each point earns credit for the share of its words covered, and 75% counts as covered. Homophones count, so the sample need not be repeated word for word.',
    'Berapa banyak isi utama yang wajib muncul dalam perkataan yang dikenali. Setiap isi diberi kredit mengikut bahagian perkataannya yang diliputi, dan 75% dikira diliputi. Homofon dikira, jadi contoh tidak perlu diulang perkataan demi perkataan.',
  ],
  'oral.auto.fluencyMeaning': <String>[
    '停顿与有效发声占比占 65%，语速合理性占 35%；正常换气不扣分，绝对时长和参考时长都不计分，也不评音色或音量。',
    'Pauses and voiced ratio make up 65%; pace suitability makes up 35%. Normal breaths are not penalised, absolute and reference durations are not scored, and timbre or loudness is not judged.',
    'Jeda dan nisbah suara menyumbang 65%; kesesuaian rentak 35%. Bernafas secara normal tidak dihukum, tempoh mutlak dan rujukan tidak dinilai, dan warna suara atau kelantangan tidak diadili.',
  ],
  'oral.auto.kind': <String>[
    '口语闯关 · 本机参考分',
    'Speaking drill · On-device reference',
    'Latihan bertutur · Rujukan peranti'
  ],
  'oral.auto.kindNoScore': <String>[
    '口语闯关 · 本次未出分',
    'Speaking drill · No score this time',
    'Latihan bertutur · Tiada markah kali ini'
  ],
  'oral.auto.kindGuide': <String>[
    '讲解练习 · 本机参考分',
    'Guide practice · On-device reference',
    'Latihan panduan · Rujukan peranti'
  ],
  'oral.auto.kindGuideNoScore': <String>[
    '讲解练习 · 本次未出分',
    'Guide practice · No score this time',
    'Latihan panduan · Tiada markah kali ini'
  ],
  'oral.auto.notScoredSummary': <String>[
    '本次未出分，也不计入成绩。你的录音和示范仍然保留，可以回放对照；准备好后按下面的建议再练一遍。',
    'No score was given and no result was recorded. Your recording and the sample are still here to replay and compare; when ready, follow the suggestions below and try again.',
    'Tiada markah diberikan dan tiada keputusan direkodkan. Rakaman anda dan contoh masih tersedia untuk dimain semula dan dibandingkan; apabila bersedia, ikut cadangan di bawah dan cuba lagi.',
  ],
  'oral.auto.bandHigh': <String>[
    '说得很到位',
    'Well delivered',
    'Disampaikan dengan baik'
  ],
  'oral.auto.bandGood': <String>['不错', 'Good', 'Bagus'],
  'oral.auto.bandKeep': <String>['继续练', 'Keep practising', 'Teruskan latihan'],
  'oral.auto.bandStart': <String>[
    '先打基础',
    'Build the basics',
    'Bina asas dahulu'
  ],
  'oral.auto.confHigh': <String>[
    '识别文字与参考内容重合充分，内容和节奏都有足够证据，这个参考分较可信。',
    'The transcript overlaps well with the reference, giving enough evidence for both content and pace; this reference score is fairly reliable.',
    'Transkripsi bertindih dengan baik dengan rujukan, memberi bukti cukup untuk kandungan dan rentak; skor rujukan ini agak boleh dipercayai.',
  ],
  'oral.auto.confMedium': <String>[
    '识别文字可用，但内容或要点重合仍有限，分数只作大致参考。',
    'The transcript is usable, but overlap with the content or key points is still limited; treat the score as a rough guide.',
    'Transkripsi boleh digunakan, tetapi pertindihan dengan kandungan atau isi utama masih terhad; anggap skor sebagai panduan kasar.',
  ],
  'oral.auto.confLow': <String>[
    '识别文字与参考内容重合很少，可能漏说，也可能是识别误差；分数只作很粗的线索。',
    'The transcript overlaps little with the reference. This may be omitted content or a recognition error; treat the score only as a weak signal.',
    'Transkripsi kurang bertindih dengan rujukan. Ini mungkin kandungan tertinggal atau ralat pengecaman; anggap skor hanya sebagai petunjuk lemah.',
  ],
  'oral.auto.confTip': <String>[
    '在安静环境靠近麦克风、一次说完，结果会更可信。',
    'Move closer to the microphone in a quiet place and finish in one go for a more reliable result.',
    'Dekatkan mikrofon di tempat tenang dan habiskan dalam satu cubaan untuk keputusan lebih dipercayai.',
  ],
  'oral.auto.factSpoke': <String>[
    '说了 {s} 秒',
    'Spoke for {s}s',
    'Bercakap {s} saat'
  ],
  'oral.auto.factRef': <String>[
    '参考示例约 {s} 秒（不计分）',
    'Sample is about {s}s (not scored)',
    'Contoh kira-kira {s}s (tidak dinilai)'
  ],
  'oral.auto.evidenceContent': <String>[
    '完全命中 {exact}/{total} 个音节 · 近音 {near} · 漏 {missing} · 错 {wrong} · 多 {extra}',
    'Exact {exact}/{total} syllables · near {near} · missing {missing} · wrong {wrong} · extra {extra}',
    'Tepat {exact}/{total} suku kata · hampir {near} · tertinggal {missing} · salah {wrong} · lebihan {extra}',
  ],
  'oral.auto.evidenceKeywords': <String>[
    '说到 {hit}/{total} 个要点 · 平均覆盖 {pct}%',
    'Covered {hit}/{total} key points · average coverage {pct}%',
    'Merangkumi {hit}/{total} isi utama · purata liputan {pct}%',
  ],
  'oral.auto.evidenceFluency': <String>[
    '有效发声 {s} 秒 · 最长停顿 {p} 秒（偏长 {n} 次） · 语速约 {r} 音节/秒',
    'Voiced {s}s · longest pause {p}s ({n} long) · about {r} syllables/s',
    'Bersuara {s}s · jeda terpanjang {p}s ({n} panjang) · kira-kira {r} suku kata/s',
  ],
  'oral.auto.suggestContentTitle': <String>[
    '把漏掉的字词补全',
    'Fill in the missing words',
    'Lengkapkan perkataan yang tertinggal',
  ],
  'oral.auto.suggestContentBody': <String>[
    '漏了「{words}」。先对照示例把漏掉的部分各说成一句短句，再连起来说一遍。',
    'Missing “{words}”. Turn each missed part into a short sentence against the sample, then say them together.',
    'Tertinggal “{words}”. Jadikan setiap bahagian yang tertinggal satu ayat pendek berdasarkan contoh, kemudian sebut bersama.',
  ],
  'oral.auto.suggestKeywordsTitle': <String>[
    '补上没提到的要点',
    'Add the missing key points',
    'Tambah isi utama yang tertinggal',
  ],
  'oral.auto.suggestKeywordsBody': <String>[
    '还缺「{words}」这些要点。先给每个要点各说一句短句，再连起来完整说一遍。',
    'Still missing “{words}”. Say one short sentence for each point, then link them into a complete answer.',
    'Masih kurang “{words}”. Sebut satu ayat pendek untuk setiap isi, kemudian sambungkan menjadi jawapan lengkap.',
  ],
  'oral.auto.suggestKeyDetailTitle': <String>[
    '把要点说得更完整',
    'Cover each key point more fully',
    'Liputi setiap isi utama dengan lebih lengkap',
  ],
  'oral.auto.suggestKeyDetailBody': <String>[
    '有些要点只说到了部分字词。对照题目要求，把每个要点补成一句完整的话，再连起来说一遍。',
    'Some key points were only partly covered. Check the task, turn each point into a complete sentence, then link them and say the answer again.',
    'Sesetengah isi utama hanya diliputi sebahagian. Semak tugasan, jadikan setiap isi satu ayat lengkap, kemudian sambungkan dan sebut jawapan semula.',
  ],
  'oral.auto.suggestCompareTitle': <String>[
    '对照示例再说一遍',
    'Compare with the sample and say it again',
    'Bandingkan dengan contoh dan sebut semula',
  ],
  'oral.auto.suggestCompareBody': <String>[
    '说出的字词与示例重合还不充分。先回放自己的录音，再对照示例把意思说完整。',
    'The recognised words still overlap little with the sample. Replay your recording, then use the sample to express the idea more fully.',
    'Perkataan yang dikenali masih kurang bertindih dengan contoh. Main semula rakaman anda, kemudian gunakan contoh untuk menyatakan idea dengan lebih lengkap.',
  ],
  'oral.auto.suggestWrongTitle': <String>[
    '把说错的词读准',
    'Correct the words you said differently',
    'Betulkan perkataan yang tersalah sebut',
  ],
  'oral.auto.suggestWrongBody': <String>[
    '回放对照「{words}」，放慢读两遍再重新说一遍。',
    'Replay and compare “{words}”, read them slowly twice, then say the answer again.',
    'Main semula dan bandingkan “{words}”, baca perlahan dua kali, kemudian sebut jawapan semula.',
  ],
  'oral.auto.suggestPauseTitle': <String>[
    '把长停顿接起来',
    'Link the long pause',
    'Sambungkan jeda panjang',
  ],
  'oral.auto.suggestPauseBody': <String>[
    '最长停了 {s} 秒；先用「第一…第二…最后…」列 3 个关键词，再连着说一遍。',
    'The longest pause was {s}s. List three keywords with “first… second… finally…”, then say them in one go.',
    'Jeda terpanjang {s}s. Senaraikan tiga kata kunci dengan “pertama… kedua… akhirnya…”, kemudian sebut sekali jalan.',
  ],
  'oral.auto.suggestFastTitle': <String>[
    '放慢一点，把字说清',
    'Slow down and articulate',
    'Perlahankan dan sebut dengan jelas',
  ],
  'oral.auto.suggestFastBody': <String>[
    '说得偏快；每个字多留半拍，先求清楚再求快。',
    'A little fast — leave a little more space for each syllable; clarity first, then speed.',
    'Sedikit cepat — beri ruang lebih untuk setiap suku kata; kejelasan dahulu, kemudian kelajuan.',
  ],
  'oral.auto.suggestSlowTitle': <String>[
    '把要点连成短句，再逐步连贯',
    'Link key points into phrases and build flow',
    'Sambungkan isi utama menjadi frasa dan bina kelancaran',
  ],
  'oral.auto.suggestSlowBody': <String>[
    '语速偏慢、字词隔得较开；先按要点连成短句，熟练后逐步提速。',
    'A little slow and separated — link key points into short sentences, then build up speed once comfortable.',
    'Sedikit perlahan dan terpisah — sambungkan isi utama menjadi ayat pendek, kemudian tingkatkan kelajuan setelah lancar.',
  ],
  'oral.auto.suggestExtraTitle': <String>[
    '删掉偏离要点的内容',
    'Trim content that drifts from the points',
    'Buang kandungan yang menyimpang daripada isi utama',
  ],
  'oral.auto.suggestExtraBody': <String>[
    '「{words}」不是这题需要的内容，先围绕要点说短句。',
    '“{words}” is not needed for this task — keep short sentences around the key points.',
    '“{words}” tidak diperlukan untuk tugasan ini — kekalkan ayat pendek sekitar isi utama.',
  ],
  'oral.auto.suggestGoodTitle': <String>[
    '保持这个状态',
    'Keep this up',
    'Kekalkan prestasi ini',
  ],
  'oral.auto.suggestGoodBody': <String>[
    '内容和节奏都不错。用同样的方式练下一题，或把刚才的答案换一种说法。',
    'Content and pace both look good. Try the next task the same way, or say your answer another way.',
    'Kandungan dan rentak kedua-duanya baik. Cuba tugasan seterusnya dengan cara sama, atau sebut jawapan dengan cara lain.',
  ],
  'oral.auto.footnote': <String>[
    '本机练习参考分，不是考试评分，也不评价音色、声调或声学相似度；内容与要点按端侧识别文字的去声调拼音近似比对，识别错误会影响结果。',
    'An on-device practice reference, not an exam score. It does not judge timbre, tone or acoustic similarity; content and key points compare tone-free pinyin from the on-device transcript, so recognition errors can affect the result.',
    'Rujukan latihan pada peranti, bukan skor peperiksaan. Ia tidak menilai warna suara, nada atau kesamaan akustik; kandungan dan isi utama membandingkan pinyin tanpa nada daripada transkripsi pada peranti, jadi ralat pengecaman boleh mempengaruhi keputusan.',
  ],
  'oral.auto.mySelfScore': <String>[
    '我的自评 {n} / {max}',
    'My self-rating {n} / {max}',
    'Penilaian kendiri saya {n} / {max}'
  ],

  // --- 分级与岗位（v0.6.1）---------------------------------------------------
  'level.guide.title': <String>[
    '分级标准',
    'Level guide',
    'Panduan tahap',
  ],
  'level.guide.intro': <String>[
    '旅语按欧洲语言共同参考框架（CEFR）的 can-do 描述，把练习任务分为 A1 入门、A2 基础、B1 进阶三级；它说明课程难度，不是官方考试或认证。零基础内容放在 A1 的启蒙营里。',
    'Lvyu tags practice tasks as A1, A2 or B1 using CEFR can-do descriptors. These levels describe lesson demand, not an official exam or certificate. Complete-beginner lessons sit inside the A1 starter camp.',
    'Lvyu menandakan tugasan sebagai A1, A2 atau B1 berdasarkan deskriptor can-do CEFR. Tahap ini menerangkan tahap kesukaran pelajaran, bukan peperiksaan rasmi. Pelajaran untuk pemula sepenuhnya berada dalam kem A1.',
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
    'Basis: Council of Europe CEFR self-assessment grid and Companion Volume can-do descriptors. Lvyu rates each item by task demand, language complexity, familiarity and independence. Levels guide recommendations only; they are not certification or locks.',
    'Asas: grid penilaian kendiri CEFR dan deskriptor can-do Companion Volume Majlis Eropah. Lvyu menilai setiap item berdasarkan kerumitan tugasan, bahasa, kebiasaan dan kemandirian. Tahap hanya panduan, bukan pensijilan atau kunci.',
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
  'taxonomy.general': <String>['通用', 'General', 'Umum'],
  'taxonomy.role': <String>['职业', 'Role-specific', 'Khusus peranan'],
  'taxonomy.myRole': <String>['我的职业', 'My role', 'Peranan saya'],
  'taxonomy.otherRole': <String>['其他职业', 'Other role', 'Peranan lain'],
  'taxonomy.other': <String>['其他', 'Other', 'Lain-lain'],
  'taxonomy.filterAll': <String>['全部内容', 'All', 'Semua'],
  'taxonomy.filterGeneral': <String>['通用', 'General', 'Umum'],
  'taxonomy.filterMyRole': <String>['我的职业', 'My role', 'Peranan saya'],
  'taxonomy.filterOther': <String>['其他 / 拓展', 'Other', 'Lain-lain'],
  'taxonomy.matchedHint': <String>[
    '内容按「通用 → 我的职业 → 其他职业 → 其他」排列；其他职业与拓展内容仍可选择。',
    'Content is ordered General → My role → Other roles → Other; other-role and extension material stay optional.',
    'Kandungan disusun Umum → Peranan saya → Peranan lain → Lain-lain; peranan lain dan bahan lanjutan kekal pilihan.',
  ],
  'taxonomy.noRoleHint': <String>[
    '到「我的」补上职业后，内容会按「通用 → 我的职业 → 其他职业」排列，并突出你的岗位内容。',
    'Add your role in Me and content is ordered General → My role → Other roles, with your role highlighted.',
    'Tambah peranan anda dalam Saya dan kandungan disusun Umum → Peranan saya → Peranan lain, dengan peranan anda ditonjolkan.',
  ],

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
  'asr.model.notInstalled': <String>[
    '未下载',
    'Not downloaded',
    'Belum dimuat turun'
  ],
  'asr.model.recommended': <String>['推荐', 'Recommended', 'Disyorkan'],
  'asr.model.bundleNote': <String>[
    '模型不随安装包附带，下载源只有 hf-mirror 与 Hugging Face（可自建镜像）。选择只会记下你想用哪一个，下载并校验完成后才会真正参与识别。',
    'Models are not bundled with the installer. They download only from hf-mirror or Hugging Face (or your own mirror). Selecting one only saves your preference; it starts recognising after the download is verified.',
    'Model tidak dibundelkan dengan pemasang. Ia dimuat turun hanya dari hf-mirror atau Hugging Face (atau cermin sendiri). Memilih hanya menyimpan pilihan anda; ia mula mengecam selepas muat turun disahkan.',
  ],
  'asr.model.selectedPending': <String>[
    '已选 · 待下载',
    'Selected · not downloaded',
    'Dipilih · belum dimuat turun',
  ],
  'asr.reminder.title': <String>[
    '离线识别模型还没有下载',
    'Offline recognition model not downloaded yet',
    'Model pengecaman luar talian belum dimuat turun',
  ],
  'asr.reminder.body': <String>[
    '现在仍可听示范、录音回放和自评，但不会生成识别文字与参考分。到「语音模型」下载约 82 MB 的轻量模型后即可离线评分，模型只需下载一次。',
    'You can still listen, record, play back and self-rate, but there is no transcript or reference score yet. Download the ~82 MB lightweight model once in Speech models to enable offline scoring.',
    'Anda masih boleh mendengar, merakam, main semula dan menilai sendiri, tetapi belum ada transkripsi atau skor rujukan. Muat turun model ringan ~82 MB sekali dalam Model pertuturan untuk penilaian luar talian.',
  ],
  'asr.reminder.action': <String>[
    '去下载识别模型',
    'Get recognition model',
    'Dapatkan model pengecaman',
  ],
  'asr.models.pageTitle': <String>[
    '语音模型',
    'Speech models',
    'Model pertuturan',
  ],
  'asr.models.pageSubtitle': <String>[
    '只下载识别所需的模型；示范音已随包提供',
    'Download only the recognition model; demo audio is bundled',
    'Muat turun hanya model pengecaman; audio demo sudah dibundel',
  ],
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

  // v0.9.8 · 南洋手帖首页与首次使用指引
  'home.hero.kicker': <String>[
    '今日开口一句',
    'Today’s line',
    'Ayat hari ini',
  ],
  'home.hero.place': <String>[
    '吉隆坡 · 双子塔',
    'Petronas Towers · Kuala Lumpur',
    'Menara Petronas · Kuala Lumpur',
  ],
  'home.hero.stamp': <String>[
    '马来西亚 · 文旅中文',
    'Malaysia · Travel Mandarin',
    'Malaysia · Mandarin Pelancongan',
  ],
  'home.guide.eyebrow': <String>[
    '初到旅语 · 四步会客',
    'New to Lvyu · Four stops',
    'Baharu di Lvyu · Empat perhentian',
  ],
  'home.guide.stepLabel': <String>[
    '第 {n} / 4 步',
    'Stop {n} of 4',
    'Perhentian {n} daripada 4',
  ],
  'home.guide.step.1.kicker': <String>['先开口', 'Speak first', 'Mula bercakap'],
  'home.guide.step.1.title': <String>[
    '今天的第一句，已经替你选好。',
    'Your first line for today is ready.',
    'Ayat pertama untuk hari ini sudah sedia.',
  ],
  'home.guide.step.1.body': <String>[
    '首页「今日开口一句」每天为你挑一句。点开听示范、跟读，再把这句话带回你的岗位。',
    'The Today’s line card on Home picks one sentence for you. Open it to listen, repeat, and bring the line back to your workplace.',
    'Kad Ayat hari ini di Laman Utama memilih satu ayat. Buka untuk mendengar, mengulang dan menggunakannya di tempat kerja.',
  ],
  'home.guide.step.1.tip': <String>[
    '今日开口一句 · 听 → 跟 → 用',
    'Today’s line · Listen → Repeat → Use',
    'Ayat hari ini · Dengar → Ulang → Guna',
  ],
  'home.guide.step.2.kicker': <String>[
    '走路线',
    'Follow the route',
    'Ikut laluan'
  ],
  'home.guide.step.2.title': <String>[
    '四条路线，一步一步来。',
    'Four tracks, one step at a time.',
    'Empat laluan, langkah demi langkah.',
  ],
  'home.guide.step.2.body': <String>[
    '去「课程」：先常用表达，再导览讲解、情景对话、口语训练。每一区都从一句开始，不必一次学完。',
    'Open Courses: everyday expressions first, then guide talks, scenario dialogues and speaking drills. Every track starts with one line — no need to finish at once.',
    'Buka Kursus: ungkapan harian dahulu, kemudian penerangan pemandu, dialog senario dan latihan bertutur. Setiap laluan bermula dengan satu ayat.',
  ],
  'home.guide.step.2.tip': <String>[
    '课程 · 四区连成一条路',
    'Courses · Four tracks, one path',
    'Kursus · Empat laluan, satu perjalanan',
  ],
  'home.guide.step.3.kicker': <String>[
    '去闯关',
    'Take on challenges',
    'Cuba cabaran'
  ],
  'home.guide.step.3.title': <String>[
    '带着任务练，看得见成长。',
    'Practise with a purpose. See your growth.',
    'Berlatih dengan tugasan. Lihat kemajuan anda.',
  ],
  'home.guide.step.3.body': <String>[
    '「闯关」把练习变成每日任务和岗位、城市两条通关线；「进度」替你记下练过的题、开口时长与掌握的内容。',
    'Challenges turn practice into daily missions along job and city routes. Progress records questions practised, speaking time and what you have mastered.',
    'Cabaran menjadikan latihan sebagai misi harian mengikut laluan pekerjaan dan bandar. Kemajuan merekodkan soalan yang dilatih, masa bertutur dan penguasaan anda.',
  ],
  'home.guide.step.3.tip': <String>[
    '闯关带练 · 进度记成长',
    'Challenges practise · Progress tracks growth',
    'Cabaran melatih · Kemajuan merekod',
  ],
  'home.guide.step.4.kicker': <String>['叫阿游', 'Ask Ayou', 'Tanya Ayou'],
  'home.guide.step.4.title': <String>[
    '需要时，阿游就在左下角小字上方。',
    'Whenever you need help, Ayou sits at the lower left, above the sidebar note.',
    'Apabila perlukan bantuan, Ayou berada di kiri bawah, di atas nota sisi.',
  ],
  'home.guide.step.4.body': <String>[
    '点阿游问用法、要提示，也可以按住拖到别处；右上头像进入「我的」，可改岗位、头像与每日目标，也能检查更新。',
    'Tap Ayou to ask how to say something or get a hint, or drag it elsewhere. The avatar on the top right opens Me for role, avatar and daily-goal changes or checking updates.',
    'Ketik Ayou untuk bertanya cara penggunaan atau mendapat petunjuk, atau seret ke tempat lain. Avatar di kanan atas membuka Saya untuk menukar peranan, avatar dan sasaran harian atau menyemak kemas kini.',
  ],
  'home.guide.step.4.tip': <String>[
    '阿游助手 · 我的与更新',
    'Ayou assistant · Me & updates',
    'Pembantu Ayou · Saya & kemas kini',
  ],
  'home.guide.next': <String>['下一步', 'Next', 'Seterusnya'],
  'home.guide.prev': <String>['上一步', 'Back', 'Kembali'],
  'home.guide.skip': <String>['跳过指引', 'Skip guide', 'Langkau panduan'],
  'home.guide.finish': <String>[
    '开始今天的练习',
    'Start today’s practice',
    'Mulakan latihan hari ini',
  ],
  'home.guide.reopen': <String>[
    '初用指引',
    'Getting-started guide',
    'Panduan permulaan'
  ],
  'home.guide.reopenHint': <String>[
    '四步图文，认识首页',
    'Four illustrated steps through Home',
    'Empat langkah bergambar di Utama',
  ],

  // v0.9.9 · 高亮 + 箭头 + 卡片的新手界面导览（每个一级模块都有站点）
  'guide.tour.kicker': <String>[
    '旅语新手导览',
    'Lvyu first-step tour',
    'Lawatan langkah pertama Lvyu',
  ],
  'guide.tour.stepLabel': <String>[
    '第 {current} / {total} 站',
    'Stop {current} of {total}',
    'Perhentian {current} daripada {total}',
  ],
  'guide.tour.hint': <String>[
    '看高亮和箭头；点「下一步」会带你切到对应页面。',
    'Follow the glow and arrow — Next takes you to the matching area.',
    'Ikut sorotan dan anak panah — Seterusnya membawa anda ke kawasan berkenaan.',
  ],
  'guide.tour.step.1.title': <String>[
    '先开口：今日一句',
    'Start speaking: Today’s line',
    'Mula bercakap: Ayat hari ini',
  ],
  'guide.tour.step.1.body': <String>[
    '首页的「今日开口一句」每天为你选一句。点开听示范、跟读，再把它带回自己的岗位。',
    'Home’s Today’s line picks one sentence for you each day. Open it to listen, repeat and bring it back to your role.',
    'Ayat hari ini di Utama memilih satu ayat setiap hari. Buka untuk mendengar, mengulang dan membawanya ke peranan anda.',
  ],
  'guide.tour.step.2.title': <String>[
    '从首页看三条主线',
    'Three tracks from Home',
    'Tiga laluan dari Utama',
  ],
  'guide.tour.step.2.body': <String>[
    '这三张主线卡分别通向课程、闯关与进度；「我的」在左侧导航和右上头像里。跟着箭头，下一站先看课程。',
    'These three cards lead to Courses, Challenges and Progress. Me lives in the side navigation and the top-right avatar. Next we open Courses.',
    'Tiga kad ini membawa ke Kursus, Cabaran dan Kemajuan. Saya ada dalam navigasi sisi dan avatar kanan atas. Seterusnya kita buka Kursus.',
  ],
  'guide.tour.step.3.title': <String>[
    '课程：四条路线，从一句到开口',
    'Courses: four tracks, one step at a time',
    'Kursus: empat laluan, langkah demi langkah',
  ],
  'guide.tour.step.3.body': <String>[
    '常用表达、导览讲解、情景对话、口语训练依次排开。点任意一行进入完整目录，按自己的节奏学。',
    'Everyday expressions, guide talks, scenario dialogues and speaking drills sit in order. Open any row for its full library and learn at your pace.',
    'Ungkapan harian, penerangan pemandu, dialog senario dan latihan bertutur tersusun. Buka mana-mana baris untuk katalog penuh dan belajar mengikut rentak anda.',
  ],
  'guide.tour.step.4.title': <String>[
    '课程：按岗位推荐情景课',
    'Courses: scenarios matched to your role',
    'Kursus: senario mengikut peranan anda',
  ],
  'guide.tour.step.4.body': <String>[
    '推荐会按你的档案岗位和常练话题排序。点一张卡，直接进入真实服务场景的对话。',
    'Recommendations follow your profile role and familiar topics. Tap a card to enter a real service dialogue.',
    'Cadangan mengikut peranan profil dan topik biasa anda. Ketik kad untuk terus membuka dialog perkhidmatan sebenar.',
  ],
  'guide.tour.step.5.title': <String>[
    '闯关：先接今日任务',
    'Challenges: start with today’s tasks',
    'Cabaran: mula dengan tugasan hari ini',
  ],
  'guide.tour.step.5.body': <String>[
    '「闯关」把练习变成每天的小任务和岗位、地点两条通关线；继续闯关会接着上次的进度。',
    'Challenges turns practice into daily missions along job and place tracks; Continue picks up where you stopped.',
    'Cabaran menjadikan latihan sebagai misi harian mengikut laluan pekerjaan dan tempat; Teruskan menyambung daripada titik terakhir.',
  ],
  'guide.tour.step.6.title': <String>[
    '闯关：两条线路，多种练法',
    'Challenges: two routes, many ways to practise',
    'Cabaran: dua laluan, banyak cara berlatih',
  ],
  'guide.tour.step.6.body': <String>[
    '在地理闯关地图看真实方位并选下一站；还有角色扮演、文化桥、错题回炉和零基础启蒙，换一种方式继续练。',
    'See real places on the geographic journey map and choose your next stop. Role play, Culture Bridge, review queue and beginner lessons offer more ways to practise.',
    'Lihat tempat sebenar pada peta cabaran geografi dan pilih perhentian seterusnya. Main peranan, Jambatan Budaya, ulang kaji dan asas pemula menawarkan cara lain untuk berlatih.',
  ],
  'guide.tour.step.7.title': <String>[
    '进度：只看成长记录',
    'Progress: see how far you have come',
    'Kemajuan: lihat perkembangan anda',
  ],
  'guide.tour.step.7.body': <String>[
    '累计时长、完成场景、掌握词汇，以及四大板块与近七日节奏。这里记录成果，不开始新练习。',
    'Study time, scenes completed, words mastered, track completion and your seven-day rhythm live here. Start new practice elsewhere.',
    'Masa belajar, senario siap, perkataan dikuasai, penyelesaian laluan dan rentak tujuh hari ada di sini. Mulakan latihan baharu di tempat lain.',
  ],
  'guide.tour.step.8.title': <String>[
    '我的：头像与学习档案',
    'Me: avatar and learning profile',
    'Saya: avatar dan profil pembelajaran',
  ],
  'guide.tour.step.8.body': <String>[
    '点头像可换内置预设，也能从本机选照片，自动裁成圆形并存成自定义头像。身份卡还能改称呼、岗位、等级与签名。',
    'Tap the avatar for built-in presets or choose a local photo — it is cropped and saved as your custom avatar. The identity card also edits name, role, level and note.',
    'Ketik avatar untuk pratetap terbina atau pilih foto setempat — ia dipangkas dan disimpan sebagai avatar tersuai. Kad identiti juga menyunting nama, peranan, tahap dan nota.',
  ],
  'guide.tour.step.9.title': <String>[
    '设置：语言、外观与字号',
    'Settings: language, look and text size',
    'Tetapan: bahasa, rupa dan saiz teks',
  ],
  'guide.tour.step.9.body': <String>[
    '右上角齿轮可切换中文、English、Bahasa Melayu，调整明暗外观、配色主题、字号与语音。',
    'The top-right gear switches 中文, English and Bahasa Melayu, and adjusts light or dark appearance, colour theme, text size and audio.',
    'Gear di kanan atas menukar 中文, English dan Bahasa Melayu, serta menyesuaikan rupa cerah atau gelap, tema warna, saiz teks dan audio.',
  ],
  'guide.tour.step.10.title': <String>[
    '关于：更新说明与图文指引',
    'About: release notes and illustrated guide',
    'Tentang: nota keluaran dan panduan bergambar',
  ],
  'guide.tour.step.10.body': <String>[
    '「我的 → 关于」有本版更新说明、四步会客图文回顾，以及随时重看这次高亮导览的入口。',
    'Me → About holds this release’s notes, the four-stop illustrated recap and a way to replay this spotlight tour.',
    'Saya → Tentang mengandungi nota keluaran ini, ringkasan bergambar empat perhentian dan cara memainkan semula lawatan sorotan ini.',
  ],
  'guide.tour.step.11.title': <String>[
    '阿游：现在就在左下角',
    'Ayou: now at the lower left',
    'Ayou: kini di kiri bawah',
  ],
  'guide.tour.step.11.body': <String>[
    '阿游默认停在左下角小字上方，不遮挡标语和主内容。点它提问或要提示；按住拖动可换位置，C 键可打开对话。',
    'Ayou rests at the lower left, above the sidebar note, leaving the tagline and main content clear. Tap for help, drag to move, or press C for chat.',
    'Ayou duduk di kiri bawah, di atas nota sisi, tanpa menghalang tagline atau kandungan utama. Ketik untuk bantuan, seret untuk gerak, atau tekan C untuk sembang.',
  ],
  'guide.tour.next': <String>['下一步', 'Next', 'Seterusnya'],
  'guide.tour.prev': <String>['上一步', 'Back', 'Kembali'],
  'guide.tour.skip': <String>['跳过导览', 'Skip tour', 'Langkau lawatan'],
  'guide.tour.done': <String>['开始体验', 'Start exploring', 'Mula meneroka'],
  'guide.tour.close': <String>['关闭导览', 'Close tour', 'Tutup lawatan'],
  'guide.tour.details': <String>['本步说明', 'Step details', 'Butiran langkah'],
  'guide.tour.detailsClose': <String>['知道了', 'Got it', 'Faham'],
  'guide.tour.expand': <String>[
    '查看完整说明',
    'View full details',
    'Lihat butiran penuh',
  ],
  'guide.tour.reopen': <String>[
    '界面导览',
    'Interface tour',
    'Lawatan antara muka'
  ],
  'guide.tour.reopenHint': <String>[
    '高亮 11 站，跟着箭头看全界面',
    '11 highlighted stops across the app',
    '11 perhentian disorot di seluruh aplikasi',
  ],

  // 当前版本更新说明放在「关于」；升级后首开弹出本版亮点
  'about.whatsNew.title': <String>[
    '更新说明',
    'What’s new',
    'Apa yang baharu',
  ],
  "about.whatsNew.subtitle": <String>[
    "v0.11.0 · 全新「伸缩标签」导航：选中项抽成主题色胶囊，并随文字宽度伸缩",
    "v0.11.0 · New stretch-tab navigation: the active item expands into a theme-coloured capsule that grows with its label",
    "v0.11.0 · Navigasi “tab kenyal” baharu: item aktif berkembang menjadi kapsul berwarna tema yang menyesuaikan panjang label",
  ],
  'about.whatsNew.open': <String>[
    '查看本版完整更新说明',
    'Read the full release notes',
    'Baca nota keluaran penuh',
  ],
  'about.slogan': <String>[
    '开口，就是风景。',
    'Say it. Open doors.',
    'Cakap, pintu terbuka.',
  ],
  'about.origin': <String>[
    '从吉隆坡的双子塔到槟城的娘惹糕，从马六甲的红屋到沙巴的神山——旅语把马来西亚的街巷、美食与待客之道，变成你每天敢开口的一句中文。',
    'From Kuala Lumpur’s twin towers to Nyonya kuih in Penang, from Melaka’s red square to Mount Kinabalu — Lvyu turns Malaysian streets, food and hospitality into a Chinese line you dare to say each day.',
    'Dari menara kembar Kuala Lumpur ke kuih Nyonya Pulau Pinang, dari bangunan merah Melaka ke Gunung Kinabalu — Lvyu menjadikan jalan, makanan dan layanan Malaysia sebagai ayat Cina yang berani anda ucapkan setiap hari.',
  ],
  "upgrade.title": <String>[
    "欢迎升级到旅语 Lvyu v0.11.0",
    "Welcome to Lvyu v0.11.0",
    "Selamat datang ke Lvyu v0.11.0",
  ],
  "upgrade.lead": <String>[
    "这一版只重做五个一级入口的导航层。手机底部变成带圆角、纸影与主题色的悬浮托盘：未选中只露图标，选中项从图标宽度抽成一枚实色胶囊，连同图标与文字一起居中排开；切换时同一枚胶囊滑向新栏目，宽度按当前语言标签的真实字宽伸缩。桌面侧栏沿用同一种暖纸托盘，选中页签横向抽出、其余收回为图标。颜色完全跟随当前主题，不写死黑白；浅色与夜色、经典与南洋汽水都各有配对。页面、内容、学习进度和存档格式没有改动。",
    "This release redesigns only the navigation layer for the five primary destinations. On phones, the bottom bar becomes a floating rounded paper tray with a subtle shadow and theme-aware colours: inactive items show only their icon, while the active item expands from an icon into a solid capsule that centres icon and label together. On a switch, the same capsule travels to the new destination and stretches to the real width of the current language’s label. The desktop sidebar uses the same warm-paper tray: the active page tab pulls out sideways while the others tuck back into icons. Colours come entirely from the active theme — nothing is hard-coded black or white — and light, night, classic and Nanyang Fizz palettes each have tested foreground pairs. Pages, content, learning progress and saved-data formats are untouched.",
    "Keluaran ini mencipta semula lapisan navigasi lima destinasi utama sahaja. Di telefon, bar bawah menjadi dulang kertas terapung bersudut bulat dengan bayang halus dan warna mengikut tema: item tidak aktif hanya menunjukkan ikon, manakala item aktif berkembang daripada ikon menjadi kapsul pepejal yang memusatkan ikon dan label bersama. Apabila bertukar, kapsul yang sama bergerak ke destinasi baharu dan melentur mengikut lebar sebenar label bahasa semasa. Bar sisi desktop menggunakan dulang kertas hangat yang sama: tab halaman aktif menarik keluar ke sisi sementara yang lain masuk semula menjadi ikon. Warna datang sepenuhnya daripada tema aktif — tiada hitam atau putih yang ditetapkan — dan pasangan warna cerah, malam, klasik serta Nanyang Fizz masing-masing telah diuji. Halaman, kandungan, kemajuan pembelajaran dan format data tersimpan tidak berubah.",
  ],
  'upgrade.cta': <String>['开始体验', 'Start exploring', 'Mula terokai'],
  "upgrade.viewNotes": <String>[
    "查看 v0.11.0 完整更新说明",
    "Read the full v0.11.0 release notes",
    "Baca nota penuh v0.11.0",
  ],
  "upgrade.card.geo.title": <String>[
    "手机：选中标签抽成主题色胶囊，名称在伸展时一起出现",
    "Phone: the active tab stretches into a theme-coloured capsule and brings its label with it",
    "Telefon: tab aktif melentur menjadi kapsul berwarna tema dan membawa labelnya bersama",
  ],
  "upgrade.card.geo.body": <String>[
    "底部导航现在是画布上的悬浮暖纸托盘，而不是贴底的全宽灰条。首页、课程、闯关、进度、我的固定原位；未选中只露圆润图标，选中项变成实色药丸并在其中显示图标与文字。点另一项时，同一枚高亮胶囊滑向新位置，旧的缩回图标；胶囊宽度用当前字体、字号、语言缩放后的真实标签宽度计算，中文「首页」约 92px，英文 Progress / Challenges 和马来文长词会自然更宽，不靠挤压文字。",
    "The bottom navigation is now a floating warm-paper tray on the canvas, not an edge-to-edge grey strip. Home, Courses, Challenges, Progress and Me keep fixed positions; inactive items show only their rounded icon, while the active item becomes a solid pill containing its icon and label. On a tap, the same highlight capsule travels to its new home and the old item tucks back into its icon. Capsule width is computed from the real label width under the current font, text size and locale: Chinese 首页 is about 92px, while English Progress / Challenges and longer Malay labels grow naturally instead of squeezing the text.",
    "Navigasi bawah kini dulang kertas hangat terapung di atas kanvas, bukan jalur kelabu penuh di tepi bawah. Utama, Kursus, Cabaran, Kemajuan dan Saya kekal di kedudukan tetap; item tidak aktif hanya menunjukkan ikon bulat, manakala item aktif menjadi pil pepejal dengan ikon dan labelnya. Apabila diketuk, kapsul sorotan yang sama bergerak ke kedudukan baharu dan item lama masuk semula menjadi ikon. Lebar kapsul dikira daripada lebar label sebenar mengikut fon, saiz teks dan bahasa semasa: 首页 dalam Cina kira-kira 92px, manakala Progress / Challenges Inggeris dan label Melayu yang lebih panjang melentur secara semula jadi tanpa memicit teks.",
  ],
  "upgrade.card.anchor.title": <String>[
    "桌面横屏：侧栏立起同款暖纸托盘，选中页签向正文侧抽出",
    "Desktop landscape: the sidebar lifts into the same paper tray, with the active tab pulled toward the page",
    "Desktop landskap: bar sisi menjadi dulang kertas yang sama, tab aktif ditarik ke arah halaman",
  ],
  "upgrade.card.anchor.body": <String>[
    "桌面侧栏仍占约定的 232px（收起 76px），只是把底色还给纸面，在里面放一块 4px 内缩的圆角托盘。五个入口竖排、顺序固定，未选中是居中图标；当前栏目用实色主题胶囊横向抽开，图标和标签居中，宽度实测当前语言后从约 140px 随长标签自然伸展，极窄或大字号时上限为托盘内宽。切换时高亮沿纵轴滑到新行，旧行缩回图标；收起态仍是带主题色的小票。导航占用高度与原来几乎一致，阿游默认浮标继续留出 8px 呼吸，不遮挡最后一个入口或底部提醒。",
    "The desktop sidebar keeps its agreed 232px width (76px when collapsed); only its background becomes paper canvas, with a rounded tray inset by 4px. The five destinations stay in a fixed vertical order: inactive rows show a centred icon, while the current row stretches into a solid theme-coloured capsule with icon and label centred. Width is measured from the current language, starting around 140px and growing for longer labels, capped at the tray interior under extreme text sizes. On a switch the highlight glides down the axis and the old row tucks back to its icon; the collapsed state keeps compact theme-coloured tickets. Navigation takes nearly the same height as before, and Ayou still keeps an 8px clearance above its default position without covering the last row or the bottom note.",
    "Bar sisi desktop mengekalkan lebar 232px (76px apabila dituip) dan hanya menukar latarnya kepada kanvas kertas, dengan dulang bersudut bulat yang masuk 4px. Lima destinasi kekal dalam susunan menegak tetap: baris tidak aktif menunjukkan ikon di tengah, manakala baris semasa melentur menjadi kapsul warna tema pepejal dengan ikon dan label di tengah. Lebarnya diukur daripada bahasa semasa, bermula sekitar 140px dan melentur untuk label panjang, dihadkan kepada ruang dalam dulang pada saiz teks melampau. Apabila bertukar, sorotan meluncur menuruni paksi dan baris lama masuk semula menjadi ikon; keadaan dituip kekal sebagai tiket kecil berwarna tema. Navigasi menggunakan hampir ketinggian yang sama seperti dahulu, dan Ayou masih mengekalkan jarak 8px di atas kedudukan lalai tanpa menutup baris terakhir atau nota bawah.",
  ],
  "upgrade.card.panel.title": <String>[
    "颜色由主题决定：经典用主色，南洋汽水每个栏目用自己的汽水色",
    "Colours follow the theme: classics use the primary colour, while each Nanyang Fizz destination keeps its own soda colour",
    "Warna mengikut tema: klasik guna warna utama, manakala setiap destinasi Nanyang Fizz mengekalkan warna sodanya sendiri",
  ],
  "upgrade.card.panel.body": <String>[
    "没有把参考图的黑白或粉彩硬搬进来。手帖经典的选中胶囊用当前品牌主色填充、配主题的 onPrimary 前景，亮色是深绿松石配奶白字，夜色是亮薄荷配深墨字。南洋汽水主题的选中胶囊取该栏目的 pop 色、配同组 onPop 前景，未选中图标保留各自的汽水色，首页紫、课程珊瑚、闯关青绿、进度莓红随主题不同。所有配对沿用项目已实测的色板角色，不为新导航新增写死色值。",
    "The reference’s black, white or pastel values were not copied literally. In classic themes the active capsule uses the current brand primary with the theme’s paired onPrimary foreground: deep teal with cream text in light mode, bright mint with dark ink in night mode. In Nanyang Fizz themes the active capsule takes that destination’s own pop colour with its paired onPop foreground, while inactive icons keep their individual soda colours; the purple home, coral courses, teal challenges and berry progress vary by the selected preset. All pairs reuse the project’s already-validated palette roles, with no hard-coded new colour values for this navigation.",
    "Nilai hitam, putih atau pastel rujukan tidak disalin secara literal. Dalam tema klasik, kapsul aktif menggunakan warna utama jenama semasa bersama foreground onPrimary berpasangan: teal gelap dengan teks krim dalam mod cerah, pudina terang dengan dakwat gelap dalam mod malam. Dalam tema Nanyang Fizz, kapsul aktif mengambil warna pop destinasi itu bersama foreground onPop berpasangan, manakala ikon tidak aktif mengekalkan warna soda masing-masing; ungu utama, koral kursus, teal cabaran dan beri kemajuan berbeza mengikut praset semasa. Semua pasangan menggunakan peranan palet projek yang telah diuji, tanpa nilai warna baharu yang ditetapkan untuk navigasi ini.",
  ],
  "upgrade.card.status.title": <String>[
    "动效有节制：约 0.31 秒交接，减弱动态效果时直接落位",
    "Measured motion: a roughly 0.31-second handoff that snaps into place when reduced motion is enabled",
    "Gerakan terukur: pertukaran kira-kira 0.31 saat yang terus menetap apabila gerakan dikurangkan",
  ],
  "upgrade.card.status.body": <String>[
    "选中胶囊的位置、宽度与图标文字交接使用同一条缓动曲线，约 0.31 秒完成；快速连点时下一段从当前真实几何继续，不会闪回旧位置。系统开启「减弱动态效果」时全部时长为零、立刻落位。五个入口位置与顺序不变，未选中文字虽收起，读屏仍有完整栏目名称，桌面未选中项悬停有提示与轻底色，键盘焦点、主题切换、滚动位置、导览目标和二级页返回路径都保持原行为。Windows、Android 与 Web 统一从 0.11.0+57 构建。",
    "The capsule position, width and icon/label handoff share one easing curve and finish in about 0.31 seconds. If the learner taps again mid-flight, the next segment starts from the actual current geometry and never flashes back to the old position. When the system requests reduced motion every duration becomes zero and the capsule snaps into place. Destination order and locations remain fixed; hidden inactive labels are still complete names for screen readers; desktop inactive rows retain tooltips, hover tint and focus behaviour. Theme switching, scroll retention, tour anchors and secondary-page return paths behave as before. Windows, Android and Web all build from 0.11.0+57.",
    "Kedudukan, lebar dan pertukaran ikon/label kapsul berkongsi satu lengkung kesantunan dan selesai dalam kira-kira 0.31 saat. Jika pelajar mengetik lagi semasa gerakan, segmen seterusnya bermula daripada geometri semasa yang sebenar dan tidak berkelip kembali ke kedudukan lama. Apabila sistem meminta gerakan dikurangkan, semua tempoh menjadi sifar dan kapsul terus menetap. Susunan dan lokasi destinasi kekal tetap; label tidak aktif yang tersembunyi masih merupakan nama lengkap untuk pembaca skrin; baris tidak aktif desktop mengekalkan tooltip, tint hover dan tingkah laku fokus. Penukaran tema, pengekalan tatal, sauh lawatan dan laluan kembali halaman sekunder berkelakuan seperti dahulu. Windows, Android dan Web semuanya dibina daripada 0.11.0+57.",
  ],
  'update.bg.title': <String>[
    '更新下载',
    'Update download',
    'Muat turun kemas kini'
  ],
  'update.bg.downloading': <String>[
    '正在后台下载 v{version} · {pct}%',
    'Downloading v{version} in the background · {pct}%',
    'Memuat turun v{version} di latar belakang · {pct}%',
  ],
  'update.bg.downloadingUnknown': <String>[
    '正在后台下载 v{version} · 已接收 {received} MB',
    'Downloading v{version} in the background · {received} MB received',
    'Memuat turun v{version} di latar belakang · {received} MB diterima',
  ],
  'update.bg.paused': <String>[
    '更新下载已暂停 · {pct}%',
    'Update download paused · {pct}%',
    'Muat turun kemas kini dijeda · {pct}%',
  ],
  'update.bg.verifying': <String>[
    '正在校验安装包…',
    'Verifying the package…',
    'Mengesahkan pakej…',
  ],
  'update.bg.ready': <String>[
    'v{version} 已准备好，可以安装',
    'v{version} is ready to install',
    'v{version} sedia untuk dipasang',
  ],
  'update.bg.failed': <String>[
    '更新下载未完成 · 当前版本仍可正常使用。',
    'Download not finished · Your current version still works normally.',
    'Muat turun belum siap · Versi semasa masih berfungsi seperti biasa.',
  ],
  'update.bg.cancelled': <String>[
    '更新下载已取消，当前版本不受影响。',
    'Update download cancelled. Your current version is unaffected.',
    'Muat turun kemas kini dibatalkan. Versi semasa anda tidak terjejas.',
  ],
  'update.bg.restored': <String>[
    '应用重新打开后已暂停，点击「继续」从断点续传。',
    'Paused after reopening the app. Tap Resume to continue from where it stopped.',
    'Dijeda selepas aplikasi dibuka semula. Tekan Sambung untuk meneruskan.',
  ],
  'update.bg.needsRestart': <String>[
    '临时文件已不在，点击「继续」重新下载完整安装包。',
    'The temporary file is gone. Tap Resume to download the full package again.',
    'Fail sementara tiada. Tekan Sambung untuk memuat turun semula pakej penuh.',
  ],
  'update.bg.installedPrompt': <String>[
    '安装程序已打开，请按系统提示完成更新。',
    'The installer is open. Follow the system prompts to finish updating.',
    'Pemasang telah dibuka. Ikut gesaan sistem untuk selesai mengemas kini.',
  ],
  'update.bg.backgroundHint': <String>[
    '下载会在后台继续，关闭弹窗不会丢失进度；重新打开应用后可接着下载。',
    'The download continues in the background when you close this dialog, and can resume after reopening the app.',
    'Muat turun diteruskan di latar belakang apabila dialog ditutup, dan boleh disambung selepas aplikasi dibuka semula.',
  ],
  'update.bg.pause': <String>['暂停', 'Pause', 'Jeda'],
  'update.bg.resume': <String>['继续', 'Resume', 'Sambung'],
  'update.bg.retry': <String>['重试', 'Retry', 'Cuba lagi'],
  'update.bg.cancel': <String>['取消下载', 'Cancel download', 'Batal muat turun'],
  'update.bg.dismiss': <String>['知道了', 'Got it', 'Faham'],
  'update.bg.install': <String>['立即安装', 'Install', 'Pasang'],
  'update.bg.authorize': <String>['去授权', 'Grant permission', 'Beri kebenaran'],
  'update.bg.later': <String>['稍后', 'Later', 'Kemudian'],
  'update.bg.continueInBackground': <String>[
    '关闭，后台继续下载',
    'Close · keep downloading',
    'Tutup · terus muat turun',
  ],
  'update.bg.open': <String>['查看更新', 'View update', 'Lihat kemas kini'],
  'update.bg.hide': <String>['关闭浮窗', 'Hide panel', 'Sembunyikan panel'],
  'update.bg.expandHint': <String>[
    '点按展开更新浮窗',
    'Tap to expand the update panel',
    'Ketik untuk mengembangkan panel kemas kini',
  ],
  'update.bg.restoreHint': <String>[
    '点按重新显示更新浮窗，下载仍在后台继续',
    'Tap to show the update panel again; the download keeps running in the background',
    'Ketik untuk memaparkan semula panel kemas kini; muat turun diteruskan di latar belakang',
  ],
  'update.bg.progressRules': <String>[
    '支持断点续传；无法续传时会重新下载完整安装包，当前版本不受影响。',
    'Resumable downloads are supported. If resuming is not possible, the full package is downloaded again; your current version is unaffected.',
    'Muat turun boleh disambung. Jika penyambungan tidak mungkin, pakej penuh dimuat turun semula; versi semasa anda tidak terjejas.',
  ],

  // 生词学习与「从头开始学词」v0.9.14
  'vocab.study.start': <String>[
    '开始学词',
    'Start learning words',
    'Mula belajar perkataan',
  ],
  'vocab.study.kicker': <String>[
    '生词学习',
    'Word study',
    'Belajar perkataan',
  ],
  'vocab.study.lead': <String>[
    '从收藏和待学词开始，一张一张学。',
    'Learn your saved and learning words, one card at a time.',
    'Belajar perkataan simpanan dan sedang dipelajari, satu kad demi satu.',
  ],
  'vocab.study.summary': <String>[
    '{learning} 个待学 · {due} 个今天到期',
    '{learning} to learn · {due} due today',
    '{learning} untuk dipelajari · {due} perlu diulang hari ini',
  ],
  'vocab.study.masteredSummary': <String>[
    '已掌握 {n} 个，可随时从头复习',
    '{n} mastered — review anytime',
    '{n} dikuasai — ulang bila-bila masa',
  ],
  'vocab.study.homeEmpty': <String>[
    '还没有生词，先收录想学的词',
    'No words saved yet — add the ones you want to learn',
    'Belum ada perkataan — simpan yang ingin dipelajari',
  ],
  'vocab.study.emptyTitle': <String>[
    '还没有可学的生词',
    'No words to learn yet',
    'Belum ada perkataan untuk dipelajari',
  ],
  'vocab.study.emptyMessage': <String>[
    '先收录想学的词，再开始一轮学习。',
    'Save a few words first, then start a round.',
    'Simpan beberapa perkataan dahulu, kemudian mulakan pusingan.',
  ],
  'vocab.study.collect': <String>[
    '先去收词',
    'Save words first',
    'Simpan perkataan dahulu',
  ],
  'vocab.study.noDueTitle': <String>[
    '今天没有到期的生词',
    'Nothing due today',
    'Tiada perkataan perlu diulang hari ini',
  ],
  'vocab.study.noDueMessage': <String>[
    '可以回到生词本，也可以从头学一轮待学词。',
    'Go back to your wordbook, or start a round with words still to learn.',
    'Kembali ke senarai perkataan, atau mulakan pusingan dengan perkataan yang belum dikuasai.',
  ],
  'vocab.study.browse': <String>[
    '查看生词本',
    'Open wordbook',
    'Buka senarai perkataan',
  ],
  'vocab.study.dueBadge': <String>[
    '今日待学',
    'Due today',
    'Perlu diulang hari ini',
  ],
  'vocab.study.learningBadge': <String>[
    '学习中',
    'Learning',
    'Sedang belajar',
  ],
  'vocab.study.masteredBadge': <String>[
    '已掌握',
    'Mastered',
    'Dikuasai',
  ],
  'vocab.study.uncollected': <String>[
    '未收藏',
    'Not saved',
    'Belum disimpan',
  ],
  'vocab.study.save': <String>['收藏', 'Save', 'Simpan'],
  'vocab.study.remove': <String>['移出生词本', 'Remove', 'Buang'],
  'vocab.study.addAndNext': <String>[
    '还不熟，加入生词本',
    'Not yet — save and continue',
    'Belum hafal — simpan dan teruskan',
  ],
  'vocab.study.again': <String>[
    '还不熟，再练',
    'Not yet — practise again',
    'Belum hafal — ulang lagi',
  ],
  'vocab.study.knownHint': <String>[
    '点「认识了」只翻到下一张，不会自动加入生词本。',
    '“Got it” only moves to the next card; it does not save the word.',
    '“Faham” hanya beralih ke kad seterusnya; ia tidak menyimpan perkataan.',
  ],
  'vocab.study.savedHint': <String>[
    '已收藏：「认识了」会更新掌握度，熟了自动退出待学队列。',
    'Saved: “Got it” updates mastery and leaves the learning queue once mastered.',
    'Disimpan: “Faham” mengemas kini penguasaan dan keluar daripada barisan pembelajaran apabila dikuasai.',
  ],
  'vocab.study.selfCheck': <String>[
    '先回想，再点卡片翻面看释义和例句。',
    'Recall first, then tap the card to check the meaning and example.',
    'Imbas kembali dahulu, kemudian ketik kad untuk menyemak maksud dan contoh.',
  ],
  'vocab.study.noExample': <String>[
    '这个词暂时没有例句，先听发音、记住意思。',
    'No example sentence yet — listen and remember the meaning first.',
    'Belum ada ayat contoh — dengar dan ingat maksudnya dahulu.',
  ],
  'vocab.study.finishedTitle': <String>[
    '这一轮学完了',
    'Round complete',
    'Pusingan selesai',
  ],
  'vocab.study.finishedBody': <String>[
    '本轮 {total} 个词：认识 {known} 个，需要继续练 {again} 个。',
    '{total} words this round: {known} remembered, {again} to practise again.',
    '{total} perkataan dalam pusingan ini: {known} diingati, {again} perlu dilatih lagi.',
  ],
  'vocab.study.restart': <String>[
    '再学一轮',
    'Start another round',
    'Mulakan pusingan lagi',
  ],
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
