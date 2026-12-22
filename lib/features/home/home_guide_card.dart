import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/home_guide_store.dart';
import '../../design/tokens.dart';
import '../../design/travel_motifs.dart';

const List<String> _stepArt = <String>[
  'assets/images/travel/guide-01-speak.png',
  'assets/images/travel/guide-02-route.png',
  'assets/images/travel/guide-03-stamps.png',
  'assets/images/travel/guide-04-ayou.png',
];

/// 首页首次使用指引「初到旅语 · 四步会客」。
///
/// 首次进入首页时展示；右上角关闭、底部「跳过指引」或走完四步都会把
/// `lvyu.guide.home.v1.seen` 写为 true。重开入口在「我的 → 关于/帮助」。
class HomeGuideCard extends StatefulWidget {
  const HomeGuideCard({super.key, this.store = const PrefsHomeGuideStore()});

  final HomeGuideStore store;

  @override
  State<HomeGuideCard> createState() => _HomeGuideCardState();
}

class _HomeGuideCardState extends State<HomeGuideCard> {
  bool _loaded = false;
  bool _visible = false;
  bool _closing = false;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final bool seen = await widget.store.isSeen();
    if (!mounted) {
      return;
    }
    setState(() {
      _loaded = true;
      _visible = !seen;
    });
  }

  Future<void> _close() async {
    if (_closing) {
      return;
    }
    _closing = true;
    await widget.store.markSeen();
    if (mounted) {
      setState(() => _visible = false);
    }
  }

  void _next() {
    if (_step >= 3) {
      _close();
      return;
    }
    setState(() => _step += 1);
  }

  void _prev() {
    if (_step > 0) {
      setState(() => _step -= 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || !_visible) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.lg),
      child: _GuidePanel(
        key: const ValueKey<String>('home.guide.card'),
        step: _step,
        onStep: (int value) => setState(() => _step = value),
        onNext: _next,
        onPrev: _prev,
        onClose: _close,
        closeKey: const ValueKey<String>('home.guide.close'),
      ),
    );
  }
}

/// 从「我的」重新打开四步导览（只读回顾，不改 seen 状态）。
Future<void> showHomeGuideTour(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) {
      final AppPalette p = sheetContext.palette;
      final double maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.9;
      return SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Theme(
              data: Theme.of(sheetContext).copyWith(
                extensions: <ThemeExtension<dynamic>>[
                  AppPaletteTheme(palette: p)
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: _GuideBody(
                  onClose: () => Navigator.of(sheetContext).maybePop(),
                  closeKey: const ValueKey<String>('home.guide.sheetClose'),
                  embeddedInSheet: true,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _GuidePanel extends StatelessWidget {
  const _GuidePanel({
    super.key,
    required this.step,
    required this.onStep,
    required this.onNext,
    required this.onPrev,
    required this.onClose,
    required this.closeKey,
  });

  final int step;
  final ValueChanged<int> onStep;
  final VoidCallback onNext;
  final VoidCallback onPrev;
  final VoidCallback onClose;
  final Key closeKey;

  @override
  Widget build(BuildContext context) {
    return _GuideBody(
      onClose: onClose,
      closeKey: closeKey,
      externalStep: step,
      onExternalStep: onStep,
      onExternalNext: onNext,
      onExternalPrev: onPrev,
    );
  }
}

/// 四步内容本体：首页卡片与「我的」重开弹层共用，避免两处文案漂移。
class _GuideBody extends StatefulWidget {
  const _GuideBody({
    required this.onClose,
    required this.closeKey,
    this.externalStep,
    this.onExternalStep,
    this.onExternalNext,
    this.onExternalPrev,
    this.embeddedInSheet = false,
  });

  final VoidCallback onClose;
  final Key closeKey;
  final int? externalStep;
  final ValueChanged<int>? onExternalStep;
  final VoidCallback? onExternalNext;
  final VoidCallback? onExternalPrev;
  final bool embeddedInSheet;

  @override
  State<_GuideBody> createState() => _GuideBodyState();
}

class _GuideBodyState extends State<_GuideBody> {
  int _internalStep = 0;

  int get _step => widget.externalStep ?? _internalStep;

  void _go(int next) {
    if (widget.externalStep != null) {
      if (next >= 4) {
        widget.onClose();
      } else {
        widget.onExternalStep?.call(next);
      }
      return;
    }
    if (next >= 4) {
      widget.onClose();
    } else {
      setState(() => _internalStep = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final int step = _step;
    final int n = step + 1;
    final String title = context.t('home.guide.step.$n.title');
    final String body = context.t('home.guide.step.$n.body');
    final String tip = context.t('home.guide.step.$n.tip');
    final String kicker = context.t('home.guide.step.$n.kicker');
    const Color onDark = Color(0xFFFFF8EC);
    const Color gold = Color(0xFFF6D58C);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFF084E49),
              Color(0xFF0A5955),
              Color(0xFF0B665F),
            ],
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: const Color(0x66F6D58C)),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: fade(const Color(0xFF084E49), p.isDark ? 0.35 : 0.20),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: <Widget>[
            const Positioned.fill(
              child: SongketMotif(color: gold, opacity: 0.16, cell: 30),
            ),
            Positioned(
              right: -34,
              top: -34,
              child: Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: fade(gold, 0.20), width: 18),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xl,
                AppSpace.lg,
                AppSpace.md,
                AppSpace.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Image.asset(
                          _stepArt[step],
                          width: 58,
                          height: 46,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          errorBuilder: (_, __, ___) => Container(
                            width: 50,
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: fade(gold, 0.20),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Icon(Icons.auto_stories_rounded,
                                size: 18, color: gold),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpace.sm + 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              context.t('home.guide.eyebrow'),
                              style: context.tt.labelSmall?.copyWith(
                                color: gold,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              kicker,
                              key: const ValueKey<String>('home.guide.kicker'),
                              style: context.tt.titleSmall?.copyWith(
                                color: onDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: context.t('home.guide.skip'),
                        child: IconButton(
                          key: widget.closeKey,
                          tooltip: context.t('home.guide.skip'),
                          onPressed: widget.onClose,
                          icon: const Icon(Icons.close_rounded, size: 20),
                          color: onDark,
                          style: IconButton.styleFrom(
                            backgroundColor: fade(Colors.black, 0.16),
                            minimumSize: const Size(44, 44),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.md),
                  AnimatedSize(
                    duration: reduceMotion ? Duration.zero : AppMotion.base,
                    curve: AppMotion.emphasized,
                    alignment: Alignment.topLeft,
                    child: AnimatedSwitcher(
                      duration: reduceMotion ? Duration.zero : AppMotion.base,
                      switchInCurve: AppMotion.enter,
                      child: Column(
                        key: ValueKey<String>('home.guide.step.$n'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            title,
                            key: const ValueKey<String>('home.guide.title'),
                            style: context.tt.headlineSmall?.copyWith(
                              color: onDark,
                              fontWeight: FontWeight.w600,
                              height: 1.32,
                              fontFamily: 'NotoSerifSC',
                            ),
                          ),
                          const SizedBox(height: AppSpace.sm),
                          Text(
                            body,
                            style: context.tt.bodyMedium?.copyWith(
                              color: fade(onDark, 0.88),
                              height: 1.7,
                            ),
                          ),
                          const SizedBox(height: AppSpace.md),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.md,
                              vertical: AppSpace.sm,
                            ),
                            decoration: BoxDecoration(
                              color: fade(Colors.black, 0.16),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                              border: Border.all(color: fade(gold, 0.28)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(Icons.auto_awesome_rounded,
                                    size: 14, color: gold),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    tip,
                                    style: context.tt.labelSmall?.copyWith(
                                      color: onDark,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
                  Row(
                    children: <Widget>[
                      for (int i = 0; i < 4; i++)
                        Semantics(
                          button: true,
                          selected: i == step,
                          label: context.tn('home.guide.stepLabel',
                              <String, String>{'n': '${i + 1}'}),
                          child: InkWell(
                            key: ValueKey<String>('home.guide.dot.${i + 1}'),
                            onTap: () => _go(i),
                            customBorder: const StadiumBorder(),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 18.5,
                                horizontal: 3,
                              ),
                              child: AnimatedContainer(
                                duration: reduceMotion
                                    ? Duration.zero
                                    : AppMotion.fast,
                                curve: AppMotion.emphasized,
                                width: i == step ? 22 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: i == step ? gold : fade(onDark, 0.34),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                          ),
                        ),
                      const Spacer(),
                      Text(
                        context.tn('home.guide.stepLabel',
                            <String, String>{'n': '$n'}),
                        style: context.tt.labelSmall?.copyWith(
                          color: fade(onDark, 0.76),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpace.sm,
                    runSpacing: AppSpace.xs,
                    children: <Widget>[
                      if (step > 0)
                        TextButton.icon(
                          key: const ValueKey<String>('home.guide.prev'),
                          onPressed: () => _go(step - 1),
                          style: TextButton.styleFrom(foregroundColor: onDark),
                          icon: const Icon(Icons.arrow_back_rounded, size: 16),
                          label: Text(context.t('home.guide.prev')),
                        ),
                      if (step < 3)
                        TextButton(
                          key: const ValueKey<String>('home.guide.skip'),
                          onPressed: widget.onClose,
                          style: TextButton.styleFrom(
                            foregroundColor: fade(onDark, 0.86),
                          ),
                          child: Text(context.t('home.guide.skip')),
                        ),
                      FilledButton.icon(
                        key: const ValueKey<String>('home.guide.next'),
                        onPressed: () => _go(step + 1),
                        style: FilledButton.styleFrom(
                          backgroundColor: gold,
                          foregroundColor: const Color(0xFF2A1B08),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.lg,
                            vertical: AppSpace.sm + 2,
                          ),
                        ),
                        icon: Icon(
                          step == 3
                              ? Icons.wb_sunny_rounded
                              : Icons.arrow_forward_rounded,
                          size: 17,
                        ),
                        label: Text(context.t(step == 3
                            ? 'home.guide.finish'
                            : 'home.guide.next')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
