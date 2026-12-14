import 'package:namma_project/features/projects/domain/project_dates.dart';

enum ProjectItemKind { branch, note }

/// A branch or a note inside a project (011). `kind` and `projectId` never
/// change. A note holds text only (its `title`): no dates, no finished state.
final class ProjectItem {
  ProjectItem._({
    required this.id,
    required this.accountId,
    required this.projectId,
    required this.kind,
    required this.title,
    required this.sortKey,
    required this.createdAt,
    required this.updatedAt,
    this.parentBranchId,
    this.startDate,
    this.deadline,
    this.deadlineUtcOffsetMinutes,
    this.deletedAt,
  });

  factory ProjectItem.create({
    required String id,
    required String accountId,
    required String projectId,
    required ProjectItemKind kind,
    required String title,
    required double sortKey,
    required DateTime createdAt,
    String? parentBranchId,
    DateTime? startDate,
    DateTime? deadline,
    int? deadlineUtcOffsetMinutes,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) => ProjectItem.restore(
    id: id,
    accountId: accountId,
    projectId: projectId,
    kind: kind,
    title: title,
    sortKey: sortKey,
    createdAt: createdAt,
    parentBranchId: parentBranchId,
    startDate: startDate,
    deadline: deadline,
    deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
  );

  /// Restores persisted state; throws [ArgumentError] when a rule is broken.
  factory ProjectItem.restore({
    required String id,
    required String accountId,
    required String projectId,
    required ProjectItemKind kind,
    required String title,
    required double sortKey,
    required DateTime createdAt,
    String? parentBranchId,
    DateTime? startDate,
    DateTime? deadline,
    int? deadlineUtcOffsetMinutes,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) {
    _requireNonBlank(id, 'id');
    _requireNonBlank(accountId, 'accountId');
    _requireNonBlank(projectId, 'projectId');
    final normalizedTitle = title.trim();
    if (normalizedTitle.isEmpty) {
      throw ArgumentError.value(title, 'title', 'must not be blank');
    }
    if (parentBranchId != null) {
      _requireNonBlank(parentBranchId, 'parentBranchId');
      if (parentBranchId == id) {
        throw ArgumentError.value(
          parentBranchId,
          'parentBranchId',
          'must not be the item itself',
        );
      }
    }
    if (!sortKey.isFinite) {
      throw ArgumentError.value(sortKey, 'sortKey', 'must be finite');
    }
    if (kind == ProjectItemKind.note &&
        (startDate != null ||
            deadline != null ||
            deadlineUtcOffsetMinutes != null)) {
      throw ArgumentError.value(kind, 'kind', 'a note has no dates');
    }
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
    return ProjectItem._(
      id: id,
      accountId: accountId,
      projectId: projectId,
      kind: kind,
      title: normalizedTitle,
      parentBranchId: parentBranchId,
      startDate: startDate == null ? null : ProjectDates.dayOf(startDate),
      deadline: deadline?.toUtc(),
      deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
      sortKey: sortKey,
      createdAt: createdAt,
      updatedAt: normalizedUpdatedAt,
      deletedAt: deletedAt,
    );
  }

  static const Object _unchanged = Object();

  final String id;
  final String accountId;
  final String projectId;
  final ProjectItemKind kind;
  final String? parentBranchId;

  /// The branch name, or the text of a note.
  final String title;

  /// Branch only: a local calendar day, no time.
  final DateTime? startDate;
  final DateTime? deadline;
  final int? deadlineUtcOffsetMinutes;
  final double sortKey;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isBranch => kind == ProjectItemKind.branch;
  bool get isNote => kind == ProjectItemKind.note;
  bool get isDeleted => deletedAt != null;

  ProjectItem copyWith({
    String? title,
    Object? parentBranchId = _unchanged,
    Object? startDate = _unchanged,
    Object? deadline = _unchanged,
    Object? deadlineUtcOffsetMinutes = _unchanged,
    double? sortKey,
    DateTime? updatedAt,
    Object? deletedAt = _unchanged,
  }) => ProjectItem.restore(
    id: id,
    accountId: accountId,
    projectId: projectId,
    kind: kind,
    title: title ?? this.title,
    parentBranchId: identical(parentBranchId, _unchanged)
        ? this.parentBranchId
        : parentBranchId as String?,
    startDate: identical(startDate, _unchanged)
        ? this.startDate
        : startDate as DateTime?,
    deadline: identical(deadline, _unchanged)
        ? this.deadline
        : deadline as DateTime?,
    deadlineUtcOffsetMinutes: identical(deadlineUtcOffsetMinutes, _unchanged)
        ? this.deadlineUtcOffsetMinutes
        : deadlineUtcOffsetMinutes as int?,
    sortKey: sortKey ?? this.sortKey,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: identical(deletedAt, _unchanged)
        ? this.deletedAt
        : deletedAt as DateTime?,
  );

  /// Marks the item deleted; `deletedAt` equals the new `updatedAt`.
  ProjectItem markDeleted(DateTime instant) {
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
      other is ProjectItem &&
          id == other.id &&
          accountId == other.accountId &&
          projectId == other.projectId &&
          kind == other.kind &&
          parentBranchId == other.parentBranchId &&
          title == other.title &&
          startDate == other.startDate &&
          deadline == other.deadline &&
          deadlineUtcOffsetMinutes == other.deadlineUtcOffsetMinutes &&
          sortKey == other.sortKey &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt &&
          deletedAt == other.deletedAt;

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    projectId,
    kind,
    parentBranchId,
    title,
    startDate,
    deadline,
    deadlineUtcOffsetMinutes,
    sortKey,
    createdAt,
    updatedAt,
    deletedAt,
  );
}
