/// The frame's motion: worlds fade through, tabs slide a little in the
/// reading direction. Timings come from `AppMotion`; nothing moves with
/// reduced motion.
library;

import 'package:flutter/material.dart';

import '../theme/app_motion.dart';
import '../theme/app_world.dart';
import 'app_frame.dart';

/// Holds every world's pages and shows the active one. Each world keeps its
/// pages alive (its tab and scroll position) while another is on screen.
/// Switching fades the old world out, then the new one in.
class AppWorldSwitcher extends StatefulWidget {
  const AppWorldSwitcher({
    super.key,
    required this.currentIndex,
    required this.worlds,
    required this.children,
  });

  final int currentIndex;

  /// The world of each child, for its motion.
  final List<AppWorld> worlds;
  final List<Widget> children;

  @override
  State<AppWorldSwitcher> createState() => _AppWorldSwitcherState();
}

class _AppWorldSwitcherState extends State<AppWorldSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: 1,
  );
  late int _previous = widget.currentIndex;

  @override
  void didUpdateWidget(AppWorldSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex == widget.currentIndex) return;
    _previous = oldWidget.currentIndex;
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
      return;
    }
    _controller.duration = AppMotion.of(
      widget.worlds[widget.currentIndex],
    ).duration;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final t = _controller.value;
      const split = AppMotion.worldSwitchOutShare;
      final fadingOut = t < split && _previous != widget.currentIndex;
      return Stack(
        fit: StackFit.expand,
        children: [
          for (var i = 0; i < widget.children.length; i++)
            _branch(i, t, split, fadingOut),
        ],
      );
    },
  );

  Widget _branch(int index, double t, double split, bool fadingOut) {
    final active = index == widget.currentIndex;
    final leaving = fadingOut && index == _previous;
    final visible = leaving || (active && !fadingOut);
    Widget child = widget.children[index];
    if (leaving) {
      child = Opacity(
        opacity: 1 - AppMotion.worldSwitchOut.transform(t / split),
        child: child,
      );
    } else if (active && t < 1) {
      final enter = AppMotion.worldSwitchIn.transform(
        ((t - split) / (1 - split)).clamp(0, 1),
      );
      child = Opacity(
        opacity: enter,
        child: Transform.scale(
          scale:
              AppMotion.worldSwitchInScale +
              (1 - AppMotion.worldSwitchInScale) * enter,
          child: child,
        ),
      );
    }
    return Offstage(
      offstage: !visible,
      child: TickerMode(
        enabled: active,
        child: ExcludeFocus(excluding: !active, child: child),
      ),
    );
  }
}

/// A tab page of a world: the old page fades out, then the new one fades in
/// and slides [AppMotion.tabSlide] in the reading direction (reversed when
/// going back to an earlier tab). The same timeline for every world.
class AppTabPage<T> extends Page<T> {
  const AppTabPage({
    required this.world,
    required this.child,
    super.key,
    super.name,
  });

  final AppWorld world;
  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) =>
      _AppTabRoute<T>(page: this, reduced: AppMotion.reduced(context));
}

class _AppTabRoute<T> extends PageRoute<T> {
  _AppTabRoute({required AppTabPage<T> page, required this.reduced})
    : _forward = AppFrameTabMotion.forward,
      super(settings: page);

  final bool reduced;
  final bool _forward;

  Duration get _total =>
      reduced ? AppMotion.tabTotalReduced : AppMotion.tabTotal;

  /// The latest page: going to the same tab again with new extras updates it.
  AppTabPage<T> get _page => settings as AppTabPage<T>;

  @override
  Duration get transitionDuration => _total;

  @override
  Duration get reverseTransitionDuration => _total;

  @override
  bool get maintainState => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _page.child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Forward in reading order enters from the far side of the line.
    final sign = (rtl ? -1 : 1) * (_forward ? 1 : -1);
    final total = _total.inMicroseconds;
    final out =
        (reduced ? AppMotion.tabOutReduced : AppMotion.tabOut).inMicroseconds;
    final inDelay =
        (reduced ? AppMotion.tabInDelayReduced : AppMotion.tabInDelay)
            .inMicroseconds;
    final inLength =
        (reduced ? AppMotion.tabInReduced : AppMotion.tabIn).inMicroseconds;
    return AnimatedBuilder(
      animation: Listenable.merge([animation, secondaryAnimation]),
      child: child,
      builder: (context, child) {
        // The old page leaves while the new route (on top of it) enters, so
        // its exit follows the secondary animation; a route popped on its own
        // runs its own animation back from 1 to 0. Either way the elapsed
        // share of the timeline is what the new page's entrance also uses.
        final covered = secondaryAnimation.value > 0;
        final leaving = covered || animation.status == AnimationStatus.reverse;
        final elapsed =
            (covered
                ? secondaryAnimation.value
                : leaving
                ? 1 - animation.value
                : animation.value) *
            total;
        if (leaving) {
          final t = (elapsed / out).clamp(0.0, 1.0);
          final eased = reduced ? t : AppMotion.accelerate.transform(t);
          return Opacity(opacity: 1 - eased, child: child);
        }
        final t = ((elapsed - inDelay) / inLength).clamp(0.0, 1.0);
        final eased = reduced ? t : AppMotion.standard.transform(t);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset(
              reduced ? 0 : sign * AppMotion.tabSlide * (1 - eased),
              0,
            ),
            child: child,
          ),
        );
      },
    );
  }
}
