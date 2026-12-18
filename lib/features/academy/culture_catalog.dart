import 'academy_models.dart';

const String kGreetingCategory = '称呼与礼貌';
const String kVisitorHabitCategory = '游客习惯';
const String kReligionCategory = '宗教与饮食';
const String kLocalEtiquetteCategory = '本地礼仪';
const String kMisunderstandingCategory = '常见误解';

const List<String> kCultureCategories = <String>[
  kGreetingCategory,
  kVisitorHabitCategory,
  kReligionCategory,
  kLocalEtiquetteCategory,
  kMisunderstandingCategory,
];

/// 文化桥题库：判断、情景选择、错误示范纠偏。所有表述都是“常见做法/更稳妥
/// 的说法”，不把任何群体当成同一种人；面对具体客人，先观察、再询问。
const List<CultureCase> kCultureCases = <CultureCase>[
  // 1 称呼与礼貌
  CultureCase(
    id: 'culture.greet.title',
    category: kGreetingCategory,
    kind: '文化判断',
    title: '第一次见面怎么称呼',
    scenario: '客人姓王，是一位年长的女士，第一次见面就热情地拉着你聊天。称呼她，哪种最稳妥？',
    ttsText: '王女士，您好，欢迎光临。',
    options: <StageOption>[
      StageOption('王女士，您好！', correct: true, feedback: '正式又尊重，不认识时不会冒犯。'),
      StageOption('老王，你来啦！', feedback: '“老王”是熟人间的称呼，第一次见面太随意。'),
      StageOption('喂，那位。', feedback: '用“喂”称呼客人不礼貌。'),
    ],
    explanation: '初次见面可用「先生 / 女士」或「阿姨 / 叔叔」等亲切称呼，但要先观察年龄与对方反应；不确定就用「女士 / 先生」最稳妥。',
    takeaway: '先正式、后亲近：初次见面用「姓氏 + 女士 / 先生」不会错。',
  ),
  CultureCase(
    id: 'culture.greet.child',
    category: kGreetingCategory,
    kind: '情景选择',
    title: '怎么和亲子团的孩子们说话',
    scenario: '午餐时，一个六七岁的小朋友一直盯着你手里的甜品。',
    options: <StageOption>[
      StageOption('小朋友，你好呀！你想吃什么？先问问妈妈，好不好？', correct: true, feedback: '蹲下来、放慢语速，先打招呼并把决定权交还家长，亲切又有边界。'),
      StageOption('小不点，看什么看，走开。', feedback: '带有嫌弃的命令会吓到孩子，也让家长不舒服。'),
      StageOption('来，叔叔/阿姨直接给你一块，不用问妈妈。', feedback: '热情但越过了家长的边界，食物过敏等情况更应先问家长。'),
    ],
    explanation: '对孩子友好不等于越过家长；先问候、蹲下与孩子平视，再让家长参与决定。',
    takeaway: '对小朋友要亲切、清楚、慢一点；涉及食物和礼物，先问家长。',
  ),
  CultureCase(
    id: 'culture.greet.soften',
    category: kGreetingCategory,
    kind: '错误示范纠偏',
    title: '把“你听不懂吗”换成更礼貌的说法',
    scenario: '游客没听清你的指路，又问了一遍。下面哪一句更合适？',
    options: <StageOption>[
      StageOption('没关系，我再说一遍：您往前走，到第二个路口右转。', correct: true, feedback: '先安抚，再用更慢更清楚的方式重说，体现耐心和专业。'),
      StageOption('我刚才不是说了吗？你听不懂吗？', feedback: '反问带责备，会让客人尴尬甚至生气。'),
      StageOption('哎呀，算了算了，你自己看吧。', feedback: '不耐烦地放弃沟通，既不专业也不礼貌。'),
    ],
    explanation: '对方没听懂时，把原因归于语速、环境或自己的解释，而不是对方的理解能力；可以配合手势、地图或写下来。',
    takeaway: '听不懂不是客人的错：放慢、换成短句、借助手势和地图。',
  ),

  // 2 游客习惯
  CultureCase(
    id: 'culture.habit.hotwater',
    category: kVisitorHabitCategory,
    kind: '文化判断',
    title: '“有热水吗？”不是奇怪的要求',
    scenario: '一位中国游客问：“请问有热水吗？”最合适的回应是？',
    options: <StageOption>[
      StageOption('有的，我给您倒一杯温水；餐厅也可以提供热水，您需要吗？', correct: true, feedback: '不少中国游客习惯喝热水或温水，主动满足并确认温度，很贴心。'),
      StageOption('热水？只有宝宝才喝热水吧。', feedback: '嘲笑客人的习惯很不礼貌；饮食偏好没有高低。'),
      StageOption('没有，我们只有冰水。', feedback: '即使真的没有热水，也可以委婉说明并给替代选择，如常温水。'),
    ],
    explanation: '不少中国游客日常有喝热水、温水的习惯，这不是“奇怪”的要求。不同地区、不同年龄的客人习惯也不同，主动询问温度偏好即可。',
    takeaway: '饮品偏好先问一句：“您要热的、温的，还是冰的？”',
  ),
  CultureCase(
    id: 'culture.habit.pay',
    category: kVisitorHabitCategory,
    kind: '情景选择',
    title: '“可以微信支付吗？”',
    scenario: '游客掏出手机问能不能用微信支付或支付宝。你怎样回答最稳妥？',
    options: <StageOption>[
      StageOption('我们这里支持刷卡、本地扫码和现金。您常用的电子钱包我需要帮您确认一下今天是否支持，请稍等。', correct: true, feedback: '如实说明可用方式并主动核实，既不夸大也不生硬拒绝。'),
      StageOption('当然可以，全马来西亚都可以用微信。', feedback: '不实的绝对承诺会在付款时造成尴尬，也可能让客人误判预算。'),
      StageOption('不能用，你们中国人怎么都用这个。', feedback: '带有刻板印象的抱怨不礼貌，也没有提供其他支付方式。'),
    ],
    explanation: '在中国，微信支付和支付宝很普及，不少游客会自然地问能不能用；但在马来西亚并非所有商家都支持，本地 QR 支付、刷卡和现金更常见。正确做法是说明本店可用方式并帮忙确认。',
    takeaway: '不要假设“中国游客一定用某种支付”，也不要承诺未开通的方式；说明选择、主动核实。',
  ),
  CultureCase(
    id: 'culture.habit.reservation',
    category: kVisitorHabitCategory,
    kind: '错误示范纠偏',
    title: '预约、排队与“马上就好”',
    scenario: '游客提前预约了餐厅，也想开发票（收据）。哪种做法最得体？',
    options: <StageOption>[
      StageOption('核对预订信息并带位；结账时主动问：“请问需要收据吗？需要开公司抬头吗？”', correct: true, feedback: '提前预约的游客不少，核对预订能减少等待；主动询问收据需求也帮客人省事。'),
      StageOption('预约没用，先到先得。', feedback: '如果不接受预约就应提前说明规则，而不是让客人白等。'),
      StageOption('收据？不用吧，你又不报销。', feedback: '替客人决定不需要收据不合适；商务客人和家庭都可能需要凭证。'),
    ],
    explanation: '不少游客习惯提前预约、按号排队，也可能需要收据作报销或纪念。各地习惯不同，工作人员把本店规则讲清楚，并主动询问需求即可。',
    takeaway: '预约规则说清楚，排队有秩序，收据主动问。',
  ),

  // 3 宗教与饮食
  CultureCase(
    id: 'culture.food.halal',
    category: kReligionCategory,
    kind: '情景选择',
    title: '穆斯林客人问“这是清真的吗？”',
    scenario: '一位穆斯林游客询问餐厅的菜品是否清真。以下哪种回应最负责任？',
    options: <StageOption>[
      StageOption('这几道菜使用清真认证的肉类，厨房也分开处理，我可以带您看一下认证标识，您放心。', correct: true, feedback: '清楚说明肉类来源、认证与厨房处理，并愿意出示依据，尊重又专业。'),
      StageOption('没有猪肉就是清真的，放心吃。', feedback: '清真不只是“没有猪肉”，还涉及肉类来源、屠宰方式、酒和交叉接触等。'),
      StageOption('清真啊，应该差不多吧。', feedback: '用模糊猜测回答宗教饮食要求，既不尊重也可能造成信任危机。'),
    ],
    explanation: '清真（Halal）涉及肉类来源与认证、避免酒和猪源成分、厨具分开等。穆斯林客人对清真要求程度不同，最稳妥的是如实说明餐厅能确认到什么程度，不猜测、不夸大。',
    takeaway: '清真不等于“没有猪肉”：核验认证与配料，如实说明，绝不猜测。',
  ),
  CultureCase(
    id: 'culture.food.restrictions',
    category: kReligionCategory,
    kind: '文化判断',
    title: '“不吃猪肉”和“素食”不是一回事',
    scenario: '客人说：“我不吃猪肉。”你推荐了一道写着“素”的菜，但里面有猪油和鱼露。可以这样推荐吗？',
    options: <StageOption>[
      StageOption('不可以。我先问清是宗教原因、健康原因还是口味偏好，也确认是否吃蛋奶、鱼露和葱蒜，再推荐真正合适的菜。', correct: true, feedback: '不同原因对应不同严格程度：宗教、过敏、素食习惯都要分别确认，细致询问最尊重。'),
      StageOption('可以，反正没有大块猪肉。', feedback: '猪油、高汤、腌制配料也可能含猪源成分，不能只看有没有肉块。'),
      StageOption('所有素食都一样，随便点。', feedback: '素食也有蛋奶素、全素等区别，有些还不吃葱蒜；应当询问。'),
    ],
    explanation: '同一句“不吃猪肉”可能来自宗教、健康或口味；素食者也可能吃蛋奶、鱼露或不吃。不要用标签代替询问。',
    takeaway: '把菜单配料讲清楚，再问一句：“您吃蛋、奶或海鲜吗？需要完全素吗？”',
  ),
  CultureCase(
    id: 'culture.food.prayer',
    category: kReligionCategory,
    kind: '错误示范纠偏',
    title: '斋月与祈祷时间',
    scenario: '斋月期间，旅行团里的穆斯林客人在白天不吃不喝，下午想找地方祈祷。哪种安排更体贴？',
    options: <StageOption>[
      StageOption('主动询问是否需要祈祷时间和安静空间，白天避免在他们面前劝食劝饮；用餐和行程尽量避开日落后的开斋时间。', correct: true, feedback: '尊重斋戒与礼拜需要，又提前协调行程，既体贴又专业。'),
      StageOption('大家都吃，你也吃一点没关系。', feedback: '反复劝食劝饮会让守斋的客人很为难。'),
      StageOption('祈祷很快的，让他们在车上随便念念就好。', feedback: '轻视宗教仪式，也不了解需要朝向、净手和安静空间等基本条件。'),
    ],
    explanation: '斋月（Ramadan）期间，许多穆斯林从日出到日落禁食禁饮；每日五次礼拜中部分需要安静空间和定时。并非每位客人都会严格守斋，先询问意愿，再协调行程与餐厅时间。',
    takeaway: '不替客人决定守不守斋；先询问，再为祈祷、开斋时间留出弹性。',
  ),

  // 4 本地礼仪
  CultureCase(
    id: 'culture.local.mosque',
    category: kLocalEtiquetteCategory,
    kind: '情景选择',
    title: '带游客参观宗教场所',
    scenario: '要带一团游客参观清真寺或苏丹王宫等场所，哪种提醒最合适？',
    options: <StageOption>[
      StageOption('进入前提醒大家穿着得体，遮住肩膀和膝盖，按要求脱鞋，保持安静，不打扰正在礼拜的人；女性是否需要头巾以现场规定为准。', correct: true, feedback: '覆盖着装、鞋、声音与尊重礼拜，且提醒以现场规定为准，准确得体。'),
      StageOption('随便穿，进去拍短视频就行。', feedback: '不尊重宗教场所；一些地方对拍摄和着装都有明确要求。'),
      StageOption('男生不用注意，女生才要。', feedback: '着装要求对男女都有，不能只说一方；不同场所规定也有差异。'),
    ],
    explanation: '参观清真寺、寺庙、教堂等宗教场所通常要求衣着遮盖、脱鞋、保持安静、避免打扰礼拜，部分清真寺会为女性提供头巾或长袍。具体以现场规定为准。',
    takeaway: '进宗教场所：衣着端庄、遵从脱鞋与拍照规定、压低音量。',
  ),
  CultureCase(
    id: 'culture.local.hand',
    category: kLocalEtiquetteCategory,
    kind: '文化判断',
    title: '递东西用哪只手',
    scenario: '在马来西亚，给一位马来或印度裔长者递上一杯水、名片或找零，比较有礼貌的做法是？',
    options: <StageOption>[
      StageOption('尽量用右手，或双手递上，并微笑说“请”。', correct: true, feedback: '在不少马来与印度社群中，左手被视为不洁，右手或双手递物更显尊重。'),
      StageOption('用左手扔过去。', feedback: '用左手递物、扔东西都很失礼。'),
      StageOption('随便，哪只手都一样。', feedback: '虽然并非每个人都在意，但面对长者或初次见面，用右手/双手更稳妥。'),
    ],
    explanation: '在马来与印度文化中，右手常用于递接食物、名片和金钱；左手多用于清洁用途。用右手或双手递物，是马来西亚跨族群交往中常见而稳妥的礼仪。',
    takeaway: '递物接物：右手或双手，配一句「请」和眼神微笑。',
  ),
  CultureCase(
    id: 'culture.local.point',
    category: kLocalEtiquetteCategory,
    kind: '错误示范纠偏',
    title: '指路的手势与身体距离',
    scenario: '给游客指路时，下面哪种做法更符合本地礼仪？',
    options: <StageOption>[
      StageOption('用整只手掌或拇指方向示意，语气温和；不随意触摸他人头部，尤其对孩子，也不要拍打长辈肩膀。', correct: true, feedback: '头被视为尊贵部位，尤其是孩子；用整只手掌指方向比用食指指人更礼貌。'),
      StageOption('用食指指着对方鼻子说“那边”。', feedback: '用食指指人带挑衅意味，很多文化都视为失礼。'),
      StageOption('摸摸小孩的头表示喜欢，没关系。', feedback: '头部在许多文化与宗教中被视为神圣，随意触摸他人尤其是孩子的头可能冒犯。'),
    ],
    explanation: '马来西亚多元文化中都重视尊老与身体尊重：避免用食指指人，尽量用整只右手掌示意；不随意触碰头部；与异性保持适度距离。',
    takeaway: '指方向用整只手，不点人头、不摸别人的头。',
  ),

  // 5 常见误解
  CultureCase(
    id: 'culture.mis.negative',
    category: kMisunderstandingCategory,
    kind: '错误示范纠偏',
    title: '别让“没有”听起来像“别烦我”',
    scenario: '客人问：“请问有靠窗的位置吗？”现在刚好坐满了，哪种说法更让人舒服？',
    options: <StageOption>[
      StageOption('不好意思，现在靠窗的位置都坐满了。您愿意先坐这边吗？一有空位我马上帮您换。', correct: true, feedback: '先致歉、说明情况，再给替代和跟进，客人不会觉得被冷落。'),
      StageOption('没有。', feedback: '信息没错，但太短太冷，容易让客人觉得不被欢迎。'),
      StageOption('靠窗有什么好的，坐哪儿都一样。', feedback: '否定客人的偏好，显得不耐烦。'),
    ],
    explanation: '中文里只说“没有”有时会被听成生硬的拒绝。尤其服务场景，给出简短解释和替代方案，是礼貌也是专业。',
    takeaway: '坏消息三步说：不好意思 → 说明情况 → 给替代方案。',
  ),
  CultureCase(
    id: 'culture.mis.rush',
    category: kMisunderstandingCategory,
    kind: '情景选择',
    title: '客人动作慢，别催“快点”',
    scenario: '一位带着孩子的游客在柜台前慢慢找护照，后面有人在等。你怎么说？',
    options: <StageOption>[
      StageOption('没关系，您慢慢找，不着急。后面这位客人，麻烦您稍等一下，谢谢。', correct: true, feedback: '既让前面的客人安心，也照顾到后面的等待者，语气从容有秩序。'),
      StageOption('快点快点，没看到后面很多人吗？', feedback: '催促会让带孩子的家长更紧张，也显得不友善。'),
      StageOption('啧，怎么这么慢。', feedback: '叹气、翻白眼或咂嘴都很失礼，会直接伤害客人感受。'),
    ],
    explanation: '不少游客带着老人孩子，找证件、点餐慢很正常。用“您慢慢来，不着急”代替催促，同时向后排队者解释，能维护现场秩序。',
    takeaway: '把“快点”换成“您慢慢来”，再给等待的人一句交代。',
  ),
  CultureCase(
    id: 'culture.mis.price',
    category: kMisunderstandingCategory,
    kind: '文化判断',
    title: '谈价格：说“实惠”不说“没钱”',
    scenario: '游客觉得商品有点贵，看了看没有买。导购怎样说最得体？',
    options: <StageOption>[
      StageOption('没关系，您可以看看这一款，价格更实惠，功能也差不多；喜欢的话随时叫我。', correct: true, feedback: '尊重客人的预算与选择，给出更合适的替代，不施压也不评判。'),
      StageOption('没钱就别看了，浪费我时间。', feedback: '羞辱客人是最严重的失礼之一，也会损害店铺声誉。'),
      StageOption('这还嫌贵？我们这儿已经最便宜了。', feedback: '反问带嘲讽，会让客人难堪。'),
    ],
    explanation: '不同客人预算不同，觉得贵很正常。服务时用「更实惠」「性价比高」等中性词介绍选择，避免评价客人的经济能力，也不强行推销。',
    takeaway: '不评价客人的钱包；说“这款更实惠”，把选择留给客人。',
  ),
];

CultureCase? cultureCaseById(String id) {
  for (final CultureCase c in kCultureCases) {
    if (c.id == id) {
      return c;
    }
  }
  return null;
}
