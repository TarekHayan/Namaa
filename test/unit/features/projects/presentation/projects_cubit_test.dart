import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/projects/presentation/projects_cubit.dart';
import 'package:namma_project/features/projects/presentation/projects_state.dart';

import '../../../../support/projects_ui_support.dart';

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late ProjectsUiEnv env;
  late ProjectsCubit cubit;

  setUp(() {
    env = ProjectsUiEnv();
    cubit = env.projectsCubit();
  });
  tearDown(() => cubit.close());

  test('an empty account is ready and empty', () async {
    await cubit.load(kProjectsUiAccount);
    await settle();
    final state = cubit.state as ProjectsReady;
    expect(state.isEmpty, isTrue);
  });

  test('loads active and finished projects with their counts', () async {
    final a = await env.project('Active');
    final b = await env.project('Done');
    final t1 = await env.task(a, 'one');
    await env.task(a, 'two');
    final t3 = await env.task(b, 'only');
    await env.finish(t1);
    await env.finish(t3);
    await cubit.load(kProjectsUiAccount);
    await settle();
    final state = cubit.state as ProjectsReady;
    expect(state.active.map((s) => s.project.name), ['Active']);
    expect(state.active.single.count.done, 1);
    expect(state.active.single.count.total, 2);
    expect(state.finished.map((s) => s.project.name), ['Done']);
    expect(state.finished.single.finished, isTrue);
  });

  test('a project with only a name is active with no progress', () async {
    await env.project('Empty');
    await cubit.load(kProjectsUiAccount);
    await settle();
    final state = cubit.state as ProjectsReady;
    expect(state.active.single.count.total, 0);
    expect(state.active.single.finished, isFalse);
  });

  test('creating a project shows it and asks for a sync', () async {
    await cubit.load(kProjectsUiAccount);
    await settle();
    final result = await cubit.createProject(name: ' Launch ');
    expect(result.failureOrNull, isNull);
    await settle();
    expect((cubit.state as ProjectsReady).active.single.project.name, 'Launch');
    expect(env.writes, 1);
  });

  test('a blank name fails with its message key and writes nothing', () async {
    await cubit.load(kProjectsUiAccount);
    final result = await cubit.createProject(name: '  ');
    expect(
      result.failureOrNull?.messageKey,
      'projects.validation.name_required',
    );
    expect(env.writes, 0);
  });

  test('an unreadable store gives the failure state, retry recovers', () async {
    env.repository.failReads = true;
    await cubit.load(kProjectsUiAccount);
    await settle();
    expect(cubit.state, isA<ProjectsFailure>());
    env.repository.failReads = false;
    await cubit.retry();
    await settle();
    expect(cubit.state, isA<ProjectsReady>());
  });

  test('another account starts over and sees only its own projects', () async {
    await env.project('Mine');
    await cubit.load(kProjectsUiAccount);
    await settle();
    await cubit.load(kProjectsUiOtherAccount);
    await settle();
    expect((cubit.state as ProjectsReady).isEmpty, isTrue);
  });

  test('a write for a stale account is refused', () async {
    await cubit.load(kProjectsUiOtherAccount);
    final result = await cubit.createProject(name: 'x');
    expect(result.failureOrNull?.messageKey, isNotNull);
    expect(env.writes, 0);
  });
}
