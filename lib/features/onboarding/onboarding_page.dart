import 'package:flutter/material.dart';

import '../../content/content_repository.dart';
import '../../content/content_scope.dart';
import '../../core/app_scope.dart';
import '../../core/app_language.dart';
import '../../core/level_guide.dart';
import '../../core/router.dart';
import '../../data/mock_data.dart';
import '../../data/models.dart';
import '../../design/tokens.dart';
import '../../design/widgets/app_button.dart';
import '../../design/widgets/app_tag.dart';
import '../../design/widgets/placeholders.dart';

/// 启动引导：3 页价值说明 + 1 页初始设置（岗位 / 水平 / 每日目标）。
///
/// 设计意图：
///   - 不放大标题海报，用「场景封面 + 一句主张 + 三个标签」保持克制；
///   - 第 4 页把设置收进来，避免让用户在首页面对空状态；
///   - 界面语言在这里第一次可选（设置会持久化），跳过后用默认值进入首页。
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static const int _pageCount = 4;

  final PageController _controller = PageController();
  int _index = 0;
  String _roleId = 'guide';
  Level _level = Level.starter;
  int _goalMinutes = 10;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goNext() {
    if (_index >= _pageCount - 1) {
      context.settings.saveOnboardingProfile(
        roleId: _roleId,
        level: _level.code,
        goalMinutes: _goalMinutes,
      );
      Routes.enterApp(context);
      return;
    }
    _controller.nextPage(
      duration: AppMotion.page,
      curve: AppMotion.emphasized,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isLast = _index == _pageCount - 1;
    final AppPalette p = context.palette;
    final ContentLoadResult? content = ContentScope.maybeOf(context);
    final int sceneCount = content == null
        ? 0
        : content.bundle.guide.scripts.length +
            content.bundle.dialogue.scenes.length;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.onboardingMaxWidth,
            ),
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.page,
                    AppSpace.md,
                    AppSpace.sm,
                    0,
                  ),
                  child: Row(
                    children: <Widget>[
                      const BrandMark(size: 34),
                      const SizedBox(width: AppSpace.sm + 2),
                      Text(
                        context.t('app.name'),
                        style: context.tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const Spacer(),
                      if (!isLast)
                        TextButton(
                          onPressed: () => Routes.enterApp(context),
                          child: Text(context.t('common.skip')),
                        )
                      else
                        const SizedBox(height: 40),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (int value) =>
                        setState(() => _index = value),
                    children: <Widget>[
                      _IntroSlide(
                        title: context.t('onboard.title1'),
                        body: context.t('onboard.body1'),
                        asset: 'assets/images/guide/klcc.jpg',
                        toneIndex: 0,
                        variant: 3,
                        icon: Icons.account_balance_outlined,
                        tags: <String>[
                          context.t('onboard.tagGuide'),
                          context.t('onboard.tagFront'),
                          context.t('onboard.tagServe'),
                        ],
                      ),
                      _IntroSlide(
                        title: context.t('onboard.title2'),
                        body: context.t('onboard.body2'),
                        asset: 'assets/images/scene/checkin.jpg',
                        toneIndex: 1,
                        variant: 2,
                        icon: Icons.public_rounded,
                        tags: <String>[
                          context.tn('onboard.tagScenes', <String, String>{
                            'n': '$sceneCount',
                          }),
                          context.tn('onboard.tagRoles', <String, String>{
                            'n': '${MockData.roles.length}',
                          }),
                          context.t('onboard.tagLevels'),
                        ],
                      ),
                      _IntroSlide(
                        title: context.t('onboard.title3'),
                        body: context.t('onboard.body3'),
                        asset: 'assets/images/scene/dining.jpg',
                        toneIndex: 3,
                        variant: 0,
                        icon: Icons.trending_up_rounded,
                        tags: <String>[
                          context.t('onboard.tagPinyin'),
                          context.t('onboard.tagShadow'),
                          context.t('onboard.tagQuiz'),
                        ],
                      ),
                      _SetupSlide(
                        roleId: _roleId,
                        level: _level,
                        goalMinutes: _goalMinutes,
                        onRole: (String id) => setState(() => _roleId = id),
                        onLevel: (Level value) =>
                            setState(() => _level = value),
                        onGoal: (int value) =>
                            setState(() => _goalMinutes = value),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.page,
                    AppSpace.sm,
                    AppSpace.page,
                    AppSpace.lg,
                  ),
                  child: Column(
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List<Widget>.generate(
                          _pageCount,
                          (int i) => AnimatedContainer(
                            duration: AppMotion.base,
                            curve: AppMotion.emphasized,
                            width: i == _index ? 22 : 7,
                            height: 7,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: i == _index ? p.primary : p.line,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpace.lg),
                      AppButton(
                        label: isLast
                            ? context.t('onboard.enter')
                            : context.t('common.next'),
                        trailingIcon: isLast
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        expand: true,
                        onPressed: _goNext,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IntroSlide extends StatelessWidget {
  const _IntroSlide({
    required this.title,
    required this.body,
    required this.asset,
    required this.toneIndex,
    required this.variant,
    required this.icon,
    required this.tags,
  });

  final String title;
  final String body;
  final String asset;
  final int toneIndex;
  final int variant;
  final IconData icon;
  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.lg,
        AppSpace.page,
        AppSpace.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _IntroHero(
            asset: asset,
            toneIndex: toneIndex,
            variant: variant,
            icon: icon,
          ),
          const SizedBox(height: AppSpace.x3l),
          Text(
            title,
            style: context.tt.displaySmall?.copyWith(height: 1.42),
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            body,
            style: context.tt.bodyLarge?.copyWith(color: p.inkSecondary),
          ),
          const SizedBox(height: AppSpace.xl),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: tags
                .map<Widget>(
                  (String label) => AppTag(label: label, dense: true),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _IntroHero extends StatelessWidget {
  const _IntroHero({
    required this.asset,
    required this.toneIndex,
    required this.variant,
    required this.icon,
  });

  final String asset;
  final int toneIndex;
  final int variant;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      key: const Key('onboarding.hero'),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: SizedBox(
        height: 232,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.asset(
              asset,
              fit: BoxFit.cover,
              errorBuilder:
                  (BuildContext context, Object error, StackTrace? stack) {
                return SceneCover(
                  tone: CoverPalette.byIndex(toneIndex),
                  variant: variant,
                  height: 232,
                  width: double.infinity,
                  radius: AppRadius.lg,
                  child: const SizedBox.shrink(),
                );
              },
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Colors.black.withValues(alpha: 0.34),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.42),
                  ],
                  stops: const <double>[0, 0.45, 1],
                ),
              ),
            ),
            Positioned(
              left: AppSpace.xl,
              top: AppSpace.xl,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: fade(Colors.white, 0.2),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: fade(Colors.white, 0.28)),
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
            ),
            Positioned(
              left: AppSpace.xl,
              bottom: AppSpace.lg,
              child: Text(
                'LUYU · 旅语',
                style: context.tt.labelSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.6,
                  shadows: const <Shadow>[
                    Shadow(color: Colors.black26, blurRadius: 8),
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

class _SetupSlide extends StatelessWidget {
  const _SetupSlide({
    required this.roleId,
    required this.level,
    required this.goalMinutes,
    required this.onRole,
    required this.onLevel,
    required this.onGoal,
  });

  final String roleId;
  final Level level;
  final int goalMinutes;
  final ValueChanged<String> onRole;
  final ValueChanged<Level> onLevel;
  final ValueChanged<int> onGoal;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.lg,
        AppSpace.page,
        AppSpace.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            context.t('onboard.language'),
            style: context.tt.headlineSmall,
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: AppLanguage.values.map<Widget>((AppLanguage lang) {
              return AppChoiceChip(
                label: lang.nativeLabel,
                selected: lang == context.language,
                onTap: () => context.settings.setLanguage(lang),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpace.section),
          Text(
            context.t('onboard.pickRole'),
            style: context.tt.headlineSmall,
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: MockData.roles.map<Widget>((Role role) {
              return AppChoiceChip(
                label: role.name.of(context.language),
                selected: role.id == roleId,
                onTap: () => onRole(role.id),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpace.section),
          Text(
            context.t('onboard.pickLevel'),
            style: context.tt.headlineSmall,
          ),
          const SizedBox(height: AppSpace.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => showLevelGuideSheet(context),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 36),
              ),
              child: Text(context.t('account.levelGuide')),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: Level.values.map<Widget>((Level value) {
              return AppChoiceChip(
                label: levelLabel(context, value.code),
                selected: value == level,
                onTap: () => onLevel(value),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpace.section),
          Text(
            context.t('onboard.goal'),
            style: context.tt.headlineSmall,
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: <int>[10, 20, 30].map<Widget>((int minutes) {
              return AppChoiceChip(
                label: '$minutes ${context.t('common.minutes')}',
                selected: minutes == goalMinutes,
                onTap: () => onGoal(minutes),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
