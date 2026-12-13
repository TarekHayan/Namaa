import 'dart:convert';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

enum _FocusFlag {
  chimeMuted(PreferenceFocusTimerStore.chimeMutedKey),
  floatingTimer(PreferenceFocusTimerStore.floatingTimerKey),
  notificationsAsked(PreferenceFocusTimerStore.notificationsAskedKey);

  const _FocusFlag(this.key);
  final String key;
}

/// Keeps the device-local Focus timer snapshot and device choices in the
/// encrypted preferences table through [LocalStorePort].
///
/// Invalid or unreadable values return `null` (or `false` for choices) without
/// throwing. Failed choice writes stay in memory for the current run only and
/// are not surfaced as errors, matching `LocalIntroStore`.
final class PreferenceFocusTimerStore implements FocusTimerStatePort {
  PreferenceFocusTimerStore(this._store);

  /// Preference key for the `focus.timer.v1` JSON snapshot.
  static const String timerKey = 'focus.timer.v1';

  /// Preference key for whether the completion chime is muted.
  static const String chimeMutedKey = 'focus.chime_muted';

  /// Preference key for whether the floating timer overlay is enabled.
  static const String floatingTimerKey = 'focus.floating_timer';

  /// Preference key marking that the notification prompt was shown once.
  static const String notificationsAskedKey = 'focus.notifications.asked';

  static const int _schemaVersion = 1;

  final LocalStorePort _store;
  final Map<_FocusFlag, bool> _flags = {};
  Future<void> _writes = Future<void>.value();

  /// Encodes [snapshot] as the `focus.timer.v1` JSON payload (data-model.md).
  /// Shared with `DriftFocusUnitOfWork` so completion writes the exact same
  /// format under [timerKey].
  static String encodeSnapshot(FocusTimerSnapshot snapshot) {
    final timer = snapshot.timer;
    final payload = <String, Object?>{
      'v': _schemaVersion,
      'owner': snapshot.owner,
      'mode': timer.mode.code,
      'preset': timer.preset.code,
      'lengths': <String, int>{
        'focus': timer.lengths.focusMinutes,
        'short_break': timer.lengths.shortBreakMinutes,
        'long_break': timer.lengths.longBreakMinutes,
      },
      'status': timer.status.code,
      if (timer.status == FocusTimerStatus.running)
        'planned_end_utc': focusUtcText(timer.plannedEndUtc!)
      else
        'remaining_ms': timer.remaining!.inMilliseconds,
      'session_id': timer.sessionId,
      'task': timer.taskLink == null
          ? null
          : <String, String>{
              'id': timer.taskLink!.taskId,
              'title': timer.taskLink!.titleSnapshot,
            },
    };
    return jsonEncode(payload);
  }

  /// Decodes a stored `focus.timer.v1` JSON string, returning `null` on any
  /// malformed input or invariant violation without throwing.
  static FocusTimerSnapshot? decodeSnapshot(String raw) {
    if (raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['v'] != _schemaVersion) return null;

      final owner = decoded['owner'];
      final modeCode = decoded['mode'];
      final presetCode = decoded['preset'];
      final statusCode = decoded['status'];
      final rawLengths = decoded['lengths'];
      if (owner is! String ||
          modeCode is! String ||
          presetCode is! String ||
          statusCode is! String ||
          rawLengths is! Map<String, dynamic>) {
        return null;
      }

      final focusMinutes = rawLengths['focus'];
      final shortBreakMinutes = rawLengths['short_break'];
      final longBreakMinutes = rawLengths['long_break'];
      if (focusMinutes is! int ||
          shortBreakMinutes is! int ||
          longBreakMinutes is! int) {
        return null;
      }

      final mode = FocusMode.parse(modeCode);
      final preset = FocusPreset.parse(presetCode);
      final status = FocusTimerStatus.parse(statusCode);
      final lengths = FocusLengths(
        focusMinutes: focusMinutes,
        shortBreakMinutes: shortBreakMinutes,
        longBreakMinutes: longBreakMinutes,
      );

      final rawPlannedEnd = decoded['planned_end_utc'];
      final rawRemainingMs = decoded['remaining_ms'];
      final DateTime? plannedEndUtc;
      final Duration? remaining;
      if (status == FocusTimerStatus.running) {
        if (rawRemainingMs != null || rawPlannedEnd is! String) return null;
        final parsedEnd = DateTime.tryParse(rawPlannedEnd);
        if (parsedEnd == null || !parsedEnd.isUtc) return null;
        plannedEndUtc = parsedEnd;
        remaining = null;
      } else {
        if (rawPlannedEnd != null || rawRemainingMs is! int) return null;
        plannedEndUtc = null;
        remaining = Duration(milliseconds: rawRemainingMs);
      }

      final rawSessionId = decoded['session_id'];
      if (rawSessionId != null && rawSessionId is! String) return null;

      final rawTask = decoded['task'];
      final FocusTaskLink? taskLink;
      if (rawTask == null) {
        taskLink = null;
      } else if (rawTask is Map<String, dynamic>) {
        final taskId = rawTask['id'];
        final taskTitle = rawTask['title'];
        if (taskId is! String || taskTitle is! String) return null;
        taskLink = FocusTaskLink(taskId: taskId, titleSnapshot: taskTitle);
      } else {
        return null;
      }

      return FocusTimerSnapshot(
        owner: owner,
        timer: FocusTimer(
          mode: mode,
          preset: preset,
          lengths: lengths,
          status: status,
          plannedEndUtc: plannedEndUtc,
          remaining: remaining,
          sessionId: rawSessionId as String?,
          taskLink: taskLink,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<AppResult<void>> _enqueueWrite(String key, String value) {
    final next = _writes.then((_) => _store.savePreference(key, value));
    _writes = next.then<void>((_) {}, onError: (_) {});
    return next;
  }

  @override
  Future<AppResult<FocusTimerSnapshot?>> read() async {
    final result = await _store.readPreference(timerKey);
    if (result.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final raw = result.valueOrNull;
    if (raw == null || raw.isEmpty) return const AppResult.success(null);
    return AppResult.success(decodeSnapshot(raw));
  }

  @override
  Future<AppResult<void>> save(FocusTimerSnapshot snapshot) =>
      _enqueueWrite(timerKey, encodeSnapshot(snapshot));

  @override
  Future<AppResult<void>> clear() => _enqueueWrite(timerKey, '');

  Future<bool> _readFlag(_FocusFlag flag) async {
    final cached = _flags[flag];
    if (cached != null) return cached;
    final result = await _store.readPreference(flag.key);
    if (result.failureOrNull != null) {
      // Never cache a fallback false after a failed read so the next read
      // tries again; a choice saved while waiting still wins.
      return _flags[flag] ?? false;
    }
    final loaded = result.valueOrNull == 'true';
    // A save may have updated the flag while the read was waiting.
    return _flags[flag] ??= loaded;
  }

  Future<void> _saveFlag(_FocusFlag flag, bool value) async {
    _flags[flag] = value;
    await _enqueueWrite(flag.key, value ? 'true' : 'false');
  }

  @override
  Future<bool> readChimeMuted() => _readFlag(_FocusFlag.chimeMuted);

  @override
  Future<void> saveChimeMuted(bool muted) =>
      _saveFlag(_FocusFlag.chimeMuted, muted);

  @override
  Future<bool> readFloatingTimer() => _readFlag(_FocusFlag.floatingTimer);

  @override
  Future<void> saveFloatingTimer(bool enabled) =>
      _saveFlag(_FocusFlag.floatingTimer, enabled);

  @override
  Future<bool> readNotificationsAsked() =>
      _readFlag(_FocusFlag.notificationsAsked);

  @override
  Future<void> markNotificationsAsked() async {
    if (_flags[_FocusFlag.notificationsAsked] == true) return;
    await _saveFlag(_FocusFlag.notificationsAsked, true);
  }
}
