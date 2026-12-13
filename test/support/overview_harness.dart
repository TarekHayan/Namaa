import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/habits_strings_adapter.dart';
import 'package:namma_project/app/l10n/overview_strings_adapter.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/achieve_overview/application/overview_ports.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_cubit.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_screen.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_state.dart';

const String kOverviewTestOwner = 'owner-1';
const OverviewScope kOverviewTestScope = OverviewScope.account(
  kOverviewTestOwner,
);

/// The day the overview tests run on.
final DateTime kOverviewToday = DateTime(2026, 11, 19);

OverviewTask overviewTask(
  String id, {
  String? title,
  DateTime? day,
  int? minute,
  bool done = false,
  bool first = false,
}) => OverviewTask(
  id: id,
  title: title ?? 'Task $id',
  scheduledDate: day ?? kOverviewToday,
  scheduledMinuteOfDay: minute,
  isCompleted: done,
  isUrgentImportant: first,
);

OverviewHabit overviewHabit(
  String id, {
  String? name,
  bool done = false,
  bool due = true,
  int target = 1,
  int count = 0,
  int streak = 0,
}) => OverviewHabit(
  id: id,
  name: name ?? 'Habit $id',
  weekdays: const {1, 2, 3, 4, 5, 6, 7},
  streak: streak,
  target: target,
  count: count,
  done: done,
  due: due,
);

class _Snapshot implements OverviewHabitSnapshot {
  _Snapshot(this.habits);

  final List<OverviewHabit> habits;

  @override
  List<OverviewHabit> project(String dateKey) => habits;
}

/// A broadcast source that hands each new listener the last value first, like
/// a repository stream, without async generators (they need the event loop
/// to cancel, which a widget test's tear-down does not have).
class ReplaySource<T> {
  final StreamController<T> controller = StreamController<T>.broadcast();
  bool hasValue = false;
  T? last;

  void emit(T value) {
    hasValue = true;
    last = value;
    controller.add(value);
  }

  void addError(Object error) => controller.addError(error);

  Stream<T> stream() {
    late StreamController<T> out;
    StreamSubscription<T>? sub;
    out = StreamController<T>(
      onListen: () {
        if (hasValue) out.add(last as T);
        sub = controller.stream.listen(out.add, onError: out.addError);
      },
      onCancel: () => sub?.cancel(),
    );
    return out.stream;
  }

  void close() => unawaited(controller.close());
}

class FakeOverviewTasks implements OverviewTasksPort {
  final ReplaySource<List<OverviewTask>> source =
      ReplaySource<List<OverviewTask>>();
  final List<String> completed = [];
  final List<String> reopened = [];
  final List<DateTime> days = [];
  AppFailure? failWith;
  int xp = 20;

  /// Emits a new list, as the repository does after a change.
  void emit(List<OverviewTask> tasks) => source.emit(tasks);

  @override
  Stream<List<OverviewTask>> watchTasks(String ownerId) => source.stream();

  @override
  Future<AppResult<OverviewCompletion>> complete({
    required String ownerId,
    required String taskId,
    required DateTime day,
  }) async {
    final failure = failWith;
    if (failure != null) return AppResult.failure(failure);
    completed.add(taskId);
    days.add(day);
    return AppResult.success(OverviewCompletion(xp: xp));
  }

  @override
  Future<AppResult<void>> reopen({
    required String ownerId,
    required String taskId,
    required DateTime day,
  }) async {
    reopened.add(taskId);
    return const AppResult.success(null);
  }
}

class FakeOverviewHabits implements OverviewHabitsPort {
  final ReplaySource<OverviewHabitSnapshot> source =
      ReplaySource<OverviewHabitSnapshot>();
  final List<String> checkedIn = [];
  final List<String> undone = [];
  final List<String> incremented = [];

  void emit(List<OverviewHabit> habits) => source.emit(_Snapshot(habits));

  @override
  Stream<OverviewHabitSnapshot> watchHabits(String ownerId) => source.stream();

  @override
  Future<AppResult<void>> checkIn({
    required String ownerId,
    required String habitId,
    required String dateKey,
  }) async {
    checkedIn.add('$habitId@$dateKey');
    return const AppResult.success(null);
  }

  @override
  Future<AppResult<void>> undo({
    required String ownerId,
    required String habitId,
    required String dateKey,
  }) async {
    undone.add(habitId);
    return const AppResult.success(null);
  }

  @override
  Future<AppResult<void>> increment({
    required String ownerId,
    required String habitId,
    required String dateKey,
  }) async {
    incremented.add(habitId);
    return const AppResult.success(null);
  }
}

class FakeOverviewMaps implements OverviewMapsPort {
  final ReplaySource<OverviewMap?> source = ReplaySource<OverviewMap?>();

  void emit(OverviewMap? map) => source.emit(map);

  @override
  Stream<OverviewMap?> watchLatest(String ownerId) => source.stream();
}

class FakeOverviewFocus implements OverviewFocusPort {
  final ReplaySource<OverviewFocus> source = ReplaySource<OverviewFocus>();
  final List<({String ownerId, String localDate})> watched = [];
  final Map<String, OverviewFocus> byDay = {};

  void emit(OverviewFocus focus) => source.emit(focus);

  @override
  Stream<OverviewFocus> watchFocus(
    String ownerId, {
    required String localDate,
  }) {
    watched.add((ownerId: ownerId, localDate: localDate));
    final seeded = byDay[localDate];
    if (seeded != null) {
      source.emit(seeded);
    }
    return source.stream();
  }
}

/// One overview with fake ports, mounted in the app theme.
class OverviewHarness {
  OverviewHarness({DateTime? now}) : now = now ?? DateTime(2026, 11, 19, 20) {
    cubit = OverviewCubit(
      tasks: tasks,
      habits: habits,
      maps: maps,
      focus: focus,
      now: () => this.now,
    );
  }

  final DateTime now;
  final FakeOverviewTasks tasks = FakeOverviewTasks();
  final FakeOverviewHabits habits = FakeOverviewHabits();
  final FakeOverviewMaps maps = FakeOverviewMaps();
  final FakeOverviewFocus focus = FakeOverviewFocus();
  late final OverviewCubit cubit;

  final List<String> opened = [];

  /// Gives every source its first value.
  void seed({
    List<OverviewTask> tasks = const [],
    List<OverviewHabit> habits = const [],
    OverviewMap? map,
    OverviewFocus focus = OverviewFocus.empty,
  }) {
    this.tasks.emit(tasks);
    this.habits.emit(habits);
    maps.emit(map);
    this.focus.emit(focus);
  }

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
    Size size = const Size(390, 844),
    double textScale = 1,
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });
    // Nothing here is awaited: a widget test's tear-down has no event loop to
    // finish a cancel with, and awaiting one would hang the test.
    addTearDown(() {
      cubit.pause();
      unawaited(cubit.close());
      tasks.source.close();
      habits.source.close();
      maps.source.close();
      focus.source.close();
    });
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: AppTheme.namaa,
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        home: AppWorldTheme(
          world: AppWorld.achieve,
          child: Scaffold(
            body: OverviewScreen(
              cubit: cubit,
              scope: kOverviewTestScope,
              stringsResolver: resolveOverviewStrings,
              habitsStringsResolver: resolveHabitsStrings,
              clock: () => now,
              onOpenTasks: () => opened.add('tasks'),
              onOpenHabits: () => opened.add('habits'),
              onOpenLatestMap: () => opened.add('map'),
              onOpenFocus: () => opened.add('focus'),
              onAddFirstTask: () => opened.add('first task'),
            ),
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
}
