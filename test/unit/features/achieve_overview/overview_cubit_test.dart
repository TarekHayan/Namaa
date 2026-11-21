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
    h.tasks.source.close();
    h.habits.source.close();
    h.maps.source.close();
  });

  Future<OverviewReady> ready() async {
    await h.cubit.load(kOverviewTestScope);
    await pumpEventQueue();
    final state = h.cubit.state;
    expect(state, isA<OverviewReady>());
    return state as OverviewReady;
  }

  test('starts loading and waits for every source', () async {
    await h.cubit.load(kOverviewTestScope);
    expect(h.cubit.state, isA<OverviewLoading>());
    h.tasks.emit([overviewTask('a')]);
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewLoading>());
    h.habits.emit(const []);
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewLoading>());
    h.maps.emit(null);
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewReady>());
  });

  test('projects today only, with its counts', () async {
    h.seed(
      tasks: [
        overviewTask('a', done: true),
        overviewTask('b'),
        overviewTask('c'),
        overviewTask('tomorrow', day: DateTime(2026, 11, 20)),
      ],
    );
    final s = await ready();
    expect(s.today, DateTime(2026, 11, 19));
    expect(s.scheduledToday, 3);
    expect(s.completedToday, 1);
    expect(s.openToday, 2);
    expect(s.allDone, isFalse);
    expect(s.totalTasks, 4);
    expect(s.isNewUser, isFalse);
  });

  test(
    'orders timed tasks first, then «افعل أولاً», then the owner order',
    () async {
      h.seed(
        tasks: [
          overviewTask('plain-1'),
          overviewTask('first', first: true),
          overviewTask('late', minute: 15 * 60),
          overviewTask('plain-2'),
          overviewTask('early', minute: 9 * 60),
        ],
      );
      final s = await ready();
      expect(
        [for (final task in s.todayTasks) task.id],
        ['early', 'late', 'first', 'plain-1', 'plain-2'],
      );
    },
  );

  test('all done needs tasks today and none open', () async {
    h.seed(
      tasks: [overviewTask('a', done: true), overviewTask('b', done: true)],
    );
    expect((await ready()).allDone, isTrue);
    h.tasks.emit([overviewTask('a', done: true), overviewTask('b')]);
    await pumpEventQueue();
    expect((h.cubit.state as OverviewReady).allDone, isFalse);
    h.tasks.emit([overviewTask('later', day: DateTime(2026, 12))]);
    await pumpEventQueue();
    final s = h.cubit.state as OverviewReady;
    expect(s.scheduledToday, 0);
    expect(s.allDone, isFalse);
  });

  test('a new user has no tasks, habits or maps at all', () async {
    h.seed();
    expect((await ready()).isNewUser, isTrue);
    h.maps.emit(
      const OverviewMap(
        id: 'm',
        title: 'Map',
        nodeCount: 1,
        completedCount: 0,
        progressPercent: 0,
      ),
    );
    await pumpEventQueue();
    expect((h.cubit.state as OverviewReady).isNewUser, isFalse);
  });

  test('due habits and how many are done', () async {
    h.seed(
      habits: [
        overviewHabit('a', done: true),
        overviewHabit('b'),
        overviewHabit('c', due: false),
      ],
    );
    final s = await ready();
    expect(s.dueHabitCount, 2);
    expect(s.doneHabitCount, 1);
    expect([for (final habit in s.dueHabits) habit.id], ['a', 'b']);
  });

  test('a source error is a failure that a retry recovers from', () async {
    h.seed(tasks: [overviewTask('a')]);
    await h.cubit.load(kOverviewTestScope);
    await pumpEventQueue();
    h.habits.source.addError(StateError('boom'));
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewFailure>());
    await h.cubit.retry();
    await pumpEventQueue();
    expect(h.cubit.state, isA<OverviewReady>());
  });

  test('loading the same scope again does nothing', () async {
    h.seed(tasks: [overviewTask('a')]);
    final first = await ready();
    await h.cubit.load(kOverviewTestScope);
    expect(identical(h.cubit.state, first), isTrue);
  });

  test('actions go to the owner of each source', () async {
    h.seed(tasks: [overviewTask('a')], habits: [overviewHabit('h')]);
    final s = await ready();
    expect(
      (await h.cubit.completeTask(s.todayTasks.single)).valueOrNull?.xp,
      20,
    );
    expect(h.tasks.completed, ['a']);
    await h.cubit.reopenTask('a');
    expect(h.tasks.reopened, ['a']);
    await h.cubit.toggleHabit(s.habits.single);
    expect(h.habits.checkedIn, ['h@2026-11-19']);
    await h.cubit.incrementHabit(s.habits.single);
    expect(h.habits.incremented, ['h']);
  });

  test('the preview keeps its own owner for habits', () async {
    const scope = OverviewScope(
      taskOwnerId: 'tasks',
      habitOwnerId: 'habits',
      mapOwnerId: 'tasks',
    );
    expect(scope.habitOwnerId, isNot(scope.taskOwnerId));
    expect(
      const OverviewScope.account('x'),
      const OverviewScope(taskOwnerId: 'x', habitOwnerId: 'x', mapOwnerId: 'x'),
    );
  });

  test('a new day projects again at midnight', () {
    fakeAsync((async) {
      var now = DateTime(2026, 11, 19, 23, 59, 30);
      final cubit = OverviewCubit(
        tasks: h.tasks,
        habits: h.habits,
        maps: h.maps,
        now: () => now,
      );
      h.tasks.emit([
        overviewTask('today'),
        overviewTask('tomorrow', day: DateTime(2026, 11, 20)),
      ]);
      h.habits.emit(const []);
      h.maps.emit(null);
      cubit.load(kOverviewTestScope);
      async.flushMicrotasks();
      expect(
        [for (final t in (cubit.state as OverviewReady).todayTasks) t.id],
        ['today'],
      );
      now = DateTime(2026, 11, 20, 0, 0, 40);
      async.elapse(const Duration(minutes: 1));
      expect(
        [for (final t in (cubit.state as OverviewReady).todayTasks) t.id],
        ['tomorrow'],
      );
      cubit.close();
      async.flushMicrotasks();
    });
  });

  test('overviewDateKey is the Habits key', () {
    expect(overviewDateKey(DateTime(2026, 3, 5)), '2026-03-05');
  });
}
