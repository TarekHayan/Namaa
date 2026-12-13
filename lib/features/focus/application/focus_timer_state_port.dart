import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

/// A device-stored timer value scoped to the [owner] that started or owns it.
final class FocusTimerSnapshot {
  FocusTimerSnapshot({required this.owner, required this.timer}) {
    if (owner.trim().isEmpty) {
      throw ArgumentError.value(owner, 'owner', 'must not be blank');
    }
  }

  final String owner;
  final FocusTimer timer;

  @override
  bool operator ==(Object other) =>
      other is FocusTimerSnapshot &&
      other.owner == owner &&
      other.timer == timer;

  @override
  int get hashCode => Object.hash(owner, timer);
}

/// Device-only persistence for the running timer and Focus device choices
/// (contracts/focus-application.md, data-model.md). Never synced.
abstract interface class FocusTimerStatePort {
  /// Returns `null` when absent, empty, or invalid; a failed read is a failure.
  Future<AppResult<FocusTimerSnapshot?>> read();

  Future<AppResult<void>> save(FocusTimerSnapshot snapshot);

  Future<AppResult<void>> clear();

  Future<bool> readChimeMuted();

  Future<void> saveChimeMuted(bool muted);

  Future<bool> readFloatingTimer();

  Future<void> saveFloatingTimer(bool enabled);

  Future<bool> readNotificationsAsked();

  Future<void> markNotificationsAsked();
}
