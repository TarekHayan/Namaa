import 'package:namma_project/features/tasks/domain/legacy_task_step.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
import 'package:namma_project/features/tasks/domain/task_placement.dart';

export 'package:namma_project/features/tasks/domain/task_placement.dart';

enum TaskCategory { work, study, personal, health, spiritual, finance, other }

enum EisenhowerQuadrant {
  urgentImportant,
  notUrgentImportant,
  urgentNotImportant,
  notUrgentNotImportant,
}

/// The account-owned Task aggregate and its durable synchronization version.
final class Task {
  Task._({
    required this.id,
    required this.accountId,
    required this.title,
    required this.scheduledDate,
    required this.category,
    required this.quadrant,
    required this.legacySteps,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.scheduledTime,
    this.targetDeadline,
    this.targetDeadlineUtcOffsetMinutes,
    this.estimatedDurationMinutes,
    this.focusPlan,
    required this.placement,
    this.completedAt,
    required this.completionChangedAt,
    this.deletedAt,
  });

  factory Task.create({
    required String id,
    required String accountId,
    required String title,
    required DateTime? scheduledDate,
    required DateTime createdAt,
    String? description,
    DateTime? scheduledTime,
    DateTime? targetDeadline,
    int? targetDeadlineUtcOffsetMinutes,
    TaskCategory category = TaskCategory.work,
    EisenhowerQuadrant quadrant = EisenhowerQuadrant.urgentImportant,
    int? estimatedDurationMinutes,
    TaskFocusPlan? focusPlan,
    TaskPlacement? placement,
    List<LegacyTaskStep> legacySteps = const <LegacyTaskStep>[],
    DateTime? completedAt,
    DateTime? completionChangedAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) => Task.restore(
    id: id,
    accountId: accountId,
    title: title,
    description: description,
    scheduledDate: scheduledDate,
    scheduledTime: scheduledTime,
    targetDeadline: targetDeadline,
    targetDeadlineUtcOffsetMinutes: targetDeadlineUtcOffsetMinutes,
    category: category,
    quadrant: quadrant,
    estimatedDurationMinutes: estimatedDurationMinutes,
    focusPlan: focusPlan,
    placement: placement,
    legacySteps: legacySteps,
    completedAt: completedAt,
    completionChangedAt: completionChangedAt,
    createdAt: createdAt,
    updatedAt: updatedAt,
    deletedAt: deletedAt,
  );

  /// Restores persisted state without applying creation-only defaults.
  factory Task.restore({
    required String id,
    required String accountId,
    required String title,
    required DateTime? scheduledDate,
    required DateTime createdAt,
    String? description,
    DateTime? scheduledTime,
    DateTime? targetDeadline,
    int? targetDeadlineUtcOffsetMinutes,
    TaskCategory category = TaskCategory.work,
    EisenhowerQuadrant quadrant = EisenhowerQuadrant.urgentImportant,
    int? estimatedDurationMinutes,
    TaskFocusPlan? focusPlan,
    TaskPlacement? placement,
    List<LegacyTaskStep> legacySteps = const <LegacyTaskStep>[],
    DateTime? completedAt,
    DateTime? completionChangedAt,
    DateTime? updatedAt,
    DateTime? deletedAt,
  }) {
    final normalizedTitle = title.trim();
    _requireNonBlank(id, 'id');
    _requireNonBlank(accountId, 'accountId');
    if (normalizedTitle.isEmpty) {
      throw ArgumentError.value(title, 'title', 'must not be blank');
    }
    if (estimatedDurationMinutes != null && estimatedDurationMinutes <= 0) {
      throw ArgumentError.value(
        estimatedDurationMinutes,
        'estimatedDurationMinutes',
        'must be positive when present',
      );
    }
    if (targetDeadline == null && targetDeadlineUtcOffsetMinutes != null) {
      throw ArgumentError.value(
        targetDeadlineUtcOffsetMinutes,
        'targetDeadlineUtcOffsetMinutes',
        'requires targetDeadline',
      );
    }
    if (scheduledDate == null && placement == null) {
      throw ArgumentError.value(
        scheduledDate,
        'scheduledDate',
        'is required unless the task belongs to a project',
      );
    }
    placement?.validate();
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
    final normalizedDeadline = targetDeadline?.toUtc();
    final normalizedCompletedAt = completedAt?.toUtc();
    final normalizedCompletionChangedAt =
        completionChangedAt?.toUtc() ?? normalizedCompletedAt ?? createdAt;
    if (normalizedCompletionChangedAt.isBefore(createdAt) ||
        normalizedCompletionChangedAt.isAfter(normalizedUpdatedAt)) {
      throw ArgumentError.value(completionChangedAt, 'completionChangedAt');
    }
    final normalizedDeletedAt = deletedAt?.toUtc();
    if (normalizedCompletedAt != null &&
        normalizedCompletedAt.isBefore(createdAt)) {
      throw ArgumentError.value(
        completedAt,
        'completedAt',
        'must not precede createdAt',
      );
    }
    if (normalizedDeletedAt != null &&
        normalizedDeletedAt.isBefore(normalizedUpdatedAt)) {
      throw ArgumentError.value(
        deletedAt,
        'deletedAt',
        'must not precede updatedAt',
      );
    }
    return Task._(
      id: id,
      accountId: accountId,
      title: normalizedTitle,
      description: description,
      scheduledDate: scheduledDate == null
          ? null
          : DateTime(
              scheduledDate.year,
              scheduledDate.month,
              scheduledDate.day,
            ),
      scheduledTime: scheduledTime,
      targetDeadline: normalizedDeadline,
      targetDeadlineUtcOffsetMinutes: targetDeadlineUtcOffsetMinutes,
      category: category,
      quadrant: quadrant,
      estimatedDurationMinutes: estimatedDurationMinutes,
      focusPlan: focusPlan,
      placement: placement,
      legacySteps: List<LegacyTaskStep>.unmodifiable(legacySteps),
      completedAt: normalizedCompletedAt,
      completionChangedAt: normalizedCompletionChangedAt,
      createdAt: createdAt,
      updatedAt: normalizedUpdatedAt,
      deletedAt: normalizedDeletedAt,
    );
  }

  static const Object _unchanged = Object();

  final String id;
  final String accountId;
  final String title;
  final String? description;

  /// Null only for a project task that has no day (011).
  final DateTime? scheduledDate;
  final DateTime? scheduledTime;
  final DateTime? targetDeadline;
  final int? targetDeadlineUtcOffsetMinutes;
  final TaskCategory category;
  final EisenhowerQuadrant quadrant;
  final int? estimatedDurationMinutes;

  /// The task's own focus settings (010, 2026-12-13); null when it has none.
  /// A plan needs an estimated duration; commands enforce that on new writes.
  final TaskFocusPlan? focusPlan;

  /// Where the task sits in a project; null for a standalone task (011).
  final TaskPlacement? placement;

  /// Steps an older build stored in this task. A task has no steps any more
  /// (011 FR-029a): they are only read so `DetachTaskLinks` can hand their
  /// state to the ideas that stood for them, then written away. Nothing
  /// creates one.
  final List<LegacyTaskStep> legacySteps;
  final DateTime? completedAt;
  final DateTime completionChangedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isCompleted => completedAt != null;
  bool get isDeleted => deletedAt != null;
  bool get isProjectTask => placement != null;

  Task copyWith({
    String? title,
    Object? description = _unchanged,
    Object? scheduledDate = _unchanged,
    Object? scheduledTime = _unchanged,
    Object? targetDeadline = _unchanged,
    Object? targetDeadlineUtcOffsetMinutes = _unchanged,
    TaskCategory? category,
    EisenhowerQuadrant? quadrant,
    Object? estimatedDurationMinutes = _unchanged,
    Object? focusPlan = _unchanged,
    Object? placement = _unchanged,
    List<LegacyTaskStep>? legacySteps,
    Object? completedAt = _unchanged,
    DateTime? completionChangedAt,
    DateTime? updatedAt,
    Object? deletedAt = _unchanged,
  }) {
    final nextPlacement = identical(placement, _unchanged)
        ? this.placement
        : placement as TaskPlacement?;
    _requireSamePlacementOwner(this.placement, nextPlacement);
    return Task.restore(
      id: id,
      accountId: accountId,
      title: title ?? this.title,
      description: identical(description, _unchanged)
          ? this.description
          : description as String?,
      scheduledDate: identical(scheduledDate, _unchanged)
          ? this.scheduledDate
          : scheduledDate as DateTime?,
      scheduledTime: identical(scheduledTime, _unchanged)
          ? this.scheduledTime
          : scheduledTime as DateTime?,
      targetDeadline: identical(targetDeadline, _unchanged)
          ? this.targetDeadline
          : targetDeadline as DateTime?,
      targetDeadlineUtcOffsetMinutes:
          identical(targetDeadlineUtcOffsetMinutes, _unchanged)
          ? this.targetDeadlineUtcOffsetMinutes
          : targetDeadlineUtcOffsetMinutes as int?,
      category: category ?? this.category,
      quadrant: quadrant ?? this.quadrant,
      estimatedDurationMinutes: identical(estimatedDurationMinutes, _unchanged)
          ? this.estimatedDurationMinutes
          : estimatedDurationMinutes as int?,
      focusPlan: identical(focusPlan, _unchanged)
          ? this.focusPlan
          : focusPlan as TaskFocusPlan?,
      placement: nextPlacement,
      legacySteps: legacySteps ?? this.legacySteps,
      completedAt: identical(completedAt, _unchanged)
          ? this.completedAt
          : completedAt as DateTime?,
      completionChangedAt: completionChangedAt ?? this.completionChangedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: identical(deletedAt, _unchanged)
          ? this.deletedAt
          : deletedAt as DateTime?,
    );
  }

  Task markDeleted(DateTime instant) {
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

  /// Records an explicit completion. Repeating completion is not a new event.
  Task complete(DateTime instant) {
    _requireUtc(instant, 'instant');
    if (isCompleted) {
      return this;
    }
    _requireNewerVersion(instant);
    return copyWith(
      completedAt: instant,
      completionChangedAt: instant,
      updatedAt: instant,
    );
  }

  /// Clears the current completion state.
  Task reopen(DateTime instant) {
    _requireUtc(instant, 'instant');
    if (!isCompleted) {
      return this;
    }
    _requireNewerVersion(instant);
    return copyWith(
      completedAt: null,
      completionChangedAt: instant,
      updatedAt: instant,
    );
  }

  void _requireNewerVersion(DateTime instant) {
    if (!instant.isAfter(updatedAt)) {
      throw ArgumentError.value(
        instant,
        'instant',
        'must advance the current version',
      );
    }
  }

  /// An edit may move a task inside its project, but never adds or removes
  /// a placement or changes its project.
  static void _requireSamePlacementOwner(
    TaskPlacement? current,
    TaskPlacement? next,
  ) {
    if (current?.projectId != next?.projectId) {
      throw ArgumentError.value(
        next,
        'placement',
        'must keep the same project (or none)',
      );
    }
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
      other is Task &&
          id == other.id &&
          accountId == other.accountId &&
          title == other.title &&
          description == other.description &&
          scheduledDate == other.scheduledDate &&
          scheduledTime == other.scheduledTime &&
          targetDeadline == other.targetDeadline &&
          targetDeadlineUtcOffsetMinutes ==
              other.targetDeadlineUtcOffsetMinutes &&
          category == other.category &&
          quadrant == other.quadrant &&
          estimatedDurationMinutes == other.estimatedDurationMinutes &&
          focusPlan == other.focusPlan &&
          placement == other.placement &&
          _listEquals(legacySteps, other.legacySteps) &&
          completedAt == other.completedAt &&
          completionChangedAt == other.completionChangedAt &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt &&
          deletedAt == other.deletedAt;

  @override
  int get hashCode => Object.hashAll(<Object?>[
    id,
    accountId,
    title,
    description,
    scheduledDate,
    scheduledTime,
    targetDeadline,
    targetDeadlineUtcOffsetMinutes,
    category,
    quadrant,
    estimatedDurationMinutes,
    focusPlan,
    placement,
    ...legacySteps,
    completedAt,
    completionChangedAt,
    createdAt,
    updatedAt,
    deletedAt,
  ]);

  static bool _listEquals(List<Object?> left, List<Object?> right) {
    if (left.length != right.length) {
      return false;
    }
    for (var index = 0; index < left.length; index += 1) {
      if (left[index] != right[index]) {
        return false;
      }
    }
    return true;
  }
}
