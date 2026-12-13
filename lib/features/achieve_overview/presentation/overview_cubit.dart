library;

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';

import '../application/overview_ports.dart';
import '../domain/overview_models.dart';
import 'overview_state.dart';

/// The «إنجاز» overview: today's tasks, today's habits, the latest map and
/// today's Focus, each read through its own port and projected for the current
/// local day. Checking a task or a habit off goes through the owner's own
/// commands.
final class OverviewCubit extends Cubit<OverviewState> {
  OverviewCubit({
    required OverviewTasksPort tasks,
    required OverviewHabitsPort habits,
    required OverviewMapsPort maps,
    required OverviewFocusPort focus,
    DateTime Function()? now,
  }) : _tasks = tasks,
       _habits = habits,
       _maps = maps,
       _focus = focus,
       _now = now ?? DateTime.now,
       super(const OverviewLoading());

  final OverviewTasksPort _tasks;
  final OverviewHabitsPort _habits;
  final OverviewMapsPort _maps;
  final OverviewFocusPort _focus;
  final DateTime Function() _now;

  OverviewScope? _scope;
  StreamSubscription<List<OverviewTask>>? _taskSub;
  StreamSubscription<OverviewHabitSnapshot>? _habitSub;
  StreamSubscription<OverviewMap?>? _mapSub;
  StreamSubscription<OverviewFocus>? _focusSub;
  Timer? _dayTimer;

  List<OverviewTask>? _allTasks;
  OverviewHabitSnapshot? _habitSnapshot;
  bool _mapsLoaded = false;
  OverviewMap? _latestMap;
  bool _focusLoaded = false;
  OverviewFocus _focusData = OverviewFocus.empty;
  String? _focusDateKey;

  /// Starts watching [scope]. A second call for the same scope does nothing
  /// unless [force] is set (the retry after a failed load).
  Future<void> load(OverviewScope scope, {bool force = false}) async {
    if (!force && _scope == scope && _taskSub != null) return;
    await _cancel();
    _scope = scope;
    _allTasks = null;
    _habitSnapshot = null;
    _mapsLoaded = false;
    _latestMap = null;
    _focusLoaded = false;
    _focusData = OverviewFocus.empty;
    final dateKey = overviewDateKey(_today);
    _focusDateKey = dateKey;
    emit(const OverviewLoading());
    _taskSub = _tasks.watchTasks(scope.taskOwnerId).listen((value) {
      _allTasks = value;
      _project();
    }, onError: _observedError);
    _habitSub = _habits.watchHabits(scope.habitOwnerId).listen((value) {
      _habitSnapshot = value;
      _project();
    }, onError: _observedError);
    _mapSub = _maps.watchLatest(scope.mapOwnerId).listen((value) {
      _latestMap = value;
      _mapsLoaded = true;
      _project();
    }, onError: _observedError);
    _subscribeFocus(scope.focusOwnerId, dateKey);
    _scheduleDayChange();
  }

  /// Stops the midnight timer while no screen shows the overview.
  void pause() {
    _dayTimer?.cancel();
    _dayTimer = null;
  }

  /// Projects for the current day and restarts the midnight timer after
  /// [pause] or an app resume (the device clock may have moved on meanwhile).
  void resume() {
    if (isClosed || _scope == null) return;
    refresh();
    _scheduleDayChange();
  }

  Future<void> retry() {
    final scope = _scope;
    return scope == null ? Future.value() : load(scope, force: true);
  }

  /// Projects again for the current day (a completion refused because the
  /// day changed).
  void refresh() {
    _syncFocusDay();
    _project();
  }

  Future<AppResult<OverviewCompletion>> completeTask(OverviewTask task) {
    final scope = _scope;
    return _tasks.complete(
      ownerId: scope!.taskOwnerId,
      taskId: task.id,
      day: _today,
    );
  }

  Future<AppResult<void>> reopenTask(String taskId) {
    final scope = _scope;
    return _tasks.reopen(
      ownerId: scope!.taskOwnerId,
      taskId: taskId,
      day: _today,
    );
  }

  /// The check circle of a habit with a target of one: a tap checks in and a
  /// second tap undoes it.
  Future<AppResult<void>> toggleHabit(OverviewHabit habit) {
    final scope = _scope!;
    return habit.done
        ? _habits.undo(
            ownerId: scope.habitOwnerId,
            habitId: habit.id,
            dateKey: overviewDateKey(_today),
          )
        : _habits.checkIn(
            ownerId: scope.habitOwnerId,
            habitId: habit.id,
            dateKey: overviewDateKey(_today),
          );
  }

  /// «+1» on a counter habit.
  Future<AppResult<void>> incrementHabit(OverviewHabit habit) =>
      _habits.increment(
        ownerId: _scope!.habitOwnerId,
        habitId: habit.id,
        dateKey: overviewDateKey(_today),
      );

  DateTime get _today {
    final now = _now();
    return DateTime(now.year, now.month, now.day);
  }

  void _subscribeFocus(String ownerId, String localDate) {
    _focusSub = _focus.watchFocus(ownerId, localDate: localDate).listen((
      value,
    ) {
      _focusData = value;
      _focusLoaded = true;
      _project();
    }, onError: _onFocusError);
  }

  void _syncFocusDay() {
    final scope = _scope;
    final nextKey = overviewDateKey(_today);
    if (scope == null || nextKey == _focusDateKey) return;
    _focusDateKey = nextKey;
    // Drop the previous day's totals immediately while preserving any live
    // timer until the new day's stream emits.
    _focusData = OverviewFocus(
      todaySessions: 0,
      todayMinutes: 0,
      live: _focusData.live,
    );
    unawaited(_focusSub?.cancel());
    _focusSub = null;
    _subscribeFocus(scope.focusOwnerId, nextKey);
  }

  /// A Focus failure degrades only the Focus card to the empty summary instead
  /// of blocking the rest of the overview.
  void _onFocusError(Object error, StackTrace stackTrace) {
    if (isClosed) return;
    _focusData = OverviewFocus.empty;
    _focusLoaded = true;
    _project();
  }

  void _observedError(Object error, StackTrace stackTrace) {
    if (isClosed) return;
    emit(
      OverviewFailure(
        AppFailure.recoverable(
          category: AppFailureCategory.persistence,
          messageKey: 'overview.error.load',
          occurredAt: DateTime.now().toUtc(),
        ),
      ),
    );
  }

  void _project() {
    final tasks = _allTasks;
    final snapshot = _habitSnapshot;
    if (isClosed ||
        tasks == null ||
        snapshot == null ||
        !_mapsLoaded ||
        !_focusLoaded) {
      return;
    }
    final today = _today;
    final todays = [
      for (final task in tasks)
        if (task.isOn(today)) task,
    ];
    // Timed tasks first, by time; then the «افعل أولاً» ones; then the rest in
    // the owner's order. A stable sort keeps the owner's order within a rank.
    final indexed = [for (var i = 0; i < todays.length; i++) (i, todays[i])];
    indexed.sort((a, b) {
      final x = a.$2;
      final y = b.$2;
      final xt = x.scheduledMinuteOfDay;
      final yt = y.scheduledMinuteOfDay;
      if (xt != null && yt != null && xt != yt) return xt.compareTo(yt);
      if ((xt == null) != (yt == null)) return xt == null ? 1 : -1;
      if (x.isUrgentImportant != y.isUrgentImportant) {
        return x.isUrgentImportant ? -1 : 1;
      }
      return a.$1.compareTo(b.$1);
    });
    emit(
      OverviewReady(
        today: today,
        todayTasks: [for (final entry in indexed) entry.$2],
        habits: snapshot.project(overviewDateKey(today)),
        latestMap: _latestMap,
        totalTasks: tasks.length,
        focus: _focusData,
      ),
    );
  }

  void _scheduleDayChange() {
    _dayTimer?.cancel();
    final now = _now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _dayTimer = Timer(next.difference(now) + const Duration(seconds: 1), () {
      _syncFocusDay();
      _project();
      _scheduleDayChange();
    });
  }

  Future<void> _cancel() async {
    _dayTimer?.cancel();
    _dayTimer = null;
    await _taskSub?.cancel();
    await _habitSub?.cancel();
    await _mapSub?.cancel();
    await _focusSub?.cancel();
    _taskSub = null;
    _habitSub = null;
    _mapSub = null;
    _focusSub = null;
  }

  @override
  Future<void> close() async {
    await _cancel();
    return super.close();
  }
}
