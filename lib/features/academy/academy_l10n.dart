import '../../core/app_language.dart';
import 'academy_models.dart';

/// 学院关卡的三语界面文案。
///
/// 学习目标句、拼音、关键词与备选答句始终是中文学习内容；这里只本地化
/// 标题、操作提示、关卡说明、语音挑战的发音建议等辅助文字，避免英文 /
/// 马来文界面里出现整屏中文的操作说明。
String academyUi(
  AppLanguage language, {
  required String zh,
  required String en,
  required String ms,
}) {
  switch (language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

String journeyStageKindLabel(JourneyStageKind kind, AppLanguage language) {
  switch (language) {
    case AppLanguage.zh:
      return kind.label;
    case AppLanguage.en:
      switch (kind) {
        case JourneyStageKind.listening:
          return 'Listening';
        case JourneyStageKind.vocab:
          return 'Word match';
        case JourneyStageKind.sentence:
          return 'Sentence builder';
        case JourneyStageKind.dialogue:
          return 'Role dialogue';
        case JourneyStageKind.speaking:
          return 'Voice challenge';
        case JourneyStageKind.boss:
          return 'Boss stage';
      }
    case AppLanguage.ms:
      switch (kind) {
        case JourneyStageKind.listening:
          return 'Dengar & pilih';
        case JourneyStageKind.vocab:
          return 'Padanan perkataan';
        case JourneyStageKind.sentence:
          return 'Bina ayat';
        case JourneyStageKind.dialogue:
          return 'Dialog peranan';
        case JourneyStageKind.speaking:
          return 'Cabaran bertutur';
        case JourneyStageKind.boss:
          return 'Peringkat Boss';
      }
  }
}

String journeyTrackLabel(JourneyTrack track, AppLanguage language) {
  if (language == AppLanguage.zh) {
    return track.label;
  }
  if (track == JourneyTrack.job) {
    return language == AppLanguage.en ? 'Job track' : 'Laluan kerja';
  }
  return language == AppLanguage.en ? 'Places track' : 'Laluan destinasi';
}

String journeyStageKindHint(JourneyStageKind kind, AppLanguage language) {
  switch (language) {
    case AppLanguage.zh:
      return kind.hint;
    case AppLanguage.en:
      switch (kind) {
        case JourneyStageKind.listening:
          return 'Listen once, choose the best meaning';
        case JourneyStageKind.vocab:
          return 'Match each word with its meaning';
        case JourneyStageKind.sentence:
          return 'Put the chunks in the right order';
        case JourneyStageKind.dialogue:
          return 'Choose the reply that fits the guest';
        case JourneyStageKind.speaking:
          return 'Say the whole line, play it back and refine';
        case JourneyStageKind.boss:
          return 'Handle each urgent request and stay calm';
      }
    case AppLanguage.ms:
      switch (kind) {
        case JourneyStageKind.listening:
          return 'Dengar sekali, pilih maksud terbaik';
        case JourneyStageKind.vocab:
          return 'Padankan perkataan dengan maksudnya';
        case JourneyStageKind.sentence:
          return 'Susun serpihan mengikut urutan';
        case JourneyStageKind.dialogue:
          return 'Pilih jawapan yang sesuai untuk tetamu';
        case JourneyStageKind.speaking:
          return 'Sebut ayat penuh, dengar semula dan perbaiki';
        case JourneyStageKind.boss:
          return 'Tangani setiap permintaan mendesak dengan tenang';
      }
  }
}

const Map<String, String> _nodeTitlesEn = <String, String>{
  'job.pickup': 'Airport pickup',
  'job.checkin': 'Hotel check-in',
  'job.dining': 'Dining service',
  'job.guide': 'Attraction guiding',
  'job.shopping': 'Shopping & payment',
  'job.transport': 'Transport directions',
  'job.complaint': 'Handling complaints',
  'job.emergency': 'Emergency help',
  'place.kl': 'Kuala Lumpur',
  'place.penang': 'Penang',
  'place.melaka': 'Melaka',
  'place.sabah': 'Sabah',
  'place.sarawak': 'Sarawak',
};

const Map<String, String> _nodeTitlesMs = <String, String>{
  'job.pickup': 'Jemputan lapangan terbang',
  'job.checkin': 'Daftar masuk hotel',
  'job.dining': 'Perkhidmatan makan',
  'job.guide': 'Pemanduan tarikan',
  'job.shopping': 'Membeli-belah & bayaran',
  'job.transport': 'Arah pengangkutan',
  'job.complaint': 'Menangani aduan',
  'job.emergency': 'Bantuan kecemasan',
  'place.kl': 'Kuala Lumpur',
  'place.penang': 'Pulau Pinang',
  'place.melaka': 'Melaka',
  'place.sabah': 'Sabah',
  'place.sarawak': 'Sarawak',
};

String journeyNodeTitle(JourneyNode node, AppLanguage language) {
  switch (language) {
    case AppLanguage.zh:
      return node.title;
    case AppLanguage.en:
      return _nodeTitlesEn[node.id] ?? node.title;
    case AppLanguage.ms:
      return _nodeTitlesMs[node.id] ?? node.title;
  }
}

String journeyStageTitle(JourneyStage stage, AppLanguage language) {
  if (language == AppLanguage.zh) {
    return stage.title;
  }
  // 关卡小标题在数据里多数就是“语音挑战 / 听辨门…”等类型名；类型标题
  // 已完整本地化。Boss 关主题标题含中文课题，外文界面用类型名避免混排。
  return journeyStageKindLabel(stage.kind, language);
}

String journeyStagePrompt(JourneyStage stage, AppLanguage language) {
  if (language == AppLanguage.zh) {
    return stage.prompt;
  }
  final _SpeechCopy? copy = _speakingCopy[stage.id];
  if (stage.kind == JourneyStageKind.speaking && copy != null) {
    return language == AppLanguage.en ? copy.promptEn : copy.promptMs;
  }
  switch (stage.kind) {
    case JourneyStageKind.listening:
      return language == AppLanguage.en
          ? 'Listen once, then choose the best answer.'
          : 'Dengar sekali, kemudian pilih jawapan terbaik.';
    case JourneyStageKind.vocab:
      return language == AppLanguage.en
          ? 'Match each Chinese word with its meaning.'
          : 'Padankan setiap perkataan Cina dengan maksudnya.';
    case JourneyStageKind.sentence:
      return language == AppLanguage.en
          ? 'Tap the chunks in order to build a sentence.'
          : 'Ketik serpihan mengikut urutan untuk membina ayat.';
    case JourneyStageKind.dialogue:
      return language == AppLanguage.en
          ? "Read the guest's line and choose the best reply."
          : 'Baca ayat tetamu dan pilih jawapan terbaik.';
    case JourneyStageKind.boss:
      return language == AppLanguage.en
          ? 'Handle each request in turn without losing your courtesy.'
          : 'Tangani setiap permintaan satu demi satu dengan sopan.';
    case JourneyStageKind.speaking:
      return language == AppLanguage.en
          ? 'Say this sentence clearly in a natural, friendly tone.'
          : 'Sebut ayat ini dengan jelas dalam nada semula jadi dan mesra.';
  }
}

String journeySpeakingTip(
  JourneyStage stage,
  SpeakingTask task,
  AppLanguage language,
) {
  if (language == AppLanguage.zh) {
    return task.tip;
  }
  final _SpeechCopy? copy = _speakingCopy[stage.id];
  if (copy != null) {
    return language == AppLanguage.en ? copy.tipEn : copy.tipMs;
  }
  return language == AppLanguage.en
      ? 'Keep the key words clear and pause briefly between phrases.'
      : 'Pastikan kata kunci jelas dan berhenti sekejap antara frasa.';
}

// ---------------------------------------------------------------------------
// 更多练法 / 情景课辅助标签
//
// 这里只翻译「界面标签、操作说明与反馈标题」；中文句子、选项和解析仍是
// 学习者要练的内容，保持中文原文，避免英文界面把学习材料一并替换掉。
// ---------------------------------------------------------------------------

String _pickLang(AppLanguage language, String zh, String en, String ms) {
  switch (language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

String reviewCategoryLabel(ReviewCategory category, AppLanguage language) {
  switch (category) {
    case ReviewCategory.vocabulary:
      return _pickLang(language, '词汇', 'Vocabulary', 'Kosa kata');
    case ReviewCategory.sentence:
      return _pickLang(language, '句型', 'Sentence patterns', 'Corak ayat');
    case ReviewCategory.pronunciation:
      return _pickLang(language, '发音', 'Pronunciation', 'Sebutan');
    case ReviewCategory.culture:
      return _pickLang(language, '文化', 'Culture', 'Budaya');
    case ReviewCategory.emergency:
      return _pickLang(language, '应急', 'Emergencies', 'Kecemasan');
  }
}

String rolePlayDimensionLabel(
  RolePlayDimension dimension,
  AppLanguage language,
) {
  switch (dimension) {
    case RolePlayDimension.information:
      return _pickLang(
        language,
        '信息完整',
        'Complete information',
        'Maklumat lengkap',
      );
    case RolePlayDimension.grammar:
      return _pickLang(
        language,
        '语法用词',
        'Grammar & wording',
        'Tatabahasa & pilihan kata',
      );
    case RolePlayDimension.politeness:
      return _pickLang(
        language,
        '礼貌得体',
        'Polite & appropriate',
        'Sopan & sesuai',
      );
    case RolePlayDimension.coherence:
      return _pickLang(
        language,
        '流利连贯',
        'Fluent & coherent',
        'Lancar & koheren',
      );
    case RolePlayDimension.culture:
      return _pickLang(
        language,
        '跨文化意识',
        'Cross-cultural awareness',
        'Kesedaran rentas budaya',
      );
  }
}

const Map<String, (String, String, String)> _rolePlaySceneLabels =
    <String, (String, String, String)>{
  '机场接机': ('机场接机', 'Airport pickup', 'Jemputan lapangan terbang'),
  '酒店入住': ('酒店入住', 'Hotel check-in', 'Daftar masuk hotel'),
  '餐厅点餐': ('餐厅点餐', 'Restaurant ordering', 'Pesanan restoran'),
  '景点讲解': ('景点讲解', 'Attraction guiding', 'Pemanduan tarikan'),
  '购物支付': ('购物支付', 'Shopping & payment', 'Membeli-belah & pembayaran'),
  '送机交通': (
    '送机交通',
    'Airport transfer',
    'Pemindahan ke lapangan terbang',
  ),
};

const Map<String, (String, String, String)> _rolePlayTouristLabels =
    <String, (String, String, String)>{
  '老年团': ('老年团', 'Senior group', 'Kumpulan warga emas'),
  '亲子团': ('亲子团', 'Family group', 'Kumpulan keluarga'),
  '商务团': ('商务团', 'Business group', 'Kumpulan perniagaan'),
  '自由行': ('自由行', 'Independent travellers', 'Pelancong bebas'),
  '摄影团': ('摄影团', 'Photography group', 'Kumpulan fotografi'),
};

const Map<String, (String, String, String)> _rolePlayIncidentLabels =
    <String, (String, String, String)>{
  '行李丢失': ('行李丢失', 'Lost luggage', 'Bagasi hilang'),
  '支付失败': ('支付失败', 'Payment failed', 'Pembayaran gagal'),
  '饮食禁忌': ('饮食禁忌', 'Dietary restriction', 'Pantang makan'),
  '天气变化': ('天气变化', 'Weather change', 'Perubahan cuaca'),
  '游客迷路': ('游客迷路', 'Lost visitor', 'Pelawat tersesat'),
  '游客投诉': ('游客投诉', 'Visitor complaint', 'Aduan pelawat'),
};

const Map<String, (String, String, String)> _rolePlayMissionTitles =
    <String, (String, String, String)>{
  'rp.pickup.luggage': ('行李不见了', 'Luggage missing', 'Bagasi hilang'),
  'rp.checkin.payment': (
    '老人家的卡刷不了',
    'The card won’t go through',
    'Kad tidak dapat diproses',
  ),
  'rp.dining.allergy': (
    '孩子对花生过敏',
    'Child allergic to peanuts',
    'Kanak-kanak alah kepada kacang',
  ),
  'rp.guide.weather': (
    '下雨了，照片怎么拍',
    'Rain at the photo stop',
    'Hujan di tempat bergambar',
  ),
  'rp.shopping.lost': (
    '老街里走散了',
    'Lost in the old streets',
    'Tersesat di jalan lama',
  ),
  'rp.transit.complaint': (
    '送机车迟到了',
    'Airport transfer is late',
    'Kenderaan ke lapangan terbang lewat',
  ),
};

const Map<String, (String, String, String)> _rolePlayMissionSummaries =
    <String, (String, String, String)>{
  'rp.pickup.luggage': (
    '周总明天要见客户，装着会议资料的行李箱却迟迟没有出来。',
    'Mr Zhou needs the meeting files in his suitcase for a client meeting tomorrow, but the suitcase still has not arrived.',
    'Encik Zhou perlu fail mesyuarat dalam beg pakaiannya untuk mesyuarat pelanggan esok, tetapi beg itu masih belum tiba.',
  ),
  'rp.checkin.payment': (
    '李阿姨和家人来槟城旅行，入住时银行卡却怎么也刷不过。',
    'Auntie Li and her family are visiting Penang, but her bank card will not go through at check-in.',
    'Mak Cik Li dan keluarganya melawat Pulau Pinang, tetapi kad banknya tidak dapat diproses semasa daftar masuk.',
  ),
  'rp.dining.allergy': (
    '王女士带着六岁的女儿来吃饭，孩子对花生严重过敏。',
    'Ms Wang is dining with her six-year-old daughter, who is severely allergic to peanuts.',
    'Puan Wang makan bersama anak perempuannya yang berusia enam tahun dan sangat alah kepada kacang tanah.',
  ),
  'rp.guide.weather': (
    '陈先生一行带着三脚架，刚到观景点就下起大雨。',
    'Mr Chen’s group brought their tripods, but heavy rain starts as soon as they reach the viewpoint.',
    'Kumpulan Encik Chen membawa tripod, tetapi hujan lebat mula turun sebaik sahaja mereka tiba di tempat pemandangan.',
  ),
  'rp.shopping.lost': (
    '小林和同伴在乔治市老街走散，手机快没电了，还带着两人的购物小票。',
    'Xiao Lin and her friend lose each other in George Town’s old streets; her phone is nearly flat and she is carrying both shopping receipts.',
    'Xiao Lin dan rakannya terpisah di jalan lama George Town; telefonnya hampir kehabisan bateri dan dia membawa resit belian mereka berdua.',
  ),
  'rp.transit.complaint': (
    '张伯伯所在的老年团在酒店门口等了二十分钟，送机车才到，离起飞时间越来越近。',
    'Uncle Zhang’s senior group has waited 20 minutes outside the hotel for the airport transfer, and departure time is getting closer.',
    'Kumpulan warga emas Pak Cik Zhang telah menunggu 20 minit di luar hotel untuk pemindahan ke lapangan terbang, dan masa berlepas semakin dekat.',
  ),
};

const Map<String, (String, String, String)> _rolePlayGuestNames =
    <String, (String, String, String)>{
  'rp.pickup.luggage': ('周总', 'Mr Zhou', 'Encik Zhou'),
  'rp.checkin.payment': ('李阿姨', 'Auntie Li', 'Mak Cik Li'),
  'rp.dining.allergy': (
    '王女士和小雨',
    'Ms Wang and Xiaoyu',
    'Puan Wang dan Xiaoyu',
  ),
  'rp.guide.weather': ('陈先生', 'Mr Chen', 'Encik Chen'),
  'rp.shopping.lost': ('小林', 'Xiao Lin', 'Xiao Lin'),
  'rp.transit.complaint': ('张伯伯', 'Uncle Zhang', 'Pak Cik Zhang'),
};

String _fromTriple(
  (String, String, String)? row,
  AppLanguage language,
  String fallback,
) {
  if (row == null) {
    return fallback;
  }
  return _pickLang(language, row.$1, row.$2, row.$3);
}

String rolePlaySceneLabel(String scene, AppLanguage language) =>
    _fromTriple(_rolePlaySceneLabels[scene], language, scene);

String rolePlayTouristTypeLabel(String type, AppLanguage language) =>
    _fromTriple(_rolePlayTouristLabels[type], language, type);

String rolePlayIncidentLabel(String incident, AppLanguage language) =>
    _fromTriple(_rolePlayIncidentLabels[incident], language, incident);

String rolePlayMissionTitle(RolePlayMission mission, AppLanguage language) =>
    _fromTriple(_rolePlayMissionTitles[mission.id], language, mission.title);

String rolePlayMissionSummary(RolePlayMission mission, AppLanguage language) =>
    _fromTriple(
      _rolePlayMissionSummaries[mission.id],
      language,
      mission.summary,
    );

String rolePlayGuestName(RolePlayMission mission, AppLanguage language) =>
    _fromTriple(_rolePlayGuestNames[mission.id], language, mission.guestName);

const Map<String, (String, String, String)> _cultureCategoryLabels =
    <String, (String, String, String)>{
  '称呼与礼貌': ('称呼与礼貌', 'Names & courtesy', 'Sapaan & kesopanan'),
  '游客习惯': ('游客习惯', 'Visitor habits', 'Tabiat pelawat'),
  '宗教与饮食': ('宗教与饮食', 'Religion & food', 'Agama & makanan'),
  '本地礼仪': ('本地礼仪', 'Local etiquette', 'Adat tempatan'),
  '常见误解': ('常见误解', 'Common misunderstandings', 'Salah faham biasa'),
};

const Map<String, (String, String, String)> _cultureKindLabels =
    <String, (String, String, String)>{
  '文化判断': ('文化判断', 'Culture check', 'Semakan budaya'),
  '情景选择': ('情景选择', 'Scenario choice', 'Pilihan senario'),
  '错误示范纠偏': ('错误示范纠偏', 'Fix the misstep', 'Betulkan kesilapan'),
};

String cultureCategoryLabel(String category, AppLanguage language) =>
    _fromTriple(_cultureCategoryLabels[category], language, category);

String cultureKindLabel(String kind, AppLanguage language) =>
    _fromTriple(_cultureKindLabels[kind], language, kind);

const Map<String, (String, String)> _badgeTitleEnMs =
    <String, (String, String)>{
  'first_step': ('First departure', 'Perjalanan pertama'),
  'pickup_pro': ('Airport pickup pro', 'Pakar jemputan lapangan terbang'),
  'culture_envoy': ('Culture envoy', 'Duta budaya'),
  'roleplay_star': ('Held the floor', 'Kawal situasi'),
  'review_star': ('Review star', 'Bintang ulang kaji'),
  'streak_three': ('Three-day streak', 'Rentetan tiga hari'),
  'daily_all': ('All-rounder today', 'Serba lengkap hari ini'),
  'job_line': ('Job-track champion', 'Juara laluan kerja'),
  'place_line': ('Across the region', 'Jelajah Nusantara'),
};

const Map<String, (String, String)> _badgeDescriptionEnMs =
    <String, (String, String)>{
  'first_step': (
    'Clear any job-track stop',
    'Selesaikan mana-mana perhentian laluan kerja',
  ),
  'pickup_pro': (
    'Earn 8 or more stars at Airport pickup',
    'Dapatkan 8 bintang atau lebih di Jemputan lapangan terbang',
  ),
  'culture_envoy': (
    'Answer 3 Culture Bridge questions correctly',
    'Jawab 3 soalan Titian budaya dengan betul',
  ),
  'roleplay_star': (
    'Finish one Visitors are here role-play',
    'Selesaikan satu main peranan Tetamu tiba',
  ),
  'review_star': (
    'Finish one Review queue session',
    'Selesaikan satu sesi Ulang kaji',
  ),
  'streak_three': (
    'Study for 3 days in a row',
    'Belajar 3 hari berturut-turut',
  ),
  'daily_all': (
    'Complete all three of Ayou’s daily check-ins in one day',
    'Selesaikan ketiga-tiga daftar harian Ayou dalam sehari',
  ),
  'job_line': (
    'Clear all 8 job-track stops',
    'Selesaikan semua 8 perhentian laluan kerja',
  ),
  'place_line': (
    'Clear all 5 destination stops',
    'Selesaikan semua 5 perhentian destinasi',
  ),
};

String academyBadgeTitle(AcademyBadge badge, AppLanguage language) {
  final (String, String)? row = _badgeTitleEnMs[badge.id];
  if (row == null) {
    return badge.title;
  }
  return _pickLang(language, badge.title, row.$1, row.$2);
}

String academyBadgeDescription(AcademyBadge badge, AppLanguage language) {
  final (String, String)? row = _badgeDescriptionEnMs[badge.id];
  if (row == null) {
    return badge.description;
  }
  return _pickLang(language, badge.description, row.$1, row.$2);
}

class _SpeechCopy {
  const _SpeechCopy({
    required this.promptEn,
    required this.promptMs,
    required this.tipEn,
    required this.tipMs,
  });

  final String promptEn;
  final String promptMs;
  final String tipEn;
  final String tipMs;
}

const Map<String, _SpeechCopy> _speakingCopy = <String, _SpeechCopy>{
  'job.pickup.speaking': _SpeechCopy(
    promptEn: 'Say the line clearly and warmly as if welcoming a guest.',
    promptMs: 'Sebut ayat ini dengan jelas dan mesra seperti menyambut tetamu.',
    tipEn:
        'Link the words in 「欢迎来到」 naturally; raise your pitch slightly on 「王先生」 to sound polite and inviting.',
    tipMs:
        'Sebut 「欢迎来到」 dengan lancar; naikkan sedikit nada pada 「王先生」 supaya kedengaran sopan dan mesra.',
  ),
  'job.checkin.speaking': _SpeechCopy(
    promptEn: 'Use a front-desk tone and say this sentence clearly.',
    promptMs: 'Gunakan nada penyambut tetamu dan sebut ayat ini dengan jelas.',
    tipEn:
        "Keep 「欢迎光临」 light and upbeat; don't swallow the 「请」 in 「请出示」—that's what makes it polite.",
    tipMs:
        'Sebut 「欢迎光临」 dengan ringan dan ceria; jangan telan 「请」 dalam 「请出示」—itulah yang menjadikannya sopan.',
  ),
  'job.dining.speaking': _SpeechCopy(
    promptEn: "Recommend today's dish to the guest in a warm, clear tone.",
    promptMs:
        'Cadangkan hidangan istimewa hari ini dengan nada mesra dan jelas.',
    tipEn: 'Stress 「特」 in 「特色菜」; let the question rise gently at the end.',
    tipMs: 'Tekankan 「特」 dalam 「特色菜」; naikkan nada soalan sedikit di hujung.',
  ),
  'job.guide.speaking': _SpeechCopy(
    promptEn:
        'Introduce the red building steadily and vividly, as if standing in front of it.',
    promptMs:
        'Perkenalkan bangunan merah ini dengan tenang dan jelas, seolah-olah berdiri di hadapannya.',
    tipEn:
        'Articulate 「十七世纪」 clearly; pause briefly between sentences so visitors can follow.',
    tipMs:
        'Sebut 「十七世纪」 dengan jelas; berhenti seketika antara ayat supaya pelawat dapat mengikuti.',
  ),
  'job.shopping.speaking': _SpeechCopy(
    promptEn: "Recommend today's offer in a friendly shop-assistant tone.",
    promptMs: 'Cadangkan tawaran hari ini dengan nada mesra seperti jurujual.',
    tipEn:
        'Say 「话」 in 「喜欢的话」 lightly; take your time—give the guest room to think.',
    tipMs:
        'Sebut 「话」 dalam 「喜欢的话」 dengan ringan; jangan tergesa-gesa—beri tetamu masa berfikir.',
  ),
  'job.transport.speaking': _SpeechCopy(
    promptEn:
        'Remind the guest to fasten the seat belt and tell them how long the ride takes.',
    promptMs:
        'Ingatkan tetamu memasang tali pinggang keledar dan beritahu anggaran tempoh perjalanan.',
    tipEn:
        'Link 「系好」; pause slightly between 「二十」 and 「分钟」 when giving the time.',
    tipMs:
        'Sebut 「系好」 dengan lancar; berhenti sedikit antara 「二十」 dan 「分钟」 semasa menyebut masa.',
  ),
  'job.complaint.speaking': _SpeechCopy(
    promptEn: 'Say this complaint response in a sincere, steady tone.',
    promptMs: 'Ucapkan jawapan aduan ini dengan nada ikhlas dan tenang.',
    tipEn:
        'Lower and slow your voice on 「非常抱歉」; don\'t interrupt—let the guest feel truly heard.',
    tipMs:
        'Perlahankan dan rendahkan suara pada 「非常抱歉」; jangan memotong—pastikan tetamu rasa didengari.',
  ),
  'job.emergency.speaking': _SpeechCopy(
    promptEn: 'Give this safety reminder clearly and firmly.',
    promptMs: 'Berikan peringatan keselamatan ini dengan jelas dan tegas.',
    tipEn:
        'Slow down slightly; make 「马上」 and the phone number especially clear.',
    tipMs:
        'Perlahankan sedikit; sebut 「马上」 dan nombor telefon dengan sangat jelas.',
  ),
  'place.kl.speaking': _SpeechCopy(
    promptEn: 'Introduce the city to a first-time visitor to Kuala Lumpur.',
    promptMs:
        'Perkenalkan bandar ini kepada pelawat yang pertama kali ke Kuala Lumpur.',
    tipEn:
        'Link the three characters in 「双峰塔」; pause briefly when mentioning the two places.',
    tipMs:
        'Sebut tiga aksara 「双峰塔」 dengan rapat; berhenti sebentar semasa menyebut dua tempat itu.',
  ),
  'place.penang.speaking': _SpeechCopy(
    promptEn: "Introduce Penang's mural street to a visitor.",
    promptMs: 'Perkenalkan jalan mural di Pulau Pinang kepada pelawat.',
    tipEn:
        'Read 「趣」 as qù in 「很有趣」, not qǜ; let the sentence settle naturally at the end.',
    tipMs:
        'Sebut 「趣」 sebagai qù dalam 「很有趣」, bukan qǜ; akhiri ayat dengan nada semula jadi.',
  ),
  'place.melaka.speaking': _SpeechCopy(
    promptEn: "Introduce Melaka's history and culture in about 20 seconds.",
    promptMs: 'Perkenalkan sejarah dan budaya Melaka dalam kira-kira 20 saat.',
    tipEn:
        'Link the four characters in 「历史悠久」; pause between the two sentences to make the history clearer.',
    tipMs:
        'Sebut empat aksara 「历史悠久」 dengan rapat; berhenti antara dua ayat untuk menjelaskan sejarah.',
  ),
  'place.sabah.speaking': _SpeechCopy(
    promptEn: "Introduce Sabah's islands and rainforest to a visitor.",
    promptMs: 'Perkenalkan pulau dan hutan hujan Sabah kepada pelawat.',
    tipEn:
        'The place name is long—practise 「丹绒亚路」 first, then say the full sentence; pause to contrast morning and evening.',
    tipMs:
        'Nama tempatnya panjang—latih 「丹绒亚路」 dahulu, kemudian sebut ayat penuh; berhenti untuk membezakan pagi dan petang.',
  ),
  'place.sarawak.speaking': _SpeechCopy(
    promptEn: "Introduce Sarawak's travel highlights in a short paragraph.",
    promptMs:
        'Perkenalkan tarikan pelancongan Sarawak dalam satu perenggan pendek.',
    tipEn:
        'Say 「位于」 steadily; keep an even pause between the three parallel nouns.',
    tipMs:
        'Sebut 「位于」 dengan stabil; berikan jeda yang sekata antara tiga kata nama selari.',
  ),
};
