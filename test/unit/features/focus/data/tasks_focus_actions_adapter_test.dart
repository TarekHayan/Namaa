import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/data/tasks_focus_actions_adapter.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_completion_unit_of_work.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../../../../support/foundation_test_support.dart';
import '../../../../support/mind_maps_test_support.dart';

class _CompletionUnit implements TaskCompletionUnitOfWork {
  final List<Task> committed = [];

  @override
  Future<AppResult<void>> commit(TaskCompletionCommit request) async {
    committed.add(request.task);
    return const AppResult.success(null);
  }
}

/// The two writes Focus makes to a task go through the Tasks use cases.
void main() {
  late TemporaryDatabasePath temp;
  late FoundationDatabase db;
  late MindMapsTestSession session;
  late DriftTaskRepository repository;
  late _CompletionUnit unit;
  late TasksFocusActionsAdapter adapter;

  const owner = kMindMapsTestAccountA;
  const other = kMindMapsTestAccountB;

  Future<void> saveTask(Task task) async {
    final res = await repository.commitTask(
      TaskWriteRequest(
        task: task,
        operationId: 'op-${task.id}',
        kind: ChangeKind.create,
        queuedAt: task.updatedAt,
      ),
    );
    expect(res.failureOrNull, isNull);
  }

  Task task(String id, {int? minutes}) => Task.create(
    id: id,
    accountId: owner,
    title: 'Task $id',
    scheduledDate: DateTime(2026, 12, 14),
    estimatedDurationMinutes: minutes,
    createdAt: DateTime.utc(2026, 12, 13, 8),
  );

  const plan = FocusTaskPlan(
    focusMinutes: 25,
    shortBreakMinutes: 5,
    longBreakMinutes: 15,
    longBreakEvery: 4,
  );

  setUp(() async {
    temp = TemporaryDatabasePath();
    db = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: List<int>.generate(32, (i) => i + 61),
    );
    session = MindMapsTestSession();
    repository = DriftTaskRepository(
      database: db,
      codec: const TaskPayloadCodec(),
    );
    unit = _CompletionUnit();
    adapter = TasksFocusActionsAdapter(
      commands: TaskCommands(repository: repository, session: session),
      completionService: TaskCompletionService(
        repository: repository,
        unitOfWork: unit,
        session: session,
      ),
    );
  });

  tearDown(() async {
    await session.dispose();
    await db.close();
    temp.dispose();
  });

  test('saveFocusPlan stores the plan on a task that has a duration', () async {
    await saveTask(task('t1', minutes: 60));

    final result = await adapter.saveFocusPlan(owner, 't1', plan);

    expect(result.failureOrNull, isNull);
    final saved = (await repository.readTask(
      accountId: owner,
      taskId: 't1',
    )).valueOrNull!;
    expect(saved.focusPlan?.focusMinutes, 25);
    expect(saved.focusPlan?.shortBreakMinutes, 5);
    expect(saved.focusPlan?.longBreakMinutes, 15);
    expect(saved.focusPlan?.longBreakEvery, 4);
  });

  test('saveFocusPlan refuses a focus length above the duration', () async {
    await saveTask(task('t1', minutes: 20));

    final result = await adapter.saveFocusPlan(owner, 't1', plan);

    expect(result.failureOrNull, isNotNull);
    final stored = (await repository.readTask(
      accountId: owner,
      taskId: 't1',
    )).valueOrNull!;
    expect(stored.focusPlan, isNull);
  });

  test('saveFocusPlan refuses a task without a duration', () async {
    await saveTask(task('t1'));

    final result = await adapter.saveFocusPlan(owner, 't1', plan);

    expect(result.failureOrNull, isNotNull);
  });

  test(
    'saveFocusPlan refuses another account and numbers out of range',
    () async {
      await saveTask(task('t1', minutes: 60));

      final foreign = await adapter.saveFocusPlan(other, 't1', plan);
      expect(foreign.failureOrNull, isNotNull);

      final bad = await adapter.saveFocusPlan(
        owner,
        't1',
        const FocusTaskPlan(
          focusMinutes: 25,
          shortBreakMinutes: 5,
          longBreakMinutes: 15,
          longBreakEvery: 1,
        ),
      );
      expect(bad.failureOrNull, isNotNull);
    },
  );

  test(
    'completeTask completes the task through the completion service',
    () async {
      await saveTask(task('t1', minutes: 60));

      final result = await adapter.completeTask(owner, 't1');

      expect(result.failureOrNull, isNull);
      expect(unit.committed.single.id, 't1');
      expect(unit.committed.single.isCompleted, isTrue);
    },
  );

  test('completeTask refuses another account', () async {
    await saveTask(task('t1', minutes: 60));

    final result = await adapter.completeTask(other, 't1');

    expect(result.failureOrNull, isNotNull);
    expect(unit.committed, isEmpty);
  });
}
