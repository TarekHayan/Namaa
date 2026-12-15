import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/achieve_overview/data/projects_overview_adapter.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

class _FakeProjectRepository implements ProjectRepository {
  final trees = StreamController<List<ProjectTree>>.broadcast(sync: true);

  @override
  Stream<List<ProjectTree>> watchTrees(String ownerId) => trees.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'maps open and finished projects with ProjectProgress, next open task and dates',
    () async {
      final repo = _FakeProjectRepository();
      addTearDown(repo.trees.close);

      final adapter = ProjectsOverviewAdapter(repo);
      final emissions = <List<OverviewProject>>[];
      final sub = adapter.watchProjects('owner-1').listen(emissions.add);
      addTearDown(sub.cancel);

      final t0 = DateTime.utc(2026, 12, 1, 8);
      final openProject = Project.create(
        id: 'p1',
        accountId: 'owner-1',
        name: 'Launch',
        createdAt: t0,
        deadline: DateTime.utc(2026, 12, 20, 12),
        deadlineUtcOffsetMinutes: 0,
      );
      final branch = ProjectItem.create(
        id: 'b1',
        accountId: 'owner-1',
        projectId: 'p1',
        kind: ProjectItemKind.branch,
        title: 'Design',
        sortKey: 1,
        createdAt: t0,
      );
      final openTask = Task.create(
        id: 'pt1',
        accountId: 'owner-1',
        title: 'Sketch screens',
        scheduledDate: DateTime(2026, 12, 16),
        placement: const TaskPlacement(
          projectId: 'p1',
          branchId: 'b1',
          sortKey: 1,
        ),
        createdAt: t0,
      );
      final doneTask = Task.create(
        id: 'pt2',
        accountId: 'owner-1',
        title: 'Setup',
        scheduledDate: null,
        placement: const TaskPlacement(projectId: 'p1', sortKey: 2),
        createdAt: t0,
        completedAt: DateTime.utc(2026, 12, 14, 9),
        updatedAt: DateTime.utc(2026, 12, 14, 9),
      );

      final finishedProject = Project.create(
        id: 'p2',
        accountId: 'owner-1',
        name: 'Setup Repo',
        createdAt: t0,
      );
      final finishedTask = Task.create(
        id: 'pt3',
        accountId: 'owner-1',
        title: 'Init',
        scheduledDate: null,
        placement: const TaskPlacement(projectId: 'p2', sortKey: 1),
        createdAt: t0,
        completedAt: DateTime.utc(2026, 12, 13, 18),
        updatedAt: DateTime.utc(2026, 12, 13, 18),
      );

      repo.trees.add([
        ProjectTree.build(
          project: openProject,
          items: [branch],
          tasks: [openTask, doneTask],
        ),
        ProjectTree.build(
          project: finishedProject,
          items: const [],
          tasks: [finishedTask],
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      final list = emissions.single;
      expect(list, hasLength(2));
      expect(list[0].isFinished, isFalse);
      expect(list[0].doneTasks, 1);
      expect(list[0].totalTasks, 2);
      expect(list[0].nextOpenTaskTitle, 'Sketch screens');
      expect(list[0].deadlineDay, DateTime(2026, 12, 20));
      expect(list[0].openDates, contains(DateTime(2026, 12, 16)));

      expect(list[1].isFinished, isTrue);
      expect(list[1].finishedAtUtc, DateTime.utc(2026, 12, 13, 18));
    },
  );
}
