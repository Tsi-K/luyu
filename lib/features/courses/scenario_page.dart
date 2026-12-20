import 'package:flutter/material.dart';

import '../../content/content_models.dart';
import '../../content/content_repository.dart';
import '../../content/content_scope.dart';
import '../../core/app_language.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_frame.dart';
import '../../design/widgets/purpose_note.dart';
import 'scenario_groups.dart';

/// 岗位场景：把情景对话按「真实工作岗位」重新分组。
///
/// 课程页已把「按岗位」并入统一的情景对话浏览器；这个独立页面保留给
/// 旧深链与测试直接打开，内容与课程页共用 [ScenarioGroupedList]。
class ScenarioPage extends StatelessWidget {
  const ScenarioPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final ContentLoadResult content = ContentScope.of(context);
    final List<DialogueScene> all = content.bundle.dialogue.scenes;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            AppTopBar(
              title: context.t('scenario.title'),
              subtitle: context.t('scenario.subtitle'),
              back: true,
              border: false,
            ),
            Expanded(
              child: ContentFrame(
                padding: EdgeInsets.zero,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.page,
                    AppSpace.xs,
                    AppSpace.page,
                    AppSpace.x2l,
                  ),
                  children: <Widget>[
                    PurposeNote(
                      _pick(
                        context.language,
                        '这里把课程里的 24 个情景对话按岗位重新分组，方便你按实际工作挑选；同一课仍只有一份内容与学习记录。',
                        'The 24 scene dialogues are grouped by real job so you can pick by your shift. Each lesson still has one copy of content and one learning record.',
                        'Ke-24 dialog senario dikumpulkan mengikut kerja sebenar supaya anda boleh memilih ikut syif. Setiap pelajaran tetap mempunyai satu kandungan dan satu rekod pembelajaran.',
                      ),
                      icon: Icons.work_outline_rounded,
                      margin: const EdgeInsets.only(bottom: AppSpace.lg),
                    ),
                    ScenarioGroupedList(scenes: all),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _pick(AppLanguage language, String zh, String en, String ms) {
  switch (language) {
    case AppLanguage.zh:
      return zh;
    case AppLanguage.en:
      return en;
    case AppLanguage.ms:
      return ms;
  }
}
