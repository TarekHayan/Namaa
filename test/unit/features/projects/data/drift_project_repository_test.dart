import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/application/repository_project_names_port.dart';
import 'package:namma_project/features/projects/data/project_payload_codec.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../../../../support/projects_store_support.dart';
import '../../../../support/tasks_test_support.dart';

/// Streams read a background-isolate database: give them real time.
Future<void> settle() =>
    Future<void>.delayed(const Duration(milliseconds: 500));

void main() {
  late ProjectsTestEnv env;
  const owner = kTasksTestAccountA;
  var operation = 0;
  final created = DateTime.utc(2026, 12, 1, 8);

  setUp(() async {
    env = await ProjectsTestEnv.open();
    operation = 0;
  });

  tearDown(() => env.close());

  String op() => 'repo-test-op-${operation++}';

  Project project({String id = 'p1', DateTime? updated, String name = 'P'}) =>
      Project.create(
        id: id,
        accountId: owner,
        name: name,
        createdAt: created,
        updatedAt: updated,
      );

  ProjectItem item(
    String id, {
    String projectId = 'p1',
    String? parent,
    ProjectItemKind kind = ProjectItemKind.branch,
    double key = 1000,
    DateTime? updated,
  }) => ProjectItem.create(
    id: id,
    accountId: owner,
    projectId: projectId,
    kind: kind,
    title: id,
    sortKey: key,
    parentBranchId: parent,
    createdAt: created,
    updatedAt: updated,
  );

  Task task(
    String id, {
    String projectId = 'p1',
    String? branch,
    double key = 1000,
    DateTime? updated,
    DateTime? deletedAt,
  }) => Task.create(
    id: id,
    accountId: owner,
    title: id,
    scheduledDate: null,
    placement: TaskPlacement(
      projectId: projectId,
      branchId: branch,
      sortKey: key,
    ),
    createdAt: created,
    updatedAt: updated,
    deletedAt: deletedAt,
  );

  ProjectChange<T> change<T>(T value, [ChangeKind kind = ChangeKind.create]) =>
      ProjectChange<T>(
        value: value,
        operationId: op(),
        kind: kind,
        queuedAt: created,
      );

  TaskWriteRequest taskWrite(
    Task value, [
    ChangeKind kind = ChangeKind.create,
  ]) => TaskWriteRequest(
    task: value,
    operationId: op(),
    kind: kind,
    queuedAt: created,
  );

  ProjectWriteBatch batch({
    List<ProjectChange<Project>> projects = const [],
    List<ProjectChange<ProjectItem>> items = const [],
    List<TaskWriteRequest> tasks = const [],
    String ownerId = owner,
    Future<bool> Function()? verify,
  }) => ProjectWriteBatch(
    ownerId: ownerId,
    verifyOwner: verify ?? () async => true,
    projects: projects,
    items: items,
    tasks: tasks,
  );

  group('commit', () {
    test('writes tasks, items and project with one outbox row each', () async {
      final result = await env.projects.commit(
        batch(
          projects: [change(project())],
          items: [change(item('b1'))],
          tasks: [taskWrite(task('t1', branch: 'b1'))],
        ),
      );
      expect(result.failureOrNull, isNull);
      expect(await env.pendingCount(), 3);
      final types = await env.database
          .customSelect(
            'SELECT entity_type FROM pending_changes ORDER BY rowid',
          )
          .get();
      expect(
        types.map((row) => row.read<String>('entity_type')),
        ['task', 'project_item', 'project'],
        reason: 'tasks first, then items, then the project',
      );
      final tree = (await env.projects.readTree(owner, 'p1')).valueOrNull!;
      expect(tree.branchById('b1'), isNotNull);
      expect(tree.taskById('t1'), isNotNull);
    });

    test(
      'the outbox payload is the codec payload without a base field',
      () async {
        final value = item('b1');
        await env.projects.commit(batch(items: [change(value)]));
        final row = await env.database
            .customSelect(
              'SELECT serialized_change, base_updated_at FROM pending_changes',
            )
            .getSingle();
        expect(
          row.read<String>('serialized_change'),
          const ProjectPayloadCodec().encodeItem(value),
        );
        expect(row.read<String?>('base_updated_at'), isNull);
      },
    );

    test('the base version is the replaced row unless given', () async {
      final first = project(updated: created);
      await env.projects.commit(batch(projects: [change(first)]));
      final next = first.copyWith(
        name: 'Renamed',
        updatedAt: created.add(const Duration(minutes: 1)),
      );
      await env.projects.commit(
        batch(projects: [change(next, ChangeKind.update)]),
      );
      final explicit = next.copyWith(
        name: 'Third',
        updatedAt: created.add(const Duration(minutes: 2)),
      );
      final explicitBase = created.subtract(const Duration(days: 1));
      await env.projects.commit(
        batch(
          projects: [
            ProjectChange(
              value: explicit,
              operationId: op(),
              kind: ChangeKind.update,
              queuedAt: created,
              baseUpdatedAt: explicitBase,
            ),
          ],
        ),
      );
      final bases = await env.database
          .customSelect(
            'SELECT base_updated_at FROM pending_changes ORDER BY rowid',
          )
          .get();
      expect(bases.map((row) => row.read<String?>('base_updated_at')), [
        isNull,
        isNotNull,
        isNotNull,
      ]);
      expect(
        DateTime.parse(bases[1].read<String>('base_updated_at')).toUtc(),
        created,
      );
      expect(
        DateTime.parse(bases[2].read<String>('base_updated_at')).toUtc(),
        explicitBase,
      );
    });

    test('a replayed operation is applied once', () async {
      final value = item('b1');
      final change = ProjectChange<ProjectItem>(
        value: value,
        operationId: 'same-op',
        kind: ChangeKind.create,
        queuedAt: created,
      );
      expect(
        (await env.projects.commit(batch(items: [change]))).failureOrNull,
        isNull,
      );
      expect(
        (await env.projects.commit(batch(items: [change]))).failureOrNull,
        isNull,
      );
      expect(await env.pendingCount(), 1);
      final other = ProjectChange<ProjectItem>(
        value: item('b2'),
        operationId: 'same-op',
        kind: ChangeKind.create,
        queuedAt: created,
      );
      expect(
        (await env.projects.commit(batch(items: [other]))).failureOrNull,
        isNotNull,
      );
    });

    test('an item never changes its kind or project', () async {
      await env.projects.commit(batch(items: [change(item('x'))]));
      final asNote = item(
        'x',
        kind: ProjectItemKind.note,
        updated: created.add(const Duration(seconds: 1)),
      );
      expect(
        (await env.projects.commit(
          batch(items: [change(asNote, ChangeKind.update)]),
        )).failureOrNull,
        isNotNull,
      );
      final elsewhere = item(
        'x',
        projectId: 'p2',
        updated: created.add(const Duration(seconds: 1)),
      );
      expect(
        (await env.projects.commit(
          batch(items: [change(elsewhere, ChangeKind.update)]),
        )).failureOrNull,
        isNotNull,
      );
    });

    test('another owner or a failed owner check writes nothing', () async {
      final foreign = Project.create(
        id: 'p9',
        accountId: kTasksTestAccountB,
        name: 'x',
        createdAt: created,
      );
      expect(
        (await env.projects.commit(
          batch(projects: [change(foreign)]),
        )).failureOrNull,
        isNotNull,
      );
      expect(
        (await env.projects.commit(
          batch(projects: [change(project())], verify: () async => false),
        )).failureOrNull?.messageKey,
        'projects.error.account',
      );
      expect(await env.pendingCount(), 0);
    });

    test(
      'a failure in the project row rolls back tasks, items and outbox',
      () async {
        env.failOutboxWrites(
          after: 1,
        ); // the item row passes, the project fails
        final result = await env.projects.commit(
          batch(
            projects: [change(project())],
            items: [change(item('b1'))],
            tasks: [taskWrite(task('t1'))],
          ),
        );
        expect(result.failureOrNull, isNotNull);
        env.failOutboxWrites(after: 1000);
        expect(await env.pendingCount(), 0);
        expect(
          await env.database.rawScalar('SELECT count(*) FROM projects'),
          0,
        );
        expect(
          await env.database.rawScalar('SELECT count(*) FROM project_items'),
          0,
        );
        expect(
          await env.database.rawScalar('SELECT count(*) FROM task_records'),
          0,
        );
      },
    );

    test('a failing task commit rolls back the whole batch', () async {
      await env.projects.commit(batch(tasks: [taskWrite(task('t1'))]));
      final clash = TaskWriteRequest(
        task: task('t2'),
        operationId: 'repo-test-op-0', // names the first write
        kind: ChangeKind.create,
        queuedAt: created,
      );
      final before = await env.pendingCount();
      final result = await env.projects.commit(
        batch(items: [change(item('b1'))], tasks: [clash]),
      );
      expect(result.failureOrNull, isNotNull);
      expect(await env.pendingCount(), before);
      expect((await env.projects.readItem(owner, 'b1')).valueOrNull, isNull);
    });

    test('runInTransaction rolls back when its result fails', () async {
      final result = await env.projects.runInTransaction<void>(() async {
        await env.projects.commit(batch(items: [change(item('b1'))]));
        return env.projects.commit(batch(ownerId: ' '));
      });
      expect(result.failureOrNull, isNotNull);
      expect((await env.projects.readItem(owner, 'b1')).valueOrNull, isNull);
    });
  });

  group('reads', () {
    test(
      'readProject and readItem return deleted rows; trees do not',
      () async {
        final deleted = item('b1', updated: created).markDeleted(created);
        await env.projects.commit(
          batch(projects: [change(project())], items: [change(deleted)]),
        );
        expect(
          (await env.projects.readItem(owner, 'b1')).valueOrNull?.isDeleted,
          isTrue,
        );
        expect(
          (await env.projects.readTree(owner, 'p1')).valueOrNull!.itemCount,
          0,
        );
        final gone = project(id: 'p2').markDeleted(created);
        await env.projects.commit(batch(projects: [change(gone)]));
        expect(
          (await env.projects.readProject(owner, 'p2')).valueOrNull?.isDeleted,
          isTrue,
        );
        expect((await env.projects.readTree(owner, 'p2')).valueOrNull, isNull);
      },
    );

    test('rows of another account are never read', () async {
      await env.projects.commit(
        batch(projects: [change(project())], items: [change(item('b1'))]),
      );
      expect(
        (await env.projects.readProject(kTasksTestAccountB, 'p1')).valueOrNull,
        isNull,
      );
      expect(
        (await env.projects.readTree(kTasksTestAccountB, 'p1')).valueOrNull,
        isNull,
      );
      expect(await env.projects.watchTrees(kTasksTestAccountB).first, isEmpty);
    });

    test('a tree holds items and project tasks, not standalone ones', () async {
      await env.projects.commit(
        batch(
          projects: [change(project())],
          items: [
            change(item('b1')),
            change(item('n1', kind: ProjectItemKind.note, parent: 'b1')),
          ],
          tasks: [
            taskWrite(task('t1', branch: 'b1', key: 2000)),
            taskWrite(task('t0', key: 500)),
            taskWrite(task('other', projectId: 'p2')),
          ],
        ),
      );
      await env.tasks.commitTask(
        TaskWriteRequest(
          task: Task.create(
            id: 'standalone',
            accountId: owner,
            title: 's',
            scheduledDate: DateTime(2026, 12, 20),
            createdAt: created,
          ),
          operationId: 'standalone-op',
          kind: ChangeKind.create,
          queuedAt: created,
        ),
      );
      final tree = (await env.projects.readTree(owner, 'p1')).valueOrNull!;
      expect(tree.topTasks.map((t) => t.id), ['t0']);
      expect(tree.tasksIn('b1').map((t) => t.id), ['t1']);
      expect(tree.notesIn('b1').map((n) => n.id), ['n1']);
      expect(tree.nodesIn(null).map((n) => n.id), ['t0', 'b1']);
      expect(tree.contains('standalone'), isFalse);
      expect(tree.contains('other'), isFalse);
    });

    test(
      'treeOfTask finds the tree of a project task, null otherwise',
      () async {
        await env.projects.commit(
          batch(projects: [change(project())], tasks: [taskWrite(task('t1'))]),
        );
        final tree = (await env.projects.treeOfTask(owner, 't1')).valueOrNull;
        expect(tree?.project.id, 'p1');
        expect(
          (await env.projects.treeOfTask(owner, 'nope')).valueOrNull,
          isNull,
        );
      },
    );

    test('a tree orders siblings by key, then createdAt, then id', () async {
      await env.projects.commit(
        batch(
          projects: [change(project())],
          items: [
            change(item('b')),
            change(item('a')),
            change(item('c', key: 500)),
          ],
        ),
      );
      final tree = (await env.projects.readTree(owner, 'p1')).valueOrNull!;
      expect(tree.nodesIn(null).map((n) => n.id), ['c', 'a', 'b']);
    });
  });

  group('streams', () {
    test(
      'watchProjects lists live projects of the owner, oldest first',
      () async {
        await env.projects.commit(
          batch(
            projects: [
              change(project(name: 'One')),
              change(project(id: 'p2', name: 'Two').markDeleted(created)),
            ],
          ),
        );
        final list = await env.projects.watchProjects(owner).first;
        expect(list.map((p) => p.id), ['p1']);
      },
    );

    test(
      'watchTree re-emits for a change to the project, an item or a task',
      () async {
        await env.projects.commit(batch(projects: [change(project())]));
        final seen = <ProjectTree?>[];
        final sub = env.projects.watchTree(owner, 'p1').listen(seen.add);
        await settle();
        expect(seen.length, 1);

        await env.projects.commit(batch(items: [change(item('b1'))]));
        await settle();
        expect(seen.last!.branchById('b1'), isNotNull);

        await env.projects.commit(batch(tasks: [taskWrite(task('t1'))]));
        await settle();
        expect(seen.last!.taskById('t1'), isNotNull);

        final renamed = project(
          name: 'Renamed',
          updated: created.add(const Duration(minutes: 1)),
        );
        await env.projects.commit(
          batch(projects: [change(renamed, ChangeKind.update)]),
        );
        await settle();
        expect(seen.last!.project.name, 'Renamed');

        await env.projects.commit(
          batch(
            projects: [
              change(
                renamed.markDeleted(created.add(const Duration(minutes: 2))),
                ChangeKind.delete,
              ),
            ],
          ),
        );
        await settle();
        expect(seen.last, isNull);
        await sub.cancel();
      },
    );

    test('a transaction is never seen half applied', () async {
      await env.projects.commit(batch(projects: [change(project())]));
      final seen = <ProjectTree?>[];
      final sub = env.projects.watchTree(owner, 'p1').listen(seen.add);
      await settle();
      seen.clear();

      await env.projects.commit(
        batch(
          items: [change(item('b1'))],
          tasks: [taskWrite(task('t1', branch: 'b1'))],
        ),
      );
      await settle();
      await sub.cancel();

      expect(seen, isNotEmpty);
      for (final tree in seen) {
        final hasBranch = tree!.branchById('b1') != null;
        final hasTask = tree.taskById('t1') != null;
        expect(hasBranch, hasTask, reason: 'branch and task arrive together');
      }
    });

    test('a rolled-back batch emits nothing new', () async {
      await env.projects.commit(batch(projects: [change(project())]));
      final seen = <ProjectTree?>[];
      final sub = env.projects.watchTree(owner, 'p1').listen(seen.add);
      await settle();
      final before = seen.length;
      env.failOutboxWrites();
      await env.projects.commit(
        batch(items: [change(item('b1'))], tasks: [taskWrite(task('t1'))]),
      );
      env.failOutboxWrites(after: 1000);
      await settle();
      await sub.cancel();
      for (final tree in seen.skip(before)) {
        expect(tree!.itemCount, 0);
      }
    });

    test(
      'watchTrees covers every live project and follows task changes',
      () async {
        await env.projects.commit(
          batch(
            projects: [
              change(project()),
              change(project(id: 'p2')),
            ],
            tasks: [taskWrite(task('t1', projectId: 'p2'))],
          ),
        );
        final seen = <List<ProjectTree>>[];
        final sub = env.projects.watchTrees(owner).listen(seen.add);
        await settle();
        expect(seen.last.map((t) => t.project.id), ['p1', 'p2']);
        expect(seen.last.last.allTasks, hasLength(1));
        await env.projects.commit(
          batch(
            tasks: [
              taskWrite(
                task(
                  't1',
                  projectId: 'p2',
                ).markDeleted(created.add(const Duration(seconds: 1))),
                ChangeKind.delete,
              ),
            ],
          ),
        );
        await settle();
        expect(seen.last.last.allTasks, isEmpty);
        await sub.cancel();
      },
    );
  });

  test('a name-index stream open first does not starve the tree stream '
      '(drift shares one stream per SQL text)', () async {
    final names = env.projects.watchNameIndex(owner).listen((_) {});
    addTearDown(names.cancel);
    expect(
      (await env.projects.commit(
        batch(projects: [change(project())]),
      )).failureOrNull,
      isNull,
    );
    await settle();
    final counts = <int>[];
    final trees = env.projects.watchTree(owner, 'p1').listen((tree) {
      counts.add(tree?.allTasks.length ?? -1);
    });
    addTearDown(trees.cancel);
    await settle();
    for (var i = 1; i <= 3; i += 1) {
      expect(
        (await env.projects.commit(
          batch(tasks: [taskWrite(task('t$i', key: 1000.0 * i))]),
        )).failureOrNull,
        isNull,
      );
      await settle();
    }
    expect(counts.last, 3);
  });

  group('names', () {
    test('the index holds live project and branch names', () async {
      await env.projects.commit(
        batch(
          projects: [
            change(project(name: 'Launch')),
            change(project(id: 'p2', name: 'Gone').markDeleted(created)),
          ],
          items: [
            change(item('b1')),
            change(item('n1', kind: ProjectItemKind.note)),
            change(item('b2').markDeleted(created)),
          ],
        ),
      );
      final index = (await env.projects.readNameIndex(owner)).valueOrNull!;
      expect(index.projectName('p1'), 'Launch');
      expect(index.projectName('p2'), isNull);
      expect(index.branchName('b1'), 'b1');
      expect(index.branchName('n1'), isNull);
      expect(index.branchName('b2'), isNull);
      final names = index.forPlacement(
        const TaskPlacement(projectId: 'p1', branchId: 'b1', sortKey: 1),
      );
      expect(names?.projectName, 'Launch');
      expect(names?.branchName, 'b1');
      expect(
        index.forPlacement(const TaskPlacement(projectId: 'p2', sortKey: 1)),
        isNull,
      );
    });

    test('the port streams changes and looks up one task', () async {
      final port = RepositoryProjectNamesPort(env.projects);
      await env.projects.commit(
        batch(
          projects: [change(project(name: 'Launch'))],
          items: [change(item('b1'))],
          tasks: [taskWrite(task('t1', branch: 'b1'))],
        ),
      );
      final looked = (await port.lookupTask(owner, 't1')).valueOrNull;
      expect(looked?.projectId, 'p1');
      expect(looked?.projectName, 'Launch');
      expect(looked?.branchName, 'b1');
      expect((await port.lookupTask(owner, 'nope')).valueOrNull, isNull);

      final seen = <String?>[];
      final sub = port
          .watch(owner)
          .listen((index) => seen.add(index.projectName('p1')));
      await settle();
      await env.projects.commit(
        batch(
          projects: [
            change(
              project(
                name: 'Renamed',
                updated: created.add(const Duration(minutes: 1)),
              ),
              ChangeKind.update,
            ),
          ],
        ),
      );
      await settle();
      await sub.cancel();
      expect(seen, ['Launch', 'Renamed']);
    });
  });

  test('a tree of 500 items reads fast', () async {
    final items = <ProjectChange<ProjectItem>>[];
    final tasks = <TaskWriteRequest>[];
    for (var i = 0; i < 50; i += 1) {
      items.add(change(item('b$i', key: 1000.0 * (i + 1))));
    }
    for (var i = 0; i < 100; i += 1) {
      items.add(
        change(
          item(
            'n$i',
            kind: ProjectItemKind.note,
            parent: 'b${i % 50}',
            key: 1000.0 * (i + 1),
          ),
        ),
      );
    }
    for (var i = 0; i < 350; i += 1) {
      tasks.add(
        taskWrite(task('t$i', branch: 'b${i % 50}', key: 1000.0 * (i + 1))),
      );
    }
    expect(
      (await env.projects.commit(
        batch(projects: [change(project())], items: items, tasks: tasks),
      )).failureOrNull,
      isNull,
    );
    // Warm up, then measure.
    await env.projects.readTree(owner, 'p1');
    final watch = Stopwatch()..start();
    final tree = (await env.projects.readTree(owner, 'p1')).valueOrNull!;
    watch.stop();
    // ignore: avoid_print
    print('500-item tree read: ${watch.elapsedMilliseconds} ms');
    expect(tree.itemCount, 500);
    expect(watch.elapsedMilliseconds, lessThan(500));
  });
}
