import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';

/// Input to the one-transaction local Focus completion commit.
final class FocusCompletionRequest {
  FocusCompletionRequest({
    required this.session,
    required this.operationId,
    required this.nextTimer,
  }) {
    if (operationId.trim().isEmpty) {
      throw ArgumentError.value(
        operationId,
        'operationId',
        'must not be blank',
      );
    }
  }

  final FocusSession session;
  final String operationId;
  final FocusTimerSnapshot nextTimer;
}

/// Outcome of committing a completed focus session locally, carrying the XP
/// stored in the shared ledger for that session after the commit.
sealed class FocusCompletionOutcome {
  const FocusCompletionOutcome(this.xp);

  const factory FocusCompletionOutcome.recorded(int xp) =
      FocusCompletionRecorded;

  const factory FocusCompletionOutcome.alreadyRecorded(int xp) =
      FocusCompletionAlreadyRecorded;

  final int xp;
}

/// First local commit of this session ID.
final class FocusCompletionRecorded extends FocusCompletionOutcome {
  const FocusCompletionRecorded(super.xp);

  @override
  bool operator ==(Object other) =>
      other is FocusCompletionRecorded && other.xp == xp;

  @override
  int get hashCode => Object.hash(FocusCompletionRecorded, xp);
}

/// Duplicate commit for an already recorded session ID.
final class FocusCompletionAlreadyRecorded extends FocusCompletionOutcome {
  const FocusCompletionAlreadyRecorded(super.xp);

  @override
  bool operator ==(Object other) =>
      other is FocusCompletionAlreadyRecorded && other.xp == xp;

  @override
  int get hashCode => Object.hash(FocusCompletionAlreadyRecorded, xp);
}

/// Commits a completed focus session, its provisional award, its outbox
/// operation, and the next device timer state in one transaction.
abstract interface class FocusCompletionCommitPort {
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  );
}
