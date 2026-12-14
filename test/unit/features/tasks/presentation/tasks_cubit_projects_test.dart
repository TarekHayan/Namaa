import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_completion_unit_of_work.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/tasks_cubit.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';

import '../../../../support/placement_names_fake.dart';
import '../../../../support/tasks_test_support.dart';
import '../../../../support/tasks_widget_harness.dart'
    show FakeAwardLedger, FixedSession;

class _Repository implements TaskRepository {
  final standalone = StreamController<List<Task>>.broadcast(sync: true);
  final project = StreamController<List<Task>>.broadcast(sync: true);

  @override
  Stream<List<Task>> watchTasks(String accountId) => standalone.stream;
  @override
  Stream<List<Task>> watchProjectTasks(String accountId) => project.stream;
  @override
  Stream<List<TaskConflictRecord>> watchConflicts(String accountId) =>
      const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Unit implements TaskCompletionUnitOfWork {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 011 T039: project tasks under the «اليوم» filter and nowhere else.
void main() {
  const owner = kTasksTestAccountA;
  final today = DateTime(2026, 12, 14);
  final nowUtc = DateTime.utc(2026, 12, 14, 12);
  final created = DateTime.utc(2026, 12);
  late _Repository repository;
  late TasksCubit cubit;

  Task projectTask(
    String id, {
    DateTime? date,
    String project = 'p1',
    String? branch,
    bool done = false,
  }) {
    var task = Task.create(
      id: id,
      accountId: owner,
      title: 'project $id',
      scheduledDate: date,
      createdAt: created,
      placement: placementIn(project, branchId: branch),
    );
    if (done) task = task.complete(created.add(const Duration(days: 1)));
    return task;
  }

  Task standalone(String id, DateTime date) => Task.create(
    id: id,
    accountId: owner,
    title: 'solo $id',
    scheduledDate: date,
    createdAt: created,
  );

  Future<void> emit({
    List<Task> solo = const [],
    List<Task> inProjects = const [],
  }) async {
    await cubit.load(owner);
    repository.standalone.add(solo);
    repository.project.add(inProjects);
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() {
    repository = _Repository();
    cubit = TasksCubit(
      repository: repository,
      commands: TaskCommands(
        repository: repository,
        session: const FixedSession(owner),
      ),
      completionService: TaskCompletionService(
        repository: repository,
        unitOfWork: _Unit(),
        session: const FixedSession(owner),
      ),
      awardLedger: FakeAwardLedger(),
      localDate: () => today,
      nowUtc: () => nowUtc,
      projectNames: FakePlacementNames(
        projects: {'p1': 'Alpha'},
        branches: {'b1': 'Design'},
      ),
    );
  });

  tearDown(() => cubit.close());

  TasksReady ready() => cubit.state as TasksReady;

  test('«اليوم» adds dated project tasks due today or late, with names, '
      'and never an undated one', () async {
    await emit(
      solo: [standalone('s', today)],
      inProjects: [
        projectTask('due', date: today, branch: 'b1'),
        projectTask('late', date: DateTime(2026, 12, 10)),
        projectTask('later', date: DateTime(2026, 12, 20)),
        projectTask('undated'),
        projectTask('gone', date: today, project: 'deleted'),
      ],
    );

    expect(ready().visibleTasks.map((t) => t.id), ['s', 'due', 'late']);
    final names = ready().projectTaskNames;
    expect(names['due']?.project, 'Alpha');
    expect(names['due']?.branch, 'Design');
    expect(names['due']?.projectId, 'p1');
    expect(names['late']?.branch, isNull);
    expect(names.containsKey('s'), isFalse);
  });

  test('a done project task due today counts in the day, a late one does not '
      'add to the day', () async {
    await emit(
      inProjects: [
        projectTask('done', date: today, done: true),
        projectTask('open', date: today),
        projectTask('late', date: DateTime(2026, 12, 10)),
      ],
    );

    expect(ready().scheduledTodayCount, 2);
    expect(ready().completedTodayCount, 1);
  });

  test('dated project tasks are in «الكل», «المكتملة» and the matrix with '
      'their names; an undated one is in none', () async {
    await emit(
      solo: [standalone('s', DateTime(2026, 12, 20))],
      inProjects: [
        projectTask('due', date: today),
        projectTask('done', date: today, done: true),
        projectTask('undated'),
      ],
    );

    cubit.selectFilter(TaskListFilter.all);
    final all = ready().visibleTasks.map((t) => t.id).toList();
    expect(all, unorderedEquals(['due', 'done', 's']));
    expect(all.last, 's', reason: 'by day');
    cubit.selectFilter(TaskListFilter.completed);
    expect(ready().visibleTasks.map((t) => t.id), ['done']);
    expect(ready().matrix.values.expand((tasks) => tasks).map((t) => t.id), [
      'due',
      's',
    ]);
    expect(ready().projectTaskNames['due']?.project, 'Alpha');
    expect(ready().allTasks.map((t) => t.id), ['s']);
  });
}
