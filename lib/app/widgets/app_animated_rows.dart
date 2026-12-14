import 'package:flutter/widgets.dart';

import '../theme/app_motion.dart';

/// One row handed to [AppAnimatedRows]: a stable [id], the row's widget and
/// an optional [group] the builder can use (the group of a list, for
/// instance).
@immutable
final class AppRowItem {
  const AppRowItem({required this.id, required this.child, this.group});

  final Object id;
  final Widget child;
  final Object? group;
}

/// A row as the builder of [AppAnimatedRows] sees it: a live row or one that
/// is leaving. Call [build] to get its widget for the layout.
final class AppRowEntry {
  const AppRowEntry._(this._slot, this._onGone, this._closeDuration);

  final _Slot _slot;
  final void Function(Object id) _onGone;
  final Duration? _closeDuration;

  Object get id => _slot.id;
  Object? get group => _slot.group;

  /// The row is on its way out: its fade and collapse are playing.
  bool get leaving => _slot.phase == _Phase.leaving;

  /// The row's widget. [leading] (a divider, say) belongs to the row: it
  /// opens and closes with it, and so does the [gap] of space under it (the
  /// row's margin).
  Widget build({Widget? leading, double gap = 0}) => _AnimatedRow(
    key: ValueKey<Object>(_slot.id),
    phase: _slot.phase,
    closeDuration: _closeDuration,
    leading: leading,
    gap: gap,
    onEntered: () {
      if (_slot.phase == _Phase.entering) _slot.phase = _Phase.present;
    },
    onGone: () => _onGone(_slot.id),
    child: _slot.child,
  );
}

/// Lays out rows that animate when the user adds or deletes one (Claude
/// Design, Achieve motion): a new row opens its gap, pushing the rows below
/// smoothly, and then fades in; a deleted row fades, and then its gap
/// closes. The rows' widgets are the caller's; [builder] places them (in a
/// column with dividers, in a grid) from the entries, which include the rows
/// that are leaving.
///
/// Nothing animates when the list first appears, and nothing animates when
/// [scope] changes (a filter, a category, a view): the rows just change. Give
/// each item a unique [AppRowItem.id] that stays the same for the same row.
class AppAnimatedRows extends StatefulWidget {
  const AppAnimatedRows({
    super.key,
    required this.items,
    required this.builder,
    this.scope,
    this.closeDuration,
  });

  final List<AppRowItem> items;
  final Widget Function(BuildContext context, List<AppRowEntry> entries)
  builder;

  /// What the list shows; a change of scope applies the new rows silently.
  final Object? scope;

  /// How long a row that leaves takes to fade and close its gap; null keeps
  /// [AppMotion.rowRemoveTotal]. Read when a row starts to leave, so the
  /// caller can pass a shorter time for the rows of a branch that folds.
  final Duration? closeDuration;

  @override
  State<AppAnimatedRows> createState() => _AppAnimatedRowsState();
}

enum _Phase { present, entering, leaving }

final class _Slot {
  _Slot(this.id, this.child, this.group, this.phase);

  final Object id;
  Widget child;
  Object? group;
  _Phase phase;
}

class _AppAnimatedRowsState extends State<AppAnimatedRows> {
  late List<_Slot> _slots = _quiet();

  List<_Slot> _quiet() => [
    for (final item in widget.items)
      _Slot(item.id, item.child, item.group, _Phase.present),
  ];

  @override
  void didUpdateWidget(covariant AppAnimatedRows oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.scope != oldWidget.scope) {
      _slots = _quiet();
      return;
    }
    final before = {for (final slot in _slots) slot.id: slot};
    final next = <_Slot>[];
    final live = <Object>{};
    for (final item in widget.items) {
      live.add(item.id);
      final slot = before[item.id];
      if (slot == null) {
        next.add(_Slot(item.id, item.child, item.group, _Phase.entering));
      } else {
        slot
          ..child = item.child
          ..group = item.group
          ..phase = slot.phase == _Phase.leaving ? _Phase.present : slot.phase;
        next.add(slot);
      }
    }
    // A removed row stays where it was, after the row that was before it.
    Object? anchor;
    for (final slot in _slots) {
      if (live.contains(slot.id)) {
        anchor = slot.id;
        continue;
      }
      slot.phase = _Phase.leaving;
      final at = anchor == null
          ? 0
          : next.indexWhere((other) => other.id == anchor) + 1;
      next.insert(at, slot);
      anchor = slot.id;
    }
    _slots = next;
  }

  void _gone(Object id) {
    if (!mounted) return;
    setState(() {
      _slots.removeWhere(
        (slot) => slot.id == id && slot.phase == _Phase.leaving,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, [
    for (final slot in _slots) AppRowEntry._(slot, _gone, widget.closeDuration),
  ]);
}

/// One row: plain while it is there, animated while it comes or goes.
class _AnimatedRow extends StatefulWidget {
  const _AnimatedRow({
    super.key,
    required this.phase,
    required this.child,
    required this.onEntered,
    required this.onGone,
    this.closeDuration,
    this.leading,
    this.gap = 0,
  });

  final _Phase phase;
  final Duration? closeDuration;
  final Widget child;
  final Widget? leading;
  final double gap;

  /// The entrance has finished: the row is just there.
  final VoidCallback onEntered;
  final VoidCallback onGone;

  @override
  State<_AnimatedRow> createState() => _AnimatedRowState();
}

class _AnimatedRowState extends State<_AnimatedRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// The phase being played; null once an entrance has finished.
  _Phase? _playing;

  /// The close time of the leave being played, fixed when it started.
  Duration _closeTotal = AppMotion.rowRemoveTotal;
  bool _reduced = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // Reduced motion times its own fades; the framework must not shorten them.
    _controller = AnimationController(
      vsync: this,
      animationBehavior: AnimationBehavior.preserve,
    )..addStatusListener(_onStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = AppMotion.reduced(context);
    if (!_started) {
      _started = true;
      _play(widget.phase);
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.phase != oldWidget.phase) _play(widget.phase);
  }

  Duration get _total {
    final playing = _playing;
    if (playing == _Phase.leaving) {
      return _reduced ? AppMotion.rowFadeOutReduced : _closeTotal;
    }
    return _reduced ? AppMotion.rowEnterReduced : AppMotion.rowAddTotal;
  }

  /// Starts [phase] at once, whatever was playing.
  void _play(_Phase phase) {
    _controller.stop();
    if (phase == _Phase.present) {
      _playing = null;
      return;
    }
    _playing = phase;
    _closeTotal = widget.closeDuration ?? AppMotion.rowRemoveTotal;
    _controller
      ..duration = _total
      ..forward(from: 0);
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (_playing == _Phase.leaving) {
      widget.onGone();
    } else if (_playing == _Phase.entering) {
      widget.onEntered();
      setState(() => _playing = null);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Keeps the row's own state when the wrappers around it change.
  final GlobalKey _childKey = GlobalKey();

  Widget get _content => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ?widget.leading,
      KeyedSubtree(key: _childKey, child: widget.child),
      if (widget.gap > 0) SizedBox(height: widget.gap),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final playing = _playing;
    if (playing == null) return _content;
    final leaving = playing == _Phase.leaving;
    return IgnorePointer(
      ignoring: leaving,
      child: AnimatedBuilder(
        animation: _controller,
        child: SizedBox(width: double.infinity, child: _content),
        builder: (context, child) {
          final elapsed = _controller.value * _total.inMicroseconds;
          final (opacity, openness, rise) = leaving
              ? _leave(elapsed)
              : _enter(elapsed);
          final row = Opacity(
            opacity: opacity,
            child: Transform.translate(offset: Offset(0, -rise), child: child),
          );
          return ClipRect(
            clipBehavior: openness < 1 ? Clip.hardEdge : Clip.none,
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: openness,
              child: row,
            ),
          );
        },
      ),
    );
  }

  /// A share of a step that runs for [length] from [delay], on [curve].
  double _step(double elapsed, Duration delay, Duration length, Curve curve) =>
      curve.transform(
        ((elapsed - delay.inMicroseconds) / length.inMicroseconds).clamp(
          0.0,
          1.0,
        ),
      );

  /// Opacity, how open the gap is and how far above its place the row is.
  (double, double, double) _enter(double elapsed) {
    if (_reduced) {
      return (
        _step(elapsed, Duration.zero, AppMotion.rowEnterReduced, Curves.linear),
        1,
        0,
      );
    }
    final fade = _step(
      elapsed,
      AppMotion.rowEnterDelay,
      AppMotion.rowEnter,
      AppMotion.standard,
    );
    final gap = _step(
      elapsed,
      Duration.zero,
      AppMotion.rowGapOpen,
      AppMotion.standard,
    );
    return (fade, gap, AppMotion.rowEnterRise * (1 - fade));
  }

  (double, double, double) _leave(double elapsed) {
    if (_reduced) {
      return (
        1 -
            _step(
              elapsed,
              Duration.zero,
              AppMotion.rowFadeOutReduced,
              Curves.linear,
            ),
        1,
        0,
      );
    }
    // A shorter close time shrinks every step by the same share.
    final share =
        _closeTotal.inMicroseconds / AppMotion.rowRemoveTotal.inMicroseconds;
    Duration scaled(Duration d) =>
        Duration(microseconds: (d.inMicroseconds * share).round());
    final fade = _step(
      elapsed,
      Duration.zero,
      scaled(AppMotion.rowFadeOut),
      AppMotion.accelerate,
    );
    final collapse = _step(
      elapsed,
      scaled(AppMotion.rowCollapseDelay),
      scaled(AppMotion.rowCollapse),
      AppMotion.standard,
    );
    return (1 - fade, 1 - collapse, 0);
  }
}
