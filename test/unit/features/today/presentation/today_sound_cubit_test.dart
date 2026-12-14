import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/today/application/today_calendar_port.dart';
import 'package:namma_project/features/today/application/today_habits_port.dart';
import 'package:namma_project/features/today/application/today_task_sound_port.dart';
import 'package:namma_project/features/today/application/today_tasks_port.dart';
import 'package:namma_project/features/today/application/today_xp_port.dart';
import 'package:namma_project/features/today/domain/today_calendar.dart';
import 'package:namma_project/features/today/domain/today_models.dart';
import 'package:namma_project/features/today/domain/today_scope.dart';
import 'package:namma_project/features/today/presentation/today_cubit.dart';

class _Clock implements TodayCalendarPort {
  @override
  TodayCalendar sample({required int projectionRevision}) => TodayCalendar(
    localDate: TodayLocalDate(2026, 10, 12),
    nowUtc: DateTime.utc(2026, 10, 12, 12),
    utcOffsetMinutes: 0,
    dayStartUtc: DateTime.utc(2026, 10, 12),
    nextDayStartUtc: DateTime.utc(2026, 10, 13),
    projectionRevision: projectionRevision,
  );
}

class _Snapshot implements TodayTaskReadSnapshot {
  _Snapshot({required this.completed});
  @override
  String get ownerId => 'owner';
  final bool completed;
  @override
  List<TodayTaskReference> project(TodayCalendar calendar) => [
    TodayTaskReference(
      taskId: 'task',
      ownerId: 'owner',
      title: 'Task',
      scheduledLocalDate: calendar.localDate,
      scheduledMinuteOfDay: null,
      estimatedDurationMinutes: null,
      isCompleted: completed,
      isUrgentImportant: false,
      isOverdue: false,
      ownerOrder: 0,
      projectName: 'Alpha',
    ),
  ];
}

class _Tasks implements TodayTasksPort {
  _Tasks(this.result);
  final AppResult<void> result;
  final stream = StreamController<TodayTaskReadSnapshot>.broadcast(sync: true);
  @override
  Stream<TodayTaskReadSnapshot> watchTasks(String ownerId) => stream.stream;
  @override
  Future<AppResult<void>> setCompleted({
    required String ownerId,
    required String taskId,
    required TodayLocalDate expectedLocalDate,
    required bool completed,
  }) async => result;
}

class _Habits implements TodayHabitsPort {
  @override
  Stream<TodayHabitReadSnapshot> watchHabits(String ownerId) =>
      const Stream.empty();
  @override
  Future<AppResult<void>> setCompleted({
    required String ownerId,
    required String habitId,
    required TodayLocalDate expectedLocalDate,
    required bool completed,
  }) async => const AppResult.success(null);
}

class _Xp implements TodayXpPort {
  @override
  Stream<List<TodayAwardReference>> watchAwards(String ownerId) =>
      Stream.value([]);
}

class _Sound implements TodayTaskSoundPort {
  final played = <String>[];
  @override
  void onUserCompleted(String taskId) => played.add(taskId);
}

/// 011 T042: the completion sound after a tick on Home.
void main() {
  Future<List<String>> tick({
    required bool completed,
    required bool desired,
    AppResult<void> result = const AppResult.success(null),
  }) async {
    final tasks = _Tasks(result);
    final sound = _Sound();
    final cubit = TodayCubit(
      scope: TodayScope.preview(
        taskOwnerId: 'owner',
        habitOwnerId: 'habit-owner',
        generation: 1,
      ),
      calendar: _Clock(),
      tasks: tasks,
      habits: _Habits(),
      xp: _Xp(),
      sound: sound,
    );
    tasks.stream.add(_Snapshot(completed: completed));
    await cubit.setTaskCompleted('task', desired);
    await cubit.close();
    await tasks.stream.close();
    return sound.played;
  }

  test('a tick on Home plays the sound once', () async {
    expect(await tick(completed: false, desired: true), ['task']);
  });

  test('a reopen on Home is silent', () async {
    expect(await tick(completed: true, desired: false), isEmpty);
  });

  test('a tick that failed is silent', () async {
    final failure = AppResult<void>.failure(
      AppFailure.recoverable(
        category: AppFailureCategory.persistence,
        messageKey: 'x',
        occurredAt: DateTime.utc(2026),
      ),
    );
    expect(
      await tick(completed: false, desired: true, result: failure),
      isEmpty,
    );
  });
}
