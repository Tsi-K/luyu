import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/design/app_theme.dart';
import 'package:luyu/design/widgets/score_result_card.dart';

ScoreResultCard _report({
  AppLanguage language = AppLanguage.zh,
  bool acousticOnly = false,
  VoidCallback? onRetry,
  VoidCallback? onSecondary,
  List<ScoreDimensionView>? dimensions,
}) {
  return ScoreResultCard(
    language: language,
    kindLabel: acousticOnly ? '口语闯关 · 仅声音估算' : '口语闯关 · 本机参考分',
    score: acousticOnly ? 71 : 78,
    bandLabel: '要点基本说到',
    confidence: ScoreConfidenceView(
      level: acousticOnly ? ScoreConfidenceLevel.low : ScoreConfidenceLevel.medium,
      reason: acousticOnly
          ? '本次只评了声音表现，没有核对说的内容。'
          : '录音可用，但识别文字可能有小误差，分数供参考。',
      tip: '在安静环境靠近麦克风、一次说完，结果会更可信。',
    ),
    dimensions: dimensions ??
        <ScoreDimensionView>[
          ScoreDimensionView(
            key: 'content',
            label: '内容覆盖',
            value: acousticOnly ? null : 72,
            weightLabel: '占 40%',
            meaning: '要点有没有说到；漏了、说错了都算在这里。',
            evidence: acousticOnly
                ? '未取得可用文字，本次不评内容'
                : '说到 3/4 个要点 · 漏：观景台',
            isFocus: true,
          ),
          const ScoreDimensionView(
            key: 'pronunciation',
            label: '发音',
            value: 80,
            weightLabel: '占 35%',
            meaning: '字音和声调像不像普通话；不是口音评分。',
            evidence: '2 个字音读得偏轻：咨、询',
          ),
          const ScoreDimensionView(
            key: 'fluency',
            label: '流利',
            value: 84,
            weightLabel: '占 25%',
            meaning: '只在停顿过长或语速失控时扣分，正常换气不算。',
            evidence: '最长停顿 1.2 秒 · 约 106 字/分',
          ),
        ],
    facts: const <String>['说了 38 秒', '参考示例约 45 秒（不计分）'],
    suggestions: const <ScoreSuggestionView>[
      ScoreSuggestionView(
        title: '补上没提到的要点',
        detail: '漏了「观景台」。先给它造一句短句，再连起来说一遍。',
      ),
      ScoreSuggestionView(
        title: '先把 2 个字音读准',
        detail: '回放识别文字，圈出「咨、询」放慢跟读两遍，再录一次。',
      ),
    ],
    footnote: '这是本机练习参考，不是官方考试分。',
    primaryActionLabel: '再练一次',
    onPrimaryAction: onRetry,
    secondaryActionLabel: '看示例答案',
    onSecondaryAction: onSecondary,
  );
}

Widget _host(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? AppTheme.light,
    home: Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('评分卡按主分→可信度→分维→建议→不计分事实的层级呈现', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(414, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    int retried = 0;
    int secondary = 0;

    await tester.pumpWidget(_host(_report(
      onRetry: () => retried++,
      onSecondary: () => secondary++,
    )));
    await tester.pump();

    expect(find.text('口语闯关 · 本机参考分'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsOneWidget);
    expect(find.text('78'), findsOneWidget);
    expect(find.text('/ 100'), findsOneWidget);
    expect(find.text('要点基本说到'), findsOneWidget);

    // 可信度是独立于主分的一层，不写成“可信度分数”。
    expect(find.text('可信度'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.confidenceLevel')),
        findsOneWidget);
    expect(find.text('录音可用，但识别文字可能有小误差，分数供参考。'), findsOneWidget);

    // 三个维度及其解释、证据。
    expect(find.byKey(const ValueKey<String>('score.dim.content')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.dim.pronunciation')),
        findsOneWidget);
    expect(find.byKey(const ValueKey<String>('score.dim.fluency')),
        findsOneWidget);
    expect(find.text('内容覆盖'), findsOneWidget);
    expect(find.text('要点有没有说到；漏了、说错了都算在这里。'), findsOneWidget);
    expect(find.text('说到 3/4 个要点 · 漏：观景台'), findsOneWidget);
    expect(find.text('占 40%'), findsOneWidget);
    // 只聚焦最该先练的一维。
    expect(find.byKey(const ValueKey<String>('score.focusBadge')),
        findsOneWidget);
    expect(find.text('先练这里'), findsOneWidget);

    // 建议：编号 + 动词开头 + 具体证据。
    expect(find.byKey(const ValueKey<String>('score.suggestions')),
        findsOneWidget);
    expect(find.text('下一步这样练'), findsOneWidget);
    expect(find.text('补上没提到的要点'), findsOneWidget);
    expect(find.text('漏了「观景台」。先给它造一句短句，再连起来说一遍。'),
        findsOneWidget);
    expect(find.text('先把 2 个字音读准'), findsOneWidget);

    // 时长只出现在“不计分”的录音事实里。
    expect(find.text('录音记录 · 不计分'), findsOneWidget);
    expect(find.text('说了 38 秒 · 参考示例约 45 秒（不计分）'), findsOneWidget);
    expect(find.textContaining('时长只记录你说了多久，不计入分数'), findsOneWidget);
    for (final String label in <String>['时长匹配', '时长', '完整度']) {
      // 维度区不应把时长当作评分维度。
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('score.resultCard')),
          matching: find.text(label),
        ),
        findsNothing,
      );
    }
    expect(find.text('这是本机练习参考，不是官方考试分。'), findsOneWidget);

    // 行动按钮可点。
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('score.primaryAction')),
    );
    await tester.tap(find.byKey(const ValueKey<String>('score.primaryAction')));
    await tester.tap(
      find.byKey(const ValueKey<String>('score.secondaryAction')),
    );
    expect(retried, 1);
    expect(secondary, 1);
  });

  testWidgets('仅声学模式：内容维度显示“本次未测”而不是 0 分，可信度为低', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(414, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(_report(acousticOnly: true)));
    await tester.pump();

    expect(find.text('口语闯关 · 仅声音估算'), findsOneWidget);
    expect(find.text('本次未测'), findsOneWidget);
    expect(find.text('未取得可用文字，本次不评内容'), findsOneWidget);
    // 未测维度不能拿 0 分或进度条冒充低分。
    final Finder content = find.byKey(const ValueKey<String>('score.dim.content'));
    expect(find.descendant(of: content, matching: find.text('0')),
        findsNothing);
    expect(
      find.descendant(of: content, matching: find.byType(LinearProgressIndicator)),
      findsNothing,
    );
    // 另外两维照常显示数值与进度条。
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('score.dim.pronunciation')),
        matching: find.byType(LinearProgressIndicator),
      ),
      findsOneWidget,
    );
    expect(find.text('本次只评了声音表现，没有核对说的内容。'), findsOneWidget);
    expect(find.text('71'), findsOneWidget);
  });

  testWidgets('固定标签随界面语言切换（英 / 马来文）', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(414, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_host(_report(language: AppLanguage.en)));
    await tester.pump();
    expect(find.text('Confidence'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);
    expect(find.text('Start here'), findsOneWidget);
    expect(find.text('Practice next'), findsOneWidget);
    expect(find.text('RECORDING FACTS · NOT SCORED'), findsOneWidget);
    expect(find.textContaining('never adds or removes points'), findsOneWidget);

    await tester.pumpWidget(_host(_report(language: AppLanguage.ms)));
    await tester.pump();
    expect(find.text('Keyakinan'), findsOneWidget);
    expect(find.text('Sederhana'), findsOneWidget);
    expect(find.text('Mula di sini'), findsOneWidget);
    expect(find.text('Latihan seterusnya'), findsOneWidget);
    expect(find.text('FAKTA RAKAMAN · TIDAK DIKIRA'), findsOneWidget);
  });

  testWidgets('窄屏 320 宽 + 文字放大 1.25 + 长英文/马来文也不溢出', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const ScoreResultCard card = ScoreResultCard(
      language: AppLanguage.ms,
      kindLabel: 'Latihan bertutur · rujukan pada peranti',
      score: 67,
      bandLabel: 'Perlu sedikit latihan lagi',
      confidence: ScoreConfidenceView(
        level: ScoreConfidenceLevel.medium,
        reason:
            'Rakaman boleh digunakan, tetapi teks yang dikenali mungkin mempunyai kesilapan kecil; markah adalah untuk rujukan.',
        tip:
            'Rakam sekali gus dalam persekitaran yang tenang dan dekat dengan mikrofon untuk keputusan yang lebih dipercayai.',
      ),
      dimensions: <ScoreDimensionView>[
        ScoreDimensionView(
          key: 'content',
          label: 'Liputan kandungan',
          value: 61,
          weightLabel: '40%',
          meaning:
              'Adakah perkara utama disebut; yang tertinggal atau tersilap dikira di sini.',
          evidence:
              'Menyebut 2/5 perkara utama · tertinggal: Menara Petronas, tiket masuk',
          isFocus: true,
        ),
        ScoreDimensionView(
          key: 'pronunciation',
          label: 'Sebutan',
          value: 73,
          meaning: 'Bunyi dan nada suku kata berbanding pinyin; bukan penilaian loghat.',
          evidence: 'Dua suku kata kurang jelas: zī, xún',
        ),
        ScoreDimensionView(
          key: 'fluency',
          label: 'Kefasihan',
          value: null,
          meaning:
              'Hanya dikurangkan apabila jeda terlalu panjang; menarik nafas biasa tidak dikira.',
          evidence: 'Jeda terpanjang 1.2 saat · kira-kira 106 aksara/minit',
        ),
      ],
      facts: <String>[
        'Bercakap selama 38 saat',
        'Contoh rujukan kira-kira 45 saat (tidak dikira)',
      ],
      suggestions: <ScoreSuggestionView>[
        ScoreSuggestionView(
          title: 'Tambah perkara yang tertinggal',
          detail:
              'Anda tertinggal “Menara Petronas”. Bina satu ayat pendek untuknya dahulu, kemudian sambungkan semula.',
        ),
      ],
      footnote:
          'Ini ialah rujukan latihan pada peranti, bukan markah peperiksaan rasmi.',
      primaryActionLabel: 'Rakam sekali lagi',
      onPrimaryAction: _noop,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.25)),
          child: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: card,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Tidak diukur'), findsOneWidget);
    final Size size = tester.getSize(find.byKey(const ValueKey<String>(
      'score.resultCard',
    )));
    expect(size.width, lessThanOrEqualTo(320));
  });

  testWidgets('桌面宽屏下卡片内容不溢出、主分仍是单一视觉锚点', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 1300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _host(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 160),
          child: _report(),
        ),
        theme: AppTheme.dark,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey<String>('score.mainValue')), findsOneWidget);
  });
}

void _noop() {}
