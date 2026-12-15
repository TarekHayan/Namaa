library;

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';

import '../application/overview_ports.dart';
import '../domain/overview_calculator.dart';
import '../domain/overview_models.dart';
import 'overview_state.dart';

/// The «إنجاز» overview v2: a read-only daily secretary reading Tasks,
/// Projects, Habits, Focus and XP through explicit ports and recomputing
/// whenever any stream emits or the local day rolls over at midnight.
final class OverviewCubit extends Cubit<OverviewState> {
  OverviewCubit({
    required OverviewTasksPort tasks,
    required OverviewProjectsPort projects,
    required OverviewHabitsPort habits,
    required OverviewFocusPort focus,
    required OverviewXpPort xp,
    DateTime Function()? now,
  }) : _tasks = tasks,
       _projects = projects,
       _habits = habits,
       _focus = focus,
       _xp = xp,
       _now = now ?? DateTime.now,
       super(const OverviewLoading());

  final OverviewTasksPort _tasks;
  final OverviewProjectsPort _projects;
  final OverviewHabitsPort _habits;
  final OverviewFocusPort _focus;
  final OverviewXpPort _xp;
  final DateTime Function() _now;

  OverviewScope? _scope;
  StreamSubscription<List<OverviewTask>>? _taskSub;
  StreamSubscription<List<OverviewProject>>? _projectSub;
  StreamSubscription<OverviewHabitSnapshot>? _habitSub;
  StreamSubscription<List<OverviewFocusSession>>? _focusSub;
  StreamSubscription<List<OverviewXpAward>>? _xpSub;
  Timer? _dayTimer;

  List<OverviewTask>? _allTasks;
  List<OverviewProject>? _allProjects;
  OverviewHabitSnapshot? _habitSnapshot;
  bool _focusLoaded = false;
  List<OverviewFocusSession> _focusSessions = const [];
  bool _xpLoaded = false;
  List<OverviewXpAward> _xpAwards = const [];

  /// Starts watching [scope]. A second call for the same scope does nothing
  /// unless [force] is set (the retry after a failed load).
  Future<void> load(OverviewScope scope, {bool force = false}) async {
    if (!force && _scope == scope && _taskSub != null) return;
    await _cancel();
    _scope = scope;
    _allTasks = null;
    _allProjects = null;
    _habitSnapshot = null;
    _focusLoaded = false;
    _focusSessions = const [];
    _xpLoaded = false;
    _xpAwards = const [];
    emit(const OverviewLoading());

    _taskSub = _tasks.watchTasks(scope.taskOwnerId).listen((value) {
      _allTasks = value;
      _project();
    }, onError: _observedError);

    _projectSub = _projects.watchProjects(scope.projectOwnerId).listen((value) {
      _allProjects = value;
      _project();
    }, onError: _observedError);

    _habitSub = _habits.watchHabits(scope.habitOwnerId).listen((value) {
      _habitSnapshot = value;
      _project();
    }, onError: _observedError);

    _focusSub = _focus.watchSessions(scope.focusOwnerId).listen((value) {
      _focusSessions = value;
      _focusLoaded = true;
      _project();
    }, onError: _onFocusError);

    _xpSub = _xp.watchAwards(scope.xpOwnerId).listen((value) {
      _xpAwards = value;
      _xpLoaded = true;
      _project();
    }, onError: _observedError);

    _scheduleDayChange();
  }

  /// Stops the midnight timer while no screen shows the overview.
  void pause() {
    _dayTimer?.cancel();
    _dayTimer = null;
  }

  /// Projects for the current day and restarts the midnight timer after
  /// [pause] or an app resume.
  void resume() {
    if (isClosed || _scope == null) return;
    _project();
    _scheduleDayChange();
  }

  Future<void> retry() {
    final scope = _scope;
    return scope == null ? Future.value() : load(scope, force: true);
  }

  void refresh() => _project();

  /// A Focus failure degrades only Focus data to empty instead of blocking the
  /// rest of the overview.
  void _onFocusError(Object error, StackTrace stackTrace) {
    if (isClosed) return;
    _focusSessions = const [];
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
    final projects = _allProjects;
    final snapshot = _habitSnapshot;
    if (isClosed ||
        tasks == null ||
        projects == null ||
        snapshot == null ||
        !_focusLoaded ||
        !_xpLoaded) {
      return;
    }
    final now = _now();
    final today = overviewDateOnly(now);
    final computed = computeOverview(
      OverviewInput(
        now: now,
        tasks: tasks,
        projects: projects,
        habits: snapshot.project(today),
        focusEntries: _focusSessions,
        pointAwards: _xpAwards,
      ),
    );
    emit(OverviewReady(computed));
  }

  void _scheduleDayChange() {
    _dayTimer?.cancel();
    final now = _now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _dayTimer = Timer(next.difference(now) + const Duration(seconds: 1), () {
      _project();
      _scheduleDayChange();
    });
  }

  Future<void> _cancel() async {
    _dayTimer?.cancel();
    _dayTimer = null;
    await _taskSub?.cancel();
    await _projectSub?.cancel();
    await _habitSub?.cancel();
    await _focusSub?.cancel();
    await _xpSub?.cancel();
    _taskSub = null;
    _projectSub = null;
    _habitSub = null;
    _focusSub = null;
    _xpSub = null;
  }

  @override
  Future<void> close() async {
    await _cancel();
    return super.close();
  }
}
