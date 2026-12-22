import '../../core/app_language.dart';
import 'foundation_catalog.dart';

/// 启蒙营的界面提示与教学引导三语层。
///
/// 学习内容本身保持中文：要练的汉字、拼音、词块、选项文字、示范句与录音目标
/// 永远来自 [FoundationLesson]/[FoundationStep] 的原始中文数据。这里只翻译
/// 「界面怎么操作、这一步教什么、为什么这样读、答错如何解释」等提示语。
class _Bi {
  const _Bi(this.en, this.ms);

  final String en;
  final String ms;

  String pick(AppLanguage language, String zh) {
    switch (language) {
      case AppLanguage.zh:
        return zh;
      case AppLanguage.en:
        return en;
      case AppLanguage.ms:
        return ms;
    }
  }
}

class _LessonCopy {
  const _LessonCopy({
    required this.title,
    required this.subtitle,
    required this.goal,
  });

  final _Bi title;
  final _Bi subtitle;
  final _Bi goal;
}

class _StepCopy {
  const _StepCopy({
    this.title,
    this.body,
    this.prompt,
    this.explanation,
    this.tip,
    this.exampleHints = const <_Bi>[],
    this.feedback = const <_Bi>[],
  });

  final _Bi? title;
  final _Bi? body;
  final _Bi? prompt;
  final _Bi? explanation;
  final _Bi? tip;
  final List<_Bi> exampleHints;
  final List<_Bi> feedback;
}

const Map<String, _LessonCopy> _lessonCopies = <String, _LessonCopy>{
  'foundation.pinyin': _LessonCopy(
    title: _Bi(
      'Lesson 1 · Build your first sound',
      'Pelajaran 1 · Bina bunyi pertama',
    ),
    subtitle: _Bi(
      'Foundations · Initials, finals and blending',
      'Asas · Permulaan, akhiran dan cantuman',
    ),
    goal: _Bi(
      'Recognise six initials and six simple finals, and blend b + a into ba.',
      'Kenali enam permulaan dan enam akhiran mudah, serta cantumkan b + a menjadi ba.',
    ),
  ),
  'foundation.tones': _LessonCopy(
    title: _Bi('Lesson 2 · The four tones', 'Pelajaran 2 · Empat nada'),
    subtitle: _Bi(
      'Foundations · One wrong tone changes the meaning',
      'Asas · Nada salah mengubah makna',
    ),
    goal: _Bi(
      'Tell the first to fourth tones apart, imitate them, and see how the same “ma” can mean different things.',
      'Bezakan dan tiru nada pertama hingga keempat, serta fahami bagaimana “ma” yang sama boleh membawa makna berbeza.',
    ),
  ),
  'foundation.greetings': _LessonCopy(
    title:
        _Bi('Lesson 3 · Your first greeting', 'Pelajaran 3 · Sapaan pertama'),
    subtitle: _Bi(
      'Foundations · Hello, thank you, goodbye',
      'Asas · Helo, terima kasih, selamat tinggal',
    ),
    goal: _Bi(
      'Understand and say four high-frequency polite phrases, and feel ready to greet a guest.',
      'Fahami dan ucapkan empat ungkapan sopan yang kerap digunakan, dan berani menyapa tetamu.',
    ),
  ),
  'foundation.numbers': _LessonCopy(
    title: _Bi(
      'Lesson 4 · Numbers and prices',
      'Pelajaran 4 · Nombor dan harga',
    ),
    subtitle: _Bi(
      'Foundations · One to ten, how much?',
      'Asas · Satu hingga sepuluh, berapa harganya?',
    ),
    goal: _Bi(
      'Understand 1–10 and use 多少钱？ to ask the price.',
      'Fahami 1–10 dan gunakan 多少钱？ untuk bertanya harga.',
    ),
  ),
  'foundation.self': _LessonCopy(
    title: _Bi('Lesson 5 · Who am I?', 'Pelajaran 5 · Siapa saya?'),
    subtitle: _Bi(
      'Foundations · My name is…, I am…',
      'Asas · Nama saya…, saya ialah…',
    ),
    goal: _Bi(
      'Use two sentence patterns to introduce your name and role.',
      'Gunakan dua corak ayat untuk memperkenalkan nama dan peranan anda.',
    ),
  ),
  'foundation.polite': _LessonCopy(
    title: _Bi(
      'Lesson 6 · Your first words on the service floor',
      'Pelajaran 6 · Ayat pertama di medan perkhidmatan',
    ),
    subtitle: _Bi(
      'Foundations · 请, 请问, 对不起',
      'Asas · 请, 请问, 对不起',
    ),
    goal: _Bi(
      'Use 请 and 请问 to make requests politer, and learn to respond to an apology.',
      'Gunakan 请 dan 请问 untuk menjadikan permintaan lebih sopan, dan belajar membalas permohonan maaf.',
    ),
  ),
};

const Map<String, _StepCopy> _stepCopies = <String, _StepCopy>{
  // 第一课：拼音与声母
  'foundation.pinyin.teach': _StepCopy(
    title: _Bi(
      'Read aloud before you know the characters',
      'Baca dengan kuat walaupun belum kenal aksara',
    ),
    body: _Bi(
      'Pinyin uses Latin letters to record sounds. A syllable usually combines an initial, a final and a tone: b + ā = bā (eight). Repeat aloud first; there is no rush to memorise characters.',
      'Pinyin menggunakan huruf Latin untuk merekod bunyi. Satu suku kata biasanya terdiri daripada awal, akhir dan nada: b + ā = bā (lapan). Ulang sebut dahulu; tidak perlu tergesa-gesa menghafal aksara.',
    ),
    exampleHints: <_Bi>[
      _Bi(
        'Like “bo”: press both lips together, then release without a puff of air.',
        'Seperti “bo”: rapatkan kedua bibir, kemudian lepaskan tanpa hembusan udara.',
      ),
      _Bi(
        'Like “po”: release both lips with a puff of air.',
        'Seperti “po”: lepaskan bibir dengan hembusan udara.',
      ),
      _Bi(
        'Close both lips and let the sound pass through your nose.',
        'Rapatkan kedua bibir dan biarkan bunyi keluar melalui hidung.',
      ),
      _Bi(
        'Lightly touch your bottom lip with your upper teeth and let air flow.',
        'Sentuh ringan bibir bawah dengan gigi atas dan hembuskan udara.',
      ),
      _Bi(
        'Open your mouth wide, like saying “ah” at the doctor.',
        'Buka mulut luas, seperti menyebut “ah” di klinik.',
      ),
      _Bi(
        'Spread the corners of your mouth into a smile.',
        'Luruskan sudut bibir ke dua arah seperti tersenyum.',
      ),
    ],
  ),
  'foundation.pinyin.quiz.b': _StepCopy(
    title: _Bi(
      'Quick check: identify the initial',
      'Uji pantas: kenal pasti permulaan',
    ),
    prompt: _Bi(
      'Listen to “bō”. Which initial is it?',
      'Dengar sebutan “bō”. Permulaan manakah itu?',
    ),
    explanation: _Bi(
      'Hold your palm in front of your mouth: the airflow is weak for b and clearly noticeable for p.',
      'Letakkan tapak tangan di depan mulut: aliran udara lemah untuk b dan jelas terasa untuk p.',
    ),
    feedback: <_Bi>[
      _Bi(
        'Correct! b is unaspirated: close both lips and release gently.',
        'Betul! b tidak berhembus: rapatkan bibir dan lepaskan perlahan.',
      ),
      _Bi(
        'p is aspirated, like “po”. Listen again for the difference between bō and pō.',
        'p dihembus, seperti “po”. Dengar semula perbezaan bō dan pō.',
      ),
      _Bi(
        'm is nasal: the sound comes through your nose while your lips stay closed.',
        'm ialah bunyi hidung: bunyi keluar melalui hidung sementara bibir kekal rapat.',
      ),
    ],
  ),
  'foundation.pinyin.quiz.an': _StepCopy(
    title: _Bi('Blend the sounds', 'Cantumkan bunyi'),
    prompt: _Bi(
      'Blend the initial m and final a. Which syllable do you get?',
      'Cantumkan permulaan m dan akhiran a. Suku kata apakah hasilnya?',
    ),
    explanation: _Bi(
      'Join the initial and final without a pause: m—a—ma.',
      'Sambungkan permulaan dan akhiran tanpa jeda: m—a—ma.',
    ),
    feedback: <_Bi>[
      _Bi(
        'Yes: m + a = ma, like “妈” (mum).',
        'Ya: m + a = ma, seperti sebutan “妈” (ibu).',
      ),
      _Bi('ba begins with b, not m.', 'ba bermula dengan b, bukan m.'),
      _Bi(
        'na begins with n: press the tip of your tongue against your upper gum.',
        'na bermula dengan n: tekan hujung lidah pada gusi atas.',
      ),
    ],
  ),

  // 第二课：四声
  'foundation.tones.teach': _StepCopy(
    title: _Bi('One “ma”, four tones', 'Satu “ma”, empat nada'),
    body: _Bi(
      'Mandarin has four basic tones. The tone mark sits above the main vowel of the final. Trace them with your hand: first is flat, second rises, third dips then rises, fourth drops sharply.',
      'Bahasa Cina Mandarin mempunyai empat nada asas. Tanda nada diletakkan di atas vokal utama akhiran. Surih dengan tangan: pertama rata, kedua menaik, ketiga turun lalu naik, keempat menurun tajam.',
    ),
    exampleHints: <_Bi>[
      _Bi(
        'First tone: high and level, like walking straight ahead.',
        'Nada pertama: tinggi dan rata, seperti berjalan lurus ke depan.',
      ),
      _Bi(
        'Second tone: rises from the middle, like asking “Huh?”',
        'Nada kedua: naik dari tengah, seperti bertanya “Hah?”',
      ),
      _Bi(
        'Third tone: dips then rises, like a gentle nod.',
        'Nada ketiga: turun lalu naik, seperti mengangguk perlahan.',
      ),
      _Bi(
        'Fourth tone: drops quickly from high, like a firm “No!”',
        'Nada keempat: turun pantas dari atas, seperti berkata “Tidak!” dengan tegas.',
      ),
    ],
  ),
  'foundation.tones.quiz.third': _StepCopy(
    title: _Bi('Read the tone mark', 'Baca tanda nada'),
    prompt: _Bi(
      'Which tone is “mǎ” (马, horse)?',
      'Nada keberapakah “mǎ” (马, kuda)?',
    ),
    explanation: _Bi(
      'The shape of the tone mark shows the pitch movement: ˉ level, ˊ rising, ˇ dipping, ˋ falling.',
      'Bentuk tanda nada menunjukkan pergerakan nada: ˉ rata, ˊ menaik, ˇ turun-naik, ˋ menurun.',
    ),
    feedback: <_Bi>[
      _Bi(
        'Correct! The mark on ǎ dips then rises: third tone.',
        'Betul! Tanda pada ǎ turun lalu naik: nada ketiga.',
      ),
      _Bi(
        'The first-tone mark is a level line: mā.',
        'Tanda nada pertama ialah garis rata: mā.',
      ),
      _Bi(
        'The fourth-tone mark falls from top left to bottom right: mà.',
        'Tanda nada keempat turun dari kiri atas ke kanan bawah: mà.',
      ),
    ],
  ),
  'foundation.tones.quiz.listen': _StepCopy(
    title: _Bi('Listen: which one is it?', 'Dengar: yang manakah?'),
    prompt: _Bi(
      'Listen to “mā” and choose the correct pinyin.',
      'Dengar sebutan “mā” dan pilih pinyin yang betul.',
    ),
    explanation: _Bi(
      'Listen to the rising or falling shape first, then match the tone mark; use hand gestures at the start.',
      'Dengar arah naik atau turun dahulu, kemudian padankan tanda nada; gunakan gerakan tangan pada mulanya.',
    ),
    feedback: <_Bi>[
      _Bi(
        'Correct: the first tone is high and level.',
        'Betul: nada pertama tinggi dan rata.',
      ),
      _Bi(
        'má rises, like an uncertain “Hemp?”',
        'má menaik, seperti bertanya “Rami?” dengan tidak pasti.',
      ),
      _Bi(
        'mà drops sharply with a firm tone.',
        'mà menurun tajam dengan nada tegas.',
      ),
    ],
  ),
  'foundation.tones.speak': _StepCopy(
    title: _Bi('Say the four tones', 'Sebut empat nada'),
    prompt: _Bi(
      'Read all four tones slowly. Do not worry about speed yet—make each tone clear.',
      'Baca keempat-empat nada dengan perlahan. Jangan risau tentang kelajuan; pastikan setiap nada jelas.',
    ),
    tip: _Bi(
      'Keep the first tone level; exaggerate the dip-and-rise of the third; drop confidently on the fourth.',
      'Kekalkan nada pertama rata; lebihkan turun-naik nada ketiga; jatuhkan nada keempat dengan yakin.',
    ),
  ),

  // 第三课：问候
  'foundation.greetings.teach': _StepCopy(
    title: _Bi(
      'Four words you can use right away',
      'Empat perkataan yang boleh terus digunakan',
    ),
    body: _Bi(
      'Read the sounds with pinyin, then listen to the model. Use 您好 for guests to show respect; 你好 is for casual settings.',
      'Baca bunyi dengan pinyin, kemudian dengar contoh. Gunakan 您好 kepada tetamu untuk lebih hormat; 你好 sesuai untuk suasana biasa.',
    ),
    exampleHints: <_Bi>[
      _Bi('Everyday greeting: hello!', 'Sapaan harian: helo!'),
      _Bi(
        'You + 心 (heart) forms 您—a more courteous you.',
        '你 + 心 (hati) membentuk 您—bentuk anda yang lebih sopan.',
      ),
      _Bi(
        'The second 谢 is neutral tone: short and light.',
        '谢 kedua dalam nada neutral: pendek dan ringan.',
      ),
      _Bi(
        'Say it as a guest leaves: goodbye, please come again!',
        'Ucapkan apabila tetamu pulang: selamat tinggal, silakan datang lagi!',
      ),
    ],
  ),
  'foundation.greetings.quiz': _StepCopy(
    title: _Bi(
      'Which phrase should you use?',
      'Ungkapan manakah patut digunakan?',
    ),
    prompt: _Bi(
      'An older guest walks into your shop. What is the most polite greeting?',
      'Seorang tetamu lebih dewasa masuk ke kedai anda. Apakah sapaan paling sopan?',
    ),
    explanation: _Bi(
      'Welcome a guest with 您好 / 欢迎光临; send them off with 再见 / 欢迎下次光临.',
      'Sambut tetamu dengan 您好 / 欢迎光临; lepas pergi dengan 再见 / 欢迎下次光临.',
    ),
    feedback: <_Bi>[
      _Bi(
        'Correct! 您 shows respect and suits a first meeting.',
        'Betul! 您 menunjukkan rasa hormat dan sesuai untuk pertemuan pertama.',
      ),
      _Bi(
        '再见 is said when parting, not to welcome someone.',
        '再见 diucapkan ketika berpisah, bukan untuk mengalu-alukan.',
      ),
      _Bi(
        '谢谢 expresses thanks, not a greeting.',
        '谢谢 digunakan untuk berterima kasih, bukan menyapa.',
      ),
    ],
  ),
  'foundation.greetings.speak': _StepCopy(
    title: _Bi('Greet your first guest', 'Sapa tetamu pertama anda'),
    prompt: _Bi(
      'Say it with a smile. Mistakes are fine—clarity is what matters.',
      'Sebut dengan senyuman. Silap tidak mengapa—yang penting bunyi jelas.',
    ),
    tip: _Bi(
      '好 in 您好 is third tone: dip then rise; finish with a small smile.',
      '好 dalam 您好 ialah nada ketiga: turun lalu naik; akhiri dengan senyuman kecil.',
    ),
  ),

  // 第四课：数字与价钱
  'foundation.numbers.teach': _StepCopy(
    title: _Bi('One to ten', 'Satu hingga sepuluh'),
    body: _Bi(
      'Start with the most useful numbers. In Malaysia, 马币 is common for ringgit; spoken Chinese also says 块, but 马币 is clearer in formal settings.',
      'Mulakan dengan nombor yang paling berguna. Di Malaysia, 马币 biasa digunakan untuk ringgit; dalam percakapan Cina 块 juga digunakan, tetapi 马币 lebih jelas dalam suasana rasmi.',
    ),
    exampleHints: <_Bi>[
      _Bi('一 yī · 二 èr · 三 sān', '一 yī · 二 èr · 三 sān'),
      _Bi('四 sì · 五 wǔ · 六 liù', '四 sì · 五 wǔ · 六 liù'),
      _Bi('七 qī · 八 bā · 九 jiǔ · 十 shí', '七 qī · 八 bā · 九 jiǔ · 十 shí'),
      _Bi(
        'Use it when shopping, taking a taxi or buying tickets.',
        'Guna semasa membeli-belah, menaiki teksi atau membeli tiket.',
      ),
    ],
  ),
  'foundation.numbers.quiz': _StepCopy(
    title: _Bi('Listen for numbers', 'Dengar nombor'),
    prompt: _Bi(
      'A guest asks, “这个多少钱?” You answer “三十五马币”. Which pinyin means 三十五 (thirty-five)?',
      'Tetamu bertanya, “这个多少钱?” Anda menjawab “三十五马币”. Pinyin manakah bermaksud 三十五 (tiga puluh lima)?',
    ),
    explanation: _Bi(
      'Chinese numbers: 三十五 = three tens plus five. Listen for the tens first, then the units.',
      'Nombor Cina: 三十五 = tiga puluh tambah lima. Dengar puluh dahulu, kemudian unit.',
    ),
    feedback: <_Bi>[
      _Bi(
        'Correct! 三 sān + 十 shí + 五 wǔ = 三十五.',
        'Betul! 三 sān + 十 shí + 五 wǔ = 三十五.',
      ),
      _Bi(
        'shí sān wǔ is not 三十五—the order is wrong.',
        'shí sān wǔ bukan 三十五—susunannya salah.',
      ),
      _Bi(
        'For 三十五, say 三 first, then 十, then 五.',
        'Untuk 三十五, sebut 三 dahulu, kemudian 十, kemudian 五.',
      ),
    ],
  ),
  'foundation.numbers.order': _StepCopy(
    title: _Bi('Build a price question', 'Bina soalan harga'),
    prompt: _Bi(
      'Tap the chunks in order to ask: 这个多少钱？ (How much is this?)',
      'Ketik serpihan mengikut urutan untuk bertanya: 这个多少钱？ (Berapa harganya?)',
    ),
    explanation: _Bi(
      '一共 means “in total”; it is especially useful when paying at checkout.',
      '一共 bermaksud “jumlah keseluruhan”; amat berguna semasa membayar di kaunter.',
    ),
  ),
  'foundation.numbers.speak': _StepCopy(
    title: _Bi('Quote a price', 'Sebutkan harga'),
    prompt: _Bi(
      'Tell the guest the total clearly.',
      'Beritahu tetamu jumlah keseluruhan dengan jelas.',
    ),
    tip: _Bi(
      'Slow down on the numbers, and do not swallow the 十 in 三十五.',
      'Perlahankan sedikit nombor, dan jangan telan 十 dalam 三十五.',
    ),
  ),

  // 第五课：我是谁
  'foundation.self.teach': _StepCopy(
    title: _Bi(
      'Two handy sentence patterns',
      'Dua corak ayat serba boleh',
    ),
    body: _Bi(
      'Use 我叫 + name to give your name, and 我是 + role to give your job. Swap in your own words to make new sentences.',
      'Gunakan 我叫 + nama untuk menyebut nama, dan 我是 + peranan untuk menyebut pekerjaan. Tukar dengan maklumat anda untuk membina ayat baharu.',
    ),
    exampleHints: <_Bi>[
      _Bi('我叫 + your name.', '我叫 + nama anda.'),
      _Bi(
        '我是 + job: guide, front desk, server.',
        '我是 + pekerjaan: pemandu, kaunter hadapan, pelayan.',
      ),
      _Bi(
        'Use it when meeting new friends or colleagues.',
        'Gunakan apabila berjumpa rakan atau rakan sekerja baharu.',
      ),
    ],
  ),
  'foundation.self.order': _StepCopy(
    title: _Bi('Build a self-introduction', 'Bina pengenalan diri'),
    prompt: _Bi(
      'Tap the chunks in order to introduce your role.',
      'Ketik serpihan mengikut urutan untuk memperkenalkan peranan anda.',
    ),
    explanation: _Bi(
      'Greet first, give your name next, then state your role—the most practical three-part self-introduction.',
      'Sapa dahulu, sebut nama kemudian, dan nyatakan peranan akhir sekali—pengenalan diri tiga bahagian yang paling praktikal.',
    ),
  ),
  'foundation.self.choice': _StepCopy(
    title: _Bi('Swap the right word', 'Tukar perkataan yang betul'),
    prompt: _Bi(
      'You are a restaurant server. Which sentence should you say?',
      'Anda seorang pelayan restoran. Ayat manakah patut anda ucapkan?',
    ),
    explanation: _Bi(
      '叫 takes a name; 是 takes an identity or role. Do not mix them.',
      '叫 diikuti nama; 是 diikuti identiti atau peranan. Jangan campurkan.',
    ),
    feedback: <_Bi>[
      _Bi(
        'Correct! 我是 + 餐厅服务员 introduces your role.',
        'Betul! 我是 + 餐厅服务员 memperkenalkan peranan anda.',
      ),
      _Bi(
        '我叫 is followed by a name, not a job.',
        '我叫 diikuti nama, bukan pekerjaan.',
      ),
      _Bi(
        '导游 is a different role. If you are a restaurant server, state your real role.',
        '导游 ialah peranan lain. Jika anda pelayan restoran, nyatakan peranan sebenar anda.',
      ),
    ],
  ),
  'foundation.self.speak': _StepCopy(
    title: _Bi('Introduce yourself', 'Perkenalkan diri anda'),
    prompt: _Bi(
      'Replace the name and role with your own, then say it clearly.',
      'Gantikan nama dan peranan dengan maklumat anda sendiri, kemudian sebut dengan jelas.',
    ),
    tip: _Bi(
      'Read the example first, then replace 阿明 and 导游 with your own details.',
      'Baca contoh dahulu, kemudian gantikan 阿明 dan 导游 dengan maklumat anda sendiri.',
    ),
  ),

  // 第六课：服务现场礼貌
  'foundation.polite.teach': _StepCopy(
    title: _Bi('Three polite essentials', 'Tiga perkara sopan penting'),
    body: _Bi(
      'Put 请 before a verb to soften a request. Put 请问 before a question—it is the safest way to ask a stranger or guest something.',
      'Letakkan 请 sebelum kata kerja untuk melembutkan permintaan. Letakkan 请问 sebelum soalan—ia cara paling selamat bertanya kepada orang asing atau tetamu.',
    ),
    exampleHints: <_Bi>[
      _Bi('请 + action: politely lead the guest.',
          '请 + tindakan: bimbing tetamu dengan sopan.'),
      _Bi('请问 + question.', '请问 + soalan.'),
      _Bi(
        'A fixed pair for apologising and replying to an apology.',
        'Pasangan tetap untuk memohon maaf dan membalas permohonan maaf.',
      ),
      _Bi(
        'Reply to 谢谢: 不客气! (You’re welcome!)',
        'Balas 谢谢: 不客气! (Sama-sama!)',
      ),
    ],
  ),
  'foundation.polite.choice': _StepCopy(
    title: _Bi('Which is more polite?', 'Yang manakah lebih sopan?'),
    prompt: _Bi(
      'A guest is blocking the aisle. Which way to ask them to step aside is most appropriate?',
      'Seorang tetamu menghalang laluan. Ungkapan manakah paling sesuai untuk meminta mereka memberi laluan?',
    ),
    explanation: _Bi(
      '不好意思，麻烦您……，谢谢 is the most practical polite-request formula on the service floor.',
      '不好意思，麻烦您……，谢谢 ialah formula permintaan sopan paling praktikal di medan perkhidmatan.',
    ),
    feedback: <_Bi>[
      _Bi(
        'Apologise first, then make the request, and finish with thanks—gentle and clear.',
        'Minta maaf dahulu, kemudian kemukakan permintaan, dan akhiri dengan terima kasih—lembut dan jelas.',
      ),
      _Bi(
        'A bare command is too blunt and can make a guest uncomfortable.',
        'Ayat perintah terlalu kasar dan boleh membuat tetamu tidak selesa.',
      ),
      _Bi(
        'A counter-question sounds like blaming the guest—it is impolite.',
        'Soalan balas terdengar seperti menyalahkan tetamu—itu tidak sopan.',
      ),
    ],
  ),
  'foundation.polite.speak': _StepCopy(
    title: _Bi(
      'Your first polite line on the floor',
      'Ayat sopan pertama di medan',
    ),
    prompt: _Bi(
      'Say these two lines with a smile.',
      'Sebut dua ayat ini dengan senyuman.',
    ),
    tip: _Bi(
      'Let the question rise gently at the end; say 帮助 as one smooth word.',
      'Naikkan sedikit nada soalan di hujung; sebut 帮助 sebagai satu perkataan lancar.',
    ),
  ),
};

/// Lesson title shown on cards and page headers.
String foundationLessonTitle(FoundationLesson lesson, AppLanguage language) =>
    _lessonCopies[lesson.id]?.title.pick(language, lesson.title) ??
    lesson.title;

String foundationLessonSubtitle(
  FoundationLesson lesson,
  AppLanguage language,
) =>
    _lessonCopies[lesson.id]?.subtitle.pick(language, lesson.subtitle) ??
    lesson.subtitle;

String foundationLessonGoal(FoundationLesson lesson, AppLanguage language) =>
    _lessonCopies[lesson.id]?.goal.pick(language, lesson.goal) ?? lesson.goal;

String foundationStepTitle(FoundationStep step, AppLanguage language) =>
    _stepCopies[step.id]?.title?.pick(language, step.title) ?? step.title;

String foundationStepBody(FoundationStep step, AppLanguage language) =>
    _stepCopies[step.id]?.body?.pick(language, step.body) ?? step.body;

String foundationStepPrompt(FoundationStep step, AppLanguage language) =>
    _stepCopies[step.id]?.prompt?.pick(language, step.prompt) ?? step.prompt;

String foundationStepExplanation(
  FoundationStep step,
  AppLanguage language,
) =>
    _stepCopies[step.id]?.explanation?.pick(language, step.explanation) ??
    step.explanation;

String foundationStepTip(FoundationStep step, AppLanguage language) =>
    _stepCopies[step.id]?.tip?.pick(language, step.speaking?.tip ?? '') ??
    step.speaking?.tip ??
    '';

String foundationExampleHint(
  FoundationStep step,
  int index,
  AppLanguage language,
) {
  if (index < 0 || index >= step.examples.length) {
    return '';
  }
  final List<_Bi> hints = _stepCopies[step.id]?.exampleHints ?? const <_Bi>[];
  if (index < hints.length) {
    return hints[index].pick(language, step.examples[index].hint);
  }
  return step.examples[index].hint;
}

String foundationOptionFeedback(
  FoundationStep step,
  int index,
  AppLanguage language,
) {
  if (index < 0 || index >= step.options.length) {
    return '';
  }
  final List<_Bi> feedback = _stepCopies[step.id]?.feedback ?? const <_Bi>[];
  if (index < feedback.length) {
    return feedback[index].pick(language, step.options[index].feedback);
  }
  return step.options[index].feedback;
}
