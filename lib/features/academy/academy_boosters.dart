import 'academy_models.dart';

/// v0.9.3 加练关（每个现有节点补 1 个进阶听辨 + 1 个巩固开口）。
///
/// 由 `tools/build_academy_boosters.py` 从 `content/source/v093_academy.json` 生成；
/// 不改变原节点 id、图标、地图坐标或 8 岗位 / 5 地点的布局，只把每关练习量翻倍。
const Map<String, List<JourneyStage>> kAcademyBoosters = <String, List<JourneyStage>>{
  "job.pickup": <JourneyStage>[
    JourneyStage(
      id: "job.pickup.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "游客问行李放哪儿，导游这样回答。请选出最准确的意思。",
      ttsText: "行李请放在这里，我们十分钟后出发。",
      options: <StageOption>[
        StageOption("行李放在这里，十分钟后出发", correct: true, feedback: "「放在这里」和「十分钟后出发」都听到了。"),
        StageOption("行李要自己拿回家", feedback: "导游说的是放在这里，不是拿回家。"),
        StageOption("十分钟后到达机场", feedback: "原文说的是出发，不是到达。"),
      ],
      explanation: "听时间与动作：放行李 + 十分钟后出发。",
    ),
    JourneyStage(
      id: "job.pickup.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "行李请放在这里，我们十分钟后出发。十分钟后，我会提醒大家上车。",
        pinyin: "xíng lǐ qǐng fàng zài zhè lǐ，wǒ men shí fēn zhōng hòu chū fā。shí fēn zhōng hòu，wǒ huì tí xǐng dà jiā shàng chē。",
        keywords: <String>["行李", "放在这里", "十分钟", "上车"],
        tip: "「行李」的「行」读 xíng；两个「十分钟」之间稍作停顿。",
        targetSeconds: 18,
      ),
    ),
  ],
  "job.checkin": <JourneyStage>[
    JourneyStage(
      id: "job.checkin.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "前台说了什么？请选出最准确的理解。",
      ttsText: "请稍等，我帮您查一下预订，再为您安排房间。",
      options: <StageOption>[
        StageOption("前台正在查预订并安排房间", correct: true, feedback: "「查一下预订」和「安排房间」是两步。"),
        StageOption("客人需要自己查预订", feedback: "「我帮您查」是前台来查。"),
        StageOption("房间已经退掉了", feedback: "原文没有提到退房。"),
      ],
      explanation: "「稍等 + 我帮您查 + 再安排」是前台常用的安抚顺序。",
    ),
    JourneyStage(
      id: "job.checkin.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "请稍等，我帮您查一下预订。您的房间准备好了，我马上为您办理入住。",
        pinyin: "qǐng shāo děng，wǒ bāng nín chá yī xià yù dìng。nín de fáng jiān zhǔn bèi hǎo le，wǒ mǎ shàng wèi nín bàn lǐ rù zhù。",
        keywords: <String>["稍等", "预订", "房间", "办理入住"],
        tip: "「请稍等」放慢一点；「准备好了」的「了」读轻声。",
        targetSeconds: 18,
      ),
    ),
  ],
  "job.dining": <JourneyStage>[
    JourneyStage(
      id: "job.dining.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "客人不吃辣，服务员给了什么建议？",
      ttsText: "这道菜有一点辣，如果您不吃辣，可以换成清蒸的。",
      options: <StageOption>[
        StageOption("可以换成清蒸的做法", correct: true, feedback: "「换成清蒸的」就是替换做法。"),
        StageOption("不吃辣就不能点这道菜", feedback: "服务员没有拒绝，而是提供替换方案。"),
        StageOption("这道菜完全不辣", feedback: "原文说「有一点辣」。"),
      ],
      explanation: "先说明口味，再给替代做法，是餐饮服务的完整回应。",
    ),
    JourneyStage(
      id: "job.dining.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "这道菜有一点辣，如果您不吃辣，可以换成清蒸的，味道也很好。",
        pinyin: "zhè dào cài yǒu yì diǎn là，rú guǒ nín bù chī là，kě yǐ huàn chéng qīng zhēng de，wèi dào yě hěn hǎo。",
        keywords: <String>["一点辣", "不吃辣", "换成", "清蒸"],
        tip: "「有一点」自然连读；说到「清蒸」时嘴角放松，声音清楚。",
        targetSeconds: 18,
      ),
    ),
  ],
  "job.guide": <JourneyStage>[
    JourneyStage(
      id: "job.guide.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "听讲解，选出这座建筑的历史信息。",
      ttsText: "这座建筑建于十七世纪，曾是当地商人的仓库。",
      options: <StageOption>[
        StageOption("建于十七世纪，曾是商人的仓库", correct: true, feedback: "年代和用途都说对了。"),
        StageOption("建于十八世纪，曾是博物馆", feedback: "原文是十七世纪和仓库。"),
        StageOption("现在仍然是商人的仓库", feedback: "原文是「曾是」，表示过去。"),
      ],
      explanation: "听讲解时先抓年代，再抓用途；「曾是」提示后来已改变。",
    ),
    JourneyStage(
      id: "job.guide.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "这座建筑建于十七世纪，曾经是当地商人的仓库，现在已经改成博物馆。",
        pinyin: "zhè zuò jiàn zhù jiàn yú shí qī shì jì，céng jīng shì dāng dì shāng rén de cāng kù，xiàn zài yǐ jīng gǎi chéng bó wù guǎn。",
        keywords: <String>["十七世纪", "商人", "仓库", "博物馆"],
        tip: "「十七世纪」四个字连得紧一些；「曾经」和「现在」形成时间对比。",
        targetSeconds: 18,
      ),
    ),
  ],
  "job.shopping": <JourneyStage>[
    JourneyStage(
      id: "job.shopping.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "店员提供了哪两项信息？",
      ttsText: "这件商品今天打九折，您需要的话我帮您包起来。",
      options: <StageOption>[
        StageOption("今天九折，可以帮忙包装", correct: true, feedback: "折扣和包装服务都提到了。"),
        StageOption("商品买一送一", feedback: "原文是打九折，不是买一送一。"),
        StageOption("包装需要另外收费", feedback: "店员没有提到包装费。"),
      ],
      explanation: "销售话术常是「优惠 + 服务」两段式，先让对方知道好处。",
    ),
    JourneyStage(
      id: "job.shopping.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "这件商品今天打九折，如果您喜欢，我帮您包起来，再到柜台付款。",
        pinyin: "zhè jiàn shāng pǐn jīn tiān dǎ jiǔ zhé，rú guǒ nín xǐ huān，wǒ bāng nín bāo qǐ lái，zài dào guì tái fù kuǎn。",
        keywords: <String>["九折", "喜欢", "包起来", "付款"],
        tip: "「打九折」的「折」读 zhé；三个动作之间保持均匀停顿。",
        targetSeconds: 18,
      ),
    ),
  ],
  "job.transport": <JourneyStage>[
    JourneyStage(
      id: "job.transport.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "客人应该怎么走？",
      ttsText: "您在前面路口左转，走两分钟就能看到车站。",
      options: <StageOption>[
        StageOption("前面路口左转，约两分钟到车站", correct: true, feedback: "方向「左转」和时间「两分钟」都对。"),
        StageOption("在下一个路口右转，坐车两分钟", feedback: "原文是左转、走路两分钟。"),
        StageOption("一直往前走，两小时到车站", feedback: "没有「一直走」和「两小时」。"),
      ],
      explanation: "指路要同时说清方向、标志物和大概时间。",
    ),
    JourneyStage(
      id: "job.transport.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "您在前面路口左转，走两分钟就能看到车站；如果找不到，可以给我打电话。",
        pinyin: "nín zài qián miàn lù kǒu zuǒ zhuǎn，zǒu liǎng fēn zhōng jiù néng kàn dào chē zhàn；rú guǒ zhǎo bú dào，kě yǐ gěi wǒ dǎ diàn huà。",
        keywords: <String>["前面路口", "左转", "两分钟", "打电话"],
        tip: "「左转」的「转」读 zhuǎn；分号处停半拍，提醒更清楚。",
        targetSeconds: 18,
      ),
    ),
  ],
  "job.complaint": <JourneyStage>[
    JourneyStage(
      id: "job.complaint.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "面对投诉，工作人员准备怎么处理？",
      ttsText: "非常抱歉，我先帮您换一个房间，再查清楚是什么问题。",
      options: <StageOption>[
        StageOption("先换房，再查清楚原因", correct: true, feedback: "「先……再……」说明处理顺序。"),
        StageOption("先查原因，拒绝换房", feedback: "原文是先帮忙换房间。"),
        StageOption("让客人自己去找经理", feedback: "原文没有推给客人。"),
      ],
      explanation: "投诉处理先安抚并解决当下需求，再追查原因。",
    ),
    JourneyStage(
      id: "job.complaint.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "非常抱歉给您带来不便。我先帮您换一间房，然后请同事查清楚原因，稍后向您说明。",
        pinyin: "fēi cháng bào qiàn gěi nín dài lái bù biàn。wǒ xiān bāng nín huàn yì jiān fáng，rán hòu qǐng tóng shì chá qīng chǔ yuán yīn，shāo hòu xiàng nín shuō míng。",
        keywords: <String>["抱歉", "换一间房", "查清楚", "说明"],
        tip: "「非常抱歉」放慢、放低；「先……然后……」说出来会更有条理。",
        targetSeconds: 18,
      ),
    ),
  ],
  "job.emergency": <JourneyStage>[
    JourneyStage(
      id: "job.emergency.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "游客不舒服，导游安排了哪几件事？",
      ttsText: "请先到阴凉处休息，我马上联系医生，并把您的护照收好。",
      options: <StageOption>[
        StageOption("到阴凉处、联系医生、保管护照", correct: true, feedback: "三件事都听到了。"),
        StageOption("立刻让游客自己回酒店", feedback: "原文没有让游客独自回去。"),
        StageOption("先去购物，再联系医生", feedback: "没有提到购物。"),
      ],
      explanation: "应急时先安置人、再找医疗帮助，同时保管重要证件。",
    ),
    JourneyStage(
      id: "job.emergency.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "请先到阴凉处休息，不要着急。我马上联系医生，也会帮您联系家人和保险公司。",
        pinyin: "qǐng xiān dào yīn liáng chù xiū xī，bú yào zháo jí。wǒ mǎ shàng lián xì yī shēng，yě huì bāng nín lián xì jiā rén hé bǎo xiǎn gōng sī。",
        keywords: <String>["阴凉处", "不要着急", "医生", "家人", "保险"],
        tip: "「不要着急」语气平稳，能安慰对方；「联系」读 lián xì。",
        targetSeconds: 18,
      ),
    ),
  ],
  "place.kl": <JourneyStage>[
    JourneyStage(
      id: "place.kl.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "为什么推荐坐轻轨？",
      ttsText: "从酒店坐轻轨到市中心大约十五分钟，比打车更快。",
      options: <StageOption>[
        StageOption("轻轨约十五分钟，比打车快", correct: true, feedback: "时间和比较都说对了。"),
        StageOption("打车比轻轨快十五分钟", feedback: "比较方向听反了。"),
        StageOption("从这里走路到市中心十五分钟", feedback: "原文是坐轻轨，不是走路。"),
      ],
      explanation: "比较句要听清「比……更……」，否则会把结论听反。",
    ),
    JourneyStage(
      id: "place.kl.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "从酒店坐轻轨到市中心大约十五分钟，比打车更快，也不怕堵车，我建议您坐轻轨。",
        pinyin: "cóng jiǔ diàn zuò qīng guǐ dào shì zhōng xīn dà yuē shí wǔ fēn zhōng，bǐ dǎ chē gèng kuài，yě bú pà dǔ chē，wǒ jiàn yì nín zuò qīng guǐ。",
        keywords: <String>["轻轨", "市中心", "十五分钟", "堵车"],
        tip: "「轻轨」读 qīng guǐ；最后「建议您」放慢一点，更像在给建议。",
        targetSeconds: 18,
      ),
    ),
  ],
  "place.penang": <JourneyStage>[
    JourneyStage(
      id: "place.penang.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "游客应该怎样看壁画？",
      ttsText: "壁画分布在几条街里，您可以拿一张地图，边走边找。",
      options: <StageOption>[
        StageOption("拿地图在几条街里边走边找", correct: true, feedback: "「几条街」「拿地图」都提到了。"),
        StageOption("所有壁画都集中在一面墙上", feedback: "原文说分布在几条街里。"),
        StageOption("必须坐观光车才能看到", feedback: "没有提到观光车。"),
      ],
      explanation: "「分布 + 边走边找」说明地点分散，需要步行探索。",
    ),
    JourneyStage(
      id: "place.penang.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "这些壁画分布在几条街里，您可以拿一张免费地图，边走边找，慢慢拍照。",
        pinyin: "zhè xiē bì huà fēn bù zài jǐ tiáo jiē lǐ，nín kě yǐ ná yì zhāng miǎn fèi dì tú，biān zǒu biān zhǎo，màn màn pāi zhào。",
        keywords: <String>["壁画", "几条街", "免费地图", "拍照"],
        tip: "「边走边找」三个「边」轻快衔接；「慢慢拍照」语气温和。",
        targetSeconds: 18,
      ),
    ),
  ],
  "place.melaka": <JourneyStage>[
    JourneyStage(
      id: "place.melaka.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "关于红屋，哪一项说法正确？",
      ttsText: "红屋是荷兰殖民时期留下的建筑，也是马六甲的地标。",
      options: <StageOption>[
        StageOption("荷兰时期建筑，也是马六甲地标", correct: true, feedback: "历史和地位都说对了。"),
        StageOption("英国殖民时期建的普通住宅", feedback: "原文是荷兰时期，不是住宅。"),
        StageOption("马六甲唯一的历史建筑", feedback: "原文只说它是地标，没有说唯一。"),
      ],
      explanation: "听到「是……也是……」时，后面往往补上重要性或身份。",
    ),
    JourneyStage(
      id: "place.melaka.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "这座红屋是荷兰殖民时期留下的建筑，也是马六甲最有名的地标之一，很多游客都会在这里拍照。",
        pinyin: "zhè zuò hóng wū shì hé lán zhí mín shí qī liú xià de jiàn zhù，yě shì mǎ liù jiǎ zuì yǒu míng de dì biāo zhī yī，hěn duō yóu kè dū huì zài zhè lǐ pāi zhào。",
        keywords: <String>["红屋", "荷兰时期", "马六甲", "地标", "拍照"],
        tip: "「荷兰殖民时期」分两拍说清楚；「之一」不要漏掉，意思才准确。",
        targetSeconds: 18,
      ),
    ),
  ],
  "place.sabah": <JourneyStage>[
    JourneyStage(
      id: "place.sabah.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "看海行程遇到风浪，有哪些替代安排？",
      ttsText: "如果风浪太大，船公司会停航，我们可以改去雨林徒步。",
      options: <StageOption>[
        StageOption("停航时改去雨林徒步", correct: true, feedback: "停航和替代活动都说对了。"),
        StageOption("风浪大也一定继续出海", feedback: "原文明确说会停航。"),
        StageOption("改去购物中心买东西", feedback: "原文建议的是雨林徒步。"),
      ],
      explanation: "「如果……就……」给出条件与应对方案，听清条件很重要。",
    ),
    JourneyStage(
      id: "place.sabah.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "如果明天风浪太大，船公司会停航。我们可以改去雨林徒步，或者把出海改到后天，您觉得怎么样？",
        pinyin: "rú guǒ míng tiān fēng làng tài dà，chuán gōng sī huì tíng háng。wǒ men kě yǐ gǎi qù yǔ lín tú bù，huò zhě bǎ chū hǎi gǎi dào hòu tiān，nín jué de zěn me yàng？",
        keywords: <String>["风浪", "停航", "雨林", "后天"],
        tip: "「停航」读 tíng háng；最后一句是征询意见，句尾自然上扬。",
        targetSeconds: 18,
      ),
    ),
  ],
  "place.sarawak": <JourneyStage>[
    JourneyStage(
      id: "place.sarawak.extra_listening",
      kind: JourneyStageKind.listening,
      title: '进阶听辨',
      prompt: "参观长屋时，哪种做法符合当地礼仪？",
      ttsText: "进入长屋前要先脱鞋，拍照也要先征得屋主同意。",
      options: <StageOption>[
        StageOption("进门前脱鞋，拍照先征得同意", correct: true, feedback: "脱鞋与同意拍照都提到了。"),
        StageOption("可以直接进屋拍照，不用问", feedback: "原文说拍照要先征得同意。"),
        StageOption("必须穿鞋进入长屋", feedback: "原文说进入长屋前要先脱鞋。"),
      ],
      explanation: "「先……也要先……」提醒两条礼仪，都是尊重居民的表现。",
    ),
    JourneyStage(
      id: "place.sarawak.extra_speaking",
      kind: JourneyStageKind.speaking,
      title: '巩固开口',
      prompt: '把这段处理说得更完整、更自然，录音后对比示范。',
      speaking: SpeakingTask(
        targetZh: "参观长屋之前，请先脱鞋，拍照前也要征得屋主同意；我们要尊重当地居民的生活。",
        pinyin: "cān guān zhǎng wū zhī qián，qǐng xiān tuō xié，pāi zhào qián yě yào zhēng dé wū zhǔ tóng yì；wǒ men yào zūn zhòng dāng dì jū mín de shēng huó。",
        keywords: <String>["长屋", "脱鞋", "拍照", "同意", "尊重"],
        tip: "「征得同意」读 zhēng dé tóng yì；最后一句放慢，态度会显得更真诚。",
        targetSeconds: 18,
      ),
    ),
  ],
};

/// 给一个原节点追加加练关，其余元数据原样保留。
JourneyNode withAcademyBoosters(JourneyNode node) {
  final List<JourneyStage>? extra = kAcademyBoosters[node.id];
  if (extra == null || extra.isEmpty) {
    return node;
  }
  return JourneyNode(
    id: node.id,
    track: node.track,
    title: node.title,
    subtitle: node.subtitle,
    place: node.place,
    role: node.role,
    iconKey: node.iconKey,
    accentIndex: node.accentIndex,
    hook: node.hook,
    stages: <JourneyStage>[...node.stages, ...extra],
  );
}
