import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/focus_unit_of_work.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/data/local/task_completion_unit_of_work.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/data/drift_focus_session_repository.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/data/tasks_focus_adapter.dart';
import 'package:namma_project/features/focus/data/uuid_focus_identity.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart'
    show kTaskCompletionXp, kTaskDoneAwardSource;
import 'package:namma_project/features/xp/domain/xp_award.dart'
    show kFocusDoneAwardSource;

import '../test/support/foundation_test_support.dart';
import '../test/support/tasks_test_support.dart';

/// Focus US1, US2, and US3 end-to-end flows over the real [FocusTimerService],
/// real encrypted Drift database ([PreferenceFocusTimerStore],
/// [DriftFocusUnitOfWork], [DriftFocusSessionRepository], [DriftTaskRepository],
/// [TasksFocusAdapter], [DriftAwardLedger]), and an injected clock.
///
/// Covers quickstart scenarios 2, 3, 5–9, 12–14, and 19 deterministically.
///
/// Run locally on Windows:
/// `flutter test integration_test/focus_flow_test.dart -d windows`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const owner = 'focus-flow-owner';
  const otherOwner = 'focus-flow-other-owner';
  final key = List<int>.generate(32, (i) => i + 91);

  testWidgets('US1 flow: live end, pause/resume, background, closed-app '
      'restore, sign-out discard, and mute persistence', (tester) async {
    final h = _FocusFlowHarness(
      initialUtc: DateTime.utc(2026, 12, 1, 9),
      key: key,
    );
    addTearDown(h.dispose);

    await h.openApp(initialOwner: owner);

    // Scenario 2: Start 25/5 with injected clock, fire the live end timer once.
    h.events.clear();
    h.chime.plays = 0;
    await h.service!.start();
    final sessionId2 = h.service!.current.timer.sessionId!;
    final plannedEnd2 = h.service!.current.timer.plannedEndUtc!;
    expect(plannedEnd2, h.clock.now.add(const Duration(minutes: 25)));

    // Move near the planned end, re-arm a short real timer slice, then pass
    // the planned end so the live timer fires cleanly without real waiting.
    h.clock.now = plannedEnd2.subtract(const Duration(milliseconds: 50));
    await h.service!.recheck();
    h.clock.now = plannedEnd2;
    await h.service!.state.firstWhere(
      (view) =>
          view.timer.mode == FocusMode.shortBreak &&
          view.timer.status == FocusTimerStatus.idle,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );

    expect(h.service!.current.timer.mode, FocusMode.shortBreak);
    expect(h.service!.current.timer.status, FocusTimerStatus.idle);
    expect(
      h.service!.current.timer.remainingAt(h.clock.now),
      const Duration(minutes: 5),
    );
    expect(h.events, const [FocusEvent.completed(15, FocusMode.focus)]);
    expect(h.chime.plays, 1);
    expect(await h.sessionCount(), 1);
    expect(await h.awardCount(), 1);
    expect(await h.outboxCount(), 1);
    final stored2 = (await h.repository!.read(owner, sessionId2)).valueOrNull;
    expect(stored2, isNotNull);
    expect(stored2!.session.durationMinutes, 25);
    expect(stored2.session.completedAtUtc, plannedEnd2);
    expect(stored2.xp, 15);
    final sessionRow2 = (await h.db!.select(h.db!.focusSessions).get())
        .singleWhere((r) => r.sessionId == sessionId2);
    expect(sessionRow2.completedAt, focusUtcText(plannedEnd2));

    // Scenario 3: Pause at 20:00 remaining for 3 minutes, then resume.
    await h.closeApp();
    h.clock.now = DateTime.utc(2026, 12, 1, 10);
    await h.openApp(initialOwner: owner);
    await h.clearSnapshotAndReopen(initialOwner: owner);

    await h.service!.start();
    final sessionId3 = h.service!.current.timer.sessionId!;
    final initialPlannedEnd3 = h.service!.current.timer.plannedEndUtc!;
    expect(h.service!.current.timer.mode, FocusMode.focus);

    h.clock.now = h.clock.now.add(const Duration(minutes: 5));
    await h.service!.pause();
    expect(h.service!.current.timer.status, FocusTimerStatus.paused);
    expect(
      h.service!.current.timer.remainingAt(h.clock.now),
      const Duration(minutes: 20),
    );

    h.clock.now = h.clock.now.add(const Duration(minutes: 3));
    await h.service!.resume();
    expect(h.service!.current.timer.status, FocusTimerStatus.running);
    final shiftedPlannedEnd3 = h.service!.current.timer.plannedEndUtc!;
    expect(
      shiftedPlannedEnd3,
      initialPlannedEnd3.add(const Duration(minutes: 3)),
    );
    expect(
      h.service!.current.timer.remainingAt(h.clock.now),
      const Duration(minutes: 20),
    );

    // Scenario 12: Simulated background past planned end -> lifecycle recheck()
    // records once at the planned end, no second record, no chime.
    h.events.clear();
    h.chime.plays = 0;
    h.clock.now = shiftedPlannedEnd3.add(const Duration(seconds: 2));
    await h.service!.recheck();
    await h.service!.recheck();

    expect(h.service!.current.timer.mode, FocusMode.shortBreak);
    expect(h.service!.current.timer.status, FocusTimerStatus.idle);
    expect(await h.sessionCount(), 2);
    expect(await h.awardCount(), 2);
    expect(await h.outboxCount(), 2);
    final stored3 = (await h.repository!.read(owner, sessionId3)).valueOrNull;
    expect(stored3, isNotNull);
    expect(stored3!.session.completedAtUtc, shiftedPlannedEnd3);
    expect(stored3.xp, 15);
    expect(h.events, isEmpty);
    expect(h.chime.plays, 0);

    // Scenario 13: Closed app during running focus; reopen 10 min after planned
    // end -> completed once at its planned end, on short break idle, no chime.
    await h.clearSnapshotOnly();

    h.clock.now = DateTime.utc(2026, 12, 1, 11);
    await h.openApp(initialOwner: owner);
    await h.service!.start();
    final sessionId13 = h.service!.current.timer.sessionId!;
    final plannedEnd13 = h.service!.current.timer.plannedEndUtc!;
    await h.closeApp();

    h.clock.now = plannedEnd13.add(const Duration(minutes: 10));
    h.events.clear();
    h.chime.plays = 0;
    await h.openApp(initialOwner: owner);

    expect(h.service!.current.timer.mode, FocusMode.shortBreak);
    expect(h.service!.current.timer.status, FocusTimerStatus.idle);
    expect(await h.sessionCount(), 3);
    expect(await h.awardCount(), 3);
    expect(await h.outboxCount(), 3);
    final stored13 = (await h.repository!.read(owner, sessionId13)).valueOrNull;
    expect(stored13, isNotNull);
    expect(stored13!.session.completedAtUtc, plannedEnd13);
    expect(stored13.xp, 15);
    expect(h.chime.plays, 0);
    expect(h.events, isEmpty);

    // Scenario 14: Sign-out during running focus discards it; nothing recorded
    // and switching to another owner sees clean initial state.
    await h.clearSnapshotAndReopen(
      initialOwner: owner,
      beforeReopen: () => h.clock.now = DateTime.utc(2026, 12, 1, 12),
    );

    await h.service!.start();
    final discardedSessionId = h.service!.current.timer.sessionId!;
    final wouldHaveEndedAt = h.service!.current.timer.plannedEndUtc!;

    h.session!.emit(
      const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
    );
    if (h.service!.current.owner != null) {
      await h.service!.state.firstWhere((view) => view.owner == null);
    }
    await h.service!.recheck();
    expect(h.service!.current.owner, isNull);
    expect(h.service!.current.timer, FocusTimer.initial());
    expect((await h.store!.read()).valueOrNull, isNull);

    h.clock.now = wouldHaveEndedAt.add(const Duration(minutes: 5));
    h.session!.emit(
      const CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: otherOwner,
      ),
    );
    await waitForReady(h.service!, owner: otherOwner);
    expect(h.service!.current.timer, FocusTimer.initial());
    expect(
      (await h.repository!.read(owner, discardedSessionId)).valueOrNull,
      isNull,
    );
    expect(await h.sessionCount(), 3);
    expect(await h.awardCount(), 3);

    // Scenario 19: Mute completion chime -> live end plays no chime; restart
    // keeps muted state.
    await h.clearSnapshotAndReopen(
      initialOwner: owner,
      beforeReopen: () => h.clock.now = DateTime.utc(2026, 12, 1, 13),
    );
    await h.service!.setChimeMuted(true);
    expect(h.service!.current.chimeMuted, isTrue);

    h.chime.plays = 0;
    h.events.clear();
    await h.service!.start();
    final plannedEnd19 = h.service!.current.timer.plannedEndUtc!;
    h.clock.now = plannedEnd19.subtract(const Duration(milliseconds: 50));
    await h.service!.recheck();
    h.clock.now = plannedEnd19;
    await h.service!.state.firstWhere(
      (view) =>
          view.timer.mode == FocusMode.shortBreak &&
          view.timer.status == FocusTimerStatus.idle,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );

    expect(h.chime.plays, 0);
    expect(h.events, const [FocusEvent.completed(15, FocusMode.focus)]);
    expect(await h.sessionCount(), 4);
    expect(await h.awardCount(), 4);

    // Restart: mute flag stays true.
    await h.closeApp();
    await h.openApp(initialOwner: owner);
    expect(h.service!.current.chimeMuted, isTrue);
  });

  testWidgets('US2 flow: presets, nudges, limits, reset, skip, and break end', (
    tester,
  ) async {
    final h = _FocusFlowHarness(
      initialUtc: DateTime.utc(2026, 12, 2, 9),
      key: key,
    );
    addTearDown(h.dispose);

    await h.openApp(initialOwner: owner);

    // Scenario 5: choose 50/10 (50 / 10 / 20), start, move clock to 40:00 left,
    // +1 gives 41:00 left, length 51, preset custom; let it end -> 51 min & 31 XP.
    await h.service!.selectPreset(FocusPreset.p50x10);
    expect(h.service!.current.timer.preset, FocusPreset.p50x10);
    expect(
      h.service!.current.timer.lengths,
      FocusLengths(
        focusMinutes: 50,
        shortBreakMinutes: 10,
        longBreakMinutes: 20,
      ),
    );
    expect(
      h.service!.current.timer.remainingAt(h.clock.now),
      const Duration(minutes: 50),
    );

    await h.service!.start();
    final sessionId5 = h.service!.current.timer.sessionId!;
    h.clock.now = h.clock.now.add(const Duration(minutes: 10));
    expect(
      h.service!.current.timer.remainingAt(h.clock.now),
      const Duration(minutes: 40),
    );

    await h.service!.nudge(1);
    expect(h.service!.current.timer.preset, FocusPreset.custom);
    expect(h.service!.current.timer.lengths.focusMinutes, 51);
    expect(
      h.service!.current.timer.remainingAt(h.clock.now),
      const Duration(minutes: 41),
    );

    final plannedEnd5 = h.service!.current.timer.plannedEndUtc!;
    h.events.clear();
    h.clock.now = plannedEnd5.subtract(const Duration(milliseconds: 50));
    await h.service!.recheck();
    h.clock.now = plannedEnd5;
    await h.service!.state.firstWhere(
      (view) =>
          view.timer.mode == FocusMode.shortBreak &&
          view.timer.status == FocusTimerStatus.idle,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );

    expect(h.events, const [FocusEvent.completed(31, FocusMode.focus)]);
    expect(await h.sessionCount(), 1);
    expect(await h.awardCount(), 1);
    expect(await h.outboxCount(), 1);

    final stored5 = (await h.repository!.read(owner, sessionId5)).valueOrNull;
    expect(stored5, isNotNull);
    expect(stored5!.session.durationMinutes, 51);
    expect(stored5.xp, 31);
    final dbSessionRow = (await h.db!.select(h.db!.focusSessions).get())
        .singleWhere((r) => r.sessionId == sessionId5);
    expect(dbSessionRow.durationMinutes, 51);
    final dbAwardRow = (await h.db!.select(h.db!.xpAwards).get()).singleWhere(
      (r) => r.source == 'focus_done' && r.sourceId == sessionId5,
    );
    expect(dbAwardRow.amount, 31);

    // Scenario 6: -1 at 1:30 left and +1 at length 180 are refused:
    // nothing saved, nothing changed.
    await h.service!.selectMode(FocusMode.focus);
    await h.service!.selectPreset(FocusPreset.p25x5);
    for (var i = 0; i < 23; i++) {
      await h.service!.nudge(-1);
    }
    expect(h.service!.current.timer.lengths.focusMinutes, 2);
    await h.service!.start();
    h.clock.now = h.clock.now.add(const Duration(seconds: 30));
    expect(
      h.service!.current.timer.remainingAt(h.clock.now),
      const Duration(seconds: 90),
    );
    expect(h.service!.current.canNudgeDown(h.clock.now), isFalse);

    final minTimerBefore = h.service!.current.timer;
    final minSnapshotBefore = (await h.store!.read()).valueOrNull;
    await h.service!.nudge(-1);
    expect(h.service!.current.timer, minTimerBefore);
    expect((await h.store!.read()).valueOrNull, minSnapshotBefore);
    expect(await h.sessionCount(), 1);
    expect(await h.awardCount(), 1);
    await h.service!.reset();

    await h.service!.selectPreset(FocusPreset.p50x10);
    for (var i = 0; i < 130; i++) {
      await h.service!.nudge(1);
    }
    expect(h.service!.current.timer.lengths.focusMinutes, 180);
    expect(h.service!.current.canNudgeUp(h.clock.now), isFalse);

    final maxTimerBefore = h.service!.current.timer;
    final maxSnapshotBefore = (await h.store!.read()).valueOrNull;
    await h.service!.nudge(1);
    expect(h.service!.current.timer, maxTimerBefore);
    expect((await h.store!.read()).valueOrNull, maxSnapshotBefore);
    expect(await h.sessionCount(), 1);
    expect(await h.awardCount(), 1);

    // Scenario 7: reset running focus, skip focus, skip break, let break finish:
    // no session or award added; reset returns to full length; skip advances mode;
    // finished break moves to focus idle.
    await h.service!.selectPreset(FocusPreset.p25x5);
    await h.service!.start();
    h.clock.now = h.clock.now.add(const Duration(minutes: 5));
    await h.service!.reset();
    expect(h.service!.current.timer.mode, FocusMode.focus);
    expect(h.service!.current.timer.status, FocusTimerStatus.idle);
    expect(
      h.service!.current.timer.remainingAt(h.clock.now),
      const Duration(minutes: 25),
    );
    expect(h.service!.current.timer.sessionId, isNull);
    expect(
      (await h.store!.read()).valueOrNull!.timer.status,
      FocusTimerStatus.idle,
    );
    expect(await h.sessionCount(), 1);
    expect(await h.awardCount(), 1);
    expect(await h.outboxCount(), 1);

    // Skip running focus -> short break idle.
    await h.service!.start();
    h.clock.now = h.clock.now.add(const Duration(minutes: 3));
    await h.service!.skip();
    expect(h.service!.current.timer.mode, FocusMode.shortBreak);
    expect(h.service!.current.timer.status, FocusTimerStatus.idle);
    expect(
      h.service!.current.timer.remainingAt(h.clock.now),
      const Duration(minutes: 5),
    );
    expect(
      (await h.store!.read()).valueOrNull!.timer.mode,
      FocusMode.shortBreak,
    );
    expect(await h.sessionCount(), 1);
    expect(await h.awardCount(), 1);
    expect(await h.outboxCount(), 1);

    // Skip running break -> focus idle.
    await h.service!.start();
    h.clock.now = h.clock.now.add(const Duration(minutes: 1));
    await h.service!.skip();
    expect(h.service!.current.timer.mode, FocusMode.focus);
    expect(h.service!.current.timer.status, FocusTimerStatus.idle);
    expect(
      h.service!.current.timer.remainingAt(h.clock.now),
      const Duration(minutes: 25),
    );
    expect((await h.store!.read()).valueOrNull!.timer.mode, FocusMode.focus);
    expect(await h.sessionCount(), 1);
    expect(await h.awardCount(), 1);
    expect(await h.outboxCount(), 1);

    // Let a break finish -> focus idle, no session or award added.
    await h.service!.selectMode(FocusMode.shortBreak);
    await h.service!.start();
    final plannedEndBreak = h.service!.current.timer.plannedEndUtc!;
    h.events.clear();
    h.clock.now = plannedEndBreak.subtract(const Duration(milliseconds: 50));
    await h.service!.recheck();
    h.clock.now = plannedEndBreak;
    await h.service!.state.firstWhere(
      (view) =>
          view.timer.mode == FocusMode.focus &&
          view.timer.status == FocusTimerStatus.idle,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );

    expect(h.service!.current.timer.mode, FocusMode.focus);
    expect(h.service!.current.timer.status, FocusTimerStatus.idle);
    expect(
      h.service!.current.timer.remainingAt(h.clock.now),
      const Duration(minutes: 25),
    );
    expect(h.events, const [FocusEvent.completed(0, FocusMode.shortBreak)]);
    expect((await h.store!.read()).valueOrNull!.timer.mode, FocusMode.focus);
    expect(await h.sessionCount(), 1);
    expect(await h.awardCount(), 1);
    expect(await h.outboxCount(), 1);
  });

  testWidgets(
    'US3 flow: task link, unlinked run, rename refresh, and completed/deleted snapshot',
    (tester) async {
      final h = _FocusFlowHarness(
        initialUtc: DateTime.utc(2026, 12, 2, 9),
        key: key,
      );
      addTearDown(h.dispose);

      await h.openApp(initialOwner: owner);

      final taskIds = TasksTestIds();
      DateTime localDateFromClock() {
        final utc = h.clock.nowUtc();
        return DateTime(utc.year, utc.month, utc.day);
      }

      final taskCommands = TaskCommands(
        repository: h.taskRepository!,
        session: h.session!,
        nowUtc: h.clock.nowUtc,
        localDate: localDateFromClock,
        nextTaskId: taskIds.nextTaskId,
        nextOperationId: taskIds.nextOperationId,
      );
      final taskCompletion = TaskCompletionService(
        repository: h.taskRepository!,
        unitOfWork: DriftTaskCompletionUnitOfWork(
          database: h.db!,
          codec: const TaskPayloadCodec(),
          awardLedger: h.awards!,
        ),
        session: h.session!,
        nowUtc: h.clock.nowUtc,
        currentLocalDate: localDateFromClock,
        nextOperationId: taskIds.nextOperationId,
      );

      final openTaskEmissions = <List<FocusTaskOption>>[];
      Completer<void>? emissionWaiter;
      final openTasksSub = h.tasksAdapter!.watchOpenTasks(owner).listen((list) {
        openTaskEmissions.add(list);
        if (emissionWaiter != null && !emissionWaiter!.isCompleted) {
          emissionWaiter!.complete();
        }
      });
      addTearDown(openTasksSub.cancel);

      Future<List<FocusTaskOption>> nextOpenTasks(int previousCount) async {
        final deadline = DateTime.now().add(const Duration(seconds: 5));
        while (openTaskEmissions.length <= previousCount) {
          if (DateTime.now().isAfter(deadline)) {
            fail(
              'Timed out waiting for watchOpenTasks emission '
              '(previous: $previousCount, current: ${openTaskEmissions.length})',
            );
          }
          emissionWaiter = Completer<void>();
          await tester.runAsync(
            () => emissionWaiter!.future.timeout(
              const Duration(milliseconds: 500),
              onTimeout: () {},
            ),
          );
          emissionWaiter = null;
        }
        return openTaskEmissions.last;
      }

      Future<String> runFocusToEnd() async {
        await h.service!.start();
        final sessionId = h.service!.current.timer.sessionId!;
        final plannedEnd = h.service!.current.timer.plannedEndUtc!;
        h.clock.now = plannedEnd.subtract(const Duration(milliseconds: 50));
        await h.service!.recheck();
        h.clock.now = plannedEnd;
        await h.service!.state.firstWhere(
          (view) =>
              view.timer.mode == FocusMode.shortBreak &&
              view.timer.status == FocusTimerStatus.idle,
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        return sessionId;
      }

      expect(await nextOpenTasks(0), isEmpty);

      // Scenario 8: link an open task (from watchOpenTasks), complete focus,
      // then clear the link and complete another focus.
      final countBeforeCreate1 = openTaskEmissions.length;
      final task1Result = await taskCommands.createTask(
        const CreateTaskInput(title: 'Write Focus integration test'),
      );
      expect(task1Result.failureOrNull, isNull);
      final task1 = task1Result.valueOrNull!;
      final listAfterCreate1 = await nextOpenTasks(countBeforeCreate1);
      expect(listAfterCreate1.map((t) => (t.id, t.title)), [
        (task1.id, 'Write Focus integration test'),
      ]);

      await h.service!.linkTask(listAfterCreate1.single);
      final sessionId1 = await runFocusToEnd();

      final stored1 = (await h.repository!.read(owner, sessionId1)).valueOrNull;
      expect(stored1, isNotNull);
      expect(stored1!.session.taskId, task1.id);
      expect(stored1.session.taskTitle, 'Write Focus integration test');
      expect(stored1.xp, 15);

      final task1AfterFirst = (await h.taskRepository!.readTask(
        accountId: owner,
        taskId: task1.id,
      )).valueOrNull;
      expect(task1AfterFirst, isNotNull);
      expect(task1AfterFirst!.isCompleted, isFalse);
      expect(task1AfterFirst.isDeleted, isFalse);
      expect(task1AfterFirst.title, task1.title);
      expect(task1AfterFirst.updatedAt, task1.updatedAt);

      // Clear the link and run another focus.
      await h.service!.linkTask(null);
      expect(h.service!.current.timer.taskLink, isNull);
      await h.service!.selectMode(FocusMode.focus);
      final sessionId2 = await runFocusToEnd();

      final stored2 = (await h.repository!.read(owner, sessionId2)).valueOrNull;
      expect(stored2, isNotNull);
      expect(stored2!.session.taskId, isNull);
      expect(stored2.session.taskTitle, isNull);
      expect(stored2.xp, 15);

      final task1AfterSecond = (await h.taskRepository!.readTask(
        accountId: owner,
        taskId: task1.id,
      )).valueOrNull;
      expect(task1AfterSecond, isNotNull);
      expect(task1AfterSecond!.isCompleted, isFalse);
      expect(task1AfterSecond.isDeleted, isFalse);
      expect(task1AfterSecond.title, task1.title);
      expect(task1AfterSecond.updatedAt, task1.updatedAt);

      final awardsAfter8 = await h.db!.select(h.db!.xpAwards).get();
      expect(awardsAfter8, hasLength(2));
      expect(
        awardsAfter8
            .where((a) => a.source == kFocusDoneAwardSource)
            .map((a) => (a.sourceId, a.amount))
            .toSet(),
        {(sessionId1, 15), (sessionId2, 15)},
      );
      expect(
        awardsAfter8.where((a) => a.source != kFocusDoneAwardSource),
        isEmpty,
      );
      expect(await h.sessionCount(), 2);
      expect(await h.awardCount(), 2);
      expect(await h.outboxCount(), 2);

      // Scenario 9 (part 1): link a task, start a focus, rename the task
      // through Tasks while running -> completion records the NEW title.
      final countBeforeCreate2 = openTaskEmissions.length;
      final task2Result = await taskCommands.createTask(
        const CreateTaskInput(title: 'Original task title'),
      );
      expect(task2Result.failureOrNull, isNull);
      final task2 = task2Result.valueOrNull!;
      final listAfterCreate2 = await nextOpenTasks(countBeforeCreate2);
      expect(listAfterCreate2.map((t) => (t.id, t.title)), [
        (task1.id, 'Write Focus integration test'),
        (task2.id, 'Original task title'),
      ]);

      await h.service!.selectMode(FocusMode.focus);
      await h.service!.linkTask(
        listAfterCreate2.singleWhere((t) => t.id == task2.id),
      );
      await h.service!.start();
      final sessionId3 = h.service!.current.timer.sessionId!;
      final plannedEnd3 = h.service!.current.timer.plannedEndUtc!;

      h.clock.now = h.clock.now.add(const Duration(minutes: 5));
      final countBeforeRename = openTaskEmissions.length;
      final renameResult = await taskCommands.editTask(
        EditTaskInput(taskId: task2.id, title: 'Renamed task title'),
      );
      expect(renameResult.failureOrNull, isNull);
      final listAfterRename = await nextOpenTasks(countBeforeRename);
      expect(listAfterRename.map((t) => (t.id, t.title)), [
        (task1.id, 'Write Focus integration test'),
        (task2.id, 'Renamed task title'),
      ]);

      h.clock.now = plannedEnd3.subtract(const Duration(milliseconds: 50));
      await h.service!.recheck();
      h.clock.now = plannedEnd3;
      await h.service!.state.firstWhere(
        (view) =>
            view.timer.mode == FocusMode.shortBreak &&
            view.timer.status == FocusTimerStatus.idle,
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );

      final stored3 = (await h.repository!.read(owner, sessionId3)).valueOrNull;
      expect(stored3, isNotNull);
      expect(stored3!.session.taskId, task2.id);
      expect(stored3.session.taskTitle, 'Renamed task title');
      expect(stored3.xp, 15);

      // Scenario 9 (part 2): link another task, start a focus, complete the
      // task through Tasks and then delete it before the focus ends -> session
      // keeps the snapshot title, and watchOpenTasks never lists completed or
      // deleted tasks.
      final countBeforeCreate3 = openTaskEmissions.length;
      final task3Result = await taskCommands.createTask(
        const CreateTaskInput(title: 'Task to complete and delete'),
      );
      expect(task3Result.failureOrNull, isNull);
      final task3 = task3Result.valueOrNull!;
      final listAfterCreate3 = await nextOpenTasks(countBeforeCreate3);
      expect(listAfterCreate3.map((t) => (t.id, t.title)), [
        (task1.id, 'Write Focus integration test'),
        (task2.id, 'Renamed task title'),
        (task3.id, 'Task to complete and delete'),
      ]);

      await h.service!.selectMode(FocusMode.focus);
      await h.service!.linkTask(
        listAfterCreate3.singleWhere((t) => t.id == task3.id),
      );
      await h.service!.start();
      final sessionId4 = h.service!.current.timer.sessionId!;
      final plannedEnd4 = h.service!.current.timer.plannedEndUtc!;

      h.clock.now = h.clock.now.add(const Duration(minutes: 5));
      final countBeforeComplete = openTaskEmissions.length;
      final completeResult = await taskCompletion.completeTask(task3.id);
      expect(completeResult.failureOrNull, isNull);
      final listAfterComplete = await nextOpenTasks(countBeforeComplete);
      expect(listAfterComplete.any((t) => t.id == task3.id), isFalse);
      expect(listAfterComplete.map((t) => t.id), [task1.id, task2.id]);

      h.clock.now = h.clock.now.add(const Duration(minutes: 1));
      final countBeforeDelete = openTaskEmissions.length;
      final deleteResult = await taskCommands.deleteTask(task3.id);
      expect(deleteResult.failureOrNull, isNull);
      final listAfterDelete = await nextOpenTasks(countBeforeDelete);
      expect(listAfterDelete.any((t) => t.id == task3.id), isFalse);
      expect(listAfterDelete.map((t) => t.id), [task1.id, task2.id]);

      h.clock.now = plannedEnd4.subtract(const Duration(milliseconds: 50));
      await h.service!.recheck();
      h.clock.now = plannedEnd4;
      await h.service!.state.firstWhere(
        (view) =>
            view.timer.mode == FocusMode.shortBreak &&
            view.timer.status == FocusTimerStatus.idle,
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );

      final stored4 = (await h.repository!.read(owner, sessionId4)).valueOrNull;
      expect(stored4, isNotNull);
      expect(stored4!.session.taskId, task3.id);
      expect(stored4.session.taskTitle, 'Task to complete and delete');
      expect(stored4.xp, 15);

      // Fresh subscription also omits completed/deleted task3.
      expect(
        (await h.tasksAdapter!.watchOpenTasks(owner).first).map((t) => t.id),
        [task1.id, task2.id],
      );

      // Awards: 4 focus_done awards and only the 1 task_done award created by
      // TaskCompletionService for task3 (none for task1 or task2).
      final allAwards = await h.db!.select(h.db!.xpAwards).get();
      expect(
        allAwards
            .where((a) => a.source == kFocusDoneAwardSource)
            .map((a) => (a.sourceId, a.amount))
            .toSet(),
        {
          (sessionId1, 15),
          (sessionId2, 15),
          (sessionId3, 15),
          (sessionId4, 15),
        },
      );
      final taskAwards = allAwards
          .where((a) => a.source == kTaskDoneAwardSource)
          .toList();
      expect(taskAwards, hasLength(1));
      expect(taskAwards.single.sourceId, task3.id);
      expect(taskAwards.single.amount, kTaskCompletionXp);
      expect(
        allAwards.where(
          (a) =>
              a.source != kFocusDoneAwardSource &&
              a.source != kTaskDoneAwardSource,
        ),
        isEmpty,
      );
      expect(await h.sessionCount(), 4);
      expect(await h.awardCount(), 4);
      expect(await h.outboxCount(), 4);
    },
  );
}

final class _FocusFlowHarness {
  _FocusFlowHarness({required DateTime initialUtc, required List<int> key})
    : clock = _MutableClock(initialUtc),
      _key = key;

  final List<int> _key;
  final TemporaryDatabasePath temp = TemporaryDatabasePath();
  late final String path = temp.allocate();
  final _MutableClock clock;
  final _RecordingChime chime = _RecordingChime();
  final List<FocusEvent> events = <FocusEvent>[];

  FoundationDatabase? db;
  PreferenceFocusTimerStore? store;
  DriftFocusSessionRepository? repository;
  DriftTaskRepository? taskRepository;
  DriftAwardLedger? awards;
  TasksFocusAdapter? tasksAdapter;
  FocusTimerService? service;
  _SwitchableSession? session;
  StreamSubscription<FocusEvent>? _eventSub;

  Future<void> openApp({required String initialOwner}) async {
    db = await FoundationDatabase.openEncrypted(path: path, key: _key);
    store = PreferenceFocusTimerStore(DriftLocalStore(db!));
    repository = DriftFocusSessionRepository(
      db!,
      awards: DriftAwardLedger(db!),
    );
    taskRepository = DriftTaskRepository(
      database: db!,
      codec: const TaskPayloadCodec(),
    );
    awards = DriftAwardLedger(db!);
    session = _SwitchableSession(
      CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: initialOwner,
      ),
    );
    tasksAdapter = TasksFocusAdapter(
      repository: taskRepository!,
      session: session!,
    );
    service = FocusTimerService(
      session: session!,
      stateStore: store!,
      completeSession: CompleteFocusSession(
        clock: clock,
        identity: const UuidFocusIdentity(),
        commit: DriftFocusUnitOfWork(database: db!, awards: awards!),
        tasks: tasksAdapter!,
      ),
      clock: clock,
      identity: const UuidFocusIdentity(),
      chime: chime,
    );
    _eventSub = service!.events.listen(events.add);
    await waitForReady(service!, owner: initialOwner);
  }

  Future<void> closeApp() async {
    await _eventSub?.cancel();
    _eventSub = null;
    await service?.dispose();
    service = null;
    await session?.close();
    session = null;
    await db?.close();
    db = null;
    store = null;
    repository = null;
    taskRepository = null;
    awards = null;
    tasksAdapter = null;
  }

  Future<void> clearSnapshotOnly() async {
    await closeApp();
    final clearDb = await FoundationDatabase.openEncrypted(
      path: path,
      key: _key,
    );
    await PreferenceFocusTimerStore(DriftLocalStore(clearDb)).clear();
    await clearDb.close();
  }

  Future<void> clearSnapshotAndReopen({
    required String initialOwner,
    void Function()? beforeReopen,
  }) async {
    await clearSnapshotOnly();
    beforeReopen?.call();
    await openApp(initialOwner: initialOwner);
  }

  Future<void> dispose() async {
    await closeApp();
    temp.dispose();
  }

  Future<int> sessionCount() async =>
      (await db!.rawScalar('SELECT count(*) FROM focus_sessions'))! as int;

  Future<int> awardCount() async =>
      (await db!.rawScalar(
            "SELECT count(*) FROM xp_awards WHERE source = 'focus_done'",
          ))!
          as int;

  Future<int> outboxCount() async =>
      (await db!.rawScalar(
            "SELECT count(*) FROM pending_changes WHERE entity_type = 'focus_session'",
          ))!
          as int;
}

Future<void> waitForReady(
  FocusTimerService service, {
  required String owner,
}) async {
  bool isTargetReady(FocusTimerView view) =>
      view.owner == owner && view.loadStatus == FocusTimerLoadStatus.ready;
  if (isTargetReady(service.current)) return;
  await service.state.firstWhere(isTargetReady);
}

final class _MutableClock implements FocusClockPort {
  _MutableClock(this.now);

  DateTime now;

  @override
  DateTime nowUtc() => now;

  @override
  int localOffsetMinutesAt(DateTime utc) => 0;

  @override
  String localDateAt(DateTime utc) {
    final d = utc.toUtc();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }
}

final class _RecordingChime implements FocusChimePort {
  var plays = 0;

  @override
  Future<void> play() async {
    plays++;
  }
}

final class _SwitchableSession implements CloudSessionPort {
  _SwitchableSession(this._initial);

  final CloudSessionSnapshot _initial;
  final StreamController<CloudSessionSnapshot> _controller =
      StreamController<CloudSessionSnapshot>.broadcast();

  void emit(CloudSessionSnapshot snapshot) => _controller.add(snapshot);

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult.success(CloudSyncContext(accountId: _initial.accountId!));

  @override
  Stream<CloudSessionSnapshot> observeSession() async* {
    yield _initial;
    yield* _controller.stream;
  }

  Future<void> close() => _controller.close();
}
