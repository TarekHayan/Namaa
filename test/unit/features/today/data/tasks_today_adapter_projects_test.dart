import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/today/data/tasks_today_adapter.dart';
import 'package:namma_project/features/today/domain/today_calendar.dart';

import '../../../../support/placement_names_fake.dart';
import '../../../../support/today_fixtures.dart';

class _Repository implements TaskRepository {
  _Repository(this.standalone, this.project);
  final List<Task> standalone;
  final List<Task> project;

  @override
  Stream<List<Task>> watchTasks(String ownerId) => Stream.value(standalone);

  @override
  Stream<List<Task>> watchProjectTasks(String accountId) =>
      Stream.value(project);

  @override
  Future<AppResult<Task?>> readTask({
    required String accountId,
    required String taskId,
  }) async => const AppResult.success(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 011 T037: project tasks in the Today reader.
void main() {
  const owner = TodayFixtureAccounts.accountA;
  final calendar = TodayCalendar(
    localDate: TodayLocalDate(2026, 10, 12),
    nowUtc: TodayFixtureTime.nowUtc,
    utcOffsetMinutes: 0,
    dayStartUtc: DateTime.utc(2026, 10, 12),
    nextDayStartUtc: DateTime.utc(2026, 10, 13),
    projectionRevision: 0,
  );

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
      title: 'project task $id',
      scheduledDate: date,
      createdAt: DateTime.utc(2026, 10, 10, 8),
      placement: placementIn(project, branchId: branch),
    );
    if (done) task = task.complete(DateTime.utc(2026, 10, 12, 8));
    return task;
  }

  Future<List<dynamic>> rows(List<Task> projectTasks) async {
    final adapter = TasksTodayAdapter(
      _Repository(const [], projectTasks),
      projectNames: FakePlacementNames(
        projects: {'p1': 'Alpha'},
        branches: {'b1': 'Design'},
      ),
    );
    final snapshot = await adapter.watchTasks(owner).first;
    return snapshot.project(calendar);
  }

  test('a dated project task shows with its project and branch names, '
      'an undated one never does', () async {
    final result = await rows([
      projectTask('a', date: DateTime(2026, 10, 12), branch: 'b1'),
      projectTask('b'),
      projectTask('c', date: DateTime(2026, 10, 12)),
    ]);

    expect(result.map((r) => r.taskId), ['a', 'c']);
    expect(result.first.projectName, 'Alpha');
    expect(result.first.branchName, 'Design');
    expect(result.last.branchName, isNull);
  });

  test('a late open project task is overdue, a done one is not', () async {
    final result = await rows([
      projectTask('late', date: DateTime(2026, 10, 10)),
      projectTask('done', date: DateTime(2026, 10, 10), done: true),
    ]);

    expect(result.firstWhere((r) => r.taskId == 'late').isOverdue, isTrue);
    expect(result.firstWhere((r) => r.taskId == 'done').isOverdue, isFalse);
  });

  test('a task of a deleted project is hidden', () async {
    final result = await rows([
      projectTask('x', date: DateTime(2026, 10, 12), project: 'gone'),
    ]);
    expect(result, isEmpty);
  });

  test('standalone tasks keep no project names', () async {
    final fixture = TodayOwnerFixture.mixedDates();
    final adapter = TasksTodayAdapter(
      _Repository(fixture.tasks, const []),
      projectNames: FakePlacementNames(),
    );
    final snapshot = await adapter.watchTasks(owner).first;
    expect(
      snapshot.project(calendar).every((r) => r.projectName == null),
      isTrue,
    );
  });
}
