import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_cubit.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_state.dart';

import '../../../support/overview_harness.dart';

void main() {
  late OverviewHarness h;

  setUp(() => h = OverviewHarness());

  tearDown(() async {
    await h.cubit.close();
    h.closeSources();
  });

  Future<OverviewReady> ready() async {
    await h.cubit.load(kOverviewTestScope);
    await pumpEventQueue();
    final state = h.cubit.state;
    expect(state, isA<OverviewReady>());
    return state as OverviewReady;
  }

  test('starts loading and waits for all five sources', () async {
    await h.cubit.load(kOverviewTestScope);
    expect(h.cubit.state, isA<OverviewLoading>());
    h.tasks.emit([overviewTask('a')]);
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewLoading>());
    h.projects.emit(const []);
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewLoading>());
    h.habits.emit(const []);
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewLoading>());
    h.focus.emit(const []);
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewLoading>());
    h.xp.emit(const []);
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewReady>());
  });

  test('computes snapshot and updates when any stream changes', () async {
    h.seed(
      tasks: [
        overviewTask('a', done: true, completedAtUtc: h.now.toUtc()),
        overviewTask('b'),
      ],
    );
    final s1 = await ready();
    expect(s1.snapshot.tasksTotalToday, 2);
    expect(s1.snapshot.tasksDoneToday, 1);

    h.tasks.emit([
      overviewTask('a', done: true, completedAtUtc: h.now.toUtc()),
      overviewTask('b', done: true, completedAtUtc: h.now.toUtc()),
    ]);
    await pumpEventQueue();
    final s2 = h.cubit.state as OverviewReady;
    expect(s2.snapshot.tasksDoneToday, 2);
    expect(s2.snapshot.mode, OverviewPageMode.allDone);
  });

  test('a core source error emits failure and retry recovers', () async {
    h.seed(tasks: [overviewTask('a')]);
    await ready();
    h.habits.source.addError(StateError('boom'));
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewFailure>());

    await h.cubit.retry();
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewReady>());
  });

  test('loading the same scope again is a no-op', () async {
    h.seed(tasks: [overviewTask('a')]);
    final first = await ready();
    await h.cubit.load(kOverviewTestScope);
    expect(identical(h.cubit.state, first), isTrue);
  });

  test('a failed Focus source degrades gracefully without blocking', () async {
    h.tasks.emit([overviewTask('a')]);
    h.projects.emit(const []);
    h.habits.emit(const []);
    h.xp.emit(const []);
    await h.cubit.load(kOverviewTestScope);
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewLoading>());

    h.focus.source.addError(StateError('focus failed'));
    await pumpEventQueue();

    final s = h.cubit.state as OverviewReady;
    expect(s.snapshot.todayGroups.single.rows.single.id, 'a');
    expect(
      s.snapshot.numberCards.any((c) => c.kind == OverviewNumberCardKind.focus),
      isFalse,
    );
  });

  test('resume after pause projects the new day and restarts the timer', () {
    fakeAsync((async) {
      var now = DateTime(2026, 12, 15, 23);
      final cubit = OverviewCubit(
        tasks: h.tasks,
        projects: h.projects,
        habits: h.habits,
        focus: h.focus,
        xp: h.xp,
        now: () => now,
      );
      h.tasks.emit([
        overviewTask('today', day: DateTime(2026, 12, 15)),
        overviewTask('tomorrow', day: DateTime(2026, 12, 16)),
        overviewTask('after', day: DateTime(2026, 12, 17)),
      ]);
      h.projects.emit(const []);
      h.habits.emit(const []);
      h.focus.emit(const []);
      h.xp.emit(const []);
      cubit.load(kOverviewTestScope);
      async.flushMicrotasks();
      cubit.pause();

      now = DateTime(2026, 12, 16, 8);
      async.elapse(const Duration(hours: 9));
      expect(
        (cubit.state as OverviewReady).snapshot.todayGroups
            .firstWhere((g) => g.kind == OverviewTodayGroupKind.todayTasks)
            .rows
            .single
            .id,
        'today',
      );

      cubit.resume();
      async.flushMicrotasks();
      expect(
        (cubit.state as OverviewReady).snapshot.todayGroups
            .firstWhere((g) => g.kind == OverviewTodayGroupKind.todayTasks)
            .rows
            .single
            .id,
        'tomorrow',
      );

      now = DateTime(2026, 12, 17, 0, 0, 40);
      async.elapse(const Duration(days: 1));
      expect(
        (cubit.state as OverviewReady).snapshot.todayGroups
            .firstWhere((g) => g.kind == OverviewTodayGroupKind.todayTasks)
            .rows
            .single
            .id,
        'after',
      );

      cubit.close();
      async.flushMicrotasks();
    });
  });

  test('midnight rollover projects again without re-subscribing', () {
    fakeAsync((async) {
      var now = DateTime(2026, 12, 15, 23, 59, 30);
      final cubit = OverviewCubit(
        tasks: h.tasks,
        projects: h.projects,
        habits: h.habits,
        focus: h.focus,
        xp: h.xp,
        now: () => now,
      );
      h.tasks.emit([
        overviewTask('today', day: DateTime(2026, 12, 15)),
        overviewTask('tomorrow', day: DateTime(2026, 12, 16)),
      ]);
      h.projects.emit(const []);
      h.habits.emit(const []);
      h.focus.emit(const []);
      h.xp.emit(const []);
      cubit.load(kOverviewTestScope);
      async.flushMicrotasks();

      now = DateTime(2026, 12, 16, 0, 0, 40);
      async.elapse(const Duration(minutes: 1));
      expect(
        (cubit.state as OverviewReady).snapshot.today,
        DateTime(2026, 12, 16),
      );
      expect(
        (cubit.state as OverviewReady).snapshot.todayGroups
            .firstWhere((g) => g.kind == OverviewTodayGroupKind.todayTasks)
            .rows
            .single
            .id,
        'tomorrow',
      );

      cubit.close();
      async.flushMicrotasks();
    });
  });

  test('OverviewScope value equality', () {
    const scope = OverviewScope(
      taskOwnerId: 't',
      projectOwnerId: 'p',
      habitOwnerId: 'h',
      focusOwnerId: 'f',
      xpOwnerId: 'x',
    );
    expect(scope, isNot(const OverviewScope.account('t')));
    expect(
      const OverviewScope.account('x'),
      const OverviewScope(
        taskOwnerId: 'x',
        projectOwnerId: 'x',
        habitOwnerId: 'x',
        focusOwnerId: 'x',
        xpOwnerId: 'x',
      ),
    );
  });
}
