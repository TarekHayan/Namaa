import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/composition/focus_preview_adapters.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/data/tasks_focus_adapter.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';

import '../../../../support/foundation_test_support.dart';
import '../../../../support/mind_maps_test_support.dart';

/// T052: `FocusTasksPort` and `TasksFocusAdapter` over `TaskRepository`.
void main() {
  late TemporaryDatabasePath temp;
  late FoundationDatabase db;
  late MindMapsTestSession session;
  late DriftTaskRepository repository;
  late TasksFocusAdapter adapter;

  const ownerA = kMindMapsTestAccountA;
  const ownerB = kMindMapsTestAccountB;

  Future<void> saveTask(Task task, {required String opId}) async {
    final res = await repository.commitTask(
      TaskWriteRequest(
        task: task,
        operationId: opId,
        kind: ChangeKind.create,
        queuedAt: task.updatedAt,
      ),
    );
    expect(res.failureOrNull, isNull);
  }

  setUp(() async {
    temp = TemporaryDatabasePath();
    db = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: List<int>.generate(32, (i) => i + 41),
    );
    session = MindMapsTestSession();
    repository = DriftTaskRepository(
      database: db,
      codec: const TaskPayloadCodec(),
    );
    adapter = TasksFocusAdapter(repository: repository, session: session);
  });

  tearDown(() async {
    await session.dispose();
    await db.close();
    temp.dispose();
  });

  group('FocusTasksPort and TasksFocusAdapter boundary', () {
    test('FocusTasksPort exposes only watchOpenTasks and readTask', () {
      final portSource = File(
        'lib/features/focus/application/focus_tasks_port.dart',
      ).readAsStringSync();
      expect(portSource, contains('abstract interface class FocusTasksPort'));
      expect(portSource, isNot(contains('features/tasks/')));

      final portBodyMatch = RegExp(
        r'abstract interface class FocusTasksPort\s*\{([\s\S]*?)\}',
      ).firstMatch(portSource);
      expect(portBodyMatch, isNotNull);
      final statements = portBodyMatch!
          .group(1)!
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty && !line.startsWith('//'))
          .join(' ')
          .split(';')
          .map((stmt) => stmt.trim())
          .where((stmt) => stmt.isNotEmpty)
          .toList();
      final methodNames = [
        for (final stmt in statements)
          RegExp(r'(\w+)\s*\(').firstMatch(stmt)?.group(1),
      ];
      expect(methodNames, ['watchOpenTasks', 'readTask']);
    });

    test('TasksFocusAdapter imports only Tasks application and domain', () {
      final adapterSource = File(
        'lib/features/focus/data/tasks_focus_adapter.dart',
      ).readAsStringSync();
      expect(adapterSource, isNot(contains('features/tasks/data/')));
      expect(adapterSource, isNot(contains('features/tasks/presentation/')));
      expect(adapterSource, contains('features/tasks/application/'));
      expect(adapterSource, contains('features/tasks/domain/'));
    });

    test('FocusTaskOption has value equality across all fields', () {
      final a = FocusTaskOption(
        id: 't1',
        title: 'Write tests',
        scheduledDate: DateTime(2026, 12, 2),
        scheduledTime: DateTime(2026, 12, 2, 10, 30),
        doFirst: true,
      );
      final b = FocusTaskOption(
        id: 't1',
        title: 'Write tests',
        scheduledDate: DateTime(2026, 12, 2),
        scheduledTime: DateTime(2026, 12, 2, 10, 30),
        doFirst: true,
      );
      final c = FocusTaskOption(
        id: 't1',
        title: 'Write tests',
        scheduledDate: DateTime(2026, 12, 2),
        doFirst: false,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });

  group('watchOpenTasks', () {
    test(
      'lists only open non-deleted tasks of owner in Tasks order with fields',
      () async {
        // Insert out of canonical order; DriftTaskRepository orders by
        // (scheduledDate asc, createdAt asc, taskId asc).
        final laterDay = Task.create(
          id: 'task-later',
          accountId: ownerA,
          title: 'Later task',
          scheduledDate: DateTime(2026, 12, 5),
          quadrant: EisenhowerQuadrant.notUrgentImportant,
          createdAt: DateTime.utc(2026, 12, 1, 8),
        );
        final todaySecond = Task.create(
          id: 'task-today-2',
          accountId: ownerA,
          title: 'Today second',
          scheduledDate: DateTime(2026, 12, 2),
          scheduledTime: DateTime(2026, 12, 2, 14, 15),
          quadrant: EisenhowerQuadrant.urgentNotImportant,
          createdAt: DateTime.utc(2026, 12, 1, 9),
        );
        final todayFirst = Task.create(
          id: 'task-today-1',
          accountId: ownerA,
          title: 'Today first',
          scheduledDate: DateTime(2026, 12, 2),
          scheduledTime: DateTime(2026, 12, 2, 9),
          createdAt: DateTime.utc(2026, 12, 1, 7),
        );
        final completed = Task.create(
          id: 'task-completed',
          accountId: ownerA,
          title: 'Already done',
          scheduledDate: DateTime(2026, 12, 2),
          createdAt: DateTime.utc(2026, 12, 1, 6),
        ).complete(DateTime.utc(2026, 12, 1, 10));
        final deleted = Task.create(
          id: 'task-deleted',
          accountId: ownerA,
          title: 'Deleted task',
          scheduledDate: DateTime(2026, 12, 2),
          createdAt: DateTime.utc(2026, 12, 1, 6),
        ).markDeleted(DateTime.utc(2026, 12, 1, 10));
        final foreign = Task.create(
          id: 'task-foreign',
          accountId: ownerB,
          title: 'Owner B task',
          scheduledDate: DateTime(2026, 12, 2),
          createdAt: DateTime.utc(2026, 12, 1, 6),
        );

        await saveTask(laterDay, opId: 'op-1');
        await saveTask(todaySecond, opId: 'op-2');
        await saveTask(todayFirst, opId: 'op-3');
        await saveTask(completed, opId: 'op-4');
        await saveTask(deleted, opId: 'op-5');
        await saveTask(foreign, opId: 'op-6');

        final options = await adapter.watchOpenTasks(ownerA).first;
        expect(options, [
          FocusTaskOption(
            id: 'task-today-1',
            title: 'Today first',
            scheduledDate: DateTime(2026, 12, 2),
            scheduledTime: DateTime(2026, 12, 2, 9),
            doFirst: true,
          ),
          FocusTaskOption(
            id: 'task-today-2',
            title: 'Today second',
            scheduledDate: DateTime(2026, 12, 2),
            scheduledTime: DateTime(2026, 12, 2, 14, 15),
            doFirst: false,
          ),
          FocusTaskOption(
            id: 'task-later',
            title: 'Later task',
            scheduledDate: DateTime(2026, 12, 5),
            doFirst: false,
          ),
        ]);
      },
    );

    test('the task focus plan reaches Focus through the port (T146)', () async {
      await saveTask(
        Task.create(
          id: 'planned',
          accountId: ownerA,
          title: 'Planned',
          scheduledDate: DateTime(2026, 12, 2),
          createdAt: DateTime.utc(2026, 12),
          estimatedDurationMinutes: 120,
          focusPlan: TaskFocusPlan(
            focusMinutes: 25,
            shortBreakMinutes: 5,
            longBreakMinutes: 15,
            longBreakEvery: 3,
          ),
        ),
        opId: 'op-planned',
      );
      final option = (await adapter.readTask(ownerA, 'planned')).valueOrNull!;
      expect(
        option.focusPlan,
        const FocusTaskPlan(
          focusMinutes: 25,
          shortBreakMinutes: 5,
          longBreakMinutes: 15,
          longBreakEvery: 3,
        ),
      );
      expect(option.estimatedMinutes, 120);
    });

    test(
      'the task estimate reaches Focus as estimatedMinutes (T142)',
      () async {
        final controlled = _ControlledTasks(repository);
        final controlledAdapter = TasksFocusAdapter(
          repository: controlled,
          session: session,
        );
        final emitted = <List<FocusTaskOption>>[];
        final sub = controlledAdapter
            .watchOpenTasks(ownerA)
            .listen(emitted.add);
        addTearDown(sub.cancel);
        await pumpEventQueue();

        final day = DateTime(2026, 12, 2);
        final createdAt = DateTime.utc(2026, 12);
        controlled.emit([
          Task.create(
            id: 'with',
            accountId: ownerA,
            title: 'With',
            scheduledDate: day,
            estimatedDurationMinutes: 50,
            createdAt: createdAt,
          ),
          Task.create(
            id: 'without',
            accountId: ownerA,
            title: 'Without',
            scheduledDate: day,
            createdAt: createdAt,
          ),
        ]);
        await pumpEventQueue();

        expect(emitted.single.map((o) => (o.id, o.estimatedMinutes)), [
          ('with', 50),
          ('without', null),
        ]);
      },
    );

    test('only EisenhowerQuadrant.urgentImportant sets doFirst true', () async {
      final controlled = _ControlledTasks(repository);
      final controlledAdapter = TasksFocusAdapter(
        repository: controlled,
        session: session,
      );
      final emitted = <List<FocusTaskOption>>[];
      final sub = controlledAdapter.watchOpenTasks(ownerA).listen(emitted.add);
      addTearDown(sub.cancel);
      await pumpEventQueue();

      final baseDate = DateTime(2026, 12, 2);
      final createdAt = DateTime.utc(2026, 12);
      controlled.emit([
        Task.create(
          id: 'q1',
          accountId: ownerA,
          title: 'Q1',
          scheduledDate: baseDate,
          createdAt: createdAt,
        ),
        Task.create(
          id: 'q2',
          accountId: ownerA,
          title: 'Q2',
          scheduledDate: baseDate,
          quadrant: EisenhowerQuadrant.notUrgentImportant,
          createdAt: createdAt,
        ),
        Task.create(
          id: 'q3',
          accountId: ownerA,
          title: 'Q3',
          scheduledDate: baseDate,
          quadrant: EisenhowerQuadrant.urgentNotImportant,
          createdAt: createdAt,
        ),
        Task.create(
          id: 'q4',
          accountId: ownerA,
          title: 'Q4',
          scheduledDate: baseDate,
          quadrant: EisenhowerQuadrant.notUrgentNotImportant,
          createdAt: createdAt,
        ),
      ]);
      await pumpEventQueue();

      expect(emitted, hasLength(1));
      expect(emitted.single.map((o) => (o.id, o.doFirst)), [
        ('q1', true),
        ('q2', false),
        ('q3', false),
        ('q4', false),
      ]);
    });

    test(
      'returns empty list when owner is not current, on sign-out, and on account switch',
      () async {
        await saveTask(
          Task.create(
            id: 'task-a',
            accountId: ownerA,
            title: 'Owner A open',
            scheduledDate: DateTime(2026, 12, 2),
            createdAt: DateTime.utc(2026, 12),
          ),
          opId: 'op-a',
        );
        await saveTask(
          Task.create(
            id: 'task-b',
            accountId: ownerB,
            title: 'Owner B open',
            scheduledDate: DateTime(2026, 12, 2),
            createdAt: DateTime.utc(2026, 12),
          ),
          opId: 'op-b',
        );

        // Watching a non-current owner emits an empty list.
        expect(await adapter.watchOpenTasks(ownerB).first, isEmpty);

        // Watching current owner emits tasks, then empties on sign-out.
        final controlled = _ControlledTasks(repository);
        final watched = TasksFocusAdapter(
          repository: controlled,
          session: session,
        );
        final emissions = <List<FocusTaskOption>>[];
        final sub = watched.watchOpenTasks(ownerA).listen(emissions.add);
        addTearDown(sub.cancel);
        await pumpEventQueue();

        final taskA = Task.create(
          id: 'task-a',
          accountId: ownerA,
          title: 'Owner A open',
          scheduledDate: DateTime(2026, 12, 2),
          createdAt: DateTime.utc(2026, 12),
        );
        controlled.emit([taskA]);
        await pumpEventQueue();
        expect(emissions, hasLength(1));
        expect(emissions.last.single.id, 'task-a');

        session.signOut();
        await pumpEventQueue();
        expect(emissions.last, isEmpty);

        // Further repository emissions after sign-out are ignored.
        final countOnSignOut = emissions.length;
        controlled.emit([taskA]);
        await pumpEventQueue();
        expect(emissions, hasLength(countOnSignOut));

        // Account switch while watching also emits empty and stops forwarding.
        session.switchTo(ownerA);
        final controlledSwitch = _ControlledTasks(repository);
        final watchedSwitch = TasksFocusAdapter(
          repository: controlledSwitch,
          session: session,
        );
        final emissionsSwitch = <List<FocusTaskOption>>[];
        final subSwitch = watchedSwitch
            .watchOpenTasks(ownerA)
            .listen(emissionsSwitch.add);
        addTearDown(subSwitch.cancel);
        await pumpEventQueue();

        controlledSwitch.emit([taskA]);
        await pumpEventQueue();
        expect(emissionsSwitch.last.single.id, 'task-a');

        session.switchTo(ownerB);
        await pumpEventQueue();
        expect(emissionsSwitch.last, isEmpty);
      },
    );

    test(
      'an older Task list that finishes its session check late is dropped',
      () async {
        final controlled = _ControlledTasks(repository);
        final controlledAdapter = TasksFocusAdapter(
          repository: controlled,
          session: session,
        );
        final first = Task.create(
          id: 'task-1',
          accountId: ownerA,
          title: 'First task',
          scheduledDate: DateTime(2026, 12, 2),
          createdAt: DateTime.utc(2026, 12),
        );
        final second = Task.create(
          id: 'task-2',
          accountId: ownerA,
          title: 'Second task',
          scheduledDate: DateTime(2026, 12, 2),
          createdAt: DateTime.utc(2026, 12, 1, 1),
        );
        final published = <List<FocusTaskOption>>[];
        final sub = controlledAdapter
            .watchOpenTasks(ownerA)
            .listen(published.add);
        addTearDown(sub.cancel);
        await pumpEventQueue();

        final stalled = session.pauseNextLookup();
        controlled.emit([first]);
        await pumpEventQueue();
        controlled.emit([second]);
        await pumpEventQueue();
        stalled.complete();
        await pumpEventQueue();

        expect(published, hasLength(1));
        expect(published.single.single.id, 'task-2');
      },
    );
  });

  group('readTask', () {
    test(
      'returns open and completed tasks, and null for deleted, missing or foreign',
      () async {
        final open = Task.create(
          id: 'open-1',
          accountId: ownerA,
          title: 'Open task',
          scheduledDate: DateTime(2026, 12, 2),
          scheduledTime: DateTime(2026, 12, 2, 11, 30),
          createdAt: DateTime.utc(2026, 12, 1, 8),
        );
        final completed = Task.create(
          id: 'done-1',
          accountId: ownerA,
          title: 'Completed task',
          scheduledDate: DateTime(2026, 12, 3),
          quadrant: EisenhowerQuadrant.notUrgentImportant,
          createdAt: DateTime.utc(2026, 12, 1, 8),
        ).complete(DateTime.utc(2026, 12, 1, 9));
        final deleted = Task.create(
          id: 'del-1',
          accountId: ownerA,
          title: 'Deleted task',
          scheduledDate: DateTime(2026, 12, 2),
          createdAt: DateTime.utc(2026, 12, 1, 8),
        ).markDeleted(DateTime.utc(2026, 12, 1, 9));
        final foreign = Task.create(
          id: 'foreign-1',
          accountId: ownerB,
          title: 'Foreign task',
          scheduledDate: DateTime(2026, 12, 2),
          createdAt: DateTime.utc(2026, 12, 1, 8),
        );

        await saveTask(open, opId: 'op-1');
        await saveTask(completed, opId: 'op-2');
        await saveTask(deleted, opId: 'op-3');
        await saveTask(foreign, opId: 'op-4');

        final openRes = await adapter.readTask(ownerA, 'open-1');
        expect(openRes.failureOrNull, isNull);
        expect(
          openRes.valueOrNull,
          FocusTaskOption(
            id: 'open-1',
            title: 'Open task',
            scheduledDate: DateTime(2026, 12, 2),
            scheduledTime: DateTime(2026, 12, 2, 11, 30),
            doFirst: true,
          ),
        );

        // Completed tasks are still returned (needed for title refresh at completion).
        final doneRes = await adapter.readTask(ownerA, 'done-1');
        expect(doneRes.failureOrNull, isNull);
        expect(
          doneRes.valueOrNull,
          FocusTaskOption(
            id: 'done-1',
            title: 'Completed task',
            scheduledDate: DateTime(2026, 12, 3),
            doFirst: false,
          ),
        );

        for (final id in ['del-1', 'missing-1', 'foreign-1']) {
          final res = await adapter.readTask(ownerA, id);
          expect(res.failureOrNull, isNull, reason: id);
          expect(res.valueOrNull, isNull, reason: id);
        }
      },
    );

    test(
      'returns authorization failure when owner is not current before or after read',
      () async {
        await saveTask(
          Task.create(
            id: 'open-1',
            accountId: ownerA,
            title: 'Open task',
            scheduledDate: DateTime(2026, 12, 2),
            createdAt: DateTime.utc(2026, 12, 1, 8),
          ),
          opId: 'op-1',
        );

        // Different owner requested.
        final wrongOwner = await adapter.readTask(ownerB, 'open-1');
        expect(
          wrongOwner.failureOrNull?.category,
          AppFailureCategory.authorization,
        );

        // Signed out before read.
        session.signOut();
        final signedOut = await adapter.readTask(ownerA, 'open-1');
        expect(
          signedOut.failureOrNull?.category,
          AppFailureCategory.authorization,
        );

        // Owner changes while repository read is in flight.
        session.switchTo(ownerA);
        final controlled = _ControlledTasks(repository);
        final readCompleter = Completer<AppResult<Task?>>();
        controlled.nextRead = readCompleter.future;
        final raceAdapter = TasksFocusAdapter(
          repository: controlled,
          session: session,
        );
        final pending = raceAdapter.readTask(ownerA, 'open-1');
        await pumpEventQueue();
        session.switchTo(ownerB);
        readCompleter.complete(
          await repository.readTask(accountId: ownerA, taskId: 'open-1'),
        );
        final raceResult = await pending;
        expect(
          raceResult.failureOrNull?.category,
          AppFailureCategory.authorization,
        );
      },
    );
  });

  group('FocusPreviewTasks', () {
    test(
      'maps kFocusPreviewAccountId to kTasksPreviewAccountId and hides others',
      () async {
        final previewTask = Task.create(
          id: 'preview-task-1',
          accountId: kTasksPreviewAccountId,
          title: 'Preview task',
          scheduledDate: DateTime(2026, 12, 2),
          createdAt: DateTime.utc(2026, 12),
        );
        await saveTask(previewTask, opId: 'op-preview');

        final previewTasks = FocusPreviewTasks(
          TasksFocusAdapter(
            repository: repository,
            session: const TasksPreviewSession(),
          ),
        );

        final openForFocus = await previewTasks
            .watchOpenTasks(kFocusPreviewAccountId)
            .first;
        expect(openForFocus.single.id, 'preview-task-1');
        expect(
          await previewTasks.watchOpenTasks(kTasksPreviewAccountId).first,
          isEmpty,
        );
        expect(await previewTasks.watchOpenTasks(ownerA).first, isEmpty);

        final readForFocus = await previewTasks.readTask(
          kFocusPreviewAccountId,
          'preview-task-1',
        );
        expect(readForFocus.valueOrNull?.title, 'Preview task');
        final readForOther = await previewTasks.readTask(
          ownerA,
          'preview-task-1',
        );
        expect(readForOther.failureOrNull, isNull);
        expect(readForOther.valueOrNull, isNull);
      },
    );
  });
}

final class _ControlledTasks implements TaskRepository {
  _ControlledTasks(this._inner);

  final TaskRepository _inner;
  final StreamController<List<Task>> _tasks = StreamController<List<Task>>();
  Future<AppResult<Task?>>? nextRead;

  void emit(List<Task> tasks) => _tasks.add(tasks);

  @override
  Stream<List<Task>> watchProjectTasks(String accountId) =>
      Stream<List<Task>>.value(const <Task>[]);

  @override
  Stream<List<Task>> watchTasks(String accountId) => _tasks.stream;

  @override
  Future<AppResult<Task?>> readTask({
    required String accountId,
    required String taskId,
  }) {
    final override = nextRead;
    if (override != null) {
      nextRead = null;
      return override;
    }
    return _inner.readTask(accountId: accountId, taskId: taskId);
  }

  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) => _inner.runInTransaction(action);

  @override
  Stream<List<TaskConflictRecord>> watchConflicts(String accountId) =>
      _inner.watchConflicts(accountId);

  @override
  Future<AppResult<void>> commitTask(TaskWriteRequest request) =>
      _inner.commitTask(request);

  @override
  Future<AppResult<bool>> hasPendingChange({
    required String accountId,
    required String taskId,
  }) => _inner.hasPendingChange(accountId: accountId, taskId: taskId);

  @override
  Future<AppResult<void>> applyInboundTask(Task task) =>
      _inner.applyInboundTask(task);
}
