import '../../core/app_language.dart';

/// 「考考我」「情景陪练」的本地互动引擎。
///
/// 0.3B / 0.5B 小模型不能稳定地一轮一轮出题、判分和保持游客角色，所以这两个
/// 多轮按钮不再依赖模型成功率：题库、选项判定、参考答案与角色台词都来自这里。
/// 规则回复仍以 `fromModel=false` 标明来源，界面单独标成「互动练习」。
enum AyouScriptedPlayKind { quiz, rolePlay }

class AyouQuickPlayTurn {
  const AyouQuickPlayTurn({required this.text, this.complete = false});

  final String text;
  final bool complete;
}

class AyouQuickPlaySession {
  AyouQuickPlaySession._({
    required this.kind,
    required int startIndex,
    required AppLanguage language,
  })  : _startIndex = startIndex,
        _language = language;

  final AyouScriptedPlayKind kind;
  final int _startIndex;
  final AppLanguage _language;

  static const int quizRoundLength = 4;
  static const int rolePlayRounds = 3;

  int _step = 0;
  int _passed = 0;
  bool _complete = false;

  bool get isComplete => _complete;

  /// 只有 quiz / rolePlay 使用本地多轮引擎；其它按钮返回 null，交给模型适配层。
  static AyouQuickPlaySession? start(
    String playId, {
    required int seed,
    required AppLanguage language,
  }) {
    switch (playId) {
      case 'quiz':
        return AyouQuickPlaySession._(
          kind: AyouScriptedPlayKind.quiz,
          startIndex: seed.abs() % _quizBank(language).length,
          language: language,
        );
      case 'rolePlay':
        return AyouQuickPlaySession._(
          kind: AyouScriptedPlayKind.rolePlay,
          startIndex: seed.abs() % _roleScenarios.length,
          language: language,
        );
      default:
        return null;
    }
  }

  /// 开始一轮练习：第一题 / 游客的第一句。
  AyouQuickPlayTurn begin() {
    switch (kind) {
      case AyouScriptedPlayKind.quiz:
        final _QuizEntry entry = _quizBank(_language)[_startIndex];
        return AyouQuickPlayTurn(text: _quizQuestionText(entry, 1));
      case AyouScriptedPlayKind.rolePlay:
        final _RoleScenario scenario = _roleScenarios[_startIndex];
        return AyouQuickPlayTurn(text: _roleOpening(scenario));
    }
  }

  /// 接住学员的下一句回答：判分 / 给参考说法，然后带出下一题或下一回合。
  AyouQuickPlayTurn reply(String raw) {
    if (_complete) {
      return AyouQuickPlayTurn(
        text: _l(
          '这一轮已经练完啦，可以再点一次按钮开始新的练习。',
          'This round is complete. Tap the button again to start a new practice.',
          'Pusingan ini sudah selesai. Ketik butang itu semula untuk mula latihan baharu.',
        ),
        complete: true,
      );
    }
    switch (kind) {
      case AyouScriptedPlayKind.quiz:
        return _replyQuiz(raw);
      case AyouScriptedPlayKind.rolePlay:
        return _replyRolePlay(raw);
    }
  }

  AyouQuickPlayTurn _replyQuiz(String raw) {
    final List<_QuizEntry> bank = _quizBank(_language);
    final _QuizEntry current = bank[(_startIndex + _step) % bank.length];
    final bool correct = _quizCorrect(current, raw);
    if (correct) {
      _passed += 1;
    }
    final String feedback = correct
        ? _l(
            '答对了！${current.explanation}',
            'Correct! ${current.explanation}',
            'Betul! ${current.explanation}',
          )
        : _l(
            '这题选 ${_letter(current.id)}：${_quizChoices[current.id][_quizAnswers[current.id]]}\n${current.explanation}',
            'The answer is ${_letter(current.id)}: ${_quizChoices[current.id][_quizAnswers[current.id]]}\n${current.explanation}',
            'Jawapannya ${_letter(current.id)}: ${_quizChoices[current.id][_quizAnswers[current.id]]}\n${current.explanation}',
          );
    _step += 1;
    if (_step >= quizRoundLength) {
      _complete = true;
      final String summary = _l(
        '这一轮 $quizRoundLength 题答对 $_passed 题。${_passed == quizRoundLength ? '全部答对，很稳！' : '把没答对的表达再看一遍，下次会更顺。'}想继续练，可以再点「考考我」。',
        'You got $_passed of $quizRoundLength correct this round. ${_passed == quizRoundLength ? 'A clean sweep — well done!' : 'Review the ones you missed and try again.'} Tap “Quiz me” for another round.',
        'Anda betul $_passed daripada $quizRoundLength soalan dalam pusingan ini. ${_passed == quizRoundLength ? 'Semua betul — bagus!' : 'Ulang baca yang tersilap, kemudian cuba lagi.'} Ketik “Uji saya” untuk pusingan baharu.',
      );
      return AyouQuickPlayTurn(text: '$feedback\n\n$summary', complete: true);
    }
    final _QuizEntry next = bank[(_startIndex + _step) % bank.length];
    return AyouQuickPlayTurn(
      text: '$feedback\n\n${_quizQuestionText(next, _step + 1)}',
    );
  }

  AyouQuickPlayTurn _replyRolePlay(String raw) {
    final _RoleScenario scenario = _roleScenarios[_startIndex];
    final _RoleRound round = scenario.rounds[_step];
    final bool passed = _rolePassed(round, raw);
    if (passed) {
      _passed += 1;
    }
    _step += 1;
    if (_step >= rolePlayRounds) {
      _complete = true;
      final String summary = _l(
        '这轮练完啦，你说到了 $_passed/$rolePlayRounds 个回合的要点。${passed ? '最后一句也接得很好。' : '最后一句可以再读一读上面的参考说法。'}想再练可以再点「情景陪练」换个场景。',
        'That is the end of this scenario. You covered the key points in $_passed of $rolePlayRounds turns. ${passed ? 'You handled the last reply well.' : 'Read the sample reply above once more, then try again.'} Tap “Role-play practice” for another scene.',
        'Latihan ini selesai. Anda menepati isi utama dalam $_passed daripada $rolePlayRounds pusingan. ${passed ? 'Balasan terakhir juga bagus.' : 'Baca semula contoh jawapan di atas, kemudian cuba lagi.'} Ketik “Latihan main peranan” untuk senario lain.',
      );
      final String feedback = passed
          ? _l('不错，你的回应自然又切题。', 'Good — your reply is natural and relevant.',
              'Bagus — jawapan anda natural dan relevan.')
          : _l(
              '没关系，可以试着说：“${round.sample}”',
              'No problem — you could try: “${round.sample}”',
              'Tidak mengapa — anda boleh cuba: “${round.sample}”');
      return AyouQuickPlayTurn(text: '$feedback\n\n$summary', complete: true);
    }
    final _RoleRound next = scenario.rounds[_step];
    final String lead = passed
        ? _l('不错，你的回应抓住了关键。', 'Good — your reply covers the key point.',
            'Bagus — jawapan anda menepati perkara penting.')
        : _l(
            '没关系，可以试着说：“${round.sample}”',
            'No problem — you could try: “${round.sample}”',
            'Tidak mengapa — anda boleh cuba: “${round.sample}”');
    return AyouQuickPlayTurn(
      text:
          '$lead\n${_l('我接着说：“${next.guest}”', 'I continue: “${next.guest}”', 'Saya sambung: “${next.guest}”')}',
    );
  }

  String _quizQuestionText(_QuizEntry entry, int number) {
    final String choices = _quizChoices[entry.id].join('\n');
    return _l(
      '考考你（第 $number/$quizRoundLength 题）\n${entry.prompt}\n$choices\n回复 A / B / C，或直接说出你的答案。',
      'Quiz me (question $number of $quizRoundLength)\n${entry.prompt}\n$choices\nReply with A, B or C, or type your answer.',
      'Uji saya (soalan $number daripada $quizRoundLength)\n${entry.prompt}\n$choices\nBalas dengan A, B atau C, atau taip jawapan anda.',
    );
  }

  String _roleOpening(_RoleScenario scenario) {
    final _RoleRound first = scenario.rounds.first;
    return _l(
      '情景陪练（共 $rolePlayRounds 回合）· ${scenario.titleZh}\n我来当中国游客，你是在岗的工作人员。\n${first.guest}\n轮到你：用一句自然、礼貌的中文回应我。',
      'Role-play practice ($rolePlayRounds turns) · ${scenario.titleEn}\nI am the Chinese tourist and you are the staff member on duty.\n${first.guest}\nYour turn: reply in one natural, polite Chinese sentence.',
      'Latihan main peranan ($rolePlayRounds pusingan) · ${scenario.titleMs}\nSaya pelancong China dan anda pekerja yang bertugas.\n${first.guest}\nGiliran anda: balas dalam satu ayat bahasa Cina yang natural dan sopan.',
    );
  }

  String _l(String zh, String en, String ms) {
    switch (_language) {
      case AppLanguage.zh:
        return zh;
      case AppLanguage.en:
        return en;
      case AppLanguage.ms:
        return ms;
    }
  }
}

String _letter(int id) => String.fromCharCode(65 + _quizAnswers[id]);

bool _quizCorrect(_QuizEntry entry, String raw) {
  final String text = raw.trim();
  if (text.isEmpty) {
    return false;
  }
  final RegExpMatch? letter = RegExp(
    r'^\s*(?:选|我选|答案(?:是)?|answer\s*)?([ABC])(?:\b|[\.、:：\s\)）]|$)',
    caseSensitive: false,
  ).firstMatch(text);
  if (letter != null) {
    return letter.group(1)!.toUpperCase() == _letter(entry.id);
  }
  final String lower = text.toLowerCase();
  return _quizAccept[entry.id].any(
    (String keyword) => lower.contains(keyword.toLowerCase()),
  );
}

bool _rolePassed(_RoleRound round, String raw) {
  final String text = raw.trim();
  if (text.isEmpty) {
    return false;
  }
  for (final List<String> group in round.keywordGroups) {
    if (!group.any(text.contains)) {
      return false;
    }
  }
  return true;
}

class _QuizEntry {
  const _QuizEntry({
    required this.id,
    required this.prompt,
    required this.explanation,
  });

  final int id;
  final String prompt;
  final String explanation;
}

class _RoleRound {
  const _RoleRound({
    required this.guest,
    required this.sample,
    required this.keywordGroups,
  });

  final String guest;
  final String sample;
  final List<List<String>> keywordGroups;
}

class _RoleScenario {
  const _RoleScenario({
    required this.id,
    required this.titleZh,
    required this.titleEn,
    required this.titleMs,
    required this.rounds,
  });

  final String id;
  final String titleZh;
  final String titleEn;
  final String titleMs;
  final List<_RoleRound> rounds;
}

/// 正确答案从 A 开始编号；与 [_QuizEntry] 的 id 对应。
const List<int> _quizAnswers = <int>[0, 1, 1, 0, 1, 2];

const List<List<String>> _quizChoices = <List<String>>[
  <String>[
    'A. 早餐七点开始，在二楼餐厅。',
    'B. 我昨天已经吃过了。',
    'C. 请先去外面等。',
  ],
  <String>[
    'A. “没关系，吃一点没事。”',
    'B. “我帮您确认一下这道菜有没有花生，请稍等。”',
    'C. “马上给您换一瓶饮料。”',
  ],
  <String>[
    'A. “我不知道，你自己找吧。”',
    'B. “洗手间在走廊尽头，我带您过去。”',
    'C. “洗手间很好。”',
  ],
  <String>[
    'A. “当然可以，试衣间在这边，请跟我来。”',
    'B. “不可以，衣服很贵。”',
    'C. “你要买才给试。”',
  ],
  <String>[
    'A. “你叫什么名字？自己写。”',
    'B. “您好，请把护照给我一下，我帮您核对一下预订信息。”',
    'C. “护照放那儿就行。”',
  ],
  <String>[
    'A. “你自己去柜台付。”',
    'B. “已经付过了。”',
    'C. “好的，请稍等，我马上帮您处理。”',
  ],
];

const List<List<String>> _quizAccept = <List<String>>[
  <String>['七点', '7点', '二楼', '2楼', '餐厅', 'seven', '7', 'restaurant'],
  <String>[
    '花生',
    '过敏',
    '确认',
    '没有',
    '安全',
    'peanut',
    'allergy',
    'confirm',
    'safe'
  ],
  <String>[
    '这边',
    '走廊',
    '带您',
    '带你去',
    '尽头',
    '洗手间',
    'restroom',
    'corridor',
    'this way'
  ],
  <String>['当然', '可以', '试衣间', '请跟我', 'try', 'fitting'],
  <String>['护照', '核对', '预订', '姓名', '帮您', 'passport', 'check', 'booking'],
  <String>[
    '好的',
    '稍等',
    '马上',
    '帮您',
    '处理',
    '账单',
    'just a moment',
    'bill',
    'handle'
  ],
];

List<_QuizEntry> _quizBank(AppLanguage language) {
  switch (language) {
    case AppLanguage.zh:
      return const <_QuizEntry>[
        _QuizEntry(
          id: 0,
          prompt: '酒店前台：一位中国游客问：“请问早餐几点开始？”你可以怎么回答？',
          explanation: '先直接回答时间和地点，客人才能马上知道去哪里、几点去。',
        ),
        _QuizEntry(
          id: 1,
          prompt: '餐厅服务：客人说“我对花生过敏”，你最应该先做什么？',
          explanation: '过敏涉及安全：先确认食材、表达重视，不能轻描淡写。',
        ),
        _QuizEntry(
          id: 2,
          prompt: '导览现场：游客问“请问洗手间在哪里？”，你可以怎么说？',
          explanation: '问路时给清楚的方向，并主动提出带路，客人会更安心。',
        ),
        _QuizEntry(
          id: 3,
          prompt: '商店接待：游客问“我可以试一下这件衣服吗？”，怎样回应最礼貌？',
          explanation: '先回应请求，再告知试衣间位置并带路，用“请”更礼貌。',
        ),
        _QuizEntry(
          id: 4,
          prompt: '酒店入住：客人递上护照说“我要办理入住”，你想核对姓名，怎么说？',
          explanation: '办理入住用“请”和“我帮您”，比直接命令更礼貌。',
        ),
        _QuizEntry(
          id: 5,
          prompt: '餐厅结账：客人说“请帮我结账”，你可以怎么回应？',
          explanation: '用“好的 + 请稍等 + 我帮您处理”回应，客人会觉得被重视。',
        ),
      ];
    case AppLanguage.en:
      return const <_QuizEntry>[
        _QuizEntry(
          id: 0,
          prompt:
              'Hotel front desk: A Chinese guest asks, “What time does breakfast start?” How can you reply?',
          explanation:
              'Answer the time and place first so the guest knows where and when to go.',
        ),
        _QuizEntry(
          id: 1,
          prompt:
              'Restaurant service: A guest says, “我对花生过敏” (I am allergic to peanuts). What should you do first?',
          explanation:
              'Allergies are a safety issue: confirm the ingredients and show that you take it seriously.',
        ),
        _QuizEntry(
          id: 2,
          prompt:
              'Tour guiding: A guest asks, “请问洗手间在哪里？” (Where is the restroom?) What can you say?',
          explanation:
              'Give clear directions and offer to walk the guest there to help them feel at ease.',
        ),
        _QuizEntry(
          id: 3,
          prompt:
              'Retail counter: A visitor asks, “我可以试一下这件衣服吗？” (May I try this on?) What is the most polite reply?',
          explanation:
              'Answer the request first, then give the fitting-room location and lead the way; use “请” for politeness.',
        ),
        _QuizEntry(
          id: 4,
          prompt:
              'Hotel check-in: A guest hands you a passport and says, “我要办理入住” (I would like to check in). How do you politely ask to verify the booking?',
          explanation:
              'Use “请” and “我帮您” instead of a direct command when checking in a guest.',
        ),
        _QuizEntry(
          id: 5,
          prompt:
              'Restaurant bill: A guest says, “请帮我结账” (Please bring the bill). How can you reply?',
          explanation:
              '“好的 + 请稍等 + 我帮您处理” shows the guest that their request is valued.',
        ),
      ];
    case AppLanguage.ms:
      return const <_QuizEntry>[
        _QuizEntry(
          id: 0,
          prompt:
              'Meja hadapan hotel: Seorang tetamu China bertanya, “Pukul berapa sarapan bermula?” Bagaimana anda boleh menjawab?',
          explanation:
              'Jawab masa dan tempat dahulu supaya tetamu tahu ke mana dan pukul berapa.',
        ),
        _QuizEntry(
          id: 1,
          prompt:
              'Perkhidmatan restoran: Tetamu berkata, “我对花生过敏” (Saya alah kepada kacang). Apakah yang perlu anda buat dahulu?',
          explanation:
              'Alahan melibatkan keselamatan: sahkan bahan dan tunjukkan anda mengambil berat.',
        ),
        _QuizEntry(
          id: 2,
          prompt:
              'Lawatan pemandu: Tetamu bertanya, “请问洗手间在哪里？” (Di manakah tandas?) Apa yang boleh anda katakan?',
          explanation:
              'Beri arah yang jelas dan tawarkan untuk membawa tetamu ke sana supaya mereka lebih tenang.',
        ),
        _QuizEntry(
          id: 3,
          prompt:
              'Kaunter kedai: Pelawat bertanya, “我可以试一下这件衣服吗？” (Boleh saya cuba baju ini?) Apakah balasan yang paling sopan?',
          explanation:
              'Balas permintaan dahulu, kemudian tunjukkan bilik persalinan dan bawa mereka ke sana; gunakan “请” untuk kesopanan.',
        ),
        _QuizEntry(
          id: 4,
          prompt:
              'Daftar masuk hotel: Tetamu menyerahkan pasport dan berkata, “我要办理入住” (Saya mahu daftar masuk). Bagaimana anda meminta untuk mengesahkan tempahan dengan sopan?',
          explanation:
              'Gunakan “请” dan “我帮您” daripada arahan langsung semasa mendaftar masuk tetamu.',
        ),
        _QuizEntry(
          id: 5,
          prompt:
              'Bil restoran: Tetamu berkata, “请帮我结账” (Tolong sediakan bil). Bagaimana anda boleh membalas?',
          explanation:
              '“好的 + 请稍等 + 我帮您处理” menunjukkan permintaan tetamu dihargai.',
        ),
      ];
  }
}

const List<_RoleScenario> _roleScenarios = <_RoleScenario>[
  _RoleScenario(
    id: 'hotelCheckin',
    titleZh: '酒店入住',
    titleEn: 'Hotel check-in',
    titleMs: 'Daftar masuk hotel',
    rounds: <_RoleRound>[
      _RoleRound(
        guest: '您好，我第一次来吉隆坡，已经订好房间了，想办理入住。',
        sample: '您好，欢迎入住！请把护照给我看一下，我帮您办理入住。',
        keywordGroups: <List<String>>[
          <String>['您好', '你好', '欢迎'],
          <String>['入住', '护照', '办理', '预订'],
        ],
      ),
      _RoleRound(
        guest: '请问早餐几点开始？在几楼吃？',
        sample: '早餐早上七点开始，在二楼餐厅。您坐电梯到二楼，出门右转就到了。',
        keywordGroups: <List<String>>[
          <String>['早餐', '七点', '7点', '七'],
          <String>['二楼', '餐厅', '2楼'],
        ],
      ),
      _RoleRound(
        guest: '我的房间水龙头坏了，可以帮我看一下吗？',
        sample: '非常抱歉给您带来不便。我马上帮您联系维修，或者给您换一个房间，可以吗？',
        keywordGroups: <List<String>>[
          <String>['抱歉', '不好意思', '对不起', '马上', '立刻', '帮您', '联系'],
          <String>['维修', '修', '换一个房间', '换房', '检查', '看一下'],
        ],
      ),
    ],
  ),
  _RoleScenario(
    id: 'restaurant',
    titleZh: '餐厅推荐与结账',
    titleEn: 'Restaurant recommendations and the bill',
    titleMs: 'Cadangan restoran dan bil',
    rounds: <_RoleRound>[
      _RoleRound(
        guest: '您好，我第一次来马来西亚，能推荐一道本地菜吗？',
        sample: '当然可以，您可以试试海南鸡饭或者沙爹，都是很受欢迎的本地菜。请问您喜欢吃辣吗？',
        keywordGroups: <List<String>>[
          <String>['推荐', '试试', '可以', '欢迎'],
          <String>['鸡饭', '沙爹', '咖喱', '本地菜', '菜'],
        ],
      ),
      _RoleRound(
        guest: '我对花生过敏，这道菜里面有花生吗？',
        sample: '谢谢您告诉我。我帮您确认一下，这道菜可以不加花生酱；为了安全，我也会再和厨房确认。',
        keywordGroups: <List<String>>[
          <String>['过敏', '花生', '确认', '注意', '小心'],
          <String>['没有', '不加', '换成', '厨房', '安全', '告诉'],
        ],
      ),
      _RoleRound(
        guest: '可以帮我结账吗？',
        sample: '好的，请稍等，我马上为您准备账单。请问您要一起结账还是分开结？',
        keywordGroups: <List<String>>[
          <String>['可以', '好的', '稍等', '马上'],
          <String>['结账', '账单', '一起', '分开', '准备'],
        ],
      ),
    ],
  ),
];
