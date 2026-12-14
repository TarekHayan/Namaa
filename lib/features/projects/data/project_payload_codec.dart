import 'dart:convert';

import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';

/// Outbox entity types of Projects (contracts/projects-sync.md); they live in
/// the dispatch router with the other types.
export 'package:namma_project/core/data/sync/entity_dispatch_router.dart'
    show kProjectEntityType, kProjectItemEntityType;

/// Strict JSON codec for the `project` and `project_item` payloads the server
/// stores (`apply_project_change_v1`). The base version of a write travels as
/// the outbox row's `baseUpdatedAt`, never inside the payload: the server
/// rejects `_syncBaseUpdatedAt`.
final class ProjectPayloadCodec {
  const ProjectPayloadCodec();

  String encodeProject(Project project) => jsonEncode(<String, Object?>{
    'id': project.id,
    'ownerId': project.accountId,
    'name': project.name,
    'description': project.description,
    'startDate': project.startDate == null
        ? null
        : formatDay(project.startDate!),
    'deadline': project.deadline?.toUtc().toIso8601String(),
    'deadlineUtcOffsetMinutes': project.deadlineUtcOffsetMinutes,
    'linkedMapId': project.linkedMapId,
    'createdAt': project.createdAt.toUtc().toIso8601String(),
    'updatedAt': project.updatedAt.toUtc().toIso8601String(),
    'deletedAt': project.deletedAt?.toUtc().toIso8601String(),
  });

  Project decodeProject(String payload) => _guard('Project', () {
    final map = _object(payload);
    return Project.restore(
      id: _string(map, 'id'),
      accountId: _string(map, 'ownerId'),
      name: _string(map, 'name'),
      description: _nullableString(map, 'description'),
      startDate: _nullableDay(map, 'startDate'),
      deadline: _nullableInstant(map, 'deadline'),
      deadlineUtcOffsetMinutes: _nullableInt(map, 'deadlineUtcOffsetMinutes'),
      linkedMapId: _nullableString(map, 'linkedMapId'),
      createdAt: _instant(map, 'createdAt'),
      updatedAt: _instant(map, 'updatedAt'),
      deletedAt: _nullableInstant(map, 'deletedAt'),
    );
  });

  String encodeItem(ProjectItem item) => jsonEncode(<String, Object?>{
    'id': item.id,
    'ownerId': item.accountId,
    'projectId': item.projectId,
    'kind': item.kind.name,
    'parentBranchId': item.parentBranchId,
    'title': item.title,
    'startDate': item.startDate == null ? null : formatDay(item.startDate!),
    'deadline': item.deadline?.toUtc().toIso8601String(),
    'deadlineUtcOffsetMinutes': item.deadlineUtcOffsetMinutes,
    'sortKey': item.sortKey,
    'createdAt': item.createdAt.toUtc().toIso8601String(),
    'updatedAt': item.updatedAt.toUtc().toIso8601String(),
    'deletedAt': item.deletedAt?.toUtc().toIso8601String(),
  });

  ProjectItem decodeItem(String payload) => _guard('Project item', () {
    final map = _object(payload);
    final key = map['sortKey'];
    if (key is! num) throw const FormatException('sortKey must be a number');
    return ProjectItem.restore(
      id: _string(map, 'id'),
      accountId: _string(map, 'ownerId'),
      projectId: _string(map, 'projectId'),
      kind: _kind(_string(map, 'kind')),
      parentBranchId: _nullableString(map, 'parentBranchId'),
      title: _string(map, 'title'),
      startDate: _nullableDay(map, 'startDate'),
      deadline: _nullableInstant(map, 'deadline'),
      deadlineUtcOffsetMinutes: _nullableInt(map, 'deadlineUtcOffsetMinutes'),
      sortKey: key.toDouble(),
      createdAt: _instant(map, 'createdAt'),
      updatedAt: _instant(map, 'updatedAt'),
      deletedAt: _nullableInstant(map, 'deletedAt'),
    );
  });

  /// A local calendar day as `YYYY-MM-DD` (the way the task codec writes it).
  static String formatDay(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  /// Parses `YYYY-MM-DD` to a local midnight; throws [FormatException].
  static DateTime parseDay(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) {
      throw const FormatException('A day must use YYYY-MM-DD');
    }
    final result = DateTime(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
    if (formatDay(result) != value) {
      throw const FormatException('A day is not a valid date');
    }
    return result;
  }

  static T _guard<T>(String what, T Function() read) {
    try {
      return read();
    } on FormatException {
      rethrow;
    } on Object catch (error) {
      throw FormatException('Invalid $what payload', error);
    }
  }

  static Map<String, dynamic> _object(String payload) {
    final decoded = jsonDecode(payload);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Payload must be a JSON object');
    }
    if (decoded.containsKey('_syncBaseUpdatedAt')) {
      throw const FormatException('_syncBaseUpdatedAt is not a payload field');
    }
    return decoded;
  }

  static ProjectItemKind _kind(String value) {
    for (final kind in ProjectItemKind.values) {
      if (kind.name == value) return kind;
    }
    throw FormatException('Unknown item kind: $value');
  }

  static String _string(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! String) throw FormatException('$key must be a string');
    return value;
  }

  static String? _nullableString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is! String) {
      throw FormatException('$key must be a string or null');
    }
    return value;
  }

  static int? _nullableInt(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is! int) throw FormatException('$key must be an integer or null');
    return value;
  }

  static DateTime? _nullableDay(Map<String, dynamic> map, String key) {
    final value = _nullableString(map, key);
    return value == null ? null : parseDay(value);
  }

  static DateTime _instant(Map<String, dynamic> map, String key) {
    final text = _string(map, key);
    final parsed = DateTime.tryParse(text);
    final hasZone =
        text.endsWith('Z') || RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(text);
    if (parsed == null || !hasZone) {
      throw FormatException('$key must be an ISO-8601 instant with a zone');
    }
    return parsed.toUtc();
  }

  static DateTime? _nullableInstant(Map<String, dynamic> map, String key) =>
      map[key] == null ? null : _instant(map, key);
}
