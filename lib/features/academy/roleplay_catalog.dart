import 'academy_models.dart';

const Map<RolePlayDimension, int> _best = <RolePlayDimension, int>{
  RolePlayDimension.information: 2,
  RolePlayDimension.grammar: 2,
  RolePlayDimension.politeness: 2,
  RolePlayDimension.coherence: 2,
  RolePlayDimension.culture: 2,
};

const Map<RolePlayDimension, int> _strong = <RolePlayDimension, int>{
  RolePlayDimension.information: 2,
  RolePlayDimension.grammar: 2,
  RolePlayDimension.politeness: 1,
  RolePlayDimension.coherence: 2,
  RolePlayDimension.culture: 1,
};

const Map<RolePlayDimension, int> _partial = <RolePlayDimension, int>{
  RolePlayDimension.information: 1,
  RolePlayDimension.grammar: 1,
  RolePlayDimension.politeness: 1,
  RolePlayDimension.coherence: 1,
  RolePlayDimension.culture: 1,
};

const Map<RolePlayDimension, int> _blunt = <RolePlayDimension, int>{
  RolePlayDimension.information: 1,
  RolePlayDimension.grammar: 1,
  RolePlayDimension.politeness: 0,
  RolePlayDimension.coherence: 1,
  RolePlayDimension.culture: 0,
};

const Map<RolePlayDimension, int> _poor = <RolePlayDimension, int>{
  RolePlayDimension.information: 0,
  RolePlayDimension.grammar: 1,
  RolePlayDimension.politeness: 0,
  RolePlayDimension.coherence: 0,
  RolePlayDimension.culture: 0,
};

/// 游客来了 · 六张精选情景卡：五种游客类型 × 常见突发 × 六个岗位场景。
/// 每张卡三轮脚本化分支，选回应后即时给出五维反馈，结束生成话术卡。
const List<RolePlayMission> kRolePlayMissions = <RolePlayMission>[
  RolePlayMission(
    id: 'rp.pickup.luggage',
    title: '行李不见了',
    scene: '机场接机',
    touristType: '商务团',
    incident: '行李丢失',
    summary: '周总明天要见客户，装着会议资料的行李箱却迟迟没有出来。',
    guestName: '周总',
    recommendedNodeId: 'job.pickup',
    nextMissionId: 'rp.checkin.payment',
    phraseCard: <String>[
      '非常抱歉给您带来不便，我马上陪您到行李服务处查询。',
      '请告诉我航班号、行李外观和您的联系方式，我们会持续跟进。',
      '这是我们的联系电话，一有消息我第一时间通知您。',
    ],
    rounds: <RolePlayRound>[
      RolePlayRound(
        guest: '我的行李箱一直没出来，里面有明天开会的资料。',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '非常抱歉，我马上陪您到航空公司的行李服务处查询。请告诉我航班号，还有箱子的颜色和大小。',
            scores: _best,
            feedback: '道歉、行动、收集关键信息，三件事都做到了。',
          ),
          RolePlayReply(
            text: '您再等一下吧，可能还在里面。',
            scores: _partial,
            feedback: '太被动了，行李转盘已经清空时应主动带客人去行李服务处。',
          ),
          RolePlayReply(
            text: '您是不是拿错了？我们接机的人不负责行李。',
            scores: _blunt,
            feedback: '先质疑客人又推卸责任，会让焦虑的商务客人更生气。',
          ),
        ],
      ),
      RolePlayRound(
        guest: '那我今晚怎么办？明天还要用资料见客户。',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '我理解您着急。我们先登记行李查询单，保留好凭证；我先帮您准备今晚的洗漱用品，并协调酒店打印资料。一有消息马上通知您。',
            scores: _best,
            feedback: '共情 + 立即的替代方案 + 持续跟进，商务客人最需要确定性。',
          ),
          RolePlayReply(
            text: '只能等航空公司通知了，我也没办法。',
            scores: _partial,
            feedback: '把责任全推出去，没有帮客人想今晚和明天的过渡办法。',
          ),
          RolePlayReply(
            text: '资料丢了也没关系，明天再准备就好了。',
            scores: _blunt,
            feedback: '轻视客人的工作损失，缺乏同理心。',
          ),
        ],
      ),
      RolePlayRound(
        guest: '那查询结果什么时候能知道？',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '查询单上有编号，航空公司一般会按流程联系您。这是我的电话，我现在陪您在前台再确认一次联系方式，有进展我也会主动跟您说。',
            scores: _strong,
            feedback: '给出了凭证、联系方式和主动跟进承诺，稳妥；注意不要承诺航空公司做不到的时限。',
          ),
          RolePlayReply(
            text: '明天肯定能找到，您放心。',
            scores: _partial,
            feedback: '空口保证不可靠，应说明查询流程和联系方式。',
          ),
          RolePlayReply(
            text: '我不知道，您问航空公司吧。',
            scores: _poor,
            feedback: '把客人晾在原地，没有交接。',
          ),
        ],
      ),
    ],
  ),
  RolePlayMission(
    id: 'rp.checkin.payment',
    title: '老人家的卡刷不了',
    scene: '酒店入住',
    touristType: '老年团',
    incident: '支付失败',
    summary: '李阿姨和家人来槟城旅行，入住时银行卡却怎么也刷不过。',
    guestName: '李阿姨',
    recommendedNodeId: 'job.checkin',
    nextMissionId: 'rp.dining.allergy',
    phraseCard: <String>[
      '您别着急，我们慢慢来。我先帮您确认一下卡和机器。',
      '您可以换一张卡试试，或者请家人帮忙处理；我们也可以先帮您把行李送到房间。',
      '这边有座位，您先坐一下，我倒杯温水给您。',
    ],
    rounds: <RolePlayRound>[
      RolePlayRound(
        guest: '我的卡怎么刷不了？是不是你们的机器坏了？',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '阿姨您别着急，我先帮您看看。可能是卡片暂时刷不了，我换一台机器再试一次，也帮您核对一下余额提醒短信。',
            scores: _best,
            feedback: '先安抚，再检查，不急着甩锅；对年长客人说话放慢、称呼亲切。',
          ),
          RolePlayReply(
            text: '不是我们的问题，是您的卡有问题。',
            scores: _blunt,
            feedback: '即使真是卡片问题，直接这样说也很生硬，应先协助排查。',
          ),
          RolePlayReply(
            text: '刷不了就不能入住。',
            scores: _poor,
            feedback: '没有给任何解决办法，还把客人堵在柜台。',
          ),
        ],
      ),
      RolePlayRound(
        guest: '我们老人家不会用手机支付，身上现金也不够，怎么办？',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '没关系，您先坐一下，我倒杯温水给您。押金可以换一张卡，或者请家人帮忙转账，也可以问一下能不能用现金。我陪您一起想办法。',
            scores: _best,
            feedback: '请客人坐下、给水，降低焦虑；给出多种可行方式并尊重不熟悉手机支付的客人。',
          ),
          RolePlayReply(
            text: '现在谁还用现金啊，您学一下扫码就好了。',
            scores: _blunt,
            feedback: '带有年龄偏见和催促，会让客人难堪。',
          ),
          RolePlayReply(
            text: '那您打电话问家人吧，我问不了。',
            scores: _partial,
            feedback: '让客人自己解决还不够，可以主动提供座位、其他支付方式和协助。',
          ),
        ],
      ),
      RolePlayRound(
        guest: '那我们的行李可以先放一下吗？我们想先歇一会儿。',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '当然可以，行李我们先帮您寄存，这是行李牌。您们先到大堂休息区坐一下，喝点水，等支付的事处理好，我再帮您把行李送到房间。',
            scores: _best,
            feedback: '用具体安排和凭证照顾到客人的体力和情绪，服务周到。',
          ),
          RolePlayReply(
            text: '可以放，但是丢了我们不负责。',
            scores: _partial,
            feedback: '愿意寄存但语气生硬，没有给凭证和后续安排。',
          ),
          RolePlayReply(
            text: '不行，没付款什么都不能放。',
            scores: _poor,
            feedback: '缺乏变通，让年长客人更难承受。',
          ),
        ],
      ),
    ],
  ),
  RolePlayMission(
    id: 'rp.dining.allergy',
    title: '孩子对花生过敏',
    scene: '餐厅点餐',
    touristType: '亲子团',
    incident: '饮食禁忌',
    summary: '王女士带着六岁的女儿来吃饭，孩子对花生严重过敏。',
    guestName: '王女士和小雨',
    recommendedNodeId: 'job.dining',
    nextMissionId: 'rp.guide.weather',
    phraseCard: <String>[
      '您放心，我会在点单上特别备注花生过敏，并请厨房确认酱料和配料。',
      '沙爹通常配花生酱，这道菜不适合，我帮您推荐可以确认安全的替代菜。',
      '小朋友，你想吃甜的对不对？阿姨/叔叔先帮你问厨房，确认没有花生再给你，好不好？',
    ],
    rounds: <RolePlayRound>[
      RolePlayRound(
        guest: '孩子对花生过敏，你们的沙爹和椰浆饭能吃吗？',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '谢谢您提前告诉我们。沙爹通常配花生酱，风险比较高，不建议给孩子吃。椰浆饭常配花生和江鱼仔，我帮您问厨房能不能去掉，并确认酱料里有没有花生。',
            scores: _best,
            feedback: '认真对待过敏，指出高风险菜并主动与厨房确认，不猜测。',
          ),
          RolePlayReply(
            text: '应该没问题吧，少吃一点花生又不会怎么样。',
            scores: _poor,
            feedback: '严重轻视过敏风险，绝对不能这样说。',
          ),
          RolePlayReply(
            text: '沙爹不能吃，其他都可以。',
            scores: _partial,
            feedback: '只排除了一道菜，没有核对椰浆饭的配料和酱料。',
          ),
        ],
      ),
      RolePlayRound(
        guest: '妈妈，我想吃甜甜的，可以吗？',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '小朋友，你想吃甜的对不对？姐姐/哥哥先帮你问厨房，哪些甜点、饮料或水果不含花生和花生酱，确认了我再告诉你，好不好？',
            scores: _best,
            feedback: '直接、温柔地回应孩子，同时坚持先核实食材；尊重孩子的感受。',
          ),
          RolePlayReply(
            text: '小孩子不能吃甜的，喝白开水吧。',
            scores: _blunt,
            feedback: '直接替家长拒绝，语气生硬，也没考虑孩子的情绪。',
          ),
          RolePlayReply(
            text: '这个蛋糕没有花生，吃吧。',
            scores: _poor,
            feedback: '没有向厨房核实就保证，可能造成严重后果。',
          ),
        ],
      ),
      RolePlayRound(
        guest: '那你们这里有什么适合她的？',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '我推荐清蒸鱼、时蔬和滑蛋河粉，这几样我跟厨房确认过不添加花生，也会用干净的锅具单独做。甜点可以选新鲜水果盘，您看可以吗？',
            scores: _strong,
            feedback: '给出具体替代菜并说明防交叉污染措施；若能再给一项口味理由就更完整。',
          ),
          RolePlayReply(
            text: '菜单上没写花生的都可以点。',
            scores: _partial,
            feedback: '菜单没写不等于不含花生酱、花生油或交叉接触，仍需厨房确认。',
          ),
          RolePlayReply(
            text: '过敏这么麻烦，不如去别家吃。',
            scores: _blunt,
            feedback: '嫌弃客人，既失礼又丢失生意。',
          ),
        ],
      ),
    ],
  ),
  RolePlayMission(
    id: 'rp.guide.weather',
    title: '下雨了，照片怎么拍',
    scene: '景点讲解',
    touristType: '摄影团',
    incident: '天气变化',
    summary: '陈先生一行带着三脚架，刚到观景点就下起大雨。',
    guestName: '陈先生',
    recommendedNodeId: 'job.guide',
    nextMissionId: 'rp.shopping.lost',
    phraseCard: <String>[
      '我理解您想拍到好照片。现在雨大、光线不稳定，我们先到有顶的地方避雨，保护器材。',
      '我查一下雷达图。如果只是阵雨，半小时后可能有更好的光线；如果一直下，我们调整到室内或有顶的拍摄点。',
      '安全最重要，行程可以调整，我会提前和全团说明。',
    ],
    rounds: <RolePlayRound>[
      RolePlayRound(
        guest: '下雨了，光线也没了，我们还要在这里等吗？',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '我理解您想拍到好照片。现在雨大、光线也不稳定，我们先到前面有顶的回廊避雨，顺便保护器材。我查一下雷达图，再决定要不要等。',
            scores: _best,
            feedback: '先共情摄影需求，再给出避雨和保护器材的具体动作，专业又贴心。',
          ),
          RolePlayReply(
            text: '下雨就别拍了，跟我走。',
            scores: _blunt,
            feedback: '命令式回应，没有解释也没有照顾摄影团的核心期待。',
          ),
          RolePlayReply(
            text: '那您自己决定，我不管。',
            scores: _poor,
            feedback: '作为领队不能甩手不管。',
          ),
        ],
      ),
      RolePlayRound(
        guest: '我们不想去博物馆，我们只想拍好照片。',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '明白，那我们不去博物馆。我查了雷达图，这场雨大概是阵雨。我们先在有顶的回廊休息二十分钟，雨后云层散开，拍建筑和倒影可能更有层次。如果雨一直不停，我们再换到附近有顶的拍摄点，您看可以吗？',
            scores: _best,
            feedback: '尊重客人的拍摄目标，用天气信息和分情况方案体现独立组织能力。',
          ),
          RolePlayReply(
            text: '那你们在这儿淋雨吧，我去博物馆等你们。',
            scores: _blunt,
            feedback: '丢下团员不负责任，也带有情绪。',
          ),
          RolePlayReply(
            text: '好吧，那你们想怎样就怎样。',
            scores: _partial,
            feedback: '没有提供任何专业建议或安全提醒。',
          ),
        ],
      ),
      RolePlayRound(
        guest: '那后面的集合时间和行程还来得及吗？',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '来得及。后面的室内行程时间不变，我会在群里通知全团延后二十分钟集合。雨后路滑，大家走的时候注意台阶和器材。',
            scores: _strong,
            feedback: '给出调整与通知安排，并提醒地滑；若再说明备用拍摄点就更完整。',
          ),
          RolePlayReply(
            text: '不知道，看雨什么时候停吧。',
            scores: _partial,
            feedback: '没有主动管理行程和时间预期。',
          ),
          RolePlayReply(
            text: '你们拍照太慢了，都是你们耽误的。',
            scores: _blunt,
            feedback: '指责团员，既不公平也会破坏团队氛围。',
          ),
        ],
      ),
    ],
  ),
  RolePlayMission(
    id: 'rp.shopping.lost',
    title: '老街里走散了',
    scene: '购物支付',
    touristType: '自由行',
    incident: '游客迷路',
    summary: '小林和同伴在乔治市老街走散，手机快没电了，还带着两人的购物小票。',
    guestName: '小林',
    recommendedNodeId: 'job.shopping',
    nextMissionId: 'rp.transit.complaint',
    phraseCard: <String>[
      '您先别着急，就留在服务台这里，我马上帮您联系同伴。',
      '请告诉我同伴的姓名、穿着和电话号码，我们广播并请附近店家帮忙留意。',
      '退税需要出示护照原件，护照在同伴那里的话，我们可以在服务台等他过来再一起办理。',
    ],
    rounds: <RolePlayRound>[
      RolePlayRound(
        guest: '我和朋友走散了，这里每条街都长得一样，手机也快没电了。',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '您先别着急，就留在服务台这里，不要一个人乱走。我先帮您给手机充电，请告诉我朋友的姓名、穿什么颜色的衣服，还有他的电话号码。',
            scores: _best,
            feedback: '让客人留在安全地点，提供充电并收集关键信息，冷静有序。',
          ),
          RolePlayReply(
            text: '您往回走走看，说不定能碰到。',
            scores: _partial,
            feedback: '让快没电又迷路的客人独自走，可能更找不到。',
          ),
          RolePlayReply(
            text: '老街就是这么复杂，我也没办法。',
            scores: _poor,
            feedback: '没有提供任何实际帮助。',
          ),
        ],
      ),
      RolePlayRound(
        guest: '我朋友没有开漫游，电话可能打不通，他也没带充电宝。',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '没关系，我们请您朋友也到附近有服务的店家问路。您把我们的地址和电话记下来，我们在服务台广播，并请这条街的商家帮忙留意。您的手机先充电，有消息马上告诉您。',
            scores: _strong,
            feedback: '给出电话打不通时的替代办法，借助社区广播；若能约定固定集合点更完整。',
          ),
          RolePlayReply(
            text: '那只能等了，他总会找过来的。',
            scores: _partial,
            feedback: '被动等待，没有利用广播、店家网络等资源。',
          ),
          RolePlayReply(
            text: '谁让他不开漫游，那是他自己的问题。',
            scores: _blunt,
            feedback: '指责客人，没有帮助。',
          ),
        ],
      ),
      RolePlayRound(
        guest: '对了，小票都在我这里，等他来了还能一起办退税吗？',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '可以的，退税需要护照原件和消费凭证，具体门槛以现场政策为准。护照在您朋友那里，等他过来一起办理就好。您先保存好小票，我帮您看看有没有缺什么。',
            scores: _best,
            feedback: '准确说明证件和凭证要求，提醒以现场政策为准，还主动帮客人核对。',
          ),
          RolePlayReply(
            text: '不行，必须本人马上办，过期就作废。',
            scores: _partial,
            feedback: '催促又不解释，容易让客人慌乱；应说明条件而不是制造压力。',
          ),
          RolePlayReply(
            text: '不用护照，有小票就能退。',
            scores: _poor,
            feedback: '给出错误信息，会导致客人白跑一趟。',
          ),
        ],
      ),
    ],
  ),
  RolePlayMission(
    id: 'rp.transit.complaint',
    title: '送机车迟到了',
    scene: '送机交通',
    touristType: '老年团',
    incident: '游客投诉',
    summary: '张伯伯所在的老年团在酒店门口等了二十分钟，送机车才到，离起飞时间越来越近。',
    guestName: '张伯伯',
    recommendedNodeId: 'job.transport',
    nextMissionId: 'rp.pickup.luggage',
    phraseCard: <String>[
      '非常抱歉让您久等了，是我安排不周。请先上车，我们马上出发，我这就联系机场同事协助值机。',
      '您的心情我完全理解，这次确实是我们没有衔接好。',
      '您的意见我会如实记录并转交经理跟进，这是我的联系方式，后续可以随时联系我。',
    ],
    rounds: <RolePlayRound>[
      RolePlayRound(
        guest: '你们安排的车迟到了二十分钟，我们差点赶不上飞机！',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '非常抱歉让您久等了，这次是我们衔接得不好。请叔叔阿姨们先上车坐稳，我们马上出发。我现在就联系机场同事，看看能不能提前帮大家办值机。',
            scores: _best,
            feedback: '不找借口，真诚担责；用立即行动减少损失，也照顾到长者的步速与安全。',
          ),
          RolePlayReply(
            text: '路上堵车，不关我的事。',
            scores: _blunt,
            feedback: '即使堵车是事实，也要先为安排不周道歉，并帮忙想办法。',
          ),
          RolePlayReply(
            text: '不是还没晚吗？不用着急。',
            scores: _partial,
            feedback: '淡化客人的焦虑，没有道歉，也没有任何补救行动。',
          ),
        ],
      ),
      RolePlayRound(
        guest: '我血压都要高了，你们这样太不负责了！',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '张伯伯，您先别激动，身体要紧。车上有水，您先坐好慢慢呼吸。这次确实是我们没做好，让您受惊了，真的很抱歉。',
            scores: _best,
            feedback: '先关注长者身体状况，放慢语速、真诚道歉，不争辩。',
          ),
          RolePlayReply(
            text: '您别夸张了，哪有那么严重。',
            scores: _poor,
            feedback: '否定客人的身体感受，极不尊重且可能延误帮助。',
          ),
          RolePlayReply(
            text: '好的好的，我们下次注意。',
            scores: _partial,
            feedback: '回应太轻描淡写，没有关心对方身体和情绪。',
          ),
        ],
      ),
      RolePlayRound(
        guest: '回去以后我要向旅行社投诉你们。',
        replies: <RolePlayReply>[
          RolePlayReply(
            text: '您的心情我完全理解，这是您的权利。您的意见我会如实记录并转交经理跟进，这是我的联系方式，后续可以随时联系我。现在我们先确保大家平安顺利登机，好吗？',
            scores: _best,
            feedback: '不阻止投诉、不推诿，承诺记录与转交，同时把注意力拉回眼前登机。',
          ),
          RolePlayReply(
            text: '您爱投诉就投诉吧，随便。',
            scores: _blunt,
            feedback: '对抗态度会升级投诉。',
          ),
          RolePlayReply(
            text: '那这次车费免了，您别投诉了。',
            scores: _partial,
            feedback: '用免单换取不投诉，既不正式也不合规，且没有承诺改进。',
          ),
        ],
      ),
    ],
  ),
];

RolePlayMission? rolePlayById(String id) {
  for (final RolePlayMission m in kRolePlayMissions) {
    if (m.id == id) {
      return m;
    }
  }
  return null;
}

const List<String> kTouristTypes = <String>['老年团', '亲子团', '商务团', '自由行', '摄影团'];

const List<String> kRolePlayIncidents = <String>[
  '游客迟到',
  '迷路',
  '投诉',
  '饮食禁忌',
  '支付失败',
  '天气变化',
  '行李丢失',
];
