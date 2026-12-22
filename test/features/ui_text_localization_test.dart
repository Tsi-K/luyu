import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/app_language.dart';
import 'package:lvyu/core/app_scope.dart';
import 'package:lvyu/design/app_theme.dart';
import 'package:lvyu/design/widgets/app_dialog.dart';
import 'package:lvyu/design/widgets/character_avatar.dart';
import 'package:lvyu/features/academy/academy_l10n.dart';
import 'package:lvyu/features/academy/academy_models.dart';
import 'package:lvyu/features/academy/foundation_catalog.dart';
import 'package:lvyu/features/academy/foundation_l10n.dart';

void main() {
  test('徽章与基础训练营三语映射保留中文原文：未知步骤回退，标题与目标可分语言', () {
    expect(
        academyBadgeTitle(
            const AcademyBadge(
                id: 'review_star', title: '回炉之星', description: '完成一次错题回炉'),
            AppLanguage.en),
        'Review star');
    expect(
        academyBadgeDescription(
            const AcademyBadge(
                id: 'daily_all', title: '今日全能', description: '一天内完成阿游的三项每日任务'),
            AppLanguage.ms),
        'Selesaikan ketiga-tiga daftar harian Ayou dalam sehari');
    final FoundationLesson pinyin = kFoundationLessons.first;
    expect(foundationLessonGoal(pinyin, AppLanguage.zh), pinyin.goal);
    expect(foundationLessonGoal(pinyin, AppLanguage.en), isNot(pinyin.goal));
    expect(foundationLessonGoal(pinyin, AppLanguage.ms), isNot(pinyin.goal));
    // 未知 id 或步骤仍回退原文，旧内容不受新增翻译表影响。
    expect(
        foundationStepTitle(
            const FoundationStep(
                id: 'unknown.step',
                kind: FoundationStepKind.teach,
                title: '原有内容'),
            AppLanguage.en),
        '原有内容');
  });

  testWidgets('三语对话框与角色语义在英文 / 马来文界面使用对应提示', (
    WidgetTester tester,
  ) async {
    final SettingsController settings =
        SettingsController(language: AppLanguage.ms);
    final LearningController learning = LearningController();
    addTearDown(() {
      settings.dispose();
      learning.dispose();
    });
    await tester.pumpWidget(AppScope(
      settings: settings,
      learning: learning,
      child: MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (BuildContext context) => Scaffold(
            body: Column(
              children: <Widget>[
                const CharacterAvatar(role: DialogueAvatarRole.guest),
                FilledButton(
                  onPressed: () => AppDialog.show(
                    context,
                    title: 'Confirm',
                    message: 'Message',
                  ),
                  child: const Text('Open'),
                ),
              ],
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pump();
    expect(find.bySemanticsLabel('Tetamu · bertanya'), findsOneWidget);
    expect(find.bySemanticsLabel('游客 · 提问方'), findsNothing);
    settings.setLanguage(AppLanguage.en);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Visitor · asks'), findsOneWidget);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('OK'), findsOneWidget);
    expect(find.text('好的'), findsNothing);
    handle.dispose();
    expect(tester.takeException(), isNull);
  });
}
