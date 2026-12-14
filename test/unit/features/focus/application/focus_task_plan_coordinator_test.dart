import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/data/preference_focus_task_plan_store.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

import '../../../../support/focus_plan_harness.dart';

/// 90 minutes as 30 + 30 + 30: differs from the user's own 25/5/15.
const FocusTaskPlan _longPlan = FocusTaskPlan(
  focusMinutes: 30,
  shortBreakMinutes: 7,
  longBreakMinutes: 20,
  longBreakEvery: 2,
);

void main() {
  late PlanHarness h;

  Future<void> setUp({
    required Map<String, int> focused,
    FocusTaskPlan plan = kPlan,
    int minutes = 60,
  }) async {
    h = PlanHarness();
    h.tasks.latest = [planTask('t1', minutes, plan)];
    focused.forEach(h.sessions.seed);
    await h.signIn();
  }

  tearDown(() => h.dispose());

  FocusTimer timer() => h.service.current.timer;

  Future<void> link() => h.plans.linkTask(h.tasks.latest.first);

  test('a session ending with no Focus page prepares the next break', () async {
    await setUp(focused: {});
    await link();
    expect(timer().lengths.focusMinutes, 25);
    expect(timer().lengths.longBreakMinutes, 20);

    await h.finishRun();

    expect(timer().mode, FocusMode.shortBreak);
    expect(timer().status, FocusTimerStatus.idle);
    expect(h.plans.pendingDone, isNull);
  });

  test('the long break follows every second session', () async {
    await setUp(focused: {});
    await link();
    await h.finishRun();
    await h.finishRun();
    expect(timer().mode, FocusMode.focus);
    await h.finishRun();

    expect(timer().mode, FocusMode.longBreak);
    // 10 minutes of the duration are left for the last session.
    expect(timer().lengths.focusMinutes, 10);
  });

  test(
    'the final session keeps a pending done question and gives the lengths back',
    () async {
      await setUp(focused: {'t1': 50});
      await link();
      expect(timer().lengths.focusMinutes, 10);
      final changes = <Object?>[];
      final sub = h.plans.pendingDoneChanges.listen(changes.add);

      await h.finishRun();

      final pending = h.plans.pendingDone;
      expect(pending?.taskId, 't1');
      expect(pending?.title, 'Task t1');
      expect(pending?.owner, 'owner-a');
      expect(changes, [pending]);
      expect(timer().mode, FocusMode.focus);
      expect(timer().lengths.focusMinutes, 25);
      expect(timer().lengths.shortBreakMinutes, 5);
      expect(timer().lengths.longBreakMinutes, 15);
      expect(
        h.prefs.saved[PreferenceFocusTaskPlanStore.pendingDoneKey],
        isNotEmpty,
      );
      await sub.cancel();
    },
  );

  test('a restart keeps the pending done question', () async {
    await setUp(focused: {'t1': 50});
    await link();
    await h.finishRun();
    final pending = h.plans.pendingDone;
    expect(pending, isNotNull);

    await h.restart();

    expect(h.plans.pendingDone, pending);
  });

  test('answering «لسه» clears the question for good', () async {
    await setUp(focused: {'t1': 50});
    await link();
    await h.finishRun();

    await h.plans.dismissPendingDone();
    expect(h.plans.pendingDone, isNull);
    expect(h.prefs.saved[PreferenceFocusTaskPlanStore.pendingDoneKey], '');
    expect(h.actions.completed, isEmpty);

    await h.restart();
    expect(h.plans.pendingDone, isNull);
  });

  test('«أيوه» completes the task, clears the question and unlinks', () async {
    await setUp(focused: {'t1': 50});
    await link();
    await h.finishRun();

    final done = await h.plans.completeTask('owner-a', 't1');
    await h.settle();

    expect(done, isTrue);
    expect(h.actions.completed, ['t1']);
    expect(h.plans.pendingDone, isNull);
    expect(timer().taskLink, isNull);
  });

  test('a task finished elsewhere drops its pending question', () async {
    await setUp(focused: {'t1': 50});
    await link();
    await h.finishRun();
    expect(h.plans.pendingDone, isNotNull);

    h.tasks.emit(const []);
    await h.settle();

    expect(h.plans.pendingDone, isNull);
  });

  test('a linked project task deleted mid-run leaves the session running '
      '(011)', () async {
    await setUp(focused: {});
    h.tasks.latest = [
      const FocusTaskOption(
        id: 'p1',
        title: 'Task p1',
        scheduledDate: null,
        doFirst: false,
        projectName: 'Alpha',
      ),
    ];
    h.tasks.emit(h.tasks.latest);
    await h.plans.linkTask(h.tasks.latest.first);
    await h.service.start();
    expect(timer().status, FocusTimerStatus.running);

    h.tasks.emit(const []);
    await h.settle();

    expect(timer().status, FocusTimerStatus.running);
    expect(timer().taskLink?.taskId, 'p1');
  });

  test(
    'the user\'s lengths are stored apart from the lengths in use',
    () async {
      await setUp(focused: {}, plan: _longPlan, minutes: 90);
      await link();

      expect(timer().lengths.focusMinutes, 30);
      expect(timer().lengths.shortBreakMinutes, 7);
      expect(h.plans.userLengths?.preset, FocusPreset.p25x5);
      expect(h.plans.userLengths?.lengths.focusMinutes, 25);
      expect(
        h.prefs.saved[PreferenceFocusTaskPlanStore.userLengthsKey],
        isNotEmpty,
      );
    },
  );

  test('unlinking gives the user\'s lengths back', () async {
    await setUp(focused: {}, plan: _longPlan, minutes: 90);
    await link();
    expect(timer().lengths.focusMinutes, 30);

    await h.plans.linkTask(null);

    expect(timer().taskLink, isNull);
    expect(timer().preset, FocusPreset.p25x5);
    expect(timer().lengths.focusMinutes, 25);
    expect(timer().lengths.shortBreakMinutes, 5);
    expect(h.plans.userLengths, isNull);
    expect(h.prefs.saved[PreferenceFocusTaskPlanStore.userLengthsKey], '');
  });

  test(
    'a restart never leaves the plan\'s lengths as the global ones',
    () async {
      await setUp(focused: {}, plan: _longPlan, minutes: 90);
      await link();
      expect(timer().lengths.focusMinutes, 30);

      await h.restart();
      // The timer comes back as it was stored: still with the plan's lengths,
      // and the coordinator remembers the user's own.
      expect(timer().taskLink?.taskId, 't1');
      expect(h.plans.userLengths?.lengths.focusMinutes, 25);

      await h.plans.linkTask(null);

      expect(timer().lengths.focusMinutes, 25);
      expect(timer().lengths.shortBreakMinutes, 5);
      expect(timer().lengths.longBreakMinutes, 15);
      expect(h.plans.userLengths, isNull);
    },
  );

  test('a restart with the plan cleared gives the lengths back', () async {
    await setUp(focused: {}, plan: _longPlan, minutes: 90);
    await link();
    h.tasks.latest = [planTask('t1', 90)];

    await h.restart();

    expect(timer().taskLink?.taskId, 't1');
    expect(timer().lengths.focusMinutes, 25);
    expect(timer().lengths.longBreakMinutes, 15);
    expect(h.plans.userLengths, isNull);
  });

  test(
    'the plan being cleared while the app runs gives them back too',
    () async {
      await setUp(focused: {}, plan: _longPlan, minutes: 90);
      await link();
      expect(timer().lengths.focusMinutes, 30);

      h.tasks.emit([planTask('t1', 90)]);
      await h.settle();

      expect(timer().lengths.focusMinutes, 25);
      expect(h.plans.userLengths, isNull);
    },
  );

  test(
    'a task without a duration keeps the lengths and is asked after each session',
    () async {
      h = PlanHarness();
      h.tasks.latest = [planTask('t1', null)];
      await h.signIn();

      await h.plans.linkTask(h.tasks.latest.first);
      await h.finishRun();

      expect(timer().mode, FocusMode.shortBreak);
      expect(timer().lengths.focusMinutes, 25);
      // FR-063: no duration, so «المهمة خلصت؟» is asked after every session.
      expect(h.plans.pendingDone?.taskId, 't1');
      expect(h.plans.userLengths, isNull);
    },
  );

  test('another owner never sees the stored question', () async {
    await setUp(focused: {'t1': 50});
    await link();
    await h.finishRun();
    expect(h.plans.pendingDone, isNotNull);

    await h.restart(owner: 'owner-b');

    expect(h.plans.pendingDone, isNull);
    expect(
      await PreferenceFocusTaskPlanStore(h.prefs).readPendingDone('owner-b'),
      isNull,
    );
  });
}
