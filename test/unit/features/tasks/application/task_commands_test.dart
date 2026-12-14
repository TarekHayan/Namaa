import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';

import '../../../../support/tasks_test_support.dart';

void main() {
  late TasksTestClock clock;
  late TasksTestIds ids;
  late _MemoryTaskRepository repository;
  late _SignedInSession session;
  late TaskCommands commands;

  setUp(() {
    clock = TasksTestClock();
    ids = TasksTestIds();
    repository = _MemoryTaskRepository();
    session = _SignedInSession(kTasksTestAccountA);
    commands = TaskCommands(
      repository: repository,
      session: session,
      nowUtc: clock.utcNow,
      localDate: clock.localDate,
      nextTaskId: ids.nextTaskId,
      nextOperationId: ids.nextOperationId,
    );
  });

  group('task focus plan commands (010, 2026-12-13)', () {
    final plan = TaskFocusPlan(
      focusMinutes: 25,
      shortBreakMinutes: 5,
      longBreakMinutes: 15,
    );

    Future<Task> createWith({int? duration, TaskFocusPlan? focusPlan}) async {
      final result = await commands.createTask(
        CreateTaskInput(
          title: 'Plan me',
          estimatedDurationMinutes: duration,
          focusPlan: focusPlan,
        ),
      );
      return result.valueOrNull!;
    }

    test('create keeps a plan that fits the duration', () async {
      final task = await createWith(duration: 120, focusPlan: plan);
      expect(task.focusPlan, plan);
      expect(repository.commits.single.task.focusPlan, plan);
    });

    test('create rejects a plan without a duration', () async {
      final result = await commands.createTask(
        CreateTaskInput(title: 'Plan me', focusPlan: plan),
      );
      expect(result.failureOrNull, isNotNull);
      expect(repository.commits, isEmpty);
    });

    test('create rejects a focus length above the duration', () async {
      final result = await commands.createTask(
        CreateTaskInput(
          title: 'Plan me',
          estimatedDurationMinutes: 20,
          focusPlan: plan,
        ),
      );
      expect(result.failureOrNull, isNotNull);
      expect(repository.commits, isEmpty);
    });

    test('create accepts focus length equal to the duration', () async {
      final task = await createWith(duration: 25, focusPlan: plan);
      expect(task.focusPlan, plan);
    });

    test('edit sets a plan against the new duration', () async {
      final created = await createWith(duration: 30);
      clock.advance(const Duration(minutes: 1));
      final tooLong = await commands.editTask(
        EditTaskInput(
          taskId: created.id,
          estimatedDurationMinutes: 20,
          focusPlan: plan,
        ),
      );
      expect(tooLong.failureOrNull, isNotNull);

      clock.advance(const Duration(minutes: 1));
      final ok = await commands.editTask(
        EditTaskInput(taskId: created.id, focusPlan: plan),
      );
      expect(ok.valueOrNull?.focusPlan, plan);
    });

    test('lowering the duration clamps the focus length', () async {
      final created = await createWith(duration: 120, focusPlan: plan);
      clock.advance(const Duration(minutes: 1));
      final edited = await commands.editTask(
        EditTaskInput(taskId: created.id, estimatedDurationMinutes: 20),
      );
      expect(edited.valueOrNull?.focusPlan?.focusMinutes, 20);
      expect(edited.valueOrNull?.focusPlan?.shortBreakMinutes, 5);
      expect(edited.valueOrNull?.estimatedDurationMinutes, 20);
    });

    test('clearing the duration removes the plan', () async {
      final created = await createWith(duration: 120, focusPlan: plan);
      clock.advance(const Duration(minutes: 1));
      final edited = await commands.editTask(
        EditTaskInput(taskId: created.id, clearEstimatedDuration: true),
      );
      expect(edited.valueOrNull?.focusPlan, isNull);
    });

    test(
      'an edit that leaves the duration keeps the plan; clear removes it',
      () async {
        final created = await createWith(duration: 120, focusPlan: plan);
        clock.advance(const Duration(minutes: 1));
        final renamed = await commands.editTask(
          EditTaskInput(taskId: created.id, title: 'Renamed'),
        );
        expect(renamed.valueOrNull?.focusPlan, plan);
        clock.advance(const Duration(minutes: 1));
        final cleared = await commands.editTask(
          EditTaskInput(taskId: created.id, clearFocusPlan: true),
        );
        expect(cleared.valueOrNull?.focusPlan, isNull);
        expect(cleared.valueOrNull?.estimatedDurationMinutes, 120);
      },
    );
  });

  group('clearing the date (011)', () {
    Task placed({DateTime? date, DateTime? time}) => Task.create(
      id: 'placed',
      accountId: kTasksTestAccountA,
      title: 'In a project',
      scheduledDate: date,
      scheduledTime: time,
      placement: const TaskPlacement(projectId: 'p1', sortKey: 1),
      createdAt: clock.utcNow(),
    );

    test('a project task loses its date and its time of day', () async {
      repository.seed(
        placed(date: DateTime(2026, 10, 8), time: DateTime(2026, 10, 8, 9)),
      );
      clock.advance(const Duration(minutes: 1));
      final result = await commands.editTask(
        const EditTaskInput(taskId: 'placed', clearScheduledDate: true),
      );
      final task = result.valueOrNull!;
      expect(task.scheduledDate, isNull);
      expect(task.scheduledTime, isNull);
      expect(task.placement, isNotNull);
      expect(repository.commits.single.task.scheduledDate, isNull);
    });

    test('a task without a date can be given one again', () async {
      repository.seed(placed());
      clock.advance(const Duration(minutes: 1));
      final result = await commands.editTask(
        EditTaskInput(taskId: 'placed', scheduledDate: DateTime(2026, 11, 2)),
      );
      expect(result.valueOrNull?.scheduledDate, DateTime(2026, 11, 2));
    });

    test('clearing a date that is already empty is fine', () async {
      repository.seed(placed());
      clock.advance(const Duration(minutes: 1));
      final result = await commands.editTask(
        const EditTaskInput(taskId: 'placed', clearScheduledDate: true),
      );
      expect(result.valueOrNull?.scheduledDate, isNull);
    });

    test('a standalone task can never lose its date', () async {
      final created = (await commands.createTask(
        const CreateTaskInput(title: 'Alone'),
      )).valueOrNull!;
      clock.advance(const Duration(minutes: 1));
      final result = await commands.editTask(
        EditTaskInput(taskId: created.id, clearScheduledDate: true),
      );
      expect(result.failureOrNull, isNotNull);
      expect(repository.commits, hasLength(1));
      expect(
        (await commands.editTask(
          EditTaskInput(taskId: created.id, title: 'x'),
        )).valueOrNull?.scheduledDate,
        isNotNull,
      );
    });

    test('clearing and setting a date in one edit is refused', () async {
      repository.seed(placed(date: DateTime(2026, 10, 8)));
      clock.advance(const Duration(minutes: 1));
      final result = await commands.editTask(
        EditTaskInput(
          taskId: 'placed',
          clearScheduledDate: true,
          scheduledDate: DateTime(2026, 11, 2),
        ),
      );
      expect(result.failureOrNull, isNotNull);
    });
  });

  group('account-scoped Task commands', () {
    test(
      'create applies defaults locally and queues one account change',
      () async {
        final result = await commands.createTask(
          const CreateTaskInput(title: '  Review architecture  '),
        );

        final task = result.valueOrNull!;
        expect(task.accountId, kTasksTestAccountA);
        expect(task.id, '00000000-0000-4000-8000-000000000001');
        expect(task.title, 'Review architecture');
        expect(task.scheduledDate, clock.localDate());
        expect(repository.commits, hasLength(1));
        expect(repository.commits.single.task, same(task));
        expect(repository.commits.single.task.accountId, kTasksTestAccountA);
        expect(
          repository.commits.single.operationId,
          'tasks-test-operation-0001',
        );
        expect(repository.commits.single.kind, ChangeKind.create);
      },
    );

    test('edit preserves identity and queues an update', () async {
      final original = _task(
        id: kTasksTestTaskId,
        accountId: kTasksTestAccountA,
      );
      repository.seed(original);
      clock.advance(const Duration(minutes: 5));

      final result = await commands.editTask(
        const EditTaskInput(
          taskId: kTasksTestTaskId,
          title: 'Updated task',
          description: 'Same aggregate identity',
        ),
      );

      final edited = result.valueOrNull!;
      expect(edited.id, original.id);
      expect(edited.accountId, original.accountId);
      expect(edited.title, 'Updated task');
      expect(edited.description, 'Same aggregate identity');
      expect(edited.updatedAt, clock.utcNow());
      expect(repository.commits.single.kind, ChangeKind.update);
    });

    test('move changes the same Task quadrant in one update', () async {
      repository.seed(
        _task(id: kTasksTestTaskId, accountId: kTasksTestAccountA),
      );

      final result = await commands.moveTask(
        taskId: kTasksTestTaskId,
        quadrant: EisenhowerQuadrant.notUrgentImportant,
      );

      expect(result.valueOrNull!.id, kTasksTestTaskId);
      expect(
        result.valueOrNull!.quadrant,
        EisenhowerQuadrant.notUrgentImportant,
      );
      expect(repository.commits.single.kind, ChangeKind.update);
    });

    test(
      'delete writes a versioned tombstone rather than removing identity',
      () async {
        repository.seed(
          _task(id: kTasksTestTaskId, accountId: kTasksTestAccountA),
        );
        clock.advance(const Duration(minutes: 10));

        final result = await commands.deleteTask(kTasksTestTaskId);

        expect(result.failureOrNull, isNull);
        expect(repository.commits.single.task.id, kTasksTestTaskId);
        expect(repository.commits.single.task.deletedAt, clock.utcNow());
        expect(repository.commits.single.kind, ChangeKind.delete);
      },
    );
  });

  group('validation and ownership failures', () {
    test(
      'blank title returns a localized validation key and writes nothing',
      () async {
        final result = await commands.createTask(
          const CreateTaskInput(title: '  \n '),
        );

        expect(
          result.failureOrNull?.messageKey,
          'tasks.validation.title_required',
        );
        expect(repository.commits, isEmpty);
      },
    );

    test(
      'missing Task returns a localized failure and writes nothing',
      () async {
        final result = await commands.editTask(
          const EditTaskInput(taskId: 'missing-task', title: 'No task'),
        );

        expect(result.failureOrNull?.messageKey, 'tasks.error.not_found');
        expect(repository.commits, isEmpty);
      },
    );

    test('foreign-account Task is not exposed or written', () async {
      repository.seed(
        _task(id: kTasksTestTaskId, accountId: kTasksTestAccountB),
      );

      final result = await commands.deleteTask(kTasksTestTaskId);

      expect(result.failureOrNull?.messageKey, 'tasks.error.not_found');
      expect(repository.commits, isEmpty);
    });

    test('deleted Task cannot be edited or queued again', () async {
      repository.seed(
        _task(
          id: kTasksTestTaskId,
          accountId: kTasksTestAccountA,
        ).markDeleted(clock.utcNow()),
      );

      final result = await commands.moveTask(
        taskId: kTasksTestTaskId,
        quadrant: EisenhowerQuadrant.urgentNotImportant,
      );

      expect(result.failureOrNull?.messageKey, 'tasks.error.not_found');
      expect(repository.commits, isEmpty);
    });

    test(
      'signed-out command fails before reading or writing Task data',
      () async {
        session.accountId = null;

        final result = await commands.createTask(
          const CreateTaskInput(title: 'Must not persist'),
        );

        expect(result.failureOrNull?.messageKey, 'tasks.auth.sign_in_required');
        expect(repository.reads, isEmpty);
        expect(repository.commits, isEmpty);
      },
    );

    test(
      'stale editor account cannot create under a newly active account',
      () async {
        session.accountId = kTasksTestAccountB;

        final result = await commands.createTask(
          const CreateTaskInput(title: 'Wrong owner'),
          expectedAccountId: kTasksTestAccountA,
        );

        expect(result.failureOrNull?.messageKey, 'tasks.auth.sign_in_required');
        expect(repository.commits, isEmpty);
      },
    );

    test(
      'account switch after Task read blocks the pending edit write',
      () async {
        repository.seed(
          _task(id: kTasksTestTaskId, accountId: kTasksTestAccountA),
        );
        repository.afterRead = () => session.accountId = kTasksTestAccountB;

        final result = await commands.editTask(
          const EditTaskInput(taskId: kTasksTestTaskId, title: 'Must not save'),
          expectedAccountId: kTasksTestAccountA,
        );

        expect(result.failureOrNull?.messageKey, 'tasks.auth.sign_in_required');
        expect(repository.commits, isEmpty);
      },
    );
  });

  group('save with checklist (one local write)', () {
    Task seeded() {
      final task = _task(id: kTasksTestTaskId, accountId: kTasksTestAccountA)
          .copyWith(
            checklistItems: const <ChecklistItem>[
              ChecklistItem(
                id: 'keep',
                text: 'Keep',
                completed: false,
                order: 0,
              ),
              ChecklistItem(
                id: 'drop',
                text: 'Drop',
                completed: false,
                order: 1,
              ),
              ChecklistItem(
                id: 'edit',
                text: 'Old',
                completed: false,
                order: 2,
              ),
            ],
          );
      repository.seed(task);
      return task;
    }

    test('edit writes fields and the whole checklist diff once', () async {
      seeded();
      clock.advance(const Duration(minutes: 5));

      final result = await commands.editTaskWithChecklist(
        const EditTaskInput(taskId: kTasksTestTaskId, title: 'Renamed'),
        const <ChecklistStepInput>[
          ChecklistStepInput(id: 'keep', text: 'Keep', completed: true),
          ChecklistStepInput(id: 'edit', text: 'New text'),
          ChecklistStepInput(text: 'Added', completed: true),
        ],
      );

      final saved = result.valueOrNull!;
      expect(repository.commits, hasLength(1));
      expect(repository.commits.single.kind, ChangeKind.update);
      expect(saved.title, 'Renamed');
      expect(saved.checklistItems.map((item) => item.id).first, 'keep');
      expect(saved.checklistItems.any((item) => item.id == 'drop'), isFalse);
      final byText = {for (final i in saved.checklistItems) i.text: i};
      expect(byText['Keep']!.completed, isTrue);
      expect(byText['New text']!.id, 'edit');
      expect(byText['Added']!.completed, isTrue);
      expect(byText['Added']!.order, 3);
      expect(saved.updatedAt, clock.utcNow());
    });

    test('an unknown step id writes nothing', () async {
      seeded();
      clock.advance(const Duration(minutes: 5));

      final result = await commands.editTaskWithChecklist(
        const EditTaskInput(taskId: kTasksTestTaskId, title: 'Renamed'),
        const <ChecklistStepInput>[
          ChecklistStepInput(id: 'ghost', text: 'Nope'),
        ],
      );

      expect(result.failureOrNull, isNotNull);
      expect(repository.commits, isEmpty);
    });

    test('a blank step text writes nothing', () async {
      seeded();

      final result = await commands.editTaskWithChecklist(
        const EditTaskInput(taskId: kTasksTestTaskId, title: 'Renamed'),
        const <ChecklistStepInput>[ChecklistStepInput(text: '  ')],
      );

      expect(result.failureOrNull, isNotNull);
      expect(repository.commits, isEmpty);
    });

    test('create writes the task and its steps as one create', () async {
      final result = await commands.createTaskWithChecklist(
        const CreateTaskInput(title: 'With steps'),
        const <ChecklistStepInput>[
          ChecklistStepInput(text: 'One'),
          ChecklistStepInput(text: 'Two', completed: true),
        ],
      );

      final saved = result.valueOrNull!;
      expect(repository.commits, hasLength(1));
      expect(repository.commits.single.kind, ChangeKind.create);
      expect(saved.checklistItems.map((item) => item.text), <String>[
        'One',
        'Two',
      ]);
      expect(saved.checklistItems.map((item) => item.completed), <bool>[
        false,
        true,
      ]);
      expect(saved.estimatedDurationMinutes, isNull);
    });
  });

  test('a kept time of day follows an edited date', () async {
    repository.seed(
      _task(
        id: kTasksTestTaskId,
        accountId: kTasksTestAccountA,
      ).copyWith(scheduledTime: DateTime(2026, 10, 8, 9, 30)),
    );
    clock.advance(const Duration(minutes: 5));

    final result = await commands.editTask(
      EditTaskInput(
        taskId: kTasksTestTaskId,
        scheduledDate: DateTime(2026, 10, 12),
      ),
    );

    expect(result.valueOrNull!.scheduledTime, DateTime(2026, 10, 12, 9, 30));
  });

  test('a cleared time stays cleared when the date changes', () async {
    repository.seed(
      _task(
        id: kTasksTestTaskId,
        accountId: kTasksTestAccountA,
      ).copyWith(scheduledTime: DateTime(2026, 10, 8, 9, 30)),
    );
    clock.advance(const Duration(minutes: 5));

    final result = await commands.editTask(
      EditTaskInput(
        taskId: kTasksTestTaskId,
        scheduledDate: DateTime(2026, 10, 12),
        clearScheduledTime: true,
      ),
    );

    expect(result.valueOrNull!.scheduledTime, isNull);
  });

  group('the deadline must be after the start', () {
    test(
      'create rejects a deadline before the start and writes nothing',
      () async {
        final result = await commands.createTask(
          CreateTaskInput(
            title: 'Report',
            scheduledDate: DateTime(2026, 10, 8),
            scheduledTime: DateTime(2026, 10, 8, 10),
            targetDeadline: DateTime(2026, 10, 8, 9),
            targetDeadlineUtcOffsetMinutes: 0,
          ),
        );

        expect(result.failureOrNull, isNotNull);
        expect(
          result.failureOrNull!.messageKey,
          'tasks.validation.invalid_value',
        );
        expect(repository.commits, isEmpty);
      },
    );

    test('create accepts a deadline after the start and any time when the '
        'start has none', () async {
      final after = await commands.createTask(
        CreateTaskInput(
          title: 'Report',
          scheduledDate: DateTime(2026, 10, 8),
          scheduledTime: DateTime(2026, 10, 8, 10),
          targetDeadline: DateTime(2026, 10, 8, 10, 1),
          targetDeadlineUtcOffsetMinutes: 0,
        ),
      );
      final noTime = await commands.createTask(
        CreateTaskInput(
          title: 'Report 2',
          scheduledDate: DateTime(2026, 10, 8),
          targetDeadline: DateTime(2026, 10, 8, 0, 5),
          targetDeadlineUtcOffsetMinutes: 0,
        ),
      );

      expect(after.valueOrNull, isNotNull);
      expect(noTime.valueOrNull, isNotNull);
    });

    test('edit rejects moving the start after the deadline', () async {
      repository.seed(
        _task(
          id: kTasksTestTaskId,
          accountId: kTasksTestAccountA,
        ).copyWith(targetDeadline: DateTime(2026, 10, 9, 12).toUtc()),
      );
      clock.advance(const Duration(minutes: 5));

      final result = await commands.editTask(
        EditTaskInput(
          taskId: kTasksTestTaskId,
          scheduledDate: DateTime(2026, 10, 12),
        ),
      );

      expect(result.failureOrNull, isNotNull);
      expect(repository.commits, isEmpty);
    });

    test(
      'an old task with a bad deadline still loads and takes other edits',
      () async {
        repository.seed(
          _task(id: kTasksTestTaskId, accountId: kTasksTestAccountA).copyWith(
            scheduledTime: DateTime(2026, 10, 8, 10),
            targetDeadline: DateTime(2026, 10, 8, 9).toUtc(),
          ),
        );
        clock.advance(const Duration(minutes: 5));

        final result = await commands.editTask(
          const EditTaskInput(taskId: kTasksTestTaskId, title: 'Renamed'),
        );

        expect(result.valueOrNull!.title, 'Renamed');
      },
    );
  });
}

Task _task({required String id, required String accountId}) => Task.create(
  id: id,
  accountId: accountId,
  title: 'Original task',
  scheduledDate: DateTime(2026, 10, 8),
  createdAt: DateTime.utc(2026, 10, 8, 9),
);

final class _SignedInSession implements CloudSessionPort {
  _SignedInSession(this.accountId);

  String? accountId;

  @override
  Future<AppResult<void>> initialize() async => AppResult<void>.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async {
    final current = accountId;
    if (current == null) {
      return AppResult<CloudSyncContext>.failure(
        taskCommandFailure(
          messageKey: 'tasks.auth.sign_in_required',
          occurredAt: DateTime.utc(2026, 10, 8),
        ),
      );
    }
    return AppResult<CloudSyncContext>.success(
      CloudSyncContext(accountId: current),
    );
  }

  @override
  Stream<CloudSessionSnapshot> observeSession() =>
      Stream<CloudSessionSnapshot>.value(
        CloudSessionSnapshot(
          status: accountId == null
              ? CloudSessionStatus.signedOut
              : CloudSessionStatus.signedIn,
          accountId: accountId,
        ),
      );
}

final class _MemoryTaskRepository implements TaskRepository {
  @override
  Stream<List<TaskConflictRecord>> watchConflicts(String accountId) =>
      Stream<List<TaskConflictRecord>>.value(const []);
  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) => action();
  final Map<String, Task> _tasks = <String, Task>{};
  final List<TaskWriteRequest> commits = <TaskWriteRequest>[];
  final List<(String, String)> reads = <(String, String)>[];
  void Function()? afterRead;

  void seed(Task task) => _tasks['${task.accountId}/${task.id}'] = task;

  @override
  Future<AppResult<void>> applyInboundTask(Task task) async {
    seed(task);
    return AppResult<void>.success(null);
  }

  @override
  Future<AppResult<void>> commitTask(TaskWriteRequest request) async {
    commits.add(request);
    seed(request.task);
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
  }) async {
    reads.add((accountId, taskId));
    afterRead?.call();
    return AppResult<Task?>.success(_tasks['$accountId/$taskId']);
  }

  @override
  Stream<List<Task>> watchProjectTasks(String accountId) =>
      Stream<List<Task>>.value(const <Task>[]);

  @override
  Stream<List<Task>> watchTasks(String accountId) => Stream<List<Task>>.value(
    _tasks.values.where((task) => task.accountId == accountId).toList(),
  );
}
