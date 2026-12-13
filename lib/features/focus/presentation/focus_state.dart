import 'package:flutter/foundation.dart';

import '../application/focus_session_repository.dart';
import '../application/focus_tasks_port.dart';
import '../domain/focus_lengths.dart';
import '../domain/focus_mode.dart';
import '../domain/focus_task_schedule.dart';
import '../domain/focus_task_sessions.dart';
import '../domain/focus_timer.dart';

/// UI load readiness for the Focus timer card and history/totals section.
enum FocusLoadStatus { loading, ready, failed }

/// Screen state projected from the active owner's [FocusTimerView], open tasks,
/// completed session history, and Focus totals.
@immutable
final class FocusState {
  const FocusState({
    required this.loadStatus,
    required this.timer,
    required this.chimeMuted,
    this.floatingTimer = false,
    this.saveFailed = false,
    this.openTasks = const [],
    this.taskSessionCounts = const {},
    this.taskFocusedMinutes = const {},
    this.totals = FocusTotals.zero,
    this.history = const [],
    this.historyStatus = FocusLoadStatus.loading,
    this.hasMoreHistory = false,
    this.loadingMoreHistory = false,
  });

  final FocusLoadStatus loadStatus;
  final FocusTimer timer;
  final bool chimeMuted;
  final bool floatingTimer;
  final bool saveFailed;
  final List<FocusTaskOption> openTasks;

  /// Completed focus sessions linked to each task, by task ID.
  final Map<String, int> taskSessionCounts;

  /// Minutes focused on each task (its completed sessions), by task ID.
  final Map<String, int> taskFocusedMinutes;
  final FocusTotals totals;
  final List<FocusHistoryEntry> history;
  final FocusLoadStatus historyStatus;
  final bool hasMoreHistory;
  final bool loadingMoreHistory;

  /// «جلسة X من N» for the open task [taskId]: its estimate split by the
  /// current focus length. Null when the task is not open or has no estimate.
  FocusTaskProgress? progressFor(String taskId) {
    for (final task in openTasks) {
      if (task.id != taskId) continue;
      if (task.focusPlan != null) {
        // A planned task counts by its schedule: the last session is only
        // the remainder, so whole sessions of the plan's length are not it.
        final schedule = scheduleFor(taskId);
        if (schedule == null) return null;
        return FocusTaskProgress(
          total: schedule.totalSessions,
          completed: schedule.completedSessions,
        );
      }
      return FocusTaskProgress.of(
        estimatedMinutes: task.estimatedMinutes,
        // The task's own focus length wins over the timer's (2026-12-13).
        focusMinutes:
            task.focusPlan?.focusMinutes ?? timer.lengths.focusMinutes,
        completedSessions: taskSessionCounts[taskId] ?? 0,
      );
    }
    return null;
  }

  /// How the open task [taskId] is spent in focus sessions, from its own plan
  /// (the timer's focus length and the default long-break rhythm when it has
  /// none) and the minutes already focused on it. Null when it is not open or
  /// has no estimate.
  FocusTaskSchedule? scheduleFor(String taskId) {
    for (final task in openTasks) {
      if (task.id != taskId) continue;
      final plan = task.focusPlan;
      return FocusTaskSchedule.of(
        durationMinutes: task.estimatedMinutes,
        focusMinutes: plan?.focusMinutes ?? timer.lengths.focusMinutes,
        longBreakEvery: plan?.longBreakEvery ?? 4,
        focusedMinutes: taskFocusedMinutes[taskId] ?? 0,
      );
    }
    return null;
  }

  /// The open task [taskId], or null when it is not open.
  FocusTaskOption? taskFor(String taskId) {
    for (final task in openTasks) {
      if (task.id == taskId) return task;
    }
    return null;
  }

  /// The estimate of the linked open task, in minutes: no focus length set
  /// for a linked task may pass it. Null with no link or no estimate.
  int? get linkedDurationMinutes {
    final link = timer.taskLink;
    if (link == null) return null;
    final minutes = taskFor(link.taskId)?.estimatedMinutes;
    return minutes == null || minutes < 1 ? null : minutes;
  }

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
  /// Every preset, including `custom` (which opens the lengths sheet), is
  /// enabled whenever preset selection is enabled.
  bool canChoosePreset(FocusPreset preset, DateTime now) =>
      canSelectPreset(now);

  /// Whether opening the task picker / linking a task is enabled at [now].
  bool canLinkTask(DateTime now) => _controlsEnabled(now);

  FocusState copyWith({
    FocusLoadStatus? loadStatus,
    FocusTimer? timer,
    bool? chimeMuted,
    bool? floatingTimer,
    bool? saveFailed,
    List<FocusTaskOption>? openTasks,
    Map<String, int>? taskSessionCounts,
    Map<String, int>? taskFocusedMinutes,
    FocusTotals? totals,
    List<FocusHistoryEntry>? history,
    FocusLoadStatus? historyStatus,
    bool? hasMoreHistory,
    bool? loadingMoreHistory,
  }) => FocusState(
    loadStatus: loadStatus ?? this.loadStatus,
    timer: timer ?? this.timer,
    chimeMuted: chimeMuted ?? this.chimeMuted,
    floatingTimer: floatingTimer ?? this.floatingTimer,
    saveFailed: saveFailed ?? this.saveFailed,
    openTasks: openTasks ?? this.openTasks,
    taskSessionCounts: taskSessionCounts ?? this.taskSessionCounts,
    taskFocusedMinutes: taskFocusedMinutes ?? this.taskFocusedMinutes,
    totals: totals ?? this.totals,
    history: history ?? this.history,
    historyStatus: historyStatus ?? this.historyStatus,
    hasMoreHistory: hasMoreHistory ?? this.hasMoreHistory,
    loadingMoreHistory: loadingMoreHistory ?? this.loadingMoreHistory,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusState &&
          other.loadStatus == loadStatus &&
          other.timer == timer &&
          other.chimeMuted == chimeMuted &&
          other.floatingTimer == floatingTimer &&
          other.saveFailed == saveFailed &&
          listEquals(other.openTasks, openTasks) &&
          mapEquals(other.taskSessionCounts, taskSessionCounts) &&
          mapEquals(other.taskFocusedMinutes, taskFocusedMinutes) &&
          other.totals == totals &&
          listEquals(other.history, history) &&
          other.historyStatus == historyStatus &&
          other.hasMoreHistory == hasMoreHistory &&
          other.loadingMoreHistory == loadingMoreHistory;

  @override
  int get hashCode => Object.hash(
    loadStatus,
    timer,
    chimeMuted,
    floatingTimer,
    saveFailed,
    Object.hashAll(openTasks),
    Object.hashAll(taskSessionCounts.entries.map((e) => (e.key, e.value))),
    Object.hashAll(taskFocusedMinutes.entries.map((e) => (e.key, e.value))),
    totals,
    Object.hashAll(history),
    historyStatus,
    hasMoreHistory,
    loadingMoreHistory,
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
  const factory FocusNotice.planSaveFailed() = FocusPlanSaveFailedNotice;
  const factory FocusNotice.taskFinished({
    required String taskId,
    required String title,
  }) = FocusTaskFinishedNotice;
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

final class FocusPlanSaveFailedNotice extends FocusNotice {
  const FocusPlanSaveFailedNotice();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is FocusPlanSaveFailedNotice;

  @override
  int get hashCode => (FocusPlanSaveFailedNotice).hashCode;
}

/// The last focus session of a planned task ended: the page asks whether the
/// task is done.
final class FocusTaskFinishedNotice extends FocusNotice {
  const FocusTaskFinishedNotice({required this.taskId, required this.title});
  final String taskId;
  final String title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusTaskFinishedNotice &&
          other.taskId == taskId &&
          other.title == title;

  @override
  int get hashCode => Object.hash(FocusTaskFinishedNotice, taskId, title);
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
