import 'shift_models.dart';

/// 交班台的三个班次任务。
///
/// 同一套事实覆盖 A0 / A1 / A2：A0 只给完整句且最多选两句；A1 加入半句、
/// 可选动作和干扰项；A2 去掉护栏标签，改用压缩句。无论哪一档，都要靠实际
/// 做出的选择改变客人的反应、便笺和交班条，而不是靠背一句标准答案。
const List<ShiftTask> kShiftTasks = <ShiftTask>[
  _frontDeskChen,
  _fnbLin,
  _guideRain,
];

const ShiftTask _frontDeskChen = ShiftTask(
  id: 'frontdesk-chen',
  roleId: 'frontdesk',
  roleName: '酒店前台',
  title: '陈姐的入住',
  hook: '一位说中文的客人拖着两大箱行李，今晚要住下。',
  teaser: '入住、行李、明早叫车，一件都不能漏。',
  shiftLine: '夜班：前台 18:00–02:00',
  place: '吉隆坡 · 商务酒店大堂',
  guestName: '陈姐',
  materials: <ShiftMaterial>[
    ShiftMaterial(
      title: '预订信息',
      lines: <String>[
        '陈美玲 · 1 间双床房 · 今晚 1 晚',
        '房型：五楼双床房，无烟层',
        '押金已付；早餐 07:00 开始',
      ],
    ),
    ShiftMaterial(
      title: '前台便笺',
      lines: <String>[
        '早班七点交接',
        '客人明早七点前要出门',
      ],
    ),
  ],
  rounds: <ShiftRound>[
    ShiftRound(
      guestText: '你好，我订了今晚的房间，陈美玲。',
      requiredTags: <ShiftRequirement>[
        ShiftRequirement('greet', '问候客人'),
        ShiftRequirement('room', '确认房间'),
      ],
      chunks: <ShiftChunk>[
        ShiftChunk(
          id: 't1r1a',
          label: '问候',
          text: '您好，欢迎光临。',
          tags: <String>{'greet'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't1r1b',
          label: '确认房间',
          text: '您预订的房间已经留好了，我帮您办入住。',
          tags: <String>{'room'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't1r1c',
          label: '问候 · 体谅',
          text: '陈姐您好，一路上辛苦了。',
          tags: <String>{'greet'},
          tier: 1,
        ),
        ShiftChunk(
          id: 't1r1d',
          label: '核对预订',
          text: '预订信息我看到了，房间给您留着，这就办入住。',
          tags: <String>{'room'},
          tier: 1,
        ),
        ShiftChunk(
          id: 't1r1e',
          label: '核对证件',
          text: '我先跟您核对一下姓名和证件。',
          tags: <String>{'verify'},
          tier: 1,
          note: '已核对陈姐的姓名和证件。',
        ),
        ShiftChunk(
          id: 't1r1f',
          label: '交代早餐',
          text: '早餐七点到十点，在一楼餐厅。',
          tags: <String>{'breakfast'},
          tier: 2,
          note: '已告诉陈姐早餐七点开始。',
        ),
      ],
      guestReply: '谢谢，我这趟带了不少行李，房间在几楼？',
      notes: <String>['已为陈姐办理入住。'],
    ),
    ShiftRound(
      guestText: '谢谢，我这趟带了不少行李，房间在几楼？',
      requiredTags: <ShiftRequirement>[
        ShiftRequirement('floor', '告知楼层'),
        ShiftRequirement('luggage', '安排行李'),
      ],
      chunks: <ShiftChunk>[
        ShiftChunk(
          id: 't1r2a',
          label: '楼层',
          text: '您的房间在五楼，电梯在右手边。',
          tags: <String>{'floor'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't1r2b',
          label: '行李',
          text: '行李不少，我等会儿请同事帮您送上去。',
          tags: <String>{'luggage'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't1r2c',
          label: '楼层 · 电梯',
          text: '房间在五楼，电梯一出门就能看到。',
          tags: <String>{'floor'},
          tier: 1,
        ),
        ShiftChunk(
          id: 't1r2d',
          label: '行李 · 挂牌',
          text: '我给您开张行李牌，写好五楼房号，一会儿送上去。',
          tags: <String>{'luggage', 'tag'},
          tier: 1,
          note: '陈姐的行李已挂牌，写明送到五楼。',
        ),
        ShiftChunk(
          id: 't1r2e',
          label: '行李 · 直接送',
          text: '行李我帮您送到五楼房间，您先上楼休息。',
          tags: <String>{'luggage'},
          tier: 1,
        ),
        ShiftChunk(
          id: 't1r2f',
          label: '房间确认',
          text: '入住前我再跟您确认，房间里的用品都齐全。',
          tags: <String>{'check'},
          tier: 2,
          note: '已和陈姐确认房间用品齐全。',
        ),
      ],
      guestReply: '好，那就麻烦你了。',
      notes: <String>['陈姐住五楼，行李已安排送上楼。'],
    ),
    ShiftRound(
      guestText: '对了，我明天想早点出门，七点前能帮我叫车吗？',
      requiredTags: <ShiftRequirement>[
        ShiftRequirement('wakeup', '接住叫车需求'),
      ],
      chunks: <ShiftChunk>[
        ShiftChunk(
          id: 't1r3a',
          label: '答应叫车',
          text: '可以，明早七点前您下楼，我帮您叫车。',
          tags: <String>{'wakeup'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't1r3b',
          label: '说早餐',
          text: '早餐七点开始，您可以先吃早餐再出门。',
          tags: <String>{'breakfast'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't1r3c',
          label: '约定见面',
          text: '我记下您的房号，明早七点整在楼下等您。',
          tags: <String>{'wakeup', 'confirm'},
          tier: 1,
        ),
        ShiftChunk(
          id: 't1r3d',
          label: '今晚约车',
          text: '用车我今晚就帮您约好，明早七点前到。',
          tags: <String>{'wakeup', 'taxi'},
          tier: 1,
        ),
        ShiftChunk(
          id: 't1r3e',
          label: '写交接便笺',
          text: '叫车和早餐我写进交班便笺，早班交接不会漏。',
          tags: <String>{'handoff'},
          tier: 2,
          note: '叫车和早餐已写进交班便笺。',
        ),
      ],
      guestReply: '谢谢你，那我先上去了。',
      notes: <String>['陈姐明早七点前要出门，早班请留意。'],
    ),
  ],
  handoverFields: <ShiftHandoverField>[
    ShiftHandoverField(
      id: 'to',
      label: '交给谁',
      hint: '下一班要接着照应的人是谁？',
      options: <ShiftHandoverOption>[
        ShiftHandoverOption(
          id: 'morning-frontdesk',
          text: '早班前台：陈姐明早七点前要出门。',
          correct: true,
        ),
        ShiftHandoverOption(
          id: 'housekeeping',
          text: '客房部：明早七点前帮陈姐收拾房间。',
        ),
        ShiftHandoverOption(
          id: 'restaurant',
          text: '餐厅：明早七点为陈姐留座。',
        ),
      ],
    ),
    ShiftHandoverField(
      id: 'what',
      label: '客人今晚的情况',
      hint: '行李挂了牌就填挂牌；没挂牌就填已经答应送上去。',
      options: <ShiftHandoverOption>[
        ShiftHandoverOption(
          id: 'room-tag',
          text: '陈姐已入住五楼，行李挂了牌，稍后送到房间。',
          correct: true,
          whenTags: <String>{'tag'},
        ),
        ShiftHandoverOption(
          id: 'room-send',
          text: '陈姐已入住五楼，行李已经答应送上去。',
          correct: true,
          whenTags: <String>{'floor'},
          unlessTags: <String>{'tag'},
        ),
        ShiftHandoverOption(
          id: 'not-checked-in',
          text: '陈姐还没入住，行李先寄存在礼宾部。',
        ),
        ShiftHandoverOption(
          id: 'sixth-floor',
          text: '陈姐住在六楼，行李由同事送回一楼。',
        ),
      ],
    ),
    ShiftHandoverField(
      id: 'done',
      label: '已经答应陈姐的事',
      hint: '按最省心的一项填：约好车 ＞ 约好见面 ＞ 说过早餐 ＞ 只答应叫车。',
      options: <ShiftHandoverOption>[
        ShiftHandoverOption(
          id: 'taxi',
          text: '明早七点的车已经约好，会准时到。',
          correct: true,
          whenTags: <String>{'taxi'},
        ),
        ShiftHandoverOption(
          id: 'confirm',
          text: '已和陈姐约好明早七点整在楼下见。',
          correct: true,
          whenTags: <String>{'confirm'},
          unlessTags: <String>{'taxi'},
        ),
        ShiftHandoverOption(
          id: 'breakfast',
          text: '已告诉陈姐早餐七点开始。',
          correct: true,
          whenTags: <String>{'breakfast'},
          unlessTags: <String>{'taxi', 'confirm'},
        ),
        ShiftHandoverOption(
          id: 'promise',
          text: '已答应明早七点前在楼下帮陈姐叫车。',
          correct: true,
          whenTags: <String>{'wakeup'},
          unlessTags: <String>{'taxi', 'confirm', 'breakfast'},
        ),
      ],
    ),
    ShiftHandoverField(
      id: 'next',
      label: '还要早班做什么',
      hint: '写进便笺就按便笺核对；约了车就核对车；否则明早帮客人叫车。',
      options: <ShiftHandoverOption>[
        ShiftHandoverOption(
          id: 'handoff-note',
          text: '按交班便笺，核对叫车和早餐两件事。',
          correct: true,
          whenTags: <String>{'handoff'},
        ),
        ShiftHandoverOption(
          id: 'check-taxi',
          text: '核对明早七点的车，准时送陈姐出门。',
          correct: true,
          whenTags: <String>{'taxi'},
          unlessTags: <String>{'handoff'},
        ),
        ShiftHandoverOption(
          id: 'book-car',
          text: '明早七点前帮陈姐叫车。',
          correct: true,
          whenTags: <String>{'wakeup'},
          unlessTags: <String>{'taxi', 'handoff'},
        ),
        ShiftHandoverOption(
          id: 'take-bags',
          text: '明早把陈姐的行李取下来放到大堂。',
        ),
      ],
    ),
  ],
  completionLine: '早班拿着这张条，不用再问客人一遍。',
);

const ShiftTask _fnbLin = ShiftTask(
  id: 'fnb-peanut',
  roleId: 'fnb',
  roleName: '餐饮服务',
  title: '林先生的午餐',
  hook: '一份不要辣的椰浆饭，客人吃到一半突然说：我对花生过敏。',
  teaser: '忌口、重做、上菜时间，一句话都不能说错。',
  shiftLine: '午市：11:00–15:00',
  place: '吉隆坡 · 茶餐室',
  guestName: '林先生',
  materials: <ShiftMaterial>[
    ShiftMaterial(
      title: '点菜单',
      lines: <String>[
        '林先生 · 6 号桌',
        '椰浆饭 ×1（不要辣）',
        '备注：花生过敏',
      ],
    ),
    ShiftMaterial(
      title: '后厨便签',
      lines: <String>[
        '所有菜品不辣、不含花生',
        '重做需换干净锅具',
      ],
    ),
  ],
  rounds: <ShiftRound>[
    ShiftRound(
      guestText: '服务员，我点的那份椰浆饭不要辣，可以吗？',
      requiredTags: <ShiftRequirement>[
        ShiftRequirement('nospicy', '回应不要辣'),
        ShiftRequirement('check', '向厨房确认'),
      ],
      chunks: <ShiftChunk>[
        ShiftChunk(
          id: 't2r1a',
          label: '应答',
          text: '好的，林先生，这份椰浆饭不要辣。',
          tags: <String>{'nospicy'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't2r1b',
          label: '问厨房',
          text: '我马上去厨房确认一下，不放辣椒。',
          tags: <String>{'check'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't2r1c',
          label: '交代后厨',
          text: '好的，林先生，椰浆饭不要辣，我这就交代厨房。',
          tags: <String>{'nospicy', 'check'},
          tier: 1,
        ),
        ShiftChunk(
          id: 't2r1d',
          label: '辣椒酱分开',
          text: '我再让厨房把辣椒酱单独放，不拌进去。',
          tags: <String>{'check', 'sauce'},
          tier: 1,
          note: '已让厨房把辣椒酱单独放。',
        ),
        ShiftChunk(
          id: 't2r1e',
          label: '提醒花生',
          text: '您平时吃花生吗？这道菜配料里有花生。',
          tags: <String>{'peanut'},
          tier: 2,
          note: '已提醒林先生菜里有花生。',
        ),
      ],
      guestReply: '谢谢你，那其他配料没有问题吧？',
      notes: <String>['已记下：林先生的椰浆饭不要辣。'],
    ),
    ShiftRound(
      guestText: '等一下，我对花生过敏，这碗饭里没有花生吧？',
      requiredTags: <ShiftRequirement>[
        ShiftRequirement('allergy', '接住过敏信息'),
        ShiftRequirement('kitchen', '让厨房处理'),
      ],
      chunks: <ShiftChunk>[
        ShiftChunk(
          id: 't2r2a',
          label: '撤下重做',
          text: '您对花生过敏？这碗先别动，我请厨房重做一份不放花生的。',
          tags: <String>{'allergy', 'kitchen'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't2r2b',
          label: '换锅重做',
          text: '您对花生过敏？我马上请厨房用干净的锅重做，不放花生。',
          tags: <String>{'allergy', 'kitchen'},
          tier: 1,
          note: '厨房已用干净锅具重做一份。',
        ),
        ShiftChunk(
          id: 't2r2c',
          label: '逐项核对',
          text: '这碗我先撤走，再去跟厨房逐项确认配料。',
          tags: <String>{'allergy', 'kitchen', 'check'},
          tier: 1,
          note: '已跟厨房逐项核对配料，确认不含花生。',
        ),
        ShiftChunk(
          id: 't2r2d',
          label: '经理当面确认',
          text: '我请经理来跟您当面确认配料，也跟您道个歉。',
          tags: <String>{'manager'},
          tier: 2,
          note: '经理已向林先生当面确认配料。',
        ),
      ],
      guestReply: '麻烦你一定问清楚，我对花生过敏很严重。',
      notes: <String>['林先生对花生过敏，所有菜品不得含花生。'],
    ),
    ShiftRound(
      guestText: '那我的午饭呢？我赶时间，十分钟能好吗？',
      requiredTags: <ShiftRequirement>[
        ShiftRequirement('time', '给出上菜时间'),
      ],
      chunks: <ShiftChunk>[
        ShiftChunk(
          id: 't2r3a',
          label: '催菜',
          text: '我帮您催厨房，十分钟左右给您上。',
          tags: <String>{'time'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't2r3b',
          label: '换成清汤面',
          text: '您赶时间的话，我给您换一碗马上能上的清汤面，不辣也不含花生。',
          tags: <String>{'time', 'swap'},
          tier: 0,
          note: '午饭已换成清汤面，不辣、不含花生。',
        ),
        ShiftChunk(
          id: 't2r3c',
          label: '先上热茶',
          text: '我给您先上杯热茶，厨房十分钟内重新做好。',
          tags: <String>{'time', 'tea'},
          tier: 1,
          note: '已先上热茶，并答应十分钟内上菜。',
        ),
        ShiftChunk(
          id: 't2r3d',
          label: '分开操作',
          text: '花生的菜我们已经单独做，不会交叉。',
          tags: <String>{'allergy', 'separate'},
          tier: 1,
          note: '已向客人说明：过敏菜品分开操作。',
        ),
        ShiftChunk(
          id: 't2r3e',
          label: '经理申请折扣',
          text: '我跟经理说一声，今天这餐给您打个折。',
          tags: <String>{'comp'},
          tier: 2,
          note: '已向经理申请这餐折扣。',
        ),
      ],
      guestReply: '那就等十分钟吧，千万确认没有花生。',
      guestReplyByTag: <String, String>{
        'swap': '换成清汤面吧，麻烦快点，一定要没有花生。',
      },
      notes: <String>['十分钟内上菜，上菜前再复核一次花生过敏。'],
    ),
  ],
  handoverFields: <ShiftHandoverField>[
    ShiftHandoverField(
      id: 'to',
      label: '交给谁',
      hint: '下一班要接着照应的是谁？',
      options: <ShiftHandoverOption>[
        ShiftHandoverOption(
          id: 'next-waiter',
          text: '下一班的服务员：林先生还在等午饭。',
          correct: true,
        ),
        ShiftHandoverOption(
          id: 'greeter',
          text: '门口迎宾：带林先生去停车场。',
        ),
        ShiftHandoverOption(
          id: 'housekeeping',
          text: '客房部：给林先生换一间房。',
        ),
      ],
    ),
    ShiftHandoverField(
      id: 'what',
      label: '客人的忌口',
      hint: '客人这顿饭最不能碰的是什么？',
      options: <ShiftHandoverOption>[
        ShiftHandoverOption(
          id: 'peanut',
          text: '林先生对花生过敏，而且不吃辣。',
          correct: true,
          whenTags: <String>{'allergy'},
        ),
        ShiftHandoverOption(
          id: 'spicy-only',
          text: '林先生只是不爱吃辣，对花生不过敏。',
        ),
        ShiftHandoverOption(
          id: 'none',
          text: '林先生没有忌口，只要快点上菜。',
        ),
      ],
    ),
    ShiftHandoverField(
      id: 'done',
      label: '最后端上桌的菜',
      hint: '按便笺里最后确定的菜和做法填。',
      options: <ShiftHandoverOption>[
        ShiftHandoverOption(
          id: 'soup-noodles',
          text: '清汤面：不辣，也不含花生。',
          correct: true,
          whenTags: <String>{'swap'},
        ),
        ShiftHandoverOption(
          id: 'rice-redone',
          text: '重做的椰浆饭：不辣，不含花生。',
          correct: true,
          whenTags: <String>{'time'},
          unlessTags: <String>{'swap'},
        ),
        ShiftHandoverOption(
          id: 'rice-spicy',
          text: '原来的椰浆饭：带辣，也带花生。',
        ),
        ShiftHandoverOption(
          id: 'rice-peanut',
          text: '一份新换的椰浆饭：不辣，但有花生。',
        ),
      ],
    ),
    ShiftHandoverField(
      id: 'next',
      label: '还要下一班做什么',
      hint: '填还没做完、要下一班接手的事；有折扣就填折扣。',
      options: <ShiftHandoverOption>[
        ShiftHandoverOption(
          id: 'discount',
          text: '请经理确认给林先生这餐的折扣。',
          correct: true,
          whenTags: <String>{'comp'},
        ),
        ShiftHandoverOption(
          id: 'watch-dish',
          text: '盯紧林先生的菜：不放辣，也不含花生。',
          correct: true,
          whenTags: <String>{'allergy'},
          unlessTags: <String>{'comp'},
        ),
        ShiftHandoverOption(
          id: 'chili',
          text: '给林先生加一碟辣椒酱。',
        ),
        ShiftHandoverOption(
          id: 'peanut-candy',
          text: '给林先生送一份花生糖当甜点。',
        ),
      ],
    ),
  ],
  completionLine: '一张交班条，把过敏、菜色和待办说清楚。',
);

const ShiftTask _guideRain = ShiftTask(
  id: 'guide-rain',
  roleId: 'guide',
  roleName: '导游 / 领队',
  title: '雨天的山路',
  hook: '雨越下越大，团里还有一位腿脚不便的阿姨。',
  teaser: '改路线、照顾阿姨、赶四点半的接驳车。',
  shiftLine: '带团：观景台 → 午餐 → 接驳车',
  place: '槟城 · 升旗山景区',
  guestName: '李阿姨',
  materials: <ShiftMaterial>[
    ShiftMaterial(
      title: '行程单',
      lines: <String>[
        '路线：观景台 → 午餐 → 室内展馆',
        '接驳车：16:30 发车',
        '午餐点：展馆一楼',
      ],
    ),
    ShiftMaterial(
      title: '团队备注',
      lines: <String>[
        '李阿姨：腿脚不便，不能走台阶',
        '观景台步道：雨天湿滑',
        '景区接待：王师傅',
      ],
    ),
  ],
  rounds: <ShiftRound>[
    ShiftRound(
      guestText: '导游，雨越下越大了，我们还上观景台吗？',
      requiredTags: <ShiftRequirement>[
        ShiftRequirement('weather', '了解路况'),
        ShiftRequirement('plan', '给出安排'),
      ],
      chunks: <ShiftChunk>[
        ShiftChunk(
          id: 't3r1a',
          label: '问景区',
          text: '李阿姨，我先去问一下景区山路开不开放。',
          tags: <String>{'weather'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't3r1b',
          label: '备选路线',
          text: '如果路滑，我们就改去室内展馆。',
          tags: <String>{'plan'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't3r1c',
          label: '确认路况',
          text: '我刚问过，观景台步道还开放，但台阶很滑。',
          tags: <String>{'weather', 'info'},
          tier: 1,
          note: '已确认观景台步道开放但台阶湿滑。',
        ),
        ShiftChunk(
          id: 't3r1d',
          label: '改走展馆',
          text: '我们改走平缓的室内展馆，观景台等雨停再说。',
          tags: <String>{'plan', 'indoor'},
          tier: 1,
          note: '全团改走平缓的室内展馆路线。',
        ),
        ShiftChunk(
          id: 't3r1e',
          label: '发防滑鞋套',
          text: '我带了防滑鞋套，需要的客人先套上。',
          tags: <String>{'gear'},
          tier: 2,
          note: '已给需要的客人发防滑鞋套。',
        ),
        ShiftChunk(
          id: 't3r1f',
          label: '提醒收伞',
          text: '大家把伞收好，跟紧我，慢慢走。',
          tags: <String>{'safety'},
          tier: 2,
        ),
      ],
      guestReply: '那就听你的，安全第一。',
      notes: <String>['雨天路滑，行程以安全为先。'],
    ),
    ShiftRound(
      guestText: '那有位阿姨腿脚不太方便，她也能跟得上吗？',
      requiredTags: <ShiftRequirement>[
        ShiftRequirement('care', '照顾阿姨'),
        ShiftRequirement('route', '调整走法'),
      ],
      chunks: <ShiftChunk>[
        ShiftChunk(
          id: 't3r2a',
          label: '放慢带路',
          text: '我会放慢速度，带大家走平缓、不淋雨的室内路线。',
          tags: <String>{'care', 'route'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't3r2b',
          label: '扶阿姨',
          text: '李阿姨，我扶您走，慢慢来。',
          tags: <String>{'care'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't3r2c',
          label: '借轮椅',
          text: '我去借一辆轮椅，推着阿姨逛室内展馆。',
          tags: <String>{'care', 'route', 'wheelchair'},
          tier: 1,
          note: '已借到轮椅，李阿姨坐轮椅游览。',
        ),
        ShiftChunk(
          id: 't3r2d',
          label: '开无障碍通道',
          text: '我请展馆工作人员开无障碍通道，我们慢慢走。',
          tags: <String>{'care', 'route', 'access'},
          tier: 1,
          note: '已请展馆开好无障碍通道。',
        ),
        ShiftChunk(
          id: 't3r2e',
          label: '标出休息点',
          text: '我把路线上的休息点先标出来，走一段歇一段。',
          tags: <String>{'map', 'route'},
          tier: 2,
          note: '已标出路线休息点，走一段歇一段。',
        ),
      ],
      guestReply: '好，我走慢一点就行。',
      guestReplyByTag: <String, String>{
        'wheelchair': '有轮椅就太好了，我这腿走不了太久。',
        'access': '有平路和工作人员帮忙，我就放心了。',
      },
      notes: <String>['李阿姨腿脚不便，全程要慢行照顾。'],
    ),
    ShiftRound(
      guestText: '现在几点？我们还能赶上四点半的接驳车吗？',
      requiredTags: <ShiftRequirement>[
        ShiftRequirement('time', '确认时间'),
        ShiftRequirement('bus', '确认接驳车'),
      ],
      chunks: <ShiftChunk>[
        ShiftChunk(
          id: 't3r3a',
          label: '确认时间',
          text: '现在三点半，接驳车四点半开，我们四点到站等。',
          tags: <String>{'time', 'bus'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't3r3b',
          label: '宽慰节奏',
          text: '时间还够，我们慢慢走，不用跑。',
          tags: <String>{'pace'},
          tier: 0,
        ),
        ShiftChunk(
          id: 't3r3c',
          label: '确认来得及',
          text: '现在三点半，来得及；我陪大家慢慢走到接驳站。',
          tags: <String>{'time', 'bus'},
          tier: 1,
        ),
        ShiftChunk(
          id: 't3r3d',
          label: '联系司机',
          text: '我给车队打电话，请司机四点十分到展馆门口接。',
          tags: <String>{'bus', 'call'},
          tier: 1,
          note: '已联系车队：司机四点十分到展馆门口接。',
        ),
        ShiftChunk(
          id: 't3r3e',
          label: '清点人数',
          text: '我数一下人数，到齐就出发。',
          tags: <String>{'count', 'time'},
          tier: 2,
          note: '已清点人数，全团到齐。',
        ),
        ShiftChunk(
          id: 't3r3f',
          label: '分瓶装水',
          text: '我去拿几瓶水，路上大家补充一下。',
          tags: <String>{'water'},
          tier: 2,
        ),
      ],
      guestReply: '那我们慢慢走过去，别让阿姨累着。',
      guestReplyByTag: <String, String>{
        'call': '那就麻烦你跟车队说一声。',
      },
      notes: <String>['已确认时间：三点半出发，赶四点半的接驳车。'],
    ),
  ],
  handoverFields: <ShiftHandoverField>[
    ShiftHandoverField(
      id: 'to',
      label: '交给谁',
      hint: '下一班要在哪里接这个团？',
      options: <ShiftHandoverOption>[
        ShiftHandoverOption(
          id: 'wang',
          text: '景区接待处王师傅：李阿姨的团要上接驳车。',
          correct: true,
        ),
        ShiftHandoverOption(
          id: 'hotel',
          text: '酒店前台：李阿姨的团要退房。',
        ),
        ShiftHandoverOption(
          id: 'restaurant',
          text: '餐厅经理：李阿姨的团要用午餐。',
        ),
      ],
    ),
    ShiftHandoverField(
      id: 'what',
      label: '今天为什么改路线',
      hint: '根据实际选定的路线填：已经改走室内展馆，还是只备选？',
      options: <ShiftHandoverOption>[
        ShiftHandoverOption(
          id: 'indoor',
          text: '下雨台阶滑，全团改走室内展馆。',
          correct: true,
          whenTags: <String>{'indoor'},
        ),
        ShiftHandoverOption(
          id: 'maybe',
          text: '下雨路滑，备选室内展馆，观景台待定。',
          correct: true,
          whenTags: <String>{'plan'},
          unlessTags: <String>{'indoor'},
        ),
        ShiftHandoverOption(
          id: 'hot',
          text: '天气太热，大家不想走路。',
        ),
        ShiftHandoverOption(
          id: 'traffic',
          text: '交通堵塞，接驳车进不来。',
        ),
      ],
    ),
    ShiftHandoverField(
      id: 'done',
      label: '对阿姨的安排',
      hint: '有几项安排时，填最省力的那项：轮椅 ＞ 无障碍通道 ＞ 纯放慢。',
      options: <ShiftHandoverOption>[
        ShiftHandoverOption(
          id: 'wheelchair',
          text: '已借好轮椅，带阿姨走平缓路线。',
          correct: true,
          whenTags: <String>{'wheelchair'},
        ),
        ShiftHandoverOption(
          id: 'access',
          text: '已请展馆开好无障碍通道，放慢脚步。',
          correct: true,
          whenTags: <String>{'access'},
          unlessTags: <String>{'wheelchair'},
        ),
        ShiftHandoverOption(
          id: 'slow',
          text: '全程放慢脚步，走平缓路线照顾阿姨。',
          correct: true,
          whenTags: <String>{'route'},
          unlessTags: <String>{'wheelchair', 'access'},
        ),
        ShiftHandoverOption(
          id: 'self',
          text: '让阿姨自己慢慢走，大家在车上等她。',
        ),
      ],
    ),
    ShiftHandoverField(
      id: 'next',
      label: '接下来要对接谁',
      hint: '打过电话给司机就填司机；借了轮椅就填服务台；都没做才填四点半的车。',
      options: <ShiftHandoverOption>[
        ShiftHandoverOption(
          id: 'driver-now',
          text: '接驳车司机：四点十分到展馆门口接团。',
          correct: true,
          whenTags: <String>{'call'},
        ),
        ShiftHandoverOption(
          id: 'visitor-center',
          text: '展馆服务台：归还借来的轮椅。',
          correct: true,
          whenTags: <String>{'wheelchair'},
          unlessTags: <String>{'call'},
        ),
        ShiftHandoverOption(
          id: 'bus-stop',
          text: '接驳车司机：四点半在接驳车站等团。',
          correct: true,
          whenTags: <String>{'bus'},
          unlessTags: <String>{'call', 'wheelchair'},
        ),
        ShiftHandoverOption(
          id: 'lunch',
          text: '餐厅：留一桌四点半的团餐。',
        ),
      ],
    ),
  ],
  completionLine: '天气、路线、阿姨和车，下一班看一眼就明白。',
);

ShiftTask? shiftTaskById(String id) {
  for (final ShiftTask task in kShiftTasks) {
    if (task.id == id) return task;
  }
  return null;
}
