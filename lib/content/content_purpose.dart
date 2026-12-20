import 'package:flutter/widgets.dart';

import '../core/app_language.dart';
import '../core/app_scope.dart';
import 'content_models.dart';

/// 内容层三语标题：按当前界面语言取用，缺失译文回退到已有译文或中文。
String localizedContentText(L10n text, AppLanguage language) {
  switch (language) {
    case AppLanguage.zh:
      return text.zh;
    case AppLanguage.en:
      return text.en.isNotEmpty
          ? text.en
          : (text.ms.isNotEmpty ? text.ms : text.zh);
    case AppLanguage.ms:
      return text.ms.isNotEmpty
          ? text.ms
          : (text.en.isNotEmpty ? text.en : text.zh);
  }
}

String localizedSceneTitle(DialogueScene scene, AppLanguage language) =>
    localizedContentText(scene.title, language);

/// 每个情景话题的三语名称：列表、标签与用途说明共用，避免多处 switch 漂移。
String sceneTopicName(String topic, AppLanguage language) {
  final (String zh, String en, String ms) = switch (topic) {
    'directions' => ('问路', 'Asking directions', 'Arah tuju'),
    'payment' => ('付款', 'Payment', 'Pembayaran'),
    'time' => ('时间', 'Time', 'Masa'),
    'food' => ('点餐', 'Ordering food', 'Memesan makanan'),
    'checkin' => ('前台入住', 'Hotel check-in', 'Daftar masuk hotel'),
    'room' => ('客房服务', 'Housekeeping', 'Perkhidmatan bilik'),
    'dining' => ('餐厅点单', 'Restaurant orders', 'Pesanan restoran'),
    'shopping' => ('免税购物', 'Duty-free shopping', 'Membeli-belah bebas cukai'),
    'pickup' => ('导游接机', 'Airport pickup', 'Jemputan lapangan terbang'),
    'taxi' => ('打车出行', 'Taxis', 'Teksi'),
    'clinic' => ('就医买药', 'Clinic and pharmacy', 'Klinik dan farmasi'),
    'bank' => ('银行换汇', 'Money exchange', 'Pertukaran wang'),
    'luggage' => ('行李寄存', 'Luggage storage', 'Simpanan bagasi'),
    'ticket' => ('门票票务', 'Tickets and admission', 'Tiket dan kemasukan'),
    'tour' => ('行程调整', 'Itinerary changes', 'Perubahan jadual'),
    'facilities' => ('设施介绍', 'Hotel facilities', 'Kemudahan hotel'),
    'laundry' => ('洗衣服务', 'Laundry service', 'Perkhidmatan dobi'),
    'maintenance' => ('维修报修', 'Room maintenance', 'Penyelenggaraan bilik'),
    'recommend' => ('菜品推荐', 'Dish recommendations', 'Cadangan hidangan'),
    'allergy' => ('过敏忌口', 'Allergies and dietary needs', 'Alahan dan pantang makan'),
    'bargain' => ('议价折扣', 'Discounts and bargaining', 'Tawar-menawar dan diskaun'),
    'refund' => ('退换退款', 'Returns and refunds', 'Pemulangan dan bayaran balik'),
    'lost' => ('失物招领', 'Lost and found', 'Barang hilang'),
    'weather' => ('天气出行', 'Weather and travel', 'Cuaca dan perjalanan'),
    _ => (topic, topic, topic),
  };
  switch (language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

String _tri(BuildContext context, String zh, String en, String ms) {
  switch (context.language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

/// 情景对话卡的用途小字：不是剧情简介，而是说明练什么、能带走什么。
String dialoguePurpose(BuildContext context, DialogueScene scene) {
  final String topic = sceneTopicName(scene.topic, context.language);
  return _tri(
    context,
    '这一课练「$topic」：听懂常见问法，并从几种回应里选出自然、得体的一句，学完能直接在现场用。',
    'This lesson practises “$topic”: understand common questions and choose a natural, polite reply you can use on the spot.',
    'Pelajaran ini melatih “$topic”: fahami soalan biasa dan pilih jawapan yang semula jadi serta sopan untuk digunakan di tempat kerja.',
  );
}

/// 讲解稿的用途小字：用在哪里、练什么。
String guidePurpose(BuildContext context, GuideScript script) {
  return _tri(
    context,
    '这一段用来练讲解「${script.title.zh}」：先听懂示范，再逐句跟读，最后能用自己的话讲清看点和来历。',
    'Use this passage to present “${script.title.zh}”: listen to the model, shadow sentence by sentence, then explain its highlight and story in your own words.',
    'Gunakan petikan ini untuk membentangkan “${script.title.zh}”: dengar contoh, ikut ayat demi ayat, kemudian terangkan tarikan dan kisahnya dengan kata sendiri.',
  );
}

/// 常用表达一组的用途小字。
String expressionPurpose(BuildContext context, ExpressionGroup group) {
  return _tri(
    context,
    '这一组是「${group.title.zh}」时可以直接用上的短句：先听懂语气，再选最贴近现场的一句跟读。',
    'A set of ready-to-use lines for “${group.title.zh}”: notice the tone first, then shadow the line that fits your situation.',
    'Himpunan ayat sedia guna untuk “${group.title.zh}”: perhatikan nadanya dahulu, kemudian ikut ayat yang sesuai dengan situasi anda.',
  );
}

/// 口语题的用途小字。
String oralTaskPurpose(BuildContext context, OralTask task) {
  switch (task.type) {
    case 'guidePractice':
      return _tri(
        context,
        '这是讲解口语题：按关键词把看点、故事和实用信息说清楚，练的是能站在客人面前讲出口。',
        'A spoken-presentation task: cover the key points, story and practical details clearly, as if speaking in front of a visitor.',
        'Tugasan pembentangan lisan: sebut isi utama, kisah dan maklumat praktikal dengan jelas seperti di hadapan pelawat.',
      );
    case 'itinerary':
      return _tri(
        context,
        '这是行程推荐题：先在回应里满足人数、天数、兴趣和忌口等约束，再说明为什么这样安排。',
        'An itinerary task: satisfy the group size, days, interests and dietary needs first, then explain why the plan works.',
        'Tugasan cadangan itinerari: penuhi saiz kumpulan, bilangan hari, minat dan pantang makan dahulu, kemudian jelaskan sebab rancangan itu sesuai.',
      );
    default:
      return _tri(
        context,
        '这是现场问答：听清对方要什么，再用完整句子直接回答；适合练前台、讲解和带团时的即时回应。',
        'A quick on-the-spot question: hear what the guest wants and answer in complete sentences — useful at the desk, on tour or with a group.',
        'Soalan spontan: fahami kehendak tetamu dan jawab dalam ayat lengkap — sesuai untuk kaunter, lawatan dan kumpulan pelancong.',
      );
  }
}
