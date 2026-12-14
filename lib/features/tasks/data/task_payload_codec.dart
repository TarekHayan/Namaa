import 'dart:convert';

import 'package:namma_project/features/tasks/domain/legacy_task_step.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

/// Stable JSON codec for local outbox and remote Task aggregate payloads.
final class TaskPayloadCodec {
  const TaskPayloadCodec();

  String encode(Task task) => jsonEncode(<String, Object?>{
    'id': task.id,
    'accountId': task.accountId,
    'title': task.title,
    'description': task.description,
    'scheduledDate': task.scheduledDate == null
        ? null
        : _date(task.scheduledDate!),
    'scheduledTime': task.scheduledTime?.toIso8601String(),
    'targetDeadline': task.targetDeadline?.toUtc().toIso8601String(),
    'targetDeadlineUtcOffsetMinutes': task.targetDeadlineUtcOffsetMinutes,
    'category': task.category.name,
    'quadrant': _quadrant(task.quadrant),
    'estimatedDurationMinutes': task.estimatedDurationMinutes,
    // Absent when the task has no plan of its own (older clients omit it).
    if (task.focusPlan case final plan?) 'focusPlan': encodePlan(plan),
    // Project tasks only (011); absent for a standalone task.
    if (task.placement case final place?) ...<String, Object?>{
      'projectId': place.projectId,
      if (place.branchId != null) 'branchId': place.branchId,
      'sortKey': place.sortKey,
    },
    // Tasks have no steps (011 FR-029a). The field stays, always empty,
    // because older builds require it.
    'checklistItems': const <Object?>[],
    'completedAt': task.completedAt?.toUtc().toIso8601String(),
    'completionChangedAt': task.completionChangedAt.toIso8601String(),
    // Kept in the wire payload for the server contract; never read back.
    'completionXp': kTaskCompletionXp,
    'createdAt': task.createdAt.toUtc().toIso8601String(),
    'updatedAt': task.updatedAt.toUtc().toIso8601String(),
    'deletedAt': task.deletedAt?.toUtc().toIso8601String(),
  });

  Task decode(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Task payload must be a JSON object');
      }
      return Task.restore(
        id: _string(decoded, 'id'),
        accountId: _string(decoded, 'accountId'),
        title: _string(decoded, 'title'),
        description: _nullableString(decoded, 'description'),
        scheduledDate: _nullableString(decoded, 'scheduledDate') == null
            ? null
            : _parseDate(_string(decoded, 'scheduledDate')),
        scheduledTime: _nullableLocalDateTime(decoded, 'scheduledTime'),
        targetDeadline: _nullableUtcDateTime(decoded, 'targetDeadline'),
        targetDeadlineUtcOffsetMinutes: _nullableInt(
          decoded,
          'targetDeadlineUtcOffsetMinutes',
        ),
        category: _category(_string(decoded, 'category')),
        quadrant: _parseQuadrant(_string(decoded, 'quadrant')),
        estimatedDurationMinutes: _nullableInt(
          decoded,
          'estimatedDurationMinutes',
        ),
        focusPlan: _focusPlan(decoded['focusPlan']),
        placement: _placement(decoded),
        legacySteps: legacySteps(decoded['checklistItems']),
        completedAt: _nullableUtcDateTime(decoded, 'completedAt'),
        completionChangedAt: _nullableUtcDateTime(
          decoded,
          'completionChangedAt',
        ),
        createdAt: _utcDateTime(decoded, 'createdAt'),
        updatedAt: _utcDateTime(decoded, 'updatedAt'),
        deletedAt: _nullableUtcDateTime(decoded, 'deletedAt'),
      );
    } on FormatException {
      rethrow;
    } on Object catch (error) {
      throw FormatException('Invalid Task payload', error);
    }
  }

  /// The wire shape of a task's focus plan.
  static Map<String, int> encodePlan(TaskFocusPlan plan) => <String, int>{
    'focusMinutes': plan.focusMinutes,
    'shortBreakMinutes': plan.shortBreakMinutes,
    'longBreakMinutes': plan.longBreakMinutes,
    'longBreakEvery': plan.longBreakEvery,
  };

  static TaskFocusPlan? _focusPlan(Object? value) {
    if (value == null) return null;
    if (value is! Map<String, dynamic>) {
      throw const FormatException('focusPlan must be a JSON object or null');
    }
    return TaskFocusPlan(
      focusMinutes: _integer(value, 'focusMinutes'),
      shortBreakMinutes: _integer(value, 'shortBreakMinutes'),
      longBreakMinutes: _integer(value, 'longBreakMinutes'),
      longBreakEvery: _integer(value, 'longBreakEvery'),
    );
  }

  static TaskPlacement? _placement(Map<String, dynamic> map) {
    final hasProject = map.containsKey('projectId');
    final hasKey = map.containsKey('sortKey');
    if (hasProject != hasKey) {
      throw const FormatException('projectId and sortKey go together');
    }
    if (!hasProject) {
      if (map.containsKey('branchId')) {
        throw const FormatException('branchId needs projectId and sortKey');
      }
      return null;
    }
    final key = map['sortKey'];
    if (key is! num) {
      throw const FormatException('sortKey must be a number');
    }
    return TaskPlacement(
      projectId: _string(map, 'projectId'),
      branchId: _nullableString(map, 'branchId'),
      sortKey: key.toDouble(),
    );
  }

  /// The steps an older build stored, as far as they can be read: an entry
  /// that is not an object with an id and a ticked flag is skipped, and a
  /// missing or odd field is an empty list, so old data never stops a task
  /// from loading.
  static List<LegacyTaskStep> legacySteps(Object? value) {
    if (value is! List<dynamic>) return const <LegacyTaskStep>[];
    return <LegacyTaskStep>[
      for (final entry in value)
        if (entry is Map<String, dynamic> &&
            entry['id'] is String &&
            (entry['id'] as String).trim().isNotEmpty &&
            entry['completed'] is bool)
          LegacyTaskStep(
            id: (entry['id'] as String).trim(),
            completed: entry['completed'] as bool,
          ),
    ];
  }

  /// The stored form of [steps] in the local row (never sent anywhere).
  static String encodeLegacySteps(List<LegacyTaskStep> steps) =>
      jsonEncode(<Map<String, Object?>>[
        for (final step in steps)
          <String, Object?>{'id': step.id, 'completed': step.completed},
      ]);

  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  static DateTime _parseDate(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) {
      throw const FormatException('scheduledDate must use YYYY-MM-DD');
    }
    final result = DateTime(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
    if (_date(result) != value) {
      throw const FormatException('scheduledDate is not a valid date');
    }
    return result;
  }

  static DateTime _utcDateTime(Map<String, dynamic> map, String key) {
    final parsed = DateTime.tryParse(_string(map, key));
    if (parsed == null) {
      throw FormatException('$key must be an ISO-8601 date-time');
    }
    return parsed.toUtc();
  }

  static DateTime? _nullableUtcDateTime(Map<String, dynamic> map, String key) {
    if (map[key] == null) {
      return null;
    }
    return _utcDateTime(map, key);
  }

  static DateTime? _nullableLocalDateTime(
    Map<String, dynamic> map,
    String key,
  ) {
    final value = _nullableString(map, key);
    if (value == null) {
      return null;
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null || parsed.isUtc || _hasExplicitOffset(value)) {
      throw FormatException('$key must be a local wall-clock date-time');
    }
    return parsed;
  }

  static bool _hasExplicitOffset(String value) =>
      value.endsWith('Z') || RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(value);

  static String _string(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! String) {
      throw FormatException('$key must be a string');
    }
    return value;
  }

  static String? _nullableString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) {
      return null;
    }
    if (value is! String) {
      throw FormatException('$key must be a string or null');
    }
    return value;
  }

  static int _integer(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! int) {
      throw FormatException('$key must be an integer');
    }
    return value;
  }

  static int? _nullableInt(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) {
      return null;
    }
    if (value is! int) {
      throw FormatException('$key must be an integer or null');
    }
    return value;
  }

  static TaskCategory _category(String value) {
    for (final category in TaskCategory.values) {
      if (category.name == value) {
        return category;
      }
    }
    throw FormatException('Unknown Task category: $value');
  }

  static String _quadrant(EisenhowerQuadrant value) => switch (value) {
    EisenhowerQuadrant.urgentImportant => 'urgent_important',
    EisenhowerQuadrant.notUrgentImportant => 'not_urgent_important',
    EisenhowerQuadrant.urgentNotImportant => 'urgent_not_important',
    EisenhowerQuadrant.notUrgentNotImportant => 'not_urgent_not_important',
  };

  static EisenhowerQuadrant _parseQuadrant(String value) => switch (value) {
    'urgent_important' => EisenhowerQuadrant.urgentImportant,
    'not_urgent_important' => EisenhowerQuadrant.notUrgentImportant,
    'urgent_not_important' => EisenhowerQuadrant.urgentNotImportant,
    'not_urgent_not_important' => EisenhowerQuadrant.notUrgentNotImportant,
    _ => throw FormatException('Unknown Eisenhower quadrant: $value'),
  };
}
