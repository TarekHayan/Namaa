import 'dart:async';

import 'package:flutter/material.dart';

/// Pure formatting helpers for countdown durations shared across widgets and
/// accessibility announcements.
abstract final class AppCountdownFormat {
  /// Whole seconds to display, rounded up so `0.001s` displays `00:01` and
  /// `24:59.001` displays `25:00`, never negative.
  static int displaySeconds(Duration remaining) {
    if (remaining <= Duration.zero) return 0;
    return (remaining.inMicroseconds + Duration.microsecondsPerSecond - 1) ~/
        Duration.microsecondsPerSecond;
  }

  /// Formats [remaining] as `mm:ss` below 60 minutes and `h:mm:ss` from 60
  /// minutes, always using Latin digits `0-9`.
  static String format(Duration remaining) {
    final total = displaySeconds(remaining);
    final hours = total ~/ 3600;
    final minutes = (total % 3600) ~/ 60;
    final seconds = total % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
  }

  /// Whole minutes remaining matching the rounded-up display seconds (`0` when
  /// 59 display seconds or less remain; `1` at `59.5s` since `01:00` shows).
  static int spokenMinutes(Duration remaining) =>
      displaySeconds(remaining) ~/ 60;
}

/// Signature of builders receiving the current countdown [remaining] duration.
typedef AppCountdownWidgetBuilder =
    Widget Function(BuildContext context, Duration remaining);

/// Ticks once per second at exact display-second boundaries while running,
/// mounted, and enabled by [TickerMode], or builds once for a still duration.
class AppCountdownBuilder extends StatefulWidget {
  /// Counts down toward [endsAtUtc] using [nowUtc].
  const AppCountdownBuilder.running({
    super.key,
    required DateTime endsAtUtc,
    required DateTime Function() nowUtc,
    required this.builder,
  }) : _endsAtUtc = endsAtUtc,
       _nowUtc = nowUtc,
       _remaining = null;

  /// Builds once for a fixed [remaining] duration without scheduling timers.
  const AppCountdownBuilder.still({
    super.key,
    required Duration remaining,
    required this.builder,
  }) : _remaining = remaining,
       _endsAtUtc = null,
       _nowUtc = null;

  final DateTime? _endsAtUtc;
  final DateTime Function()? _nowUtc;
  final Duration? _remaining;
  final AppCountdownWidgetBuilder builder;

  bool get _isRunning => _endsAtUtc != null;

  @override
  State<AppCountdownBuilder> createState() => _AppCountdownBuilderState();
}

class _AppCountdownBuilderState extends State<AppCountdownBuilder> {
  Timer? _timer;
  bool _tickerEnabled = true;
  Duration _remaining = Duration.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  @override
  void didUpdateWidget(covariant AppCountdownBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }

  Duration _readRemaining() {
    if (widget._isRunning) {
      final now = widget._nowUtc!().toUtc();
      final diff = widget._endsAtUtc!.toUtc().difference(now);
      return diff.isNegative ? Duration.zero : diff;
    }
    final fixed = widget._remaining!;
    return fixed.isNegative ? Duration.zero : fixed;
  }

  void _sync() {
    _cancelTimer();
    if (!mounted) return;
    _remaining = _readRemaining();
    if (widget._isRunning && _tickerEnabled && _remaining > Duration.zero) {
      _scheduleNextTick(_remaining);
    }
  }

  void _scheduleNextTick(Duration remaining) {
    final seconds = AppCountdownFormat.displaySeconds(remaining);
    if (seconds <= 0) return;
    final nextBoundary = Duration(seconds: seconds - 1);
    final delay = remaining - nextBoundary;
    _timer = Timer(
      delay < const Duration(microseconds: 1)
          ? const Duration(milliseconds: 1)
          : delay,
      _onTick,
    );
  }

  void _onTick() {
    _timer = null;
    if (!mounted || !_tickerEnabled || !widget._isRunning) return;
    setState(_sync);
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _remaining);
}

/// Shared countdown text displaying `mm:ss` or `h:mm:ss` in tabular Latin
/// digits (`TextDirection.ltr`) on a single line.
///
/// The visible digits are excluded from semantics. A single non-live semantic
/// node exposes [semanticsLabel].
class AppCountdownText extends StatelessWidget {
  /// Counts down toward [endsAtUtc] using [nowUtc].
  const AppCountdownText.running({
    super.key,
    required DateTime endsAtUtc,
    required DateTime Function() nowUtc,
    required this.style,
    required this.semanticsLabel,
  }) : _endsAtUtc = endsAtUtc,
       _nowUtc = nowUtc,
       _remaining = null;

  /// Displays a fixed paused duration [remaining] without ticking.
  const AppCountdownText.still({
    super.key,
    required Duration remaining,
    required this.style,
    required this.semanticsLabel,
  }) : _remaining = remaining,
       _endsAtUtc = null,
       _nowUtc = null;

  final DateTime? _endsAtUtc;
  final DateTime Function()? _nowUtc;
  final Duration? _remaining;
  final TextStyle style;
  final String Function(int wholeMinutes) semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final existingFeatures = style.fontFeatures;
    final effectiveStyle = style.copyWith(
      fontFeatures: existingFeatures == null
          ? const [FontFeature.tabularFigures()]
          : [const FontFeature.tabularFigures(), ...existingFeatures],
    );

    Widget buildChild(BuildContext _, Duration remaining) {
      final label = semanticsLabel(AppCountdownFormat.spokenMinutes(remaining));
      return Semantics(
        container: true,
        label: label,
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                AppCountdownFormat.format(remaining),
                maxLines: 1,
                softWrap: false,
                style: effectiveStyle,
              ),
            ),
          ),
        ),
      );
    }

    if (_endsAtUtc != null) {
      return AppCountdownBuilder.running(
        endsAtUtc: _endsAtUtc,
        nowUtc: _nowUtc!,
        builder: buildChild,
      );
    }
    return AppCountdownBuilder.still(
      remaining: _remaining!,
      builder: buildChild,
    );
  }
}
