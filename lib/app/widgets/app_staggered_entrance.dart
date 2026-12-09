import 'package:flutter/widgets.dart';

import '../theme/app_motion.dart';

/// Marks a page whose cards and rows appear one after another the first time
/// the page opens in a session (app run). Put it around the page's list and
/// wrap each card or row in an [AppStaggeredEntrance].
///
/// Only the items built together in the frame the first of them appears are
/// animated; rows built later (scrolling, a filter change, a rebuild) and
/// every later opening of the page just show.
class AppEntranceScope extends StatefulWidget {
  const AppEntranceScope({
    super.key,
    required this.pageKey,
    required this.child,
  });

  /// Names the page; each page animates once per session.
  final String pageKey;
  final Widget child;

  /// Forgets which pages already opened (tests).
  @visibleForTesting
  static void resetSession() => _AppEntranceScopeState._seen.clear();

  @override
  State<AppEntranceScope> createState() => _AppEntranceScopeState();
}

class _AppEntranceScopeState extends State<AppEntranceScope> {
  static final Set<String> _seen = <String>{};

  late bool _eligible = !_seen.contains(widget.pageKey);
  bool _windowOpen = false;

  /// An item asks whether it may animate. The first ask opens a window that
  /// lasts until the end of that frame.
  bool _claim() {
    if (!_eligible) return false;
    if (!_windowOpen) {
      _windowOpen = true;
      _seen.add(widget.pageKey);
      WidgetsBinding.instance.addPostFrameCallback((_) => _eligible = false);
    }
    return true;
  }

  @override
  Widget build(BuildContext context) =>
      _EntranceClaim(claim: _claim, child: widget.child);
}

class _EntranceClaim extends InheritedWidget {
  const _EntranceClaim({required this.claim, required super.child});

  final bool Function() claim;

  @override
  bool updateShouldNotify(_EntranceClaim oldWidget) => false;
}

/// One card or row of a page's first opening: it fades in and rises
/// [AppMotion.itemRise], item [index] after min(index, 8) x 28 ms. With
/// reduced motion every item just fades together.
class AppStaggeredEntrance extends StatefulWidget {
  const AppStaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  /// The delay before item [index] starts.
  static Duration delayOf(int index) =>
      AppMotion.itemStagger *
      (index < AppMotion.itemStaggerCap ? index : AppMotion.itemStaggerCap);

  @override
  State<AppStaggeredEntrance> createState() => _AppStaggeredEntranceState();
}

class _AppStaggeredEntranceState extends State<AppStaggeredEntrance>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  late final bool _animate =
      context.getInheritedWidgetOfExactType<_EntranceClaim>()?.claim() ?? false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || !_animate) return;
    _started = true;
    final reduced = AppMotion.reduced(context);
    final delay = reduced
        ? Duration.zero
        : AppStaggeredEntrance.delayOf(widget.index);
    final fade = reduced
        ? AppMotion.itemEntranceReduced
        : AppMotion.itemEntrance;
    final total = delay + fade;
    _delayShare = delay.inMicroseconds / total.inMicroseconds;
    _reduced = reduced;
    _controller = AnimationController(vsync: this, duration: total)..forward();
  }

  double _delayShare = 0;
  bool _reduced = false;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Read once so the claim happens in the first frame the item is built.
    final controller = _controller;
    if (!_animate || controller == null) return widget.child;
    final curve = Interval(
      _delayShare,
      1,
      curve: _reduced ? Curves.linear : AppMotion.standard,
    );
    return AnimatedBuilder(
      animation: controller,
      child: widget.child,
      builder: (context, child) {
        final t = curve.transform(controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, _reduced ? 0 : AppMotion.itemRise * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}
