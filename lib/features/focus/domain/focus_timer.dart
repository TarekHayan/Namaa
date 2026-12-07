import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';

/// Lifecycle of the pure [FocusTimer] value. "Completed" is a transition into
/// the next mode's [idle] state, never a stored status (data-model.md).
enum FocusTimerStatus {
  idle('idle'),
  running('running'),
  paused('paused');

  const FocusTimerStatus(this.code);

  /// The stored code (data-model.md).
  final String code;

  static FocusTimerStatus parse(String code) => values.firstWhere(
    (status) => status.code == code,
    orElse: () => throw ArgumentError.value(code, 'code'),
  );
}

/// The outcome emitted when a running focus session reaches its planned end.
final class FocusCompletion {
  FocusCompletion({
    required this.sessionId,
    required this.durationMinutes,
    required this.taskLink,
    required this.completedAtUtc,
  }) {
    if (sessionId.trim().isEmpty ||
        durationMinutes < kFocusMinMinutes ||
        durationMinutes > kFocusMaxMinutes ||
        !completedAtUtc.isUtc) {
      throw ArgumentError('Invalid Focus completion');
    }
  }

  final String sessionId;
  final int durationMinutes;
  final FocusTaskLink? taskLink;
  final DateTime completedAtUtc;

  @override
  bool operator ==(Object other) =>
      other is FocusCompletion &&
      other.sessionId == sessionId &&
      other.durationMinutes == durationMinutes &&
      other.taskLink == taskLink &&
      other.completedAtUtc == completedAtUtc;

  @override
  int get hashCode =>
      Object.hash(sessionId, durationMinutes, taskLink, completedAtUtc);
}

/// Pure wall-clock timer value. A running timer stores its UTC planned end so
/// background sleep and time-zone changes never drift (FR-005).
final class FocusTimer {
  FocusTimer({
    required this.mode,
    required this.preset,
    required this.lengths,
    required this.status,
    required this.plannedEndUtc,
    required this.remaining,
    required this.sessionId,
    this.taskLink,
  }) {
    final presetLengths = preset.lengths;
    if (presetLengths != null && lengths != presetLengths) {
      throw ArgumentError('Lengths do not match preset ${preset.code}');
    }

    final fullLength = _fullLengthFor(mode, lengths);
    switch (status) {
      case FocusTimerStatus.running:
        final end = plannedEndUtc;
        if (end == null || !end.isUtc || remaining != null) {
          throw ArgumentError('Running timer requires UTC plannedEndUtc only');
        }
      case FocusTimerStatus.idle:
        if (plannedEndUtc != null || remaining != fullLength) {
          throw ArgumentError('Idle timer requires full mode remaining time');
        }
      case FocusTimerStatus.paused:
        final left = remaining;
        if (plannedEndUtc != null ||
            left == null ||
            left <= Duration.zero ||
            left > fullLength) {
          throw ArgumentError('Paused timer requires 0 < remaining <= length');
        }
    }

    final needsSessionId =
        mode == FocusMode.focus && status != FocusTimerStatus.idle;
    if (needsSessionId) {
      if (sessionId == null || sessionId!.trim().isEmpty) {
        throw ArgumentError('Running or paused focus requires a sessionId');
      }
    } else if (sessionId != null) {
      throw ArgumentError('Only a running or paused focus has a sessionId');
    }
  }

  /// Default idle 25/5 focus timer with no linked task.
  factory FocusTimer.initial() {
    final lengths = FocusPreset.defaultPreset.lengths!;
    return FocusTimer(
      mode: FocusMode.focus,
      preset: FocusPreset.defaultPreset,
      lengths: lengths,
      status: FocusTimerStatus.idle,
      plannedEndUtc: null,
      remaining: _fullLengthFor(FocusMode.focus, lengths),
      sessionId: null,
    );
  }

  final FocusMode mode;
  final FocusPreset preset;
  final FocusLengths lengths;
  final FocusTimerStatus status;
  final DateTime? plannedEndUtc;
  final Duration? remaining;
  final String? sessionId;
  final FocusTaskLink? taskLink;

  static Duration _fullLengthFor(FocusMode mode, FocusLengths lengths) =>
      Duration(minutes: lengths.minutesFor(mode));

  static FocusLengths _lengthsWithModeMinutes(
    FocusLengths lengths,
    FocusMode mode,
    int minutes,
  ) => switch (mode) {
    FocusMode.focus => FocusLengths(
      focusMinutes: minutes,
      shortBreakMinutes: lengths.shortBreakMinutes,
      longBreakMinutes: lengths.longBreakMinutes,
    ),
    FocusMode.shortBreak => FocusLengths(
      focusMinutes: lengths.focusMinutes,
      shortBreakMinutes: minutes,
      longBreakMinutes: lengths.longBreakMinutes,
    ),
    FocusMode.longBreak => FocusLengths(
      focusMinutes: lengths.focusMinutes,
      shortBreakMinutes: lengths.shortBreakMinutes,
      longBreakMinutes: minutes,
    ),
  };

  static void _validateNudgeDelta(int delta) {
    if (delta != 1 && delta != -1) {
      throw ArgumentError.value(delta, 'delta', 'Nudge delta must be +1 or -1');
    }
  }

  Duration get _fullLength => _fullLengthFor(mode, lengths);

  /// Remaining time at [now], floored at zero. A backward manual clock jump
  /// can yield a running remainder longer than the configured mode length.
  Duration remainingAt(DateTime now) {
    if (status != FocusTimerStatus.running) return remaining!;
    final left = plannedEndUtc!.difference(now.toUtc());
    return left.isNegative ? Duration.zero : left;
  }

  /// Elapsed fraction in `[0.0, 1.0]` at [now].
  double progressAt(DateTime now) {
    final totalUs = _fullLength.inMicroseconds;
    final elapsedUs = totalUs - remainingAt(now).inMicroseconds;
    return (elapsedUs / totalUs).clamp(0.0, 1.0);
  }

  /// Whether a running timer has reached or passed its planned end at [now].
  bool isDue(DateTime now) =>
      status == FocusTimerStatus.running &&
      !now.toUtc().isBefore(plannedEndUtc!);

  /// Starts an idle timer from [now]. A focus run requires [sessionId]; break
  /// runs always keep `sessionId == null`.
  FocusTimer start(DateTime now, [String? sessionId]) {
    if (status != FocusTimerStatus.idle) return this;
    final runSessionId = mode == FocusMode.focus ? sessionId : null;
    if (mode == FocusMode.focus &&
        (runSessionId == null || runSessionId.trim().isEmpty)) {
      throw ArgumentError.value(
        sessionId,
        'sessionId',
        'Focus start requires a non-blank sessionId',
      );
    }
    return FocusTimer(
      mode: mode,
      preset: preset,
      lengths: lengths,
      status: FocusTimerStatus.running,
      plannedEndUtc: now.toUtc().add(remaining!),
      remaining: null,
      sessionId: runSessionId,
      taskLink: taskLink,
    );
  }

  /// Pauses a running timer at [now], keeping whole milliseconds so the value
  /// matches its device-stored copy. When less than 1 ms remains, the end wins
  /// and the same running value is returned so it can complete.
  FocusTimer pause(DateTime now) {
    if (status != FocusTimerStatus.running) return this;
    final leftMs = plannedEndUtc!.difference(now.toUtc()).inMilliseconds;
    if (leftMs <= 0) return this;
    final fullLengthMs = _fullLength.inMilliseconds;
    final remainingMs = leftMs > fullLengthMs ? fullLengthMs : leftMs;
    return FocusTimer(
      mode: mode,
      preset: preset,
      lengths: lengths,
      status: FocusTimerStatus.paused,
      plannedEndUtc: null,
      remaining: Duration(milliseconds: remainingMs),
      sessionId: sessionId,
      taskLink: taskLink,
    );
  }

  /// Resumes a paused timer from [now].
  FocusTimer resume(DateTime now) {
    if (status != FocusTimerStatus.paused) return this;
    return FocusTimer(
      mode: mode,
      preset: preset,
      lengths: lengths,
      status: FocusTimerStatus.running,
      plannedEndUtc: now.toUtc().add(remaining!),
      remaining: null,
      sessionId: sessionId,
      taskLink: taskLink,
    );
  }

  /// Completes a due running timer at [plannedEnd]. Focus moves to short break
  /// idle with a [FocusCompletion]; a break moves to focus idle with `null`.
  (FocusTimer, FocusCompletion?) completeAt(DateTime plannedEnd) {
    if (!isDue(plannedEnd)) return (this, null);
    final completedAt = plannedEndUtc!;
    final completion = mode == FocusMode.focus
        ? FocusCompletion(
            sessionId: sessionId!,
            durationMinutes: lengths.focusMinutes,
            taskLink: taskLink,
            completedAtUtc: completedAt,
          )
        : null;
    final nextMode = mode == FocusMode.focus
        ? FocusMode.shortBreak
        : FocusMode.focus;
    final next = FocusTimer(
      mode: nextMode,
      preset: preset,
      lengths: lengths,
      status: FocusTimerStatus.idle,
      plannedEndUtc: null,
      remaining: _fullLengthFor(nextMode, lengths),
      sessionId: null,
      taskLink: taskLink,
    );
    return (next, completion);
  }

  /// Switches to [mode] at its full length in [FocusTimerStatus.idle],
  /// dropping any active session ID while keeping preset, lengths and task
  /// link. Returns `this` when already idle in [mode].
  FocusTimer selectMode(FocusMode mode) {
    if (this.mode == mode && status == FocusTimerStatus.idle) return this;
    return FocusTimer(
      mode: mode,
      preset: preset,
      lengths: lengths,
      status: FocusTimerStatus.idle,
      plannedEndUtc: null,
      remaining: _fullLengthFor(mode, lengths),
      sessionId: null,
      taskLink: taskLink,
    );
  }

  /// Applies a built-in [preset] (`p25_5` or `p50_10`) and stops to idle at
  /// the full length of the current mode, dropping any session ID while keeping
  /// the task link. Throws [ArgumentError] for [FocusPreset.custom].
  FocusTimer selectPreset(FocusPreset preset) {
    final presetLengths = preset.lengths;
    if (presetLengths == null) {
      throw ArgumentError.value(
        preset,
        'preset',
        'Custom preset has no fixed lengths',
      );
    }
    if (this.preset == preset && status == FocusTimerStatus.idle) return this;
    return FocusTimer(
      mode: mode,
      preset: preset,
      lengths: presetLengths,
      status: FocusTimerStatus.idle,
      plannedEndUtc: null,
      remaining: _fullLengthFor(mode, presetLengths),
      sessionId: null,
      taskLink: taskLink,
    );
  }

  /// Applies user-chosen [lengths] as [FocusPreset.custom] and stops to idle at
  /// the full length of the current mode, dropping any session ID while keeping
  /// the task link. Returns `this` when already idle with the same custom
  /// lengths.
  FocusTimer setCustomLengths(FocusLengths lengths) {
    if (preset == FocusPreset.custom &&
        status == FocusTimerStatus.idle &&
        this.lengths == lengths) {
      return this;
    }
    return FocusTimer(
      mode: mode,
      preset: FocusPreset.custom,
      lengths: lengths,
      status: FocusTimerStatus.idle,
      plannedEndUtc: null,
      remaining: _fullLengthFor(mode, lengths),
      sessionId: null,
      taskLink: taskLink,
    );
  }

  /// Stops the timer to [FocusTimerStatus.idle] at the full length of the
  /// current mode and drops any session ID. Returns `this` when already idle.
  FocusTimer reset() {
    if (status == FocusTimerStatus.idle) return this;
    return FocusTimer(
      mode: mode,
      preset: preset,
      lengths: lengths,
      status: FocusTimerStatus.idle,
      plannedEndUtc: null,
      remaining: _fullLength,
      sessionId: null,
      taskLink: taskLink,
    );
  }

  /// Stops the timer and advances to the next mode idle (`focus` ->
  /// `shortBreak`; either break -> `focus`), dropping any session ID while
  /// keeping preset, lengths and task link.
  FocusTimer skip() {
    final nextMode = mode == FocusMode.focus
        ? FocusMode.shortBreak
        : FocusMode.focus;
    return FocusTimer(
      mode: nextMode,
      preset: preset,
      lengths: lengths,
      status: FocusTimerStatus.idle,
      plannedEndUtc: null,
      remaining: _fullLengthFor(nextMode, lengths),
      sessionId: null,
      taskLink: taskLink,
    );
  }

  /// Whether nudging by [delta] (`+1` or `-1` minute) at [now] keeps both the
  /// mode length and the remaining time within `1..180` minutes (D4).
  bool canNudge(int delta, DateTime now) {
    _validateNudgeDelta(delta);
    if (isDue(now)) return false;
    final nextMinutes = lengths.minutesFor(mode) + delta;
    if (nextMinutes < kFocusMinMinutes || nextMinutes > kFocusMaxMinutes) {
      return false;
    }
    final currentRemaining = status == FocusTimerStatus.running
        ? plannedEndUtc!.difference(now.toUtc())
        : remaining!;
    final nextRemaining = currentRemaining + Duration(minutes: delta);
    if (delta == 1) {
      return nextRemaining <= const Duration(minutes: kFocusMaxMinutes);
    }
    return nextRemaining >= const Duration(minutes: kFocusMinMinutes);
  }

  /// Nudges the current mode length and remaining time together by [delta]
  /// (`+1` or `-1` minute) at [now] and switches the preset to `custom`, or
  /// returns `null` when disallowed (D4).
  FocusTimer? nudge(int delta, DateTime now) {
    if (!canNudge(delta, now)) return null;
    final nextMinutes = lengths.minutesFor(mode) + delta;
    final nextLengths = _lengthsWithModeMinutes(lengths, mode, nextMinutes);
    final shift = Duration(minutes: delta);
    return FocusTimer(
      mode: mode,
      preset: FocusPreset.custom,
      lengths: nextLengths,
      status: status,
      plannedEndUtc: status == FocusTimerStatus.running
          ? plannedEndUtc!.add(shift)
          : null,
      remaining: status == FocusTimerStatus.running ? null : remaining! + shift,
      sessionId: sessionId,
      taskLink: taskLink,
    );
  }

  /// Replaces [taskLink] with [link] (or clears it when `null`) without
  /// changing status, mode, lengths, preset, remaining, planned end, or
  /// session ID. Returns `this` when [link] equals [taskLink].
  FocusTimer linkTask(FocusTaskLink? link) {
    if (link == taskLink) return this;
    return FocusTimer(
      mode: mode,
      preset: preset,
      lengths: lengths,
      status: status,
      plannedEndUtc: plannedEndUtc,
      remaining: remaining,
      sessionId: sessionId,
      taskLink: link,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FocusTimer &&
      other.mode == mode &&
      other.preset == preset &&
      other.lengths == lengths &&
      other.status == status &&
      other.plannedEndUtc == plannedEndUtc &&
      other.remaining == remaining &&
      other.sessionId == sessionId &&
      other.taskLink == taskLink;

  @override
  int get hashCode => Object.hash(
    mode,
    preset,
    lengths,
    status,
    plannedEndUtc,
    remaining,
    sessionId,
    taskLink,
  );
}
