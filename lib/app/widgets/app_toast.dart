import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import '../theme/app_world.dart';

/// A short toast: a pill in the main text color on the page background color,
/// shown above the bottom edge. A plain confirmation lasts about two seconds;
/// with an action (an undo) the caller passes how long it stays.
///
/// Capture the toast with [AppToast.of] before an `await`, then call [show]
/// after it, so no `BuildContext` is used across the gap. The caller passes
/// the translated message and action label.
final class AppToast {
  const AppToast._(this._messenger, this._colors, this._windowWidth);

  /// How long a toast without an action stays.
  static const Duration plainDuration = Duration(seconds: 2);

  /// Reads the nearest `ScaffoldMessenger` and the active tokens now.
  factory AppToast.of(BuildContext context) => AppToast._(
    ScaffoldMessenger.maybeOf(context),
    AppColors.of(context),
    MediaQuery.sizeOf(context).width,
  );

  final ScaffoldMessengerState? _messenger;
  final AppColors _colors;
  final double _windowWidth;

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
    // The pill sits on the inverse of the page, so its action takes the
    // accent text of the opposite brightness.
    final actionColor = AppWorldPalettes.of(
      colors.world,
      colors.brightness == Brightness.dark ? Brightness.light : Brightness.dark,
    ).text;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          key: key,
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          // A fixed width keeps the transparent snack bar from covering, and
          // swallowing taps on, whatever sits beside the toast.
          width: math.min(_windowWidth - AppSpacing.s5 * 2, maxWidth),
          padding: const EdgeInsets.only(bottom: AppSpacing.s3),
          duration: duration,
          content: Center(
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
      );
  }

  /// The widest a toast grows on a large window.
  static const double maxWidth = 480;
}
