import 'package:flutter/material.dart';

import '../content/content_models.dart';
import '../content/content_schema.dart';
import '../core/app_scope.dart';
import '../features/board/board_page.dart';
import '../features/courses/courses_page.dart';
import '../features/courses/scenario_page.dart';
import '../features/detail/content_detail_page.dart';
import '../features/handover/shift_desk_page.dart';
import '../features/handover/shift_models.dart';
import '../features/handover/shift_task_page.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/oral/oral_task_page.dart';
import '../features/practice/guide_practice_page.dart';
import '../features/practice/itinerary_page.dart';
import '../features/practice/random_qa_page.dart';
import '../features/profile/profile_page.dart';
import '../features/role_phrases/role_phrases_page.dart';
import '../features/settings/settings_page.dart';
import '../features/progress/progress_page.dart';
import '../features/shell/app_shell.dart';
import 'onboarding_store.dart';
import '../features/vocab/vocab_page.dart';

/// ============================================================================
/// 路由
/// ============================================================================
/// 首版页面数量有限、参数简单，直接用 Navigator 1.0 + 集中式工厂方法，
/// 不引入 go_router 之类的第三方路由：
///   - 少一个依赖；
///   - 所有跳转都经过本文件，页面参数一眼可见；
///   - 需要深链时再替换为声明式路由，不影响页面实现。
/// ============================================================================

class Routes {
  Routes._();

  static const String onboarding = '/onboarding';
  static const String shell = '/shell';
  static const String courses = '/courses';
  static const String vocab = '/vocab';
  static const String progress = '/progress';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String board = '/board';
  static const String contentDetail = '/content';
  static const String oralTask = '/oral';
  static const String rolePhrases = '/role-phrases';
  static const String shiftDesk = '/handover-desk';
  static const String shiftTask = '/handover-task';

  static Route<T> _material<T>(Widget page, String name) {
    return MaterialPageRoute<T>(
      builder: (BuildContext context) => page,
      settings: RouteSettings(name: name),
    );
  }

  // --- 根级 ---------------------------------------------------------------
  static Route<void> onboardingRoute() =>
      _material<void>(const OnboardingPage(), onboarding);

  /// 引导结束进入主框架：替换而非叠加，避免返回键回到引导页。
  ///
  /// 同时记下「已看过引导」，下次启动直接进主框架。
  static void enterApp(BuildContext context) {
    PrefsOnboardingStore().markDone();
    Navigator.of(context).pushAndRemoveUntil(
      _material<void>(const AppShell(), shell),
      (Route<dynamic> route) => false,
    );
  }

  // --- 页面栈 -------------------------------------------------------------
  static Future<void> openCourses(BuildContext context) {
    return Navigator.of(context).push<void>(
      _material<void>(const CoursesPage(), courses),
    );
  }

  /// 生词卡：可带场景过滤，也可从「我的」进入复习全部。
  static Future<void> openVocab(BuildContext context, {String? sceneId}) {
    return Navigator.of(context).push<void>(
      _material<void>(VocabPage(sceneId: sceneId), vocab),
    );
  }

  /// 生词 SRS 复习队列（只复习今天到期的词）。
  static Future<void> openVocabReview(BuildContext context) {
    return Navigator.of(context).push<void>(
      _material<void>(const VocabPage(review: true), 'vocab-review'),
    );
  }

  /// 岗位场景：导游、酒店、餐饮、应急四个岗位入口。
  static Future<void> openScenarios(BuildContext context) {
    return Navigator.of(context).push<void>(
      _material<void>(const ScenarioPage(), 'scenarios'),
    );
  }

  static Future<void> openProfile(BuildContext context) {
    return Navigator.of(context).push<void>(
      _material<void>(const ProfilePage(), profile),
    );
  }

  /// 岗位短句：默认读取当前档案岗位，也可由内容入口指定岗位。
  static Future<void> openRolePhrases(BuildContext context, {String? roleId}) {
    return Navigator.of(context).push<void>(
      _material<void>(RolePhrasesPage(roleId: roleId), rolePhrases),
    );
  }

  static Future<void> openSettings(BuildContext context) {
    return Navigator.of(context).push<void>(
      _material<void>(const SettingsPage(), settings),
    );
  }

  /// 交班台：三张值班卡与单张值班卡流程。
  static Route<void> shiftDeskRoute() =>
      _material<void>(const ShiftDeskPage(), shiftDesk);

  static Future<void> openShiftDesk(BuildContext context) {
    return Navigator.of(context).push<void>(shiftDeskRoute());
  }

  static Future<void> openShiftTask(
    BuildContext context,
    ShiftTask task, {
    ShiftLevel? level,
  }) {
    return Navigator.of(context).push<void>(
      _material<void>(
        ShiftTaskPage(task: task, initialLevel: level),
        '$shiftTask/${task.id}',
      ),
    );
  }

  /// 四板块：首页入口与板块页。
  static Future<void> openBoard(BuildContext context, BoardId boardId) {
    return Navigator.of(context).push<void>(
      _material<void>(BoardPage(board: boardId), board),
    );
  }

  /// 通用详情页：表达 / 讲解稿 / 对话。
  static Future<void> openExpression(BuildContext context, ContentItem item) {
    context.learning.markItemDone(item.id);
    return Navigator.of(context).push<void>(
      _material<void>(ContentDetailPage.expression(item: item), contentDetail),
    );
  }

  static Future<void> openGuide(BuildContext context, GuideScript script) {
    context.learning.markItemDone(script.id);
    return Navigator.of(context).push<void>(
      _material<void>(ContentDetailPage.guide(script: script), contentDetail),
    );
  }

  static Future<void> openDialogue(BuildContext context, DialogueScene scene) {
    context.learning.markItemDone(scene.id);
    return Navigator.of(context).push<void>(
      _material<void>(ContentDetailPage.dialogue(scene: scene), contentDetail),
    );
  }

  static Future<void> openOralTask(BuildContext context, OralTask task) {
    context.learning.markItemDone(task.id);
    return Navigator.of(context).push<void>(
      _material<void>(OralTaskPage(task: task), oralTask),
    );
  }

  /// --- 口语训练台 --------------------------------------------------------
  static Future<void> openRandomQa(
    BuildContext context, {
    int initialIndex = 0,
  }) {
    return Navigator.of(context).push<void>(
      _material<void>(
        RandomQaPage(initialIndex: initialIndex),
        '/practice/qa',
      ),
    );
  }

  static Future<void> openGuidePractice(
    BuildContext context, {
    int initialIndex = 0,
  }) {
    return Navigator.of(context).push<void>(
      _material<void>(
        GuidePracticePage(initialIndex: initialIndex),
        '/practice/guide',
      ),
    );
  }

  static Future<void> openItinerary(
    BuildContext context, {
    int initialIndex = 0,
  }) {
    return Navigator.of(context).push<void>(
      _material<void>(
        ItineraryPage(initialIndex: initialIndex),
        '/practice/itinerary',
      ),
    );
  }

  /// 主框架内的标签切换（首页 → 课程列表等）。
  static void openProgressTab(BuildContext context) {
    Navigator.of(context).push<void>(
      _material<void>(const ProgressPage(embedded: false), progress),
    );
  }
}
