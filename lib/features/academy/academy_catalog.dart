import 'academy_models.dart';
import 'academy_places.dart';
import 'academy_boosters.dart';

export 'academy_places.dart';

/// 南洋通关 · 岗位线 8 关，每关八步：
/// 听辨门 → 词汇桥 → 句型拼图 → 角色对话 → 语音挑战 → Boss 关
/// → 进阶听辨 → 巩固开口（0.9.3 起每关加两步，地图仍是 8 关）。
///
/// 内容围绕马来西亚文旅一线真实流程编写，难度按 CEFR 任务难度标注在
/// 关卡副标题中，不参与解锁计算；地点线见 academy_places.dart。
final List<JourneyNode> kJobNodes = <JourneyNode>[
  withAcademyBoosters(_pickup),
  withAcademyBoosters(_checkin),
  withAcademyBoosters(_dining),
  withAcademyBoosters(_guide),
  withAcademyBoosters(_shopping),
  withAcademyBoosters(_transport),
  withAcademyBoosters(_complaint),
  withAcademyBoosters(_emergency),
];

const List<AcademyBadge> kAcademyBadges = <AcademyBadge>[
  AcademyBadge(id: 'first_step', title: '初次启程', description: '通过岗位线任意一关'),
  AcademyBadge(id: 'pickup_pro', title: '接机达人', description: '机场接机拿到 8 颗星以上'),
  AcademyBadge(id: 'culture_envoy', title: '文化小使者', description: '答对 3 道文化桥题目'),
  AcademyBadge(id: 'roleplay_star', title: '稳住现场', description: '完成一次「游客来了」情景角色扮演'),
  AcademyBadge(id: 'review_star', title: '回炉之星', description: '完成一次错题回炉'),
  AcademyBadge(id: 'streak_three', title: '三日不断', description: '连续学习 3 天'),
  AcademyBadge(id: 'daily_all', title: '今日全能', description: '一天内完成阿游的三项每日任务'),
  AcademyBadge(id: 'job_line', title: '岗位通关王', description: '通过岗位线全部 8 关'),
  AcademyBadge(id: 'place_line', title: '走遍南洋', description: '通过地点线全部 5 站'),
];

// ---------------------------------------------------------------------------
// 1. 机场接机
// ---------------------------------------------------------------------------
const JourneyNode _pickup = JourneyNode(
  id: 'job.pickup',
  track: JourneyTrack.job,
  title: '机场接机',
  subtitle: 'A1 入门 · 核对身份、接行李、说明安排',
  place: '吉隆坡国际机场',
  role: '导游 / 领队',
  iconKey: 'flight',
  accentIndex: 0,
  hook: '航班晚点，王先生一家推着行李走出来。先让对方安心，再把人带好。',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'job.pickup.listening',
      kind: JourneyStageKind.listening,
      title: '听音选人',
      prompt: '听一句，选出这句话最可能出现在哪个环节。',
      ttsText: '请问您是王先生吗？',
      options: <StageOption>[
        StageOption('接机时核对客人身份', correct: true, feedback: '对。举着接机牌核对姓名，是接机的第一步。'),
        StageOption('餐厅点单时询问人数', feedback: '点单时一般问「请问几位？」，不会问“是王先生吗”。'),
        StageOption('前台退房时提醒押金', feedback: '退房时更常说「请稍等，我帮您查一下押金」。'),
      ],
      explanation: '「请问您是……吗？」是在确认对方身份，接机举牌时最常用。',
    ),
    JourneyStage(
      id: 'job.pickup.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思连成一对。',
      pairs: <VocabPair>[
        VocabPair('接机牌', 'jiē jī pái', 'pickup sign', 'papan tanda jemputan'),
        VocabPair('行李', 'xíng li', 'luggage', 'bagasi'),
        VocabPair('出口', 'chū kǒu', 'exit', 'pintu keluar'),
        VocabPair('航班', 'háng bān', 'flight', 'penerbangan'),
      ],
    ),
    JourneyStage(
      id: 'job.pickup.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '按顺序点词块，拼出一句接机欢迎词。',
      chunks: <String>['欢迎来到', '马来西亚，', '我是', '您的', '导游。'],
      answer: '欢迎来到马来西亚，我是您的导游。',
      answerPinyin: 'Huānyíng lái dào Mǎláixīyà, wǒ shì nín de dǎoyóu.',
      explanation: '「欢迎来到 + 地点，我是您的 + 身份」是第一句就能建立信任的欢迎公式。',
    ),
    JourneyStage(
      id: 'job.pickup.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '角色对话',
      prompt: '客人因为晚到有点不好意思，你怎么接？',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '不好意思，飞机晚点了，让你们久等了。',
          replies: <StageOption>[
            StageOption('没关系，一路辛苦了。行李都齐了吗？我们先上车。',
                correct: true, feedback: '先体谅、再确认行李、再带路，信息完整又让人安心。'),
            StageOption('你怎么这么晚？我们等了很久。', feedback: '抱怨会让客人更紧张，先接住对方的歉意。'),
            StageOption('没关系。', feedback: '太短了，客人还在等你的下一步安排。'),
          ],
        ),
      ],
      explanation: '接机回应三件事：体谅对方、确认行李、给出下一步。',
    ),
    JourneyStage(
      id: 'job.pickup.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '看着句子，清楚、热情地说一遍。',
      speaking: SpeakingTask(
        targetZh: '欢迎来到马来西亚，我是您的导游，请问您是王先生吗？',
        pinyin: 'Huānyíng lái dào Mǎláixīyà, wǒ shì nín de dǎoyóu, qǐngwèn nín shì Wáng xiānsheng ma?',
        keywords: <String>['欢迎来到', '马来西亚', '导游', '王先生'],
        tip: '「欢迎来到」连读自然一点；最后一句「王先生」升调，表示礼貌询问。',
        targetSeconds: 15,
      ),
    ),
    JourneyStage(
      id: 'job.pickup.boss',
      kind: JourneyStageKind.boss,
      title: 'Boss 关 · 航班延误',
      prompt: '航班延误了，客人又担心又着急。两轮回应都要稳住。',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '我们的航班延误了三个小时，今天的行程怎么办？',
          replies: <StageOption>[
            StageOption('非常抱歉让您久等了。我先帮您联系酒店和餐厅，把晚餐时间往后调整，接下来的行程也会相应顺延。',
                correct: true, feedback: '先道歉安抚，再给具体安排，客人就知道下一步会怎样。'),
            StageOption('航班延误是航空公司的问题，不是我们的责任。', feedback: '先推责任会激化情绪。即使不是你的错，也要先接住客人的焦虑。'),
            StageOption('没关系的，反正今天也没什么行程。', feedback: '否定客人的担心，也没有说明安排。'),
          ],
        ),
        DialogueBeat(
          guest: '那今晚还能去夜市吗？',
          replies: <StageOption>[
            StageOption('可以，我们把夜市安排在晚饭后。如果您累了，也可以先回酒店休息，明天再去。',
                correct: true, feedback: '给出可行方案，也把选择权交还给客人。'),
            StageOption('不行，太晚了，哪里都不去了。', feedback: '直接拒绝没有解释，也没有替代方案。'),
            StageOption('夜市每天都开，什么时候去都可以。', feedback: '答非所问，客人问的是今晚的安排。'),
          ],
        ),
      ],
      explanation: 'Boss 关口诀：先道歉安抚 → 说清调整 → 给替代选择。',
    ),
  ],
);

// ---------------------------------------------------------------------------
// 2. 酒店入住
// ---------------------------------------------------------------------------
const JourneyNode _checkin = JourneyNode(
  id: 'job.checkin',
  track: JourneyTrack.job,
  title: '酒店入住',
  subtitle: 'A2 基础 · 入住登记、介绍设施、处理特别要求',
  place: '槟城乔治市',
  role: '酒店前台',
  iconKey: 'hotel',
  accentIndex: 1,
  hook: '客人有预订，想要安静的房间，还想晚一点退房。',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'job.checkin.listening',
      kind: JourneyStageKind.listening,
      title: '听音选人',
      prompt: '听前台说了什么，选出最合适的理解。',
      ttsText: '请出示您的护照，我帮您办理入住。',
      options: <StageOption>[
        StageOption('请您拿出护照，我现在为您办入住手续', correct: true, feedback: '「出示」就是拿出来给对方看。'),
        StageOption('请您先到房间休息，护照稍后再给', feedback: '入住登记需要先核对证件，不是先回房间。'),
        StageOption('请您退房时再把护照交给前台', feedback: '办理入住时才核对护照，不是退房。'),
      ],
      explanation: '「办理入住」＝ check in；「出示」＝ show / present。',
    ),
    JourneyStage(
      id: 'job.checkin.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思配成对。',
      pairs: <VocabPair>[
        VocabPair('预订', 'yù dìng', 'reservation', 'tempahan'),
        VocabPair('护照', 'hù zhào', 'passport', 'pasport'),
        VocabPair('房卡', 'fáng kǎ', 'room key card', 'kad kunci bilik'),
        VocabPair('押金', 'yā jīn', 'deposit', 'deposit'),
      ],
    ),
    JourneyStage(
      id: 'job.checkin.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '把前台的两条信息拼成一句完整的话。',
      chunks: <String>['您的房间', '在八楼，', '早餐', '从早上七点', '开始。'],
      answer: '您的房间在八楼，早餐从早上七点开始。',
      answerPinyin: 'Nín de fángjiān zài bā lóu, zǎocān cóng zǎoshang qī diǎn kāishǐ.',
      explanation: '介绍楼层和早餐时间，是入住时最常被问到的两条信息。',
    ),
    JourneyStage(
      id: 'job.checkin.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '角色对话',
      prompt: '客人到前台办理入住，请选最合适的前台回应。',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '您好，我有预订，现在可以办理入住吗？',
          replies: <StageOption>[
            StageOption('可以的，请出示您的护照，我帮您查一下预订。',
                correct: true, feedback: '先回应可以办理，再说明需要护照，流程清楚。'),
            StageOption('不可以，现在还没到时间。', feedback: '没有查预订就拒绝，也没有解释原因。'),
            StageOption('您好，请问几位？', feedback: '这是餐厅用语，不是入住回应。'),
          ],
        ),
      ],
      explanation: '入住第一步：确认可以办理 → 请客人出示护照 → 核对预订。',
    ),
    JourneyStage(
      id: 'job.checkin.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '用前台接待的语气，清楚地说出这句话。',
      speaking: SpeakingTask(
        targetZh: '您好，欢迎光临。请出示您的护照，我帮您办理入住。',
        pinyin: 'Nín hǎo, huānyíng guānglín. Qǐng chūshì nín de hùzhào, wǒ bāng nín bànlǐ rùzhù.',
        keywords: <String>['欢迎光临', '护照', '办理入住'],
        tip: '「欢迎光临」说得轻快一些；「请出示」的「请」不要吞掉，礼貌感就出来了。',
        targetSeconds: 15,
      ),
    ),
    JourneyStage(
      id: 'job.checkin.boss',
      kind: JourneyStageKind.boss,
      title: 'Boss 关 · 安静房与延迟退房',
      prompt: '客人连续提出两个特别要求，请在不失礼的前提下说明规则。',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '可以帮我们安排一间安静的房间吗？',
          replies: <StageOption>[
            StageOption('没问题，我帮您安排一间不靠电梯的房间。',
                correct: true, feedback: '直接给出具体安排，让客人放心。'),
            StageOption('所有房间都一样吵。', feedback: '消极回应，没有尝试解决。'),
            StageOption('这不是我的工作范围。', feedback: '推诿会让客人不满，可以先说明能帮什么。'),
          ],
        ),
        DialogueBeat(
          guest: '我们想延迟退房到下午两点，可以吗？',
          replies: <StageOption>[
            StageOption('可以的，延迟退房需要加收半天房费，我先帮您确认房间安排。',
                correct: true, feedback: '先答应协助，再清楚说明收费规则，既周到又不乱承诺。'),
            StageOption('当然可以，完全免费，几点走都行。', feedback: '不要随意承诺免费或无限延长时间。'),
            StageOption('退房是十二点，一分钟都不能多待。', feedback: '规则说对了但语气生硬，也没有给解决办法。'),
          ],
        ),
      ],
      explanation: '特别要求可以尽量满足，但收费与时限要说在前面。',
    ),
  ],
);

// ---------------------------------------------------------------------------
// 3. 餐饮服务
// ---------------------------------------------------------------------------
const JourneyNode _dining = JourneyNode(
  id: 'job.dining',
  track: JourneyTrack.job,
  title: '餐饮服务',
  subtitle: 'A2 基础 · 推荐菜、确认忌口、处理出餐问题',
  place: '吉隆坡',
  role: '餐厅服务员',
  iconKey: 'dining',
  accentIndex: 2,
  hook: '客人对花生过敏。一句“应该没有吧”，可能比上菜慢更危险。',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'job.dining.listening',
      kind: JourneyStageKind.listening,
      title: '听音选人',
      prompt: '听服务员问什么，选出正确的理解。',
      ttsText: '请问您对什么食物过敏吗？',
      options: <StageOption>[
        StageOption('询问客人有没有食物过敏', correct: true, feedback: '「过敏」是点餐时必须问清的安全信息。'),
        StageOption('询问客人想喝什么饮料', feedback: '问饮料会说「您要喝点什么？」。'),
        StageOption('询问客人一共几位', feedback: '问人数会说「请问几位？」。'),
      ],
      explanation: '「对……过敏」＝ be allergic to…，问清并备注可以避免严重风险。',
    ),
    JourneyStage(
      id: 'job.dining.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思配成对。',
      pairs: <VocabPair>[
        VocabPair('菜单', 'cài dān', 'menu', 'menu'),
        VocabPair('招牌菜', 'zhāo pai cài', 'signature dish', 'hidangan istimewa'),
        VocabPair('过敏', 'guò mǐn', 'allergy', 'alahan'),
        VocabPair('打包', 'dǎ bāo', 'takeaway', 'bungkus'),
      ],
    ),
    JourneyStage(
      id: 'job.dining.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '点单前先提醒客人辣度，把词块拼成一句。',
      chunks: <String>['这道菜', '有一点辣，', '您需要', '少辣吗？'],
      answer: '这道菜有一点辣，您需要少辣吗？',
      answerPinyin: 'Zhè dào cài yǒu yìdiǎn là, nín xūyào shǎo là ma?',
      explanation: '「有一点 + 形容词」让提醒听起来更委婉，后面接「您需要……吗？」把选择交给客人。',
    ),
    JourneyStage(
      id: 'job.dining.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '角色对话',
      prompt: '客人说对花生过敏。哪一句既礼貌又真正帮到客人？',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '我对花生过敏，哪些菜不能吃？',
          replies: <StageOption>[
            StageOption('沙爹通常配花生酱，建议您换别的菜。椰浆饭和沙爹可能有花生，我帮您问一下厨房。',
                correct: true, feedback: '指出风险菜，并主动向厨房确认，是负责任的服务。'),
            StageOption('应该没有吧，您放心吃。', feedback: '过敏可能危及生命，绝不能用“应该”来猜。'),
            StageOption('只有沙爹有花生，其他都可以。', feedback: '说得太绝对，没有核实酱料和配料。'),
          ],
        ),
      ],
      explanation: '过敏回应三步：说清高风险菜 → 建议替代 → 主动向厨房确认并备注。',
    ),
    JourneyStage(
      id: 'job.dining.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '向客人推荐今天的特色菜，语气要热情、清楚。',
      speaking: SpeakingTask(
        targetZh: '请问您要点什么？今天的特色菜是海南鸡饭。',
        pinyin: 'Qǐngwèn nín yào diǎn shénme? Jīntiān de tèsè cài shì Hǎinán jīfàn.',
        keywords: <String>['要点什么', '特色菜', '海南鸡饭'],
        tip: '「特色菜」重音放在「特」；句尾问句轻轻上扬。',
        targetSeconds: 12,
      ),
    ),
    JourneyStage(
      id: 'job.dining.boss',
      kind: JourneyStageKind.boss,
      title: 'Boss 关 · 出餐慢与过敏复核',
      prompt: '倒霉事一件接一件：菜上慢了，客人开始怀疑。两轮都要接住。',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '我们点的菜怎么还没来？',
          replies: <StageOption>[
            StageOption('非常抱歉让您久等了，我马上帮您催一下厨房。',
                correct: true, feedback: '先道歉，再给具体行动，客人的火气会降下来。'),
            StageOption('今天客人很多，您再等等吧。', feedback: '解释原因可以，但语气像在怪客人，也没说会帮忙。'),
            StageOption('已经下单了，不关我的事。', feedback: '推卸责任只会让投诉升级。'),
          ],
        ),
        DialogueBeat(
          guest: '这份菜里不会有花生吧？',
          replies: <StageOption>[
            StageOption('您放心，我已经特别备注花生过敏，并请厨师单独处理。我现在再帮您确认一次。',
                correct: true, feedback: '复述已做的安全动作，并再次核实，给客人真正的安心。'),
            StageOption('不会不会，肯定没有。', feedback: '空口保证没有依据，安全事项必须核对。'),
            StageOption('有一点花生也没关系吧，很香的。', feedback: '严重忽视客人的过敏风险，绝对不可取。'),
          ],
        ),
      ],
      explanation: '餐饮突发两条底线：出餐慢先道歉并行动；过敏必须备注、复核、不猜测。',
    ),
  ],
);

// ---------------------------------------------------------------------------
// 4. 景点讲解
// ---------------------------------------------------------------------------
const JourneyNode _guide = JourneyNode(
  id: 'job.guide',
  track: JourneyTrack.job,
  title: '景点讲解',
  subtitle: 'B1 进阶 · 成段介绍、回应追问、雨天改线',
  place: '马六甲',
  role: '景点讲解员',
  iconKey: 'guide',
  accentIndex: 3,
  hook: '刚开口讲红屋的历史，天就下起雨，游客开始问：还走吗？',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'job.guide.listening',
      kind: JourneyStageKind.listening,
      title: '听音选人',
      prompt: '听讲解员说什么，选出它最可能属于哪类讲解。',
      ttsText: '我们现在来到的是马六甲的荷兰红屋，它建于十七世纪。',
      options: <StageOption>[
        StageOption('景点历史与建筑介绍', correct: true, feedback: '地点 + 年代，是景点讲解的典型开场。'),
        StageOption('餐厅点单推荐', feedback: '没有菜名、口味或价格信息。'),
        StageOption('酒店入住登记', feedback: '没有证件、房卡或入住流程的信息。'),
      ],
      explanation: '讲解开场常给出「地点 + 年代 + 特色」，让游客马上知道自己在看什么。',
    ),
    JourneyStage(
      id: 'job.guide.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思配成对。',
      pairs: <VocabPair>[
        VocabPair('历史', 'lì shǐ', 'history', 'sejarah'),
        VocabPair('建筑', 'jiàn zhù', 'architecture / building', 'seni bina / bangunan'),
        VocabPair('观景台', 'guān jǐng tái', 'viewing deck', 'dek pemandangan'),
        VocabPair('世界遗产', 'shì jiè yí chǎn', 'World Heritage', 'Warisan Dunia'),
      ],
    ),
    JourneyStage(
      id: 'job.guide.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '把介绍文化融合的句子拼完整。',
      chunks: <String>['这座建筑', '融合了', '中式、马来式', '和欧式的', '风格。'],
      answer: '这座建筑融合了中式、马来式和欧式的风格。',
      answerPinyin: 'Zhè zuò jiànzhù rónghé le Zhōngshì, Mǎláishì hé Ōushì de fēnggé.',
      explanation: '「融合了 A、B 和 C 的风格」是介绍多元文化建筑的高频句式。',
    ),
    JourneyStage(
      id: 'job.guide.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '角色对话',
      prompt: '游客对红色建筑很好奇，怎样回应既有信息又有温度？',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '为什么这里的房子都是红色的？',
          replies: <StageOption>[
            StageOption('这些红屋建于十七世纪，是荷兰殖民时期留下来的建筑。后来政府把这一带统一漆成红色，现在成了马六甲的地标。',
                correct: true, feedback: '先给历史背景，再解释今天的样貌，信息完整、有条理。'),
            StageOption('因为它们本来就是红色的。', feedback: '只是重复现象，没有提供任何新信息。'),
            StageOption('这个我也不太清楚。', feedback: '坦诚不知道可以，但讲解员应尽量补充或引导后续查证。'),
          ],
        ),
      ],
      explanation: '讲解回应公式：直接回答 + 一两个具体事实 + 和眼前景物的联系。',
    ),
    JourneyStage(
      id: 'job.guide.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '像站在红屋前一样，平稳、有画面感地讲出这段介绍。',
      speaking: SpeakingTask(
        targetZh: '我们现在来到的是马六甲的荷兰红屋，它建于十七世纪，是荷兰殖民时期留下来的建筑。',
        pinyin: 'Wǒmen xiànzài lái dào de shì Mǎliùjiǎ de Hélán Hóngwū, tā jiàn yú shíqī shìjì, shì Hélán zhímín shíqī liú xiàlái de jiànzhù.',
        keywords: <String>['荷兰红屋', '十七世纪', '荷兰殖民时期', '建筑'],
        tip: '年代「十七世纪」读清楚；句间稍作停顿，让游客跟得上。',
        targetSeconds: 28,
      ),
    ),
    JourneyStage(
      id: 'job.guide.boss',
      kind: JourneyStageKind.boss,
      title: 'Boss 关 · 突然下雨',
      prompt: '户外讲解遇到大雨，游客开始担心行程。请连续处理两轮。',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '导游，下雨了，我们还要继续走吗？',
          replies: <StageOption>[
            StageOption('大家别着急，前面就有避雨的地方。我们先到室内休息十分钟，等雨小一点再继续，好吗？',
                correct: true, feedback: '先安抚，再给眼前可执行的安排，并征求大家意见。'),
            StageOption('这点雨没关系，继续走。', feedback: '没有考虑老人小孩的安全和感受。'),
            StageOption('那今天的行程取消吧。', feedback: '反应过度，没有尝试室内备选方案。'),
          ],
        ),
        DialogueBeat(
          guest: '那后面的行程来得及吗？',
          replies: <StageOption>[
            StageOption('来得及。如果雨一直不停，我会把户外景点换成室内博物馆，并提前通知大家。',
                correct: true, feedback: '给出时间判断和明确的备选计划，体现独立兜底能力。'),
            StageOption('不知道，看情况吧。', feedback: '太含糊，客人无法安心。'),
            StageOption('后面的行程不重要，取消也可以。', feedback: '没有尊重客人的行程安排。'),
          ],
        ),
      ],
      explanation: 'B1 的讲解员不只背稿：要能在突发中安抚、说明备选、并对安排负责。',
    ),
  ],
);

// ---------------------------------------------------------------------------
// 5. 购物支付
// ---------------------------------------------------------------------------
const JourneyNode _shopping = JourneyNode(
  id: 'job.shopping',
  track: JourneyTrack.job,
  title: '购物支付',
  subtitle: 'A2 基础 · 试穿试用、说明优惠与退税、处理支付失败',
  place: '吉隆坡',
  role: '免税店导购',
  iconKey: 'shopping',
  accentIndex: 4,
  hook: '客人想买礼物，却在收银台发现卡刷不了。怎么让这单不流失？',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'job.shopping.listening',
      kind: JourneyStageKind.listening,
      title: '听音选人',
      prompt: '听导购在介绍什么。',
      ttsText: '请问买满多少马币可以办理退税？',
      options: <StageOption>[
        StageOption('询问退税的消费门槛', correct: true, feedback: '「买满多少」问的是最低消费金额。'),
        StageOption('询问商品有没有其他颜色', feedback: '问颜色会说「有其他颜色吗？」。'),
        StageOption('询问收银台在哪里', feedback: '问地点会说「收银台在哪里？」。'),
      ],
      explanation: '退税条件与金额常由商家和海关规定，回答时要说明需符合当次政策、以现场为准。',
    ),
    JourneyStage(
      id: 'job.shopping.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思配成对。',
      pairs: <VocabPair>[
        VocabPair('退税', 'tuì shuì', 'tax refund', 'bayaran balik cukai'),
        VocabPair('收据', 'shōu jù', 'receipt', 'resit'),
        VocabPair('尺码', 'chǐ mǎ', 'size', 'saiz'),
        VocabPair('扫码', 'sǎo mǎ', 'scan a QR code', 'imbas kod QR'),
      ],
    ),
    JourneyStage(
      id: 'job.shopping.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '把收银时的提醒拼成一句。',
      chunks: <String>['付款时', '请出示', '您的护照', '和收据。'],
      answer: '付款时请出示您的护照和收据。',
      answerPinyin: 'Fùkuǎn shí qǐng chūshì nín de hùzhào hé shōujù.',
      explanation: '「……时请出示 A 和 B」适合提醒需要核对的证件与凭证。',
    ),
    JourneyStage(
      id: 'job.shopping.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '角色对话',
      prompt: '中国游客问能不能用微信支付，哪种回答最稳妥？',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '可以用微信支付吗？',
          replies: <StageOption>[
            StageOption('我们支持刷卡、扫码和现金。微信支付要看当时是否开通，我先帮您确认一下。',
                correct: true, feedback: '不夸大、不一口回绝，说明现有方式并主动核实。'),
            StageOption('当然可以，全马来西亚哪里都能用微信。', feedback: '不实承诺，容易在收银时产生更大误会。'),
            StageOption('不能用，这里没人用微信。', feedback: '太绝对，也没有提供其他支付方式。'),
          ],
        ),
      ],
      explanation: '支付方式要如实说明，并主动提供替代方案；不要对游客作不实保证。',
    ),
    JourneyStage(
      id: 'job.shopping.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '用导购的语气向客人介绍今天的优惠。',
      speaking: SpeakingTask(
        targetZh: '这款今天有优惠，您可以先试一下，喜欢的话我帮您包装。',
        pinyin: 'Zhè kuǎn jīntiān yǒu yōuhuì, nín kěyǐ xiān shì yíxià, xǐhuan de huà wǒ bāng nín bāozhuāng.',
        keywords: <String>['优惠', '试一下', '包装'],
        tip: '「喜欢的话」的「话」读轻声；语速别太快，给客人考虑时间。',
        targetSeconds: 15,
      ),
    ),
    JourneyStage(
      id: 'job.shopping.boss',
      kind: JourneyStageKind.boss,
      title: 'Boss 关 · 支付失败',
      prompt: '卡刷不了，客人开始着急。两轮都要给出办法。',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '我的卡刷不了，扫码也不行，怎么办？',
          replies: <StageOption>[
            StageOption('别着急，您可以试试另一张卡，或者用现金。旁边就有自动取款机，我也可以帮您联系发卡行。',
                correct: true, feedback: '先安抚，再列出多种可行办法和求助路径。'),
            StageOption('那您今天可能买不了了。', feedback: '过早放弃，没有提供任何替代方案。'),
            StageOption('是您的卡有问题，不是我们的问题。', feedback: '先把责任推给客人，体验很差。'),
          ],
        ),
        DialogueBeat(
          guest: '那退税单还能开吗？',
          replies: <StageOption>[
            StageOption('可以。只要您在同一家店消费满指定金额并出示护照，我现在就帮您办理。',
                correct: true, feedback: '给出条件与下一步；具体门槛以现场政策为准。'),
            StageOption('没付款当然什么都不行。', feedback: '态度生硬，也没有解释条件。'),
            StageOption('退税单随便开，不需要护照。', feedback: '不符合退税凭证要求，不能乱承诺。'),
          ],
        ),
      ],
      explanation: '支付突发：给替代方案；退税问题：说清条件与所需证件，以现场政策为准。',
    ),
  ],
);

// ---------------------------------------------------------------------------
// 6. 交通指引
// ---------------------------------------------------------------------------
const JourneyNode _transport = JourneyNode(
  id: 'job.transport',
  track: JourneyTrack.job,
  title: '交通指引',
  subtitle: 'A2 基础 · 指路、打车报价、堵车时解释路线',
  place: '槟城',
  role: '司机 / 旅游车向导',
  iconKey: 'transport',
  accentIndex: 5,
  hook: '客人赶时间去机场，前面却堵成了长龙。',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'job.transport.listening',
      kind: JourneyStageKind.listening,
      title: '听音选人',
      prompt: '听指路的话，选出正确方向。',
      ttsText: '您往前走，在第二个路口右转就到了。',
      options: <StageOption>[
        StageOption('先向前走，到第二个路口向右转', correct: true, feedback: '「往前走」＋「第二个路口」＋「右转」，三个信息都对上了。'),
        StageOption('先向后走，到第一个路口左转', feedback: '方向词听反了：是往前、第二个、右转。'),
        StageOption('一直走到底，不用转弯', feedback: '漏掉了“第二个路口右转”。'),
      ],
      explanation: '听方位抓三件事：方向（前后左右）、第几个路口、左转还是右转。',
    ),
    JourneyStage(
      id: 'job.transport.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思配成对。',
      pairs: <VocabPair>[
        VocabPair('路口', 'lù kǒu', 'intersection', 'persimpangan'),
        VocabPair('左转', 'zuǒ zhuǎn', 'turn left', 'pusing kiri'),
        VocabPair('右转', 'yòu zhuǎn', 'turn right', 'pusing kanan'),
        VocabPair('出租车', 'chū zū chē', 'taxi', 'teksi'),
      ],
    ),
    JourneyStage(
      id: 'job.transport.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '把指路的句子拼出来。',
      chunks: <String>['沿着', '这条路', '一直走，', '在十字路口', '左转。'],
      answer: '沿着这条路一直走，在十字路口左转。',
      answerPinyin: 'Yánzhe zhè tiáo lù yìzhí zǒu, zài shízì lùkǒu zuǒ zhuǎn.',
      explanation: '「沿着这条路一直走，在……左转／右转」是最清楚的指路公式。',
    ),
    JourneyStage(
      id: 'job.transport.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '角色对话',
      prompt: '客人一上车就问价钱。作为司机，怎么回答？',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '师傅，去双子塔要多少钱？',
          replies: <StageOption>[
            StageOption('打表走，大概二十马币。现在是高峰期，可能会多一点，路上堵的话时间也要久一些。',
                correct: true, feedback: '说明计价方式、预估费用，并提醒高峰变动，透明可信。'),
            StageOption('一百马币，不讲价。', feedback: '不说明计价方式，报价也与常规不符，容易被视为宰客。'),
            StageOption('不知道，到了再说。', feedback: '没有回答客人的价格问题。'),
          ],
        ),
      ],
      explanation: '报价三件事：计价方式（打表）、大致金额、可能影响价格或时间的因素。',
    ),
    JourneyStage(
      id: 'job.transport.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '提醒客人系好安全带，并告知大概车程。',
      speaking: SpeakingTask(
        targetZh: '请您系好安全带，我们大概二十分钟到酒店。',
        pinyin: 'Qǐng nín xìhǎo ānquándài, wǒmen dàgài èrshí fēnzhōng dào jiǔdiàn.',
        keywords: <String>['系好安全带', '二十分钟', '酒店'],
        tip: '「系好」连读；报时间时「二十分钟」中间略停。',
        targetSeconds: 12,
      ),
    ),
    JourneyStage(
      id: 'job.transport.boss',
      kind: JourneyStageKind.boss,
      title: 'Boss 关 · 高峰堵车',
      prompt: '客人很急，路况很堵。你既要回应情绪，也不能乱承诺。',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '我赶时间，能不能开快一点？',
          replies: <StageOption>[
            StageOption('我理解您赶时间。现在是高峰期，前面有点堵，我走另一条小路试试，看看能不能省十分钟；安全第一，请您系好安全带。',
                correct: true, feedback: '先共情，再给替代路线，同时守住安全底线。'),
            StageOption('好的，我飙车送您过去。', feedback: '决不能以安全为代价承诺超速。'),
            StageOption('没办法，等着吧。', feedback: '没有回应客人的焦虑，也没有尝试其他路线。'),
          ],
        ),
        DialogueBeat(
          guest: '那我会不会错过飞机？',
          replies: <StageOption>[
            StageOption('按现在的路况，我们还有时间。如果您愿意，我可以帮您查一下航班值机时间，必要时联系航空公司说明情况。',
                correct: true, feedback: '诚实评估并给出可执行的下一步，不空口保证。'),
            StageOption('肯定不会，放心吧。', feedback: '没有依据的绝对保证不可靠。'),
            StageOption('错过了也没办法。', feedback: '过于消极，没有提供帮助。'),
          ],
        ),
      ],
      explanation: '交通突发：共情 + 安全 + 可行备选；对时间只做有依据的估计。',
    ),
  ],
);

// ---------------------------------------------------------------------------
// 7. 投诉处理
// ---------------------------------------------------------------------------
const JourneyNode _complaint = JourneyNode(
  id: 'job.complaint',
  track: JourneyTrack.job,
  title: '投诉处理',
  subtitle: 'B1 进阶 · 倾听致歉、核实事实、给出补救',
  place: '吉隆坡',
  role: '客服 / 值班经理',
  iconKey: 'complaint',
  accentIndex: 0,
  hook: '客人订的是海景房，推开门却看见停车场。怒气值正在上升。',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'job.complaint.listening',
      kind: JourneyStageKind.listening,
      title: '听音选人',
      prompt: '听客服说什么，选出正确的理解。',
      ttsText: '非常抱歉给您的旅行带来不便，我马上帮您处理。',
      options: <StageOption>[
        StageOption('先道歉并承诺马上处理', correct: true, feedback: '「抱歉」＋「马上处理」正是投诉回应的第一步。'),
        StageOption('向客人解释这不是自己的错', feedback: '没有道歉或处理承诺。'),
        StageOption('告诉客人需要自己联系经理', feedback: '「我帮您处理」是主动承担，不是推给客人。'),
      ],
      explanation: '投诉回应先接情绪：道歉不是认错人，而是承认对方受了影响。',
    ),
    JourneyStage(
      id: 'job.complaint.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思配成对。',
      pairs: <VocabPair>[
        VocabPair('投诉', 'tóu sù', 'complaint', 'aduan'),
        VocabPair('抱歉', 'bào qiàn', 'apologise / sorry', 'minta maaf'),
        VocabPair('补偿', 'bǔ cháng', 'compensation', 'pampasan'),
        VocabPair('经理', 'jīng lǐ', 'manager', 'pengurus'),
      ],
    ),
    JourneyStage(
      id: 'job.complaint.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '把致歉与承诺拼成一句让人安心的话。',
      chunks: <String>['非常抱歉', '给您带来不便，', '我们一定会', '尽快处理。'],
      answer: '非常抱歉给您带来不便，我们一定会尽快处理。',
      answerPinyin: 'Fēicháng bàoqiàn gěi nín dàilái bùbiàn, wǒmen yídìng huì jǐnkuài chǔlǐ.',
      explanation: '「非常抱歉给您带来不便」比单纯说「对不起」更正式、更有同理心。',
    ),
    JourneyStage(
      id: 'job.complaint.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '角色对话',
      prompt: '客人投诉房型不对。哪一句既安抚又推进解决？',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '我订的是海景房，为什么窗外是停车场？',
          replies: <StageOption>[
            StageOption('非常抱歉，可能是房型安排出了差错。我先核对您的预订，如果确实有误，马上帮您换一间海景房，可以吗？',
                correct: true, feedback: '先道歉、不急着辩解，核实事实并给出明确补救。'),
            StageOption('您预订的时候可能没看清楚。', feedback: '先怪客人会让对方更愤怒，也没有核实订单。'),
            StageOption('所有房间都看得到海，停车场那边也算。', feedback: '强词夺理，不诚实。'),
          ],
        ),
      ],
      explanation: '投诉处理四步：倾听 → 致歉 → 核实 → 补救。不要先争对错。',
    ),
    JourneyStage(
      id: 'job.complaint.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '用真诚、稳定的语气说出这句投诉回应。',
      speaking: SpeakingTask(
        targetZh: '非常抱歉给您带来不便，请允许我了解一下具体情况，我一定尽力帮您解决。',
        pinyin: 'Fēicháng bàoqiàn gěi nín dàilái bùbiàn, qǐng yǔnxǔ wǒ liǎojiě yíxià jùtǐ qíngkuàng, wǒ yídìng jìnlì bāng nín jiějué.',
        keywords: <String>['抱歉', '具体情况', '解决'],
        tip: '「非常抱歉」语气放低、放慢；不要抢话，给客人被认真对待的感觉。',
        targetSeconds: 20,
      ),
    ),
    JourneyStage(
      id: 'job.complaint.boss',
      kind: JourneyStageKind.boss,
      title: 'Boss 关 · 退款迟迟不到',
      prompt: '客人越说越激动，还提到要上网投诉。两轮都要稳住并给路径。',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '退款拖了一个星期还没到，你们到底怎么回事？',
          replies: <StageOption>[
            StageOption('非常抱歉让您久等了，我完全理解您的心情。我现在就查一下退款进度，并请值班经理一起跟进，今天给您一个明确的答复。',
                correct: true, feedback: '先共情致歉，再给核查动作、升级路径和答复时限。'),
            StageOption('退款是银行处理的，我们也没办法。', feedback: '推给银行但没有主动协助核查。'),
            StageOption('您先冷静，生气解决不了问题。', feedback: '居高临下地要求客人冷静，会火上浇油。'),
          ],
        ),
        DialogueBeat(
          guest: '我要上网投诉你们，还要赔偿！',
          replies: <StageOption>[
            StageOption('这是您的权利，我尊重您的感受。在您决定之前，请先给我一点时间处理。关于补偿，我会把情况如实反映给经理，按酒店政策为您争取合理方案。',
                correct: true, feedback: '不威胁、不敷衍、不越权乱承诺，既尊重又守住边界。'),
            StageOption('那您去投诉吧，我们不怕。', feedback: '对抗只会升级矛盾。'),
            StageOption('好的，您说要多少钱我们都赔。', feedback: '未经授权乱承诺补偿，会给后续造成更大问题。'),
          ],
        ),
      ],
      explanation: 'B1 投诉处理：共情、核查、升级、答复时限；补偿按政策，不越权承诺。',
    ),
  ],
);

// ---------------------------------------------------------------------------
// 8. 应急求助
// ---------------------------------------------------------------------------
const JourneyNode _emergency = JourneyNode(
  id: 'job.emergency',
  track: JourneyTrack.job,
  title: '应急求助',
  subtitle: 'B1 进阶 · 走失、丢证件、身体不适，冷静给步骤',
  place: '沙巴亚庇',
  role: '导游 / 领队',
  iconKey: 'emergency',
  accentIndex: 1,
  hook: '集合时间到了，一位客人的家人还没回来，手机也打不通。',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'job.emergency.listening',
      kind: JourneyStageKind.listening,
      title: '听音选人',
      prompt: '听客人在求助什么。',
      ttsText: '我的护照不见了，可以帮我联系大使馆吗？',
      options: <StageOption>[
        StageOption('护照遗失，需要联系使领馆', correct: true, feedback: '「不见了」在这里表示遗失；「大使馆」是关键词。'),
        StageOption('护照过期了，需要续签', feedback: '客人说“不见了”，不是“过期了”。'),
        StageOption('想去大使馆办理退税', feedback: '退税在海关或指定柜台，不是大使馆。'),
      ],
      explanation: '境外遗失护照的常规步骤：回忆并寻找 → 到附近警局报案取得报失证明 → 联系使领馆咨询补办旅行证件。',
    ),
    JourneyStage(
      id: 'job.emergency.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思配成对。',
      pairs: <VocabPair>[
        VocabPair('急救', 'jí jiù', 'first aid', 'bantuan kecemasan'),
        VocabPair('报警', 'bào jǐng', 'report to the police', 'lapor polis'),
        VocabPair('迷路', 'mí lù', 'get lost', 'sesat'),
        VocabPair('大使馆', 'dà shǐ guǎn', 'embassy', 'kedutaan'),
      ],
    ),
    JourneyStage(
      id: 'job.emergency.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '把走失时交代给客人的两件事拼完整。',
      chunks: <String>['如果', '走散了，', '请马上', '给我打电话，', '并在原地等我。'],
      answer: '如果走散了，请马上给我打电话，并在原地等我。',
      answerPinyin: 'Rúguǒ zǒu sàn le, qǐng mǎshàng gěi wǒ dǎ diànhuà, bìng zài yuándì děng wǒ.',
      explanation: '条件句「如果……，请……」＋两个动作，既清楚又避免客人越走越远。',
    ),
    JourneyStage(
      id: 'job.emergency.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '角色对话',
      prompt: '客人和家人走散了，手机也没电。先接住哪一句？',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '我和家人走散了，手机也没电了，怎么办？',
          replies: <StageOption>[
            StageOption('您先别着急，我马上帮您联系。请告诉我您家人的姓名和穿着，我们先到服务台广播寻人，您跟我一起来。',
                correct: true, feedback: '安抚 + 收集关键信息 + 具体行动，并且不让客人再走散。'),
            StageOption('您自己再去刚才的地方找找看。', feedback: '让着急的客人独自离开，可能再次走散。'),
            StageOption('手机没电我也没办法。', feedback: '没有提供广播、服务台、充电等任何协助。'),
          ],
        ),
      ],
      explanation: '走失回应顺序：安抚 → 留在安全处 → 问清姓名穿着与最后出现地点 → 广播/联系安保。',
    ),
    JourneyStage(
      id: 'job.emergency.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '这是出发前要说的安全提醒，请说得清楚、有分量。',
      speaking: SpeakingTask(
        targetZh: '请大家注意安全，不要走出集合范围。如果走散了，请马上给我打电话。',
        pinyin: 'Qǐng dàjiā zhùyì ānquán, búyào zǒuchū jíhé fànwéi. Rúguǒ zǒu sàn le, qǐng mǎshàng gěi wǒ dǎ diànhuà.',
        keywords: <String>['注意安全', '集合范围', '走散', '打电话'],
        tip: '提醒时放慢语速，「马上」和电话号码要说得特别清楚。',
        targetSeconds: 20,
      ),
    ),
    JourneyStage(
      id: 'job.emergency.boss',
      kind: JourneyStageKind.boss,
      title: 'Boss 关 · 护照遗失',
      prompt: '客人的护照不见了，明天还要坐飞机。连续两轮，冷静给出路径。',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '我的护照不见了！明天还要坐飞机，怎么办？',
          replies: <StageOption>[
            StageOption('您先别着急，我们一起想办法。请先回想一下最后用护照是什么时候，我陪您回刚才的酒店和餐厅找一找，同时联系前台和导游群帮忙留意。',
                correct: true, feedback: '先安抚，再立刻做可逆的寻找步骤，并动员身边资源。'),
            StageOption('护照丢了就没办法了，您自己报警吧。', feedback: '态度冷漠，也没有陪同或指引。'),
            StageOption('别担心，肯定能找到。我先带大家去逛街。', feedback: '空口保证却不行动，还忽略了客人的紧急需求。'),
          ],
        ),
        DialogueBeat(
          guest: '如果找不到，明天还能上飞机吗？',
          replies: <StageOption>[
            StageOption('如果找不到，我们先到附近警察局报案，取得报失证明，再联系您的大使馆咨询补办旅行证件。同时联系航空公司和酒店说明情况，我会全程陪您处理。',
                correct: true, feedback: '给出正确顺序与关键凭证，也明确陪伴承诺；具体以警方、使领馆和航司要求为准。'),
            StageOption('没护照肯定不能飞，您只能改签。', feedback: '说得太绝对，没有提供报失证明、使领馆和航司协助等路径。'),
            StageOption('您先买一张新机票，护照的事以后再说。', feedback: '没有解决证件问题，建议也不可行。'),
          ],
        ),
      ],
      explanation: '应急处理不是背台词，而是让对方知道：现在做什么、下一步找谁、你会怎么陪。',
    ),
  ],
);

/// 岗位线查表。
JourneyNode? jobNodeById(String id) {
  for (final JourneyNode n in kJobNodes) {
    if (n.id == id) {
      return n;
    }
  }
  return null;
}


/// 两条线的全部关卡（岗位线在前，地点线在后）。
final List<JourneyNode> kJourneyNodes = <JourneyNode>[...kJobNodes, ...kPlaceNodes];

JourneyNode? nodeById(String id) {
  for (final JourneyNode n in kJourneyNodes) {
    if (n.id == id) {
      return n;
    }
  }
  return null;
}

JourneyStage? stageById(String id) {
  for (final JourneyNode n in kJourneyNodes) {
    for (final JourneyStage s in n.stages) {
      if (s.id == id) {
        return s;
      }
    }
  }
  return null;
}

/// 找某个阶段属于哪一关。
JourneyNode? nodeOfStage(String stageId) {
  for (final JourneyNode n in kJourneyNodes) {
    if (n.stages.any((JourneyStage s) => s.id == stageId)) {
      return n;
    }
  }
  return null;
}
