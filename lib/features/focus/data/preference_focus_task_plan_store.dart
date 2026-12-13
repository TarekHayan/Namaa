import 'dart:convert';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/focus/application/focus_task_plan_state_port.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';

/// Keeps the task plan coordinator's device-local state in the encrypted
/// preferences table, beside the timer's own `focus.timer.v1` snapshot.
///
/// Invalid or unreadable values read as null; failed writes are not surfaced
/// (the next change writes again).
final class PreferenceFocusTaskPlanStore implements FocusTaskPlanStatePort {
  PreferenceFocusTaskPlanStore(this._store);

  /// The user's own lengths while a task's setup is lending its own.
  static const String userLengthsKey = 'focus.plan.user_lengths.v1';

  /// The unanswered «المهمة خلصت؟» question.
  static const String pendingDoneKey = 'focus.plan.pending_done.v1';

  final LocalStorePort _store;
  Future<void> _writes = Future<void>.value();

  Future<void> _write(String key, String value) {
    final next = _writes.then((_) async {
      try {
        await _store.savePreference(key, value);
      } catch (_) {}
    });
    _writes = next;
    return next;
  }

  Future<Map<String, dynamic>?> _readJson(String key) async {
    try {
      final result = await _store.readPreference(key);
      final raw = result.valueOrNull;
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<FocusUserLengths?> readUserLengths(String owner) async {
    final json = await _readJson(userLengthsKey);
    if (json == null || json['owner'] != owner) return null;
    try {
      final preset = FocusPreset.parse(json['preset'] as String);
      final lengths = json['lengths'] as Map<String, dynamic>;
      return FocusUserLengths(
        preset: preset,
        lengths: FocusLengths(
          focusMinutes: lengths['focus'] as int,
          shortBreakMinutes: lengths['short_break'] as int,
          longBreakMinutes: lengths['long_break'] as int,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveUserLengths(String owner, FocusUserLengths lengths) =>
      _write(
        userLengthsKey,
        jsonEncode(<String, Object?>{
          'owner': owner,
          'preset': lengths.preset.code,
          'lengths': <String, int>{
            'focus': lengths.lengths.focusMinutes,
            'short_break': lengths.lengths.shortBreakMinutes,
            'long_break': lengths.lengths.longBreakMinutes,
          },
        }),
      );

  @override
  Future<void> clearUserLengths() => _write(userLengthsKey, '');

  @override
  Future<FocusPendingDone?> readPendingDone(String owner) async {
    final json = await _readJson(pendingDoneKey);
    if (json == null || json['owner'] != owner) return null;
    final taskId = json['task_id'];
    final title = json['title'];
    if (taskId is! String || title is! String || taskId.isEmpty) return null;
    return FocusPendingDone(owner: owner, taskId: taskId, title: title);
  }

  @override
  Future<void> savePendingDone(FocusPendingDone pending) => _write(
    pendingDoneKey,
    jsonEncode(<String, Object?>{
      'owner': pending.owner,
      'task_id': pending.taskId,
      'title': pending.title,
    }),
  );

  @override
  Future<void> clearPendingDone() => _write(pendingDoneKey, '');
}
