import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:namma_project/app/app.dart';
import 'package:namma_project/app/composition/configure_dependencies.dart';
import 'package:namma_project/app/composition/focus_preview_adapters.dart';
import 'package:namma_project/app/composition/prayer_preview_adapters.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/app/frame/app_frame.dart';
import 'package:namma_project/app/frame/app_frame_destinations.dart';
import 'package:namma_project/app/frame/app_intro_content.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_world_header.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/ports/intro_store_port.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/focus_unit_of_work.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/data/local/task_completion_unit_of_work.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/core/platform/secure_credential_vault.dart';
import 'package:namma_project/features/achieve_overview/application/overview_ports.dart';
import 'package:namma_project/features/achieve_overview/data/focus_overview_adapter.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_cubit.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_screen.dart';
import 'package:namma_project/features/achieve_overview/presentation/widgets/overview_cards.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_alert_port.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_display_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_task_actions_port.dart';
import 'package:namma_project/features/focus/application/focus_task_plan_coordinator.dart';
import 'package:namma_project/features/focus/application/focus_task_plan_state_port.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/drift_focus_session_repository.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/data/local_notification_focus_alerts.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/data/tasks_focus_actions_adapter.dart';
import 'package:namma_project/features/focus/data/tasks_focus_adapter.dart';
import 'package:namma_project/features/focus/data/uuid_focus_identity.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/focus/presentation/focus_floating_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_countdown_text.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_task_done_host.dart';
import 'package:namma_project/features/foundation/presentation/state/locale_cubit.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/widgets/map_new_sheet.dart';
import 'package:namma_project/features/prayer/application/prayer_preferences_commands.dart';
import 'package:namma_project/features/prayer/domain/prayer_city.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
import 'package:namma_project/features/tasks/presentation/tasks_screen.dart';
import 'package:namma_project/features/today/presentation/today_dashboard_view.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart'
    show kTaskCompletionXp, kTaskDoneAwardSource;
import 'package:namma_project/features/xp/domain/xp_award.dart'
    show kFocusDoneAwardSource;

import '../test/support/foundation_test_support.dart';
import '../test/support/tasks_test_support.dart';

/// Focus US1, US2, US3, and Phase 7 end-to-end flows over the real
/// [FocusTimerService], real encrypted Drift database ([PreferenceFocusTimerStore],
/// [DriftFocusUnitOfWork], [DriftFocusSessionRepository], [DriftTaskRepository],
/// [TasksFocusAdapter], [DriftAwardLedger]), and an injected clock.
///
/// Covers quickstart scenarios 2, 3, 5–9, 12–14, 17, 18, and 19
/// deterministically.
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

  testWidgets(
    'Phase 7 scenario 17: floating timer visibility, placement, tap to Focus, and switch off',
    (tester) async {
      final h = _FullAppFlowHarness(
        initialUtc: DateTime.now().toUtc(),
        useSystemNow: true,
      );
      await h.openApp(tester);

      final home = AppFrameDestinations.worlds[0];
      final achieve = AppFrameDestinations.worlds[1];
      final serenity = AppFrameDestinations.worlds[2];

      // Open Focus and turn on the floating timer switch, then start a focus.
      await h.tapAndWait(
        tester,
        find.byKey(achieve.slotKey),
        find.byKey(kOverviewScreenKey),
        'Achieve overview',
      );
      await h.tapAndWait(
        tester,
        find.byKey(achieve.tabFor(kFocusRoute)!.key),
        find.byKey(kFocusScreenKey),
        'Focus page',
      );
      await h.pumpUntil(tester, find.byKey(kFocusFloatingSwitchKey), 'switch');
      await h.tap(tester, find.byKey(kFocusFloatingSwitchKey));
      await h.pumpUntilTrue(
        tester,
        () => h.service.current.floatingTimer,
        'floating timer enabled',
      );

      await h.tap(tester, find.byKey(kFocusStartPauseKey));
      await h.pumpUntilTrue(
        tester,
        () => h.service.current.timer.status == FocusTimerStatus.running,
        'focus running',
      );
      expect(find.byKey(kFocusFloatingTimerKey), findsNothing);

      // Tasks: visible on phone (bottom bar), rail, and desktop (side bar).
      await h.tapAndWait(
        tester,
        find.byKey(achieve.tabFor(kTasksRoute)!.key),
        find.byKey(kTasksAllFilterKey),
        'Tasks page',
      );
      await h.pumpUntil(
        tester,
        find.byKey(kFocusFloatingTimerKey),
        'floating pill on Tasks',
      );
      h.expectPillPlacement(tester, expectHeaderAndTabs: true);

      tester.view.physicalSize = const Size(800, 900);
      await h.pumpUntil(tester, find.byKey(kFrameRailKey), 'navigation rail');
      h.expectPillPlacement(tester, expectHeaderAndTabs: true);

      tester.view.physicalSize = const Size(1280, 900);
      await h.pumpUntil(
        tester,
        find.byKey(kFrameSideBarKey),
        'navigation side bar',
      );
      h.expectPillPlacement(tester, expectHeaderAndTabs: false);

      tester.view.physicalSize = const Size(390, 900);
      await h.pumpUntil(
        tester,
        find.byKey(kFrameBottomBarKey),
        'navigation bottom bar',
      );
      h.expectPillPlacement(tester, expectHeaderAndTabs: true);

      // Prayer: visible inside page area without overlapping header/tabs/bar.
      await h.tap(tester, find.byKey(serenity.slotKey));
      await h.tapAndWait(
        tester,
        find.byKey(serenity.tabFor(kPrayerRoute)!.key),
        find.byKey(const Key('prayer_header')),
        'Prayer page',
      );
      await h.pumpUntil(
        tester,
        find.byKey(kFocusFloatingTimerKey),
        'floating pill on Prayer',
      );
      h.expectPillPlacement(tester, expectHeaderAndTabs: true);

      // Adhkar reader: hidden while full-screen reader is open, visible again
      // after closing.
      await h.tapAndWait(
        tester,
        find.byKey(serenity.tabFor(kAdhkarRoute)!.key),
        find.byKey(const Key('adhkar_main_button')),
        'Adhkar page',
      );
      expect(find.byKey(kFocusFloatingTimerKey), findsOneWidget);
      await h.tapAndWait(
        tester,
        find.byKey(const Key('adhkar_main_button')),
        find.byKey(const Key('adhkar_reader')),
        'Adhkar reader',
      );
      expect(find.byKey(kFocusFloatingTimerKey), findsNothing);
      await h.tapAndWait(
        tester,
        find.byKey(const Key('adhkar_reader_close')),
        find.byKey(const Key('adhkar_main_button')),
        'Adhkar page after closing reader',
      );
      expect(find.byKey(kFocusFloatingTimerKey), findsOneWidget);

      // Home: visible inside page area without overlapping bottom bar.
      await h.tapAndWait(
        tester,
        find.byKey(home.slotKey),
        find.byKey(kDashboardProgressGroup),
        'Home dashboard',
      );
      await h.pumpUntil(
        tester,
        find.byKey(kFocusFloatingTimerKey),
        'floating pill on Home',
      );
      h.expectPillPlacement(tester, expectHeaderAndTabs: false);

      // Map editor: hidden while full-screen editor is open, visible again
      // after closing.
      await h.tapAndWait(
        tester,
        find.byKey(achieve.slotKey),
        find.byKey(kTasksAllFilterKey),
        'Achieve last visited tab',
      );
      await h.tapAndWait(
        tester,
        find.byKey(achieve.tabFor(kMindMapsRoute)!.key),
        find.byKey(kMapLibraryCreateKey),
        'Mind maps library',
      );
      await h.tapAndWait(
        tester,
        find.byKey(kMapLibraryCreateKey),
        find.byKey(kMapNewFromScratchKey),
        'New map chooser',
      );
      await h.tapAndWait(
        tester,
        find.byKey(kMapNewFromScratchKey),
        find.byKey(kMapLibraryTitleFieldKey),
        'New map sheet',
      );
      await tester.enterText(
        find.byKey(kMapLibraryTitleFieldKey),
        'خريطة التركيز',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 100));
      await h.tapAndWait(
        tester,
        find.byKey(kMapLibrarySaveKey),
        find.byKey(kMindMapEditorKey),
        'Map editor',
      );
      expect(find.byKey(kFocusFloatingTimerKey), findsNothing);
      await h.tapAndWait(
        tester,
        find.byKey(kMindMapBackKey),
        find.byKey(kMapLibraryCreateKey),
        'Mind maps library after closing editor',
      );
      expect(find.byKey(kFocusFloatingTimerKey), findsOneWidget);

      // Tapping the floating pill opens Focus, where the pill is hidden.
      await h.tapAndWait(
        tester,
        find.byKey(kFocusFloatingTimerKey),
        find.byKey(kFocusScreenKey),
        'Focus via floating pill',
      );
      expect(find.byKey(kFocusFloatingTimerKey), findsNothing);

      // Turn the switch off again: the pill is gone everywhere while still running.
      await h.tap(tester, find.byKey(kFocusFloatingSwitchKey));
      await h.pumpUntilTrue(
        tester,
        () => !h.service.current.floatingTimer,
        'floating timer disabled',
      );
      expect(h.service.current.timer.status, FocusTimerStatus.running);

      await h.tapAndWait(
        tester,
        find.byKey(achieve.tabFor(kTasksRoute)!.key),
        find.byKey(kTasksAllFilterKey),
        'Tasks after switch off',
      );
      expect(find.byKey(kFocusFloatingTimerKey), findsNothing);

      await h.tap(tester, find.byKey(serenity.slotKey));
      await h.tapAndWait(
        tester,
        find.byKey(serenity.tabFor(kPrayerRoute)!.key),
        find.byKey(const Key('prayer_header')),
        'Prayer after switch off',
      );
      expect(find.byKey(kFocusFloatingTimerKey), findsNothing);

      await h.tapAndWait(
        tester,
        find.byKey(home.slotKey),
        find.byKey(kDashboardProgressGroup),
        'Home after switch off',
      );
      expect(find.byKey(kFocusFloatingTimerKey), findsNothing);
    },
  );

  testWidgets(
    'Phase 7 scenario 18: overview Focus card empty, two sessions today, live timer above totals, tap opens Focus',
    (tester) async {
      final realNow = DateTime.now();
      final localMorning = DateTime(
        realNow.year,
        realNow.month,
        realNow.day,
        0,
        5,
      );
      final h = _FullAppFlowHarness(
        initialUtc: localMorning.toUtc(),
        useSystemNow: false,
      );
      await h.openApp(tester);

      // An account with nothing in it sees the «خطوتك الأولى» overview, which
      // has no cards (canvas), so one task makes it a returning user.
      final created = await tester.runAsync(
        () => GetIt.instance<TaskCommands>().createTask(
          const CreateTaskInput(title: 'Overview Focus card'),
        ),
      );
      expect(created!.failureOrNull, isNull);

      final achieve = AppFrameDestinations.worlds[1];
      await h.tapAndWait(
        tester,
        find.byKey(achieve.slotKey),
        find.byKey(kOverviewScreenKey),
        'Achieve overview',
      );
      await h.pumpUntil(
        tester,
        find.byKey(kOverviewFocusCardKey),
        'Overview Focus card',
      );

      final cardFinder = find.byKey(kOverviewFocusCardKey);
      expect(
        find.descendant(
          of: cardFinder,
          matching: find.text('لا جلسات تركيز اليوم'),
        ),
        findsOneWidget,
      );

      Future<void> completeFocusSessionToday() async {
        if (h.service.current.timer.mode != FocusMode.focus) {
          await h.service.selectMode(FocusMode.focus);
        }
        await h.service.start();
        final plannedEnd = h.service.current.timer.plannedEndUtc!;
        h.clock.now = plannedEnd.subtract(const Duration(milliseconds: 50));
        await h.service.recheck();
        h.clock.now = plannedEnd;
        await h.service.state.firstWhere(
          (view) =>
              view.timer.mode == FocusMode.shortBreak &&
              view.timer.status == FocusTimerStatus.idle,
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }

      await completeFocusSessionToday();
      await completeFocusSessionToday();

      await h.pumpUntil(
        tester,
        find.descendant(
          of: cardFinder,
          matching: find.text('2 جلسات · 50 دقيقة اليوم'),
        ),
        'Overview Focus card with 2 sessions today',
      );

      // Start a live focus timer at real wall-clock time so the card shows
      // mode + live remaining time above today's totals.
      h.clock.useSystemNow = true;
      await h.service.selectMode(FocusMode.focus);
      await h.service.start();

      final liveFinder = find.descendant(
        of: cardFinder,
        matching: find.byWidgetPredicate(
          (w) =>
              w is Text &&
              RegExp(
                r'^تركيز · (25:00|2[0-4]:[0-5]\d) متبقية$',
              ).hasMatch(w.data ?? ''),
        ),
      );
      await h.pumpUntil(tester, liveFinder, 'Overview Focus live timer line');
      final totalsFinder = find.descendant(
        of: cardFinder,
        matching: find.text('2 جلسات · 50 دقيقة اليوم'),
      );
      expect(totalsFinder, findsOneWidget);
      expect(
        tester.getTopLeft(liveFinder).dy,
        lessThan(tester.getTopLeft(totalsFinder).dy),
      );

      // Tapping the overview card opens Focus.
      await h.tapAndWait(
        tester,
        cardFinder,
        find.byKey(kFocusScreenKey),
        'Focus page from overview card',
      );
      expect(find.byKey(kFocusStartPauseKey), findsOneWidget);
    },
  );

  testWidgets(
    'Phase 8 scenario 25: custom lengths sheet validates, saves 90/15/30, '
    'starts at 1:30:00, and breaks follow the custom lengths',
    (tester) async {
      final h = _FullAppFlowHarness(
        initialUtc: DateTime.now().toUtc(),
        useSystemNow: true,
      );
      await h.openApp(tester);

      final achieve = AppFrameDestinations.worlds[1];
      await h.tapAndWait(
        tester,
        find.byKey(achieve.slotKey),
        find.byKey(kOverviewScreenKey),
        'Achieve overview',
      );
      await h.tapAndWait(
        tester,
        find.byKey(achieve.tabFor(kFocusRoute)!.key),
        find.byKey(kFocusScreenKey),
        'Focus page',
      );
      expect(h.service.current.timer.preset, FocusPreset.p25x5);

      String fieldText(Key fieldKey) =>
          tester.widget<TextField>(find.byKey(fieldKey)).controller!.text;

      String countdownText() => tester
          .widget<FocusCountdownText>(
            find.descendant(
              of: find.byKey(kFocusCountdownKey),
              matching: find.byType(FocusCountdownText),
              matchRoot: true,
            ),
          )
          .text;

      // The countdown reads `mm:ss` below an hour and `h:mm:ss` from an hour,
      // so the custom 90 minutes read `1:30:00`.
      Duration countdown() {
        final parts = countdownText().split(':').map(int.parse).toList();
        return parts.length == 3
            ? Duration(hours: parts[0], minutes: parts[1], seconds: parts[2])
            : Duration(minutes: parts[0], seconds: parts[1]);
      }

      bool saveEnabled() => find
          .descendant(
            of: find.byKey(kFocusCustomSaveKey),
            matching: find.byType(AppButton),
            matchRoot: true,
          )
          .evaluate()
          .isNotEmpty;

      Future<void> openSheet() async {
        await h.tapAndWait(
          tester,
          find.byKey(kFocusPresetCustomKey),
          find.byKey(kFocusCustomSheetKey),
          'Custom lengths sheet',
        );
      }

      Future<void> closeSheetBy(Key buttonKey) async {
        await h.tap(tester, find.byKey(buttonKey));
        await h.pumpUntilTrue(
          tester,
          () => find.byKey(kFocusCustomSheetKey).evaluate().isEmpty,
          'custom lengths sheet closed',
        );
      }

      Future<void> typeIn(Key fieldKey, String text) async {
        await tester.enterText(find.byKey(fieldKey), text);
        await tester.pump(const Duration(milliseconds: 100));
      }

      // Opens filled with the current 25 / 5 / 15, Cancel changes nothing.
      await openSheet();
      expect(fieldText(kFocusCustomFocusFieldKey), '25');
      expect(fieldText(kFocusCustomShortFieldKey), '5');
      expect(fieldText(kFocusCustomLongFieldKey), '15');
      expect(saveEnabled(), isTrue);
      await typeIn(kFocusCustomFocusFieldKey, '40');
      await closeSheetBy(kFocusCustomCancelKey);
      expect(h.service.current.timer.preset, FocusPreset.p25x5);
      expect(h.service.current.timer.lengths.focusMinutes, 25);
      expect(h.service.current.timer.lengths.shortBreakMinutes, 5);
      expect(h.service.current.timer.lengths.longBreakMinutes, 15);
      expect(countdownText(), '25:00');

      // 0 and 181 disable Save; 1 and 180 stay valid.
      await openSheet();
      await typeIn(kFocusCustomFocusFieldKey, '0');
      expect(saveEnabled(), isFalse);
      await typeIn(kFocusCustomFocusFieldKey, '181');
      expect(saveEnabled(), isFalse);
      await typeIn(kFocusCustomFocusFieldKey, '180');
      expect(saveEnabled(), isTrue);

      // 90 / 15 / 30, then Save closes the sheet and selects «مخصص».
      await typeIn(kFocusCustomFocusFieldKey, '90');
      await typeIn(kFocusCustomShortFieldKey, '15');
      await typeIn(kFocusCustomLongFieldKey, '30');
      expect(saveEnabled(), isTrue);
      await closeSheetBy(kFocusCustomSaveKey);

      final saved = h.service.current.timer;
      expect(saved.preset, FocusPreset.custom);
      expect(saved.lengths.focusMinutes, 90);
      expect(saved.lengths.shortBreakMinutes, 15);
      expect(saved.lengths.longBreakMinutes, 30);
      expect(saved.status, FocusTimerStatus.idle);
      expect(countdown(), const Duration(minutes: 90));
      expect(countdownText(), '1:30:00');

      // Start: running, and the countdown is within the first few minutes of 90.
      await h.tap(tester, find.byKey(kFocusStartPauseKey));
      await h.pumpUntilTrue(
        tester,
        () => h.service.current.timer.status == FocusTimerStatus.running,
        'custom focus running',
      );
      expect(h.service.current.timer.mode, FocusMode.focus);
      final running = countdown();
      expect(running, lessThanOrEqualTo(const Duration(minutes: 90)));
      expect(running, greaterThan(const Duration(minutes: 85)));

      // Skip: short break at the custom 15:00, then long break at 30:00.
      await h.tap(tester, find.byKey(kFocusSkipKey));
      await h.pumpUntilTrue(
        tester,
        () =>
            h.service.current.timer.mode == FocusMode.shortBreak &&
            h.service.current.timer.status == FocusTimerStatus.idle,
        'short break after skip',
      );
      expect(h.service.current.timer.preset, FocusPreset.custom);
      expect(countdownText(), '15:00');

      await h.tap(tester, find.byKey(kFocusModeLongBreakKey));
      await h.pumpUntilTrue(
        tester,
        () => h.service.current.timer.mode == FocusMode.longBreak,
        'long break selected',
      );
      expect(countdownText(), '30:00');
    },
  );

  testWidgets(
    'Phase 7c scenario 26: full screen opens from Focus, pauses and resumes, '
    'and Esc exits with the display given back',
    (tester) async {
      final h = _FullAppFlowHarness(
        initialUtc: DateTime.now().toUtc(),
        useSystemNow: true,
      );
      await h.openApp(tester);

      final achieve = AppFrameDestinations.worlds[1];
      await h.tapAndWait(
        tester,
        find.byKey(achieve.slotKey),
        find.byKey(kOverviewScreenKey),
        'Achieve overview',
      );
      await h.tapAndWait(
        tester,
        find.byKey(achieve.tabFor(kFocusRoute)!.key),
        find.byKey(kFocusScreenKey),
        'Focus page',
      );

      // Enter: the page replaces the frame, the display is asked once, and the
      // timer is untouched.
      await h.tapAndWait(
        tester,
        find.byKey(kFocusFullscreenEntryKey),
        find.byKey(kFocusFullscreenPageKey),
        'full-screen timer',
      );
      expect(h.display.calls, ['enter']);
      expect(h.service.current.timer.status, FocusTimerStatus.idle);
      expect(find.byKey(kFocusFloatingTimerKey), findsNothing);

      // Start, pause, resume from the full-screen primary control.
      await h.tap(tester, find.byKey(kFocusFullscreenPrimaryKey));
      await h.pumpUntilTrue(
        tester,
        () => h.service.current.timer.status == FocusTimerStatus.running,
        'running from full screen',
      );
      await h.tap(tester, find.byKey(kFocusFullscreenPrimaryKey));
      await h.pumpUntilTrue(
        tester,
        () => h.service.current.timer.status == FocusTimerStatus.paused,
        'paused from full screen',
      );
      await h.tap(tester, find.byKey(kFocusFullscreenPrimaryKey));
      await h.pumpUntilTrue(
        tester,
        () => h.service.current.timer.status == FocusTimerStatus.running,
        'resumed from full screen',
      );

      // Esc leaves full screen; the page and the display are back, the timer
      // keeps running.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await h.pumpUntilTrue(
        tester,
        () => find.byKey(kFocusFullscreenPageKey).evaluate().isEmpty,
        'left full screen with Esc',
      );
      expect(find.byKey(kFocusScreenKey), findsOneWidget);
      expect(h.display.calls, ['enter', 'exit']);
      expect(h.service.current.timer.status, FocusTimerStatus.running);
    },
  );

  testWidgets(
    'Phase 7e scenario 27: a planned task lends its lengths, the next break '
    'is prepared after each session, and «المهمة خلصت؟» completes it',
    (tester) async {
      final realNow = DateTime.now();
      final localMorning = DateTime(
        realNow.year,
        realNow.month,
        realNow.day,
        0,
        5,
      );
      final h = _FullAppFlowHarness(
        initialUtc: localMorning.toUtc(),
        useSystemNow: false,
      );
      await h.openApp(tester);

      // 50 minutes as two 25 minute sessions with a 5 minute break.
      final created = await tester.runAsync(
        () => GetIt.instance<TaskCommands>().createTask(
          CreateTaskInput(
            title: 'Planned focus task',
            estimatedDurationMinutes: 50,
            focusPlan: TaskFocusPlan(
              focusMinutes: 25,
              shortBreakMinutes: 5,
              longBreakMinutes: 15,
              longBreakEvery: 2,
            ),
          ),
        ),
      );
      expect(created!.failureOrNull, isNull);
      final taskId = created.valueOrNull!.id;

      final achieve = AppFrameDestinations.worlds[1];
      await h.tapAndWait(
        tester,
        find.byKey(achieve.slotKey),
        find.byKey(kOverviewScreenKey),
        'Achieve overview',
      );
      await h.tapAndWait(
        tester,
        find.byKey(achieve.tabFor(kFocusRoute)!.key),
        find.byKey(kFocusScreenKey),
        'Focus page',
      );

      // Picking the task gives the timer its lengths and shows its setup.
      await h.tapAndWait(
        tester,
        find.byKey(kFocusTaskFieldKey),
        find.byKey(kFocusTaskPickerKey),
        'task picker',
      );
      await h.tapAndWait(
        tester,
        find.text('Planned focus task'),
        find.byKey(kFocusPlanSummaryKey),
        'the task setup under the task field',
      );
      expect(h.service.current.timer.taskLink?.taskId, taskId);
      expect(h.service.current.timer.lengths.focusMinutes, 25);
      expect(find.text('جلسة 1 من 2'), findsOneWidget);

      Future<void> finishRun(FocusMode next) async {
        await h.service.start();
        final plannedEnd = h.service.current.timer.plannedEndUtc!;
        h.clock.now = plannedEnd.subtract(const Duration(milliseconds: 50));
        await h.service.recheck();
        h.clock.now = plannedEnd;
        await h.service.state.firstWhere(
          (view) =>
              view.timer.mode == next &&
              view.timer.status == FocusTimerStatus.idle,
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }

      // First session ends: the short break is prepared, not started.
      await finishRun(FocusMode.shortBreak);
      await h.pumpUntilTrue(
        tester,
        () => find.text('جلسة 2 من 2').evaluate().isNotEmpty,
        'the second session is next',
      );
      expect(h.service.current.timer.mode, FocusMode.shortBreak);
      expect(h.service.current.timer.status, FocusTimerStatus.idle);

      // The break ends; the last session is a full 25 minutes.
      await finishRun(FocusMode.focus);
      expect(h.service.current.timer.lengths.focusMinutes, 25);

      // The last session ends: no break is prepared, the question is asked.
      await finishRun(FocusMode.focus);
      await h.pumpUntil(
        tester,
        find.byKey(kFocusTaskDonePanelKey),
        '«المهمة خلصت؟»',
      );
      expect(find.text('المهمة خلصت؟'), findsOneWidget);
      expect(h.service.current.timer.mode, FocusMode.focus);

      await h.tap(tester, find.byKey(kFocusTaskDoneYesKey));
      await h.pumpUntilTrue(
        tester,
        () => h.service.current.timer.taskLink == null,
        'the task unlinked after completing',
      );
      final stored = await tester.runAsync(
        () => GetIt.instance<TaskRepository>().readTask(
          accountId: kTasksPreviewAccountId,
          taskId: taskId,
        ),
      );
      expect(stored!.valueOrNull!.isCompleted, isTrue);
    },
  );

  testWidgets(
    'Phase 7f scenario 28: the final session of a planned task ends while the '
    'app shows another tab, and «المهمة خلصت؟» opens there',
    (tester) async {
      final realNow = DateTime.now();
      final localMorning = DateTime(
        realNow.year,
        realNow.month,
        realNow.day,
        0,
        5,
      );
      final h = _FullAppFlowHarness(
        initialUtc: localMorning.toUtc(),
        useSystemNow: false,
      );
      await h.openApp(tester);

      // One 25 minute session is the whole duration.
      final created = await tester.runAsync(
        () => GetIt.instance<TaskCommands>().createTask(
          CreateTaskInput(
            title: 'Single session task',
            estimatedDurationMinutes: 25,
            focusPlan: TaskFocusPlan(
              focusMinutes: 25,
              shortBreakMinutes: 5,
              longBreakMinutes: 15,
            ),
          ),
        ),
      );
      expect(created!.failureOrNull, isNull);
      final taskId = created.valueOrNull!.id;

      final achieve = AppFrameDestinations.worlds[1];
      await h.tapAndWait(
        tester,
        find.byKey(achieve.slotKey),
        find.byKey(kOverviewScreenKey),
        'Achieve overview',
      );
      await h.tapAndWait(
        tester,
        find.byKey(achieve.tabFor(kFocusRoute)!.key),
        find.byKey(kFocusScreenKey),
        'Focus page',
      );
      await h.tapAndWait(
        tester,
        find.byKey(kFocusTaskFieldKey),
        find.byKey(kFocusTaskPickerKey),
        'task picker',
      );
      await h.tapAndWait(
        tester,
        find.text('Single session task'),
        find.byKey(kFocusPlanSummaryKey),
        'the task setup under the task field',
      );
      expect(h.service.current.timer.taskLink?.taskId, taskId);

      // Start the session, then leave Focus for the Tasks tab.
      await h.service.start();
      await h.tapAndWait(
        tester,
        find.byKey(achieve.tabFor(kTasksRoute)!.key),
        find.byKey(kTasksAllFilterKey),
        'Tasks page',
      );
      expect(find.byKey(kFocusScreenKey), findsNothing);

      final plannedEnd = h.service.current.timer.plannedEndUtc!;
      h.clock.now = plannedEnd.subtract(const Duration(milliseconds: 50));
      await h.service.recheck();
      h.clock.now = plannedEnd;
      await h.service.state.firstWhere(
        (view) => view.timer.status == FocusTimerStatus.idle,
      );

      await h.pumpUntil(
        tester,
        find.byKey(kFocusTaskDonePanelKey),
        '«المهمة خلصت؟» over the Tasks tab',
      );
      expect(find.byKey(kFocusScreenKey), findsNothing);
      expect(find.byKey(kTasksAllFilterKey), findsOneWidget);

      await h.tap(tester, find.byKey(kFocusTaskDoneYesKey));
      await h.pumpUntilTrue(
        tester,
        () => h.service.current.timer.taskLink == null,
        'the task unlinked after completing',
      );
      final stored = await tester.runAsync(
        () => GetIt.instance<TaskRepository>().readTask(
          accountId: kTasksPreviewAccountId,
          taskId: taskId,
        ),
      );
      expect(stored!.valueOrNull!.isCompleted, isTrue);
    },
  );
}

/// Points the Focus preview owner's task writes at the Tasks preview owner.
final class _PreviewTaskActions implements FocusTaskActionsPort {
  _PreviewTaskActions(this._inner);

  final FocusTaskActionsPort _inner;

  @override
  Future<AppResult<void>> saveFocusPlan(
    String owner,
    String taskId,
    FocusTaskPlan plan,
  ) => _inner.saveFocusPlan(kTasksPreviewAccountId, taskId, plan);

  @override
  Future<AppResult<void>> completeTask(String owner, String taskId) =>
      _inner.completeTask(kTasksPreviewAccountId, taskId);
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
  _MutableClock(
    this.now, {
    this.followSystemZone = false,
    this.useSystemNow = false,
  });

  DateTime now;
  final bool followSystemZone;
  bool useSystemNow;

  @override
  DateTime nowUtc() => useSystemNow ? DateTime.now().toUtc() : now;

  @override
  int localOffsetMinutesAt(DateTime utc) =>
      followSystemZone ? utc.toLocal().timeZoneOffset.inMinutes : 0;

  @override
  String localDateAt(DateTime utc) {
    if (followSystemZone) {
      return FocusSession.localDateFor(utc, localOffsetMinutesAt(utc));
    }
    final d = utc.toUtc();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }
}

/// Records the full-screen calls instead of changing the real window.
final class _RecordingDisplay implements FocusDisplayPort {
  final List<String> calls = [];

  @override
  Future<void> enterFullscreen() async => calls.add('enter');

  @override
  Future<void> exitFullscreen() async => calls.add('exit');
}

final class _FullAppFlowHarness {
  _FullAppFlowHarness({
    required DateTime initialUtc,
    required bool useSystemNow,
  }) : clock = _MutableClock(
         initialUtc,
         followSystemZone: true,
         useSystemNow: useSystemNow,
       );

  final _MutableClock clock;
  final _RecordingChime chime = _RecordingChime();
  final _RecordingDisplay display = _RecordingDisplay();
  late final Directory _temp;
  late final FocusTimerService service;

  Future<void> openApp(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    // The platform reports the keyboard in real device pixels (about 3x on an
    // iPhone), far taller than this logical window; keep it out so sheets with
    // text fields are not squeezed by an impossible inset.
    tester.view.viewInsets = FakeViewPadding.zero;
    addTearDown(tester.view.reset);

    _temp = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('namaa_focus_app_flow_'),
    ))!;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await GetIt.instance.reset();
      await tester.runAsync(() => _temp.delete(recursive: true));
    });

    await tester.runAsync(() async {
      await configureDependencies(
        environment: FoundationEnvironment.tasksPreview,
        secureStoreOverride: InMemorySecureKeyValueStore(),
        databasePathOverride: [
          _temp.path,
          'foundation_encrypted.db',
        ].join(Platform.pathSeparator),
        focusNotificationsClientOverride: const NoopFocusNotificationsClient(),
        // The real window must not go full screen in CI.
        focusDisplayOverride: display,
      );
      final getIt = GetIt.instance;
      final achieveIntro = AppIntroContent.of(AppWorld.achieve)!;
      await getIt<IntroStorePort>().dismiss([
        achieveIntro.welcomeId,
        for (final route in achieveIntro.cards.keys) achieveIntro.cardId(route),
      ]);
      await getIt<LocaleCubit>().selectLanguage('ar');
      await getIt<PrayerPreferencesCommands>().confirm(
        ownerId: kPrayerPreviewAccountId,
        city: PrayerCity(
          provider: 'manual',
          providerCityId: 'cairo',
          name: 'Cairo',
          countryCode: 'EG',
          countryName: 'Egypt',
          latitude: 30.0444,
          longitude: 31.2357,
          timeZoneId: 'Africa/Cairo',
        ),
        method: 'egyptian',
        expectedRevision: null,
        nowUtc: DateTime.utc(2026, 12, 1, 9),
      );

      await getIt.unregister<FocusTaskPlanCoordinator>();
      await getIt.unregister<FocusTimerService>();
      await getIt.unregister<CompleteFocusSession>();
      await getIt.unregister<FocusClockPort>();
      await getIt.unregister<OverviewFocusPort>();
      await getIt.unregister<FocusCubit>();
      await getIt.unregister<OverviewCubit>();

      getIt.registerSingleton<FocusClockPort>(clock);
      getIt.registerLazySingleton<CompleteFocusSession>(
        () => CompleteFocusSession(
          clock: clock,
          identity: getIt<FocusIdentityPort>(),
          commit: getIt<FocusCompletionCommitPort>(),
          tasks: getIt<FocusTasksPort>(),
        ),
      );
      service = FocusTimerService(
        session: getIt<FocusPreviewSession>(),
        stateStore: getIt<FocusTimerStatePort>(),
        completeSession: getIt<CompleteFocusSession>(),
        clock: clock,
        identity: getIt<FocusIdentityPort>(),
        chime: chime,
        alerts: getIt<FocusAlertPort>(),
        alertTitles: getIt<FocusAlertTitles>(),
      );
      getIt.registerSingleton<FocusTimerService>(
        service,
        dispose: (s) => s.dispose(),
      );
      // The preview Focus owner has no Tasks account behind it: the writes go
      // to the Tasks preview owner, whose tasks Focus lists.
      final plans = FocusTaskPlanCoordinator(
        service: service,
        tasks: getIt<FocusTasksPort>(),
        sessions: getIt<FocusSessionRepository>(),
        store: getIt<FocusTaskPlanStatePort>(),
        actions: _PreviewTaskActions(
          TasksFocusActionsAdapter(
            commands: getIt<TaskCommands>(),
            completionService: getIt<TaskCompletionService>(),
          ),
        ),
      );
      getIt.registerSingleton<FocusTaskPlanCoordinator>(
        plans,
        dispose: (c) => c.dispose(),
      );
      getIt.registerFactoryParam<FocusCubit, String, void>(
        (ownerId, _) => FocusCubit(
          ownerId: ownerId,
          service: service,
          clock: clock,
          tasks: getIt<FocusTasksPort>(),
          sessions: getIt<FocusSessionRepository>(),
          display: display,
          plans: plans,
        ),
      );
      getIt.registerLazySingleton<OverviewFocusPort>(
        () => FocusOverviewAdapter(getIt<FocusSessionRepository>(), service),
      );
      getIt.registerFactory<OverviewCubit>(
        () => OverviewCubit(
          tasks: getIt<OverviewTasksPort>(),
          habits: getIt<OverviewHabitsPort>(),
          maps: getIt<OverviewMapsPort>(),
          focus: getIt<OverviewFocusPort>(),
        ),
      );
      await waitForReady(service, owner: kFocusPreviewAccountId);
    });

    await tester.pumpWidget(const FoundationApp());
    await pumpUntil(
      tester,
      find.byKey(kDashboardProgressGroup),
      'Home dashboard',
    );
  }

  Future<void> pumpUntilTrue(
    WidgetTester tester,
    bool Function() done,
    String what,
  ) async {
    for (var i = 0; i < 200; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 40));
      if (done()) return;
    }
    fail('timed out waiting for $what');
  }

  Future<void> pumpUntil(WidgetTester tester, Finder finder, [String? what]) =>
      pumpUntilTrue(
        tester,
        () => finder.evaluate().isNotEmpty,
        what ?? 'a widget',
      );

  Future<void> tap(WidgetTester tester, Finder target) async {
    await pumpUntil(tester, target);
    await Scrollable.ensureVisible(
      tester.element(target.first),
      alignment: 0.5,
    );
    await tester.pump(const Duration(milliseconds: 100));
    // A sheet can still be moving (keyboard inset) when the page looks idle;
    // wait until the target can be hit before tapping it.
    final hittable = target.hitTestable();
    for (var i = 0; i < 50 && hittable.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(target.first);
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> tapAndWait(
    WidgetTester tester,
    Finder target,
    Finder destination,
    String what,
  ) async {
    await tap(tester, target);
    await pumpUntil(tester, destination, what);
  }

  void expectPillPlacement(
    WidgetTester tester, {
    required bool expectHeaderAndTabs,
  }) {
    final pillFinder = find.byKey(kFocusFloatingTimerKey);
    expect(pillFinder, findsOneWidget);
    final pillRect = tester.getRect(pillFinder);
    final areaFinder = find.descendant(
      of: find.byType(AppFrame),
      matching: find.byType(CustomMultiChildLayout),
    );
    expect(areaFinder, findsAtLeastNWidgets(1));
    final areaRect = tester.getRect(areaFinder.first);

    expect(pillRect.left, greaterThanOrEqualTo(areaRect.left - 0.01));
    expect(pillRect.right, lessThanOrEqualTo(areaRect.right + 0.01));
    expect(pillRect.top, greaterThanOrEqualTo(areaRect.top - 0.01));
    expect(pillRect.bottom, lessThanOrEqualTo(areaRect.bottom + 0.01));

    final navFinders = [
      find.byKey(kFrameBottomBarKey),
      find.byKey(kFrameRailKey),
      find.byKey(kFrameSideBarKey),
    ].where((f) => f.evaluate().isNotEmpty).toList();
    expect(navFinders, hasLength(1));
    expect(pillRect.overlaps(tester.getRect(navFinders.single)), isFalse);

    if (expectHeaderAndTabs) {
      final headerFinder = find.byKey(kFrameWorldHeaderKey);
      expect(headerFinder, findsOneWidget);
      final headerRect = tester.getRect(headerFinder);
      expect(pillRect.overlaps(headerRect), isFalse);
      expect(pillRect.top, greaterThanOrEqualTo(headerRect.bottom - 0.01));

      final tabsFinder = find.byType(AppWorldTabs);
      expect(tabsFinder, findsOneWidget);
      final tabsRect = tester.getRect(tabsFinder);
      expect(pillRect.overlaps(tabsRect), isFalse);
      expect(pillRect.top, greaterThanOrEqualTo(tabsRect.bottom - 0.01));
    }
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
