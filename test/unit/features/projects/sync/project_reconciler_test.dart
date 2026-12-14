import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/application/project_sync_ports.dart';
import 'package:namma_project/features/projects/data/deleted_project_cleanup.dart';
import 'package:namma_project/features/projects/data/drift_project_sync_store.dart';
import 'package:namma_project/features/projects/data/project_payload_codec.dart';
import 'package:namma_project/features/projects/data/project_reconciler.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../../../../support/projects_store_support.dart';
import '../../../../support/tasks_test_support.dart';

const _owner = kTasksTestAccountA;

void main() {
  late ProjectsTestEnv env;
  late DriftLocalStore localStore;
  late DriftProjectSyncStore store;
  late ProjectReconciler reconciler;
  var op = 0;
  final t0 = DateTime.utc(2026, 12, 1, 8);
  DateTime at(int hours) => t0.add(Duration(hours: hours));

  setUp(() async {
    env = await ProjectsTestEnv.open();
    localStore = DriftLocalStore(env.database);
    store = DriftProjectSyncStore(database: env.database);
    reconciler = ProjectReconciler(
      store: store,
      localStore: localStore,
      detectedAt: () => at(100),
    );
    op = 0;
  });
  tearDown(() => env.close());

  Project project({
    String id = 'p1',
    String name = 'P',
    DateTime? updated,
    DateTime? deleted,
    String owner = _owner,
  }) => Project.create(
    id: id,
    accountId: owner,
    name: name,
    createdAt: t0,
    updatedAt: updated,
    deletedAt: deleted,
  );

  ProjectItem item(
    String id, {
    String projectId = 'p1',
    ProjectItemKind kind = ProjectItemKind.branch,
    DateTime? updated,
  }) => ProjectItem.create(
    id: id,
    accountId: _owner,
    projectId: projectId,
    kind: kind,
    title: id,
    sortKey: 1000,
    createdAt: t0,
    updatedAt: updated,
  );

  Future<void> writeLocal(
    Project value, [
    ChangeKind kind = ChangeKind.create,
    DateTime? base,
  ]) async {
    final result = await env.projects.commit(
      ProjectWriteBatch(
        ownerId: _owner,
        verifyOwner: () async => true,
        projects: [
          ProjectChange(
            value: value,
            operationId: 'local-${op++}',
            kind: kind,
            queuedAt: t0,
            baseUpdatedAt: base,
          ),
        ],
      ),
    );
    expect(result.failureOrNull, isNull);
  }

  Future<int> conflicts() async =>
      (await env.database.rawScalar('SELECT count(*) FROM conflict_records'))
          as int;

  ProjectRemoteSnapshot snap({
    List<Project> projects = const [],
    List<ProjectItem> items = const [],
  }) => ProjectRemoteSnapshot(projects: projects, items: items);

  group('reconciler', () {
    test('imports unknown remote records without queueing', () async {
      final result = await reconciler.reconcile(
        ownerId: _owner,
        remote: snap(
          projects: [project(deleted: at(2), updated: at(2))],
          items: [item('i1')],
        ),
      );
      expect(result.valueOrNull!.imported, 2);
      expect(await env.pendingCount(), 0);
      final stored = (await env.projects.readProject(_owner, 'p1')).valueOrNull;
      expect(stored!.isDeleted, isTrue);
      expect(
        (await env.projects.readItem(_owner, 'i1')).valueOrNull,
        isNotNull,
      );
    });

    test('a newer remote replaces a clean local record, no conflict', () async {
      final local = project();
      await writeLocal(local);
      await localStore.acknowledgeChange('local-0', 'ack', local.updatedAt);
      final result = await reconciler.reconcile(
        ownerId: _owner,
        remote: snap(
          projects: [project(name: 'Remote', updated: at(5))],
        ),
      );
      expect(result.valueOrNull!.imported, 1);
      expect(result.valueOrNull!.conflictsRecorded, 0);
      expect(
        (await env.projects.readProject(_owner, 'p1')).valueOrNull!.name,
        'Remote',
      );
    });

    test(
      'a record with queued edits keeps them when remote is their base',
      () async {
        await writeLocal(project(updated: at(1)), ChangeKind.update, t0);
        final result = await reconciler.reconcile(
          ownerId: _owner,
          remote: snap(
            projects: [project(name: 'Old', updated: t0)],
          ),
        );
        expect(result.valueOrNull!.conflictsRecorded, 0);
        expect(
          (await env.projects.readProject(_owner, 'p1')).valueOrNull!.name,
          'P',
        );
      },
    );

    test(
      'a newer remote over unknown queued edits is a visible conflict',
      () async {
        await writeLocal(project(updated: at(1)));
        final result = await reconciler.reconcile(
          ownerId: _owner,
          remote: snap(
            projects: [project(name: 'Remote', updated: at(5))],
          ),
        );
        expect(result.valueOrNull!.conflictsRecorded, 1);
        expect(await conflicts(), 1);
        expect(
          (await env.projects.readProject(_owner, 'p1')).valueOrNull!.name,
          'Remote',
        );
        // The same pass again records nothing new.
        await reconciler.reconcile(
          ownerId: _owner,
          remote: snap(
            projects: [project(name: 'Remote', updated: at(5))],
          ),
        );
        expect(await conflicts(), 1);
      },
    );

    test(
      'an older remote with queued edits keeps local and records it',
      () async {
        await writeLocal(project(updated: at(9)));
        final result = await reconciler.reconcile(
          ownerId: _owner,
          remote: snap(
            projects: [project(name: 'Remote', updated: at(5))],
          ),
        );
        expect(result.valueOrNull!.conflictsRecorded, 1);
        expect(
          (await env.projects.readProject(_owner, 'p1')).valueOrNull!.name,
          'P',
        );
      },
    );

    test('wrong-owner records are rejected and nothing is written', () async {
      final result = await reconciler.reconcile(
        ownerId: _owner,
        remote: snap(
          projects: [
            project(id: 'ok'),
            project(id: 'bad', owner: 'other'),
          ],
        ),
      );
      expect(result.failureOrNull, isNotNull);
      expect(
        (await env.projects.readProject(_owner, 'ok')).valueOrNull,
        isNull,
      );
    });

    test('an item that changed project is kept local and recorded', () async {
      await reconciler.reconcile(
        ownerId: _owner,
        remote: snap(items: [item('i1')]),
      );
      final result = await reconciler.reconcile(
        ownerId: _owner,
        remote: snap(
          items: [item('i1', projectId: 'other', updated: at(5))],
        ),
      );
      expect(result.failureOrNull, isNull);
      expect(result.valueOrNull!.conflictsRecorded, 1);
      expect(
        (await env.projects.readItem(_owner, 'i1')).valueOrNull!.projectId,
        'p1',
      );
    });
  });

  group('cleanup under a deleted project', () {
    late DeletedProjectCleanup cleanup;
    setUp(() {
      cleanup = DeletedProjectCleanup(
        projects: env.projects,
        store: store,
        tasks: env.tasks,
        localStore: localStore,
        encodeTask: const TaskPayloadCodec().encode,
        nowUtc: () => at(50),
      );
    });

    Task placed(String id, {DateTime? updated}) => Task.create(
      id: id,
      accountId: _owner,
      title: id,
      scheduledDate: null,
      placement: TaskPlacement(projectId: 'p1', sortKey: 1),
      createdAt: t0,
      updatedAt: updated,
    );

    Future<void> seed() async {
      await reconciler.reconcile(
        ownerId: _owner,
        remote: snap(
          projects: [project(updated: at(10), deleted: at(10))],
          items: [
            item('b1', updated: at(2)),
            item('late', updated: at(20)),
          ],
        ),
      );
      await env.tasks.commitTask(
        TaskWriteRequest(
          task: placed('t1', updated: at(3)),
          operationId: 'seed-t1',
          kind: ChangeKind.create,
          queuedAt: t0,
        ),
      );
    }

    test(
      'deletes live items and tasks, keeps their versions, is idempotent',
      () async {
        await seed();
        final before = await env.pendingCount();
        final run = await cleanup.run(
          ownerId: _owner,
          verifyOwner: () async => true,
        );
        expect(run.valueOrNull!.deletedItems, 2);
        expect(run.valueOrNull!.deletedTasks, 1);
        expect(await env.pendingCount(), before + 3);
        expect(await conflicts(), 3);
        final b1 = (await env.projects.readItem(_owner, 'b1')).valueOrNull!;
        expect(b1.isDeleted, isTrue);
        expect(b1.updatedAt, at(10)); // the project's deletedAt
        final late = (await env.projects.readItem(_owner, 'late')).valueOrNull!;
        expect(late.updatedAt, at(20).add(const Duration(microseconds: 1)));
        final task = (await env.tasks.readTask(
          accountId: _owner,
          taskId: 't1',
        )).valueOrNull!;
        expect(task.deletedAt, at(10));

        final again = await cleanup.run(
          ownerId: _owner,
          verifyOwner: () async => true,
        );
        expect(again.valueOrNull!.deletedItems, 0);
        expect(again.valueOrNull!.deletedTasks, 0);
        expect(await env.pendingCount(), before + 3);
        expect(await conflicts(), 3);
      },
    );

    test('two devices with the same data write the same operations', () async {
      await seed();
      await cleanup.run(ownerId: _owner, verifyOwner: () async => true);
      final first = await localStore.readPendingChanges(_owner);
      final ids = {
        for (final p in first.valueOrNull!.where(
          (p) => p.kind == ChangeKind.delete,
        ))
          p.entityId: (p.operationId, p.serializedChange),
      };
      final other = await ProjectsTestEnv.open();
      addTearDown(other.close);
      final otherStore = DriftProjectSyncStore(database: other.database);
      await ProjectReconciler(
        store: otherStore,
        localStore: DriftLocalStore(other.database),
      ).reconcile(
        ownerId: _owner,
        remote: snap(
          projects: [project(updated: at(10), deleted: at(10))],
          items: [
            item('b1', updated: at(2)),
            item('late', updated: at(20)),
          ],
        ),
      );
      await other.tasks.commitTask(
        TaskWriteRequest(
          task: placed('t1', updated: at(3)),
          operationId: 'seed-t1-b',
          kind: ChangeKind.create,
          queuedAt: t0,
        ),
      );
      await DeletedProjectCleanup(
        projects: other.projects,
        store: otherStore,
        tasks: other.tasks,
        localStore: DriftLocalStore(other.database),
        encodeTask: const TaskPayloadCodec().encode,
        nowUtc: () => at(60),
      ).run(ownerId: _owner, verifyOwner: () async => true);
      final second = await DriftLocalStore(
        other.database,
      ).readPendingChanges(_owner);
      for (final p in second.valueOrNull!.where(
        (p) => p.kind == ChangeKind.delete,
      )) {
        expect((p.operationId, p.serializedChange), ids[p.entityId]);
      }
    });

    test('a failed owner check writes nothing', () async {
      await seed();
      final before = await env.pendingCount();
      final run = await cleanup.run(
        ownerId: _owner,
        verifyOwner: () async => false,
      );
      expect(run.failureOrNull, isNotNull);
      expect(await env.pendingCount(), before);
      expect(await conflicts(), 0);
      expect(
        (await env.projects.readItem(_owner, 'b1')).valueOrNull!.isDeleted,
        isFalse,
      );
    });

    test('a live project is left alone', () async {
      await reconciler.reconcile(
        ownerId: _owner,
        remote: snap(projects: [project()], items: [item('b1')]),
      );
      final run = await cleanup.run(
        ownerId: _owner,
        verifyOwner: () async => true,
      );
      expect(run.valueOrNull!.deletedItems, 0);
    });
  });

  test('codec constants stay exported', () {
    expect(kProjectEntityType, 'project');
    expect(kProjectItemEntityType, 'project_item');
  });
}
