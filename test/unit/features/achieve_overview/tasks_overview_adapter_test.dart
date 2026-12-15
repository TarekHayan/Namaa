import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/achieve_overview/data/tasks_overview_adapter.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

class _FakeTaskRepository implements TaskRepository {
  final standalone = StreamController<List<Task>>.broadcast(sync: true);
  final project = StreamController<List<Task>>.broadcast(sync: true);

  @override
  Stream<List<Task>> watchTasks(String accountId) => standalone.stream;

  @override
  Stream<List<Task>> watchProjectTasks(String accountId) => project.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'combines standalone and project tasks, skips deleted and other owners',
    () async {
      final repo = _FakeTaskRepository();
      addTearDown(() async {
        await repo.standalone.close();
        await repo.project.close();
      });

      final adapter = TasksOverviewAdapter(repo);
      final emissions = <List<OverviewTask>>[];
      final sub = adapter.watchTasks('owner-1').listen(emissions.add);
      addTearDown(sub.cancel);

      final createdAt = DateTime.utc(2026, 12, 10, 8);
      repo.standalone.add([
        Task.create(
          id: 't1',
          accountId: 'owner-1',
          title: 'Standalone',
          scheduledDate: DateTime(2026, 12, 15),
          scheduledTime: DateTime(2026, 12, 15, 11, 30),
          createdAt: createdAt,
        ),
        Task.create(
          id: 't_deleted',
          accountId: 'owner-1',
          title: 'Deleted',
          scheduledDate: DateTime(2026, 12, 15),
          createdAt: createdAt,
          updatedAt: createdAt,
          deletedAt: createdAt,
        ),
        Task.create(
          id: 't_other',
          accountId: 'owner-2',
          title: 'Foreign',
          scheduledDate: DateTime(2026, 12, 15),
          createdAt: createdAt,
        ),
      ]);
      expect(emissions, isEmpty);

      repo.project.add([
        Task.create(
          id: 'pt1',
          accountId: 'owner-1',
          title: 'Project task',
          scheduledDate: null,
          placement: const TaskPlacement(projectId: 'p1', sortKey: 1),
          quadrant: EisenhowerQuadrant.urgentNotImportant,
          createdAt: createdAt,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(emissions, hasLength(1));
      final list = emissions.single;
      expect(list.map((t) => t.id), ['t1', 'pt1']);
      expect(list.first.priority, OverviewPriority.doFirst);
      expect(list.first.scheduledMinuteOfDay, 11 * 60 + 30);
      expect(list.last.priority, OverviewPriority.delegate);
      expect(list.last.projectId, 'p1');
      expect(list.last.scheduledDate, isNull);
    },
  );
}
