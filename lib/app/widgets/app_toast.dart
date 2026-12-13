import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';

/// A short toast: a pill in the main text color on the page background color,
/// shown above the bottom edge. A plain confirmation lasts about two seconds;
/// with an action (an undo) the caller passes how long it stays.
///
/// Capture the toast with [AppToast.of] before an `await`, then call [show]
/// after it, so no `BuildContext` is used across the gap. The caller passes
/// the translated message and action label.
final class AppToast {
  const AppToast._(
    this._messenger,
    this._colors,
    this._windowWidth,
    this._reduced,
    this._lift,
  );

  /// How long a toast without an action stays.
  static const Duration plainDuration = Duration(seconds: 2);

  /// Reads the nearest `ScaffoldMessenger` and the active tokens now.
  factory AppToast.of(BuildContext context) => AppToast._(
    ScaffoldMessenger.maybeOf(context),
    AppColors.of(context),
    MediaQuery.sizeOf(context).width,
    AppMotion.reduced(context),
    AppToastLift.maybeOf(context)?.value ?? 0,
  );

  final ScaffoldMessengerState? _messenger;
  final AppColors _colors;
  final double _windowWidth;
  final bool _reduced;

  /// How far the toast rises above the bottom edge to clear whatever the
  /// frame keeps there (the floating Focus timer).
  final double _lift;

  /// Replaces any toast on screen with one showing [message]. [key] goes on
  /// the snack bar so tests can find it. [icon] replaces the check mark.
  /// [actionLabel] and [onAction] add a button (an undo) at the end of the
  /// pill; the toast then stays for [duration]. [actionKey] goes on the button.
  void show(
    String message, {
    Key? key,
    IconData icon = AppIcons.check,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = plainDuration,
    Key? actionKey,
  }) {
    final messenger = _messenger;
    if (messenger == null) return;
    final colors = _colors;
    final hasAction = actionLabel != null && onAction != null;
    // The pill is light on the dark page, so its action takes a deep shade of
    // the world.
    final actionColor = colors.surfaceTertiary;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        // The snack bar itself appears at once; the pill inside it does the
        // timed entrance (a delay, then rising and fading in).
        snackBarAnimationStyle: AnimationStyle(duration: Duration.zero),
        SnackBar(
          key: key,
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          // A fixed width keeps the transparent snack bar from covering, and
          // swallowing taps on, whatever sits beside the toast.
          width: math.min(_windowWidth - AppSpacing.s5 * 2, maxWidth),
          padding: EdgeInsets.only(bottom: AppSpacing.s3 + _lift),
          duration: duration,
          content: _ToastEntrance(
            reduced: _reduced,
            child: Center(
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.touchTarget,
                  maxWidth: AppToast.maxWidth,
                ),
                padding: EdgeInsetsDirectional.only(
                  start: AppSpacing.s5,
                  end: hasAction ? AppSpacing.s1 : AppSpacing.s5,
                  top: AppSpacing.s2,
                  bottom: AppSpacing.s2,
                ),
                decoration: BoxDecoration(
                  color: colors.textPrimary,
                  borderRadius: AppRadii.fullAll,
                  boxShadow: colors.raisedShadow,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: AppSizes.iconMd, color: colors.background),
                    const SizedBox(width: AppSpacing.s3),
                    Flexible(
                      child: Text(
                        message,
                        style: AppTypography.role(
                          AppTextRole.bodyStrong,
                          colors.background,
                        ),
                      ),
                    ),
                    if (hasAction) ...[
                      const SizedBox(width: AppSpacing.s2),
                      TextButton(
                        key: actionKey,
                        onPressed: () {
                          messenger.hideCurrentSnackBar();
                          onAction();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: actionColor,
                          minimumSize: const Size(
                            AppSizes.touchTarget,
                            AppSizes.touchTarget,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s4,
                          ),
                          shape: const StadiumBorder(),
                          textStyle: AppTypography.role(
                            AppTextRole.bodyStrong,
                            actionColor,
                          ),
                        ),
                        child: Text(actionLabel),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
  }

  /// The widest a toast grows on a large window.
  static const double maxWidth = 480;
}

/// How much room the frame keeps at the bottom of the page for a floating
/// control (the Focus timer): [AppToast] rises by it so the two never overlap.
/// The frame provides it; without one a toast does not lift.
class AppToastLift extends InheritedWidget {
  const AppToastLift({super.key, required this.lift, required super.child});

  final ValueNotifier<double> lift;

  static ValueNotifier<double>? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppToastLift>()?.lift;

  @override
  bool updateShouldNotify(AppToastLift oldWidget) => lift != oldWidget.lift;
}

/// The toast's entrance: after [AppMotion.toastDelay] it rises
/// [AppMotion.toastRise] px and fades in over [AppMotion.toastEnter]; with
/// reduced motion it only fades over [AppMotion.toastEnterReduced].
class _ToastEntrance extends StatefulWidget {
  const _ToastEntrance({required this.reduced, required this.child});

  final bool reduced;
  final Widget child;

  @override
  State<_ToastEntrance> createState() => _ToastEntranceState();
}

class _ToastEntranceState extends State<_ToastEntrance>
    with SingleTickerProviderStateMixin {
  late final Duration _delay = widget.reduced
      ? Duration.zero
      : AppMotion.toastDelay;
  late final Duration _enter = widget.reduced
      ? AppMotion.toastEnterReduced
      : AppMotion.toastEnter;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _delay + _enter,
    animationBehavior: AnimationBehavior.preserve,
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = Interval(
      _delay.inMicroseconds / (_delay + _enter).inMicroseconds,
      1,
      curve: widget.reduced ? Curves.linear : AppMotion.standard,
    );
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = curve.transform(_controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(
              0,
              widget.reduced ? 0 : AppMotion.toastRise * (1 - t),
            ),
            child: child,
          ),
        );
      },
    );
  }
}
