import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luyu/core/app_language.dart';
import 'package:luyu/core/app_scope.dart';
import 'package:luyu/design/app_theme.dart';
import 'package:luyu/features/progress/progress_page.dart';

void main() {
  testWidgets('进度页展示口语练习统计', (WidgetTester tester) async {
    final SettingsController settings = SettingsController(
      language: AppLanguage.zh,
    );
    final LearningController learning = LearningController();
    addTearDown(settings.dispose);
    addTearDown(learning.dispose);

    learning.markPractised('qa.001', selfScore: 6);
    learning.markPractised('qa.002', selfScore: 4);
    learning.addRecordedSeconds(72);

    await tester.pumpWidget(
      AppScope(
        settings: settings,
        learning: learning,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ProgressPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('口语训练'), findsOneWidget);
    expect(find.text('练过的题'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('1:12'), findsOneWidget);
    expect(find.text('5.0 / 6'), findsOneWidget);
  });
}
