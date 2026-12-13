import '../core/strings.dart';
import 'models.dart';

/// ============================================================================
/// Mock 数据（首版演示内容）
/// ============================================================================
/// 所有教学内容集中在这里，页面只依赖 [MockData] 暴露的只读清单。
/// 后续替换真实教材时：
///   1. 保留 models.dart 的字段结构；
///   2. 把本文件替换成 `SceneRepository.fromJson(...)` 之类的实现；
///   3. 页面代码无需改动。
///
/// 内容说明：马来西亚文旅一线岗位的真实任务改写，中文为主，
/// 附拼音、英文与马来文释义，供零基础至初级学习者使用。
/// ============================================================================

class MockData {
  MockData._();

  // -------------------------------------------------------------------------
  // 岗位（7 类一线文旅岗位）
  // -------------------------------------------------------------------------
  static const List<Role> roles = <Role>[
    Role(
      id: 'guide',
      name: L10nText(zh: '导游 / 领队', en: 'Guide', ms: 'Pemandu'),
      iconKey: 'explore',
      toneIndex: 0,
    ),
    Role(
      id: 'frontdesk',
      name: L10nText(zh: '酒店前台', en: 'Front desk', ms: 'Kaunter hadapan'),
      iconKey: 'concierge',
      toneIndex: 3,
    ),
    Role(
      id: 'housekeeping',
      name: L10nText(zh: '客房服务', en: 'Housekeeping', ms: 'Housekeeping'),
      iconKey: 'cleaning',
      toneIndex: 5,
    ),
    Role(
      id: 'homestay',
      name: L10nText(zh: '民宿主人', en: 'Homestay host', ms: 'Tuan rumah'),
      iconKey: 'cottage',
      toneIndex: 4,
    ),
    Role(
      id: 'interpreter',
      name: L10nText(
          zh: '景点讲解', en: 'Site interpreter', ms: 'Penerang pelancongan'),
      iconKey: 'museum',
      toneIndex: 2,
    ),
    Role(
      id: 'fnb',
      name: L10nText(zh: '餐饮服务', en: 'F&B service', ms: 'Perkhidmatan makanan'),
      iconKey: 'dining',
      toneIndex: 1,
    ),
    Role(
      id: 'retail',
      name: L10nText(
          zh: '免税零售', en: 'Duty-free retail', ms: 'Runcit bebas cukai'),
      iconKey: 'store',
      toneIndex: 2,
    ),
  ];

  // -------------------------------------------------------------------------
  // 场景课（11 个）
  // -------------------------------------------------------------------------
  static const List<Scene> scenes = <Scene>[
    Scene(
      id: 'georgetown',
      title: L10nText(
          zh: '乔治市 · 壁画街开场',
          en: 'George Town · Opening the walk',
          ms: 'George Town · Pembukaan lawatan'),
      subtitle: L10nText(
        zh: '用三句话把一条街讲清楚',
        en: 'Introduce a street in three sentences',
        ms: 'Perkenalkan jalan dalam tiga ayat',
      ),
      roleId: 'guide',
      theme: LessonTheme.siteStory,
      level: Level.basic,
      minutes: 12,
      toneIndex: 0,
      artVariant: 0,
      skills: <SkillArea>[SkillArea.speaking, SkillArea.listening],
      objectives: <L10nText>[
        L10nText(
          zh: '用两句话介绍一条街的位置与看点',
          en: 'Introduce the location and highlight of a street in two sentences',
          ms: 'Perkenalkan lokasi dan tarikan jalan dalam dua ayat',
        ),
        L10nText(
          zh: '用「不过」礼貌地补充限制条件',
          en: 'Use 不过 to add a condition politely',
          ms: 'Gunakan 不过 untuk menambah syarat dengan sopan',
        ),
        L10nText(
          zh: '回应「可以拍照吗」这类请求',
          en: 'Respond to requests such as "May I take photos?"',
          ms: 'Balas permintaan seperti "Boleh saya bergambar?"',
        ),
      ],
      dialogue: <DialogueLine>[
        DialogueLine(
          speakerId: 'self',
          speaker: '导游（你）',
          zh: '各位好，欢迎来到乔治市。我们现在走的这条街叫亚美尼亚街。',
          pinyin:
              'Gèwèi hǎo, huānyíng lái dào Qiáozhì Shì. Wǒmen xiànzài zǒu de zhè tiáo jiē jiào Yàměiníyà Jiē.',
          en: 'Hello everyone, welcome to George Town. The street we are walking on now is Armenian Street.',
          ms: 'Salam semua, selamat datang ke George Town. Jalan yang kita lalui sekarang ialah Armenian Street.',
          note: '开场结构：问候 → 地点 → 眼前具体的地标。游客听到具体名字会更安心。',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '这里为什么这么有名？',
          pinyin: 'Zhèlǐ wèishénme zhème yǒumíng?',
          en: 'Why is this place so famous?',
          ms: 'Mengapa tempat ini begitu terkenal?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '导游（你）',
          zh: '这条街有很多壁画，最有名的是《姐弟共骑》。',
          pinyin:
              'Zhè tiáo jiē yǒu hěn duō bìhuà, zuì yǒumíng de shì Jiědì Gòngqí.',
          en: 'This street has many murals. The most famous one is "Kids on a Bicycle".',
          ms: 'Jalan ini mempunyai banyak mural. Yang paling terkenal ialah "Kids on a Bicycle".',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '可以拍照吗？',
          pinyin: 'Kěyǐ pāizhào ma?',
          en: 'May I take photos?',
          ms: 'Boleh saya bergambar?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '导游（你）',
          zh: '可以，不过请小心车辆。我们在这里停留十五分钟。',
          pinyin:
              'Kěyǐ, búguò qǐng xiǎoxīn chēliàng. Wǒmen zài zhèlǐ tíngliú shíwǔ fēnzhōng.',
          en: 'Yes, but please watch out for traffic. We will stay here for fifteen minutes.',
          ms: 'Boleh, tetapi hati-hati dengan kenderaan. Kita berhenti di sini selama lima belas minit.',
          note: '「不过」比「但是」柔和，适合对人提出温和的限制。',
        ),
      ],
      phrases: <Phrase>[
        Phrase(
          zh: '各位好，欢迎来到……',
          pinyin: 'Gèwèi hǎo, huānyíng lái dào……',
          en: 'Hello everyone, welcome to …',
          ms: 'Salam semua, selamat datang ke …',
        ),
        Phrase(
          zh: '我们现在走的这条街叫……',
          pinyin: 'Wǒmen xiànzài zǒu de zhè tiáo jiē jiào……',
          en: 'The street we are on now is called …',
          ms: 'Jalan yang kita lalui sekarang dipanggil …',
        ),
        Phrase(
          zh: '可以，不过请小心车辆。',
          pinyin: 'Kěyǐ, búguò qǐng xiǎoxīn chēliàng.',
          en: 'Yes, but please watch out for the traffic.',
          ms: 'Boleh, tetapi hati-hati dengan kenderaan.',
        ),
        Phrase(
          zh: '我们在这里停留十五分钟。',
          pinyin: 'Wǒmen zài zhèlǐ tíngliú shíwǔ fēnzhōng.',
          en: 'We will stay here for fifteen minutes.',
          ms: 'Kita berhenti di sini lima belas minit.',
        ),
      ],
      vocabIds: <String>['v_bihua', 'v_tingliu', 'v_cheliang'],
    ),
    Scene(
      id: 'melaka',
      title: L10nText(
          zh: '马六甲 · 讲一段港口历史',
          en: 'Melaka · A port story',
          ms: 'Melaka · Kisah pelabuhan'),
      subtitle: L10nText(
        zh: '把六百年压成四句话',
        en: 'Compress six centuries into four sentences',
        ms: 'Ringkaskan enam abad kepada empat ayat',
      ),
      roleId: 'interpreter',
      theme: LessonTheme.siteStory,
      level: Level.basic,
      minutes: 14,
      toneIndex: 2,
      artVariant: 3,
      skills: <SkillArea>[SkillArea.speaking, SkillArea.reading],
      objectives: <L10nText>[
        L10nText(
          zh: '用「时间 + 地位」的结构介绍历史',
          en: 'Introduce history with a "time + status" structure',
          ms: 'Perkenalkan sejarah dengan struktur "masa + kedudukan"',
        ),
        L10nText(
          zh: '列举多国影响而不评价',
          en: 'List foreign influences without judging',
          ms: 'Senaraikan pengaruh asing tanpa menilai',
        ),
        L10nText(
          zh: '回答「那座建筑是什么」',
          en: 'Answer "What is that building?"',
          ms: 'Jawab "Bangunan apa itu?"',
        ),
      ],
      dialogue: <DialogueLine>[
        DialogueLine(
          speakerId: 'self',
          speaker: '讲解员（你）',
          zh: '马六甲在六百年前是重要的香料港口。',
          pinyin:
              'Mǎliùjiǎ zài liùbǎi nián qián shì zhòngyào de xiāngliào gǎngkǒu.',
          en: 'Six hundred years ago, Melaka was an important spice port.',
          ms: 'Enam ratus tahun lalu, Melaka ialah pelabuhan rempah yang penting.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '所以这里有很多不同国家的建筑？',
          pinyin: 'Suǒyǐ zhèlǐ yǒu hěn duō bùtóng guójiā de jiànzhù?',
          en: 'So there are buildings from many different countries here?',
          ms: 'Jadi ada bangunan daripada banyak negara di sini?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '讲解员（你）',
          zh: '对，葡萄牙、荷兰和英国都留下过痕迹。',
          pinyin: 'Duì, Pútáoyá, Hélán hé Yīngguó dōu liúxià guo hénjì.',
          en: 'Yes. The Portuguese, the Dutch and the British all left their traces.',
          ms: 'Ya. Portugis, Belanda dan British semuanya meninggalkan jejak.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '那座红色的教堂是什么？',
          pinyin: 'Nà zuò hóngsè de jiàotáng shì shénme?',
          en: 'What is that red church?',
          ms: 'Apakah gereja merah itu?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '讲解员（你）',
          zh: '那是荷兰红屋，十八世纪建的，现在是博物馆。',
          pinyin:
              'Nà shì Hélán Hóngwū, shí bā shìjì jiàn de, xiànzài shì bówùguǎn.',
          en: 'That is the Stadthuys, built in the eighteenth century. It is a museum now.',
          ms: 'Itu Stadthuys, dibina pada abad kelapan belas. Sekarang ia muzium.',
          note: '讲年代时用「……世纪」，比「……年」更适合口头讲解。',
        ),
      ],
      phrases: <Phrase>[
        Phrase(
          zh: '在……年前，这里曾经是……',
          pinyin: 'Zài……nián qián, zhèlǐ céngjīng shì……',
          en: '… years ago, this place used to be …',
          ms: '… tahun lalu, tempat ini pernah menjadi …',
        ),
        Phrase(
          zh: '都留下过痕迹。',
          pinyin: 'dōu liúxià guo hénjì.',
          en: 'all left their traces.',
          ms: 'semuanya meninggalkan jejak.',
        ),
        Phrase(
          zh: '那座……是什么？',
          pinyin: 'Nà zuò……shì shénme?',
          en: 'What is that … over there?',
          ms: 'Apakah … itu?',
        ),
      ],
      vocabIds: <String>['v_xiangliao', 'v_gangkou', 'v_shiji'],
    ),
    Scene(
      id: 'klcc',
      title: L10nText(
          zh: '双子塔 · 数字与看点',
          en: 'Petronas Towers · Numbers that matter',
          ms: 'Menara Petronas · Angka penting'),
      subtitle: L10nText(
        zh: '第一次讲解超高层建筑',
        en: 'First time narrating a skyscraper',
        ms: 'Kali pertama menerangkan pencakar langit',
      ),
      roleId: 'guide',
      theme: LessonTheme.siteStory,
      level: Level.starter,
      minutes: 10,
      toneIndex: 3,
      artVariant: 5,
      skills: <SkillArea>[SkillArea.speaking],
      objectives: <L10nText>[
        L10nText(
          zh: '准确说出高度与建成年份',
          en: 'State the height and completion year accurately',
          ms: 'Nyatakan ketinggian dan tahun siap dengan tepat',
        ),
        L10nText(
          zh: '提醒游客需要提前购票',
          en: 'Remind visitors to buy tickets in advance',
          ms: 'Ingatkan pelawat membeli tiket lebih awal',
        ),
      ],
      dialogue: <DialogueLine>[
        DialogueLine(
          speakerId: 'self',
          speaker: '导游（你）',
          zh: '这两座塔高四百五十二米，曾经是世界最高的建筑。',
          pinyin:
              'Zhè liǎng zuò tǎ gāo sìbǎi wǔshí\'èr mǐ, céngjīng shì shìjiè zuì gāo de jiànzhù.',
          en: 'These two towers are 452 metres tall and were once the tallest buildings in the world.',
          ms: 'Dua menara ini setinggi 452 meter dan pernah menjadi bangunan tertinggi di dunia.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '中间那座桥可以上去吗？',
          pinyin: 'Zhōngjiān nà zuò qiáo kěyǐ shàngqù ma?',
          en: 'Can we go up to the bridge in the middle?',
          ms: 'Boleh kita naik ke jambatan di tengah itu?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '导游（你）',
          zh: '空中走廊需要提前买票，每天名额有限。',
          pinyin:
              'Kōngzhōng zǒuláng xūyào tíqián mǎi piào, měi tiān míng\'é yǒuxiàn.',
          en: 'The skybridge requires a ticket bought in advance; daily places are limited.',
          ms: 'Jambatan udara memerlukan tiket yang dibeli lebih awal; tempat harian terhad.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '晚上几点亮灯？',
          pinyin: 'Wǎnshang jǐ diǎn liàng dēng?',
          en: 'What time do the lights come on at night?',
          ms: 'Pukul berapa lampu menyala pada waktu malam?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '导游（你）',
          zh: '大概七点半，灯光会一直亮到十一点。',
          pinyin:
              'Dàgài qī diǎn bàn, dēngguāng huì yìzhí liàng dào shíyī diǎn.',
          en: 'Around half past seven, and the lights stay on until eleven.',
          ms: 'Sekitar pukul tujuh setengah, dan lampu menyala sehingga pukul sebelas.',
        ),
      ],
      phrases: <Phrase>[
        Phrase(
          zh: '这座建筑高……米。',
          pinyin: 'Zhè zuò jiànzhù gāo……mǐ.',
          en: 'This building is … metres tall.',
          ms: 'Bangunan ini setinggi … meter.',
        ),
        Phrase(
          zh: '需要提前买票。',
          pinyin: 'xūyào tíqián mǎi piào.',
          en: 'You need to buy tickets in advance.',
          ms: 'Anda perlu membeli tiket lebih awal.',
        ),
        Phrase(
          zh: '每天名额有限。',
          pinyin: 'Měi tiān míng\'é yǒuxiàn.',
          en: 'Places are limited each day.',
          ms: 'Tempat terhad setiap hari.',
        ),
      ],
      vocabIds: <String>['v_jianzhu', 'v_tiqian', 'v_minge'],
    ),
    Scene(
      id: 'batu',
      title: L10nText(
          zh: '黑风洞 · 参观礼仪提醒',
          en: 'Batu Caves · Etiquette briefing',
          ms: 'Batu Caves · Penerangan adab'),
      subtitle: L10nText(
        zh: '把注意事项说得让人愿意听',
        en: 'Give instructions people will actually follow',
        ms: 'Berikan arahan yang orang mahu ikut',
      ),
      roleId: 'interpreter',
      theme: LessonTheme.etiquette,
      level: Level.basic,
      minutes: 11,
      toneIndex: 1,
      artVariant: 4,
      skills: <SkillArea>[SkillArea.listening, SkillArea.speaking],
      objectives: <L10nText>[
        L10nText(
          zh: '用「第一 / 第二」分点提醒',
          en: 'Use 第一 / 第二 to separate points',
          ms: 'Gunakan 第一 / 第二 untuk mengasingkan perkara',
        ),
        L10nText(
          zh: '提出着装要求而不让人尴尬',
          en: 'State dress requirements without embarrassing anyone',
          ms: 'Nyatakan syarat pakaian tanpa memalukan',
        ),
      ],
      dialogue: <DialogueLine>[
        DialogueLine(
          speakerId: 'self',
          speaker: '讲解员（你）',
          zh: '上去之前，请大家注意两件事。',
          pinyin: 'Shàngqù zhīqián, qǐng dàjiā zhùyì liǎng jiàn shì.',
          en: 'Before we go up, please note two things.',
          ms: 'Sebelum kita naik, sila ambil perhatian dua perkara.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '什么两件事？',
          pinyin: 'Shénme liǎng jiàn shì?',
          en: 'Which two things?',
          ms: 'Dua perkara apa?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '讲解员（你）',
          zh: '第一，台阶有二百七十二级，请慢慢走；第二，进庙要脱鞋。',
          pinyin:
              'Dì yī, táijiē yǒu èrbǎi qīshí\'èr jí, qǐng mànmàn zǒu; dì èr, jìn miào yào tuō xié.',
          en: 'First, there are 272 steps, so please go slowly. Second, you must take off your shoes inside the temple.',
          ms: 'Pertama, terdapat 272 anak tangga, jadi sila naik perlahan-lahan. Kedua, anda perlu buka kasut di dalam kuil.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '穿短裤可以吗？',
          pinyin: 'Chuān duǎnkù kěyǐ ma?',
          en: 'Is it okay to wear shorts?',
          ms: 'Boleh pakai seluar pendek?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '讲解员（你）',
          zh: '最好穿长裤。如果没带，入口可以租借围裙。',
          pinyin:
              'Zuìhǎo chuān chángkù. Rúguǒ méi dài, rùkǒu kěyǐ zūjiè wéiqún.',
          en: 'Long trousers are best. If you did not bring any, you can rent a sarong at the entrance.',
          ms: 'Seluar panjang lebih baik. Jika tidak bawa, anda boleh menyewa kain di pintu masuk.',
          note: '用「最好……」而不是「必须……」，游客的接受度会高很多。',
        ),
      ],
      phrases: <Phrase>[
        Phrase(
          zh: '请大家注意两件事。',
          pinyin: 'Qǐng dàjiā zhùyì liǎng jiàn shì.',
          en: 'Please note two things.',
          ms: 'Sila ambil perhatian dua perkara.',
        ),
        Phrase(
          zh: '第一……；第二……',
          pinyin: 'Dì yī……; dì èr……',
          en: 'First …; second …',
          ms: 'Pertama …; kedua …',
        ),
        Phrase(
          zh: '最好穿长裤。',
          pinyin: 'Zuìhǎo chuān chángkù.',
          en: 'Long trousers are best.',
          ms: 'Seluar panjang lebih baik.',
        ),
        Phrase(
          zh: '如果没带，可以租借。',
          pinyin: 'Rúguǒ méi dài, kěyǐ zūjiè.',
          en: 'If you do not have one, you can rent one.',
          ms: 'Jika tidak bawa, anda boleh menyewa.',
        ),
      ],
      vocabIds: <String>['v_taijie', 'v_tuoxie', 'v_liyi'],
    ),
    Scene(
      id: 'nasi',
      title: L10nText(
          zh: '椰浆饭 · 推荐一道本地菜',
          en: 'Nasi lemak · Recommending a dish',
          ms: 'Nasi lemak · Mencadang hidangan'),
      subtitle: L10nText(
        zh: '先讲做法，再讲口味',
        en: 'Method first, then taste',
        ms: 'Cara dulu, kemudian rasa',
      ),
      roleId: 'fnb',
      theme: LessonTheme.food,
      level: Level.starter,
      minutes: 9,
      toneIndex: 4,
      artVariant: 1,
      skills: <SkillArea>[SkillArea.speaking],
      objectives: <L10nText>[
        L10nText(
          zh: '用「用……做的」说明做法',
          en: 'Explain how a dish is made with 用……做的',
          ms: 'Terangkan cara hidangan dibuat dengan 用……做的',
        ),
        L10nText(
          zh: '主动询问辣度与忌口',
          en: 'Ask about spice level and dietary restrictions',
          ms: 'Tanya tahap pedas dan pantang makan',
        ),
      ],
      dialogue: <DialogueLine>[
        DialogueLine(
          speakerId: 'self',
          speaker: '服务员（你）',
          zh: '这是椰浆饭，用椰奶煮的米饭，配叁巴酱和花生。',
          pinyin:
              'Zhè shì yējiāngfàn, yòng yē nǎi zhǔ de mǐfàn, pèi sānbā jiàng hé huāshēng.',
          en: 'This is nasi lemak: rice cooked in coconut milk, served with sambal and peanuts.',
          ms: 'Ini nasi lemak: nasi dimasak dengan santan, dihidang dengan sambal dan kacang.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '辣吗？',
          pinyin: 'Là ma?',
          en: 'Is it spicy?',
          ms: 'Pedas ke?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '服务员（你）',
          zh: '有一点辣。如果不能吃辣，可以少放酱。',
          pinyin: 'Yǒu yìdiǎn là. Rúguǒ bù néng chī là, kěyǐ shǎo fàng jiàng.',
          en: 'A little. If you cannot take spicy food, I can use less sambal.',
          ms: 'Sedikit pedas. Jika anda tidak boleh makan pedas, saya boleh kurangkan sambal.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '这个和炒粿条，你更推荐哪个？',
          pinyin: 'Zhège hé chǎoguǒtiáo, nǐ gèng tuījiàn nǎge?',
          en: 'Between this and char kway teow, which do you recommend?',
          ms: 'Antara ini dan char kway teow, mana yang anda syorkan?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '服务员（你）',
          zh: '第一次来，我推荐椰浆饭，比较有本地味道。',
          pinyin:
              'Dì yī cì lái, wǒ tuījiàn yējiāngfàn, bǐjiào yǒu běndì wèidào.',
          en: 'For a first visit I would recommend nasi lemak; it tastes more local.',
          ms: 'Untuk lawatan pertama saya syorkan nasi lemak; rasanya lebih tempatan.',
          note: '推荐时给「理由」，比单说「这个好吃」更有说服力。',
        ),
      ],
      phrases: <Phrase>[
        Phrase(
          zh: '这是……，用……做的。',
          pinyin: 'Zhè shì……, yòng……zuò de.',
          en: 'This is …, made with …',
          ms: 'Ini …, diperbuat daripada …',
        ),
        Phrase(
          zh: '有一点辣。',
          pinyin: 'Yǒu yìdiǎn là.',
          en: 'It is a little spicy.',
          ms: 'Sedikit pedas.',
        ),
        Phrase(
          zh: '如果不能吃辣，可以少放酱。',
          pinyin: 'Rúguǒ bù néng chī là, kěyǐ shǎo fàng jiàng.',
          en: 'If you cannot take spice, I can use less sauce.',
          ms: 'Jika tidak boleh makan pedas, saya boleh kurangkan sambal.',
        ),
      ],
      vocabIds: <String>['v_yejiangfan', 'v_sanba', 'v_tuijian'],
    ),
    Scene(
      id: 'teh',
      title: L10nText(
          zh: '拉茶 · 早餐点单',
          en: 'Teh tarik · Breakfast order',
          ms: 'Teh tarik · Pesanan sarapan'),
      subtitle: L10nText(
        zh: '热的还是冰的，少糖还是多糖',
        en: 'Hot or iced, less or more sugar',
        ms: 'Panas atau ais, kurang atau lebih gula',
      ),
      roleId: 'fnb',
      theme: LessonTheme.food,
      level: Level.starter,
      minutes: 8,
      toneIndex: 1,
      artVariant: 2,
      skills: <SkillArea>[SkillArea.listening, SkillArea.speaking],
      objectives: <L10nText>[
        L10nText(
          zh: '确认温度与甜度',
          en: 'Confirm temperature and sweetness',
          ms: 'Sahkan suhu dan tahap manis',
        ),
        L10nText(
          zh: '复述订单，避免出错',
          en: 'Repeat the order to avoid mistakes',
          ms: 'Ulang pesanan untuk elak kesilapan',
        ),
      ],
      dialogue: <DialogueLine>[
        DialogueLine(
          speakerId: 'self',
          speaker: '服务员（你）',
          zh: '早上好，请问要喝什么？',
          pinyin: 'Zǎoshang hǎo, qǐngwèn yào hē shénme?',
          en: 'Good morning. What would you like to drink?',
          ms: 'Selamat pagi. Apa yang anda mahu minum?',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '一杯拉茶。',
          pinyin: 'Yì bēi lāchá.',
          en: 'One teh tarik, please.',
          ms: 'Satu teh tarik.',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '服务员（你）',
          zh: '要热的还是冰的？甜度需要调整吗？',
          pinyin: 'Yào rè de háishì bīng de? Tiándù xūyào tiáozhěng ma?',
          en: 'Hot or iced? Would you like to adjust the sweetness?',
          ms: 'Panas atau ais? Perlu laraskan tahap manis?',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '冰的，少糖。',
          pinyin: 'Bīng de, shǎo táng.',
          en: 'Iced, less sugar.',
          ms: 'Ais, kurang gula.',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '服务员（你）',
          zh: '好的，冰拉茶少糖。要不要试试印度煎饼？',
          pinyin:
              'Hǎo de, bīng lāchá shǎo táng. Yào bu yào shìshi Yìndù jiānbǐng?',
          en: 'Got it: iced teh tarik, less sugar. Would you like to try roti canai?',
          ms: 'Baik: teh tarik ais, kurang gula. Mahu cuba roti canai?',
        ),
      ],
      phrases: <Phrase>[
        Phrase(
          zh: '要热的还是冰的？',
          pinyin: 'Yào rè de háishì bīng de?',
          en: 'Hot or iced?',
          ms: 'Panas atau ais?',
        ),
        Phrase(
          zh: '甜度需要调整吗？',
          pinyin: 'Tiándù xūyào tiáozhěng ma?',
          en: 'Would you like to adjust the sweetness?',
          ms: 'Perlu laraskan tahap manis?',
        ),
        Phrase(
          zh: '好的，冰拉茶少糖。',
          pinyin: 'Hǎo de, bīng lāchá shǎo táng.',
          en: 'Alright: iced teh tarik, less sugar.',
          ms: 'Baik: teh tarik ais, kurang gula.',
        ),
      ],
      vocabIds: <String>['v_lacha', 'v_tiandu', 'v_shaotang'],
    ),
    Scene(
      id: 'checkin',
      title: L10nText(
          zh: '酒店前台 · 入住登记',
          en: 'Front desk · Check-in',
          ms: 'Kaunter hadapan · Daftar masuk'),
      subtitle: L10nText(
        zh: '证件、押金、退房时间',
        en: 'Passport, deposit, checkout time',
        ms: 'Pasport, deposit, masa daftar keluar',
      ),
      roleId: 'frontdesk',
      theme: LessonTheme.service,
      level: Level.starter,
      minutes: 10,
      toneIndex: 0,
      artVariant: 2,
      skills: <SkillArea>[SkillArea.speaking, SkillArea.listening],
      objectives: <L10nText>[
        L10nText(
          zh: '礼貌索取证件',
          en: 'Ask for identification politely',
          ms: 'Minta dokumen pengenalan dengan sopan',
        ),
        L10nText(
          zh: '解释押金与退款规则',
          en: 'Explain the deposit and refund rule',
          ms: 'Terangkan deposit dan peraturan bayaran balik',
        ),
      ],
      dialogue: <DialogueLine>[
        DialogueLine(
          speakerId: 'self',
          speaker: '前台（你）',
          zh: '晚上好，请问有预订吗？',
          pinyin: 'Wǎnshang hǎo, qǐngwèn yǒu yùdìng ma?',
          en: 'Good evening. Do you have a reservation?',
          ms: 'Selamat malam. Ada tempahan?',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '有，姓陈，两晚。',
          pinyin: 'Yǒu, xìng Chén, liǎng wǎn.',
          en: 'Yes, under Chen, for two nights.',
          ms: 'Ada, nama Chen, dua malam.',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '前台（你）',
          zh: '请出示护照，我帮您登记。',
          pinyin: 'Qǐng chūshì hùzhào, wǒ bāng nín dēngjì.',
          en: 'Please show your passport and I will check you in.',
          ms: 'Sila tunjukkan pasport, saya akan daftarkan anda.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '押金怎么付？',
          pinyin: 'Yājīn zěnme fù?',
          en: 'How do I pay the deposit?',
          ms: 'Bagaimana saya bayar deposit?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '前台（你）',
          zh: '押金三百马币，可以刷卡，退房时退回。',
          pinyin: 'Yājīn sānbǎi mǎbì, kěyǐ shuākǎ, tuìfáng shí tuìhuí.',
          en: 'The deposit is 300 ringgit, payable by card, and refunded at checkout.',
          ms: 'Deposit ialah 300 ringgit, boleh bayar dengan kad, dipulangkan semasa daftar keluar.',
          note: '涉及金额时，先说数字再说方式，客人更容易记住。',
        ),
      ],
      phrases: <Phrase>[
        Phrase(
          zh: '请问有预订吗？',
          pinyin: 'Qǐngwèn yǒu yùdìng ma?',
          en: 'Do you have a reservation?',
          ms: 'Ada tempahan?',
        ),
        Phrase(
          zh: '请出示护照。',
          pinyin: 'Qǐng chūshì hùzhào.',
          en: 'Please show your passport.',
          ms: 'Sila tunjukkan pasport.',
        ),
        Phrase(
          zh: '我帮您登记。',
          pinyin: 'Wǒ bāng nín dēngjì.',
          en: 'Let me register you.',
          ms: 'Saya bantu anda mendaftar.',
        ),
        Phrase(
          zh: '退房时退回。',
          pinyin: 'Tuìfáng shí tuìhuí.',
          en: 'It is refunded at checkout.',
          ms: 'Dipulangkan semasa daftar keluar.',
        ),
      ],
      vocabIds: <String>['v_yuding', 'v_huzhao', 'v_yajin'],
    ),
    Scene(
      id: 'room',
      title: L10nText(
          zh: '客房服务 · 处理房间问题',
          en: 'Housekeeping · Handling a room issue',
          ms: 'Housekeeping · Menangani masalah bilik'),
      subtitle: L10nText(
        zh: '道歉、给时间、给方案',
        en: 'Apologise, give a time, offer a fix',
        ms: 'Minta maaf, beri masa, tawar penyelesaian',
      ),
      roleId: 'housekeeping',
      theme: LessonTheme.service,
      level: Level.basic,
      minutes: 9,
      toneIndex: 5,
      artVariant: 5,
      skills: <SkillArea>[SkillArea.listening, SkillArea.speaking],
      objectives: <L10nText>[
        L10nText(
          zh: '用「不好意思」开场并给出处理时限',
          en: 'Open with 不好意思 and give a time frame',
          ms: 'Mulakan dengan 不好意思 dan beri tempoh masa',
        ),
        L10nText(
          zh: '提供备选方案（换房）',
          en: 'Offer an alternative (room change)',
          ms: 'Tawarkan alternatif (tukar bilik)',
        ),
      ],
      dialogue: <DialogueLine>[
        DialogueLine(
          speakerId: 'self',
          speaker: '客房（你）',
          zh: '您好，客房服务。',
          pinyin: 'Nín hǎo, kèfáng fúwù.',
          en: 'Hello, housekeeping.',
          ms: 'Helo, perkhidmatan bilik.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '住客',
          zh: '空调不冷，热水也不够热。',
          pinyin: 'Kōngtiáo bù lěng, rèshuǐ yě bú gòu rè.',
          en: 'The air conditioner is not cold, and the hot water is not hot enough.',
          ms: 'Penghawa dingin tidak sejuk, dan air panas tidak cukup panas.',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '客房（你）',
          zh: '不好意思，我马上请同事上去检查。',
          pinyin: 'Bù hǎoyìsi, wǒ mǎshàng qǐng tóngshì shàngqù jiǎnchá.',
          en: 'I am sorry. I will send a colleague up to check right away.',
          ms: 'Maaf. Saya akan hantar rakan sekerja naik untuk memeriksa segera.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '住客',
          zh: '大概多久？',
          pinyin: 'Dàgài duōjiǔ?',
          en: 'About how long?',
          ms: 'Lebih kurang berapa lama?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '客房（你）',
          zh: '十五分钟以内。如果修不好，我们帮您换房间。',
          pinyin:
              'Shíwǔ fēnzhōng yǐnèi. Rúguǒ xiū bù hǎo, wǒmen bāng nín huàn fángjiān.',
          en: 'Within fifteen minutes. If we cannot fix it, we will move you to another room.',
          ms: 'Dalam lima belas minit. Jika tidak dapat dibaiki, kami akan tukar bilik anda.',
          note: '处理投诉的三段式：道歉 → 时限 → 备选方案。',
        ),
      ],
      phrases: <Phrase>[
        Phrase(
          zh: '不好意思，我马上……',
          pinyin: 'Bù hǎoyìsi, wǒ mǎshàng……',
          en: 'Sorry, I will … right away.',
          ms: 'Maaf, saya akan … segera.',
        ),
        Phrase(
          zh: '十五分钟以内。',
          pinyin: 'Shíwǔ fēnzhōng yǐnèi.',
          en: 'Within fifteen minutes.',
          ms: 'Dalam lima belas minit.',
        ),
        Phrase(
          zh: '如果修不好，我们帮您换房间。',
          pinyin: 'Rúguǒ xiū bù hǎo, wǒmen bāng nín huàn fángjiān.',
          en: 'If we cannot fix it, we will change your room.',
          ms: 'Jika tidak dapat dibaiki, kami akan tukar bilik anda.',
        ),
      ],
      vocabIds: <String>['v_kongtiao', 'v_reshui', 'v_huanfang'],
    ),
    Scene(
      id: 'homestay',
      title: L10nText(
          zh: '民宿接待 · 本地生活建议',
          en: 'Homestay · Local tips',
          ms: 'Homestay · Tip tempatan'),
      subtitle: L10nText(
        zh: '像本地人一样推荐',
        en: 'Recommend like a local',
        ms: 'Syorkan seperti orang tempatan',
      ),
      roleId: 'homestay',
      theme: LessonTheme.service,
      level: Level.basic,
      minutes: 12,
      toneIndex: 4,
      artVariant: 0,
      skills: <SkillArea>[SkillArea.speaking, SkillArea.reading],
      objectives: <L10nText>[
        L10nText(
          zh: '用「走路五分钟」描述距离',
          en: 'Describe distance with 走路五分钟',
          ms: 'Terangkan jarak dengan 走路五分钟',
        ),
        L10nText(
          zh: '给出安全提醒而不制造焦虑',
          en: 'Give a safety note without causing worry',
          ms: 'Beri peringatan keselamatan tanpa menakutkan',
        ),
      ],
      dialogue: <DialogueLine>[
        DialogueLine(
          speakerId: 'self',
          speaker: '房东（你）',
          zh: '欢迎入住，钥匙在这里，Wi-Fi 密码在桌上。',
          pinyin:
              'Huānyíng rùzhù, yàoshi zài zhèlǐ, Wi-Fi mìmǎ zài zhuō shang.',
          en: 'Welcome. Here is the key; the Wi-Fi password is on the table.',
          ms: 'Selamat datang. Ini kunci; kata laluan Wi-Fi ada di atas meja.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '住客',
          zh: '附近有早餐店吗？',
          pinyin: 'Fùjìn yǒu zǎocān diàn ma?',
          en: 'Is there a breakfast place nearby?',
          ms: 'Ada kedai sarapan berhampiran?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '房东（你）',
          zh: '有，走路五分钟，那家店的咖椰吐司很有名。',
          pinyin:
              'Yǒu, zǒulù wǔ fēnzhōng, nà jiā diàn de kāyē tǔsī hěn yǒumíng.',
          en: 'Yes, a five-minute walk. Their kaya toast is well known.',
          ms: 'Ada, lima minit berjalan kaki. Roti bakar kaya di kedai itu terkenal.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '住客',
          zh: '晚上回来安全吗？',
          pinyin: 'Wǎnshang huílái ānquán ma?',
          en: 'Is it safe to come back at night?',
          ms: 'Selamat ke balik pada waktu malam?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '房东（你）',
          zh: '这一带很安全。如果晚归，请提前告诉我。',
          pinyin: 'Zhè yí dài hěn ānquán. Rúguǒ wǎnguī, qǐng tíqián gàosu wǒ.',
          en: 'This area is very safe. If you will be back late, please let me know in advance.',
          ms: 'Kawasan ini sangat selamat. Jika balik lewat, beritahu saya lebih awal.',
        ),
      ],
      phrases: <Phrase>[
        Phrase(
          zh: '欢迎入住。',
          pinyin: 'Huānyíng rùzhù.',
          en: 'Welcome, please make yourself at home.',
          ms: 'Selamat datang.',
        ),
        Phrase(
          zh: '走路五分钟。',
          pinyin: 'Zǒulù wǔ fēnzhōng.',
          en: 'It is a five-minute walk.',
          ms: 'Lima minit berjalan kaki.',
        ),
        Phrase(
          zh: '这一带很安全。',
          pinyin: 'Zhè yí dài hěn ānquán.',
          en: 'This area is very safe.',
          ms: 'Kawasan ini sangat selamat.',
        ),
      ],
      vocabIds: <String>['v_ruzhu', 'v_mima', 'v_fujin'],
    ),
    Scene(
      id: 'itinerary',
      title: L10nText(
          zh: '行程安排 · 三天怎么走',
          en: 'Itinerary · Three days, clearly',
          ms: 'Jadual · Tiga hari dengan jelas'),
      subtitle: L10nText(
        zh: '时间、地点、备用方案',
        en: 'Time, place, plan B',
        ms: 'Masa, tempat, pelan B',
      ),
      roleId: 'guide',
      theme: LessonTheme.itinerary,
      level: Level.basic,
      minutes: 13,
      toneIndex: 3,
      artVariant: 1,
      skills: <SkillArea>[SkillArea.speaking, SkillArea.writing],
      objectives: <L10nText>[
        L10nText(
          zh: '用「几点 + 在哪里 + 做什么」讲安排',
          en: 'Structure plans as time + place + action',
          ms: 'Susun rancangan sebagai masa + tempat + tindakan',
        ),
        L10nText(
          zh: '用「如果……的话」给出天气备选',
          en: 'Give a weather alternative with 如果……的话',
          ms: 'Beri alternatif cuaca dengan 如果……的话',
        ),
      ],
      dialogue: <DialogueLine>[
        DialogueLine(
          speakerId: 'self',
          speaker: '领队（你）',
          zh: '我先说一下这三天的安排。',
          pinyin: 'Wǒ xiān shuō yíxià zhè sān tiān de ānpái.',
          en: 'Let me go through the plan for these three days.',
          ms: 'Izinkan saya terangkan rancangan tiga hari ini.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '明天几点出发？',
          pinyin: 'Míngtiān jǐ diǎn chūfā?',
          en: 'What time do we leave tomorrow?',
          ms: 'Pukul berapa kita bertolak esok?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '领队（你）',
          zh: '八点在大堂集合，车八点十五分到。',
          pinyin: 'Bā diǎn zài dàtáng jíhé, chē bā diǎn shíwǔ fēn dào.',
          en: 'We meet in the lobby at eight; the bus arrives at eight fifteen.',
          ms: 'Kita berkumpul di lobi pukul lapan; bas tiba pukul lapan lima belas.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '如果下雨呢？',
          pinyin: 'Rúguǒ xià yǔ ne?',
          en: 'What if it rains?',
          ms: 'Bagaimana kalau hujan?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '领队（你）',
          zh: '下雨的话，我们先去博物馆，下午再看情况。',
          pinyin:
              'Xià yǔ de huà, wǒmen xiān qù bówùguǎn, xiàwǔ zài kàn qíngkuàng.',
          en: 'If it rains, we will visit the museum first and decide in the afternoon.',
          ms: 'Kalau hujan, kita ke muzium dahulu dan tentukan pada sebelah petang.',
          note: '讲行程时永远准备一个 Plan B，游客的信任感会明显提升。',
        ),
      ],
      phrases: <Phrase>[
        Phrase(
          zh: '我先说一下……',
          pinyin: 'Wǒ xiān shuō yíxià……',
          en: 'Let me first explain …',
          ms: 'Izinkan saya terangkan dahulu …',
        ),
        Phrase(
          zh: '八点在大堂集合。',
          pinyin: 'Bā diǎn zài dàtáng jíhé.',
          en: 'We meet in the lobby at eight.',
          ms: 'Berkumpul di lobi pukul lapan.',
        ),
        Phrase(
          zh: '如果……的话……',
          pinyin: 'Rúguǒ……de huà……',
          en: 'If …, then …',
          ms: 'Kalau …, maka …',
        ),
        Phrase(
          zh: '下午再看情况。',
          pinyin: 'Xiàwǔ zài kàn qíngkuàng.',
          en: 'We will decide in the afternoon.',
          ms: 'Kita tentukan petang nanti.',
        ),
      ],
      vocabIds: <String>['v_xingcheng', 'v_jihe', 'v_qingkuang'],
    ),
    Scene(
      id: 'dutyfree',
      title: L10nText(
          zh: '免税零售 · 推荐与退税',
          en: 'Duty-free · Selling and tax refund',
          ms: 'Bebas cukai · Jualan dan bayar balik cukai'),
      subtitle: L10nText(
        zh: '把规则说清楚，成交更自然',
        en: 'Clear rules make the sale easier',
        ms: 'Peraturan jelas memudahkan jualan',
      ),
      roleId: 'retail',
      theme: LessonTheme.service,
      level: Level.basic,
      minutes: 10,
      toneIndex: 2,
      artVariant: 4,
      skills: <SkillArea>[SkillArea.speaking, SkillArea.reading],
      objectives: <L10nText>[
        L10nText(
          zh: '用一句话说清退税门槛',
          en: 'Explain the refund threshold in one sentence',
          ms: 'Terangkan had bayar balik cukai dalam satu ayat',
        ),
        L10nText(
          zh: '提醒保留收据与办理地点',
          en: 'Remind the customer to keep the receipt and where to claim',
          ms: 'Ingatkan pelanggan simpan resit dan tempat menuntut',
        ),
      ],
      dialogue: <DialogueLine>[
        DialogueLine(
          speakerId: 'self',
          speaker: '店员（你）',
          zh: '这款白咖啡卖得很好，很多客人带回去送人。',
          pinyin:
              'Zhè kuǎn bái kāfēi mài de hěn hǎo, hěn duō kèrén dài huíqù sòng rén.',
          en: 'This white coffee sells well; many customers take it home as a gift.',
          ms: 'Kopi putih ini laris; ramai pelanggan membelinya sebagai hadiah.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '可以退税吗？',
          pinyin: 'Kěyǐ tuìshuì ma?',
          en: 'Can I claim a tax refund?',
          ms: 'Boleh tuntut bayar balik cukai?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '店员（你）',
          zh: '同一家店满三百马币可以退税，请出示护照。',
          pinyin:
              'Tóng yì jiā diàn mǎn sānbǎi mǎbì kěyǐ tuìshuì, qǐng chūshì hùzhào.',
          en: 'You can claim a refund from 300 ringgit at the same store. Please show your passport.',
          ms: 'Anda boleh tuntut bayar balik cukai mulai 300 ringgit di kedai yang sama. Sila tunjukkan pasport.',
        ),
        DialogueLine(
          speakerId: 'tourist',
          speaker: '游客',
          zh: '在哪里办手续？',
          pinyin: 'Zài nǎlǐ bàn shǒuxù?',
          en: 'Where do I do the paperwork?',
          ms: 'Di mana saya uruskan?',
        ),
        DialogueLine(
          speakerId: 'self',
          speaker: '店员（你）',
          zh: '在机场的退税柜台，记得保留收据。',
          pinyin: 'Zài jīchǎng de tuìshuì guìtái, jìde bǎoliú shōujù.',
          en: 'At the refund counter in the airport. Please remember to keep the receipt.',
          ms: 'Di kaunter bayar balik cukai di lapangan terbang. Ingat simpan resit.',
        ),
      ],
      phrases: <Phrase>[
        Phrase(
          zh: '这款卖得很好。',
          pinyin: 'Zhè kuǎn mài de hěn hǎo.',
          en: 'This one sells very well.',
          ms: 'Yang ini laris.',
        ),
        Phrase(
          zh: '满三百马币可以退税。',
          pinyin: 'Mǎn sānbǎi mǎbì kěyǐ tuìshuì.',
          en: 'Refunds are available from 300 ringgit.',
          ms: 'Bayar balik cukai mulai 300 ringgit.',
        ),
        Phrase(
          zh: '记得保留收据。',
          pinyin: 'Jìde bǎoliú shōujù.',
          en: 'Remember to keep the receipt.',
          ms: 'Ingat simpan resit.',
        ),
      ],
      vocabIds: <String>['v_tuishui', 'v_shouju', 'v_guitai'],
    ),
  ];

  // -------------------------------------------------------------------------
  // 生词（每课 3 个，共 33 个）
  // -------------------------------------------------------------------------
  static const List<Vocab> vocab = <Vocab>[
    Vocab(
      id: 'v_bihua',
      zh: '壁画',
      pinyin: 'bìhuà',
      pos: 'n.',
      en: 'mural',
      ms: 'mural',
      exampleZh: '这条街的壁画很有名。',
      exampleEn: 'The murals on this street are famous.',
      exampleMs: 'Mural di jalan ini sangat terkenal.',
      sceneId: 'georgetown',
    ),
    Vocab(
      id: 'v_tingliu',
      zh: '停留',
      pinyin: 'tíngliú',
      pos: 'v.',
      en: 'to stay, to stop',
      ms: 'berhenti',
      exampleZh: '我们在这里停留十五分钟。',
      exampleEn: 'We stop here for fifteen minutes.',
      exampleMs: 'Kita berhenti di sini lima belas minit.',
      sceneId: 'georgetown',
    ),
    Vocab(
      id: 'v_cheliang',
      zh: '车辆',
      pinyin: 'chēliàng',
      pos: 'n.',
      en: 'vehicles, traffic',
      ms: 'kenderaan',
      exampleZh: '请小心车辆。',
      exampleEn: 'Please watch out for traffic.',
      exampleMs: 'Hati-hati dengan kenderaan.',
      sceneId: 'georgetown',
    ),
    Vocab(
      id: 'v_xiangliao',
      zh: '香料',
      pinyin: 'xiāngliào',
      pos: 'n.',
      en: 'spice',
      ms: 'rempah',
      exampleZh: '马六甲以前是香料港口。',
      exampleEn: 'Melaka used to be a spice port.',
      exampleMs: 'Melaka dahulunya pelabuhan rempah.',
      sceneId: 'melaka',
    ),
    Vocab(
      id: 'v_gangkou',
      zh: '港口',
      pinyin: 'gǎngkǒu',
      pos: 'n.',
      en: 'port',
      ms: 'pelabuhan',
      exampleZh: '这是一个很老的港口。',
      exampleEn: 'This is a very old port.',
      exampleMs: 'Ini pelabuhan yang sangat lama.',
      sceneId: 'melaka',
    ),
    Vocab(
      id: 'v_shiji',
      zh: '世纪',
      pinyin: 'shìjì',
      pos: 'n.',
      en: 'century',
      ms: 'abad',
      exampleZh: '这座教堂是十八世纪建的。',
      exampleEn: 'This church was built in the eighteenth century.',
      exampleMs: 'Gereja ini dibina pada abad kelapan belas.',
      sceneId: 'melaka',
    ),
    Vocab(
      id: 'v_jianzhu',
      zh: '建筑',
      pinyin: 'jiànzhù',
      pos: 'n.',
      en: 'building, architecture',
      ms: 'seni bina',
      exampleZh: '这两座建筑很高。',
      exampleEn: 'These two buildings are very tall.',
      exampleMs: 'Dua bangunan ini sangat tinggi.',
      sceneId: 'klcc',
    ),
    Vocab(
      id: 'v_tiqian',
      zh: '提前',
      pinyin: 'tíqián',
      pos: 'adv.',
      en: 'in advance',
      ms: 'lebih awal',
      exampleZh: '请提前买票。',
      exampleEn: 'Please buy the ticket in advance.',
      exampleMs: 'Sila beli tiket lebih awal.',
      sceneId: 'klcc',
    ),
    Vocab(
      id: 'v_minge',
      zh: '名额',
      pinyin: 'míng\'é',
      pos: 'n.',
      en: 'quota, places',
      ms: 'kuota',
      exampleZh: '今天名额有限。',
      exampleEn: 'Places are limited today.',
      exampleMs: 'Tempat terhad hari ini.',
      sceneId: 'klcc',
    ),
    Vocab(
      id: 'v_taijie',
      zh: '台阶',
      pinyin: 'táijiē',
      pos: 'n.',
      en: 'steps',
      ms: 'anak tangga',
      exampleZh: '这里有二百七十二级台阶。',
      exampleEn: 'There are 272 steps here.',
      exampleMs: 'Terdapat 272 anak tangga di sini.',
      sceneId: 'batu',
    ),
    Vocab(
      id: 'v_tuoxie',
      zh: '脱鞋',
      pinyin: 'tuō xié',
      pos: 'v.',
      en: 'to take off shoes',
      ms: 'buka kasut',
      exampleZh: '进庙要脱鞋。',
      exampleEn: 'You must take off your shoes before entering the temple.',
      exampleMs: 'Buka kasut sebelum masuk kuil.',
      sceneId: 'batu',
    ),
    Vocab(
      id: 'v_liyi',
      zh: '礼仪',
      pinyin: 'lǐyí',
      pos: 'n.',
      en: 'etiquette',
      ms: 'adab',
      exampleZh: '参观寺庙要注意礼仪。',
      exampleEn: 'Mind your etiquette when visiting temples.',
      exampleMs: 'Jaga adab semasa melawat kuil.',
      sceneId: 'batu',
    ),
    Vocab(
      id: 'v_yejiangfan',
      zh: '椰浆饭',
      pinyin: 'yējiāngfàn',
      pos: 'n.',
      en: 'nasi lemak',
      ms: 'nasi lemak',
      exampleZh: '椰浆饭是本地常见的早餐。',
      exampleEn: 'Nasi lemak is a common local breakfast.',
      exampleMs: 'Nasi lemak ialah sarapan tempatan yang biasa.',
      sceneId: 'nasi',
    ),
    Vocab(
      id: 'v_sanba',
      zh: '叁巴酱',
      pinyin: 'sānbā jiàng',
      pos: 'n.',
      en: 'sambal',
      ms: 'sambal',
      exampleZh: '叁巴酱有一点辣。',
      exampleEn: 'The sambal is a little spicy.',
      exampleMs: 'Sambal itu sedikit pedas.',
      sceneId: 'nasi',
    ),
    Vocab(
      id: 'v_tuijian',
      zh: '推荐',
      pinyin: 'tuījiàn',
      pos: 'v.',
      en: 'to recommend',
      ms: 'syorkan',
      exampleZh: '我推荐这一道。',
      exampleEn: 'I recommend this dish.',
      exampleMs: 'Saya syorkan hidangan ini.',
      sceneId: 'nasi',
    ),
    Vocab(
      id: 'v_lacha',
      zh: '拉茶',
      pinyin: 'lāchá',
      pos: 'n.',
      en: 'teh tarik (pulled milk tea)',
      ms: 'teh tarik',
      exampleZh: '一杯拉茶，少糖。',
      exampleEn: 'One teh tarik, less sugar.',
      exampleMs: 'Satu teh tarik, kurang gula.',
      sceneId: 'teh',
    ),
    Vocab(
      id: 'v_tiandu',
      zh: '甜度',
      pinyin: 'tiándù',
      pos: 'n.',
      en: 'sweetness level',
      ms: 'tahap manis',
      exampleZh: '甜度可以调整。',
      exampleEn: 'The sweetness can be adjusted.',
      exampleMs: 'Tahap manis boleh dilaraskan.',
      sceneId: 'teh',
    ),
    Vocab(
      id: 'v_shaotang',
      zh: '少糖',
      pinyin: 'shǎo táng',
      pos: 'adj.',
      en: 'less sugar',
      ms: 'kurang gula',
      exampleZh: '我要少糖的。',
      exampleEn: 'I would like less sugar.',
      exampleMs: 'Saya mahu kurang gula.',
      sceneId: 'teh',
    ),
    Vocab(
      id: 'v_yuding',
      zh: '预订',
      pinyin: 'yùdìng',
      pos: 'v./n.',
      en: 'to reserve; reservation',
      ms: 'tempahan',
      exampleZh: '我有预订，两晚。',
      exampleEn: 'I have a reservation for two nights.',
      exampleMs: 'Saya ada tempahan dua malam.',
      sceneId: 'checkin',
    ),
    Vocab(
      id: 'v_huzhao',
      zh: '护照',
      pinyin: 'hùzhào',
      pos: 'n.',
      en: 'passport',
      ms: 'pasport',
      exampleZh: '请出示护照。',
      exampleEn: 'Please show your passport.',
      exampleMs: 'Sila tunjukkan pasport.',
      sceneId: 'checkin',
    ),
    Vocab(
      id: 'v_yajin',
      zh: '押金',
      pinyin: 'yājīn',
      pos: 'n.',
      en: 'deposit',
      ms: 'deposit',
      exampleZh: '押金三百马币。',
      exampleEn: 'The deposit is 300 ringgit.',
      exampleMs: 'Deposit ialah 300 ringgit.',
      sceneId: 'checkin',
    ),
    Vocab(
      id: 'v_kongtiao',
      zh: '空调',
      pinyin: 'kōngtiáo',
      pos: 'n.',
      en: 'air conditioner',
      ms: 'penghawa dingin',
      exampleZh: '空调不冷。',
      exampleEn: 'The air conditioner is not cold.',
      exampleMs: 'Penghawa dingin tidak sejuk.',
      sceneId: 'room',
    ),
    Vocab(
      id: 'v_reshui',
      zh: '热水',
      pinyin: 'rèshuǐ',
      pos: 'n.',
      en: 'hot water',
      ms: 'air panas',
      exampleZh: '热水不够热。',
      exampleEn: 'The hot water is not hot enough.',
      exampleMs: 'Air panas tidak cukup panas.',
      sceneId: 'room',
    ),
    Vocab(
      id: 'v_huanfang',
      zh: '换房',
      pinyin: 'huàn fáng',
      pos: 'v.',
      en: 'to change rooms',
      ms: 'tukar bilik',
      exampleZh: '我们帮您换房间。',
      exampleEn: 'We will change your room for you.',
      exampleMs: 'Kami akan tukar bilik anda.',
      sceneId: 'room',
    ),
    Vocab(
      id: 'v_ruzhu',
      zh: '入住',
      pinyin: 'rùzhù',
      pos: 'v.',
      en: 'to check in',
      ms: 'daftar masuk',
      exampleZh: '欢迎入住。',
      exampleEn: 'Welcome, please check in.',
      exampleMs: 'Selamat datang, sila daftar masuk.',
      sceneId: 'homestay',
    ),
    Vocab(
      id: 'v_mima',
      zh: '密码',
      pinyin: 'mìmǎ',
      pos: 'n.',
      en: 'password',
      ms: 'kata laluan',
      exampleZh: 'Wi-Fi 密码在桌上。',
      exampleEn: 'The Wi-Fi password is on the table.',
      exampleMs: 'Kata laluan Wi-Fi ada di atas meja.',
      sceneId: 'homestay',
    ),
    Vocab(
      id: 'v_fujin',
      zh: '附近',
      pinyin: 'fùjìn',
      pos: 'n.',
      en: 'nearby',
      ms: 'berhampiran',
      exampleZh: '附近有一家早餐店。',
      exampleEn: 'There is a breakfast shop nearby.',
      exampleMs: 'Ada kedai sarapan berhampiran.',
      sceneId: 'homestay',
    ),
    Vocab(
      id: 'v_xingcheng',
      zh: '行程',
      pinyin: 'xíngchéng',
      pos: 'n.',
      en: 'itinerary',
      ms: 'jadual perjalanan',
      exampleZh: '这是三天的行程。',
      exampleEn: 'This is the three-day itinerary.',
      exampleMs: 'Ini jadual tiga hari.',
      sceneId: 'itinerary',
    ),
    Vocab(
      id: 'v_jihe',
      zh: '集合',
      pinyin: 'jíhé',
      pos: 'v.',
      en: 'to gather, to meet up',
      ms: 'berkumpul',
      exampleZh: '八点在大堂集合。',
      exampleEn: 'We meet in the lobby at eight.',
      exampleMs: 'Berkumpul di lobi pukul lapan.',
      sceneId: 'itinerary',
    ),
    Vocab(
      id: 'v_qingkuang',
      zh: '情况',
      pinyin: 'qíngkuàng',
      pos: 'n.',
      en: 'situation',
      ms: 'keadaan',
      exampleZh: '下午再看情况。',
      exampleEn: 'We will see how it goes in the afternoon.',
      exampleMs: 'Kita lihat keadaan petang nanti.',
      sceneId: 'itinerary',
    ),
    Vocab(
      id: 'v_tuishui',
      zh: '退税',
      pinyin: 'tuìshuì',
      pos: 'v./n.',
      en: 'tax refund',
      ms: 'bayar balik cukai',
      exampleZh: '满三百马币可以退税。',
      exampleEn: 'You can claim a refund from 300 ringgit.',
      exampleMs: 'Boleh tuntut bayar balik cukai mulai 300 ringgit.',
      sceneId: 'dutyfree',
    ),
    Vocab(
      id: 'v_shouju',
      zh: '收据',
      pinyin: 'shōujù',
      pos: 'n.',
      en: 'receipt',
      ms: 'resit',
      exampleZh: '请保留收据。',
      exampleEn: 'Please keep the receipt.',
      exampleMs: 'Sila simpan resit.',
      sceneId: 'dutyfree',
    ),
    Vocab(
      id: 'v_guitai',
      zh: '柜台',
      pinyin: 'guìtái',
      pos: 'n.',
      en: 'counter',
      ms: 'kaunter',
      exampleZh: '退税柜台在机场。',
      exampleEn: 'The refund counter is at the airport.',
      exampleMs: 'Kaunter bayar balik cukai di lapangan terbang.',
      sceneId: 'dutyfree',
    ),
  ];

  // -------------------------------------------------------------------------
  // 小测题库（20 题，11 个场景每个至少 1 题）
  // -------------------------------------------------------------------------
  static const List<QuizQuestion> questions = <QuizQuestion>[
    QuizQuestion(
      id: 'q01',
      sceneId: 'georgetown',
      prompt: '游客问「这里为什么这么有名？」，最合适的回答是：',
      promptSub: 'The visitor asks why the place is famous.',
      options: <String>['这里没有名字。', '这里有很多壁画。', '我不知道。', '请你自己看。'],
      answerIndex: 1,
      explain: '先给原因（有很多壁画），再补细节（最有名的那一幅）。',
    ),
    QuizQuestion(
      id: 'q02',
      sceneId: 'georgetown',
      prompt: '游客问「可以拍照吗？」，既要同意又要提醒安全：',
      promptSub: 'Agree, and add a safety reminder.',
      options: <String>['不可以拍照。', '你问别人吧。', '可以，不过请小心车辆。', '拍照要付钱。'],
      answerIndex: 2,
      explain: '「可以，不过……」是委婉的许可 + 条件。',
    ),
    QuizQuestion(
      id: 'q03',
      sceneId: 'georgetown',
      prompt: '我们在这里____十五分钟。',
      promptSub: 'We will ____ here for fifteen minutes.',
      options: <String>['停留', '停止', '住下', '坐着'],
      answerIndex: 0,
      explain: '「停留」表示短暂停下；「停止」是彻底停下。',
    ),
    QuizQuestion(
      id: 'q04',
      sceneId: 'melaka',
      prompt: '介绍年代，下面哪一句最自然？',
      promptSub: 'Which sentence states the period most naturally?',
      options: <String>[
        '马六甲六百年前港口重要是。',
        '马六甲是港口六百年。',
        '港口马六甲六百年。',
        '马六甲在六百年前是重要的港口。',
      ],
      answerIndex: 3,
      explain: '中文用「在……（时间）是……」把时间和身份连起来。',
    ),
    QuizQuestion(
      id: 'q05',
      sceneId: 'melaka',
      prompt: '游客指着红色建筑问「那是什么？」，回答：',
      promptSub: 'The visitor points at a red building.',
      options: <String>['红的。', '那是荷兰红屋。', '在那边。', '教堂很大。'],
      answerIndex: 1,
      explain: '先给名称，再补年代与用途（十八世纪建的，现在是博物馆）。',
    ),
    QuizQuestion(
      id: 'q06',
      sceneId: 'melaka',
      prompt: '「香料」的正确拼音是：',
      promptSub: 'Choose the correct pinyin for 香料.',
      options: <String>['xiàngliào', 'shāngliào', 'xiāngliào', 'xiāngliáo'],
      answerIndex: 2,
      explain: '香 xiāng（一声）+ 料 liào（四声）。',
    ),
    QuizQuestion(
      id: 'q07',
      sceneId: 'klcc',
      prompt: '空中走廊____买票。',
      promptSub: 'The skybridge ____ a ticket bought in advance.',
      options: <String>['需要以后', '需要提前', '需要马上', '需要不用'],
      answerIndex: 1,
      explain: '「提前」= in advance，是文旅场景中最高频的时间副词之一。',
    ),
    QuizQuestion(
      id: 'q08',
      sceneId: 'klcc',
      prompt: '游客问「晚上几点亮灯？」，回答：',
      promptSub: 'What time do the lights come on?',
      options: <String>['灯很亮。', '晚上很漂亮。', '大概七点半。', '是的。'],
      answerIndex: 2,
      explain: '问时间就给时间，必要时加「大概」表示不确定。',
    ),
    QuizQuestion(
      id: 'q09',
      sceneId: 'batu',
      prompt: '参观寺庙时，下面哪句提醒是合适的？',
      promptSub: 'Which reminder is appropriate at a temple?',
      options: <String>['可以穿鞋进去。', '可以在庙里吃东西。', '进庙要脱鞋。', '可以大声说话。'],
      answerIndex: 2,
      explain: '「要 + 动词」表示规定，简短清楚。',
    ),
    QuizQuestion(
      id: 'q10',
      sceneId: 'batu',
      prompt: '台阶有两百七十二级，你应该提醒游客：',
      promptSub: '272 steps — what do you say?',
      options: <String>['请跑上去。', '请慢慢走。', '请跳上去。', '请坐电梯。'],
      answerIndex: 1,
      explain: '「请慢慢走」既关心体力，也隐含安全提醒。',
    ),
    QuizQuestion(
      id: 'q11',
      sceneId: 'nasi',
      prompt: '游客第一次来，问你推荐什么，最合适的回答是：',
      promptSub: 'A first-time visitor asks for a recommendation.',
      options: <String>['椰浆饭不好吃。', '你自己选。', '这里没有饭。', '第一次来，我推荐椰浆饭。'],
      answerIndex: 3,
      explain: '推荐时给出理由（第一次来 / 有本地味道）更有说服力。',
    ),
    QuizQuestion(
      id: 'q12',
      sceneId: 'nasi',
      prompt: '游客问「辣吗？」，回答：',
      promptSub: 'Is it spicy?',
      options: <String>['不辣，一点都不辣。', '有一点辣，可以少放酱。', '辣的，不能吃。', '我不知道。'],
      answerIndex: 1,
      explain: '先如实说明「有一点辣」，再给解决方案「少放酱」。',
    ),
    QuizQuestion(
      id: 'q13',
      sceneId: 'teh',
      prompt: '客人说「冰的，少糖」，你复述确认：',
      promptSub: 'Repeat the order to confirm.',
      options: <String>['好的，热拉茶多糖。', '好的，不要茶。', '好的，冰拉茶少糖。', '好的，两杯。'],
      answerIndex: 2,
      explain: '复述订单能显著降低出错率，尤其是饮品店高峰时段。',
    ),
    QuizQuestion(
      id: 'q14',
      sceneId: 'checkin',
      prompt: '为客人办理入住，你需要：',
      promptSub: 'To check a guest in, you need to:',
      options: <String>['请付现金。', '请出示护照。', '请写作文。', '请明天再来。'],
      answerIndex: 1,
      explain: '马来西亚酒店按法规需登记护照信息。',
    ),
    QuizQuestion(
      id: 'q15',
      sceneId: 'checkin',
      prompt: '解释押金，最清楚的说法是：',
      promptSub: 'Explain the deposit clearly.',
      options: <String>['押金不用付。', '押金是房费。', '押金三百马币，退房时退回。', '押金明天涨价。'],
      answerIndex: 2,
      explain: '金额 + 支付方式 + 退回时间，三件事一次说清。',
    ),
    QuizQuestion(
      id: 'q16',
      sceneId: 'room',
      prompt: '住客说「空调不冷」，你回答：',
      promptSub: 'The guest says the air conditioner is not cold.',
      options: <String>['空调很好。', '你要自己修。', '没有空调。', '不好意思，我马上请同事上去检查。'],
      answerIndex: 3,
      explain: '道歉 + 立即行动，是先安抚情绪再解决问题的标准开场。',
    ),
    QuizQuestion(
      id: 'q17',
      sceneId: 'itinerary',
      prompt: '明天出发的安排，正确说法是：',
      promptSub: 'State tomorrow’s departure plan.',
      options: <String>['八点在房间集合。', '八点在大堂集合。', '八点在机场集合。', '八点自由活动。'],
      answerIndex: 1,
      explain: '「几点 + 在哪里 + 做什么」是最不容易被误解的行程句式。',
    ),
    QuizQuestion(
      id: 'q18',
      sceneId: 'dutyfree',
      prompt: '游客问「可以退税吗？」，回答：',
      promptSub: 'Can I claim a tax refund?',
      options: <String>['任何店都可以。', '买一瓶水就可以。', '必须有会员卡。', '同一家店满三百马币可以退税。'],
      answerIndex: 3,
      explain: '退税有金额门槛，且要求在「同一家店」累计。',
    ),
    QuizQuestion(
      id: 'q19',
      sceneId: 'homestay',
      prompt: '住客问「附近有早餐店吗？」，最实用的回答是：',
      promptSub: 'The guest asks if there is a breakfast place nearby.',
      options: <String>['附近没有店。', '你自己去找。', '走路五分钟，那家店的咖椰吐司很有名。', '早餐要另外付钱。'],
      answerIndex: 2,
      explain: '先给距离（走路五分钟），再给一个具体推荐，住客才敢真的出门。',
    ),
    QuizQuestion(
      id: 'q20',
      sceneId: 'homestay',
      prompt: '住客担心「晚上回来安全吗？」，你回答：',
      promptSub: 'The guest asks whether it is safe to come back late.',
      options: <String>['这一带很安全，晚归请提前告诉我。', '这里很危险。', '晚上不要出门。', '安全问题我不清楚。'],
      answerIndex: 0,
      explain: '先给结论（很安全），再给一条可执行的提醒，而不是制造焦虑。',
    ),
  ];

  // -------------------------------------------------------------------------
  // 今日任务（首页）
  // -------------------------------------------------------------------------
  static const List<TaskItem> todayTasks = <TaskItem>[
    TaskItem(
      id: 't_vocab',
      title: '复习 12 个生词',
      meta: '生词卡 · 餐饮场景',
      minutes: 5,
      iconKey: 'cards',
    ),
    TaskItem(
      id: 't_dialogue',
      title: '完成「椰浆饭推荐」对话',
      meta: '情景课 · 第 5 课',
      minutes: 6,
      iconKey: 'chat',
    ),
    TaskItem(
      id: 't_quiz',
      title: '小测：景点讲解 3 题',
      meta: '测验 · 约 90 秒',
      minutes: 3,
      iconKey: 'quiz',
    ),
  ];

  /// 近七日学习分钟数（周一 → 周日）
  static const List<int> weeklyMinutes = <int>[18, 25, 0, 12, 30, 22, 9];

  /// 连续学习天数（演示数据）
  static const int streakDays = 12;

  /// 演示用学员
  static const String learnerName = 'Nurul Aisyah';
  static const String learnerRole = '导游 / 领队';

  // -------------------------------------------------------------------------
  // 查询辅助
  // -------------------------------------------------------------------------
  static Scene? sceneById(String id) {
    for (final Scene s in scenes) {
      if (s.id == id) {
        return s;
      }
    }
    return null;
  }

  static Role? roleById(String id) {
    for (final Role r in roles) {
      if (r.id == id) {
        return r;
      }
    }
    return null;
  }

  static Vocab? vocabById(String id) {
    for (final Vocab v in vocab) {
      if (v.id == id) {
        return v;
      }
    }
    return null;
  }

  static List<Vocab> vocabForScene(String sceneId) {
    return vocab
        .where((Vocab v) => v.sceneId == sceneId)
        .toList(growable: false);
  }

  static List<Vocab> vocabByIds(List<String> ids) {
    final List<Vocab> out = <Vocab>[];
    for (final String id in ids) {
      final Vocab? v = vocabById(id);
      if (v != null) {
        out.add(v);
      }
    }
    return out;
  }

  /// 取该场景的小测；不足 3 题时用其它场景的题补齐（题库扩展前的兜底）。
  static List<QuizQuestion> quizForScene(String sceneId, {int take = 3}) {
    final List<QuizQuestion> own =
        questions.where((QuizQuestion q) => q.sceneId == sceneId).toList();
    if (own.length >= take) {
      return own.sublist(0, take);
    }
    final List<QuizQuestion> filler =
        questions.where((QuizQuestion q) => q.sceneId != sceneId).toList();
    final List<QuizQuestion> out = <QuizQuestion>[...own];
    for (final QuizQuestion q in filler) {
      if (out.length >= take) {
        break;
      }
      out.add(q);
    }
    return out;
  }
}
