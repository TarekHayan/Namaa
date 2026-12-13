import 'dart:async';

import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_task_actions_port.dart';
import 'package:namma_project/features/focus/application/focus_task_plan_state_port.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';
import 'package:namma_project/features/focus/domain/focus_task_schedule.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

/// App-lifetime owner of what a task's focus setup does to the timer (010,
/// 2026-12-13), so it works on any page and while the Focus page is closed:
///
/// - while the timer is idle, the linked task's setup lends it its lengths
///   (the next session, a full one or only what is left, and the two breaks);
///   the user's own lengths are kept on the device meanwhile and given back
///   when the task is unlinked, finished or has no setup;
/// - after each focus session of such a task the next break is selected (long
///   after every N-th session);
/// - after the last session the user's lengths are back and a pending
///   «المهمة خلصت؟» question is kept on the device until it is answered;
/// - a linked task with no estimated duration asks the same question after
///   every completed focus session.
///
/// It only listens to [FocusTimerService]; how sessions are recorded, XP and
/// sync are unchanged. The window that asks the question lives in the app
/// frame and reads [pendingDone].
final class FocusTaskPlanCoordinator {
  FocusTaskPlanCoordinator({
    required FocusTimerService service,
    required FocusTasksPort tasks,
    required FocusSessionRepository sessions,
    required FocusTaskPlanStatePort store,
    FocusTaskActionsPort? actions,
  }) : _service = service,
       _tasks = tasks,
       _sessions = sessions,
       _store = store,
       _actions = actions {
    _viewSub = _service.state.listen(_onView);
    _eventSub = _service.events.listen(_onEvent);
    _onView(_service.current);
  }

  final FocusTimerService _service;
  final FocusTasksPort _tasks;
  final FocusSessionRepository _sessions;
  final FocusTaskPlanStatePort _store;
  final FocusTaskActionsPort? _actions;

  final StreamController<FocusPendingDone?> _pendingController =
      StreamController<FocusPendingDone?>.broadcast();

  StreamSubscription<FocusTimerView>? _viewSub;
  StreamSubscription<FocusEvent>? _eventSub;
  StreamSubscription<List<FocusTaskOption>>? _tasksSub;
  StreamSubscription<Map<String, int>>? _minutesSub;

  String? _owner;
  int _generation = 0;
  bool _disposed = false;
  bool _stateLoaded = false;
  bool _tasksLoaded = false;
  bool _minutesLoaded = false;
  bool _ready = false;
  List<FocusTaskOption> _openTasks = const [];
  Map<String, int> _minutes = const {};
  FocusTimer? _prevTimer;
  FocusUserLengths? _base;
  FocusPendingDone? _pending;

  /// The minutes already focused on the linked task when the current focus
  /// run started: the finished run is added to it without waiting for the
  /// history stream.
  ({String taskId, int minutes})? _runBase;

  Future<void> _chain = Future<void>.value();

  /// The unanswered «المهمة خلصت؟» question, if any.
  FocusPendingDone? get pendingDone => _pending;

  /// Emits whenever [pendingDone] changes (null once answered).
  Stream<FocusPendingDone?> get pendingDoneChanges => _pendingController.stream;

  /// Whether a task's focus setup and completion can be written from here.
  bool get canEditTaskPlan => _actions != null;

  /// The user's own lengths kept while a task's setup lends its own.
  FocusUserLengths? get userLengths => _base;

  /// Links [task] (or none) and gives the idle timer the lengths of its setup.
  Future<void> linkTask(FocusTaskOption? task) async {
    await _service.linkTask(task);
    if (_disposed) return;
    await _autoSetUpPlan(task);
    if (_disposed) return;
    await _enqueue(_syncPlanLengths);
  }

  /// A task with an estimated duration and no focus setup, just linked, gets
  /// a setup as if «إعداد التركيز» were switched on (010, 2026-12-13): the
  /// user's own lengths (focus clamped to the duration) and a long break
  /// every 4 sessions. Once per link; a failed save is not retried and the
  /// timer keeps the user's lengths.
  Future<void> _autoSetUpPlan(FocusTaskOption? task) async {
    final actions = _actions;
    final owner = _owner ?? _service.current.owner;
    final estimate = task?.estimatedMinutes;
    if (actions == null ||
        owner == null ||
        task == null ||
        task.focusPlan != null ||
        estimate == null ||
        estimate < 1) {
      return;
    }
    final lengths = _base?.lengths ?? _service.current.timer.lengths;
    final plan = FocusTaskPlan(
      focusMinutes: lengths.focusMinutes < estimate
          ? lengths.focusMinutes
          : estimate,
      shortBreakMinutes: lengths.shortBreakMinutes,
      longBreakMinutes: lengths.longBreakMinutes,
      longBreakEvery: 4,
    );
    try {
      await actions.saveFocusPlan(owner, task.id, plan);
    } catch (_) {
      // Keep working with the user's lengths.
    }
  }

  /// Saves [plan] as the focus setup of [taskId] through Tasks. The lengths
  /// follow when the task stream delivers the saved setup.
  Future<bool> saveFocusPlan(
    String owner,
    String taskId,
    FocusTaskPlan plan,
  ) async {
    final actions = _actions;
    if (actions == null || _disposed) return false;
    final result = await actions.saveFocusPlan(owner, taskId, plan);
    return result.failureOrNull == null;
  }

  /// Completes [taskId] through Tasks (its points and sync), answers the
  /// pending question and unlinks the task. Resolves to whether it worked.
  Future<bool> completeTask(String owner, String taskId) async {
    final actions = _actions;
    if (actions == null || _disposed) return false;
    final result = await actions.completeTask(owner, taskId);
    if (result.failureOrNull != null) return false;
    if (_disposed) return true;
    if (_pending?.taskId == taskId) await _setPending(null);
    if (_service.current.timer.taskLink?.taskId == taskId) {
      await linkTask(null);
    }
    return true;
  }

  /// «لسه»: the question is answered and the task stays open.
  Future<void> dismissPendingDone() => _setPending(null);

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _generation++;
    await _viewSub?.cancel();
    await _eventSub?.cancel();
    await _tasksSub?.cancel();
    await _minutesSub?.cancel();
    await _pendingController.close();
  }

  // ---- owner and streams -------------------------------------------------

  void _onView(FocusTimerView view) {
    if (_disposed) return;
    final owner = view.owner;
    if (owner != _owner) _unbind();
    if (owner == null || view.loadStatus != FocusTimerLoadStatus.ready) {
      _prevTimer = null;
      return;
    }
    if (_owner == null) _bind(owner);
    final prev = _prevTimer;
    final next = view.timer;
    _prevTimer = next;
    if (prev == null) return;
    _trackRunStart(prev, next);
    final linkChanged = prev.taskLink?.taskId != next.taskLink?.taskId;
    final idleWithoutTask =
        next.taskLink == null &&
        next.status == FocusTimerStatus.idle &&
        _base != null;
    if (linkChanged || idleWithoutTask) unawaited(_enqueue(_syncPlanLengths));
  }

  void _bind(String owner) {
    _owner = owner;
    final gen = ++_generation;
    _tasksSub = _tasks
        .watchOpenTasks(owner)
        .listen(
          (tasks) => _onTasks(tasks, gen),
          onError: (Object _, StackTrace _) => _onTasksError(gen),
        );
    _minutesSub = _sessions
        .watchTaskFocusedMinutes(owner)
        .listen(
          (minutes) => _onMinutes(minutes, gen),
          onError: (Object _, StackTrace _) {},
        );
    unawaited(_loadStored(owner, gen));
  }

  void _unbind() {
    _generation++;
    unawaited(_tasksSub?.cancel());
    unawaited(_minutesSub?.cancel());
    _tasksSub = null;
    _minutesSub = null;
    _owner = null;
    _stateLoaded = false;
    _tasksLoaded = false;
    _minutesLoaded = false;
    _ready = false;
    _openTasks = const [];
    _minutes = const {};
    _base = null;
    _runBase = null;
    _prevTimer = null;
    if (_pending != null) {
      _pending = null;
      if (!_pendingController.isClosed) _pendingController.add(null);
    }
  }

  Future<void> _loadStored(String owner, int gen) async {
    final base = await _store.readUserLengths(owner);
    final pending = await _store.readPendingDone(owner);
    if (_disposed || gen != _generation) return;
    _base = base;
    if (pending != null) {
      _pending = pending;
      if (!_pendingController.isClosed) _pendingController.add(pending);
    }
    _stateLoaded = true;
    _dropPendingOfGoneTask();
    _markLoaded();
  }

  void _markLoaded() {
    if (_ready || !_stateLoaded || !_tasksLoaded || !_minutesLoaded) return;
    _ready = true;
    unawaited(_enqueue(_syncPlanLengths));
  }

  void _onTasks(List<FocusTaskOption> tasks, int gen) {
    if (_disposed || gen != _generation) return;
    final linkId = _service.current.timer.taskLink?.taskId;
    final before = linkId == null ? null : _taskById(linkId);
    _openTasks = List<FocusTaskOption>.unmodifiable(tasks);
    _tasksLoaded = true;
    _dropPendingOfGoneTask();
    // The linked task's setup or estimate changed: its lengths follow.
    if (_ready && linkId != null) {
      final after = _taskById(linkId);
      if (before != after &&
          (before?.focusPlan != after?.focusPlan ||
              before?.estimatedMinutes != after?.estimatedMinutes)) {
        unawaited(_enqueue(_syncPlanLengths));
      }
    }
    _markLoaded();
  }

  void _onTasksError(int gen) {
    if (_disposed || gen != _generation) return;
    _openTasks = const [];
    _tasksLoaded = true;
    _markLoaded();
  }

  void _onMinutes(Map<String, int> minutes, int gen) {
    if (_disposed || gen != _generation) return;
    // The timer as the view stream last delivered it: the minutes of a run
    // that just ended arrive before the view that shows it idle.
    final timer = _prevTimer ?? _service.current.timer;
    final linkId = timer.taskLink?.taskId;
    final changed = linkId != null && minutes[linkId] != _minutes[linkId];
    _minutes = minutes;
    _minutesLoaded = true;
    if (linkId != null &&
        _runBase == null &&
        timer.status != FocusTimerStatus.idle &&
        timer.mode == FocusMode.focus) {
      // Opened mid-run (or restored): these are the minutes before the run.
      _runBase = (taskId: linkId, minutes: minutes[linkId] ?? 0);
    }
    // Only an idle timer follows the minutes; a run that just ended gets its
    // follow-up (the next break) from the completion event.
    if (_ready && changed && timer.status == FocusTimerStatus.idle) {
      unawaited(_enqueue(_syncPlanLengths));
    }
    _markLoaded();
  }

  /// A task finished or deleted elsewhere no longer needs the question.
  void _dropPendingOfGoneTask() {
    final pending = _pending;
    if (pending == null || !_stateLoaded || !_tasksLoaded) return;
    if (_taskById(pending.taskId) == null) unawaited(_setPending(null));
  }

  void _trackRunStart(FocusTimer prev, FocusTimer next) {
    final link = next.taskLink;
    if (prev.status == FocusTimerStatus.idle &&
        next.status == FocusTimerStatus.running &&
        next.mode == FocusMode.focus &&
        link != null &&
        _minutesLoaded) {
      _runBase = (taskId: link.taskId, minutes: _minutes[link.taskId] ?? 0);
    }
  }

  void _onEvent(FocusEvent event) {
    if (_disposed || !_ready) return;
    if (event case FocusCompletedEvent(
      :final mode,
    ) when mode == FocusMode.focus) {
      unawaited(_enqueue(_prepareAfterFocus));
    }
  }

  // ---- work --------------------------------------------------------------

  Future<void> _enqueue(Future<void> Function() action) {
    final run = _chain.then((_) async {
      if (_disposed) return;
      try {
        await action();
      } catch (_) {
        // The timer refused a change; the next trigger tries again.
      }
    });
    _chain = run;
    return run;
  }

  FocusTaskOption? _taskById(String taskId) {
    for (final task in _openTasks) {
      if (task.id == taskId) return task;
    }
    return null;
  }

  /// The schedule of [task] from its own setup and [focusedMinutes].
  FocusTaskSchedule? _scheduleOf(FocusTaskOption task, int focusedMinutes) {
    final plan = task.focusPlan;
    if (plan == null) return null;
    return FocusTaskSchedule.of(
      durationMinutes: task.estimatedMinutes,
      focusMinutes: plan.focusMinutes,
      longBreakEvery: plan.longBreakEvery,
      focusedMinutes: focusedMinutes,
    );
  }

  Future<void> _rememberUserLengths(FocusTimer timer) async {
    final owner = _owner;
    if (_base != null || owner == null) return;
    final base = FocusUserLengths(preset: timer.preset, lengths: timer.lengths);
    _base = base;
    // Stored before the timer changes, so a restart never loses them.
    await _store.saveUserLengths(owner, base);
  }

  Future<void> _restoreUserLengths() async {
    final base = _base;
    if (base == null) return;
    final timer = _service.current.timer;
    if (timer.status != FocusTimerStatus.idle) return;
    _base = null;
    if (base.preset.lengths != null) {
      await _service.selectPreset(base.preset);
    } else {
      await _service.setCustomLengths(base.lengths);
    }
    await _store.clearUserLengths();
  }

  /// Gives the idle timer the lengths of the linked task's focus setup: the
  /// next focus session (a full one, or only what is left of the duration)
  /// and the setup's two breaks. A task with no setup, or one already done,
  /// gets the user's own lengths back.
  Future<void> _syncPlanLengths() async {
    if (!_ready) return;
    final gen = _generation;
    final timer = _service.current.timer;
    if (timer.status != FocusTimerStatus.idle) return;
    final link = timer.taskLink;
    final task = link == null ? null : _taskById(link.taskId);
    final schedule = task == null
        ? null
        : _scheduleOf(task, _minutes[task.id] ?? 0);
    if (task == null || schedule == null || schedule.done) {
      await _restoreUserLengths();
      return;
    }
    final plan = task.focusPlan!;
    await _rememberUserLengths(timer);
    if (gen != _generation) return;
    final wanted = FocusLengths(
      focusMinutes: schedule.nextFocusMinutes,
      shortBreakMinutes: plan.shortBreakMinutes,
      longBreakMinutes: plan.longBreakMinutes,
    );
    if (timer.lengths == wanted) return;
    await _service.setCustomLengths(wanted);
  }

  /// A focus session of the linked task just ended: prepare what comes next
  /// from its setup. After the last session nothing is prepared but a focus
  /// timer with the user's own lengths, and the question is kept pending;
  /// otherwise the next break (long after every N-th session) is selected and
  /// the next focus session is sized. The person presses Start.
  Future<void> _prepareAfterFocus() async {
    if (!_ready) return;
    final gen = _generation;
    final owner = _owner;
    final timer = _service.current.timer;
    final link = timer.taskLink;
    if (owner == null ||
        link == null ||
        timer.status != FocusTimerStatus.idle ||
        timer.mode == FocusMode.focus) {
      return;
    }
    final task = _taskById(link.taskId);
    if (task == null) return;
    // A task with no estimated duration has no end to reach: after each
    // session the person is asked whether it is done (010, 2026-12-13). The
    // run's base is not needed.
    final estimate = task.estimatedMinutes;
    if (estimate == null || estimate < 1) {
      _runBase = null;
      await _setPending(
        FocusPendingDone(
          owner: owner,
          taskId: task.id,
          title: link.titleSnapshot,
        ),
      );
      return;
    }
    if (task.focusPlan == null) return;
    final base = _runBase?.taskId == link.taskId
        ? _runBase!.minutes
        : _minutes[link.taskId] ?? 0;
    _runBase = null;
    // Extra time after «لسه»: the duration was already reached before this
    // run, so it is an ordinary session: no question, no schedule.
    if (_scheduleOf(task, base)?.done ?? true) return;
    // The run that just ended recorded the timer's focus length.
    final schedule = _scheduleOf(task, base + timer.lengths.focusMinutes);
    if (schedule == null) return;
    if (schedule.done) {
      await _restoreUserLengths();
      if (gen != _generation) return;
      if (_service.current.timer.mode != FocusMode.focus) {
        await _service.selectMode(FocusMode.focus);
      }
      if (gen != _generation) return;
      await _setPending(
        FocusPendingDone(
          owner: owner,
          taskId: task.id,
          title: link.titleSnapshot,
        ),
      );
      return;
    }
    final plan = task.focusPlan!;
    await _rememberUserLengths(timer);
    if (gen != _generation) return;
    final wanted = FocusLengths(
      focusMinutes: schedule.nextFocusMinutes,
      shortBreakMinutes: plan.shortBreakMinutes,
      longBreakMinutes: plan.longBreakMinutes,
    );
    if (timer.lengths != wanted) await _service.setCustomLengths(wanted);
    if (gen != _generation) return;
    final whole = schedule.completedSessions < 1
        ? 1
        : schedule.completedSessions;
    final next = schedule.breakAfter(whole) == FocusScheduledBreak.longBreak
        ? FocusMode.longBreak
        : FocusMode.shortBreak;
    if (_service.current.timer.mode != next) await _service.selectMode(next);
  }

  Future<void> _setPending(FocusPendingDone? pending) async {
    if (_pending == pending) return;
    _pending = pending;
    if (!_pendingController.isClosed) _pendingController.add(pending);
    if (pending == null) {
      await _store.clearPendingDone();
    } else {
      await _store.savePendingDone(pending);
    }
  }
}
