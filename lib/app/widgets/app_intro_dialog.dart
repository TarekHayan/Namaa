import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_layout.dart';
import '../theme/app_motion.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import '../theme/app_world.dart';
import '../theme/app_world_theme.dart';
import 'app_button.dart';
import 'app_character_drawing.dart';
import 'app_checkbox_row.dart';
import 'app_pill.dart';
import 'app_step_indicator.dart';
import 'app_world_scene.dart';

const Key kIntroDialogKey = Key('intro_dialog');
const Key kIntroCardKey = Key('intro_card');
const Key kIntroPrimaryKey = Key('intro_primary');
const Key kIntroPrevKey = Key('intro_prev');
const Key kIntroSkipKey = Key('intro_skip');
const Key kIntroCloseKey = Key('intro_close');
const Key kIntroNeverKey = Key('intro_never');
const Key kIntroStepsKey = Key('intro_steps');
const Key kIntroTitleKey = Key('intro_title');
const Key kIntroSceneKey = Key('intro_scene');

/// One line of an intro: an icon tile, a title and an optional sentence. A
/// row that is not built yet shows [soonLabel] at its end and is dimmed.
@immutable
final class AppIntroRow {
  const AppIntroRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.soonLabel,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? soonLabel;
}

/// One point of an intro: an icon tile and a sentence.
@immutable
final class AppIntroPoint {
  const AppIntroPoint({required this.icon, required this.text});

  final IconData icon;
  final String text;
}

/// One page of an intro: the character's [pose], a [title], a [line], and
/// then rows, a tip or points. A welcome has several pages; a tab's card has
/// one.
@immutable
final class AppIntroPage {
  const AppIntroPage({
    required this.title,
    required this.line,
    this.pose = AppCharacterPose.present,
    this.rows = const [],
    this.tipLabel,
    this.tip,
    this.points = const [],
  });

  final String title;
  final String line;
  final AppCharacterPose pose;
  final List<AppIntroRow> rows;

  /// A short promise or tip in a tinted box, with its small [tipLabel].
  final String? tipLabel;
  final String? tip;
  final List<AppIntroPoint> points;
}

/// The words of an intro's controls, translated by the caller.
@immutable
final class AppIntroLabels {
  const AppIntroLabels({
    required this.badge,
    required this.close,
    required this.skip,
    required this.next,
    required this.prev,
    required this.start,
    required this.gotIt,
    required this.never,
    required this.stepText,
    required this.stepLabel,
  });

  /// The character's name badge above the title («بُرعُم · مرشدك في «إنجاز»»).
  final String badge;
  final String close;
  final String skip;
  final String next;
  final String prev;
  final String start;
  final String gotIt;

  /// The check box row («لا تعرض هذا مرة أخرى»).
  final String never;

  /// The position as text («1 من 3») and as a screen reader hears it
  /// («الخطوة 1 من 3»), for step `i` of `n`.
  final String Function(int i, int n) stepText;
  final String Function(int i, int n) stepLabel;
}

/// An intro that was opened with [showAppIntro].
final class AppIntroHandle {
  AppIntroHandle._(this._navigator, this._route, this.closed);

  final NavigatorState _navigator;
  final TransitionRoute<void> _route;

  /// Completes when the intro has left the screen, after its closing
  /// transition (at once under reduced motion). Focus can only go back to
  /// where it was once the intro's own focus scope is gone.
  Future<void> get gone => _route.completed;

  /// Completes when the intro has closed, with whether «لا تعرض هذا مرة
  /// أخرى» was ticked at that moment, whichever way it closed.
  final Future<bool> closed;

  /// Closes the intro now, as if it was dismissed (what a page that takes
  /// the whole window does to an intro that is still up).
  void dismiss() {
    if (_route.isActive) _navigator.removeRoute(_route);
  }
}

/// Opens an intro over the page: a card in the middle of the window with the
/// world's character standing on its top edge. [pages] with one page is a
/// card («فهمت»); with several it is a walk-through («التالي» and «السابق»,
/// «تخطٍّ» before the last page, «ابدأ» on it).
///
/// «ابدأ», «فهمت», ✕, Esc, the scrim and device back all close it, and so
/// does «تخطٍّ». [AppIntroHandle.closed] says whether «لا تعرض هذا مرة أخرى»
/// was ticked when it closed: the caller stores the choice.
///
/// The card rises and fades in over [AppMotion.introEnter] and the character
/// makes a small welcome gesture; reduced motion shows the final state at
/// once. The card is a dialog route, so focus starts on the primary button,
/// stays inside while it is open and returns to where it was when it closes.
AppIntroHandle showAppIntro({
  required BuildContext context,
  required AppWorld world,
  required List<AppIntroPage> pages,
  required AppIntroLabels labels,
}) {
  assert(pages.isNotEmpty, 'an intro needs at least one page');
  final ticked = ValueNotifier<bool>(false);
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = RawDialogRoute<void>(
    barrierLabel: labels.close,
    barrierColor: AppColors.inWorld(context, world).scrim,
    transitionDuration: AppMotion.reduced(context)
        ? Duration.zero
        : AppMotion.introEnter,
    // The scrim fades with the route; the card moves on its own.
    transitionBuilder: (context, animation, secondary, child) => child,
    pageBuilder: (context, animation, secondary) => AppWorldTheme(
      world: world,
      child: _IntroCard(pages: pages, labels: labels, ticked: ticked),
    ),
  );
  final closed = navigator.push<void>(route).then((_) {
    final result = ticked.value;
    ticked.dispose();
    return result;
  });
  return AppIntroHandle._(navigator, route, closed);
}

class _IntroCard extends StatefulWidget {
  const _IntroCard({
    required this.pages,
    required this.labels,
    required this.ticked,
  });

  final List<AppIntroPage> pages;
  final AppIntroLabels labels;
  final ValueNotifier<bool> ticked;

  @override
  State<_IntroCard> createState() => _IntroCardState();
}

class _IntroCardState extends State<_IntroCard> {
  int _index = 0;

  bool get _walkThrough => widget.pages.length > 1;
  bool get _last => _index == widget.pages.length - 1;

  void _close() => Navigator.of(context).pop();

  void _move(int by) => setState(() => _index += by);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final page = widget.pages[_index];
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= AppLayout.railBreakpoint;
    final cardWidth = wide
        ? AppLayout.introCardWide
        : math.min(AppLayout.introCardPhone, size.width - AppSpacing.s4 * 2);
    final pad = wide ? AppSpacing.s6 : AppSpacing.s5;
    final animation = ModalRoute.of(context)?.animation;
    final card = DecoratedBox(
      key: kIntroCardKey,
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: AppRadii.xlAll,
        border: Border.all(color: colors.borderStrong),
        boxShadow: colors.overlayShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _band(context, page, animation),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                pad,
                AppSpacing.s2,
                pad,
                AppSpacing.s3,
              ),
              child: _content(context, page),
            ),
          ),
          _footer(context, pad),
        ],
      ),
    );
    return Material(
      type: MaterialType.transparency,
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _close},
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s4,
              AppSpacing.s3 + AppSizes.introCharacterRise,
              AppSpacing.s4,
              AppSpacing.s3,
            ),
            child: Center(
              child: SizedBox(
                width: cardWidth,
                child: Semantics(
                  key: kIntroDialogKey,
                  role: SemanticsRole.dialog,
                  container: true,
                  explicitChildNodes: true,
                  scopesRoute: true,
                  namesRoute: true,
                  label: page.title,
                  child: animation == null
                      ? card
                      : AnimatedBuilder(
                          animation: animation,
                          builder: (context, child) {
                            final t = AppMotion.introCurve.transform(
                              animation.value.clamp(0.0, 1.0),
                            );
                            return Opacity(
                              opacity: t,
                              child: Transform.translate(
                                offset: Offset(
                                  0,
                                  (1 - t) * AppMotion.introRise,
                                ),
                                child: child,
                              ),
                            );
                          },
                          child: card,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// How far below its place the character is at [a] of the route's
  /// animation: it starts [AppMotion.introGestureFrom] px low, lifts to
  /// [AppMotion.introGestureLift] px above its place by 70% and settles.
  static double _gestureOffset(double a) {
    const peak = AppMotion.introGesturePeak;
    if (a < peak) {
      final p = Curves.easeOut.transform((a / peak).clamp(0.0, 1.0));
      return AppMotion.introGestureFrom +
          (-AppMotion.introGestureLift - AppMotion.introGestureFrom) * p;
    }
    final q = Curves.easeOut.transform(
      ((a - peak) / (1 - peak)).clamp(0.0, 1.0),
    );
    return -AppMotion.introGestureLift * (1 - q);
  }

  /// The scene band across the top of the card with the character reaching
  /// above it, «تخطٍّ» at the start and ✕ at the end.
  Widget _band(
    BuildContext context,
    AppIntroPage page,
    Animation<double>? animation,
  ) {
    final colors = AppColors.of(context);
    final labels = widget.labels;
    Widget scene = AppWorldScene(
      key: kIntroSceneKey,
      moment: AppSceneMoment.intro,
      pose: page.pose,
      spark: page.pose == AppCharacterPose.welcome,
    );
    if (animation != null) {
      scene = AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          final a = animation.value.clamp(0.0, 1.0);
          return Opacity(
            opacity: const Interval(0, AppMotion.introGestureFade).transform(a),
            child: Transform.translate(
              offset: Offset(0, _gestureOffset(a)),
              child: child,
            ),
          );
        },
        child: scene,
      );
    }
    return SizedBox(
      height: AppSizes.introBand,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -AppSizes.introCharacterRise,
            left: 0,
            right: 0,
            height: AppSizes.introScene,
            child: scene,
          ),
          if (_walkThrough && !_last)
            PositionedDirectional(
              top: AppSpacing.s1,
              start: AppSpacing.s1,
              child: _SkipButton(
                key: kIntroSkipKey,
                label: labels.skip,
                onTap: _close,
              ),
            ),
          PositionedDirectional(
            top: AppSpacing.s1,
            end: AppSpacing.s1,
            child: _CloseButton(
              key: kIntroCloseKey,
              label: labels.close,
              onTap: _close,
              colors: colors,
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, AppIntroPage page) {
    final colors = AppColors.of(context);
    Widget tile(IconData icon, {bool dim = false}) => Container(
      width: AppSizes.introTile,
      height: AppSizes.introTile,
      decoration: BoxDecoration(
        color: dim ? colors.surfaceTertiary : colors.accentSoft,
        borderRadius: AppRadii.smAll,
      ),
      child: Icon(
        icon,
        size: AppSizes.iconMd,
        color: dim ? colors.textSecondary : colors.accentText,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: AppPill(
            label: widget.labels.badge,
            textRole: AppTextRole.captionStrong,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s3,
              vertical: AppSpacing.s1,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s1),
        Semantics(
          header: true,
          child: Text(
            page.title,
            key: kIntroTitleKey,
            textAlign: TextAlign.center,
            style: AppTypography.role(AppTextRole.heading, colors.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpacing.s1),
        Text(
          page.line,
          textAlign: TextAlign.center,
          style: AppTypography.role(AppTextRole.body, colors.textSecondary),
        ),
        if (page.rows.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s4),
          for (var i = 0; i < page.rows.length; i++)
            Container(
              constraints: const BoxConstraints(minHeight: AppSizes.optionTile),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : Border(top: BorderSide(color: colors.border)),
              ),
              child: Row(
                children: [
                  tile(page.rows[i].icon, dim: page.rows[i].soonLabel != null),
                  const SizedBox(width: AppSpacing.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          page.rows[i].title,
                          style: AppTypography.role(
                            AppTextRole.bodyStrong,
                            colors.textPrimary,
                          ),
                        ),
                        if (page.rows[i].subtitle != null)
                          Text(
                            page.rows[i].subtitle!,
                            style: AppTypography.role(
                              AppTextRole.label,
                              colors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (page.rows[i].soonLabel != null) ...[
                    const SizedBox(width: AppSpacing.s2),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s3,
                        vertical: AppSpacing.s1,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.fullAll,
                        border: Border.all(color: colors.borderStrong),
                      ),
                      child: Text(
                        page.rows[i].soonLabel!,
                        style: AppTypography.role(
                          AppTextRole.caption,
                          colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
        if (page.tip != null) ...[
          const SizedBox(height: AppSpacing.s4),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s4,
              vertical: AppSpacing.s3,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceTertiary,
              borderRadius: AppRadii.lgAll,
            ),
            child: Row(
              children: [
                tile(AppIcons.sparkle),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (page.tipLabel != null)
                        Text(
                          page.tipLabel!,
                          style: AppTypography.role(
                            AppTextRole.captionStrong,
                            colors.accentText,
                          ),
                        ),
                      Text(
                        page.tip!,
                        style: AppTypography.role(
                          AppTextRole.bodyStrong,
                          colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        if (page.points.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s4),
          for (final point in page.points)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  tile(point.icon),
                  const SizedBox(width: AppSpacing.s3),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.s1),
                      child: Text(
                        point.text,
                        style: AppTypography.role(
                          AppTextRole.body,
                          colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  /// The part that stays in place while the content scrolls: the step
  /// indicator, the buttons and the check box row.
  Widget _footer(BuildContext context, double pad) {
    final colors = AppColors.of(context);
    final labels = widget.labels;
    final pages = widget.pages.length;
    return Container(
      padding: EdgeInsets.fromLTRB(pad, AppSpacing.s3, pad, AppSpacing.s3),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_walkThrough) ...[
            AppStepIndicator(
              key: kIntroStepsKey,
              current: _index + 1,
              count: pages,
              text: labels.stepText(_index + 1, pages),
              semanticLabel: labels.stepLabel(_index + 1, pages),
            ),
            const SizedBox(height: AppSpacing.s2),
          ],
          Row(
            children: [
              if (_walkThrough && _index > 0) ...[
                AppButton(
                  key: kIntroPrevKey,
                  look: AppButtonLook.refined,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.outline,
                  fill: colors.clear,
                  color: colors.borderStrong,
                  label: labels.prev,
                  onPressed: () => _move(-1),
                ),
                const SizedBox(width: AppSpacing.s2),
              ],
              Expanded(
                child: AppButton(
                  key: kIntroPrimaryKey,
                  look: AppButtonLook.refined,
                  size: AppButtonSize.small,
                  autofocus: true,
                  expanded: true,
                  label: !_walkThrough
                      ? labels.gotIt
                      : _last
                      ? labels.start
                      : labels.next,
                  onPressed: _walkThrough && !_last ? () => _move(1) : _close,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s2),
          ValueListenableBuilder<bool>(
            valueListenable: widget.ticked,
            builder: (context, ticked, _) => AppCheckboxRow(
              key: kIntroNeverKey,
              label: labels.never,
              value: ticked,
              onChanged: (value) => widget.ticked.value = value,
            ),
          ),
        ],
      ),
    );
  }
}

/// «تخطٍّ»: a text button at the start of the band.
class _SkipButton extends StatefulWidget {
  const _SkipButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_SkipButton> createState() => _SkipButtonState();
}

class _SkipButtonState extends State<_SkipButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: InkResponse(
        onTap: widget.onTap,
        onFocusChange: (focused) => setState(() => _focused = focused),
        highlightShape: BoxShape.rectangle,
        borderRadius: AppRadii.mdAll,
        containedInkWell: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSizes.touchTarget,
            minHeight: AppSizes.touchTarget,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: AppRadii.mdAll,
              boxShadow: _focused ? colors.focusRing : null,
            ),
            child: Center(
              widthFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
                child: Text(
                  widget.label,
                  style: AppTypography.role(
                    AppTextRole.labelStrong,
                    colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ✕: a round button at the end of the band.
class _CloseButton extends StatefulWidget {
  const _CloseButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.colors,
  });

  final String label;
  final VoidCallback onTap;
  final AppColors colors;

  @override
  State<_CloseButton> createState() => _CloseButtonState();
}

class _CloseButtonState extends State<_CloseButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: InkResponse(
        onTap: widget.onTap,
        onFocusChange: (focused) => setState(() => _focused = focused),
        child: SizedBox.square(
          dimension: AppSizes.touchTarget,
          child: Center(
            child: Container(
              width: AppSizes.closeDisc,
              height: AppSizes.closeDisc,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: colors.border),
                boxShadow: _focused ? colors.focusRing : null,
              ),
              child: Icon(
                AppIcons.close,
                size: AppSizes.iconMd,
                color: colors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
