import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_completion_unit_of_work.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/application/task_review_queries.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/tasks_cubit.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

import '../../../../support/tasks_test_support.dart';

void main() {
  late TasksTestClock clock;
  late _WatchTaskRepository repository;
  late _MemoryAwardLedger awardLedger;
  late TasksCubit cubit;

  setUp(() {
    clock = TasksTestClock();
    repository = _WatchTaskRepository();
    awardLedger = _MemoryAwardLedger();
    final ids = TasksTestIds();
    const session = _Session(kTasksTestAccountA);
    final commands = TaskCommands(
      repository: repository,
      session: session,
      nowUtc: clock.utcNow,
      localDate: clock.localDate,
      nextTaskId: ids.nextTaskId,
      nextOperationId: ids.nextOperationId,
    );
    cubit = TasksCubit(
      repository: repository,
      commands: commands,
      completionService: TaskCompletionService(
        repository: repository,
        unitOfWork: _MemoryCompletionUnitOfWork(repository, awardLedger),
        session: session,
        nowUtc: clock.utcNow,
        nextOperationId: ids.nextOperationId,
      ),
      awardLedger: awardLedger,
      localDate: clock.localDate,
      nowUtc: clock.utcNow,
    );
  });

  tearDown(() async {
    await cubit.close();
    await repository.close();
    await awardLedger.close();
  });

  test(
    'repository observation is the single source for local updates',
    () async {
      await cubit.load(kTasksTestAccountA);
      final first = _task(id: 'task-1', title: 'First');
      repository.replace(<Task>[first]);
      await _nextEvent();

      expect((cubit.state as TasksReady).allTasks, <Task>[first]);

      final second = _task(id: 'task-2', title: 'Second');
      repository.replace(<Task>[first, second]);
      await _nextEvent();

      final state = cubit.state as TasksReady;
      expect(state.allTasks.map((task) => task.id), <String>[
        'task-1',
        'task-2',
      ]);
      expect(state.visibleTasks.map((task) => task.id).toSet(), hasLength(2));
    },
  );

  test(
    'Cubit create command becomes visible through repository observation',
    () async {
      await cubit.load(kTasksTestAccountA);

      await cubit.createTask(const CreateTaskInput(title: 'Created offline'));
      await _nextEvent();

      final state = cubit.state as TasksReady;
      expect(state.visibleTasks.single.title, 'Created offline');
      expect(repository.lastPending?.kind, ChangeKind.create);
    },
  );

  test(
    'Today, All, Completed and Urgent are pure projections of one list',
    () async {
      final today = clock.localDate();
      final tasks = <Task>[
        _task(id: 'today', title: 'Today', scheduledDate: today),
        _task(
          id: 'later',
          title: 'Tomorrow',
          scheduledDate: today.add(const Duration(days: 1)),
          quadrant: EisenhowerQuadrant.urgentNotImportant,
        ),
        _task(
          id: 'earlier',
          title: 'Earlier day',
          scheduledDate: today.subtract(const Duration(days: 3)),
        ),
        _task(
          id: 'completed',
          title: 'Completed',
          scheduledDate: today,
          completedAt: clock.utcNow(),
        ),
      ];
      await cubit.load(kTasksTestAccountA);
      repository.replace(tasks);
      await _nextEvent();

      // Today lists what is scheduled today, open and completed, in order.
      cubit.selectFilter(TaskListFilter.today);
      expect(_visibleIds(cubit), <String>{'today', 'completed'});
      expect(
        (cubit.state as TasksReady).visibleTasks.map((task) => task.id),
        <String>['today', 'completed'],
      );

      cubit.selectFilter(TaskListFilter.all);
      expect(_visibleIds(cubit), <String>{
        'today',
        'later',
        'earlier',
        'completed',
      });

      cubit.selectFilter(TaskListFilter.completed);
      expect(_visibleIds(cubit), <String>{'completed'});

      cubit.selectFilter(TaskListFilter.urgent);
      expect(_visibleIds(cubit), <String>{'today', 'later', 'earlier'});
    },
  );

  test('Urgent shows only open tasks of the two urgent quadrants', () async {
    final today = clock.localDate();
    await cubit.load(kTasksTestAccountA);
    repository.replace(<Task>[
      _task(id: 'ui', title: 'UI', scheduledDate: today),
      _task(
        id: 'uni',
        title: 'UNI',
        scheduledDate: today,
        quadrant: EisenhowerQuadrant.urgentNotImportant,
      ),
      _task(
        id: 'nui',
        title: 'NUI',
        scheduledDate: today,
        quadrant: EisenhowerQuadrant.notUrgentImportant,
      ),
      _task(
        id: 'nuni',
        title: 'NUNI',
        scheduledDate: today,
        quadrant: EisenhowerQuadrant.notUrgentNotImportant,
      ),
      _task(id: 'done', title: 'Done', completedAt: clock.utcNow()),
    ]);
    await _nextEvent();

    cubit.selectFilter(TaskListFilter.urgent);

    expect(_visibleIds(cubit), <String>{'ui', 'uni'});
    expect((cubit.state as TasksReady).urgentCount, 2);
  });

  test('counts follow the day, the quadrant and the category', () async {
    final today = clock.localDate();
    await cubit.load(kTasksTestAccountA);
    repository.replace(<Task>[
      _task(id: 'open', title: 'Open', scheduledDate: today),
      _task(
        id: 'done',
        title: 'Done',
        scheduledDate: today,
        completedAt: clock.utcNow(),
        category: TaskCategory.study,
      ),
      _task(
        id: 'earlier',
        title: 'Earlier',
        scheduledDate: today.subtract(const Duration(days: 2)),
      ),
      _task(
        id: 'deadline',
        title: 'Deadline passed',
        scheduledDate: today,
        category: TaskCategory.study,
      ).copyWith(
        targetDeadline: clock.utcNow().subtract(const Duration(hours: 1)),
        targetDeadlineUtcOffsetMinutes: 0,
      ),
    ]);
    await _nextEvent();

    var state = cubit.state as TasksReady;
    expect(state.today, today);
    expect(state.scheduledTodayCount, 3);
    expect(state.completedTodayCount, 1);
    expect(state.earlierCount, 1);
    expect(state.urgentCount, 3);

    cubit.selectCategory(TaskCategory.study);
    state = cubit.state as TasksReady;
    expect(state.scheduledTodayCount, 2);
    expect(state.completedTodayCount, 1);
    expect(state.earlierCount, 0);
    expect(state.urgentCount, 1);
  });

  test('quick add saves a title with the defaults on the shown day', () async {
    await cubit.load(kTasksTestAccountA);
    repository.replace(const <Task>[]);
    await _nextEvent();

    final result = await cubit.quickAddTask('Call the bank');
    await _nextEvent();

    final saved = result.valueOrNull!;
    expect(saved.title, 'Call the bank');
    expect(saved.scheduledDate, clock.localDate());
    expect(saved.scheduledTime, isNull);
    expect(saved.quadrant, EisenhowerQuadrant.notUrgentImportant);
    expect(saved.category, TaskCategory.other);
    expect(saved.estimatedDurationMinutes, isNull);
    expect(_visibleIds(cubit), <String>{saved.id});
  });

  test('category filter narrows the same canonical identities', () async {
    await cubit.load(kTasksTestAccountA);
    repository.replace(<Task>[
      _task(id: 'work', title: 'Work'),
      _task(id: 'study', title: 'Study', category: TaskCategory.study),
    ]);
    await _nextEvent();

    cubit
      ..selectFilter(TaskListFilter.all)
      ..selectCategory(TaskCategory.study);

    expect(_visibleIds(cubit), <String>{'study'});
    expect((cubit.state as TasksReady).allTasks, hasLength(2));
  });

  test('checklist actions and review filters reuse canonical Tasks', () async {
    await cubit.load(kTasksTestAccountA);
    repository.replace(<Task>[
      _task(
        id: 'overdue',
        title: 'Overdue',
        scheduledDate: clock.localDate().subtract(const Duration(days: 1)),
      ),
      _task(id: 'history', title: 'History', completedAt: clock.utcNow()),
    ]);
    await _nextEvent();

    final added = await cubit.addChecklistItem(
      taskId: 'overdue',
      text: 'First step',
    );
    await _nextEvent();
    final stepId = added.valueOrNull!.checklistItems.single.id;
    await cubit.setChecklistItemCompleted(
      taskId: 'overdue',
      itemId: stepId,
      completed: true,
    );
    await _nextEvent();

    cubit.selectFilter(TaskListFilter.urgent);
    expect(_visibleIds(cubit), <String>{'overdue'});
    expect(
      (cubit.state as TasksReady)
          .visibleTasks
          .single
          .checklistItems
          .single
          .completed,
      isTrue,
    );

    cubit.selectFilter(TaskListFilter.completed);
    expect(_visibleIds(cubit), <String>{'history'});
  });

  testWidgets('overdue projection refreshes when a deadline passes today', (
    tester,
  ) async {
    clock.setUtc(DateTime.now().toUtc());
    final deadline = clock.utcNow().add(const Duration(seconds: 2));
    await cubit.load(kTasksTestAccountA);
    repository.replace(<Task>[
      _task(
        id: 'deadline-today',
        title: 'Due soon',
        scheduledDate: clock.localDate(),
      ).copyWith(targetDeadline: deadline, targetDeadlineUtcOffsetMinutes: 0),
    ]);
    await tester.pump();
    expect(_overdueIds(cubit), isEmpty);

    clock.advance(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    expect(_overdueIds(cubit), <String>{'deadline-today'});
    cubit.pause();

    final laterDeadline = clock.utcNow().add(const Duration(seconds: 2));
    repository.replace(<Task>[
      _task(
        id: 'while-paused',
        title: 'Due in background',
        scheduledDate: clock.localDate(),
      ).copyWith(
        targetDeadline: laterDeadline,
        targetDeadlineUtcOffsetMinutes: 0,
      ),
    ]);
    await tester.pump();
    expect(_overdueIds(cubit), isEmpty);
    clock.advance(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    expect(_overdueIds(cubit), isEmpty);
    cubit.resume();
    expect(_overdueIds(cubit), <String>{'while-paused'});
    cubit.pause();
  });

  test(
    'repository read error exposes retry and a later load can recover',
    () async {
      repository.failNextWatch = true;

      await cubit.load(kTasksTestAccountA);
      await _nextEvent();
      expect(cubit.state, isA<TasksFailure>());

      await cubit.load(kTasksTestAccountA);
      repository.replace(<Task>[_task(id: 'recovered', title: 'Recovered')]);
      await _nextEvent();
      expect(_visibleIds(cubit), <String>{'recovered'});
    },
  );

  test('stored conflict stream updates the ready projection', () async {
    await cubit.load(kTasksTestAccountA);
    repository.replace(<Task>[_task(id: 'task-1', title: 'Active')]);
    await _nextEvent();

    repository.replaceConflicts(const <TaskConflictRecord>[
      TaskConflictRecord(
        id: 'conflict-1',
        taskId: 'task-1',
        activeTitle: 'Active',
        retainedTitle: 'Older',
      ),
    ]);
    await _nextEvent();

    expect((cubit.state as TasksReady).conflicts.single.retainedTitle, 'Older');
  });

  test(
    'complete and reopen preserve checklist state and retain one observed award',
    () async {
      final incompleteStep = ChecklistItem(
        id: 'step-1',
        text: 'Still open',
        completed: false,
        order: 0,
      );
      final task = _task(
        id: 'completion',
        title: 'Complete me',
      ).copyWith(checklistItems: <ChecklistItem>[incompleteStep]);
      await cubit.load(kTasksTestAccountA);
      repository.replace(<Task>[task]);
      await _nextEvent();

      final completed = await cubit.completeTask(task.id);
      await _nextEvent();

      expect(completed.failureOrNull, isNull);
      var state = cubit.state as TasksReady;
      expect(state.allTasks.single.isCompleted, isTrue);
      expect(state.allTasks.single.checklistItems, <ChecklistItem>[
        incompleteStep,
      ]);
      expect(state.taskCompletionAwards, hasLength(1));
      expect(state.awardForTask(task.id)?.amount, 20);
      expect(state.earnedTaskXp, 20);

      final reopened = await cubit.reopenTask(task.id);
      await _nextEvent();

      expect(reopened.failureOrNull, isNull);
      state = cubit.state as TasksReady;
      expect(state.allTasks.single.isCompleted, isFalse);
      expect(state.allTasks.single.checklistItems, <ChecklistItem>[
        incompleteStep,
      ]);
      expect(state.taskCompletionAwards, hasLength(1));
      expect(state.earnedTaskXp, 20);
    },
  );

  test('earned XP changes only when the shared award query emits', () async {
    awardLedger.publishInserts = false;
    final task = _task(id: 'query-owned-xp', title: 'Query owned XP');
    await cubit.load(kTasksTestAccountA);
    repository.replace(<Task>[task]);
    await _nextEvent();

    final result = await cubit.completeTask(task.id);
    await _nextEvent();

    expect(result.failureOrNull, isNull);
    expect((cubit.state as TasksReady).allTasks.single.isCompleted, isTrue);
    expect((cubit.state as TasksReady).earnedTaskXp, 0);

    awardLedger.publish(kTasksTestAccountA);
    await _nextEvent();

    expect((cubit.state as TasksReady).earnedTaskXp, 20);
  });

  test('matrix groups open Tasks once under their current quadrant', () async {
    await cubit.load(kTasksTestAccountA);
    repository.replace(<Task>[
      _task(id: 'one', title: 'One'),
      _task(
        id: 'two',
        title: 'Two',
        quadrant: EisenhowerQuadrant.notUrgentImportant,
      ),
      _task(id: 'done', title: 'Done', completedAt: clock.utcNow()),
    ]);
    await _nextEvent();

    final state = cubit.state as TasksReady;
    final matrixIds = state.matrix.values
        .expand((tasks) => tasks)
        .map((task) => task.id);
    expect(matrixIds.toSet(), <String>{'one', 'two'});
    expect(matrixIds.length, matrixIds.toSet().length);
  });

  test('sync failure and visible conflict do not replace local Tasks', () {
    final task = _task(id: 'local', title: 'Local remains available');
    final ready = TasksReady(
      allTasks: <Task>[task],
      visibleTasks: <Task>[task],
      matrix: <EisenhowerQuadrant, List<Task>>{
        task.quadrant: <Task>[task],
      },
      filter: TaskListFilter.all,
      today: DateTime(2026, 10, 8),
      nowUtc: DateTime.utc(2026, 10, 8, 9),
    );

    final degraded = ready.copyWith(
      syncStatus: TasksSyncStatus.recoverableFailure,
      conflicts: const <TaskConflictView>[
        TaskConflictView(
          conflictId: 'conflict-1',
          taskId: 'local',
          activeTitle: 'Local remains available',
          retainedTitle: 'Remote candidate',
        ),
      ],
    );

    expect(degraded.visibleTasks, <Task>[task]);
    expect(degraded.syncStatus, TasksSyncStatus.recoverableFailure);
    expect(degraded.conflicts.single.taskId, 'local');
  });
}

/// Ids the Today overdue rule finds at the state's own instant: the cubit
/// reprojects (and so moves that instant) when a deadline passes.
Set<String> _overdueIds(TasksCubit cubit) {
  final state = cubit.state as TasksReady;
  return TaskReviewQueries.overdue(
    state.allTasks,
    localDate: state.today,
    nowUtc: state.nowUtc,
  ).map((task) => task.id).toSet();
}

Set<String> _visibleIds(TasksCubit cubit) =>
    (cubit.state as TasksReady).visibleTasks.map((task) => task.id).toSet();

Future<void> _nextEvent() => Future<void>.delayed(Duration.zero);

Task _task({
  required String id,
  required String title,
  DateTime? scheduledDate,
  TaskCategory category = TaskCategory.work,
  EisenhowerQuadrant quadrant = EisenhowerQuadrant.urgentImportant,
  DateTime? completedAt,
}) => Task.create(
  id: id,
  accountId: kTasksTestAccountA,
  title: title,
  scheduledDate: scheduledDate ?? DateTime(2026, 10, 8),
  category: category,
  quadrant: quadrant,
  completedAt: completedAt,
  createdAt: DateTime.utc(2026, 10, 8, 9),
);

final class _Session implements CloudSessionPort {
  const _Session(this.accountId);

  final String accountId;

  @override
  Future<AppResult<void>> initialize() async => AppResult<void>.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult<CloudSyncContext>.success(
        CloudSyncContext(accountId: accountId),
      );

  @override
  Stream<CloudSessionSnapshot> observeSession() =>
      Stream<CloudSessionSnapshot>.value(
        CloudSessionSnapshot(
          status: CloudSessionStatus.signedIn,
          accountId: accountId,
        ),
      );
}

final class _WatchTaskRepository implements TaskRepository {
  @override
  Stream<List<TaskConflictRecord>> watchConflicts(String accountId) =>
      _conflictController.stream;
  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) => action();
  final StreamController<List<Task>> _controller =
      StreamController<List<Task>>.broadcast(sync: true);
  final StreamController<List<TaskConflictRecord>> _conflictController =
      StreamController<List<TaskConflictRecord>>.broadcast(sync: true);
  final Map<String, Task> _tasks = <String, Task>{};
  TaskWriteRequest? lastPending;
  bool failNextWatch = false;

  void replaceConflicts(List<TaskConflictRecord> conflicts) =>
      _conflictController.add(conflicts);

  void replace(List<Task> tasks) {
    _tasks
      ..clear()
      ..addEntries(
        tasks.map((task) => MapEntry('${task.accountId}/${task.id}', task)),
      );
    _controller.add(List<Task>.unmodifiable(tasks));
  }

  Future<void> close() async {
    await _controller.close();
    await _conflictController.close();
  }

  @override
  Future<AppResult<void>> applyInboundTask(Task task) async {
    _tasks['${task.accountId}/${task.id}'] = task;
    replace(_tasks.values.toList());
    return AppResult<void>.success(null);
  }

  @override
  Future<AppResult<void>> commitTask(TaskWriteRequest request) async {
    final task = request.task;
    lastPending = request;
    _tasks['${task.accountId}/${task.id}'] = task;
    _controller.add(
      _tasks.values.where((item) => item.accountId == task.accountId).toList(),
    );
    return AppResult<void>.success(null);
  }

  @override
  Future<AppResult<bool>> hasPendingChange({
    required String accountId,
    required String taskId,
  }) async => AppResult<bool>.success(false);

  @override
  Future<AppResult<Task?>> readTask({
    required String accountId,
    required String taskId,
  }) async => AppResult<Task?>.success(_tasks['$accountId/$taskId']);

  @override
  Stream<List<Task>> watchTasks(String accountId) {
    if (failNextWatch) {
      failNextWatch = false;
      return Stream<List<Task>>.error(StateError('read failed'));
    }
    return _controller.stream;
  }
}

final class _MemoryCompletionUnitOfWork implements TaskCompletionUnitOfWork {
  _MemoryCompletionUnitOfWork(this.repository, this.awardLedger);

  final _WatchTaskRepository repository;
  final _MemoryAwardLedger awardLedger;

  @override
  Future<AppResult<void>> commit(TaskCompletionCommit request) async {
    final award = request.firstAward;
    if (award != null) {
      final awardResult = await awardLedger.insertOnce(award);
      if (awardResult.failureOrNull != null) {
        return AppResult<void>.failure(awardResult.failureOrNull!);
      }
    }
    return repository.commitTask(
      TaskWriteRequest(
        task: request.task,
        operationId: request.operationId,
        kind: ChangeKind.update,
        queuedAt: request.queuedAt,
      ),
    );
  }
}

final class _MemoryAwardLedger implements AwardLedgerPort {
  final Map<String, TaskCompletionAward> _awards =
      <String, TaskCompletionAward>{};
  final StreamController<List<TaskCompletionAward>> _controller =
      StreamController<List<TaskCompletionAward>>.broadcast(sync: true);
  bool publishInserts = true;

  Future<void> close() => _controller.close();

  void publish(String accountId) {
    _controller.add(
      _awards.values
          .where((award) => award.accountId == accountId)
          .toList(growable: false),
    );
  }

  @override
  Future<AppResult<AwardInsertOutcome>> insertOnce(
    TaskCompletionAward award,
  ) async {
    final previous = _awards.putIfAbsent(award.uniqueKey, () => award);
    if (publishInserts) publish(award.accountId);
    return AppResult<AwardInsertOutcome>.success(
      identical(previous, award)
          ? AwardInsertOutcome.inserted
          : AwardInsertOutcome.alreadyExists,
    );
  }

  @override
  Future<AppResult<void>> applyRemoteAward(TaskCompletionAward award) async {
    _awards[award.uniqueKey] = award;
    publish(award.accountId);
    return AppResult<void>.success(null);
  }

  @override
  Future<AppResult<TaskCompletionAward?>> readAward({
    required String accountId,
    required String source,
    required String sourceId,
  }) async => AppResult<TaskCompletionAward?>.success(
    _awards['$accountId/$source/$sourceId'],
  );

  @override
  Stream<List<TaskCompletionAward>> watchAwards(String accountId) =>
      Stream<List<TaskCompletionAward>>.multi((controller) {
        controller.add(
          _awards.values
              .where((award) => award.accountId == accountId)
              .toList(growable: false),
        );
        final subscription = _controller.stream.listen(controller.add);
        controller.onCancel = subscription.cancel;
      });
}
