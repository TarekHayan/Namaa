import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

/// A committed completion together with the persisted next device timer.
final class FocusCompletionResult {
  const FocusCompletionResult({required this.outcome, required this.nextTimer});

  final FocusCompletionOutcome outcome;

  /// The timer state that the commit persisted (short break, idle).
  final FocusTimer nextTimer;
}

/// Records one due focus run at its own planned end instant and advances the
/// device timer to a short break, idle.
final class CompleteFocusSession {
  CompleteFocusSession({
    required FocusClockPort clock,
    required FocusIdentityPort identity,
    required FocusCompletionCommitPort commit,
    required FocusTasksPort tasks,
  }) : _clock = clock,
       _identity = identity,
       _commit = commit,
       _tasks = tasks;

  final FocusClockPort _clock;
  final FocusIdentityPort _identity;
  final FocusCompletionCommitPort _commit;
  final FocusTasksPort _tasks;

  /// Completes [timer] for [owner] if [owner] is still current and [timer] is
  /// a due focus run at `clock.nowUtc()`. Returns `null` when nothing is due.
  Future<AppResult<FocusCompletionOutcome?>> execute({
    required String owner,
    required FocusTimer timer,
    required bool Function(String owner) isCurrentOwner,
  }) async {
    final result = await complete(
      owner: owner,
      timer: timer,
      isCurrentOwner: isCurrentOwner,
    );
    if (result.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    return AppResult.success(result.valueOrNull?.outcome);
  }

  /// Like [execute], but also returns the persisted next timer.
  Future<AppResult<FocusCompletionResult?>> complete({
    required String owner,
    required FocusTimer timer,
    required bool Function(String owner) isCurrentOwner,
  }) async {
    final now = _clock.nowUtc();
    if (owner.trim().isEmpty || !isCurrentOwner(owner)) {
      return AppResult.failure(
        AppFailure.blocking(
          category: AppFailureCategory.authorization,
          messageKey: 'focus.complete.stale_owner',
          occurredAt: now,
        ),
      );
    }

    if (timer.mode != FocusMode.focus) {
      return const AppResult.success(null);
    }

    final (nextTimer, completion) = timer.completeAt(now);
    if (completion == null) {
      return const AppResult.success(null);
    }

    final taskLink = completion.taskLink;
    String? resolvedTitle = taskLink?.titleSnapshot;
    if (taskLink != null) {
      try {
        final taskResult = await _tasks.readTask(owner, taskLink.taskId);
        final freshTask = taskResult.valueOrNull;
        if (freshTask != null) {
          resolvedTitle = FocusTaskLink.snapshot(
            taskId: taskLink.taskId,
            title: freshTask.title,
          ).titleSnapshot;
        }
      } catch (_) {
        // A Tasks read never blocks or fails session recording (FR-014).
      }
      if (!isCurrentOwner(owner)) {
        return AppResult.failure(
          AppFailure.blocking(
            category: AppFailureCategory.authorization,
            messageKey: 'focus.complete.stale_owner',
            occurredAt: _clock.nowUtc(),
          ),
        );
      }
    }

    final completedAt = completion.completedAtUtc;
    final session = FocusSession(
      accountId: owner,
      sessionId: completion.sessionId,
      durationMinutes: completion.durationMinutes,
      taskId: taskLink?.taskId,
      taskTitle: resolvedTitle,
      completedAtUtc: completedAt,
      localDate: _clock.localDateAt(completedAt),
      localOffsetMinutes: _clock.localOffsetMinutesAt(completedAt),
    );

    final committed = await _commit.commit(
      FocusCompletionRequest(
        session: session,
        operationId: _identity.newOperationId(),
        nextTimer: FocusTimerSnapshot(owner: owner, timer: nextTimer),
      ),
    );
    if (committed.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final outcome = committed.valueOrNull;
    if (outcome == null) return const AppResult.success(null);
    return AppResult.success(
      FocusCompletionResult(outcome: outcome, nextTimer: nextTimer),
    );
  }
}
