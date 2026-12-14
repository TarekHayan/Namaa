import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_order.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';

import '../../../../support/projects_store_support.dart';
import '../../../../support/tasks_test_support.dart';

void main() {
  late ProjectsTestEnv env;
  late ProjectCommands commands;

  setUp(() async {
    env = await ProjectsTestEnv.open();
    commands = env.commands;
  });

  tearDown(() => env.close());

  Future<String> newProject([String name = 'Launch']) async {
    final result = await commands.create(name: name);
    expect(result.failureOrNull, isNull);
    env.clock.advance(const Duration(seconds: 1));
    return result.valueOrNull!.id;
  }

  Future<ProjectTree> tree(String projectId) async =>
      (await env.projects.readTree(kTasksTestAccountA, projectId)).valueOrNull!;

  Future<String> branch(
    String projectId,
    String title, {
    String? parent,
  }) async {
    final result = await commands.addBranch(
      projectId: projectId,
      parentBranchId: parent,
      title: title,
    );
    expect(result.failureOrNull, isNull);
    env.clock.advance(const Duration(seconds: 1));
    return result.valueOrNull!.id;
  }

  Future<String> taskIn(
    String projectId,
    String title, {
    String? branchId,
  }) async {
    final result = await commands.addTask(
      projectId: projectId,
      branchId: branchId,
      title: title,
    );
    expect(result.failureOrNull, isNull);
    env.clock.advance(const Duration(seconds: 1));
    return result.valueOrNull!.id;
  }

  group('projects', () {
    test('create writes the project and one outbox row', () async {
      final result = await commands.create(
        name: '  Launch  ',
        description: 'Goal',
        startDate: DateTime(2026, 12, 20),
        deadline: DateTime.utc(2026, 12, 30, 10),
        deadlineUtcOffsetMinutes: 120,
      );
      final project = result.valueOrNull!;
      expect(project.name, 'Launch');
      expect(project.accountId, kTasksTestAccountA);
      expect(project.createdAt, env.clock.utcNow());
      expect(await env.pendingCount(), 1);
      final stored = (await env.projects.readProject(
        kTasksTestAccountA,
        project.id,
      )).valueOrNull;
      expect(stored, project);
    });

    test(
      'create rejects a blank name and a deadline before the start',
      () async {
        expect(
          (await commands.create(name: '  ')).failureOrNull?.messageKey,
          'projects.validation.name_required',
        );
        final bad = await commands.create(
          name: 'x',
          startDate: DateTime(2026, 12, 20),
          deadline: DateTime.utc(2026, 12, 10),
          deadlineUtcOffsetMinutes: 0,
        );
        expect(
          bad.failureOrNull?.messageKey,
          'projects.validation.invalid_value',
        );
        expect(await env.pendingCount(), 0);
      },
    );

    test('edit changes fields and advances the version', () async {
      final id = await newProject();
      final result = await commands.edit(
        projectId: id,
        name: 'Ship',
        description: 'Why',
      );
      final edited = result.valueOrNull!;
      expect(edited.name, 'Ship');
      expect(edited.description, 'Why');
      expect(edited.updatedAt.isAfter(edited.createdAt), isTrue);
      final cleared = await commands.edit(
        projectId: id,
        clearDescription: true,
      );
      expect(cleared.valueOrNull!.description, isNull);
      expect(cleared.valueOrNull!.updatedAt.isAfter(edited.updatedAt), isTrue);
      expect(
        (await commands.edit(
          projectId: 'missing',
          name: 'x',
        )).failureOrNull?.messageKey,
        'projects.error.not_found',
      );
    });

    test('a version is newer even when the clock stands still', () async {
      final id = await newProject();
      final first = (await commands.edit(
        projectId: id,
        name: 'A',
      )).valueOrNull!;
      final second = (await commands.edit(
        projectId: id,
        name: 'B',
      )).valueOrNull!;
      expect(second.updatedAt.isAfter(first.updatedAt), isTrue);
    });

    test('delete removes everything in the project with one version', () async {
      final id = await newProject();
      final one = await branch(id, 'One');
      final two = await branch(id, 'Two', parent: one);
      await taskIn(id, 'top');
      await taskIn(id, 'deep', branchId: two);
      await commands.addNote(projectId: id, parentBranchId: one, text: 'n');
      final before = await env.pendingCount();

      final result = await commands.delete(id);

      expect(result.failureOrNull, isNull);
      expect(await env.pendingCount(), before + 6);
      expect(
        (await env.projects.readTree(kTasksTestAccountA, id)).valueOrNull,
        isNull,
      );
      final times = await env.database.rawScalar(
        'SELECT count(DISTINCT version_timestamp) FROM pending_changes '
        'WHERE kind = 2',
      );
      expect(times, 1, reason: 'one shared updatedAt for the whole delete');
      final live = await env.tasks.watchProjectTasks(kTasksTestAccountA).first;
      expect(live, isEmpty);
    });
  });

  group('branches, notes and tasks', () {
    test('new rows go at the end of their parent', () async {
      final id = await newProject();
      final a = await branch(id, 'A');
      final t = await taskIn(id, 'T');
      final n = (await commands.addNote(
        projectId: id,
        text: 'N',
      )).valueOrNull!.id;
      final b = await branch(id, 'B');
      final nodes = (await tree(id)).nodesIn(null);
      expect(nodes.map((e) => e.id), [a, t, n, b]);
      expect(nodes.map((e) => e.sortKey), [1000, 2000, 3000, 4000]);
    });

    test(
      'a task has no date by default and keeps details it is given',
      () async {
        final id = await newProject();
        final plain = (await commands.addTask(
          projectId: id,
          title: 'p',
        )).valueOrNull!;
        expect(plain.scheduledDate, isNull);
        expect(plain.placement!.projectId, id);
        final plan = TaskFocusPlan(
          focusMinutes: 25,
          shortBreakMinutes: 5,
          longBreakMinutes: 15,
        );
        final rich = (await commands.addTask(
          projectId: id,
          title: 'r',
          details: ProjectTaskDetails(
            description: 'd',
            scheduledDate: DateTime(2026, 12, 20),
            targetDeadline: DateTime.utc(2026, 12, 25, 12),
            category: TaskCategory.study,
            quadrant: EisenhowerQuadrant.notUrgentImportant,
            estimatedDurationMinutes: 90,
            focusPlan: plan,
          ),
        )).valueOrNull!;
        final stored = (await env.projects.readTask(
          kTasksTestAccountA,
          rich.id,
        )).valueOrNull!;
        expect(stored.focusPlan, plan);
        expect(stored.quadrant, EisenhowerQuadrant.notUrgentImportant);
        expect(stored.estimatedDurationMinutes, 90);
        expect(stored.scheduledDate, DateTime(2026, 12, 20));
      },
    );

    test('a task is validated like a normal task', () async {
      final id = await newProject();
      final plan = TaskFocusPlan(
        focusMinutes: 25,
        shortBreakMinutes: 5,
        longBreakMinutes: 15,
      );
      expect(
        (await commands.addTask(projectId: id, title: ' ')).failureOrNull,
        isNotNull,
      );
      expect(
        (await commands.addTask(
          projectId: id,
          title: 'x',
          details: ProjectTaskDetails(focusPlan: plan),
        )).failureOrNull?.messageKey,
        'projects.validation.invalid_value',
        reason: 'a focus plan needs a duration',
      );
      expect(
        (await commands.addTask(
          projectId: id,
          title: 'x',
          details: ProjectTaskDetails(
            scheduledDate: DateTime(2026, 12, 20),
            targetDeadline: DateTime.utc(2026, 12),
          ),
        )).failureOrNull?.messageKey,
        'projects.validation.invalid_value',
      );
    });

    test(
      'a non-live branch or a missing project is refused as the parent',
      () async {
        final id = await newProject();
        final dead = await branch(id, 'Dead');
        await commands.deleteBranch(dead);
        for (final result in [
          await commands.addBranch(
            projectId: id,
            parentBranchId: dead,
            title: 'x',
          ),
          await commands.addNote(
            projectId: id,
            parentBranchId: dead,
            text: 'x',
          ),
          await commands.addTask(projectId: id, branchId: dead, title: 'x'),
          await commands.addBranch(
            projectId: id,
            parentBranchId: 'nope',
            title: 'x',
          ),
        ]) {
          expect(
            result.failureOrNull?.messageKey,
            'projects.error.invalid_parent',
          );
        }
        final task = await taskIn(id, 'T');
        expect(
          (await commands.addBranch(
            projectId: id,
            parentBranchId: task,
            title: 'x',
          )).failureOrNull,
          isNotNull,
          reason: 'a task is not a parent',
        );
        expect(
          (await commands.addTask(
            projectId: 'missing',
            title: 'x',
          )).failureOrNull?.messageKey,
          'projects.error.not_found',
        );
      },
    );

    test('editBranch and editNote change only their own kind', () async {
      final id = await newProject();
      final b = await branch(id, 'B');
      final n = (await commands.addNote(
        projectId: id,
        text: 'N',
      )).valueOrNull!.id;
      final editedBranch = (await commands.editBranch(
        branchId: b,
        title: 'B2',
        startDate: DateTime(2026, 12, 20),
        deadline: DateTime.utc(2026, 12, 24, 10),
        deadlineUtcOffsetMinutes: 0,
      )).valueOrNull!;
      expect(editedBranch.title, 'B2');
      expect(editedBranch.deadline, DateTime.utc(2026, 12, 24, 10));
      final cleared = (await commands.editBranch(
        branchId: b,
        clearDeadline: true,
        clearStartDate: true,
      )).valueOrNull!;
      expect(cleared.deadline, isNull);
      expect(cleared.startDate, isNull);
      expect(
        (await commands.editNote(noteId: n, text: 'N2')).valueOrNull!.title,
        'N2',
      );
      expect(
        (await commands.editNote(noteId: b, text: 'x')).failureOrNull,
        isNotNull,
      );
      expect(
        (await commands.editBranch(branchId: n, title: 'x')).failureOrNull,
        isNotNull,
      );
    });

    test(
      'deleteBranch deletes branches, notes and tasks under it in one go',
      () async {
        final id = await newProject();
        final keep = await taskIn(id, 'keep');
        final top = await branch(id, 'Top');
        final inner = await branch(id, 'Inner', parent: top);
        await taskIn(id, 't1', branchId: top);
        await taskIn(id, 't2', branchId: inner);
        await commands.addNote(projectId: id, parentBranchId: inner, text: 'n');
        expect((await commands.countTasksUnder(top)).valueOrNull, 2);
        expect((await commands.countTasksUnder(id)).valueOrNull, 3);
        final before = await env.pendingCount();

        final result = await commands.deleteBranch(top);

        expect(result.failureOrNull, isNull);
        expect(await env.pendingCount(), before + 5);
        final after = await tree(id);
        expect(after.nodesIn(null).map((e) => e.id), [keep]);
        expect((await commands.countTasksUnder(top)).failureOrNull, isNotNull);
        expect((await commands.countTasksUnder(id)).valueOrNull, 1);
      },
    );

    test('countTasksUnder fails for an unknown id', () async {
      expect(
        (await commands.countTasksUnder('nope')).failureOrNull?.messageKey,
        'projects.error.not_found',
      );
    });

    test('deleteTask and deleteNote return the deleted version', () async {
      final id = await newProject();
      final t = await taskIn(id, 'T');
      final n = (await commands.addNote(
        projectId: id,
        text: 'N',
      )).valueOrNull!.id;
      final task = (await commands.deleteTask(t)).valueOrNull!;
      final note = (await commands.deleteNote(n)).valueOrNull!;
      expect(task.tasks.single.isDeleted, isTrue);
      expect(note.items.single.isDeleted, isTrue);
      expect((await tree(id)).itemCount, 0);
      expect((await commands.deleteTask(t)).failureOrNull, isNotNull);
      expect((await commands.deleteNote(n)).failureOrNull, isNotNull);
    });

    test('deleteTask refuses a standalone task', () async {
      final standalone = await env.tasks.commitTask(_standalone(env));
      expect(standalone.failureOrNull, isNull);
      expect(
        (await commands.deleteTask(kTasksTestTaskId)).failureOrNull?.messageKey,
        'projects.error.not_found',
      );
    });
  });

  group('restore', () {
    test('brings back a task with every detail and a newer version', () async {
      final id = await newProject();
      final plan = TaskFocusPlan(
        focusMinutes: 25,
        shortBreakMinutes: 5,
        longBreakMinutes: 15,
      );
      final b = await branch(id, 'B');
      final created = (await commands.addTask(
        projectId: id,
        branchId: b,
        title: 'T',
        details: ProjectTaskDetails(
          description: 'desc',
          scheduledDate: DateTime(2026, 12, 20),
          estimatedDurationMinutes: 60,
          focusPlan: plan,
        ),
      )).valueOrNull!;
      env.clock.advance(const Duration(seconds: 1));
      final deleted = (await commands.deleteTask(created.id)).valueOrNull!;
      env.clock.advance(const Duration(seconds: 1));

      final result = await commands.restore(deleted);

      expect(result.failureOrNull, isNull);
      final back = (await env.projects.readTask(
        kTasksTestAccountA,
        created.id,
      )).valueOrNull!;
      expect(back.isDeleted, isFalse);
      expect(back.focusPlan, plan);
      expect(back.description, 'desc');
      expect(back.placement, created.placement);
      expect(back.updatedAt.isAfter(deleted.tasks.single.updatedAt), isTrue);
      expect((await tree(id)).tasksIn(b).single.id, created.id);
      expect(
        (await commands.restore(deleted)).failureOrNull?.messageKey,
        'projects.error.not_deleted',
      );
    });

    test(
      'a note comes back, and goes to the top level when its branch is gone',
      () async {
        final id = await newProject();
        final b = await branch(id, 'B');
        final n = (await commands.addNote(
          projectId: id,
          parentBranchId: b,
          text: 'N',
        )).valueOrNull!;
        final deleted = (await commands.deleteNote(n.id)).valueOrNull!;
        env.clock.advance(const Duration(seconds: 1));
        await commands.deleteBranch(b);
        env.clock.advance(const Duration(seconds: 1));
        expect((await commands.restore(deleted)).failureOrNull, isNull);
        final stored = (await env.projects.readItem(
          kTasksTestAccountA,
          n.id,
        )).valueOrNull!;
        expect(stored.isDeleted, isFalse);
        expect(stored.parentBranchId, isNull);
        expect((await tree(id)).topNotes.single.id, n.id);
      },
    );

    test('a task whose branch is gone returns to the top level', () async {
      final id = await newProject();
      final b = await branch(id, 'B');
      final t = await taskIn(id, 'T', branchId: b);
      final deleted = (await commands.deleteTask(t)).valueOrNull!;
      await commands.deleteBranch(b);
      env.clock.advance(const Duration(seconds: 1));
      expect((await commands.restore(deleted)).failureOrNull, isNull);
      final back = (await tree(id)).topTasks.single;
      expect(back.id, t);
      expect(back.placement!.branchId, isNull);
    });

    test(
      'refuses more than one record, a branch, and a deleted project',
      () async {
        final id = await newProject();
        final b = await branch(id, 'B');
        final t = await taskIn(id, 'T');
        final deletedTask = (await commands.deleteTask(t)).valueOrNull!;
        final deletedBranch = (await env.projects.readItem(
          kTasksTestAccountA,
          b,
        )).valueOrNull!.markDeleted(env.clock.utcNow());
        expect(
          (await commands.restore(
            DeletedProjectRecords(
              tasks: deletedTask.tasks,
              items: [deletedBranch],
            ),
          )).failureOrNull?.messageKey,
          'projects.error.not_restorable',
        );
        expect(
          (await commands.restore(
            DeletedProjectRecords(items: [deletedBranch]),
          )).failureOrNull?.messageKey,
          'projects.error.not_restorable',
        );
        await commands.delete(id);
        expect(
          (await commands.restore(deletedTask)).failureOrNull?.messageKey,
          'projects.error.not_found',
        );
      },
    );
  });

  group('move', () {
    Future<List<String>> order(String projectId, [String? parent]) async =>
        (await tree(projectId)).nodesIn(parent).map((e) => e.id).toList();

    test(
      'reorders among siblings of mixed kinds and moves under a branch',
      () async {
        final id = await newProject();
        final a = await branch(id, 'A');
        final t = await taskIn(id, 'T');
        final n = (await commands.addNote(
          projectId: id,
          text: 'N',
        )).valueOrNull!.id;
        expect(await order(id), [a, t, n]);

        expect((await commands.move(n, beforeId: a)).failureOrNull, isNull);
        expect(await order(id), [n, a, t]);

        expect(
          (await commands.move(t, newParentBranchId: a)).failureOrNull,
          isNull,
        );
        expect(await order(id), [n, a]);
        expect(await order(id, a), [t]);
        expect((await tree(id)).taskById(t)!.placement!.branchId, a);

        expect((await commands.move(t)).failureOrNull, isNull);
        expect(await order(id), [n, a, t]);
      },
    );

    test('a move to the same place writes nothing', () async {
      final id = await newProject();
      final a = await branch(id, 'A');
      final b = await branch(id, 'B');
      final before = await env.pendingCount();
      expect((await commands.move(a, beforeId: b)).failureOrNull, isNull);
      expect((await commands.move(b)).failureOrNull, isNull);
      expect(await env.pendingCount(), before);
    });

    test('a move writes one record and stamps it newer', () async {
      final id = await newProject();
      final a = await branch(id, 'A');
      final b = await branch(id, 'B');
      final c = await branch(id, 'C');
      final before = await env.pendingCount();
      final oldVersion = (await tree(id)).branchById(c)!.updatedAt;
      expect((await commands.move(c, beforeId: b)).failureOrNull, isNull);
      expect(await env.pendingCount(), before + 1);
      expect(
        (await tree(id)).branchById(c)!.updatedAt.isAfter(oldVersion),
        isTrue,
      );
      expect(await order(id), [a, c, b]);
    });

    test('refuses a branch under itself or its descendants', () async {
      final id = await newProject();
      final top = await branch(id, 'Top');
      final inner = await branch(id, 'Inner', parent: top);
      final deep = await branch(id, 'Deep', parent: inner);
      for (final target in [top, inner, deep]) {
        expect(
          (await commands.move(
            top,
            newParentBranchId: target,
          )).failureOrNull?.messageKey,
          'projects.error.invalid_move',
        );
      }
      expect(
        (await commands.move(deep, newParentBranchId: top)).failureOrNull,
        isNull,
        reason: 'up the same chain is fine',
      );
    });

    test(
      'refuses another project, a note or task as parent, a stranger before',
      () async {
        final id = await newProject();
        final other = await newProject('Other');
        final foreign = await branch(other, 'Foreign');
        final a = await branch(id, 'A');
        final t = await taskIn(id, 'T');
        final n = (await commands.addNote(
          projectId: id,
          text: 'N',
        )).valueOrNull!.id;
        for (final parent in [foreign, t, n, 'nope']) {
          expect(
            (await commands.move(
              a,
              newParentBranchId: parent,
            )).failureOrNull?.messageKey,
            'projects.error.invalid_move',
          );
        }
        expect(
          (await commands.move(a, beforeId: foreign)).failureOrNull?.messageKey,
          'projects.error.invalid_move',
        );
        expect((await commands.move(a, beforeId: a)).failureOrNull, isNotNull);
        expect(
          (await commands.move('missing')).failureOrNull?.messageKey,
          'projects.error.not_found',
        );
      },
    );

    test(
      'renumbers the siblings in the same transaction when the gap is gone',
      () async {
        final id = await newProject();
        final a = await branch(id, 'A');
        final b = await branch(id, 'B');
        final t = await taskIn(id, 'T');
        final c = await branch(id, 'C');
        // Squeeze A and B together so no midpoint fits between them.
        final squeezedA = (await tree(id)).branchById(a)!;
        final squeezedB = (await tree(id)).branchById(b)!;
        await env.database.customStatement(
          'UPDATE project_items SET sort_key = 1000.0 WHERE item_id = ?',
          [squeezedA.id],
        );
        await env.database.customStatement(
          'UPDATE project_items SET sort_key = 1000.0000001 WHERE item_id = ?',
          [squeezedB.id],
        );
        final before = await env.pendingCount();
        expect(await order(id), [a, b, t, c]);

        expect((await commands.move(c, beforeId: b)).failureOrNull, isNull);

        expect(await order(id), [a, c, b, t]);
        final keys = (await tree(
          id,
        )).nodesIn(null).map((e) => e.sortKey).toList();
        expect(keys, ProjectOrder.renumbered(4));
        expect(await env.pendingCount(), greaterThan(before + 1));
        final taskKey = (await tree(id)).taskById(t)!.placement!.sortKey;
        expect(taskKey, 4000);
        final versions = await env.database.rawScalar(
          'SELECT count(DISTINCT version_timestamp) FROM pending_changes '
          'WHERE created_at = (SELECT max(created_at) FROM pending_changes)',
        );
        expect(versions, 1, reason: 'one updatedAt for the whole action');
      },
    );

    test('the shared updatedAt is newer than every touched record', () async {
      final id = await newProject();
      final a = await branch(id, 'A');
      final b = await branch(id, 'B');
      // A record from a device whose clock runs ahead of this one.
      final ahead = DateTime.utc(2027);
      await env.database.customStatement(
        'UPDATE project_items SET updated_at = ? WHERE item_id = ?',
        [ahead.toIso8601String(), b],
      );
      expect((await commands.move(b, beforeId: a)).failureOrNull, isNull);
      expect(
        (await tree(id)).branchById(b)!.updatedAt,
        ahead.add(const Duration(microseconds: 1)),
      );
      expect(await order(id), [b, a]);
    });
  });

  group('account', () {
    test(
      'a signed-out session fails every command and writes nothing',
      () async {
        final id = await newProject();
        env.session.accountId = null;
        final results = [
          await commands.create(name: 'x'),
          await commands.edit(projectId: id, name: 'x'),
          await commands.delete(id),
          await commands.addBranch(projectId: id, title: 'x'),
          await commands.addTask(projectId: id, title: 'x'),
          await commands.countTasksUnder(id),
        ];
        for (final result in results) {
          expect(result.failureOrNull, isNotNull);
        }
        expect(await env.pendingCount(), 1);
      },
    );

    test('an expected account that differs is refused', () async {
      final result = await commands.create(
        name: 'x',
        expectedAccountId: kTasksTestAccountB,
      );
      expect(
        result.failureOrNull?.messageKey,
        'projects.auth.sign_in_required',
      );
      expect(await env.pendingCount(), 0);
    });

    test('the account changing after the read writes nothing', () async {
      final id = await newProject();
      final t = await taskIn(id, 'T');
      final before = await env.pendingCount();
      final startCalls = env.session.calls;
      env.session.afterObtain = (call) {
        if (call == startCalls + 1) env.session.accountId = kTasksTestAccountB;
      };
      final result = await commands.deleteTask(t);
      expect(result.failureOrNull, isNotNull);
      env.session.afterObtain = null;
      env.session.accountId = kTasksTestAccountA;
      expect(await env.pendingCount(), before);
      expect((await tree(id)).tasksIn(null).single.isDeleted, isFalse);
    });

    test('another account cannot see or touch the project', () async {
      final id = await newProject();
      env.session.accountId = kTasksTestAccountB;
      expect(
        (await commands.edit(
          projectId: id,
          name: 'x',
        )).failureOrNull?.messageKey,
        'projects.error.not_found',
      );
      expect((await commands.delete(id)).failureOrNull, isNotNull);
      expect(
        (await env.projects.readProject(kTasksTestAccountB, id)).valueOrNull,
        isNull,
      );
    });
  });

  group('rollback', () {
    test(
      'a failure in the middle of a branch delete keeps everything',
      () async {
        final id = await newProject();
        final top = await branch(id, 'Top');
        final inner = await branch(id, 'Inner', parent: top);
        await taskIn(id, 't1', branchId: top);
        await taskIn(id, 't2', branchId: inner);
        final before = await env.pendingCount();

        // Tasks are written first; the first item row then fails.
        env.failOutboxWrites();
        final result = await commands.deleteBranch(top);

        expect(result.failureOrNull, isNotNull);
        env.failOutboxWrites(after: 1000);
        expect(
          await env.pendingCount(),
          before,
          reason: 'task rows rolled back',
        );
        final live = await tree(id);
        expect(live.tasksUnder(top), hasLength(2));
        expect(live.branchById(inner), isNotNull);
      },
    );

    test(
      'a failure in the project row of a project delete keeps everything',
      () async {
        final id = await newProject();
        final b = await branch(id, 'B');
        await taskIn(id, 't', branchId: b);
        final before = await env.pendingCount();
        env.failOutboxWrites(after: 1);
        final result = await commands.delete(id);
        expect(result.failureOrNull, isNotNull);
        env.failOutboxWrites(after: 1000);
        expect(await env.pendingCount(), before);
        expect((await tree(id)).itemCount, 2);
      },
    );

    test('a failed create leaves no row at all', () async {
      env.failOutboxWrites();
      final result = await commands.create(name: 'x');
      expect(result.failureOrNull, isNotNull);
      env.failOutboxWrites(after: 1000);
      expect(await env.database.rawScalar('SELECT count(*) FROM projects'), 0);
      expect(await env.pendingCount(), 0);
    });
  });

  test('never throws, even when the store is closed', () async {
    final id = await newProject();
    await env.database.close();
    final results = [
      await commands.create(name: 'x'),
      await commands.addTask(projectId: id, title: 'x'),
      await commands.countTasksUnder(id),
    ];
    for (final result in results) {
      expect(result.failureOrNull, isNotNull);
    }
    env.path.dispose();
  });

  test('item kinds stay what they were', () async {
    final id = await newProject();
    final n = (await commands.addNote(projectId: id, text: 'N')).valueOrNull!;
    expect(n.kind, ProjectItemKind.note);
  });
}

TaskWriteRequest _standalone(ProjectsTestEnv env) => TaskWriteRequest(
  task: Task.create(
    id: kTasksTestTaskId,
    accountId: kTasksTestAccountA,
    title: 'Standalone',
    scheduledDate: DateTime(2026, 12, 20),
    createdAt: env.clock.utcNow(),
  ),
  operationId: 'standalone-operation',
  kind: ChangeKind.create,
  queuedAt: env.clock.utcNow(),
);
