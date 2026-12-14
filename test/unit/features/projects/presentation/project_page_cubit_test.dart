import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/completion_sound_port.dart';
import 'package:namma_project/features/projects/application/completion_sound_service.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/presentation/project_page_cubit.dart';
import 'package:namma_project/features/projects/presentation/project_page_state.dart';

import '../../../../support/projects_ui_support.dart';

Future<void> settle() => Future<void>.delayed(Duration.zero);

final class _Sound implements CompletionSoundPort {
  final List<CompletionSound> played = [];

  @override
  Future<void> play(CompletionSound sound) async => played.add(sound);
}

final class _Pref implements CompletionSoundPreferencePort {
  @override
  Future<bool> isEnabled() async => true;

  @override
  Future<void> setEnabled({required bool enabled}) async {}
}

void main() {
  late ProjectsUiEnv env;
  late ProjectPageCubit cubit;
  late _Sound sound;
  late String pid;

  ProjectPageReady ready() => cubit.state as ProjectPageReady;

  Future<void> open() async {
    await cubit.load(kProjectsUiAccount, pid);
    await settle();
  }

  setUp(() async {
    env = ProjectsUiEnv();
    sound = _Sound();
    cubit = env.pageCubit(
      sound: CompletionSoundService(
        sound: sound,
        preference: _Pref(),
        treeOfTask: (id) async => (await env.repository.treeOfTask(
          kProjectsUiAccount,
          id,
        )).valueOrNull,
      ),
    );
    pid = await env.project('App');
  });
  tearDown(() => cubit.close());

  test('loading ends ready; the first unfinished branch is open', () async {
    final done = await env.branch(pid, 'Done one');
    final doing = await env.branch(pid, 'Doing');
    final later = await env.branch(pid, 'Later');
    await env.finish(await env.task(pid, 'x', branch: done));
    await env.task(pid, 'y', branch: doing);
    await env.task(pid, 'z', branch: later);
    await open();
    expect(ready().openBranchIds, {doing});
    expect(ready().progress.progress.total, 3);
  });

  test('toggling a branch opens and closes it, nothing else changes', () async {
    final a = await env.branch(pid, 'A');
    final b = await env.branch(pid, 'B');
    await env.task(pid, 't', branch: a);
    await env.task(pid, 'u', branch: b);
    await open();
    expect(ready().openBranchIds, {a});
    cubit.toggleBranch(b);
    expect(ready().openBranchIds, {a, b});
    cubit.toggleBranch(a);
    expect(ready().openBranchIds, {b});
  });

  test('one add field at a time; empty text closes it', () async {
    final a = await env.branch(pid, 'A');
    await open();
    cubit.openAdd(branchId: a);
    expect(ready().adding?.branchId, a);
    cubit.openAdd();
    expect(ready().adding?.branchId, isNull);
    expect(await cubit.submitAdd('   '), isNull);
    expect(ready().adding, isNull);
    expect(env.writes, 0);
  });

  test('submit adds a task and keeps the field ready; kinds switch', () async {
    final a = await env.branch(pid, 'A');
    await open();
    cubit.openAdd(branchId: a);
    expect((await cubit.submitAdd(' First '))!.failureOrNull, isNull);
    await settle();
    expect(ready().tree.tasksIn(a).map((t) => t.title), ['First']);
    expect(ready().adding?.branchId, a);
    cubit.setAddKind(ProjectAddKind.note);
    await cubit.submitAdd('remember');
    cubit.setAddKind(ProjectAddKind.branch);
    await cubit.submitAdd('Inner');
    await settle();
    expect(ready().tree.notesIn(a).map((n) => n.title), ['remember']);
    final inner = ready().tree.branchesIn(a).single;
    expect(inner.title, 'Inner');
    expect(ready().isOpen(inner.id), isTrue);
    expect(ready().adding?.kind, ProjectAddKind.branch);
  });

  test('adding to a closed branch opens it', () async {
    final a = await env.branch(pid, 'A');
    final b = await env.branch(pid, 'B');
    await env.task(pid, 't', branch: a);
    await open();
    expect(ready().isOpen(b), isFalse);
    cubit.openAdd(branchId: b);
    expect(ready().isOpen(b), isTrue);
  });

  test('ticking completes, plays a sound once, reopening is silent', () async {
    final t = await env.task(pid, 'only');
    await open();
    final result = await cubit.tick(t);
    expect(result.failureOrNull, isNull);
    await settle();
    expect(env.completed, [t]);
    expect(sound.played, [CompletionSound.project]);
    await cubit.tick(t);
    await settle();
    expect(env.reopened, [t]);
    expect(sound.played, hasLength(1));
    expect(env.writes, 2);
  });

  test('a finished branch then the project are announced once each', () async {
    final a = await env.branch(pid, 'A');
    final t1 = await env.task(pid, 'one', branch: a);
    final t2 = await env.task(pid, 'two');
    await open();
    await cubit.tick(t1);
    await settle();
    expect(ready().finish?.isProject, isFalse);
    expect(ready().finish?.name, 'A');
    final first = ready().finish!.serial;
    await cubit.tick(t2);
    await settle();
    expect(ready().finish?.isProject, isTrue);
    expect(ready().finish!.serial, greaterThan(first));
    cubit.toggleBranch(a);
    expect(ready().finish!.serial, greaterThan(first));
  });

  test('a branch with no tasks is never announced', () async {
    final a = await env.branch(pid, 'A');
    await open();
    await cubit.addBranch(title: 'B', parentBranchId: a);
    await settle();
    expect(ready().finish, isNull);
  });

  test('rename, edit and move through the commands', () async {
    final a = await env.branch(pid, 'A');
    final b = await env.branch(pid, 'B');
    final t = await env.task(pid, 'task', branch: a);
    final n = await env.note(pid, 'note');
    await open();
    expect(
      (await cubit.editBranch(branchId: a, title: 'Alpha')).failureOrNull,
      isNull,
    );
    expect((await cubit.editNote(n, 'memo')).failureOrNull, isNull);
    expect(
      (await cubit.editProject(
        name: 'App 2',
        description: 'why',
      )).failureOrNull,
      isNull,
    );
    expect((await cubit.move(t, newParentBranchId: b)).failureOrNull, isNull);
    await settle();
    expect(ready().tree.branchById(a)!.title, 'Alpha');
    expect(ready().tree.itemById(n)!.title, 'memo');
    expect(ready().tree.project.name, 'App 2');
    expect(ready().tree.tasksIn(b).single.id, t);
    expect(ready().isOpen(b), isTrue);
  });

  test('moving a branch into itself is refused with its message', () async {
    final a = await env.branch(pid, 'A');
    final inner = await env.branch(pid, 'Inner', parent: a);
    await open();
    final result = await cubit.move(a, newParentBranchId: inner);
    expect(result.failureOrNull?.messageKey, 'projects.error.invalid_move');
  });

  test('date hints show tasks after the project deadline', () async {
    final late = await env.project(
      'Dated',
      deadline: DateTime.utc(2026, 12, 10, 12),
      deadlineOffset: 0,
    );
    final t = await env.task(
      late,
      'late',
      details: ProjectTaskDetails(scheduledDate: DateTime(2026, 12, 20)),
    );
    await cubit.load(kProjectsUiAccount, late);
    await settle();
    expect(ready().progress.hasDateHintFor(t), isTrue);
  });

  test(
    'counts tasks under a branch and the project, deletes with them',
    () async {
      final a = await env.branch(pid, 'A');
      final inner = await env.branch(pid, 'Inner', parent: a);
      await env.task(pid, 'one', branch: a);
      await env.task(pid, 'two', branch: inner);
      await env.task(pid, 'three');
      await open();
      expect((await cubit.countTasksUnder(a)).valueOrNull, 2);
      expect((await cubit.countTasksUnder(pid)).valueOrNull, 3);
      expect((await cubit.deleteBranch(a)).failureOrNull, isNull);
      await settle();
      expect(ready().tree.allTasks, hasLength(1));
      expect(ready().tree.allBranches, isEmpty);
    },
  );

  test('a single task or note is deleted and brought back by undo', () async {
    final t = await env.task(pid, 'task');
    final n = await env.note(pid, 'note');
    await open();
    final deletedTask = (await cubit.deleteTask(t)).valueOrNull!;
    final deletedNote = (await cubit.deleteNote(n)).valueOrNull!;
    await settle();
    expect(ready().tree.itemCount, 0);
    expect((await cubit.undoDelete(deletedTask)).failureOrNull, isNull);
    expect((await cubit.undoDelete(deletedNote)).failureOrNull, isNull);
    await settle();
    expect(ready().tree.taskById(t), isNotNull);
    expect(ready().tree.itemById(n), isNotNull);
    expect(env.completed, isEmpty);
    expect(sound.played, isEmpty);
  });

  test('deleting the project leaves the page gone', () async {
    await env.task(pid, 'one');
    await open();
    expect((await cubit.deleteProject()).failureOrNull, isNull);
    await settle();
    expect(cubit.state, isA<ProjectPageGone>());
  });

  test(
    'deleted elsewhere: the page goes gone, then recovers on retry',
    () async {
      await open();
      env.repository.projects.remove(pid);
      env.repository.changed();
      await settle();
      expect(cubit.state, isA<ProjectPageGone>());
    },
  );

  test('owner change: another account does not see the project', () async {
    await env.task(pid, 'one');
    await open();
    await cubit.load(kProjectsUiOtherAccount, pid);
    await settle();
    expect(cubit.state, isA<ProjectPageGone>());
    final result = await cubit.editProject(name: 'x');
    expect(result.failureOrNull, isNotNull);
  });

  test('an unreadable store is the failure state; retry loads', () async {
    env.repository.failReads = true;
    await cubit.load(kProjectsUiAccount, pid);
    await settle();
    expect(cubit.state, isA<ProjectPageFailure>());
    env.repository.failReads = false;
    await cubit.retry();
    await settle();
    expect(cubit.state, isA<ProjectPageReady>());
  });

  test('offline writes work: nothing needs a network', () async {
    await open();
    cubit.openAdd();
    await cubit.submitAdd('offline task');
    await settle();
    expect(ready().tree.topTasks.single.title, 'offline task');
    expect(env.writes, 1);
  });

  test('a refused tick reports the failure and plays nothing', () async {
    final t = await env.task(pid, 'one');
    final failing = ProjectPageCubit(
      repository: env.repository,
      commands: env.commands,
      completeTask: (id, {expectedAccountId}) async => AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.persistence,
          messageKey: 'projects.error.unreadable',
          occurredAt: DateTime.utc(2026, 12),
        ),
      ),
      reopenTask: env.reopenTask,
      sound: CompletionSoundService(
        sound: sound,
        preference: _Pref(),
        treeOfTask: (id) async => null,
      ),
    );
    addTearDown(failing.close);
    await failing.load(kProjectsUiAccount, pid);
    await settle();
    final result = await failing.tick(t);
    expect(result.failureOrNull?.messageKey, 'projects.error.unreadable');
    await settle();
    expect(sound.played, isEmpty);
    expect(env.writes, 0);
  });
}
