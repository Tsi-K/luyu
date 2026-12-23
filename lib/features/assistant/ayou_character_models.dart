import '../../core/app_language.dart';

/// 阿游人形角色的四套常驻造型。
///
/// 枚举顺序就是衣橱里的展示顺序；持久化使用 [AyouCharacterLookInfo.id]，
/// 不直接写枚举序号，后续新增或重排不会把旧存档换错造型。
enum AyouCharacterLook { islandGuide, batikPoet, kopiBuddy, forestScout }

/// 阿游的八种动作/表情。实际应用里由控制器按导览、聊天、答题与时间状态
/// 选择；单独的 [AyouCharacter] 组件也接受任意姿势做预览或测试。
/// v0.9.17 起 `sleepy` 绘制为背朝上、脸枕在手臂上的趴睡。
enum AyouCharacterPose {
  idle,
  greeting,
  explaining,
  happy,
  listening,
  thinking,
  reminding,
  sleepy,
}

/// 本地时钟落入的五个时段。下午单列，避免把 15:00 也称作「午间」。
enum AyouDayPeriod { morning, noon, afternoon, evening, night }

/// 时间提醒的六种语义：五个时段 + 连续学习 45 分钟的久学提醒。
enum AyouTimeReminderKind {
  morning,
  noon,
  afternoon,
  evening,
  night,
  longStudy,
}

/// 外部注入提醒文案的入口：返回 null 或空白时回退到组件内三语默认文案。
///
/// 宿主将来接入 `strings.dart` 时，只需把这里替换成按 key 查表的结果，
/// 无需改动角色动画或状态解析。
typedef AyouCharacterReminderProvider = String? Function(
  AyouTimeReminderKind kind,
  AppLanguage language,
);

/// 造型的名称、说明与枚举值。名称和说明自带 zh / en / ms 回退。
class AyouCharacterLookInfo {
  const AyouCharacterLookInfo({
    required this.look,
    required this.id,
    required this.nameZh,
    required this.nameEn,
    required this.nameMs,
    required this.taglineZh,
    required this.taglineEn,
    required this.taglineMs,
  });

  final AyouCharacterLook look;
  final String id;
  final String nameZh;
  final String nameEn;
  final String nameMs;
  final String taglineZh;
  final String taglineEn;
  final String taglineMs;

  String name(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return nameZh;
      case AppLanguage.en:
        return nameEn;
      case AppLanguage.ms:
        return nameMs;
    }
  }

  String tagline(AppLanguage language) {
    switch (language) {
      case AppLanguage.zh:
        return taglineZh;
      case AppLanguage.en:
        return taglineEn;
      case AppLanguage.ms:
        return taglineMs;
    }
  }
}

/// 持久化和 UI 共用的稳定 id。写入 `lvyu.assistant.v1` 的 `floatLook` 字段。
const String defaultAyouCharacterLookId = 'island';

/// 连续学习达到该时长后，从普通时段提醒切换为久学提醒。
const Duration ayouLongStudyAfter = Duration(minutes: 45);

const List<AyouCharacterLookInfo> ayouCharacterLooks = <AyouCharacterLookInfo>[
  AyouCharacterLookInfo(
    look: AyouCharacterLook.islandGuide,
    id: defaultAyouCharacterLookId,
    nameZh: '海岛向导',
    nameEn: 'Island Guide',
    nameMs: 'Pemandu Pulau',
    taglineZh: '草帽、松石绿马甲和珊瑚领巾，带你把中文说进海风里。',
    taglineEn:
        'A straw hat, turquoise vest and coral neckerchief for breezy, confident Chinese.',
    taglineMs:
        'Topi jerami, vest firus dan selendang karang untuk bahasa Cina yang yakin.',
  ),
  AyouCharacterLookInfo(
    look: AyouCharacterLook.batikPoet,
    id: 'batik',
    nameZh: '蜡染诗人',
    nameEn: 'Batik Poet',
    nameMs: 'Penyair Batik',
    taglineZh: '靛蓝蜡染衬衫配金线腰带和圆框眼镜，把句子说成一首小诗。',
    taglineEn:
        'Indigo batik, a woven gold sash and round glasses for turning phrases into little poems.',
    taglineMs:
        'Kemeja batik indigo, ikat pinggang emas dan cermin mata bulat untuk mengubah frasa menjadi puisi kecil.',
  ),
  AyouCharacterLookInfo(
    look: AyouCharacterLook.kopiBuddy,
    id: 'kopi',
    nameZh: '茶室伙伴',
    nameEn: 'Kopi Buddy',
    nameMs: 'Rakan Kopi',
    taglineZh: '咖啡色鸭舌帽与焦糖围裙，像在茶室一样轻松开口。',
    taglineEn:
        'A coffee cap and caramel apron that make speaking feel as easy as a kopitiam chat.',
    taglineMs:
        'Topi kopi dan apron karamel yang membuat percakapan terasa semudah berbual di kedai kopi.',
  ),
  AyouCharacterLookInfo(
    look: AyouCharacterLook.forestScout,
    id: 'forest',
    nameZh: '雨林探索者',
    nameEn: 'Forest Scout',
    nameMs: 'Peninjau Rimba',
    taglineZh: '蕨绿色工装、橙色领巾和探险腰包，陪你一步步闯关。',
    taglineEn:
        'Fern-green field wear, an orange scarf and a trail pouch for every step of the journey.',
    taglineMs:
        'Pakaian hijau pakis, selendang oren dan beg jejak untuk setiap langkah pengembaraan.',
  ),
];

AyouCharacterLookInfo ayouCharacterLookById(String? id) {
  for (final AyouCharacterLookInfo info in ayouCharacterLooks) {
    if (info.id == id) {
      return info;
    }
  }
  return ayouCharacterLooks.first;
}

AyouCharacterLookInfo ayouCharacterLookInfo(AyouCharacterLook look) {
  for (final AyouCharacterLookInfo info in ayouCharacterLooks) {
    if (info.look == look) {
      return info;
    }
  }
  return ayouCharacterLooks.first;
}

/// 角色解析结果：视图只需要这一份不可变数据就能画出正确造型、表情与提醒。
class AyouCharacterState {
  const AyouCharacterState({
    required this.pose,
    required this.look,
    required this.period,
    required this.reminderKind,
    required this.reminderText,
    required this.longStudy,
    required this.language,
  });

  final AyouCharacterPose pose;
  final AyouCharacterLook look;
  final AyouDayPeriod period;
  final AyouTimeReminderKind reminderKind;
  final String reminderText;
  final bool longStudy;
  final AppLanguage language;

  AyouCharacterLookInfo get lookInfo => ayouCharacterLookInfo(look);

  AyouCharacterState copyWith({
    AyouCharacterPose? pose,
    AyouCharacterLook? look,
    AyouDayPeriod? period,
    AyouTimeReminderKind? reminderKind,
    String? reminderText,
    bool? longStudy,
    AppLanguage? language,
  }) {
    return AyouCharacterState(
      pose: pose ?? this.pose,
      look: look ?? this.look,
      period: period ?? this.period,
      reminderKind: reminderKind ?? this.reminderKind,
      reminderText: reminderText ?? this.reminderText,
      longStudy: longStudy ?? this.longStudy,
      language: language ?? this.language,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AyouCharacterState &&
            other.pose == pose &&
            other.look == look &&
            other.period == period &&
            other.reminderKind == reminderKind &&
            other.reminderText == reminderText &&
            other.longStudy == longStudy &&
            other.language == language;
  }

  @override
  int get hashCode => Object.hash(
        pose,
        look,
        period,
        reminderKind,
        reminderText,
        longStudy,
        language,
      );
}

/// 给 `strings.dart` / 设置页接入用的稳定 key 列表。
class AyouCharacterKeys {
  const AyouCharacterKeys._();

  static const String wardrobeTitle = 'ayou.character.wardrobe.title';
  static const String wardrobeSubtitle = 'ayou.character.wardrobe.subtitle';
  static const String timeTitle = 'ayou.character.time.title';

  static String time(String kind) => 'ayou.character.time.$kind';

  static String pose(String pose) => 'ayou.character.pose.$pose';

  static String lookName(String id) => 'ayou.character.look.$id.name';

  static String lookTagline(String id) => 'ayou.character.look.$id.tagline';
}

String _pick(AppLanguage language, String zh, String en, String ms) {
  switch (language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}

/// 本地时钟落入的时段：早晨 05:00–10:59，午间 11:00–13:59，
/// 午后 14:00–17:29，傍晚 17:30–20:59，夜间 21:00–04:59。
AyouDayPeriod ayouDayPeriodAt(DateTime now) {
  final int minuteOfDay = now.hour * 60 + now.minute;
  if (minuteOfDay >= 5 * 60 && minuteOfDay < 11 * 60) {
    return AyouDayPeriod.morning;
  }
  if (minuteOfDay >= 11 * 60 && minuteOfDay < 14 * 60) {
    return AyouDayPeriod.noon;
  }
  if (minuteOfDay >= 14 * 60 && minuteOfDay < 17 * 60 + 30) {
    return AyouDayPeriod.afternoon;
  }
  if (minuteOfDay >= 17 * 60 + 30 && minuteOfDay < 21 * 60) {
    return AyouDayPeriod.evening;
  }
  return AyouDayPeriod.night;
}

AyouTimeReminderKind ayouTimeReminderKindAt(
  DateTime now, {
  Duration? studyElapsed,
  Duration longStudyAfter = ayouLongStudyAfter,
}) {
  if (studyElapsed != null &&
      !studyElapsed.isNegative &&
      studyElapsed >= longStudyAfter) {
    return AyouTimeReminderKind.longStudy;
  }
  switch (ayouDayPeriodAt(now)) {
    case AyouDayPeriod.morning:
      return AyouTimeReminderKind.morning;
    case AyouDayPeriod.noon:
      return AyouTimeReminderKind.noon;
    case AyouDayPeriod.afternoon:
      return AyouTimeReminderKind.afternoon;
    case AyouDayPeriod.evening:
      return AyouTimeReminderKind.evening;
    case AyouDayPeriod.night:
      return AyouTimeReminderKind.night;
  }
}

/// 默认三语时间提醒。外部注入时请使用 [override]，空白值会回退默认。
String ayouTimeReminderText(
  AyouTimeReminderKind kind,
  AppLanguage language, {
  String? override,
}) {
  final String custom = override?.trim() ?? '';
  if (custom.isNotEmpty) {
    return custom;
  }
  switch (kind) {
    case AyouTimeReminderKind.morning:
      return _pick(
        language,
        '早晨好！先喝口水、松松肩，再用一句中文开启今天吧。',
        'Good morning! Sip some water, roll your shoulders, and start today with one line of Chinese.',
        'Selamat pagi! Minum sedikit air, longgarkan bahu, dan mulakan hari ini dengan satu ayat bahasa Cina.',
      );
    case AyouTimeReminderKind.noon:
      return _pick(
        language,
        '午间啦，放下屏幕歇一会儿，吃饱了再继续。',
        'It’s midday — step away from the screen for a moment and recharge before carrying on.',
        'Sudah tengah hari — rehatkan mata sekejap dan isi tenaga sebelum meneruskan.',
      );
    case AyouTimeReminderKind.afternoon:
      return _pick(
        language,
        '午后容易犯困，站起来伸个懒腰，再回来学一句。',
        'Afternoon sleepiness? Stand up, stretch, then come back for one more line.',
        'Rasa mengantuk petang? Bangun, regangkan badan, kemudian kembali untuk satu ayat lagi.',
      );
    case AyouTimeReminderKind.evening:
      return _pick(
        language,
        '傍晚了，今天学过的句子，挑一句说给身边的人听吧。',
        'Evening is here — pick one sentence you learned today and say it aloud to someone.',
        'Sudah petang — pilih satu ayat yang dipelajari hari ini dan ucapkan kepada seseorang.',
      );
    case AyouTimeReminderKind.night:
      return _pick(
        language,
        '夜深了，今天已经很努力啦。收好手机，早点休息吧。',
        'It’s late and you’ve worked hard today. Put the screen away and get some rest.',
        'Sudah lewat malam dan anda sudah berusaha hari ini. Simpan telefon dan berehatlah.',
      );
    case AyouTimeReminderKind.longStudy:
      return _pick(
        language,
        '已经连续学了 45 分钟，起身喝口水、看看远处，再继续吧。',
        'You’ve been studying for 45 minutes. Stand up, sip some water, look into the distance, then carry on.',
        'Anda sudah belajar 45 minit. Bangun, minum air, pandang jauh sekejap, kemudian sambung semula.',
      );
  }
}

/// 姿势的可读标签（用于无障碍说明与预览画册）。
String ayouCharacterPoseLabel(
  AyouCharacterPose pose,
  AppLanguage language,
) {
  switch (pose) {
    case AyouCharacterPose.idle:
      return _pick(language, '待机', 'Ready', 'Sedia');
    case AyouCharacterPose.greeting:
      return _pick(language, '问候', 'Greeting', 'Memberi salam');
    case AyouCharacterPose.explaining:
      return _pick(language, '讲解', 'Explaining', 'Menerangkan');
    case AyouCharacterPose.happy:
      return _pick(language, '开心', 'Cheerful', 'Gembira');
    case AyouCharacterPose.listening:
      return _pick(language, '倾听', 'Listening', 'Mendengar');
    case AyouCharacterPose.thinking:
      return _pick(language, '思考', 'Thinking', 'Berfikir');
    case AyouCharacterPose.reminding:
      return _pick(language, '提醒', 'Reminding', 'Mengingatkan');
    case AyouCharacterPose.sleepy:
      return _pick(language, '趴睡', 'Napping on tummy', 'Tidur meniarap');
  }
}

String ayouCharacterTimeLabel(
  AyouDayPeriod period,
  AppLanguage language,
) {
  switch (period) {
    case AyouDayPeriod.morning:
      return _pick(language, '早晨', 'Morning', 'Pagi');
    case AyouDayPeriod.noon:
      return _pick(language, '午间', 'Midday', 'Tengah hari');
    case AyouDayPeriod.afternoon:
      return _pick(language, '午后', 'Afternoon', 'Petang');
    case AyouDayPeriod.evening:
      return _pick(language, '傍晚', 'Evening', 'Senja');
    case AyouDayPeriod.night:
      return _pick(language, '夜间', 'Night', 'Malam');
  }
}

/// 不依赖控制器的默认角色状态，供设置预览、故事板和独立测试使用。
AyouCharacterState ayouDefaultCharacterState({
  String? lookId,
  DateTime? now,
  AppLanguage language = AppLanguage.zh,
  Duration? studyElapsed,
}) {
  final DateTime at = now ?? DateTime.now();
  final AyouTimeReminderKind kind = ayouTimeReminderKindAt(
    at,
    studyElapsed: studyElapsed,
  );
  final AyouDayPeriod period = ayouDayPeriodAt(at);
  final bool longStudy = kind == AyouTimeReminderKind.longStudy;
  final AyouCharacterPose pose = longStudy
      ? AyouCharacterPose.reminding
      : period == AyouDayPeriod.night
          ? AyouCharacterPose.sleepy
          : AyouCharacterPose.idle;
  return AyouCharacterState(
    pose: pose,
    look: ayouCharacterLookById(lookId).look,
    period: period,
    reminderKind: kind,
    reminderText: ayouTimeReminderText(kind, language),
    longStudy: longStudy,
    language: language,
  );
}
