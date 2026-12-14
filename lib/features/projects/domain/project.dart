import 'package:namma_project/features/projects/domain/project_dates.dart';

/// A large goal: name, optional description, start and deadline (011).
/// Its finished state and progress are never stored (see `ProjectProgress`).
final class Project {
  Project._({
    required this.id,
    required this.accountId,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.startDate,
    this.deadline,
    this.deadlineUtcOffsetMinutes,
    this.linkedMapId,
    this.deletedAt,
  });

  factory Project.create({
    required String id,
    required String accountId,
    required String name,
    required DateTime createdAt,
    String? description,
    DateTime? startDate,
    DateTime? deadline,
    int? deadlineUtcOffsetMinutes,
    String? linkedMapId,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) => Project.restore(
    id: id,
    accountId: accountId,
    name: name,
    createdAt: createdAt,
    description: description,
    startDate: startDate,
    deadline: deadline,
    deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
    linkedMapId: linkedMapId,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
  );

  /// Restores persisted state; throws [ArgumentError] when a rule is broken.
  factory Project.restore({
    required String id,
    required String accountId,
    required String name,
    required DateTime createdAt,
    String? description,
    DateTime? startDate,
    DateTime? deadline,
    int? deadlineUtcOffsetMinutes,
    String? linkedMapId,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) {
    _requireNonBlank(id, 'id');
    _requireNonBlank(accountId, 'accountId');
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be blank');
    }
    if (linkedMapId != null) _requireNonBlank(linkedMapId, 'linkedMapId');
    if (deadline == null && deadlineUtcOffsetMinutes != null) {
      throw ArgumentError.value(
        deadlineUtcOffsetMinutes,
        'deadlineUtcOffsetMinutes',
        'requires deadline',
      );
    }
    if (!ProjectDates.isDeadlineAfterStart(
      startDate: startDate,
      deadline: deadline,
      deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
    )) {
      throw ArgumentError.value(
        deadline,
        'deadline',
        'must not be before the start',
      );
    }
    _requireUtc(createdAt, 'createdAt');
    final normalizedUpdatedAt = updatedAt ?? createdAt;
    _requireUtc(normalizedUpdatedAt, 'updatedAt');
    if (normalizedUpdatedAt.isBefore(createdAt)) {
      throw ArgumentError.value(
        normalizedUpdatedAt,
        'updatedAt',
        'must not precede createdAt',
      );
    }
    if (deletedAt != null) {
      _requireUtc(deletedAt, 'deletedAt');
      if (deletedAt != normalizedUpdatedAt) {
        throw ArgumentError.value(
          deletedAt,
          'deletedAt',
          'must equal updatedAt',
        );
      }
    }
    return Project._(
      id: id,
      accountId: accountId,
      name: normalizedName,
      description: description,
      startDate: startDate == null ? null : ProjectDates.dayOf(startDate),
      deadline: deadline?.toUtc(),
      deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
      linkedMapId: linkedMapId,
      createdAt: createdAt,
      updatedAt: normalizedUpdatedAt,
      deletedAt: deletedAt,
    );
  }

  static const Object _unchanged = Object();

  final String id;
  final String accountId;
  final String name;
  final String? description;

  /// A local calendar day, no time.
  final DateTime? startDate;
  final DateTime? deadline;
  final int? deadlineUtcOffsetMinutes;
  final String? linkedMapId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  Project copyWith({
    String? name,
    Object? description = _unchanged,
    Object? startDate = _unchanged,
    Object? deadline = _unchanged,
    Object? deadlineUtcOffsetMinutes = _unchanged,
    Object? linkedMapId = _unchanged,
    DateTime? updatedAt,
    Object? deletedAt = _unchanged,
  }) => Project.restore(
    id: id,
    accountId: accountId,
    name: name ?? this.name,
    description: identical(description, _unchanged)
        ? this.description
        : description as String?,
    startDate: identical(startDate, _unchanged)
        ? this.startDate
        : startDate as DateTime?,
    deadline: identical(deadline, _unchanged)
        ? this.deadline
        : deadline as DateTime?,
    deadlineUtcOffsetMinutes: identical(deadlineUtcOffsetMinutes, _unchanged)
        ? this.deadlineUtcOffsetMinutes
        : deadlineUtcOffsetMinutes as int?,
    linkedMapId: identical(linkedMapId, _unchanged)
        ? this.linkedMapId
        : linkedMapId as String?,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: identical(deletedAt, _unchanged)
        ? this.deletedAt
        : deletedAt as DateTime?,
  );

  /// Marks the project deleted; `deletedAt` equals the new `updatedAt`.
  Project markDeleted(DateTime instant) {
    _requireUtc(instant, 'instant');
    if (instant.isBefore(updatedAt)) {
      throw ArgumentError.value(
        instant,
        'instant',
        'must not precede the current version',
      );
    }
    return copyWith(updatedAt: instant, deletedAt: instant);
  }

  static void _requireNonBlank(String value, String name) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, name, 'must not be blank');
    }
  }

  static void _requireUtc(DateTime value, String name) {
    if (!value.isUtc) {
      throw ArgumentError.value(value, name, 'must be UTC');
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Project &&
          id == other.id &&
          accountId == other.accountId &&
          name == other.name &&
          description == other.description &&
          startDate == other.startDate &&
          deadline == other.deadline &&
          deadlineUtcOffsetMinutes == other.deadlineUtcOffsetMinutes &&
          linkedMapId == other.linkedMapId &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt &&
          deletedAt == other.deletedAt;

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    name,
    description,
    startDate,
    deadline,
    deadlineUtcOffsetMinutes,
    linkedMapId,
    createdAt,
    updatedAt,
    deletedAt,
  );
}
