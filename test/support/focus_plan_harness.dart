import 'dart:async';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_task_actions_port.dart';
import 'package:namma_project/features/focus/application/focus_task_plan_coordinator.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/data/preference_focus_task_plan_store.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

// Fakes shared by the task plan tests: the app-wide timer service, the task
// plan coordinator over it, and in-memory tasks, sessions and preferences.

class PlanSession implements CloudSessionPort {
  final StreamController<CloudSessionSnapshot> _controller =
      StreamController<CloudSessionSnapshot>.broadcast(sync: true);

  void emit(CloudSessionSnapshot snapshot) => _controller.add(snapshot);

  @override
  Stream<CloudSessionSnapshot> observeSession() => _controller.stream;

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() =>
      throw UnimplementedError();

  Future<void> close() => _controller.close();
}

class PlanClock implements FocusClockPort {
  PlanClock(this.now);

  DateTime now;

  @override
  DateTime nowUtc() => now;

  void advance(Duration delta) => now = now.add(delta);

  @override
  int localOffsetMinutesAt(DateTime utc) => 120;

  @override
  String localDateAt(DateTime utc) => FocusSession.localDateFor(utc, 120);
}

class PlanIdentity implements FocusIdentityPort {
  int _sessions = 0;
  int _ops = 0;

  @override
  String newSessionId() => 'session-${++_sessions}';

  @override
  String newOperationId() => 'op-${++_ops}';
}

class PlanPrefs implements LocalStorePort {
  final Map<String, String> saved = {};

  @override
  Future<AppResult<String?>> readPreference(String key) async =>
      AppResult<String?>.success(saved[key]);

  @override
  Future<AppResult<void>> savePreference(String key, String value) async {
    saved[key] = value;
    return const AppResult.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class PlanChime implements FocusChimePort {
  @override
  Future<void> play() async {}
}

/// Records each finished session into the per-task focused minutes, as the
/// real repository would.
class PlanSessions implements FocusSessionRepository {
  final StreamController<Map<String, int>> _minutes =
      StreamController<Map<String, int>>.broadcast();
  final Map<String, int> _total = {};

  void record(String taskId, int minutes) {
    _total[taskId] = (_total[taskId] ?? 0) + minutes;
    _minutes.add(Map<String, int>.unmodifiable(_total));
  }

  void seed(String taskId, int minutes) => _total[taskId] = minutes;

  @override
  Stream<Map<String, int>> watchTaskFocusedMinutes(String accountId) async* {
    yield Map<String, int>.unmodifiable(_total);
    yield* _minutes.stream;
  }

  @override
  Stream<Map<String, FocusTaskStats>> watchTaskFocusStats(String accountId) =>
      Stream<Map<String, FocusTaskStats>>.value(const {});

  @override
  Stream<Map<String, int>> watchTaskSessionCounts(String accountId) =>
      Stream<Map<String, int>>.value(const {});

  @override
  Stream<List<FocusHistoryEntry>> watchHistory(
    String accountId, {
    int limit = 50,
  }) => Stream<List<FocusHistoryEntry>>.value(const []);

  @override
  Future<AppResult<List<FocusHistoryEntry>>> historyPage(
    String accountId, {
    required FocusHistoryCursor before,
    int limit = 50,
  }) async => const AppResult.success([]);

  @override
  Stream<FocusTotals> watchTotals(String accountId) =>
      Stream<FocusTotals>.value(FocusTotals.zero);

  @override
  Stream<FocusDay> watchDay(String accountId, String localDate) =>
      Stream<FocusDay>.value(FocusDay.zero);

  @override
  Future<AppResult<FocusHistoryEntry?>> read(
    String accountId,
    String sessionId,
  ) async => const AppResult.success(null);

  Future<void> close() => _minutes.close();
}

class PlanCommit implements FocusCompletionCommitPort {
  PlanCommit(this._store, this._sessions);

  final PreferenceFocusTimerStore _store;
  final PlanSessions _sessions;

  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async {
    await _store.save(request.nextTimer);
    final taskId = request.session.taskId;
    if (taskId != null) {
      _sessions.record(taskId, request.session.durationMinutes);
    }
    return const AppResult.success(FocusCompletionOutcome.recorded(15));
  }
}

class PlanTasks implements FocusTasksPort {
  final StreamController<List<FocusTaskOption>> _controller =
      StreamController<List<FocusTaskOption>>.broadcast();
  List<FocusTaskOption> latest = const [];

  void emit(List<FocusTaskOption> tasks) {
    latest = tasks;
    _controller.add(tasks);
  }

  @override
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner) async* {
    yield latest;
    yield* _controller.stream;
  }

  @override
  Future<AppResult<FocusTaskOption?>> readTask(
    String owner,
    String taskId,
  ) async =>
      AppResult.success(latest.where((task) => task.id == taskId).firstOrNull);

  Future<void> close() => _controller.close();
}

class PlanActions implements FocusTaskActionsPort {
  PlanActions(this.tasks);

  final PlanTasks tasks;
  final List<(String, FocusTaskPlan)> saved = [];
  final List<String> completed = [];
  bool failSave = false;

  @override
  Future<AppResult<void>> saveFocusPlan(
    String owner,
    String taskId,
    FocusTaskPlan plan,
  ) async {
    if (failSave) {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.validation,
          messageKey: 'test.plan',
          occurredAt: DateTime.utc(2026, 12),
        ),
      );
    }
    saved.add((taskId, plan));
    tasks.emit([
      for (final task in tasks.latest)
        if (task.id == taskId)
          planTask(task.id, task.estimatedMinutes, plan)
        else
          task,
    ]);
    return const AppResult.success(null);
  }

  @override
  Future<AppResult<void>> completeTask(String owner, String taskId) async {
    completed.add(taskId);
    tasks.emit([
      for (final task in tasks.latest)
        if (task.id != taskId) task,
    ]);
    return const AppResult.success(null);
  }
}

final class PlanHarness {
  PlanHarness() : clock = PlanClock(DateTime.utc(2026, 12, 1, 9)) {
    _build();
  }

  final PlanSession session = PlanSession();
  final PlanClock clock;
  final PlanPrefs prefs = PlanPrefs();
  final PlanIdentity identity = PlanIdentity();
  final PlanTasks tasks = PlanTasks();
  final PlanSessions sessions = PlanSessions();
  late PreferenceFocusTimerStore store;
  late FocusTimerService service;
  late PlanActions actions;
  late FocusTaskPlanCoordinator plans;

  void _build() {
    store = PreferenceFocusTimerStore(prefs);
    service = FocusTimerService(
      session: session,
      stateStore: store,
      completeSession: CompleteFocusSession(
        clock: clock,
        identity: identity,
        commit: PlanCommit(store, sessions),
        tasks: tasks,
      ),
      clock: clock,
      identity: identity,
      chime: PlanChime(),
    );
    actions = PlanActions(tasks);
    plans = FocusTaskPlanCoordinator(
      service: service,
      tasks: tasks,
      sessions: sessions,
      store: PreferenceFocusTaskPlanStore(prefs),
      actions: actions,
    );
  }

  /// Signs the owner in and waits until the timer is ready.
  Future<void> signIn({String owner = 'owner-a'}) async {
    session.emit(
      CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: owner,
      ),
    );
    await settle();
  }

  /// A new app start over the same device storage: the timer and the
  /// coordinator are built again and the same owner signs in.
  Future<void> restart({String owner = 'owner-a'}) async {
    await plans.dispose();
    await service.dispose();
    _build();
    await signIn(owner: owner);
  }

  /// Starts the timer and lets the run end live, as the app-wide end timer
  /// would, with no page open.
  Future<void> finishRun() async {
    await service.start();
    final end = service.current.timer.plannedEndUtc!;
    clock.now = end.subtract(const Duration(milliseconds: 40));
    await service.recheck();
    final ended = service.state
        .firstWhere((view) => view.timer.status == FocusTimerStatus.idle)
        .timeout(const Duration(seconds: 5));
    clock.now = end;
    await ended;
    await settle();
  }

  /// Lets queued microtasks and stream events run.
  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> dispose() async {
    await plans.dispose();
    await service.dispose();
    await tasks.close();
    await sessions.close();
    await session.close();
  }
}

FocusTaskOption planTask(String id, int? minutes, [FocusTaskPlan? plan]) =>
    FocusTaskOption(
      id: id,
      title: 'Task $id',
      scheduledDate: DateTime(2026, 12),
      doFirst: false,
      estimatedMinutes: minutes,
      focusPlan: plan,
    );

/// 60 minutes as 25 + 25 + 10, a long break after every second session.
const FocusTaskPlan kPlan = FocusTaskPlan(
  focusMinutes: 25,
  shortBreakMinutes: 5,
  longBreakMinutes: 20,
  longBreakEvery: 2,
);
