import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/app/widgets/app_world_atmosphere.dart';

import '../../domain/focus_mode.dart';
import '../../domain/focus_timer.dart';
import '../focus_cubit.dart';
import '../focus_state.dart';
import '../focus_strings.dart';
import 'focus_countdown_text.dart';
import 'focus_timer_card.dart' show focusUsesFullWidthPrimary;

const Key kFocusFullscreenPageKey = Key('focus_fullscreen_page');
const Key kFocusFullscreenCountdownKey = Key('focus_fullscreen_countdown');
const Key kFocusFullscreenTaskKey = Key('focus_fullscreen_task');
const Key kFocusFullscreenControlsKey = Key('focus_fullscreen_controls');
const Key kFocusFullscreenPrimaryKey = Key('focus_fullscreen_primary');
const Key kFocusFullscreenExitKey = Key('focus_fullscreen_exit');
const Key kFocusFullscreenEscHintKey = Key('focus_fullscreen_esc_hint');

/// How long the controls stay after the last pointer move, tap or key.
const Duration kFocusFullscreenControlsIdle = Duration(seconds: 5);

/// How long the «اضغط Esc للخروج» hint stays after entering, before it fades.
const Duration kFocusFullscreenHintHold = Duration(seconds: 4);

/// The fade of the controls and of the hint.
const Duration kFocusFullscreenFade = Duration(milliseconds: 250);

/// The full-screen timer (FR-025): the Focus ring and countdown scaled to fill
/// the window, the mode and the linked task, and two controls that fade after
/// five idle seconds. It reads and drives the same [FocusCubit] as the page, so
/// the timer, its completion and its feedback are the page's own.
class FocusFullscreenPage extends StatefulWidget {
  const FocusFullscreenPage({
    super.key,
    required this.cubit,
    required this.stringsResolver,
    required this.onExit,
  });

  final FocusCubit cubit;
  final FocusStringsResolver stringsResolver;

  /// Closes the full-screen timer (the exit button, Esc, device back).
  final VoidCallback onExit;

  @override
  State<FocusFullscreenPage> createState() => _FocusFullscreenPageState();
}

class _FocusFullscreenPageState extends State<FocusFullscreenPage> {
  Timer? _idleTimer;
  Timer? _hintTimer;
  bool _controlsVisible = true;
  bool _hintVisible = true;

  static bool get _desktop => switch (defaultTargetPlatform) {
    TargetPlatform.windows ||
    TargetPlatform.macOS ||
    TargetPlatform.linux => true,
    _ => false,
  };

  @override
  void initState() {
    super.initState();
    _restartIdle();
    _hintVisible = _desktop;
    if (_hintVisible) {
      _hintTimer = Timer(kFocusFullscreenHintHold, () {
        if (mounted) setState(() => _hintVisible = false);
      });
    }
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _hintTimer?.cancel();
    super.dispose();
  }

  void _restartIdle() {
    _idleTimer?.cancel();
    _idleTimer = Timer(kFocusFullscreenControlsIdle, () {
      if (mounted) setState(() => _controlsVisible = false);
    });
  }

  /// Any pointer move, tap or key brings the controls back and restarts the
  /// five seconds.
  void _reveal() {
    if (!_controlsVisible) setState(() => _controlsVisible = true);
    _restartIdle();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    _reveal();
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onExit();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = widget.stringsResolver(context);
    final fade = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : kFocusFullscreenFade;
    return FocusScope(
      autofocus: true,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: MouseRegion(
          onHover: (_) => _reveal(),
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _reveal(),
            onPointerMove: (_) => _reveal(),
            // A Scaffold, so the completion toast (a snack bar on the
            // nearest messenger) shows here as it does on the page.
            child: Scaffold(
              key: kFocusFullscreenPageKey,
              backgroundColor: colors.background,
              body: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: AppWorldAtmosphere(
                      world: AppWorld.achieve,
                      fade: MediaQuery.sizeOf(context).height * 0.45,
                    ),
                  ),
                  SafeArea(
                    child: BlocBuilder<FocusCubit, FocusState>(
                      bloc: widget.cubit,
                      builder: (context, state) =>
                          _body(context, state, strings, fade),
                    ),
                  ),
                  if (_desktop)
                    SafeArea(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.s6),
                          child: _EscHint(
                            label: strings.fullscreenEscHint,
                            visible: _hintVisible,
                            duration: fade,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    FocusState state,
    FocusStrings strings,
    Duration fade,
  ) {
    final timer = state.timer;
    final showTask =
        timer.taskLink != null &&
        timer.mode == FocusMode.focus &&
        (timer.status == FocusTimerStatus.running ||
            timer.status == FocusTimerStatus.paused);
    final windowWidth = MediaQuery.sizeOf(context).width;

    Widget buildFor(BuildContext context, Duration remaining) {
      final nowUtc = widget.cubit.nowUtc;
      final effectiveNow = timer.status == FocusTimerStatus.running
          ? timer.plannedEndUtc!.subtract(remaining)
          : nowUtc();
      final dueZero =
          timer.status == FocusTimerStatus.running &&
          remaining <= Duration.zero;
      final ring = _Ring(
        timer: timer,
        remaining: remaining,
        progress: timer.progressAt(effectiveNow),
        strings: strings,
      );
      final task = showTask
          ? _TaskLine(title: timer.taskLink!.titleSnapshot)
          : null;
      final controls = _Controls(
        state: state,
        dueZero: dueZero,
        visible: _controlsVisible,
        duration: fade,
        narrow: focusUsesFullWidthPrimary(context, windowWidth),
        strings: strings,
        onStart: () => unawaited(widget.cubit.start()),
        onPause: () => unawaited(widget.cubit.pause()),
        onResume: () => unawaited(widget.cubit.resume()),
        onRetry: () => unawaited(widget.cubit.retry()),
        onExit: widget.onExit,
      );
      return LayoutBuilder(
        builder: (context, box) {
          final short = box.maxHeight < _kShortHeight;
          if (short) {
            // A phone on its side: the ring at the start, the rest beside it.
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.s4),
              child: Row(
                children: [
                  Expanded(
                    child: Center(child: _FilledRing(child: ring)),
                  ),
                  const SizedBox(width: AppSpacing.s6),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ?task,
                            if (task != null)
                              const SizedBox(height: AppSpacing.s4),
                            controls,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.s6),
            child: Column(
              children: [
                Expanded(
                  child: Center(child: _FilledRing(child: ring)),
                ),
                if (task != null) ...[
                  const SizedBox(height: AppSpacing.s4),
                  task,
                ],
                const SizedBox(height: AppSpacing.s6),
                controls,
              ],
            ),
          );
        },
      );
    }

    if (timer.status == FocusTimerStatus.running) {
      return AppCountdownBuilder.running(
        endsAtUtc: timer.plannedEndUtc!,
        nowUtc: widget.cubit.nowUtc,
        builder: buildFor,
      );
    }
    return AppCountdownBuilder.still(
      remaining: timer.remaining!,
      builder: buildFor,
    );
  }
}

/// Below this height the page lays the ring and the controls side by side.
const double _kShortHeight = 480;

/// The largest the ring grows on a very large window.
const double _kRingMax = 720;

/// Gives [child] the largest square the space allows.
class _FilledRing extends StatelessWidget {
  const _FilledRing({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = math.min(math.min(box.maxWidth, box.maxHeight), _kRingMax);
      return SizedBox.square(dimension: math.max(0, side), child: child);
    },
  );
}

/// The Focus ring with the countdown and the mode name inside it, drawn to
/// fill the square it is given.
class _Ring extends StatelessWidget {
  const _Ring({
    required this.timer,
    required this.remaining,
    required this.progress,
    required this.strings,
  });

  final FocusTimer timer;
  final Duration remaining;
  final double progress;
  final FocusStrings strings;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final paused = timer.status == FocusTimerStatus.paused;
    final modeIcon = timer.mode == FocusMode.focus
        ? AppIcons.focusTimer
        : AppIcons.breakTimer;
    return LayoutBuilder(
      builder: (context, box) {
        final diameter = math.min(box.maxWidth, box.maxHeight);
        final stroke = (diameter * AppSizes.focusRingStroke / 220).clamp(
          AppSizes.focusRingStrokeCompact,
          32.0,
        );
        final isLong = AppCountdownFormat.format(remaining).length > 5;
        final digitSize =
            diameter *
            AppSizes.focusTimeFontScale *
            (isLong ? AppSizes.focusTimeLongScale : 1);
        final digitColor = paused ? colors.textSecondary : colors.textPrimary;
        final spoken = AppCountdownFormat.spokenMinutes(remaining);
        final inner = math.max(0.0, diameter - 2 * stroke) * 0.8;
        return Stack(
          alignment: Alignment.center,
          children: [
            ExcludeSemantics(
              child: AppProgressRing(
                size: diameter,
                progress: progress,
                strokeWidth: stroke,
                strokeCap: StrokeCap.round,
                fill: paused ? colors.textSecondary : null,
              ),
            ),
            SizedBox.square(
              dimension: inner,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MediaQuery.withNoTextScaling(
                        child: Semantics(
                          key: kFocusFullscreenCountdownKey,
                          container: true,
                          role: SemanticsRole.status,
                          label: strings.fullscreenSemantics(
                            timer.mode,
                            spoken,
                          ),
                          child: ExcludeSemantics(
                            child: RepaintBoundary(
                              child: FocusCountdownText(
                                remaining: remaining,
                                semanticsLabel: (_) => '',
                                style: TextStyle(
                                  fontFamily: kProjectFontFamily,
                                  fontSize: digitSize,
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                  color: digitColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s1),
                      ExcludeSemantics(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              modeIcon,
                              size: AppSizes.iconMd,
                              color: colors.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.s1),
                            Text(
                              strings.modeName(timer.mode),
                              maxLines: 1,
                              softWrap: false,
                              style: AppTypography.role(
                                AppTextRole.labelStrong,
                                colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The linked task's title on one line, ellipsized.
class _TaskLine extends StatelessWidget {
  const _TaskLine({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      key: kFocusFullscreenTaskKey,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s1),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            AppIcons.tasks,
            size: AppSizes.iconSm,
            color: colors.textSecondary,
          ),
          const SizedBox(width: AppSizes.focusTaskLineGap),
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: AppTypography.directionFor(
                title,
                Directionality.of(context),
              ),
              style: AppTypography.role(
                AppTextRole.label,
                colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pause or resume (start after the timer ended) and exit. They fade out when
/// [visible] is false; the ring and the countdown never do. A hidden control
/// ignores pointers, so the first tap only brings the controls back.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.state,
    required this.dueZero,
    required this.visible,
    required this.duration,
    required this.narrow,
    required this.strings,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onRetry,
    required this.onExit,
  });

  final FocusState state;
  final bool dueZero;
  final bool visible;
  final Duration duration;
  final bool narrow;
  final FocusStrings strings;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onRetry;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (String label, IconData icon, VoidCallback? action) = state.saveFailed
        ? (strings.retry, AppIcons.sync, onRetry)
        : dueZero
        ? (strings.pause, AppIcons.pause, null)
        : switch (state.timer.status) {
            FocusTimerStatus.idle => (strings.start, AppIcons.play, onStart),
            FocusTimerStatus.running => (
              strings.pause,
              AppIcons.pause,
              onPause,
            ),
            FocusTimerStatus.paused => (
              strings.resume,
              AppIcons.play,
              onResume,
            ),
          };
    return AnimatedOpacity(
      key: kFocusFullscreenControlsKey,
      opacity: visible ? 1 : 0,
      duration: duration,
      child: IgnorePointer(
        ignoring: !visible,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AppSizes.focusPrimaryButtonMinWidth,
                  ),
                  child: AppButton(
                    key: kFocusFullscreenPrimaryKey,
                    label: label,
                    semanticLabel: label,
                    icon: icon,
                    onPressed: action,
                    expanded: narrow,
                    autofocus: true,
                    look: AppButtonLook.refined,
                    tuning: const AppButtonTuning(
                      minHeight: AppSizes.focusPrimaryButtonHeight,
                      radius: AppRadii.lg,
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.s6,
                        vertical: AppSpacing.s1,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s3),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AppSizes.touchTarget,
                  ),
                  child: AppButton(
                    key: kFocusFullscreenExitKey,
                    label: strings.fullscreenExit,
                    semanticLabel: strings.fullscreenExit,
                    variant: AppButtonVariant.text,
                    size: AppButtonSize.small,
                    look: AppButtonLook.refined,
                    icon: AppIcons.exitFullscreen,
                    color: colors.textPrimary,
                    iconColor: colors.textPrimary,
                    tuning: AppButtonTuning(
                      minHeight: AppSizes.touchTarget,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.focusSecondaryButtonPaddingH,
                      ),
                      fontSize: AppTypography.fontSizeOf(AppTextRole.label),
                      fontWeight: FontWeight.w600,
                    ),
                    onPressed: onExit,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EscHint extends StatelessWidget {
  const _EscHint({
    required this.label,
    required this.visible,
    required this.duration,
  });

  final String label;
  final bool visible;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return IgnorePointer(
      child: AnimatedOpacity(
        key: kFocusFullscreenEscHintKey,
        opacity: visible ? 1 : 0,
        duration: duration,
        child: ExcludeSemantics(
          excluding: !visible,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadii.fullAll,
              border: Border.all(color: colors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s4,
                vertical: AppSpacing.s2,
              ),
              child: Text(
                label,
                style: AppTypography.role(
                  AppTextRole.label,
                  colors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
