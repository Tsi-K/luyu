import 'package:flutter/material.dart';

import '../../core/account.dart';
import '../../core/app_scope.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_chrome.dart';
import '../../design/widgets/app_side_rail.dart';
import '../academy/academy_home_page.dart';
import '../assistant/ayou_assistant_controller.dart';
import '../assistant/ayou_assistant_scope.dart';
import '../home/home_page.dart';
import '../profile/account_sheet.dart';
import '../profile/profile_page.dart';
import '../progress/progress_page.dart';

/// 主框架：四个一级页面用 IndexedStack 常驻，切换时保留滚动位置与状态。
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.askProfile = true});

  /// 首次进入是否自动弹出学习档案；测试里关掉，避免挡住底部导航。
  final bool askProfile;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  bool _askedProfile = false;
  bool _railCollapsed = false;
  AyouAssistantController? _assistant;

  @override
  void initState() {
    super.initState();
    if (widget.askProfile) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAskProfile());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AyouAssistantController? assistant = AyouAssistantScope.read(context);
    if (!identical(assistant, _assistant)) {
      _assistant?.setShellMounted(false);
      _assistant = assistant;
      assistant?.setShellMounted(true);
      assistant?.setShellTab(_index);
    }
  }

  @override
  void dispose() {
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
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    if (!mounted || _askedProfile || account.hasAccount) {
      return;
    }
    _askedProfile = true;
    await showAccountSheet(context, firstRun: true);
  }

  @override
  Widget build(BuildContext context) {
    final List<AppNavItem> items = <AppNavItem>[
      AppNavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: context.t('nav.home'),
      ),
      AppNavItem(
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore_rounded,
        label: context.t('nav.academy'),
      ),
      AppNavItem(
        icon: Icons.insights_outlined,
        activeIcon: Icons.insights_rounded,
        label: context.t('nav.progress'),
      ),
      AppNavItem(
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: context.t('nav.profile'),
      ),
    ];

    final Widget pages = IndexedStack(
      index: _index,
      children: const <Widget>[
        HomePage(),
        AcademyHomePage(embedded: true),
        ProgressPage(embedded: true),
        ProfilePage(embedded: true),
      ],
    );
    final void Function(int) select = (int value) {
      setState(() => _index = value);
      // 全局阿游只在首页标签弹「今日任务」提醒，切到其他标签不主动打扰。
      _assistant?.setShellTab(value);
    };

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= AppLayout.sidebarBreakpoint;
        if (wide) {
          return Scaffold(
            backgroundColor: context.palette.canvas,
            body: Row(
              children: <Widget>[
                AppSideRail(
                  items: items,
                  currentIndex: _index,
                  onSelect: select,
                  collapsed: _railCollapsed,
                  onToggle: () =>
                      setState(() => _railCollapsed = !_railCollapsed),
                ),
                Expanded(child: pages),
              ],
            ),
          );
        }
        return Scaffold(
          backgroundColor: context.palette.canvas,
          body: pages,
          bottomNavigationBar: AppBottomNav(
            items: items,
            currentIndex: _index,
            onSelect: select,
          ),
        );
      },
    );
  }
}
