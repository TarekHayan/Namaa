import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_display_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_task_actions_port.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';
import 'package:namma_project/features/focus/domain/focus_task_schedule.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_state.dart';

/// Screen-scoped state holder for the Focus page, bound to one [ownerId]
/// and backed by the app-scoped [FocusTimerService] and read-only session
/// repository.
///
/// Closing this Cubit (including on account switch) leaves [FocusTimerService]
/// untouched.
final class FocusCubit extends Cubit<FocusState> {
  FocusCubit({
    required String ownerId,
    required FocusTimerService service,
    required FocusClockPort clock,
    required FocusTasksPort tasks,
    required FocusSessionRepository sessions,
    FocusDisplayPort? display,
    FocusTaskActionsPort? taskActions,
  }) : _ownerId = ownerId,
       _display = display,
       _taskActions = taskActions,
       _service = service,
       _clock = clock,
       _sessions = sessions,
       _hasSeenOwner = service.current.owner == ownerId,
       _previousReadyTimer =
           service.current.owner == ownerId &&
               service.current.loadStatus == FocusTimerLoadStatus.ready
           ? service.current.timer
           : null,
       super(_projectInitial(ownerId, service.current)) {
    _viewSub = _service.state.listen(_onView);
    _eventSub = _service.events.listen(_onEvent);
    _tasksSub = tasks
        .watchOpenTasks(ownerId)
        .listen(_onTasks, onError: _onTasksError);
    _countsSub = sessions
        .watchTaskSessionCounts(ownerId)
        .listen(_onTaskCounts, onError: (Object _, StackTrace _) {});
    _minutesSub = sessions
        .watchTaskFocusedMinutes(ownerId)
        .listen(_onTaskMinutes, onError: (Object _, StackTrace _) {});
    _subscribeHistory();
  }

  /// Number of history entries watched in the live first page and fetched per
  /// older keyset page.
  static const int historyPageSize = 50;

  final String _ownerId;
  final FocusTimerService _service;
  final FocusClockPort _clock;
  final FocusSessionRepository _sessions;
  final FocusDisplayPort? _display;
  final FocusTaskActionsPort? _taskActions;

  /// The lengths the timer had before a task's own setup took over, given
  /// back when the task is unlinked, finished, or has no setup.
  ({FocusPreset preset, FocusLengths lengths})? _baseLengths;

  /// The minutes already focused on the linked task when the current focus
  /// run started: the finished run is added to it without waiting for the
  /// history stream.
  ({String taskId, int minutes})? _runBase;

  final StreamController<FocusNotice> _noticesController =
      StreamController<FocusNotice>.broadcast();

  StreamSubscription<FocusTimerView>? _viewSub;
  StreamSubscription<FocusEvent>? _eventSub;
  StreamSubscription<List<FocusTaskOption>>? _tasksSub;
  StreamSubscription<Map<String, int>>? _countsSub;
  StreamSubscription<Map<String, int>>? _minutesSub;
  StreamSubscription<List<FocusHistoryEntry>>? _historySub;
  StreamSubscription<FocusTotals>? _totalsSub;

  List<FocusTaskOption> _openTasks = const [];
  final Map<String, FocusHistoryEntry> _liveEntriesById = {};
  final Map<String, FocusHistoryEntry> _olderEntriesById = {};
  bool _hasHistory = false;
  bool _hasTotals = false;
  bool _historyFailed = false;
  bool _hasLoadedOlderPage = false;
  int _historyGeneration = 0;
  bool _hasSeenOwner;
  FocusTimer? _previousReadyTimer;
  bool _closing = false;

  /// One-shot completion/error/announcement notices for the active screen.
  Stream<FocusNotice> get notices => _noticesController.stream;

  /// Whether a task's focus setup and completion can be written from here.
  bool get canEditTaskPlan => _taskActions != null;

  /// Current UTC instant from the Focus clock for [AppCountdownText.running].
  DateTime nowUtc() => _clock.nowUtc();

  /// Current local calendar date from the Focus clock.
  DateTime todayLocalDate() =>
      DateTime.parse(_clock.localDateAt(_clock.nowUtc()));

  /// The local "today" shown by the page; updated by [refreshToday].
  late final ValueNotifier<DateTime> today = ValueNotifier<DateTime>(
    todayLocalDate(),
  );

  /// Re-reads the local date (midnight rollover or app resume).
  void refreshToday() {
    if (isClosed) return;
    today.value = todayLocalDate();
  }

  /// Time left until the next local midnight, plus one second.
  Duration untilNextLocalDay() {
    final nowUtc = _clock.nowUtc();
    final local = nowUtc.add(
      Duration(minutes: _clock.localOffsetMinutesAt(nowUtc)),
    );
    final next = DateTime.utc(local.year, local.month, local.day + 1);
    return next.difference(local) + const Duration(seconds: 1);
  }

  Future<void> start() => _service.start();

  Future<void> pause() => _service.pause();

  /// Keeps the screen awake and takes the window full screen for the
  /// full-screen timer (FR-025). A cubit without a display port does nothing.
  Future<void> enterFullscreen() async => _display?.enterFullscreen();

  /// Restores everything [enterFullscreen] changed.
  Future<void> exitFullscreen() async => _display?.exitFullscreen();

  Future<void> resume() => _service.resume();

  Future<void> selectMode(FocusMode mode) => _service.selectMode(mode);

  Future<void> selectPreset(FocusPreset preset) =>
      _service.selectPreset(preset);

  /// Applies the user's own [lengths] as the `custom` preset and stops the
  /// timer at the current mode's new full length.
  Future<void> setCustomLengths(FocusLengths lengths) =>
      _service.setCustomLengths(lengths);

  Future<void> nudge(int delta) => _service.nudge(delta);

  Future<void> reset() => _service.reset();

  Future<void> skip() => _service.skip();

  /// Links [task] (or none). A task with a focus setup lends it its lengths
  /// while the timer is idle.
  Future<void> linkTask(FocusTaskOption? task) async {
    await _service.linkTask(task);
    if (_closing || isClosed) return;
    await _syncPlanLengths();
  }

  /// Saves [plan] as the focus setup of [taskId] through Tasks. Resolves to
  /// whether it was saved; a failure is announced as a notice. The lengths
  /// follow when the task stream delivers the saved setup.
  Future<bool> saveTaskPlan(String taskId, FocusTaskPlan plan) async {
    final actions = _taskActions;
    if (actions == null || _closing || isClosed) return false;
    final result = await actions.saveFocusPlan(_ownerId, taskId, plan);
    if (result.failureOrNull != null) {
      _emitNotice(const FocusNotice.planSaveFailed());
      return false;
    }
    return true;
  }

  /// Completes the linked task [taskId] through Tasks (its points and sync)
  /// and unlinks it. Resolves to whether it worked.
  Future<bool> completeTask(String taskId) async {
    final actions = _taskActions;
    if (actions == null || _closing || isClosed) return false;
    final result = await actions.completeTask(_ownerId, taskId);
    if (result.failureOrNull != null) return false;
    if (_closing || isClosed) return true;
    if (_service.current.timer.taskLink?.taskId == taskId) {
      await linkTask(null);
    }
    return true;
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

  /// Gives the idle timer the lengths of the linked task's focus setup: the
  /// next focus session (a full one, or only what is left of the duration)
  /// and the setup's two breaks. A task with no setup, or one already done,
  /// gets the user's own lengths back.
  Future<void> _syncPlanLengths() async {
    if (_closing || isClosed) return;
    final timer = _service.current.timer;
    if (timer.status != FocusTimerStatus.idle) return;
    final link = timer.taskLink;
    final task = link == null ? null : _taskById(link.taskId);
    final schedule = task == null
        ? null
        : _scheduleOf(task, state.taskFocusedMinutes[task.id] ?? 0);
    if (task == null || schedule == null || schedule.done) {
      await _restoreBaseLengths();
      return;
    }
    final plan = task.focusPlan!;
    _baseLengths ??= (preset: timer.preset, lengths: timer.lengths);
    final wanted = FocusLengths(
      focusMinutes: schedule.nextFocusMinutes,
      shortBreakMinutes: plan.shortBreakMinutes,
      longBreakMinutes: plan.longBreakMinutes,
    );
    if (timer.lengths == wanted) return;
    await _service.setCustomLengths(wanted);
  }

  Future<void> _restoreBaseLengths() async {
    final base = _baseLengths;
    if (base == null) return;
    final timer = _service.current.timer;
    if (timer.status != FocusTimerStatus.idle) return;
    _baseLengths = null;
    if (base.preset.lengths != null) {
      await _service.selectPreset(base.preset);
    } else {
      await _service.setCustomLengths(base.lengths);
    }
  }

  /// A focus session of the linked task just ended: prepare what comes next
  /// from its setup. After the last session nothing is prepared but a focus
  /// timer with the user's own lengths, and the page asks whether the task is
  /// done; otherwise the next break (long after every N-th session) is
  /// selected and the next focus session is sized. The person presses Start.
  Future<void> _prepareAfterFocus() async {
    if (_closing || isClosed) return;
    final timer = _service.current.timer;
    final link = timer.taskLink;
    if (link == null ||
        timer.status != FocusTimerStatus.idle ||
        timer.mode == FocusMode.focus) {
      return;
    }
    final task = _taskById(link.taskId);
    if (task == null || task.focusPlan == null) return;
    final base = _runBase?.taskId == link.taskId
        ? _runBase!.minutes
        : state.taskFocusedMinutes[link.taskId] ?? 0;
    _runBase = null;
    // Extra time after «لسه»: the duration was already reached before this
    // run, so it is an ordinary session: no question, no schedule.
    if (_scheduleOf(task, base)?.done ?? true) return;
    // The run that just ended recorded the timer's focus length.
    final schedule = _scheduleOf(task, base + timer.lengths.focusMinutes);
    if (schedule == null) return;
    if (schedule.done) {
      await _restoreBaseLengths();
      if (_closing || isClosed) return;
      if (_service.current.timer.mode != FocusMode.focus) {
        await _service.selectMode(FocusMode.focus);
      }
      _emitNotice(
        FocusNotice.taskFinished(taskId: task.id, title: link.titleSnapshot),
      );
      return;
    }
    final plan = task.focusPlan!;
    _baseLengths ??= (preset: timer.preset, lengths: timer.lengths);
    final wanted = FocusLengths(
      focusMinutes: schedule.nextFocusMinutes,
      shortBreakMinutes: plan.shortBreakMinutes,
      longBreakMinutes: plan.longBreakMinutes,
    );
    if (timer.lengths != wanted) await _service.setCustomLengths(wanted);
    if (_closing || isClosed) return;
    final whole = schedule.completedSessions < 1
        ? 1
        : schedule.completedSessions;
    final next = schedule.breakAfter(whole) == FocusScheduledBreak.longBreak
        ? FocusMode.longBreak
        : FocusMode.shortBreak;
    if (_service.current.timer.mode != next) await _service.selectMode(next);
  }

  Future<void> toggleChime() => _service.setChimeMuted(!state.chimeMuted);

  /// Updates whether the floating timer shows over other pages.
  Future<void> setFloatingTimer(bool enabled) =>
      _service.setFloatingTimer(enabled);

  Future<void> retry() =>
      state.saveFailed ? _service.recheck() : _service.retry();

  /// Empty-state CTA: when idle and controls are enabled, switches to focus
  /// mode if needed and starts a focus session through the normal controls.
  Future<void> startFromEmpty() async {
    if (_closing || isClosed) return;
    final now = _clock.nowUtc();
    if (state.timer.status != FocusTimerStatus.idle ||
        !state.canSelectMode(now)) {
      return;
    }
    if (state.timer.mode != FocusMode.focus) {
      await selectMode(FocusMode.focus);
      if (_closing || isClosed) return;
    }
    await start();
  }

  /// Loads the next older page of completed sessions after the last shown row.
  Future<void> loadMoreHistory() async {
    if (_closing || isClosed) return;
    if (state.historyStatus != FocusLoadStatus.ready ||
        state.loadingMoreHistory ||
        !state.hasMoreHistory ||
        state.history.isEmpty) {
      return;
    }
    final gen = _historyGeneration;
    final cursor = FocusHistoryCursor.fromEntry(state.history.last);
    emit(state.copyWith(loadingMoreHistory: true));
    try {
      final result = await _sessions.historyPage(_ownerId, before: cursor);
      if (_closing || isClosed || gen != _historyGeneration || _historyFailed) {
        return;
      }
      final page = result.valueOrNull;
      if (page == null) {
        emit(state.copyWith(loadingMoreHistory: false));
        return;
      }
      _hasLoadedOlderPage = true;
      for (final entry in page) {
        _olderEntriesById[entry.session.sessionId] = entry;
      }
      emit(
        state.copyWith(
          history: _mergedHistory(),
          hasMoreHistory: page.length >= historyPageSize,
          loadingMoreHistory: false,
        ),
      );
    } catch (_) {
      if (_closing || isClosed || gen != _historyGeneration || _historyFailed) {
        return;
      }
      emit(state.copyWith(loadingMoreHistory: false));
    }
  }

  /// Re-subscribes to the history and totals streams after a stream failure.
  Future<void> retryHistory() async {
    if (_closing || isClosed) return;
    if (state.historyStatus != FocusLoadStatus.failed) return;
    _liveEntriesById.clear();
    _olderEntriesById.clear();
    _hasLoadedOlderPage = false;
    await _historySub?.cancel();
    await _totalsSub?.cancel();
    _historySub = null;
    _totalsSub = null;
    if (_closing || isClosed) return;
    emit(
      state.copyWith(
        totals: FocusTotals.zero,
        history: const [],
        historyStatus: FocusLoadStatus.loading,
        hasMoreHistory: false,
        loadingMoreHistory: false,
      ),
    );
    _subscribeHistory();
  }

  void _subscribeHistory() {
    final gen = ++_historyGeneration;
    _hasHistory = false;
    _hasTotals = false;
    _historyFailed = false;
    _historySub = _sessions
        .watchHistory(_ownerId)
        .listen(
          (entries) => _onHistory(entries, gen),
          onError: (Object error, StackTrace stackTrace) =>
              _onHistoryStreamError(error, stackTrace, gen),
        );
    _totalsSub = _sessions
        .watchTotals(_ownerId)
        .listen(
          (totals) => _onTotals(totals, gen),
          onError: (Object error, StackTrace stackTrace) =>
              _onHistoryStreamError(error, stackTrace, gen),
        );
  }

  static FocusState _projectInitial(String ownerId, FocusTimerView view) {
    if (view.owner != ownerId) {
      return FocusState(
        loadStatus: FocusLoadStatus.loading,
        timer: FocusTimer.initial(),
        chimeMuted: view.chimeMuted,
        floatingTimer: view.floatingTimer,
      );
    }
    return FocusState(
      loadStatus: _mapStatus(view.loadStatus),
      timer: view.timer,
      chimeMuted: view.chimeMuted,
      floatingTimer: view.floatingTimer,
      saveFailed: view.saveFailed,
    );
  }

  static FocusLoadStatus _mapStatus(FocusTimerLoadStatus status) =>
      switch (status) {
        FocusTimerLoadStatus.loading => FocusLoadStatus.loading,
        FocusTimerLoadStatus.ready => FocusLoadStatus.ready,
        FocusTimerLoadStatus.failed => FocusLoadStatus.failed,
      };

  void _onView(FocusTimerView view) {
    if (_closing || isClosed) return;
    if (view.owner != _ownerId) {
      if (_hasSeenOwner) {
        _closing = true;
        unawaited(close());
      }
      return;
    }

    _hasSeenOwner = true;
    final nextStatus = _mapStatus(view.loadStatus);
    final prevReady = _previousReadyTimer;
    _previousReadyTimer = nextStatus == FocusLoadStatus.ready
        ? view.timer
        : null;

    emit(
      state.copyWith(
        loadStatus: nextStatus,
        timer: view.timer,
        chimeMuted: view.chimeMuted,
        floatingTimer: view.floatingTimer,
        saveFailed: view.saveFailed,
        openTasks: _openTasks,
      ),
    );

    if (prevReady != null && nextStatus == FocusLoadStatus.ready) {
      _maybeEmitTransitionNotice(prevReady, view.timer);
      _trackRunStart(prevReady, view.timer);
    }
  }

  /// Remembers the minutes already focused on the linked task when a focus
  /// run starts.
  void _trackRunStart(FocusTimer prev, FocusTimer next) {
    final link = next.taskLink;
    if (prev.status == FocusTimerStatus.idle &&
        next.status == FocusTimerStatus.running &&
        next.mode == FocusMode.focus &&
        link != null) {
      _runBase = (
        taskId: link.taskId,
        minutes: state.taskFocusedMinutes[link.taskId] ?? 0,
      );
    }
  }

  void _maybeEmitTransitionNotice(FocusTimer prev, FocusTimer next) {
    if (prev.status == FocusTimerStatus.idle &&
        next.status == FocusTimerStatus.running) {
      _emitNotice(
        FocusNotice.started(
          mode: next.mode,
          minutes: AppCountdownFormat.spokenMinutes(prev.remaining!),
        ),
      );
      return;
    }
    if (prev.status == FocusTimerStatus.running &&
        next.status == FocusTimerStatus.paused) {
      _emitNotice(
        FocusNotice.paused(AppCountdownFormat.spokenMinutes(next.remaining!)),
      );
      return;
    }
    if (prev.status == FocusTimerStatus.paused &&
        next.status == FocusTimerStatus.running) {
      _emitNotice(
        FocusNotice.resumed(AppCountdownFormat.spokenMinutes(prev.remaining!)),
      );
    }
  }

  void _onEvent(FocusEvent event) {
    if (_closing || isClosed || !_hasSeenOwner) return;
    switch (event) {
      case FocusCompletedEvent(:final xp, :final mode):
        if (mode == FocusMode.focus) {
          unawaited(_prepareAfterFocus());
          _emitNotice(
            xp > 0
                ? FocusNotice.completed(xp)
                : const FocusNotice.completedCapped(),
          );
        } else {
          _emitNotice(const FocusNotice.breakFinished());
        }
      case FocusModeChangedEvent(:final mode, :final minutes):
        _emitNotice(FocusNotice.modeChanged(mode, minutes));
      case FocusSaveFailedEvent():
        _emitNotice(const FocusNotice.saveFailed());
    }
  }

  void _onTasks(List<FocusTaskOption> tasks) {
    if (_closing || isClosed) return;
    final linkId = state.timer.taskLink?.taskId;
    final before = linkId == null ? null : _taskById(linkId);
    _openTasks = List<FocusTaskOption>.unmodifiable(tasks);
    emit(state.copyWith(openTasks: _openTasks));
    // The linked task's setup or estimate changed: its lengths follow.
    if (linkId != null) {
      final after = _taskById(linkId);
      if (before != after &&
          (before?.focusPlan != after?.focusPlan ||
              before?.estimatedMinutes != after?.estimatedMinutes)) {
        unawaited(_syncPlanLengths());
      }
    }
  }

  void _onTaskCounts(Map<String, int> counts) {
    if (_closing || isClosed) return;
    emit(state.copyWith(taskSessionCounts: counts));
  }

  void _onTaskMinutes(Map<String, int> minutes) {
    if (_closing || isClosed) return;
    final linkId = state.timer.taskLink?.taskId;
    final changed =
        linkId != null && minutes[linkId] != state.taskFocusedMinutes[linkId];
    emit(state.copyWith(taskFocusedMinutes: minutes));
    final timer = state.timer;
    if (linkId != null &&
        _runBase == null &&
        timer.status != FocusTimerStatus.idle &&
        timer.mode == FocusMode.focus) {
      // The page opened mid-run: this is the minutes before the run.
      _runBase = (taskId: linkId, minutes: minutes[linkId] ?? 0);
    }
    if (changed) unawaited(_syncPlanLengths());
  }

  void _onTasksError(Object error, StackTrace stackTrace) {
    if (_closing || isClosed) return;
    _openTasks = const [];
    if (state.openTasks.isNotEmpty) {
      emit(state.copyWith(openTasks: _openTasks));
    }
  }

  void _onHistory(List<FocusHistoryEntry> entries, int gen) {
    if (_closing || isClosed || gen != _historyGeneration || _historyFailed) {
      return;
    }
    _hasHistory = true;
    // Live emissions overwrite older entries of the same session ID so
    // sync-settled XP updates reflect immediately while keeping entries that
    // were pushed out of the live top 50.
    for (final entry in entries) {
      _liveEntriesById[entry.session.sessionId] = entry;
    }
    final nextStatus = _hasTotals
        ? FocusLoadStatus.ready
        : FocusLoadStatus.loading;
    final hasMore = _hasLoadedOlderPage
        ? state.hasMoreHistory
        : entries.length >= historyPageSize;
    emit(
      state.copyWith(
        history: _mergedHistory(),
        historyStatus: nextStatus,
        hasMoreHistory: hasMore,
      ),
    );
  }

  void _onTotals(FocusTotals totals, int gen) {
    if (_closing || isClosed || gen != _historyGeneration || _historyFailed) {
      return;
    }
    _hasTotals = true;
    final nextStatus = _hasHistory
        ? FocusLoadStatus.ready
        : FocusLoadStatus.loading;
    emit(state.copyWith(totals: totals, historyStatus: nextStatus));
  }

  void _onHistoryStreamError(Object error, StackTrace stackTrace, int gen) {
    if (_closing || isClosed || gen != _historyGeneration || _historyFailed) {
      return;
    }
    _historyFailed = true;
    _historyGeneration++;
    unawaited(_historySub?.cancel());
    unawaited(_totalsSub?.cancel());
    _historySub = null;
    _totalsSub = null;
    emit(
      state.copyWith(
        historyStatus: FocusLoadStatus.failed,
        loadingMoreHistory: false,
      ),
    );
  }

  List<FocusHistoryEntry> _mergedHistory() {
    final merged = <String, FocusHistoryEntry>{
      ..._olderEntriesById,
      ..._liveEntriesById,
    }.values.toList()..sort(_compareEntriesNewestFirst);
    return List<FocusHistoryEntry>.unmodifiable(merged);
  }

  static int _compareEntriesNewestFirst(
    FocusHistoryEntry a,
    FocusHistoryEntry b,
  ) {
    final byTime = b.session.completedAtUtc.compareTo(a.session.completedAtUtc);
    if (byTime != 0) return byTime;
    return b.session.sessionId.compareTo(a.session.sessionId);
  }

  void _emitNotice(FocusNotice notice) {
    if (_closing || isClosed || _noticesController.isClosed) return;
    _noticesController.add(notice);
  }

  @override
  Future<void> close() async {
    _closing = true;
    _historyGeneration++;
    // Leaving the page for any reason must give the window back.
    unawaited(_display?.exitFullscreen());
    await super.close();
    await _viewSub?.cancel();
    await _eventSub?.cancel();
    await _tasksSub?.cancel();
    await _countsSub?.cancel();
    await _minutesSub?.cancel();
    await _historySub?.cancel();
    await _totalsSub?.cancel();
    if (!_noticesController.isClosed) {
      await _noticesController.close();
    }
  }
}
