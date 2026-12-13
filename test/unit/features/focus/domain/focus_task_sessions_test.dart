import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/domain/focus_task_sessions.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_state.dart';

/// 010 T142: an estimate split into focus sessions («جلسة X من N»).
void main() {
  group('focusSessionsNeeded', () {
    test('rounds up', () {
      expect(focusSessionsNeeded(estimatedMinutes: 50, focusMinutes: 25), 2);
      expect(focusSessionsNeeded(estimatedMinutes: 51, focusMinutes: 25), 3);
      expect(focusSessionsNeeded(estimatedMinutes: 1, focusMinutes: 25), 1);
      expect(focusSessionsNeeded(estimatedMinutes: 25, focusMinutes: 25), 1);
      expect(focusSessionsNeeded(estimatedMinutes: 120, focusMinutes: 50), 3);
    });

    test('no estimate or a bad length means none', () {
      expect(focusSessionsNeeded(estimatedMinutes: null, focusMinutes: 25), 0);
      expect(focusSessionsNeeded(estimatedMinutes: 0, focusMinutes: 25), 0);
      expect(focusSessionsNeeded(estimatedMinutes: 30, focusMinutes: 0), 0);
    });
  });

  group('FocusTaskProgress', () {
    FocusTaskProgress? progress(int? estimate, int done, {int length = 25}) =>
        FocusTaskProgress.of(
          estimatedMinutes: estimate,
          focusMinutes: length,
          completedSessions: done,
        );

    test('no estimate has no progress', () {
      expect(progress(null, 3), isNull);
    });

    test('the next session is the completed ones plus one', () {
      expect(progress(60, 0), const FocusTaskProgress(total: 3, completed: 0));
      expect(progress(60, 0)!.current, 1);
      expect(progress(60, 1)!.current, 2);
      expect(progress(60, 2)!.current, 3);
      expect(progress(60, 2)!.allDone, isFalse);
    });

    test('all done stays at N from N, even with extra sessions', () {
      final done = progress(60, 3)!;
      expect(done.allDone, isTrue);
      expect(done.current, 3);
      final extra = progress(60, 7)!;
      expect(extra.allDone, isTrue);
      expect(extra.current, 3);
      expect(extra.total, 3);
    });

    test('a longer focus length needs fewer sessions', () {
      expect(progress(60, 0, length: 50)!.total, 2);
    });
  });

  group('FocusState.progressFor', () {
    FocusTaskOption task(String id, int? estimate) => FocusTaskOption(
      id: id,
      title: id,
      scheduledDate: DateTime(2026, 12, 13),
      doFirst: false,
      estimatedMinutes: estimate,
    );

    final state = FocusState(
      loadStatus: FocusLoadStatus.ready,
      timer: FocusTimer.initial(),
      chimeMuted: false,
      openTasks: [task('est', 60), task('plain', null)],
      taskSessionCounts: const {'est': 1, 'plain': 4},
    );

    test('uses the focus length of the timer and the linked sessions', () {
      final progress = state.progressFor('est')!;
      expect(progress.total, 3);
      expect(progress.current, 2);
    });

    test('a task with no estimate, or not open, has none', () {
      expect(state.progressFor('plain'), isNull);
      expect(state.progressFor('gone'), isNull);
    });
  });
}
