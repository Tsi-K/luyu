import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/audio/audio_fake.dart';
import 'package:lvyu/audio/audio_scope.dart';
import 'package:lvyu/content/content_models.dart';
import 'package:lvyu/content/content_repository.dart';
import 'package:lvyu/content/content_scope.dart';
import 'package:lvyu/content/content_validator.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/core/router.dart';
import 'package:lvyu/features/detail/content_detail_page.dart';

import '../support/harness.dart';

void main() {
  testWidgets('表达详情连续点击同类表达只替换当前页，返回一次即回到入口页', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1000);
    addTearDown(tester.view.reset);
    final SettingsController settings = SettingsController(
      language: AppLanguage.zh,
    );
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    final ContentBundle bundle = buildBundle(
      groups: <ExpressionGroup>[
        groupWith('exp.nested', <ContentItem>[
          item('exp.nested.1', zh: '同类第一句'),
          item('exp.nested.2', zh: '同类第二句'),
          item('exp.nested.3', zh: '同类第三句'),
          item('exp.nested.4', zh: '同类第四句'),
        ]),
      ],
    );
    await tester.pumpWidget(
      AppScope(
        settings: settings,
        learning: learning,
        child: ContentScope(
          result: ContentLoadResult(
            bundle: bundle,
            issues: const <ContentIssue>[],
          ),
          child: AudioScope(
            recorder: FakeRecorder(),
            player: FakeSpeechPlayer(),
            recognizer: FakeRecognizer(supported: false),
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (BuildContext context) => Column(
                    children: <Widget>[
                      const Text('HOME_MARKER'),
                      ElevatedButton(
                        key: const Key('open.first.expression'),
                        onPressed: () => Routes.openExpression(
                          context,
                          bundle.expressions.groups.first.items.first,
                        ),
                        child: const Text('打开第一句'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open.first.expression')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ContentDetailPage>(find.byType(ContentDetailPage)).item?.id,
      'exp.nested.1',
    );

    Future<void> openRelated(String zh, String id) async {
      final Finder target = find.text(zh);
      await tester.scrollUntilVisible(
        target,
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ContentDetailPage>(find.byType(ContentDetailPage))
            .item
            ?.id,
        id,
      );
      expect(find.byType(ContentDetailPage), findsOneWidget);
    }

    await openRelated('同类第二句', 'exp.nested.2');
    await openRelated('同类第三句', 'exp.nested.3');
    await openRelated('同类第四句', 'exp.nested.4');

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('HOME_MARKER'), findsOneWidget,
        reason: '连续切换同类表达后只应退出一次详情，不应逐层返回旧详情页');
    expect(find.byType(ContentDetailPage), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
