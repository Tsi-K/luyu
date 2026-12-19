import 'academy_models.dart';
import 'academy_boosters.dart';

/// 南洋通关 · 地点线 5 站：把语言放进目的地文化里。
/// 每站七步（听、词、句、情境、开口，加进阶听辨与巩固开口），不做 Boss 关。
final List<JourneyNode> kPlaceNodes = <JourneyNode>[
  withAcademyBoosters(_kualaLumpur),
  withAcademyBoosters(_penang),
  withAcademyBoosters(_melaka),
  withAcademyBoosters(_sabah),
  withAcademyBoosters(_sarawak),
];

const JourneyNode _kualaLumpur = JourneyNode(
  id: 'place.kl',
  track: JourneyTrack.place,
  title: '吉隆坡',
  subtitle: 'A2 基础 · 多元都会与茨厂街烟火气',
  place: '雪兰莪 · 联邦直辖区',
  role: '城市向导',
  iconKey: 'city',
  accentIndex: 0,
  hook: '一边是双峰塔的玻璃幕墙，一边是百年老街的咖啡香。',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'place.kl.listening',
      kind: JourneyStageKind.listening,
      title: '听辨门',
      prompt: '听一句城市介绍，选出它描述的城市特点。',
      ttsText: '欢迎来到吉隆坡，这里既有高楼，也有百年老街。',
      options: <StageOption>[
        StageOption('现代高楼与历史老街并存', correct: true, feedback: '「既有……也有……」说明两种风貌同时存在。'),
        StageOption('整座城市只有森林和瀑布', feedback: '没有提到森林或瀑布。'),
        StageOption('这里禁止车辆通行', feedback: '介绍里没有提到交通限制。'),
      ],
      explanation: '吉隆坡既有国油双峰塔等现代地标，也有茨厂街、独立广场等历史街区。',
    ),
    JourneyStage(
      id: 'place.kl.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思配成对。',
      pairs: <VocabPair>[
        VocabPair('双峰塔', 'shuāng fēng tǎ', 'Petronas Twin Towers', 'Menara Berkembar Petronas'),
        VocabPair('夜市', 'yè shì', 'night market', 'pasar malam'),
        VocabPair('轻轨', 'qīng guǐ', 'light rail (LRT)', 'tren ringan (LRT)'),
        VocabPair('多元', 'duō yuán', 'diverse', 'pelbagai'),
      ],
    ),
    JourneyStage(
      id: 'place.kl.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '把介绍吉隆坡两种风貌的句子拼完整。',
      chunks: <String>['吉隆坡', '既有', '现代化的高楼，', '也保留了', '充满烟火气的老街。'],
      answer: '吉隆坡既有现代化的高楼，也保留了充满烟火气的老街。',
      answerPinyin: 'Jílóngpō jì yǒu xiàndàihuà de gāolóu, yě bǎoliú le chōngmǎn yānhuǒqì de lǎojiē.',
      explanation: '「既有 A，也保留了 B」可以介绍一个地方的两面，不只说“很漂亮”。',
    ),
    JourneyStage(
      id: 'place.kl.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '情景对话',
      prompt: '游客想从双子塔去独立广场，你会怎么建议？',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '请问去独立广场远吗？打车还是坐轻轨方便？',
          replies: <StageOption>[
            StageOption('不远，坐轻轨大概几站就到了。如果现在堵车，坐轻轨会更省时间；我带您去附近的站。',
                correct: true, feedback: '给出距离、比较两种方式并结合路况，实用又具体。'),
            StageOption('很近，走路五分钟。', feedback: '距离信息不准确会误导游客，不能凭感觉乱说。'),
            StageOption('不知道，您自己看地图吧。', feedback: '作为向导回应太冷淡，也没有帮忙。'),
          ],
        ),
      ],
      explanation: '指路时给距离、交通方式和实时因素（堵车、天气），比只说“不远”更有帮助。',
    ),
    JourneyStage(
      id: 'place.kl.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '向第一次来吉隆坡的游客介绍这座城市。',
      speaking: SpeakingTask(
        targetZh: '吉隆坡是马来西亚的首都，这里可以参观国油双峰塔，也可以去茨厂街品尝美食。',
        pinyin: 'Jílóngpō shì Mǎláixīyà de shǒudū, zhèlǐ kěyǐ cānguān Guóyóu Shuāngfēngtǎ, yě kěyǐ qù Cíchǎngjiē pǐncháng měishí.',
        keywords: <String>['首都', '国油双峰塔', '茨厂街', '美食'],
        tip: '「双峰塔」三个字连得紧一点；介绍两个去处时稍作停顿。',
        targetSeconds: 18,
      ),
    ),
  ],
);

const JourneyNode _penang = JourneyNode(
  id: 'place.penang',
  track: JourneyTrack.place,
  title: '槟城',
  subtitle: 'A2 基础 · 壁画街、老店屋与娘惹文化',
  place: '槟城 · 乔治市',
  role: '街区向导',
  iconKey: 'art',
  accentIndex: 1,
  hook: '转角一面墙，画的可能是整条街的故事。',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'place.penang.listening',
      kind: JourneyStageKind.listening,
      title: '听辨门',
      prompt: '听一句介绍，选出它说的地点。',
      ttsText: '槟城的乔治市以壁画和老街闻名。',
      options: <StageOption>[
        StageOption('槟城乔治市', correct: true, feedback: '开头就说「槟城的乔治市」，抓地名关键词。'),
        StageOption('马六甲鸡场街', feedback: '鸡场街以夜市和老店屋闻名，但这句话没有提到马六甲。'),
        StageOption('沙巴亚庇', feedback: '这句话没有提到海岛或日落。'),
      ],
      explanation: '乔治市是槟城首府，2008 年与马六甲一同列入联合国教科文组织世界遗产名录。',
    ),
    JourneyStage(
      id: 'place.penang.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思配成对。',
      pairs: <VocabPair>[
        VocabPair('壁画', 'bì huà', 'mural', 'lukisan dinding'),
        VocabPair('老街', 'lǎo jiē', 'old street', 'jalan lama'),
        VocabPair('娘惹', 'niáng rě', 'Peranakan (Nyonya)', 'Nyonya / Peranakan'),
        VocabPair('叻沙', 'lè shā', 'laksa', 'laksa'),
      ],
    ),
    JourneyStage(
      id: 'place.penang.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '把介绍壁画街的句子拼完整。',
      chunks: <String>['乔治市的壁画', '讲述着', '老街的故事，', '很多游客', '喜欢在这里拍照。'],
      answer: '乔治市的壁画讲述着老街的故事，很多游客喜欢在这里拍照。',
      answerPinyin: 'Qiáozhìshì de bìhuà jiǎngshù zhe lǎojiē de gùshì, hěn duō yóukè xǐhuan zài zhèlǐ pāizhào.',
      explanation: '「讲述着……的故事」让介绍从“有什么”升级到“它意味着什么”。',
    ),
    JourneyStage(
      id: 'place.penang.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '情景对话',
      prompt: '游客请你帮忙拍照，怎样回应既热情又尊重路人？',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '可以帮我在这幅壁画前拍张照吗？',
          replies: <StageOption>[
            StageOption('当然可以，您站到这边光线更好。我帮您把整幅壁画都拍进去，这样可以吗？',
                correct: true, feedback: '热情答应，还给站位建议并确认构图；拍照前也可以留意不要挡到其他游客和居民。'),
            StageOption('可以，不过你要快点，我很忙。', feedback: '答应得不耐烦，让人不舒服。'),
            StageOption('不行，壁画不能拍照。', feedback: '公共街区的壁画通常可以拍照，不应随意编造禁忌；若遇私人场所或明确告示则另说。'),
          ],
        ),
      ],
      explanation: '在居民区拍照要留意不要挡路、不要进入私人住宅；帮人拍照时多问一句“这样可以吗”。',
    ),
    JourneyStage(
      id: 'place.penang.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '向游客介绍槟城的壁画街。',
      speaking: SpeakingTask(
        targetZh: '槟城乔治市的壁画街很有名，这一带的老店屋墙上画着许多有趣的壁画。',
        pinyin: 'Bīngchéng Qiáozhìshì de bìhuàjiē hěn yǒumíng, zhè yí dài de lǎo diànwū qiángshàng huà zhe xǔduō yǒuqù de bìhuà.',
        keywords: <String>['乔治市', '壁画街', '老店屋', '有趣'],
        tip: '「很有趣」的「趣」读 qù，不读 qǜ；句尾自然收住。',
        targetSeconds: 18,
      ),
    ),
  ],
);

const JourneyNode _melaka = JourneyNode(
  id: 'place.melaka',
  track: JourneyTrack.place,
  title: '马六甲',
  subtitle: 'B1 进阶 · 古城、海峡与多元文化',
  place: '马六甲州',
  role: '历史文化向导',
  iconKey: 'heritage',
  accentIndex: 2,
  hook: '一座城，被葡萄牙、荷兰、英国先后留下印记，也被华人、马来人、娘惹写成日常。',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'place.melaka.listening',
      kind: JourneyStageKind.listening,
      title: '听辨门',
      prompt: '听历史介绍，选出没有在句中出现的国家。',
      ttsText: '马六甲曾经受葡萄牙、荷兰和英国统治，留下了很多历史建筑。',
      options: <StageOption>[
        StageOption('法国', correct: true, feedback: '句中出现的是葡萄牙、荷兰和英国，没有法国。'),
        StageOption('葡萄牙', feedback: '句子里提到了葡萄牙。'),
        StageOption('英国', feedback: '句子里提到了英国。'),
      ],
      explanation: '马六甲海峡是重要航道，多元统治与移民历史塑造了古城面貌。',
    ),
    JourneyStage(
      id: 'place.melaka.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思配成对。',
      pairs: <VocabPair>[
        VocabPair('古城', 'gǔ chéng', 'ancient city', 'bandar lama'),
        VocabPair('红屋', 'hóng wū', 'the Red Square / Stadthuys', 'Bangunan Merah'),
        VocabPair('海峡', 'hǎi xiá', 'strait', 'selat'),
        VocabPair('鸡场街', 'jī chǎng jiē', 'Jonker Street', 'Jalan Hang Jebat'),
      ],
    ),
    JourneyStage(
      id: 'place.melaka.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '把介绍世界遗产城市的句子拼完整。',
      chunks: <String>['马六甲', '是联合国教科文组织', '世界遗产城市，', '融合了', '多种文化。'],
      answer: '马六甲是联合国教科文组织世界遗产城市，融合了多种文化。',
      answerPinyin: 'Mǎliùjiǎ shì Liánhéguó Jiàokēwén Zǔzhī shìjiè yíchǎn chéngshì, rónghé le duō zhǒng wénhuà.',
      explanation: '长句先给身份（世界遗产城市），再给特点（融合多种文化），讲解更有层次。',
    ),
    JourneyStage(
      id: 'place.melaka.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '情景对话',
      prompt: '游客问马六甲有什么必吃，怎样推荐才不流于“都好吃”？',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '马六甲有什么一定要尝的美食吗？',
          replies: <StageOption>[
            StageOption('可以试试鸡场街附近的鸡饭粒和娘惹菜。鸡饭粒是把饭搓成小球配海南鸡，娘惹菜酸辣开胃，口味比较有层次。',
                correct: true, feedback: '给出具体菜名、地点和口味理由，游客容易做决定。'),
            StageOption('什么都好吃，您自己逛吧。', feedback: '没有信息量，也没有帮助游客选择。'),
            StageOption('只有西餐好吃，本地菜您可能吃不惯。', feedback: '主观贬低本地饮食，也没有了解客人口味。'),
          ],
        ),
      ],
      explanation: '推荐美食用「菜名 + 在哪 + 口味/做法 + 适合谁」结构，比形容词堆砌更有用。',
    ),
    JourneyStage(
      id: 'place.melaka.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '用 20 秒向游客介绍马六甲的历史与文化。',
      speaking: SpeakingTask(
        targetZh: '马六甲是一座历史悠久的古城。这里曾经是重要的港口，留下了许多不同文化的建筑和美食。',
        pinyin: 'Mǎliùjiǎ shì yí zuò lìshǐ yōujiǔ de gǔchéng. Zhèlǐ céngjīng shì zhòngyào de gǎngkǒu, liú xià le xǔduō bùtóng wénhuà de jiànzhù hé měishí.',
        keywords: <String>['历史悠久', '古城', '港口', '建筑', '美食'],
        tip: '「历史悠久」四个字连读；两句之间停顿一下，让历史层次更清楚。',
        targetSeconds: 22,
      ),
    ),
  ],
);

const JourneyNode _sabah = JourneyNode(
  id: 'place.sabah',
  track: JourneyTrack.place,
  title: '沙巴',
  subtitle: 'A2 基础 · 海岛、浮潜与日落',
  place: '沙巴州 · 亚庇',
  role: '海岛向导',
  iconKey: 'island',
  accentIndex: 3,
  hook: '白天的海是透明的，傍晚的天空是橘红色的。',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'place.sabah.listening',
      kind: JourneyStageKind.listening,
      title: '听辨门',
      prompt: '听一句介绍，选出它最适合的观赏活动。',
      ttsText: '丹绒亚路海滩是亚庇非常著名的日落观赏地点。',
      options: <StageOption>[
        StageOption('傍晚看日落', correct: true, feedback: '「日落」＝太阳下山，时间是傍晚。'),
        StageOption('清晨看日出', feedback: '日出是太阳升起，句子里说的是日落。'),
        StageOption('半夜看星星', feedback: '没有提到夜晚观星。'),
      ],
      explanation: '丹绒亚路海滩（Tanjung Aru）位于亚庇，是知名日落观赏点；天气会影响观赏，安排时要留弹性。',
    ),
    JourneyStage(
      id: 'place.sabah.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思配成对。',
      pairs: <VocabPair>[
        VocabPair('日落', 'rì luò', 'sunset', 'matahari terbenam'),
        VocabPair('海岛', 'hǎi dǎo', 'island', 'pulau'),
        VocabPair('浮潜', 'fú qián', 'snorkelling', 'snorkel'),
        VocabPair('雨林', 'yǔ lín', 'rainforest', 'hutan hujan'),
      ],
    ),
    JourneyStage(
      id: 'place.sabah.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '把介绍国家公园的句子拼完整。',
      chunks: <String>['东姑阿都拉曼国家公园', '由五座岛屿组成，', '非常适合', '浮潜', '和跳岛游。'],
      answer: '东姑阿都拉曼国家公园由五座岛屿组成，非常适合浮潜和跳岛游。',
      answerPinyin: 'Dōnggū Ādūlānmàn Guójiā Gōngyuán yóu wǔ zuò dǎoyǔ zǔchéng, fēicháng shìhé fúqián hé tiàodǎoyóu.',
      explanation: '「由……组成，非常适合……」可用来介绍一个景区或产品的构成和用途。',
    ),
    JourneyStage(
      id: 'place.sabah.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '情景对话',
      prompt: '游客明天想出海，怎样提醒才不啰嗦又到位？',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '明天想去海岛浮潜，有什么要注意的吗？',
          replies: <StageOption>[
            StageOption('出海前要先看天气和海浪预报，带好防晒、帽子和换洗衣服。浮潜时一定穿好救生衣，跟紧教练，不要单独游远。',
                correct: true, feedback: '按出发前、装备、下水安全给出重点，条理清楚。'),
            StageOption('注意安全就好了。', feedback: '太笼统，没有可执行的提醒。'),
            StageOption('不用注意什么，海都很浅。', feedback: '忽视海上活动风险，是不负责任的建议。'),
          ],
        ),
      ],
      explanation: '安全提醒要具体：天气、装备、救生衣、跟随教练、不单独行动。',
    ),
    JourneyStage(
      id: 'place.sabah.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '向游客介绍沙巴的海岛与雨林。',
      speaking: SpeakingTask(
        targetZh: '沙巴有美丽的海岛和热带雨林。傍晚可以到丹绒亚路海滩看日落，白天可以去东姑阿都拉曼国家公园浮潜。',
        pinyin: 'Shābā yǒu měilì de hǎidǎo hé rèdài yǔlín. Bàngwǎn kěyǐ dào Dānróngyàlù Hǎitān kàn rìluò, báitiān kěyǐ qù Dōnggū Ādūlānmàn Guójiā Gōngyuán fúqián.',
        keywords: <String>['海岛', '热带雨林', '丹绒亚路', '日落', '浮潜'],
        tip: '地名较长，先读顺「丹绒亚路」再连整句；早晚安排用对比停顿。',
        targetSeconds: 25,
      ),
    ),
  ],
);

const JourneyNode _sarawak = JourneyNode(
  id: 'place.sarawak',
  track: JourneyTrack.place,
  title: '砂拉越',
  subtitle: 'B1 进阶 · 雨林、长屋与多元族群',
  place: '砂拉越州 · 古晋',
  role: '生态文化向导',
  iconKey: 'forest',
  accentIndex: 4,
  hook: '在婆罗洲的雨林里，长屋不只是房子，更是一个社区的客厅。',
  stages: <JourneyStage>[
    JourneyStage(
      id: 'place.sarawak.listening',
      kind: JourneyStageKind.listening,
      title: '听辨门',
      prompt: '听一句地理介绍，选出正确信息。',
      ttsText: '砂拉越位于婆罗洲，是马来西亚面积最大的州。',
      options: <StageOption>[
        StageOption('砂拉越在婆罗洲，是马来西亚面积最大的州', correct: true, feedback: '「面积最大的州」是关键词，砂拉越位于婆罗洲。'),
        StageOption('砂拉越在槟城岛上', feedback: '槟城在马来半岛西海岸，不在婆罗洲。'),
        StageOption('砂拉越的面积是马来西亚最小的', feedback: '听反了：是“最大”，不是“最小”。'),
      ],
      explanation: '砂拉越位于婆罗洲，首府古晋；这里的热带雨林、洞穴与多元族群文化是重要旅游资源。',
    ),
    JourneyStage(
      id: 'place.sarawak.vocab',
      kind: JourneyStageKind.vocab,
      title: '词汇桥',
      prompt: '把中文词和它的意思配成对。',
      pairs: <VocabPair>[
        VocabPair('长屋', 'cháng wū', 'longhouse', 'rumah panjang'),
        VocabPair('犀鸟', 'xī niǎo', 'hornbill', 'enggang'),
        VocabPair('原住民', 'yuán zhù mín', 'indigenous peoples', 'orang asal'),
        VocabPair('洞穴', 'dòng xué', 'cave', 'gua'),
      ],
    ),
    JourneyStage(
      id: 'place.sarawak.sentence',
      kind: JourneyStageKind.sentence,
      title: '句型拼图',
      prompt: '把介绍砂拉越自然与人文的句子拼完整。',
      chunks: <String>['砂拉越', '拥有古老的', '热带雨林，', '也是许多', '原住民文化的家园。'],
      answer: '砂拉越拥有古老的热带雨林，也是许多原住民文化的家园。',
      answerPinyin: 'Shālāyuè yōngyǒu gǔlǎo de rèdài yǔlín, yě shì xǔduō yuánzhùmín wénhuà de jiāyuán.',
      explanation: '「拥有……，也是……的家园」把自然与人文放在一句话里，适合 B1 成段表达。',
    ),
    JourneyStage(
      id: 'place.sarawak.dialogue',
      kind: JourneyStageKind.dialogue,
      title: '情景对话',
      prompt: '游客想参观长屋并拍照，哪种做法最尊重当地社区？',
      beats: <DialogueBeat>[
        DialogueBeat(
          guest: '我们可以随便进长屋参观、拍照吗？',
          replies: <StageOption>[
            StageOption('长屋是居民的住家，我们要先征得屋主或社区代表同意，由他们带我们参观。拍照前先问一声，穿着得体，不要随意触碰祭祀物品。',
                correct: true, feedback: '尊重隐私与同意权，给出具体可执行的礼仪。'),
            StageOption('可以，长屋都是给游客参观的景点。', feedback: '把有人居住的家园当成随便进出的景点，不尊重居民。'),
            StageOption('只要给钱就可以随便拍。', feedback: '金钱不能代替同意，也可能伤害社区尊严。'),
          ],
        ),
      ],
      explanation: '参观传统社区的共同原则：先询问、由当地引导、尊重隐私与禁忌，不把居民生活当猎奇展品。',
    ),
    JourneyStage(
      id: 'place.sarawak.speaking',
      kind: JourneyStageKind.speaking,
      title: '语音挑战',
      prompt: '用一段话介绍砂拉越的旅游特色。',
      speaking: SpeakingTask(
        targetZh: '砂拉越位于婆罗洲，这里有古老的热带雨林、壮观的洞穴和热情的原住民文化。',
        pinyin: 'Shālāyuè wèiyú Póluózhōu, zhèlǐ yǒu gǔlǎo de rèdài yǔlín, zhuàngguān de dòngxué hé rèqíng de yuánzhùmín wénhuà.',
        keywords: <String>['婆罗洲', '热带雨林', '洞穴', '原住民文化'],
        tip: '「位于」说得稳一点；三个并列名词之间保持均匀停顿。',
        targetSeconds: 20,
      ),
    ),
  ],
);
