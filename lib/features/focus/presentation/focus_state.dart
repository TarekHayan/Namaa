import 'package:flutter/foundation.dart';

import '../application/focus_tasks_port.dart';
import '../domain/focus_lengths.dart';
import '../domain/focus_mode.dart';
import '../domain/focus_timer.dart';

/// UI load readiness for the Focus timer card.
enum FocusLoadStatus { loading, ready, failed }

/// Screen state projected from the active owner's [FocusTimerView].
@immutable
final class FocusState {
  const FocusState({
    required this.loadStatus,
    required this.timer,
    required this.chimeMuted,
    this.saveFailed = false,
    this.openTasks = const [],
  });

  final FocusLoadStatus loadStatus;
  final FocusTimer timer;
  final bool chimeMuted;
  final bool saveFailed;
  final List<FocusTaskOption> openTasks;

  bool _controlsEnabled(DateTime now) =>
      loadStatus == FocusLoadStatus.ready && !saveFailed && !timer.isDue(now);

  /// Whether `+1` minute is allowed at [now].
  bool canNudgeUp(DateTime now) =>
      _controlsEnabled(now) && timer.canNudge(1, now);

  /// Whether `-1` minute is allowed at [now].
  bool canNudgeDown(DateTime now) =>
      _controlsEnabled(now) && timer.canNudge(-1, now);

  /// Whether reset is allowed at [now].
  bool canReset(DateTime now) =>
      _controlsEnabled(now) && timer.status != FocusTimerStatus.idle;

  /// Whether skip is allowed at [now].
  bool canSkip(DateTime now) => _controlsEnabled(now);

  /// Whether mode choices are enabled at [now].
  bool canSelectMode(DateTime now) => _controlsEnabled(now);

  /// Whether preset choices are enabled at [now].
  bool canSelectPreset(DateTime now) => _controlsEnabled(now);

  /// Whether [preset] chip is enabled at [now].
  ///
  /// Built-in presets are enabled whenever preset selection is enabled;
  /// `custom` cannot be chosen directly and is only enabled while active.
  bool canChoosePreset(FocusPreset preset, DateTime now) =>
      canSelectPreset(now) &&
      (preset.lengths != null || timer.preset == preset);

  /// Whether opening the task picker / linking a task is enabled at [now].
  bool canLinkTask(DateTime now) => _controlsEnabled(now);

  FocusState copyWith({
    FocusLoadStatus? loadStatus,
    FocusTimer? timer,
    bool? chimeMuted,
    bool? saveFailed,
    List<FocusTaskOption>? openTasks,
  }) => FocusState(
    loadStatus: loadStatus ?? this.loadStatus,
    timer: timer ?? this.timer,
    chimeMuted: chimeMuted ?? this.chimeMuted,
    saveFailed: saveFailed ?? this.saveFailed,
    openTasks: openTasks ?? this.openTasks,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusState &&
          other.loadStatus == loadStatus &&
          other.timer == timer &&
          other.chimeMuted == chimeMuted &&
          other.saveFailed == saveFailed &&
          listEquals(other.openTasks, openTasks);

  @override
  int get hashCode => Object.hash(
    loadStatus,
    timer,
    chimeMuted,
    saveFailed,
    Object.hashAll(openTasks),
  );
}

/// One-shot UI feedback and accessibility announcements emitted by [FocusCubit].
@immutable
sealed class FocusNotice {
  const FocusNotice();

  const factory FocusNotice.completed(int xp) = FocusCompletedNotice;
  const factory FocusNotice.completedCapped() = FocusCompletedCappedNotice;
  const factory FocusNotice.breakFinished() = FocusBreakFinishedNotice;
  const factory FocusNotice.saveFailed() = FocusSaveFailedNotice;
  const factory FocusNotice.started({
    required FocusMode mode,
    required int minutes,
  }) = FocusStartedNotice;
  const factory FocusNotice.paused(int minutes) = FocusPausedNotice;
  const factory FocusNotice.resumed(int minutes) = FocusResumedNotice;
  const factory FocusNotice.modeChanged(FocusMode mode, int minutes) =
      FocusModeChangedNotice;
}

final class FocusCompletedNotice extends FocusNotice {
  const FocusCompletedNotice(this.xp);
  final int xp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is FocusCompletedNotice && other.xp == xp;

  @override
  int get hashCode => Object.hash(FocusCompletedNotice, xp);
}

final class FocusCompletedCappedNotice extends FocusNotice {
  const FocusCompletedCappedNotice();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is FocusCompletedCappedNotice;

  @override
  int get hashCode => (FocusCompletedCappedNotice).hashCode;
}

final class FocusBreakFinishedNotice extends FocusNotice {
  const FocusBreakFinishedNotice();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is FocusBreakFinishedNotice;

  @override
  int get hashCode => (FocusBreakFinishedNotice).hashCode;
}

final class FocusSaveFailedNotice extends FocusNotice {
  const FocusSaveFailedNotice();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is FocusSaveFailedNotice;

  @override
  int get hashCode => (FocusSaveFailedNotice).hashCode;
}

final class FocusStartedNotice extends FocusNotice {
  const FocusStartedNotice({required this.mode, required this.minutes});
  final FocusMode mode;
  final int minutes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusStartedNotice &&
          other.mode == mode &&
          other.minutes == minutes;

  @override
  int get hashCode => Object.hash(FocusStartedNotice, mode, minutes);
}

final class FocusPausedNotice extends FocusNotice {
  const FocusPausedNotice(this.minutes);
  final int minutes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusPausedNotice && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(FocusPausedNotice, minutes);
}

final class FocusResumedNotice extends FocusNotice {
  const FocusResumedNotice(this.minutes);
  final int minutes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusResumedNotice && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(FocusResumedNotice, minutes);
}

final class FocusModeChangedNotice extends FocusNotice {
  const FocusModeChangedNotice(this.mode, this.minutes);
  final FocusMode mode;
  final int minutes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusModeChangedNotice &&
          other.mode == mode &&
          other.minutes == minutes;

  @override
  int get hashCode => Object.hash(FocusModeChangedNotice, mode, minutes);
}
