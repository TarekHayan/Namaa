import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

/// Records one due focus run at its own planned end instant and advances the
/// device timer to a short break, idle.
final class CompleteFocusSession {
  CompleteFocusSession({
    required FocusClockPort clock,
    required FocusIdentityPort identity,
    required FocusCompletionCommitPort commit,
  }) : _clock = clock,
       _identity = identity,
       _commit = commit;

  final FocusClockPort _clock;
  final FocusIdentityPort _identity;
  final FocusCompletionCommitPort _commit;

  /// Completes [timer] for [owner] if [owner] is still current and [timer] is
  /// a due focus run at `clock.nowUtc()`. Returns `null` when nothing is due.
  Future<AppResult<FocusCompletionOutcome?>> execute({
    required String owner,
    required FocusTimer timer,
    required bool Function(String owner) isCurrentOwner,
  }) {
    final now = _clock.nowUtc();
    if (owner.trim().isEmpty || !isCurrentOwner(owner)) {
      return Future<AppResult<FocusCompletionOutcome?>>.value(
        AppResult.failure(
          AppFailure.blocking(
            category: AppFailureCategory.authorization,
            messageKey: 'focus.complete.stale_owner',
            occurredAt: now,
          ),
        ),
      );
    }

    if (timer.mode != FocusMode.focus) {
      return Future<AppResult<FocusCompletionOutcome?>>.value(
        const AppResult.success(null),
      );
    }

    final (nextTimer, completion) = timer.completeAt(now);
    if (completion == null) {
      return Future<AppResult<FocusCompletionOutcome?>>.value(
        const AppResult.success(null),
      );
    }

    final completedAt = completion.completedAtUtc;
    final session = FocusSession(
      accountId: owner,
      sessionId: completion.sessionId,
      durationMinutes: completion.durationMinutes,
      taskId: completion.taskLink?.taskId,
      taskTitle: completion.taskLink?.titleSnapshot,
      completedAtUtc: completedAt,
      localDate: _clock.localDateAt(completedAt),
      localOffsetMinutes: _clock.localOffsetMinutesAt(completedAt),
    );

    return _commit.commit(
      FocusCompletionRequest(
        session: session,
        operationId: _identity.newOperationId(),
        nextTimer: FocusTimerSnapshot(owner: owner, timer: nextTimer),
      ),
    );
  }
}
