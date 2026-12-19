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
