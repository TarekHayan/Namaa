import 'dart:async';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_alert_port.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

/// Load state of the device timer snapshot for the active owner.
enum FocusTimerLoadStatus { loading, ready, failed }

/// Snapshot emitted by [FocusTimerService.state] on transitions only.
final class FocusTimerView {
  const FocusTimerView({
    required this.owner,
    required this.timer,
    required this.chimeMuted,
    required this.loadStatus,
    this.floatingTimer = false,
    this.saveFailed = false,
  });

  final String? owner;
  final FocusTimer timer;
  final bool chimeMuted;
  final bool floatingTimer;
  final FocusTimerLoadStatus loadStatus;
  final bool saveFailed;

  /// Whether `+1` minute is allowed at [now]. Asked with the current instant
  /// because a running timer's remaining time changes without view emissions.
  bool canNudgeUp(DateTime now) =>
      loadStatus == FocusTimerLoadStatus.ready && timer.canNudge(1, now);

  /// Whether `-1` minute is allowed at [now].
  bool canNudgeDown(DateTime now) =>
      loadStatus == FocusTimerLoadStatus.ready && timer.canNudge(-1, now);

  FocusTimerView copyWith({
    String? owner,
    bool clearOwner = false,
    FocusTimer? timer,
    bool? chimeMuted,
    bool? floatingTimer,
    FocusTimerLoadStatus? loadStatus,
    bool? saveFailed,
  }) => FocusTimerView(
    owner: clearOwner ? null : (owner ?? this.owner),
    timer: timer ?? this.timer,
    chimeMuted: chimeMuted ?? this.chimeMuted,
    floatingTimer: floatingTimer ?? this.floatingTimer,
    loadStatus: loadStatus ?? this.loadStatus,
    saveFailed: saveFailed ?? this.saveFailed,
  );

  @override
  bool operator ==(Object other) =>
      other is FocusTimerView &&
      other.owner == owner &&
      other.timer == timer &&
      other.chimeMuted == chimeMuted &&
      other.floatingTimer == floatingTimer &&
      other.loadStatus == loadStatus &&
      other.saveFailed == saveFailed;

  @override
  int get hashCode => Object.hash(
    owner,
    timer,
    chimeMuted,
    floatingTimer,
    loadStatus,
    saveFailed,
  );
}

/// One-shot events emitted by [FocusTimerService.events].
sealed class FocusEvent {
  const FocusEvent();

  const factory FocusEvent.completed(int xp, FocusMode mode) =
      FocusCompletedEvent;

  const factory FocusEvent.modeChanged(FocusMode mode, int minutes) =
      FocusModeChangedEvent;

  const factory FocusEvent.saveFailed() = FocusSaveFailedEvent;
}

/// Emitted only when a live timer completion finishes (`xp` is 0 for breaks).
final class FocusCompletedEvent extends FocusEvent {
  const FocusCompletedEvent(this.xp, this.mode);

  final int xp;
  final FocusMode mode;

  @override
  bool operator ==(Object other) =>
      other is FocusCompletedEvent && other.xp == xp && other.mode == mode;

  @override
  int get hashCode => Object.hash(FocusCompletedEvent, xp, mode);
}

/// Emitted when persisting a due focus session fails.
final class FocusSaveFailedEvent extends FocusEvent {
  const FocusSaveFailedEvent();

  @override
  bool operator ==(Object other) => other is FocusSaveFailedEvent;

  @override
  int get hashCode => (FocusSaveFailedEvent).hashCode;
}

/// Emitted only when `selectMode` or `skip` changes the active timer mode.
final class FocusModeChangedEvent extends FocusEvent {
  const FocusModeChangedEvent(this.mode, this.minutes);

  final FocusMode mode;
  final int minutes;

  @override
  bool operator ==(Object other) =>
      other is FocusModeChangedEvent &&
      other.mode == mode &&
      other.minutes == minutes;

  @override
  int get hashCode => Object.hash(FocusModeChangedEvent, mode, minutes);
}

/// Single in-process authority for the Focus timer (contracts/focus-application.md).
final class FocusTimerService {
  FocusTimerService({
    required CloudSessionPort session,
    required FocusTimerStatePort stateStore,
    required CompleteFocusSession completeSession,
    required FocusClockPort clock,
    required FocusIdentityPort identity,
    required FocusChimePort chime,
    FocusAlertPort? alerts,
    FocusAlertTitles? alertTitles,
  }) : _session = session,
       _stateStore = stateStore,
       _completeSession = completeSession,
       _clock = clock,
       _identity = identity,
       _chime = chime,
       _alerts = alerts,
       _alertTitles = alertTitles {
    _sessionSub = _session.observeSession().listen(_onSession, onError: (_) {});
  }

  static const Duration _liveWindow = Duration(seconds: 5);
  static const Duration _maxEndTimerSlice = Duration(seconds: 10);

  final CloudSessionPort _session;
  final FocusTimerStatePort _stateStore;
  final CompleteFocusSession _completeSession;
  final FocusClockPort _clock;
  final FocusIdentityPort _identity;
  final FocusChimePort _chime;
  final FocusAlertPort? _alerts;
  final FocusAlertTitles? _alertTitles;

  final StreamController<FocusTimerView> _stateController =
      StreamController<FocusTimerView>.broadcast();
  final StreamController<FocusEvent> _eventsController =
      StreamController<FocusEvent>.broadcast();

  late final StreamSubscription<CloudSessionSnapshot> _sessionSub;
  FocusTimerView _current = FocusTimerView(
    owner: null,
    timer: FocusTimer.initial(),
    chimeMuted: false,
    loadStatus: FocusTimerLoadStatus.loading,
  );

  String? _owner;
  bool _sawSignedOut = false;
  int _generation = 0;
  bool _disposed = false;
  Timer? _endTimer;
  Future<void> _queue = Future<void>.value();

  Stream<FocusTimerView> get state => _stateController.stream;

  FocusTimerView get current => _current;

  Stream<FocusEvent> get events => _eventsController.stream;

  Future<void> start() async {
    final gen = _generation;
    FocusTimer? started;
    await _enqueue(() async {
      final owner = _owner;
      if (_disposed ||
          gen != _generation ||
          owner == null ||
          _current.loadStatus != FocusTimerLoadStatus.ready ||
          _current.timer.status != FocusTimerStatus.idle) {
        return;
      }
      final now = _clock.nowUtc();
      final sessionId = _current.timer.mode == FocusMode.focus
          ? _identity.newSessionId()
          : null;
      final nextTimer = _current.timer.start(now, sessionId);
      if (!await _saveTimer(gen, owner, nextTimer)) return;
      _publishView(_current.copyWith(timer: nextTimer, saveFailed: false));
      _armEndTimer(gen, nextTimer.plannedEndUtc!);
      started = nextTimer;
    });
    final timer = started;
    if (timer == null) return;
    // The OS permission dialog runs outside the queue so pause, end and
    // recheck are never blocked behind it.
    await _requestPermissionIfNeeded();
    if (_disposed || gen != _generation) return;
    await _enqueue(() async {
      if (_disposed || gen != _generation) return;
      final current = _current.timer;
      if (current.status != FocusTimerStatus.running ||
          current.plannedEndUtc != timer.plannedEndUtc) {
        return;
      }
      await _scheduleAlert(current);
    });
  }

  Future<void> pause() {
    final gen = _generation;
    return _enqueue(() async {
      final owner = _owner;
      if (_disposed ||
          gen != _generation ||
          owner == null ||
          _current.loadStatus != FocusTimerLoadStatus.ready ||
          _current.timer.status != FocusTimerStatus.running) {
        return;
      }
      final timer = _current.timer;
      final now = _clock.nowUtc();
      if (timer.isDue(now)) {
        await _completeDueRunning(
          gen: gen,
          owner: owner,
          timer: timer,
          chimeMuted: _current.chimeMuted,
          now: now,
          liveEligible: true,
        );
        return;
      }
      final paused = timer.pause(now);
      if (paused == timer) return;
      if (!await _saveTimer(gen, owner, paused)) return;
      _cancelEndTimer();
      _publishView(_current.copyWith(timer: paused, saveFailed: false));
      await _cancelAlert();
    });
  }

  Future<void> resume() {
    final gen = _generation;
    return _enqueue(() async {
      final owner = _owner;
      if (_disposed ||
          gen != _generation ||
          owner == null ||
          _current.loadStatus != FocusTimerLoadStatus.ready ||
          _current.timer.status != FocusTimerStatus.paused) {
        return;
      }
      final now = _clock.nowUtc();
      final resumed = _current.timer.resume(now);
      if (!await _saveTimer(gen, owner, resumed)) return;
      _publishView(_current.copyWith(timer: resumed, saveFailed: false));
      _armEndTimer(gen, resumed.plannedEndUtc!);
      await _scheduleAlert(resumed);
    });
  }

  Future<void> selectMode(FocusMode mode) => _applyControl(
    (timer, _) => timer.selectMode(mode),
    announceModeChange: true,
  );

  Future<void> selectPreset(FocusPreset preset) {
    if (preset.lengths == null) {
      throw ArgumentError.value(
        preset,
        'preset',
        'Custom preset has no fixed lengths',
      );
    }
    return _applyControl((timer, _) => timer.selectPreset(preset));
  }

  Future<void> setCustomLengths(FocusLengths lengths) =>
      _applyControl((timer, _) => timer.setCustomLengths(lengths));

  Future<void> nudge(int deltaMinutes) {
    if (deltaMinutes != 1 && deltaMinutes != -1) {
      throw ArgumentError.value(
        deltaMinutes,
        'deltaMinutes',
        'Nudge delta must be +1 or -1',
      );
    }
    return _applyControl(
      (timer, now) => timer.nudge(deltaMinutes, now),
      cancelAlertOnStop: false,
    );
  }

  Future<void> reset() => _applyControl((timer, _) => timer.reset());

  Future<void> skip() =>
      _applyControl((timer, _) => timer.skip(), announceModeChange: true);

  /// Sets or clears the linked task without touching the running countdown,
  /// end timer, chime, or event stream. If a running timer is already due,
  /// completes that run with its existing link first, then links the next state.
  Future<void> linkTask(FocusTaskOption? task) {
    final nextLink = task == null
        ? null
        : FocusTaskLink.snapshot(taskId: task.id, title: task.title);
    final gen = _generation;
    return _enqueue(() async {
      final owner = _owner;
      if (_disposed ||
          gen != _generation ||
          owner == null ||
          _current.loadStatus != FocusTimerLoadStatus.ready) {
        return;
      }
      final timer = _current.timer;
      final now = _clock.nowUtc();
      if (timer.isDue(now)) {
        await _completeDueRunning(
          gen: gen,
          owner: owner,
          timer: timer,
          chimeMuted: _current.chimeMuted,
          now: now,
          liveEligible: true,
        );
        if (_disposed || gen != _generation || _current.saveFailed) return;
      }
      final currentTimer = _current.timer;
      final linked = currentTimer.linkTask(nextLink);
      if (identical(linked, currentTimer) || linked == currentTimer) {
        return;
      }
      if (!await _saveTimer(gen, owner, linked)) return;
      _publishView(_current.copyWith(timer: linked, saveFailed: false));
    });
  }

  Future<void> _applyControl(
    FocusTimer? Function(FocusTimer timer, DateTime now) transition, {
    bool announceModeChange = false,
    bool cancelAlertOnStop = true,
  }) {
    final gen = _generation;
    return _enqueue(() async {
      final owner = _owner;
      if (_disposed ||
          gen != _generation ||
          owner == null ||
          _current.loadStatus != FocusTimerLoadStatus.ready) {
        return;
      }
      final timer = _current.timer;
      final now = _clock.nowUtc();
      if (timer.isDue(now)) {
        await _completeDueRunning(
          gen: gen,
          owner: owner,
          timer: timer,
          chimeMuted: _current.chimeMuted,
          now: now,
          liveEligible: true,
        );
        return;
      }
      final nextTimer = transition(timer, now);
      if (nextTimer == null ||
          identical(nextTimer, timer) ||
          nextTimer == timer) {
        return;
      }
      if (!await _saveTimer(gen, owner, nextTimer)) return;
      if (nextTimer.status != FocusTimerStatus.running) {
        _cancelEndTimer();
      }
      _publishView(_current.copyWith(timer: nextTimer, saveFailed: false));
      if (announceModeChange && nextTimer.mode != timer.mode) {
        _emitEvent(
          FocusEvent.modeChanged(
            nextTimer.mode,
            nextTimer.lengths.minutesFor(nextTimer.mode),
          ),
        );
      }
      if (nextTimer.status == FocusTimerStatus.running) {
        _armEndTimer(gen, nextTimer.plannedEndUtc!);
        await _scheduleAlert(nextTimer);
      } else if (cancelAlertOnStop) {
        await _cancelAlert();
      }
    });
  }

  /// Saves whether the floating timer over other pages is enabled.
  Future<void> setFloatingTimer(bool enabled) => _enqueue(() async {
    if (_disposed) return;
    await _stateStore.saveFloatingTimer(enabled);
    if (_disposed) return;
    _publishView(_current.copyWith(floatingTimer: enabled));
  });

  Future<void> setChimeMuted(bool muted) => _enqueue(() async {
    if (_disposed) return;
    await _stateStore.saveChimeMuted(muted);
    if (_disposed) return;
    _publishView(_current.copyWith(chimeMuted: muted));
  });

  bool _appForeground = true;

  /// Tells the service whether the app is visible. The flag changes at once;
  /// the returned future completes when the end alert has been adjusted.
  ///
  /// A timer end makes one sound: in the foreground the in-app chime only (no
  /// end alert is scheduled, and a pending one is cancelled); in the
  /// background the end alert only (scheduled here for a running timer, and at
  /// start/resume while already in the background). A notification the OS
  /// shows at a live completion is dismissed only while in the foreground.
  Future<void> setAppForeground(bool foreground) {
    if (_appForeground == foreground) return Future<void>.value();
    _appForeground = foreground;
    final gen = _generation;
    return _enqueue(() async {
      if (_disposed || gen != _generation || _appForeground != foreground) {
        return;
      }
      if (foreground) {
        await _cancelAlert();
        return;
      }
      if (_current.loadStatus != FocusTimerLoadStatus.ready) return;
      final timer = _current.timer;
      final endsAt = timer.plannedEndUtc;
      if (timer.status != FocusTimerStatus.running ||
          endsAt == null ||
          !endsAt.isAfter(_clock.nowUtc())) {
        return;
      }
      await _scheduleAlert(timer);
    });
  }

  Future<void> recheck() {
    final gen = _generation;
    return _enqueue(() async {
      final owner = _owner;
      if (_disposed || gen != _generation || owner == null) return;
      if (_current.loadStatus == FocusTimerLoadStatus.failed) {
        await _loadAndRestore(gen: gen, owner: owner);
        return;
      }
      if (_current.loadStatus != FocusTimerLoadStatus.ready) return;
      final timer = _current.timer;
      if (timer.status != FocusTimerStatus.running) return;
      final now = _clock.nowUtc();
      if (timer.isDue(now)) {
        await _completeDueRunning(
          gen: gen,
          owner: owner,
          timer: timer,
          chimeMuted: _current.chimeMuted,
          now: now,
          liveEligible: false,
          confirmAfterRetry: _current.saveFailed,
        );
        return;
      }
      _armEndTimer(gen, timer.plannedEndUtc!);
      await _scheduleAlert(timer);
    });
  }

  Future<void> retry() {
    final gen = _generation;
    return _enqueue(() async {
      final owner = _owner;
      if (_disposed ||
          gen != _generation ||
          owner == null ||
          _current.loadStatus != FocusTimerLoadStatus.failed) {
        return;
      }
      _publishView(
        _current.copyWith(
          timer: FocusTimer.initial(),
          loadStatus: FocusTimerLoadStatus.loading,
          saveFailed: false,
        ),
      );
      await _loadAndRestore(gen: gen, owner: owner);
    });
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _cancelEndTimer();
    await _sessionSub.cancel();
    await _stateController.close();
    await _eventsController.close();
  }

  void _onSession(CloudSessionSnapshot snapshot) {
    if (_disposed) return;
    switch (snapshot.status) {
      case CloudSessionStatus.unknown:
        return;
      case CloudSessionStatus.signedIn:
        final nextId = snapshot.accountId;
        if (nextId == null || nextId.trim().isEmpty || nextId == _owner) {
          return;
        }
        final hadPreviousOwner = _owner != null;
        _sawSignedOut = false;
        _cancelEndTimer();
        final gen = ++_generation;
        _owner = nextId;
        _publishView(
          _current.copyWith(
            owner: nextId,
            timer: FocusTimer.initial(),
            loadStatus: FocusTimerLoadStatus.loading,
            saveFailed: false,
          ),
        );
        _enqueue(() async {
          if (_disposed) return;
          if (hadPreviousOwner) {
            await _cancelAlert();
            await _stateStore.clear();
          }
          if (_disposed || gen != _generation) return;
          await _loadAndRestore(gen: gen, owner: nextId);
        });
      case CloudSessionStatus.signedOut:
        if (_owner == null && _sawSignedOut) return;
        _sawSignedOut = true;
        _cancelEndTimer();
        ++_generation;
        _owner = null;
        _publishView(
          _current.copyWith(
            clearOwner: true,
            timer: FocusTimer.initial(),
            loadStatus: FocusTimerLoadStatus.loading,
            saveFailed: false,
          ),
        );
        _enqueue(() async {
          if (_disposed) return;
          await _cancelAlert();
          await _stateStore.clear();
        });
    }
  }

  Future<void> _loadAndRestore({
    required int gen,
    required String owner,
  }) async {
    final muted = await _stateStore.readChimeMuted();
    if (_disposed || gen != _generation) return;

    final floating = await _stateStore.readFloatingTimer();
    if (_disposed || gen != _generation) return;

    final readResult = await _stateStore.read();
    if (_disposed || gen != _generation) return;

    if (readResult.failureOrNull != null) {
      _publishView(
        _current.copyWith(
          timer: FocusTimer.initial(),
          chimeMuted: muted,
          floatingTimer: floating,
          loadStatus: FocusTimerLoadStatus.failed,
          saveFailed: false,
        ),
      );
      return;
    }

    final snapshot = readResult.valueOrNull;
    if (snapshot != null && snapshot.owner != owner) {
      await _cancelAlert();
      await _stateStore.clear();
      if (_disposed || gen != _generation) return;
      _publishView(
        _current.copyWith(
          timer: FocusTimer.initial(),
          chimeMuted: muted,
          floatingTimer: floating,
          loadStatus: FocusTimerLoadStatus.ready,
          saveFailed: false,
        ),
      );
      return;
    }

    final restored = snapshot?.timer ?? FocusTimer.initial();
    if (restored.status != FocusTimerStatus.running) {
      _cancelEndTimer();
      _publishView(
        _current.copyWith(
          timer: restored,
          chimeMuted: muted,
          floatingTimer: floating,
          loadStatus: FocusTimerLoadStatus.ready,
          saveFailed: false,
        ),
      );
      return;
    }

    final now = _clock.nowUtc();
    if (!restored.isDue(now)) {
      _publishView(
        _current.copyWith(
          timer: restored,
          chimeMuted: muted,
          floatingTimer: floating,
          loadStatus: FocusTimerLoadStatus.ready,
          saveFailed: false,
        ),
      );
      _armEndTimer(gen, restored.plannedEndUtc!);
      await _scheduleAlert(restored);
      return;
    }

    _publishView(_current.copyWith(floatingTimer: floating));
    await _completeDueRunning(
      gen: gen,
      owner: owner,
      timer: restored,
      chimeMuted: muted,
      now: now,
      liveEligible: false,
    );
  }

  Future<void> _completeDueRunning({
    required int gen,
    required String owner,
    required FocusTimer timer,
    required bool chimeMuted,
    required DateTime now,
    required bool liveEligible,
    bool confirmAfterRetry = false,
  }) async {
    final plannedEnd = timer.plannedEndUtc!;
    // A retry after a failed save confirms the completion while the app is in
    // the foreground, as a live completion would.
    final isLive =
        (liveEligible &&
            !now.isBefore(plannedEnd) &&
            now.difference(plannedEnd) <= _liveWindow) ||
        (confirmAfterRetry && _appForeground);
    final endedMode = timer.mode;

    if (endedMode == FocusMode.focus) {
      final result = await _completeSession.complete(
        owner: owner,
        timer: timer,
        isCurrentOwner: (id) =>
            !_disposed && gen == _generation && _owner == id,
      );
      if (_disposed || gen != _generation) return;

      if (result.failureOrNull != null) {
        _cancelEndTimer();
        _publishView(
          _current.copyWith(
            timer: timer,
            chimeMuted: chimeMuted,
            loadStatus: FocusTimerLoadStatus.ready,
            saveFailed: true,
          ),
        );
        _emitEvent(const FocusEvent.saveFailed());
        return;
      }

      final completed = result.valueOrNull;
      if (completed == null) {
        // Clock stepped back between service read and command read: still running.
        _publishView(
          _current.copyWith(
            timer: timer,
            chimeMuted: chimeMuted,
            loadStatus: FocusTimerLoadStatus.ready,
            saveFailed: false,
          ),
        );
        _armEndTimer(gen, timer.plannedEndUtc!);
        await _scheduleAlert(timer);
        return;
      }

      final nextTimer = completed.nextTimer;
      _cancelEndTimer();
      _publishView(
        _current.copyWith(
          timer: nextTimer,
          chimeMuted: chimeMuted,
          loadStatus: FocusTimerLoadStatus.ready,
          saveFailed: false,
        ),
      );
      if (isLive) {
        _emitEvent(FocusEvent.completed(completed.outcome.xp, FocusMode.focus));
        if (_appForeground && !_current.chimeMuted) _playChime();
        if (_appForeground) await _dismissShownAlert();
      }
      return;
    }

    final (nextTimer, _) = timer.completeAt(now);
    if (!await _saveTimer(gen, owner, nextTimer)) return;
    _cancelEndTimer();

    _publishView(
      _current.copyWith(
        timer: nextTimer,
        chimeMuted: chimeMuted,
        loadStatus: FocusTimerLoadStatus.ready,
        saveFailed: false,
      ),
    );
    if (isLive) {
      _emitEvent(FocusEvent.completed(0, endedMode));
      if (_appForeground && !_current.chimeMuted) _playChime();
      if (_appForeground) await _dismissShownAlert();
    }
  }

  /// Persists [timer]. Returns false when the service was disposed, the owner
  /// changed, or the save failed (then `saveFailed` is published and
  /// [FocusEvent.saveFailed] emitted, like the completion path).
  Future<bool> _saveTimer(int gen, String owner, FocusTimer timer) async {
    final result = await _stateStore.save(
      FocusTimerSnapshot(owner: owner, timer: timer),
    );
    if (_disposed || gen != _generation) return false;
    if (result.failureOrNull != null) {
      _publishView(_current.copyWith(saveFailed: true));
      _emitEvent(const FocusEvent.saveFailed());
      return false;
    }
    return true;
  }

  void _armEndTimer(int gen, DateTime plannedEndUtc) {
    _cancelEndTimer();
    if (_disposed || gen != _generation) return;
    final remaining = plannedEndUtc.difference(_clock.nowUtc().toUtc());
    final delay = remaining.isNegative
        ? Duration.zero
        : remaining > _maxEndTimerSlice
        ? _maxEndTimerSlice
        : remaining;
    _endTimer = Timer(
      delay,
      () => _enqueue(() async {
        if (_disposed || gen != _generation) return;
        final owner = _owner;
        if (owner == null ||
            _current.loadStatus != FocusTimerLoadStatus.ready) {
          return;
        }
        final timer = _current.timer;
        if (timer.status != FocusTimerStatus.running) return;
        final currentNow = _clock.nowUtc();
        if (!timer.isDue(currentNow)) {
          _armEndTimer(gen, timer.plannedEndUtc!);
          return;
        }
        await _completeDueRunning(
          gen: gen,
          owner: owner,
          timer: timer,
          chimeMuted: _current.chimeMuted,
          now: currentNow,
          liveEligible: true,
        );
      }),
    );
  }

  void _cancelEndTimer() {
    _endTimer?.cancel();
    _endTimer = null;
  }

  void _playChime() {
    try {
      unawaited(_chime.play().catchError((Object _) {}));
    } catch (_) {
      // Chime failures never break the timer or queue.
    }
  }

  Future<void> _safeAlert(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // Alert failures never break, delay, or reorder timer state changes.
    }
  }

  Future<void> _requestPermissionIfNeeded() async {
    final alerts = _alerts;
    if (alerts == null) return;
    final asked = await _stateStore.readNotificationsAsked();
    if (_disposed || asked) return;
    await _safeAlert(alerts.requestPermissionOnce);
    if (_disposed) return;
    await _stateStore.markNotificationsAsked();
  }

  Future<void> _scheduleAlert(FocusTimer timer) async {
    final alerts = _alerts;
    final titles = _alertTitles;
    final endsAt = timer.plannedEndUtc;
    if (alerts == null || titles == null || endsAt == null) return;
    // In the foreground the chime is the only sound; the alert is scheduled
    // when the app goes to the background (setAppForeground).
    if (_appForeground) return;
    await _safeAlert(
      () => alerts.scheduleEnd(
        endsAtUtc: endsAt,
        mode: timer.mode,
        title: titles.titleFor(timer.mode),
      ),
    );
  }

  Future<void> _cancelAlert() async {
    final alerts = _alerts;
    if (alerts == null) return;
    await _safeAlert(alerts.cancel);
  }

  Future<void> _dismissShownAlert() async {
    final alerts = _alerts;
    if (alerts == null) return;
    await _safeAlert(alerts.dismissShown);
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _queue.then((_) => action());
    _queue = next.catchError((Object _) {});
    return _queue;
  }

  void _publishView(FocusTimerView next) {
    if (_disposed || next == _current) return;
    _current = next;
    _stateController.add(next);
  }

  void _emitEvent(FocusEvent event) {
    if (_disposed) return;
    _eventsController.add(event);
  }
}
