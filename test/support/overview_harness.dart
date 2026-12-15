import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/overview_strings_adapter.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/features/achieve_overview/application/overview_ports.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_cubit.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_screen.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_state.dart';

const String kOverviewTestOwner = 'owner-1';
const OverviewScope kOverviewTestScope = OverviewScope.account(
  kOverviewTestOwner,
);

/// The day the overview tests run on (Tuesday 15 December 2026).
final DateTime kOverviewToday = DateTime(2026, 12, 15);

OverviewTask overviewTask(
  String id, {
  String? title,
  DateTime? day,
  int? minute,
  bool done = false,
  OverviewPriority priority = OverviewPriority.schedule,
  DateTime? completedAtUtc,
  DateTime? createdAtUtc,
  DateTime? deadlineUtc,
  String? projectId,
  String? projectName,
}) => OverviewTask(
  id: id,
  title: title ?? 'Task $id',
  scheduledDate: day ?? kOverviewToday,
  scheduledMinuteOfDay: minute,
  isCompleted: done,
  priority: priority,
  completedAtUtc: completedAtUtc,
  createdAtUtc: createdAtUtc ?? kOverviewToday.toUtc(),
  deadlineUtc: deadlineUtc,
  projectId: projectId,
  projectName: projectName,
);

OverviewHabit overviewHabit(
  String id, {
  String? name,
  bool done = false,
  bool due = true,
  int target = 1,
  int count = 0,
  int streak = 0,
  DateTime? earliestDate,
  List<OverviewHabitDayStatus> recentDays = const [],
}) => OverviewHabit(
  id: id,
  name: name ?? 'Habit $id',
  target: target,
  todayCount: count,
  todayDone: done,
  todayDue: due,
  streak: streak,
  earliestDate: earliestDate ?? kOverviewToday,
  recentDays: recentDays.isNotEmpty
      ? recentDays
      : [OverviewHabitDayStatus(date: kOverviewToday, due: due, done: done)],
);

OverviewProject overviewProject(
  String id, {
  String? name,
  int doneTasks = 1,
  int totalTasks = 3,
  bool isFinished = false,
  DateTime? createdAtUtc,
  DateTime? finishedAtUtc,
  DateTime? deadlineDay,
  String? nextOpenTaskTitle,
  List<DateTime> openDates = const [],
}) => OverviewProject(
  id: id,
  name: name ?? 'Project $id',
  doneTasks: doneTasks,
  totalTasks: totalTasks,
  isFinished: isFinished,
  createdAtUtc: createdAtUtc ?? kOverviewToday.toUtc(),
  finishedAtUtc: finishedAtUtc,
  deadlineDay: deadlineDay,
  nextOpenTaskTitle: nextOpenTaskTitle,
  openDates: openDates,
);

class _Snapshot implements OverviewHabitSnapshot {
  _Snapshot(this.habits);

  final List<OverviewHabit> habits;

  @override
  List<OverviewHabit> project(DateTime today) => habits;
}

/// Broadcast source that replays its last value to each new listener.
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

  void emit(List<OverviewTask> tasks) => source.emit(tasks);

  @override
  Stream<List<OverviewTask>> watchTasks(String ownerId) => source.stream();
}

class FakeOverviewProjects implements OverviewProjectsPort {
  final ReplaySource<List<OverviewProject>> source =
      ReplaySource<List<OverviewProject>>();

  void emit(List<OverviewProject> projects) => source.emit(projects);

  @override
  Stream<List<OverviewProject>> watchProjects(String ownerId) =>
      source.stream();
}

class FakeOverviewHabits implements OverviewHabitsPort {
  final ReplaySource<OverviewHabitSnapshot> source =
      ReplaySource<OverviewHabitSnapshot>();

  void emit(List<OverviewHabit> habits) => source.emit(_Snapshot(habits));

  void emitSnapshot(OverviewHabitSnapshot snapshot) => source.emit(snapshot);

  @override
  Stream<OverviewHabitSnapshot> watchHabits(String ownerId) => source.stream();
}

class FakeOverviewFocus implements OverviewFocusPort {
  final ReplaySource<List<OverviewFocusSession>> source =
      ReplaySource<List<OverviewFocusSession>>();

  void emit(List<OverviewFocusSession> sessions) => source.emit(sessions);

  @override
  Stream<List<OverviewFocusSession>> watchSessions(String ownerId) =>
      source.stream();
}

class FakeOverviewXp implements OverviewXpPort {
  final ReplaySource<List<OverviewXpAward>> source =
      ReplaySource<List<OverviewXpAward>>();

  void emit(List<OverviewXpAward> awards) => source.emit(awards);

  @override
  Stream<List<OverviewXpAward>> watchAwards(String ownerId) => source.stream();
}

/// One overview with fake ports, mounted in the app theme.
class OverviewHarness {
  OverviewHarness({DateTime? now}) : now = now ?? DateTime(2026, 12, 15, 20) {
    cubit = OverviewCubit(
      tasks: tasks,
      projects: projects,
      habits: habits,
      focus: focus,
      xp: xp,
      now: () => this.now,
    );
  }

  DateTime now;
  final FakeOverviewTasks tasks = FakeOverviewTasks();
  final FakeOverviewProjects projects = FakeOverviewProjects();
  final FakeOverviewHabits habits = FakeOverviewHabits();
  final FakeOverviewFocus focus = FakeOverviewFocus();
  final FakeOverviewXp xp = FakeOverviewXp();
  late final OverviewCubit cubit;

  final List<String> opened = [];

  /// Gives every source its first value.
  void seed({
    List<OverviewTask> tasks = const [],
    List<OverviewProject> projects = const [],
    List<OverviewHabit> habits = const [],
    List<OverviewFocusSession> focusEntries = const [],
    List<OverviewXpAward> pointAwards = const [],
  }) {
    this.tasks.emit(tasks);
    this.projects.emit(projects);
    this.habits.emit(habits);
    focus.emit(focusEntries);
    xp.emit(pointAwards);
  }

  void closeSources() {
    tasks.source.close();
    projects.source.close();
    habits.source.close();
    focus.source.close();
    xp.source.close();
  }

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
    Size size = const Size(390, 844),
    double textScale = 1,
    bool disableAnimations = false,
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });
    addTearDown(() {
      cubit.pause();
      unawaited(cubit.close());
      closeSources();
    });
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          disableAnimations: disableAnimations,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          locale: locale,
          theme: AppTheme.namaa,
          supportedLocales: FoundationLocalizations.supportedLocales,
          localizationsDelegates:
              FoundationLocalizations.localizationsDelegates,
          home: AppWorldTheme(
            world: AppWorld.achieve,
            child: Scaffold(
              body: OverviewScreen(
                cubit: cubit,
                scope: kOverviewTestScope,
                stringsResolver: resolveOverviewStrings,
                clock: () => now,
                onOpenTasks: () => opened.add('tasks'),
                onOpenProject: (id) => opened.add('project:$id'),
                onOpenAllProjects: () => opened.add('allProjects'),
                onOpenHabits: () => opened.add('habits'),
                onOpenFocus: () => opened.add('focus'),
              ),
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
