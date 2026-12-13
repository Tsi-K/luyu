import 'package:luyu/content/content_models.dart';

/// 构造助手：测试一律用它造内容，避免每个测试手写一坨 JSON。
ContentItem item(
  String id, {
  int order = 1,
  String zh = '你好',
  String pinyin = 'nǐ hǎo',
  String en = 'Hello',
  String ms = 'Helo',
  String level = 'A0',
  String sourceRef = 'docx:L16',
}) {
  return ContentItem(
    id: id,
    order: order,
    level: level,
    sourceRef: sourceRef,
    translationStatus: en.isNotEmpty && ms.isNotEmpty ? 'ready' : 'pending',
    text: L10n(zh: zh, pinyin: pinyin, en: en, ms: ms),
  );
}

ExpressionGroup groupWith(
  String id,
  List<ContentItem> items, {
  int order = 1,
  String titleZh = '礼貌用语',
  String level = 'A0',
}) {
  return ExpressionGroup(
    id: id,
    order: order,
    level: level,
    title: L10n(
      zh: titleZh,
      pinyin: 'lǐ mào yòng yǔ',
      en: 'Politeness',
      ms: 'Sopan santun',
    ),
    items: items,
  );
}

DialogueExchange exchange(
  String id, {
  int order = 1,
  String promptZh = '请问去双子塔怎么走？',
  String promptPinyin = 'qǐng wèn qù shuāng zǐ tǎ zěn me zǒu',
  List<ContentItem>? answers,
}) {
  return DialogueExchange(
    id: id,
    order: order,
    prompt: item(
      '$id.q',
      zh: promptZh,
      pinyin: promptPinyin,
      level: 'A1',
    ),
    answers: answers ??
        <ContentItem>[
          item(
            '$id.a1',
            zh: '沿着这条路一直走，在第二个路口右转就到了。',
            pinyin:
                'yán zhe zhè tiáo lù yī zhí zǒu zài dì èr gè lù kǒu yòu zhuǎn jiù dào le',
            level: 'A1',
          ),
        ],
  );
}

DialogueScene dialogueScene(
  String id,
  List<DialogueExchange> exchanges, {
  String topic = 'directions',
  int order = 1,
}) {
  return DialogueScene(
    id: id,
    topic: topic,
    order: order,
    level: 'A1',
    title: const L10n(
      zh: '问路',
      pinyin: 'wèn lù',
      en: 'Asking the way',
      ms: 'Bertanya jalan',
    ),
    exchanges: exchanges,
  );
}

GuideScript guideScript(
  String id,
  List<ContentItem> sentences, {
  String kind = 'attraction',
  String city = '吉隆坡',
  int order = 1,
  List<String> keywords = const <String>['双峰塔', '452 米', '观景台'],
}) {
  return GuideScript(
    id: id,
    kind: kind,
    city: city,
    order: order,
    keywords: keywords,
    title: const L10n(
      zh: '双峰塔',
      pinyin: 'shuāng fēng tǎ',
      en: 'Petronas Towers',
      ms: 'Menara Berkembar Petronas',
    ),
    sentences: sentences,
  );
}

OralTask oralTask(
  String id, {
  String type = 'randomQa',
  int order = 1,
  String promptZh = '请问您几位？',
  String sampleAnswer = '我们一共三个人，两位大人一位小朋友。',
  List<String> mustInclude = const <String>['三个人'],
  bool draft = true,
  ProfileConstraints constr = const ProfileConstraints(),
}) {
  return OralTask(
    id: id,
    type: type,
    order: order,
    level: 'A1',
    sampleAnswer: sampleAnswer,
    mustInclude: mustInclude,
    draft: draft,
    constraints: constr,
    prompt: L10n(
        zh: promptZh,
        pinyin: 'qǐng wèn nín jǐ wèi',
        en: 'How many people?',
        ms: ''),
    rubric: const Rubric(
      content: '说清人数与构成',
      language: '量词与敬语正确',
      fluency: '语速平稳',
    ),
  );
}

LexiconEntry lexiconEntry(
  String id, {
  String zh = '双峰塔',
  String pinyin = 'shuāng fēng tǎ',
  String refId = '',
}) {
  return LexiconEntry(
    id: id,
    zh: zh,
    pinyin: pinyin,
    pos: '名',
    en: 'Petronas Towers',
    ms: '',
    example: '双峰塔是吉隆坡的地标。',
    refId: refId,
  );
}

ContentBundle buildBundle({
  List<ExpressionGroup>? groups,
  List<GuideScript>? scripts,
  List<DialogueScene>? scenes,
  List<OralTask>? tasks,
  List<LexiconEntry>? entries,
  MediaManifest? media,
}) {
  return ContentBundle(
    expressions: ExpressionModule(
      groups: groups ??
          <ExpressionGroup>[
            groupWith('exp.polite', <ContentItem>[item('exp.polite.01')])
          ],
    ),
    guide: GuideModule(
      scripts: scripts ??
          <GuideScript>[
            guideScript('gd.klcc', <ContentItem>[
              item('gd.klcc.p1',
                  zh: '双峰塔高四百五十二米。',
                  pinyin: 'shuāng fēng tǎ gāo sì bǎi wǔ shí èr mǐ',
                  level: 'A2'),
            ]),
          ],
    ),
    dialogue: DialogueModule(
      scenes: scenes ??
          <DialogueScene>[
            dialogueScene('dlg.directions',
                <DialogueExchange>[exchange('dlg.directions.01')]),
          ],
    ),
    oral: OralModule(
      tasks: tasks ?? <OralTask>[oralTask('qa.001')],
    ),
    lexicon: LexiconModule(
      entries: entries ?? <LexiconEntry>[lexiconEntry('vocab.shuangfengta')],
    ),
    media: media ?? const MediaManifest(),
  );
}
