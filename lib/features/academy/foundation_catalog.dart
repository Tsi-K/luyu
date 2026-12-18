import 'academy_models.dart';

/// 零基础启蒙营：放在 A1 入门里的“开口之前”六课。
/// 不计入 CEFR 正式等级，也不要求先认识汉字——先听、先读拼音、先敢开口。
enum FoundationStepKind { teach, choice, order, speaking }

class FoundationExample {
  const FoundationExample(this.zh, this.pinyin, this.hint);
  final String zh;
  final String pinyin;
  final String hint;
}

class FoundationStep {
  const FoundationStep({
    required this.id,
    required this.kind,
    required this.title,
    this.body = '',
    this.examples = const <FoundationExample>[],
    this.prompt = '',
    this.options = const <StageOption>[],
    this.chunks = const <String>[],
    this.answer = '',
    this.answerPinyin = '',
    this.speaking,
    this.ttsText,
    this.explanation = '',
  });

  final String id;
  final FoundationStepKind kind;
  final String title;
  final String body;
  final List<FoundationExample> examples;
  final String prompt;
  final List<StageOption> options;
  final List<String> chunks;
  final String answer;
  final String answerPinyin;
  final SpeakingTask? speaking;
  final String? ttsText;
  final String explanation;
}

class FoundationLesson {
  const FoundationLesson({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.goal,
    required this.iconKey,
    required this.steps,
  });

  final String id;
  final String title;
  final String subtitle;
  final String goal;
  final String iconKey;
  final List<FoundationStep> steps;
}

const List<FoundationLesson> kFoundationLessons = <FoundationLesson>[
  _pinyin,
  _tones,
  _greetings,
  _numbers,
  _selfIntro,
  _polite,
];

const FoundationLesson _pinyin = FoundationLesson(
  id: 'foundation.pinyin',
  title: '第一课 · 拼出第一个音',
  subtitle: '零基础 · 声母、韵母与拼读',
  goal: '认识 6 个声母、6 个单韵母，能把 b + a 拼成 ba。',
  iconKey: 'abc',
  steps: <FoundationStep>[
    FoundationStep(
      id: 'foundation.pinyin.teach',
      kind: FoundationStepKind.teach,
      title: '汉字不认识，也能先读出来',
      body: '汉语拼音用拉丁字母记录读音。一个音节通常由「声母 + 韵母 + 声调」组成：b + ā = bā（八）。先跟读，不用急着记汉字。',
      examples: <FoundationExample>[
        FoundationExample('b', 'bō', '像“波”，双唇先闭紧再放开，不送气。'),
        FoundationExample('p', 'pō', '像“泼”，双唇放开时送出一口气。'),
        FoundationExample('m', 'mō', '双唇闭合，声音从鼻子出来。'),
        FoundationExample('f', 'fó', '上齿轻触下唇，送气。'),
        FoundationExample('a', 'ā', '嘴巴张大，像看医生时说“啊”。'),
        FoundationExample('i', 'yī', '嘴角向两边展开，像微笑。'),
      ],
    ),
    FoundationStep(
      id: 'foundation.pinyin.quiz.b',
      kind: FoundationStepKind.choice,
      title: '小试一下：听音辨声母',
      prompt: '听发音「bō」，它是下面哪个声母？',
      ttsText: '波',
      options: <StageOption>[
        StageOption('b', correct: true, feedback: '对！b 不送气，双唇闭紧后轻轻放开。'),
        StageOption('p', feedback: 'p 要送气，像“泼”；再听一次 bō 和 pō 的区别。'),
        StageOption('m', feedback: 'm 是鼻音，声音从鼻子出来，双唇一直闭着。'),
      ],
      explanation: '把手掌放在嘴前：发 b 时气流很弱，发 p 时能明显感到一口气。',
    ),
    FoundationStep(
      id: 'foundation.pinyin.quiz.an',
      kind: FoundationStepKind.choice,
      title: '拼一拼',
      prompt: '声母 m + 韵母 a，拼起来是哪个音节？',
      options: <StageOption>[
        StageOption('ma', correct: true, feedback: '对，m + a = ma，像“妈”的读音。'),
        StageOption('ba', feedback: 'ba 的声母是 b，不是 m。'),
        StageOption('na', feedback: 'na 的声母是 n，舌尖抵住上齿龈。'),
      ],
      explanation: '把声母和韵母连起来，中间不要停顿：m—a—ma。',
    ),
  ],
);

const FoundationLesson _tones = FoundationLesson(
  id: 'foundation.tones',
  title: '第二课 · 四个声调',
  subtitle: '零基础 · 声调一错，意思就变',
  goal: '听辨并能模仿第一声到第四声，知道同一个 ma 可以有不同意思。',
  iconKey: 'tone',
  steps: <FoundationStep>[
    FoundationStep(
      id: 'foundation.tones.teach',
      kind: FoundationStepKind.teach,
      title: '同一个 ma，四种声调',
      body: '普通话有四个基本声调，调号标在韵母的主要元音上。可以用手势跟着画一画：一声平平，二声上扬，三声先降后升，四声直降。',
      examples: <FoundationExample>[
        FoundationExample('mā', 'mā · 妈', '第一声：高而平，像一直往前走。'),
        FoundationExample('má', 'má · 麻', '第二声：从中间往上升，像问“啊？”。'),
        FoundationExample('mǎ', 'mǎ · 马', '第三声：先降后升，像轻轻点头。'),
        FoundationExample('mà', 'mà · 骂', '第四声：从高处快速落下，像坚定地说“不！”。'),
      ],
    ),
    FoundationStep(
      id: 'foundation.tones.quiz.third',
      kind: FoundationStepKind.choice,
      title: '看调号判断',
      prompt: '「mǎ」（马）是第几声？',
      options: <StageOption>[
        StageOption('第三声', correct: true, feedback: '对！ǎ 上的调号是先降后升的折线，第三声。'),
        StageOption('第一声', feedback: '第一声的调号是一条平线：mā。'),
        StageOption('第四声', feedback: '第四声的调号从左上往右下：mà。'),
      ],
      explanation: '调号形状就是声调走向：ˉ 平、ˊ 升、ˇ 降升、ˋ 降。',
    ),
    FoundationStep(
      id: 'foundation.tones.quiz.listen',
      kind: FoundationStepKind.choice,
      title: '听一听：是哪一个？',
      prompt: '听发音「mā」，选出正确的拼音。',
      ttsText: '妈',
      options: <StageOption>[
        StageOption('mā', correct: true, feedback: '对，第一声又高又平。'),
        StageOption('má', feedback: 'má 会往上扬，像不确定地问“麻？”。'),
        StageOption('mà', feedback: 'mà 会快速下降，语气很重。'),
      ],
      explanation: '先听高低走向，再对应调号；刚开始可以配合手势。',
    ),
    FoundationStep(
      id: 'foundation.tones.speak',
      kind: FoundationStepKind.speaking,
      title: '开口练四声',
      prompt: '慢慢地把四个声调读一遍，不用在意速度，先让声调清楚。',
      speaking: SpeakingTask(
        targetZh: '妈，麻，马，骂。',
        pinyin: 'mā, má, mǎ, mà.',
        keywords: <String>['妈', '麻', '马', '骂'],
        tip: '一声保持平稳；三声可以夸张一点先降后升；四声果断落下。',
        targetSeconds: 8,
      ),
    ),
  ],
);

const FoundationLesson _greetings = FoundationLesson(
  id: 'foundation.greetings',
  title: '第三课 · 第一声问候',
  subtitle: '零基础 · 你好、谢谢、再见',
  goal: '听懂并说出 4 个高频礼貌用语，敢向客人开口。',
  iconKey: 'wave',
  steps: <FoundationStep>[
    FoundationStep(
      id: 'foundation.greetings.teach',
      kind: FoundationStepKind.teach,
      title: '四个词，马上能用',
      body: '用拼音读出声音，再听示范。对客人用「您好」更尊敬；「你好」适合一般场合。',
      examples: <FoundationExample>[
        FoundationExample('你好', 'nǐ hǎo', '日常问候：你好！'),
        FoundationExample('您好', 'nín hǎo', '把「你」放进心里，就是「您」，更客气。'),
        FoundationExample('谢谢', 'xiè xie', '第二个「谢」读轻声，短而轻。'),
        FoundationExample('再见', 'zài jiàn', '客人离开时说：再见，欢迎下次光临！'),
      ],
    ),
    FoundationStep(
      id: 'foundation.greetings.quiz',
      kind: FoundationStepKind.choice,
      title: '用哪一句？',
      prompt: '一位年长的客人走进店里，你想最有礼貌地问好，应该说什么？',
      options: <StageOption>[
        StageOption('您好！', correct: true, feedback: '对！「您」表示尊敬，适合初次见面的客人。'),
        StageOption('再见！', feedback: '「再见」是告别时说的，不是欢迎。'),
        StageOption('谢谢！', feedback: '「谢谢」用于表达感谢，不是问候。'),
      ],
      explanation: '欢迎客人：您好／欢迎光临；客人离开：再见／欢迎下次光临。',
    ),
    FoundationStep(
      id: 'foundation.greetings.speak',
      kind: FoundationStepKind.speaking,
      title: '向第一位客人问好',
      prompt: '笑着说一遍。说错也没关系，声音清楚就很棒。',
      speaking: SpeakingTask(
        targetZh: '您好！谢谢，再见！',
        pinyin: 'Nín hǎo! Xièxie, zàijiàn!',
        keywords: <String>['您好', '谢谢', '再见'],
        tip: '「您好」的「好」读第三声，先降后升；说完稍微笑一下。',
        targetSeconds: 8,
      ),
    ),
  ],
);

const FoundationLesson _numbers = FoundationLesson(
  id: 'foundation.numbers',
  title: '第四课 · 数字与价钱',
  subtitle: '零基础 · 一到十，多少钱',
  goal: '听懂 1–10，会用「多少钱？」询问价格。',
  iconKey: 'number',
  steps: <FoundationStep>[
    FoundationStep(
      id: 'foundation.numbers.teach',
      kind: FoundationStepKind.teach,
      title: '一到十',
      body: '先掌握最常用的数字。报价时马来西亚常用「马币」，中文口语也说「块」，但正式场合说「马币」更清楚。',
      examples: <FoundationExample>[
        FoundationExample('一 二 三', 'yī èr sān', '一 yī · 二 èr · 三 sān'),
        FoundationExample('四 五 六', 'sì wǔ liù', '四 sì · 五 wǔ · 六 liù'),
        FoundationExample('七 八 九 十', 'qī bā jiǔ shí', '七 qī · 八 bā · 九 jiǔ · 十 shí'),
        FoundationExample('多少钱？', 'duōshao qián?', '购物、打车、买门票都能问。'),
      ],
    ),
    FoundationStep(
      id: 'foundation.numbers.quiz',
      kind: FoundationStepKind.choice,
      title: '听数字',
      prompt: '客人问：「这个多少钱？」你回答「三十五马币」。「三十五」的拼音是？',
      options: <StageOption>[
        StageOption('sān shí wǔ', correct: true, feedback: '对！三 sān + 十 shí + 五 wǔ = 三十五。'),
        StageOption('shí sān wǔ', feedback: '十 shí 三 sān 五 wǔ 不是“三十五”，顺序听反了。'),
        StageOption('sān wǔ shí', feedback: '要说“三十五”，先说三，再说十，最后说五。'),
      ],
      explanation: '中文数字：三十五 = 三（个十）十五。先听“几十”，再听个位。',
    ),
    FoundationStep(
      id: 'foundation.numbers.order',
      kind: FoundationStepKind.order,
      title: '拼出一句问价',
      prompt: '把词块按顺序点出来：这个多少钱？',
      chunks: <String>['这个', '一共', '多少', '马币？'],
      answer: '这个一共多少马币？',
      answerPinyin: 'Zhège yígòng duōshao mǎbì?',
      explanation: '「一共」表示合计，买东西结账时最常用。',
    ),
    FoundationStep(
      id: 'foundation.numbers.speak',
      kind: FoundationStepKind.speaking,
      title: '报一个价',
      prompt: '用清楚的声音告诉客人总价。',
      speaking: SpeakingTask(
        targetZh: '一共三十五马币，谢谢。',
        pinyin: 'Yígòng sānshíwǔ mǎbì, xièxie.',
        keywords: <String>['一共', '三十五', '马币'],
        tip: '数字放慢一点，「三十五」不要吞掉“十”。',
        targetSeconds: 8,
      ),
    ),
  ],
);

const FoundationLesson _selfIntro = FoundationLesson(
  id: 'foundation.self',
  title: '第五课 · 我是谁',
  subtitle: '零基础 · 我叫……，我是……',
  goal: '用两个句型介绍自己的名字和岗位。',
  iconKey: 'person',
  steps: <FoundationStep>[
    FoundationStep(
      id: 'foundation.self.teach',
      kind: FoundationStepKind.teach,
      title: '两个万能句型',
      body: '「我叫 + 名字」介绍名字；「我是 + 身份」介绍职业。把想说的词换进去，就能举一反三。',
      examples: <FoundationExample>[
        FoundationExample('我叫阿明。', 'Wǒ jiào Āmíng.', '我叫 + 你的名字。'),
        FoundationExample('我是导游。', 'Wǒ shì dǎoyóu.', '我是 + 职业：导游、前台、服务员。'),
        FoundationExample('很高兴认识你。', 'Hěn gāoxìng rènshi nǐ.', '认识新朋友、新同事时用。'),
      ],
    ),
    FoundationStep(
      id: 'foundation.self.order',
      kind: FoundationStepKind.order,
      title: '拼出自我介绍',
      prompt: '按顺序点词块，介绍自己的岗位。',
      chunks: <String>['大家好，', '我叫', '小林，', '我是', '酒店前台。'],
      answer: '大家好，我叫小林，我是酒店前台。',
      answerPinyin: 'Dàjiā hǎo, wǒ jiào Xiǎolín, wǒ shì jiǔdiàn qiántái.',
      explanation: '先说问候，再说名字，最后说岗位，就是最实用的三句自我介绍。',
    ),
    FoundationStep(
      id: 'foundation.self.choice',
      kind: FoundationStepKind.choice,
      title: '换一个字',
      prompt: '你是餐厅服务员，应该说哪一句？',
      options: <StageOption>[
        StageOption('我是餐厅服务员。', correct: true, feedback: '对！「我是 + 餐厅服务员」介绍自己的岗位。'),
        StageOption('我叫餐厅服务员。', feedback: '「我叫」后面接名字，不接职业。'),
        StageOption('我是导游。', feedback: '导游是另一种岗位；如果你是餐厅服务员，要说出自己的真实岗位。'),
      ],
      explanation: '「叫」接名字，「是」接身份/职业，不要混用。',
    ),
    FoundationStep(
      id: 'foundation.self.speak',
      kind: FoundationStepKind.speaking,
      title: '介绍你自己',
      prompt: '把名字和岗位换成你自己的，清楚地说一遍。',
      speaking: SpeakingTask(
        targetZh: '大家好，我叫阿明，我是导游。',
        pinyin: 'Dàjiā hǎo, wǒ jiào Āmíng, wǒ shì dǎoyóu.',
        keywords: <String>['大家好', '我叫', '我是', '导游'],
        tip: '可以先照例句读，再把“阿明”和“导游”换成你自己的信息。',
        targetSeconds: 10,
      ),
    ),
  ],
);

const FoundationLesson _polite = FoundationLesson(
  id: 'foundation.polite',
  title: '第六课 · 服务现场的第一句',
  subtitle: '零基础 · 请、请问、对不起',
  goal: '用「请」「请问」让请求更礼貌，学会回应道歉。',
  iconKey: 'service',
  steps: <FoundationStep>[
    FoundationStep(
      id: 'foundation.polite.teach',
      kind: FoundationStepKind.teach,
      title: '礼貌三件宝',
      body: '把「请」放在动词前，请求会立刻柔和很多。「请问」放在问题前，是向陌生人或客人提问最安全的开头。',
      examples: <FoundationExample>[
        FoundationExample('请跟我来。', 'Qǐng gēn wǒ lái.', '请 + 动作，礼貌地引导客人。'),
        FoundationExample('请问，洗手间在哪里？', 'Qǐngwèn, xǐshǒujiān zài nǎlǐ?', '请问 + 问题。'),
        FoundationExample('对不起。／没关系。', 'Duìbuqǐ. / Méi guānxi.', '道歉与回应道歉的固定搭配。'),
        FoundationExample('不客气。', 'Bú kèqi.', '回应「谢谢」：不客气！'),
      ],
    ),
    FoundationStep(
      id: 'foundation.polite.choice',
      kind: FoundationStepKind.choice,
      title: '哪一句更礼貌？',
      prompt: '客人挡住过道，你想请他让一下，哪种说法更合适？',
      options: <StageOption>[
        StageOption('不好意思，麻烦您让一下，谢谢。', correct: true, feedback: '先致歉，再说请求，最后加谢谢，柔软又清楚。'),
        StageOption('让开！', feedback: '命令式太生硬，容易让客人不舒服。'),
        StageOption('你怎么站在这里？', feedback: '反问像在责备客人，不礼貌。'),
      ],
      explanation: '「不好意思，麻烦您……，谢谢」是服务现场最实用的礼貌请求公式。',
    ),
    FoundationStep(
      id: 'foundation.polite.speak',
      kind: FoundationStepKind.speaking,
      title: '第一句现场礼貌用语',
      prompt: '带着微笑，把这两句说出来。',
      speaking: SpeakingTask(
        targetZh: '请问您需要什么帮助？谢谢！',
        pinyin: 'Qǐngwèn nín xūyào shénme bāngzhù? Xièxie!',
        keywords: <String>['请问', '需要', '帮助', '谢谢'],
        tip: '问句尾音轻轻上扬；「帮助」两个字连起来读。',
        targetSeconds: 10,
      ),
    ),
  ],
);

FoundationLesson? foundationLessonById(String id) {
  for (final FoundationLesson l in kFoundationLessons) {
    if (l.id == id) {
      return l;
    }
  }
  return null;
}
