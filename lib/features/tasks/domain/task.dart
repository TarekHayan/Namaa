import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/checklist_tree.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';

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
    required this.checklistItems,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.scheduledTime,
    this.targetDeadline,
    this.targetDeadlineUtcOffsetMinutes,
    this.estimatedDurationMinutes,
    this.focusPlan,
    this.completedAt,
    required this.completionChangedAt,
    this.deletedAt,
  });

  factory Task.create({
    required String id,
    required String accountId,
    required String title,
    required DateTime scheduledDate,
    required DateTime createdAt,
    String? description,
    DateTime? scheduledTime,
    DateTime? targetDeadline,
    int? targetDeadlineUtcOffsetMinutes,
    TaskCategory category = TaskCategory.work,
    EisenhowerQuadrant quadrant = EisenhowerQuadrant.urgentImportant,
    int? estimatedDurationMinutes,
    TaskFocusPlan? focusPlan,
    List<ChecklistItem> checklistItems = const <ChecklistItem>[],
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
    checklistItems: checklistItems,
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
    required DateTime scheduledDate,
    required DateTime createdAt,
    String? description,
    DateTime? scheduledTime,
    DateTime? targetDeadline,
    int? targetDeadlineUtcOffsetMinutes,
    TaskCategory category = TaskCategory.work,
    EisenhowerQuadrant quadrant = EisenhowerQuadrant.urgentImportant,
    int? estimatedDurationMinutes,
    TaskFocusPlan? focusPlan,
    List<ChecklistItem> checklistItems = const <ChecklistItem>[],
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
    _validateChecklist(checklistItems);

    return Task._(
      id: id,
      accountId: accountId,
      title: normalizedTitle,
      description: description,
      scheduledDate: DateTime(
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
      checklistItems: List<ChecklistItem>.unmodifiable(checklistItems),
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
  final DateTime scheduledDate;
  final DateTime? scheduledTime;
  final DateTime? targetDeadline;
  final int? targetDeadlineUtcOffsetMinutes;
  final TaskCategory category;
  final EisenhowerQuadrant quadrant;
  final int? estimatedDurationMinutes;

  /// The task's own focus settings (010, 2026-12-13); null when it has none.
  /// A plan needs an estimated duration; commands enforce that on new writes.
  final TaskFocusPlan? focusPlan;
  final List<ChecklistItem> checklistItems;
  final DateTime? completedAt;
  final DateTime completionChangedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isCompleted => completedAt != null;
  bool get isDeleted => deletedAt != null;

  Task copyWith({
    String? title,
    Object? description = _unchanged,
    DateTime? scheduledDate,
    Object? scheduledTime = _unchanged,
    Object? targetDeadline = _unchanged,
    Object? targetDeadlineUtcOffsetMinutes = _unchanged,
    TaskCategory? category,
    EisenhowerQuadrant? quadrant,
    Object? estimatedDurationMinutes = _unchanged,
    Object? focusPlan = _unchanged,
    List<ChecklistItem>? checklistItems,
    Object? completedAt = _unchanged,
    DateTime? completionChangedAt,
    DateTime? updatedAt,
    Object? deletedAt = _unchanged,
  }) => Task.restore(
    id: id,
    accountId: accountId,
    title: title ?? this.title,
    description: identical(description, _unchanged)
        ? this.description
        : description as String?,
    scheduledDate: scheduledDate ?? this.scheduledDate,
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
    checklistItems: checklistItems ?? this.checklistItems,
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

  /// Clears the current completion state without touching checklist progress.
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

  /// Adds one simple step to this aggregate without changing completion or XP.
  Task addChecklistItem({
    required String id,
    required String text,
    required DateTime updatedAt,
    ChecklistItemKind kind = ChecklistItemKind.step,
    String? parentId,
  }) {
    _requireUtc(updatedAt, 'updatedAt');
    _requireNewerVersion(updatedAt);
    if (checklistItems.any((item) => item.id == id.trim())) {
      throw ArgumentError.value(id, 'id', 'duplicate');
    }
    final nextOrder = checklistItems.isEmpty
        ? 0
        : checklistItems
                  .map((item) => item.order)
                  .reduce((left, right) => left > right ? left : right) +
              1;
    return copyWith(
      checklistItems: <ChecklistItem>[
        ...checklistItems,
        ChecklistItem.create(
          id: id,
          text: text,
          order: nextOrder,
          kind: kind,
          parentId: parentId,
        ),
      ],
      updatedAt: updatedAt,
    );
  }

  /// Edits one owned step while retaining its identity and stable order.
  Task editChecklistItem({
    required String itemId,
    required String text,
    required DateTime updatedAt,
  }) {
    _requireUtc(updatedAt, 'updatedAt');
    _requireNewerVersion(updatedAt);
    final index = _checklistIndex(itemId);
    final changed = List<ChecklistItem>.of(checklistItems);
    changed[index] = changed[index].editText(text);
    return copyWith(checklistItems: changed, updatedAt: updatedAt);
  }

  /// Changes only a step's checked state; parent completion remains explicit.
  /// A group or a note is not checkable: a group is done when its steps are.
  Task setChecklistItemCompleted({
    required String itemId,
    required bool completed,
    required DateTime updatedAt,
  }) {
    _requireUtc(updatedAt, 'updatedAt');
    _requireNewerVersion(updatedAt);
    final index = _checklistIndex(itemId);
    if (!checklistItems[index].isStep) {
      throw ArgumentError.value(itemId, 'itemId', 'is not a checkable step');
    }
    final changed = List<ChecklistItem>.of(checklistItems);
    changed[index] = changed[index].setCompleted(completed);
    return copyWith(checklistItems: changed, updatedAt: updatedAt);
  }

  /// Removes one owned step (and everything under it, for a group) without
  /// renumbering the remaining stable order.
  Task removeChecklistItem({
    required String itemId,
    required DateTime updatedAt,
  }) {
    _requireUtc(updatedAt, 'updatedAt');
    _requireNewerVersion(updatedAt);
    final index = _checklistIndex(itemId);
    final gone = <String>{
      checklistItems[index].id,
      for (final item in ChecklistTree(
        checklistItems,
      ).descendantsOf(checklistItems[index].id))
        item.id,
    };
    final changed = [
      for (final item in checklistItems)
        if (!gone.contains(item.id)) item,
    ];
    return copyWith(checklistItems: changed, updatedAt: updatedAt);
  }

  /// Moves one owned item under another group (null: the top level of the
  /// Task), last among its new siblings. The parent rules are checked when the
  /// Task is rebuilt, so a move that breaks them throws.
  Task moveChecklistItem({
    required String itemId,
    required String? parentId,
    required DateTime updatedAt,
  }) {
    _requireUtc(updatedAt, 'updatedAt');
    _requireNewerVersion(updatedAt);
    final index = _checklistIndex(itemId);
    final item = checklistItems[index];
    if (item.parentId == parentId) {
      throw ArgumentError.value(parentId, 'parentId', 'is already the parent');
    }
    final nextOrder =
        checklistItems
            .map((entry) => entry.order)
            .reduce((left, right) => left > right ? left : right) +
        1;
    final changed = List<ChecklistItem>.of(checklistItems);
    changed[index] = item.movedTo(parentId, nextOrder);
    return copyWith(checklistItems: changed, updatedAt: updatedAt);
  }

  int _checklistIndex(String itemId) {
    final normalizedId = itemId.trim();
    if (normalizedId.isEmpty) {
      throw ArgumentError.value(itemId, 'itemId', 'must not be blank');
    }
    final index = checklistItems.indexWhere((item) => item.id == normalizedId);
    if (index == -1) {
      throw ArgumentError.value(itemId, 'itemId', 'not found');
    }
    return index;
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

  static void _validateChecklist(List<ChecklistItem> items) {
    final ids = <String>{};
    final orders = <int>{};
    final byId = {for (final item in items) item.id: item};
    for (final item in items) {
      _requireNonBlank(item.id, 'checklistItem.id');
      if (item.text.trim().isEmpty) {
        throw ArgumentError.value(
          item.text,
          'checklistItem.text',
          'must not be blank',
        );
      }
      if (item.order < 0) {
        throw ArgumentError.value(
          item.order,
          'checklistItem.order',
          'must not be negative',
        );
      }
      if (!ids.add(item.id)) {
        throw ArgumentError.value(item.id, 'checklistItem.id', 'duplicate');
      }
      if (!orders.add(item.order)) {
        throw ArgumentError.value(
          item.order,
          'checklistItem.order',
          'duplicate',
        );
      }
      final parentId = item.parentId;
      if (parentId != null) {
        final parent = byId[parentId];
        // A group holds anything, a step holds only notes, a note holds
        // nothing; and the chain up from an item must end at the top level.
        final fits =
            parent != null &&
            parent.id != item.id &&
            !parent.isNote &&
            (parent.isGroup || item.isNote);
        if (!fits) {
          throw ArgumentError.value(
            parentId,
            'checklistItem.parentId',
            'must be a group (or a step, for a note)',
          );
        }
        var hops = 0;
        for (
          ChecklistItem? up = parent;
          up != null;
          up = up.parentId == null ? null : byId[up.parentId!]
        ) {
          if (++hops > items.length) {
            throw ArgumentError.value(
              parentId,
              'checklistItem.parentId',
              'cycle',
            );
          }
        }
      }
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
          _listEquals(checklistItems, other.checklistItems) &&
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
    ...checklistItems,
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
