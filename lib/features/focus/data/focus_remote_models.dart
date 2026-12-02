import 'dart:convert';

import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart';

/// One dispatch receipt returned by `apply_focus_session_v1`.
final class FocusDispatchReceipt {
  const FocusDispatchReceipt({
    required this.operationId,
    required this.session,
    required this.canonicalAward,
    required this.replayed,
  });

  final String operationId;
  final FocusSession session;
  final XpAward canonicalAward;
  final bool replayed;
}

/// Wire mappers and strict parsers for Focus outbound synchronization
/// (contracts/focus-sync.md, migration 0018).
abstract final class FocusRemoteModels {
  static const int _maxOperationIdLength = 128;
  static const int _maxOffsetMinutes = 1080;
  static const int _maxFocusAwardAmount = 108;
  static final RegExp _localDatePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Builds the `apply_focus_session_v1` RPC parameter map from [session] and
  /// [operationId]. Never carries an owner or an XP amount.
  static Map<String, Object?> applyParams({
    required FocusSession session,
    required String operationId,
  }) {
    _requireOperationId(operationId);
    return <String, Object?>{
      'p_session_id': session.sessionId,
      'p_local_date': session.localDate,
      'p_duration_minutes': session.durationMinutes,
      'p_task_id': session.taskId,
      'p_task_title': session.taskTitle,
      'p_completed_at': focusUtcText(session.completedAtUtc),
      'p_local_offset_minutes': session.localOffsetMinutes,
      'p_operation_id': operationId,
    };
  }

  /// Parses one `focus_sessions` row (or the RPC's `session` object) into a
  /// domain [FocusSession], rejecting foreign owners or malformed fields.
  static FocusSession session(Map<String, dynamic> row, String accountId) {
    if (accountId.trim().isEmpty) {
      throw const FormatException('Focus session owner is blank');
    }
    final owner = row['owner'];
    if (owner != null && owner != accountId) {
      throw const FormatException('Foreign Focus session row');
    }
    final fields = _parseSessionFields(row);
    try {
      return FocusSession(
        accountId: accountId,
        sessionId: fields.sessionId,
        durationMinutes: fields.durationMinutes,
        taskId: fields.taskId,
        taskTitle: fields.taskTitle,
        completedAtUtc: fields.completedAtUtc,
        localDate: fields.localDate,
        localOffsetMinutes: fields.localOffsetMinutes,
      );
    } on ArgumentError catch (error) {
      throw FormatException('Invalid Focus session: ${error.message}');
    }
  }

  /// Strictly parses the RPC's `canonical_award` object into [XpAward].
  static XpAward award(Map<String, dynamic> row, String accountId) {
    if (accountId.trim().isEmpty) {
      throw const FormatException('Focus award owner is blank');
    }
    final owner = row['owner'];
    if (owner != null && owner != accountId) {
      throw const FormatException('Foreign Focus award row');
    }
    final source = row['source'];
    if (source != kFocusDoneAwardSource) {
      throw const FormatException('Unexpected Focus award source');
    }
    final sourceId = row['source_id'];
    if (sourceId is! String || sourceId.trim().isEmpty) {
      throw const FormatException('Focus award lacks source_id');
    }
    final amount = row['amount'];
    if (amount is! int || amount < 0 || amount > _maxFocusAwardAmount) {
      throw const FormatException('Focus award amount out of range');
    }
    final awardedAt = _instant(row['awarded_at'], 'awarded_at');
    return XpAward(
      accountId: accountId,
      source: kFocusDoneAwardSource,
      sourceId: sourceId,
      amount: amount,
      awardedAt: awardedAt,
    );
  }

  /// Strictly parses the `apply_focus_session_v1` JSON response. Missing or
  /// malformed fields always throw [FormatException] and never default.
  static FocusDispatchReceipt receipt(
    Map<String, dynamic> row, {
    required String accountId,
    required String operationId,
    required String sessionId,
  }) {
    final owner = row['owner'];
    if (owner != null && owner != accountId) {
      throw const FormatException('Foreign Focus receipt');
    }
    final opId = row['operation_id'];
    if (opId is! String || opId.trim().isEmpty || opId != operationId) {
      throw const FormatException('Focus receipt operation mismatch');
    }
    if (row.containsKey('session_id') && row['session_id'] != sessionId) {
      throw const FormatException('Focus receipt session_id mismatch');
    }
    final replayed = row['replayed'];
    if (replayed is! bool) {
      throw const FormatException('Focus receipt lacks boolean replayed flag');
    }
    final sessionRaw = row['session'];
    if (sessionRaw is! Map) {
      throw const FormatException('Focus receipt lacks session object');
    }
    final parsedSession = session(
      Map<String, dynamic>.from(sessionRaw),
      accountId,
    );
    if (parsedSession.sessionId != sessionId) {
      throw const FormatException('Focus receipt session mismatch');
    }
    final awardRaw = row['canonical_award'];
    if (awardRaw is! Map) {
      throw const FormatException('Focus receipt lacks canonical_award object');
    }
    final parsedAward = award(Map<String, dynamic>.from(awardRaw), accountId);
    if (parsedAward.sourceId != sessionId) {
      throw const FormatException('Focus receipt award identity mismatch');
    }
    return FocusDispatchReceipt(
      operationId: opId,
      session: parsedSession,
      canonicalAward: parsedAward,
      replayed: replayed,
    );
  }

  /// Semantic wire payload matching the outbox format (no owner, no XP).
  static String payload(FocusSession session) => jsonEncode(<String, Object?>{
    'session_id': session.sessionId,
    'local_date': session.localDate,
    'duration_minutes': session.durationMinutes,
    'task_id': session.taskId,
    'task_title': session.taskTitle,
    'completed_at': focusUtcText(session.completedAtUtc),
    'local_offset_minutes': session.localOffsetMinutes,
  });

  static void _requireOperationId(String operationId) {
    if (operationId.trim().isEmpty ||
        operationId.length > _maxOperationIdLength) {
      throw const FormatException('Invalid Focus operation_id');
    }
  }

  static _ParsedSessionFields _parseSessionFields(Map<String, dynamic> row) {
    final sessionId = row['session_id'];
    if (sessionId is! String || sessionId.trim().isEmpty) {
      throw const FormatException('Focus session lacks session_id');
    }
    final localDate = row['local_date'];
    if (localDate is! String || !_localDatePattern.hasMatch(localDate)) {
      throw const FormatException('Focus session has invalid local_date');
    }
    final durationMinutes = row['duration_minutes'];
    if (durationMinutes is! int ||
        durationMinutes < kFocusMinMinutes ||
        durationMinutes > kFocusMaxMinutes) {
      throw const FormatException(
        'Focus session duration_minutes out of range',
      );
    }
    final taskId = row['task_id'];
    if (taskId != null && taskId is! String) {
      throw const FormatException('Focus session task_id must be a string');
    }
    final taskTitle = row['task_title'];
    if (taskTitle != null && taskTitle is! String) {
      throw const FormatException('Focus session task_title must be a string');
    }
    if ((taskId == null) != (taskTitle == null)) {
      throw const FormatException(
        'Focus session task_id and task_title must appear together',
      );
    }
    if (taskId is String && taskId.trim().isEmpty) {
      throw const FormatException('Focus session task_id is blank');
    }
    if (taskTitle is String && !FocusTaskLink.isValidTitle(taskTitle)) {
      throw const FormatException('Focus session task_title is invalid');
    }
    final completedAt = _instant(row['completed_at'], 'completed_at');
    final offset = row['local_offset_minutes'];
    if (offset is! int || offset.abs() > _maxOffsetMinutes) {
      throw const FormatException('Focus session local_offset_minutes invalid');
    }
    if (localDate != FocusSession.localDateFor(completedAt, offset)) {
      throw const FormatException(
        'Focus session local_date does not match completed_at and offset',
      );
    }
    return _ParsedSessionFields(
      sessionId: sessionId,
      localDate: localDate,
      durationMinutes: durationMinutes,
      taskId: taskId as String?,
      taskTitle: taskTitle as String?,
      completedAtUtc: completedAt,
      localOffsetMinutes: offset,
    );
  }

  static DateTime _instant(Object? value, String field) {
    if (value is! String) {
      throw FormatException('Focus row lacks $field');
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw FormatException('Focus $field is not a valid timestamp');
    }
    // Only strings carrying `Z` or an explicit offset parse as UTC; naive
    // strings depend on the device timezone and are rejected.
    if (!parsed.isUtc) {
      throw FormatException('Focus $field has no time zone');
    }
    return parsed;
  }
}

final class _ParsedSessionFields {
  const _ParsedSessionFields({
    required this.sessionId,
    required this.localDate,
    required this.durationMinutes,
    required this.taskId,
    required this.taskTitle,
    required this.completedAtUtc,
    required this.localOffsetMinutes,
  });

  final String sessionId;
  final String localDate;
  final int durationMinutes;
  final String? taskId;
  final String? taskTitle;
  final DateTime completedAtUtc;
  final int localOffsetMinutes;
}
