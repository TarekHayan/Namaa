import 'dart:ui' show SemanticsHitTestBehavior;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_motion.dart';

/// The route behind [showAppBottomSheet]. It is Flutter's modal bottom sheet
/// with the app's own timing, because the framework's route ignores the
/// curves of a sheet animation style: the panel rises on the standard curve
/// and falls on the accelerate curve, the scrim fades on its own, shorter
/// timeline, and with reduced motion the panel and scrim only fade.
class AppBottomSheetRoute<T> extends PopupRoute<T> {
  AppBottomSheetRoute({
    required this.builder,
    required this.capturedThemes,
    required this.scrimColor,
    required this.reducedMotion,
    required this.barrierLabel,
    this.barrierOnTapHint,
    this.useSafeArea = false,
    this.enableDrag = true,
    super.settings,
  });

  final WidgetBuilder builder;
  final CapturedThemes capturedThemes;
  final Color scrimColor;
  final bool reducedMotion;
  final bool useSafeArea;
  final bool enableDrag;
  final String? barrierOnTapHint;

  @override
  final String? barrierLabel;

  @override
  Duration get transitionDuration =>
      reducedMotion ? AppMotion.sheetFadeReduced : AppMotion.sheetOpen;

  @override
  Duration get reverseTransitionDuration =>
      reducedMotion ? AppMotion.sheetFadeReduced : AppMotion.sheetClose;

  /// The same controller as the framework's, except that it keeps its
  /// durations when the platform asks to reduce motion: the fade of reduced
  /// motion is timed here, not shortened by the framework.
  @override
  AnimationController createAnimationController() => AnimationController(
    duration: transitionDuration,
    reverseDuration: reverseTransitionDuration,
    debugLabel: debugLabel,
    vsync: navigator!,
    animationBehavior: AnimationBehavior.preserve,
  );

  @override
  bool get barrierDismissible => true;

  @override
  Color get barrierColor => scrimColor;

  @override
  Widget buildModalBarrier() => AnimatedModalBarrier(
    color: _ScrimAnimation(animation!, scrimColor, reducedMotion),
    dismissible: barrierDismissible,
    semanticsLabel: barrierLabel,
    barrierSemanticsDismissible: semanticsDismissible,
    semanticsOnTapHint: barrierOnTapHint,
  );

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final localizations = MaterialLocalizations.of(context);
    final sheet = BottomSheet(
      animationController: controller,
      onClosing: () {
        if (isCurrent) Navigator.pop(context);
      },
      builder: builder,
      backgroundColor: Colors.transparent,
      enableDrag: enableDrag,
      showDragHandle: false,
    );
    Widget content = AnimatedBuilder(
      animation: animation,
      child: SizedBox(width: double.infinity, child: sheet),
      builder: (context, child) {
        if (reducedMotion) {
          return Align(
            alignment: Alignment.bottomCenter,
            child: FadeTransition(opacity: animation, child: child),
          );
        }
        return Align(
          alignment: Alignment.bottomCenter,
          child: FractionalTranslation(
            translation: Offset(0, 1 - _position(animation)),
            child: child,
          ),
        );
      },
    );
    content = Semantics(
      scopesRoute: true,
      namesRoute: true,
      label: _routeLabel(localizations),
      explicitChildNodes: true,
      child: content,
    );
    content = useSafeArea
        ? SafeArea(bottom: false, child: content)
        : MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: content,
          );
    // A click inside the sheet must not reach the barrier.
    content = Semantics(
      hitTestBehavior: SemanticsHitTestBehavior.opaque,
      child: content,
    );
    return capturedThemes.wrap(content);
  }

  /// How far the panel is up, 0 to 1. While a finger drags it the position
  /// follows the controller directly.
  double _position(Animation<double> animation) {
    final value = animation.value;
    if (controller?.isAnimating != true) return value;
    return animation.status == AnimationStatus.reverse
        ? AppMotion.accelerate.flipped.transform(value)
        : AppMotion.standard.transform(value);
  }

  String _routeLabel(MaterialLocalizations localizations) =>
      switch (defaultTargetPlatform) {
        TargetPlatform.iOS || TargetPlatform.macOS => '',
        _ => localizations.dialogLabel,
      };
}

/// The scrim's colour over the route's own animation: it fades in over
/// [AppMotion.scrimOpen] and out over [AppMotion.scrimClose], whatever the
/// panel's own durations are. With reduced motion it follows the route.
final class _ScrimAnimation extends Animation<Color?>
    with AnimationWithParentMixin<double> {
  _ScrimAnimation(this.parent, this.color, this.reduced);

  @override
  final Animation<double> parent;
  final Color color;
  final bool reduced;

  @override
  Color? get value =>
      Color.lerp(color.withValues(alpha: 0), color, _level(parent.value));

  double _level(double value) {
    if (reduced) return value;
    if (parent.status == AnimationStatus.reverse) {
      final elapsed = (1 - value) * AppMotion.sheetClose.inMicroseconds;
      return 1 -
          AppMotion.accelerate.transform(
            (elapsed / AppMotion.scrimClose.inMicroseconds).clamp(0.0, 1.0),
          );
    }
    final elapsed = value * AppMotion.sheetOpen.inMicroseconds;
    return AppMotion.standard.transform(
      (elapsed / AppMotion.scrimOpen.inMicroseconds).clamp(0.0, 1.0),
    );
  }
}
