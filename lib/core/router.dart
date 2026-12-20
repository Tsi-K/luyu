import 'package:flutter/material.dart';

import '../content/content_models.dart';
import '../content/content_schema.dart';
import '../core/app_scope.dart';
import '../features/board/board_page.dart';
import '../features/academy/academy_home_page.dart';
import '../features/academy/academy_models.dart';
import '../features/academy/culture_bridge_page.dart';
import '../features/academy/foundation_catalog.dart';
import '../features/academy/foundation_pages.dart';
import '../features/academy/journey_node_page.dart';
import '../features/academy/legacy_handover_page.dart';
import '../features/academy/review_page.dart';
import '../features/academy/roleplay_pages.dart';
import '../features/academy/stage_player_page.dart';
import '../features/courses/courses_page.dart';
import '../features/courses/scenario_browser_page.dart';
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
import '../features/settings/asr_models_page.dart';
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
  static const String academy = '/academy';
  static const String academyNode = '/academy/node';
  static const String academyStage = '/academy/stage';
  static const String academyRolePlay = '/academy/roleplay';
  static const String academyCulture = '/academy/culture';
  static const String academyReview = '/academy/review';
  static const String academyFoundation = '/academy/foundation';
  static const String academyLegacyHandover = '/academy/legacy-handover';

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

  /// 旧深链兼容：岗位分组已并入唯一情景对话浏览器，直接以按岗位视图打开。
  static Future<void> openScenarios(BuildContext context) {
    return openBoard(context, BoardId.dialogue,
        initialBrowseMode: ScenarioBrowseMode.byRole);
  }

  static Future<void> openProfile(BuildContext context) {
    return Navigator.of(context).push<void>(
      // 独立路由的「我的」必须带返回键；AppShell 内嵌的一级页才隐藏返回。
      _material<void>(const ProfilePage(embedded: false), profile),
    );
  }

  /// 岗位短句：默认读取当前档案岗位，也可由内容入口指定岗位。
  static Future<void> openRolePhrases(BuildContext context, {String? roleId}) {
    return Navigator.of(context).push<void>(
      _material<void>(RolePhrasesPage(roleId: roleId), rolePhrases),
    );
  }

  static Future<void> openSettings(BuildContext context) {
    return Navigator.of(context).push<void>(settingsRoute());
  }

  /// 语音模型专页：听示范不需要模型；口语评分所需的离线识别模型在这里下载。
  static Future<void> openAsrModels(BuildContext context) {
    return Navigator.of(context).push<void>(
      _material<void>(const AsrModelsPage(), 'speech-models'),
    );
  }

  /// 设置页路由：供没有 Navigator 祖先上下文的全局浮层使用。
  static Route<void> settingsRoute() =>
      _material<void>(const SettingsPage(), settings);

  /// 交班台：三张值班卡与单张值班卡流程。
  static Route<void> shiftDeskRoute() =>
      _material<void>(const ShiftDeskPage(), shiftDesk);

  static Future<void> openShiftDesk(BuildContext context) {
    return Navigator.of(context).push<void>(shiftDeskRoute());
  }

  // --- 南洋通关 · 阿游伴学（0.8.0）-------------------------------------------
  /// 完整学习总览：两条地图线、每日任务、徽章与学习报告。
  static Future<void> openAcademy(BuildContext context) {
    return Navigator.of(context).push<void>(academyRoute());
  }

  /// 通关总览路由：全局阿游气泡可直接用它导航。
  static Route<void> academyRoute() =>
      _material<void>(const AcademyHomePage(), academy);

  /// 错题本空状态里的「去闯关」：回到通关图/总览。
  static Future<void> openJourney(BuildContext context) => openAcademy(context);

  static Future<void> openJourneyNode(BuildContext context, JourneyNode node) {
    return Navigator.of(context).push<void>(
      _material<void>(JourneyNodePage(node: node), '$academyNode/${node.id}'),
    );
  }

  static Future<void> openStage(
    BuildContext context,
    JourneyNode node,
    JourneyStage stage,
  ) {
    return Navigator.of(context).push<void>(stageRoute(node, stage));
  }

  /// 关卡挑战路由（带路由名，供阿游识别题目页并计算停留时长）。
  static Route<void> stageRoute(JourneyNode node, JourneyStage stage) =>
      _material<void>(
        StagePlayerPage(node: node, stage: stage),
        '$academyStage/${stage.id}',
      );

  static Future<void> openRolePlay(BuildContext context) {
    return Navigator.of(context).push<void>(
      _material<void>(const RolePlayPage(), academyRolePlay),
    );
  }

  static Future<void> openRolePlayMission(
    BuildContext context,
    RolePlayMission mission,
  ) {
    return Navigator.of(context).push<void>(
      _material<void>(
        RolePlayMissionPage(mission: mission),
        '$academyRolePlay/${mission.id}',
      ),
    );
  }

  static Future<void> openCultureBridge(BuildContext context) {
    return Navigator.of(context).push<void>(
      _material<void>(const CultureBridgePage(), academyCulture),
    );
  }

  static Future<void> openReview(BuildContext context) {
    return Navigator.of(context).push<void>(reviewRoute());
  }

  /// 错题回炉路由：全局阿游气泡可直接用它导航。
  static Route<void> reviewRoute() =>
      _material<void>(const ReviewPage(), academyReview);

  /// 经典交班台：0.7.0 三张值班卡的综合实战回访入口。
  static Future<void> openLegacyHandover(BuildContext context) {
    return Navigator.of(context).push<void>(
      _material<void>(const LegacyHandoverPage(), academyLegacyHandover),
    );
  }

  static Future<void> openFoundation(
    BuildContext context, {
    FoundationLesson? lesson,
  }) {
    if (lesson == null) {
      return Navigator.of(context).push<void>(
        _material<void>(const FoundationPage(), academyFoundation),
      );
    }
    return Navigator.of(context).push<void>(
      _material<void>(
        FoundationLessonPage(lesson: lesson),
        '$academyFoundation/${lesson.id}',
      ),
    );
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

  /// 四板块统一入口：第 1/2/4 步进入各自 BoardPage，第 3 步情景对话进入
  /// 唯一独立的 ScenarioBrowserPage；旧参数仍保留简化调用。
  static Future<void> openBoard(
    BuildContext context,
    BoardId boardId, {
    ScenarioBrowseMode? initialBrowseMode,
  }) {
    final Widget page = boardId == BoardId.dialogue
        ? ScenarioBrowserPage(
            initialMode: initialBrowseMode ?? ScenarioBrowseMode.list,
          )
        : BoardPage(board: boardId);
    return Navigator.of(context).push<void>(
      _material<void>(page, board),
    );
  }

  /// 通用详情页：表达 / 讲解稿 / 对话。
  static Future<void> openExpression(
    BuildContext context,
    ContentItem item, {
    bool replace = false,
  }) {
    context.learning.markItemDone(item.id);
    final Route<void> route = _material<void>(
      ContentDetailPage.expression(item: item),
      contentDetail,
    );
    if (replace) {
      // 「同类表达」是同一组里的平级切换：替换当前详情页而不是继续压栈，
      // 否则连续点几句后返回要一层层退。返回键会直接回到进入详情前的页面。
      return Navigator.of(context)
          .pushReplacement<void, void>(route)
          .then((_) {});
    }
    return Navigator.of(context).push<void>(route);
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
