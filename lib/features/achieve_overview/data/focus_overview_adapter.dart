library;

import 'dart:async';

import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

import '../application/overview_ports.dart';
import '../domain/overview_models.dart';

/// Projects today's Focus count/minutes and any running or paused timer for
/// one owner without storing a copy in the overview.
final class FocusOverviewAdapter implements OverviewFocusPort {
  const FocusOverviewAdapter(this._sessions, this._timerService);

  final FocusSessionRepository _sessions;
  final FocusTimerService _timerService;

  @override
  Stream<OverviewFocus> watchFocus(
    String ownerId, {
    required String localDate,
  }) {
    late StreamController<OverviewFocus> controller;
    StreamSubscription<FocusDay>? daySub;
    StreamSubscription<FocusTimerView>? timerSub;
    FocusDay? day;
    var view = _timerService.current;
    var stopped = false;

    void emit() {
      final currentDay = day;
      if (stopped || currentDay == null) return;
      controller.add(
        OverviewFocus(
          todaySessions: currentDay.sessions,
          todayMinutes: currentDay.minutes,
          live: _liveTimerFor(view, ownerId),
        ),
      );
    }

    void fail(Object error, StackTrace stack) {
      if (stopped) return;
      stopped = true;
      controller.addError(error, stack);
      unawaited(daySub?.cancel());
      unawaited(timerSub?.cancel());
      unawaited(controller.close());
    }

    controller = StreamController<OverviewFocus>(
      onListen: () {
        daySub = _sessions.watchDay(ownerId, localDate).listen((value) {
          day = value;
          emit();
        }, onError: fail);
        timerSub = _timerService.state.listen((value) {
          view = value;
          emit();
        }, onError: fail);
      },
      onCancel: () async {
        stopped = true;
        await daySub?.cancel();
        await timerSub?.cancel();
      },
    );
    return controller.stream;
  }

  static OverviewFocusTimer? _liveTimerFor(
    FocusTimerView view,
    String ownerId,
  ) {
    if (view.owner != ownerId ||
        view.loadStatus != FocusTimerLoadStatus.ready) {
      return null;
    }
    final timer = view.timer;
    final mode = switch (timer.mode) {
      FocusMode.focus => OverviewFocusMode.focus,
      FocusMode.shortBreak => OverviewFocusMode.shortBreak,
      FocusMode.longBreak => OverviewFocusMode.longBreak,
    };
    return switch (timer.status) {
      FocusTimerStatus.running when timer.plannedEndUtc != null =>
        OverviewFocusTimer.running(
          mode: mode,
          plannedEndUtc: timer.plannedEndUtc!,
        ),
      FocusTimerStatus.paused when timer.remaining != null =>
        OverviewFocusTimer.paused(mode: mode, remaining: timer.remaining!),
      _ => null,
    };
  }
}
