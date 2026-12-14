import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_progress.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../../../support/projects_store_support.dart';
import '../../../support/tasks_test_support.dart';

/// 011 T059: reading a project of 500 items from the encrypted database and
/// building what the page shows (the tree and the progress) is a hundred
/// milliseconds of work (plan, performance goal). The bound here is looser
/// than the goal on purpose: a loaded CI runner must not fail the build, while
/// a real slowdown (a scan per row) still does. The measured number is printed.
void main() {
  const owner = kTasksTestAccountA;
  final created = DateTime.utc(2026, 12, 1, 8);
  var operation = 0;
  late ProjectsTestEnv env;

  setUp(() async {
    env = await ProjectsTestEnv.open();
    operation = 0;
  });
  tearDown(() => env.close());

  ProjectChange<T> change<T>(T value) => ProjectChange<T>(
    value: value,
    operationId: 'perf-op-${operation++}',
    kind: ChangeKind.create,
    queuedAt: created,
  );

  test('a project of 500 items reads and builds within 100 ms '
      '(bound 300 ms for a loaded runner)', () async {
    final items = <ProjectChange<ProjectItem>>[];
    final tasks = <TaskWriteRequest>[];
    ProjectItem item(
      String id,
      ProjectItemKind kind,
      double key, {
      String? parent,
    }) => ProjectItem.create(
      id: id,
      accountId: owner,
      projectId: 'p1',
      kind: kind,
      title: id,
      sortKey: key,
      parentBranchId: parent,
      createdAt: created,
    );
    // 50 branches: ten at the top, forty nested one level down.
    for (var i = 0; i < 50; i += 1) {
      items.add(
        change(
          item(
            'b$i',
            ProjectItemKind.branch,
            1000.0 * (i + 1),
            parent: i < 10 ? null : 'b${i % 10}',
          ),
        ),
      );
    }
    for (var i = 0; i < 100; i += 1) {
      items.add(
        change(
          item(
            'n$i',
            ProjectItemKind.note,
            1000.0 * (i + 1),
            parent: 'b${i % 50}',
          ),
        ),
      );
    }
    for (var i = 0; i < 350; i += 1) {
      tasks.add(
        TaskWriteRequest(
          task: Task.create(
            id: 't$i',
            accountId: owner,
            title: 't$i',
            scheduledDate: null,
            placement: TaskPlacement(
              projectId: 'p1',
              branchId: 'b${i % 50}',
              sortKey: 1000.0 * (i + 1),
            ),
            createdAt: created,
          ),
          operationId: 'perf-op-${operation++}',
          kind: ChangeKind.create,
          queuedAt: created,
        ),
      );
    }
    final saved = await env.projects.commit(
      ProjectWriteBatch(
        ownerId: owner,
        verifyOwner: () async => true,
        projects: [
          change(
            Project.create(
              id: 'p1',
              accountId: owner,
              name: 'مشروع كبير',
              createdAt: created,
            ),
          ),
        ],
        items: items,
        tasks: tasks,
      ),
    );
    expect(saved.failureOrNull, isNull);

    // Warm up the statements, then measure.
    await env.projects.readTree(owner, 'p1');
    final watch = Stopwatch()..start();
    final tree = (await env.projects.readTree(owner, 'p1')).valueOrNull!;
    final progress = ProjectProgress.of(tree);
    final rebuilt = ProjectTree.build(
      project: tree.project,
      items: [for (final c in items) c.value],
      tasks: [for (final t in tasks) t.task],
    );
    watch.stop();
    // ignore: avoid_print
    print('500-item project read and build: ${watch.elapsedMilliseconds} ms');
    expect(tree.itemCount, 500);
    expect(rebuilt.itemCount, 500);
    expect(progress.progress.total, 350);
    expect(watch.elapsedMilliseconds, lessThan(300));
  });
}
