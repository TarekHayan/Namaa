import 'package:flutter/foundation.dart';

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
  });

  final FocusLoadStatus loadStatus;
  final FocusTimer timer;
  final bool chimeMuted;
  final bool saveFailed;

  FocusState copyWith({
    FocusLoadStatus? loadStatus,
    FocusTimer? timer,
    bool? chimeMuted,
    bool? saveFailed,
  }) => FocusState(
    loadStatus: loadStatus ?? this.loadStatus,
    timer: timer ?? this.timer,
    chimeMuted: chimeMuted ?? this.chimeMuted,
    saveFailed: saveFailed ?? this.saveFailed,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusState &&
          other.loadStatus == loadStatus &&
          other.timer == timer &&
          other.chimeMuted == chimeMuted &&
          other.saveFailed == saveFailed;

  @override
  int get hashCode => Object.hash(loadStatus, timer, chimeMuted, saveFailed);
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
