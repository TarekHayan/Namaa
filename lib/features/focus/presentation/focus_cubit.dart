import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_state.dart';

/// Screen-scoped state holder for the Focus timer card, bound to one [ownerId]
/// and backed by the app-scoped [FocusTimerService].
///
/// Closing this Cubit (including on account switch) leaves [FocusTimerService]
/// untouched.
final class FocusCubit extends Cubit<FocusState> {
  FocusCubit({
    required String ownerId,
    required FocusTimerService service,
    required FocusClockPort clock,
    required FocusTasksPort tasks,
  }) : _ownerId = ownerId,
       _service = service,
       _clock = clock,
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
  }

  final String _ownerId;
  final FocusTimerService _service;
  final FocusClockPort _clock;

  final StreamController<FocusNotice> _noticesController =
      StreamController<FocusNotice>.broadcast();

  StreamSubscription<FocusTimerView>? _viewSub;
  StreamSubscription<FocusEvent>? _eventSub;
  StreamSubscription<List<FocusTaskOption>>? _tasksSub;

  List<FocusTaskOption> _openTasks = const [];
  bool _hasSeenOwner;
  FocusTimer? _previousReadyTimer;
  bool _closing = false;

  /// One-shot completion/error/announcement notices for the active screen.
  Stream<FocusNotice> get notices => _noticesController.stream;

  /// Current UTC instant from the Focus clock for [AppCountdownText.running].
  DateTime nowUtc() => _clock.nowUtc();

  /// Current local calendar date from the Focus clock.
  DateTime todayLocalDate() =>
      DateTime.parse(_clock.localDateAt(_clock.nowUtc()));

  Future<void> start() => _service.start();

  Future<void> pause() => _service.pause();

  Future<void> resume() => _service.resume();

  Future<void> selectMode(FocusMode mode) => _service.selectMode(mode);

  Future<void> selectPreset(FocusPreset preset) =>
      _service.selectPreset(preset);

  Future<void> nudge(int delta) => _service.nudge(delta);

  Future<void> reset() => _service.reset();

  Future<void> skip() => _service.skip();

  Future<void> linkTask(FocusTaskOption? task) => _service.linkTask(task);

  Future<void> toggleChime() => _service.setChimeMuted(!state.chimeMuted);

  Future<void> retry() =>
      state.saveFailed ? _service.recheck() : _service.retry();

  static FocusState _projectInitial(String ownerId, FocusTimerView view) {
    if (view.owner != ownerId) {
      return FocusState(
        loadStatus: FocusLoadStatus.loading,
        timer: FocusTimer.initial(),
        chimeMuted: view.chimeMuted,
      );
    }
    return FocusState(
      loadStatus: _mapStatus(view.loadStatus),
      timer: view.timer,
      chimeMuted: view.chimeMuted,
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
      FocusState(
        loadStatus: nextStatus,
        timer: view.timer,
        chimeMuted: view.chimeMuted,
        saveFailed: view.saveFailed,
        openTasks: _openTasks,
      ),
    );

    if (prevReady != null && nextStatus == FocusLoadStatus.ready) {
      _maybeEmitTransitionNotice(prevReady, view.timer);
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
    _openTasks = List<FocusTaskOption>.unmodifiable(tasks);
    emit(state.copyWith(openTasks: _openTasks));
  }

  void _onTasksError(Object error, StackTrace stackTrace) {
    if (_closing || isClosed) return;
    _openTasks = const [];
    if (state.openTasks.isNotEmpty) {
      emit(state.copyWith(openTasks: _openTasks));
    }
  }

  void _emitNotice(FocusNotice notice) {
    if (_closing || isClosed || _noticesController.isClosed) return;
    _noticesController.add(notice);
  }

  @override
  Future<void> close() async {
    _closing = true;
    await super.close();
    await _viewSub?.cancel();
    await _eventSub?.cancel();
    await _tasksSub?.cancel();
    if (!_noticesController.isClosed) {
      await _noticesController.close();
    }
  }
}
