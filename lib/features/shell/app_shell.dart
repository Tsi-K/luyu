import 'package:flutter/material.dart';

import '../../core/account.dart';
import '../../core/app_scope.dart';
import '../../core/guided_tour_store.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_chrome.dart';
import '../guide/guided_tour.dart';
import '../academy/academy_home_page.dart';
import '../assistant/ayou_assistant_controller.dart';
import '../assistant/ayou_assistant_scope.dart';
import '../courses/courses_page.dart';
import '../home/home_page.dart';
import '../profile/account_sheet.dart';
import '../profile/profile_page.dart';
import '../progress/progress_page.dart';
import 'app_shell_navigation.dart';

/// 主框架：五个一级页面用 IndexedStack 常驻，切换时保留滚动位置与状态。
///
/// 宽屏的左侧栏由 Navigator 外侧的 `AppDesktopFrame` 常驻绘制，主框架只
/// 负责正文；窄屏由本框架提供底部导航。
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.askProfile = true});

  /// 首次进入是否自动弹出学习档案；测试里关掉，避免挡住底部导航。
  final bool askProfile;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _localIndex = 0;
  bool _askedProfile = false;
  AyouAssistantController? _assistant;
  ShellNavigationController? _navigation;

  int get _index => _navigation?.index ?? _localIndex;

  @override
  void initState() {
    super.initState();
    if (widget.askProfile) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _startFirstRunGuidance(),
      );
    }
  }

  /// 首次建档结束后，如果升级公告/系统弹窗都已关闭，再启动高亮带路。
  /// [askProfile] 在生产为 true，测试通常关闭它以免导览遮挡被测控件。
  Future<void> _startFirstRunGuidance() async {
    await _maybeAskProfile();
    if (!mounted || !widget.askProfile) {
      return;
    }
    await _maybeStartGuidedTour();
  }

  Future<void> _maybeStartGuidedTour() async {
    const GuidedTourStore store = PrefsGuidedTourStore();
    if (await store.isSeen() || !mounted) {
      return;
    }
    // 等学习档案、升级首开公告和路由过渡结束；只有回到首页且没有上层
    // 路由时才打开导览。用户已离开首页则稍后回来再开始，不打断正在做的事。
    for (int attempt = 0; attempt < 100 && mounted; attempt++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (!mounted || await store.isSeen()) {
        return;
      }
      final NavigatorState navigator = Navigator.of(
        context,
        rootNavigator: true,
      );
      final bool topRouteCurrent = ModalRoute.of(context)?.isCurrent ?? false;
      final int tab = _navigation?.index ?? _localIndex;
      if (topRouteCurrent && !navigator.canPop() && tab == 0) {
        await showGuidedTour(context, onSelectTab: _select);
        return;
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ShellNavigationController? navigation = ShellNavigationScope.maybeOf(
      context,
    );
    if (!identical(navigation, _navigation)) {
      _navigation?.removeListener(_onNavigationChanged);
      _navigation = navigation;
      navigation?.addListener(_onNavigationChanged);
    }
    navigation?.setShellMounted(true);

    final AyouAssistantController? assistant = AyouAssistantScope.read(context);
    if (!identical(assistant, _assistant)) {
      _assistant?.setShellMounted(false);
      _assistant = assistant;
      assistant?.setShellMounted(true);
      assistant?.setShellTab(_index);
    }
  }

  void _onNavigationChanged() {
    if (!mounted) {
      return;
    }
    setState(() {});
    _assistant?.setShellTab(_index);
  }

  @override
  void dispose() {
    _navigation?.removeListener(_onNavigationChanged);
    _navigation?.setShellMounted(false);
    _assistant?.setShellMounted(false);
    super.dispose();
  }

  /// 第一次打开：如果没有学习档案，就先把「称呼 / 城市 / 水平」问清楚；
  /// 之后再打开直接进主框架，改档案去「我的」。
  Future<void> _maybeAskProfile() async {
    if (!mounted || _askedProfile) {
      return;
    }
    final AccountController account = context.account;
    if (!account.isLoaded) {
      // 等真实的磁盘读取结束，不用固定延时猜测。慢盘时旧的 400 ms
      // 超时会把尚未读完的已建档用户误当成新用户，每次重进都弹出建档引导。
      try {
        await account.load();
      } on Object {
        return;
      }
    }
    if (!mounted || _askedProfile || account.hasAccount) {
      return;
    }
    _askedProfile = true;
    await showAccountSheet(context, firstRun: true);
  }

  void _select(int value) {
    final ShellNavigationController? navigation = _navigation;
    if (navigation != null) {
      navigation.select(value);
    } else {
      setState(() => _localIndex = value);
    }
    // 全局阿游只在首页标签弹「今日任务」提醒，切到其他标签不主动打扰。
    _assistant?.setShellTab(value);
  }

  @override
  Widget build(BuildContext context) {
    final List<AppNavItem> items = appShellNavItems(context);
    final Widget pages = _AnimatedShellPages(
      index: _index,
      children: const <Widget>[
        HomePage(),
        CoursesPage(embedded: true),
        AcademyHomePage(embedded: true),
        ProgressPage(embedded: true),
        ProfilePage(embedded: true),
      ],
    );
    final bool wide =
        MediaQuery.sizeOf(context).width >= AppLayout.sidebarBreakpoint;
    if (wide) {
      return Scaffold(backgroundColor: context.palette.canvas, body: pages);
    }
    return Scaffold(
      backgroundColor: context.palette.canvas,
      body: pages,
      bottomNavigationBar: AppBottomNav(
        items: items,
        currentIndex: _index,
        onSelect: _select,
      ),
    );
  }
}

/// 一级标签共用的轻量切换动效：页面沿用 IndexedStack 常驻（滚动位置、
/// 表单与录音状态不丢），只在外层做一次短促的淡入 + 横向轻移，方向跟随
/// 标签顺序。系统开启「减弱动态效果」时直接落到终态。
class _AnimatedShellPages extends StatefulWidget {
  const _AnimatedShellPages({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_AnimatedShellPages> createState() => _AnimatedShellPagesState();
}

class _AnimatedShellPagesState extends State<_AnimatedShellPages>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.page,
    value: 1,
  );
  int _direction = 1;

  @override
  void didUpdateWidget(covariant _AnimatedShellPages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index == oldWidget.index) {
      return;
    }
    _direction = widget.index >= oldWidget.index ? 1 : -1;
    final Duration duration = AppMotion.resolve(context, AppMotion.page);
    _controller.duration = duration;
    if (duration == Duration.zero) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: IndexedStack(index: widget.index, children: widget.children),
      builder: (BuildContext context, Widget? child) {
        final double eased = Curves.easeOutCubic.transform(_controller.value);
        final double opacity = 0.72 + 0.28 * eased;
        final Offset shift = Offset(0.018 * _direction * (1 - eased), 0);
        return Opacity(
          key: const ValueKey<String>('shell.pageFade'),
          opacity: opacity,
          child: FractionalTranslation(
            key: const ValueKey<String>('shell.pageSlide'),
            translation: shift,
            child: child,
          ),
        );
      },
    );
  }
}
