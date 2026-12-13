/// What a checklist item is (010, 2026-12-13): a checkable [step], a [group]
/// (a sub-task that holds steps, notes and other groups and is done when all
/// its steps are) or a [note] (text attached to its owner, never checked).
/// Groups and notes come only from a Mind Map turned into a task.
enum ChecklistItemKind { step, group, note }

/// One lightweight step inside a Task aggregate.
///
/// Checklist items are value data owned by their parent Task. They do not
/// carry independent scheduling, category, reward, or synchronization state.
/// [parentId] is the group (or step, for a note) the item sits under; null is
/// the top level of the Task. An older flat step is a [ChecklistItemKind.step]
/// with no parent.
final class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.text,
    required this.completed,
    required this.order,
    this.kind = ChecklistItemKind.step,
    this.parentId,
  });

  final String id;
  final String text;
  final bool completed;
  final int order;
  final ChecklistItemKind kind;
  final String? parentId;

  bool get isStep => kind == ChecklistItemKind.step;
  bool get isGroup => kind == ChecklistItemKind.group;
  bool get isNote => kind == ChecklistItemKind.note;

  /// Creates a new Task-owned step with normalized user text.
  factory ChecklistItem.create({
    required String id,
    required String text,
    required int order,
    ChecklistItemKind kind = ChecklistItemKind.step,
    String? parentId,
  }) {
    final normalizedId = id.trim();
    final normalizedText = text.trim();
    if (normalizedId.isEmpty) {
      throw ArgumentError.value(id, 'id', 'must not be blank');
    }
    if (normalizedText.isEmpty) {
      throw ArgumentError.value(text, 'text', 'must not be blank');
    }
    if (order < 0) {
      throw ArgumentError.value(order, 'order', 'must not be negative');
    }
    return ChecklistItem(
      id: normalizedId,
      text: normalizedText,
      completed: false,
      order: order,
      kind: kind,
      parentId: parentId?.trim(),
    );
  }

  ChecklistItem editText(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'text', 'must not be blank');
    }
    return copyWith(text: normalized);
  }

  ChecklistItem setCompleted(bool value) => copyWith(completed: value);

  /// The same item under another group (null: the top level), last in order.
  ChecklistItem movedTo(String? newParentId, int newOrder) => ChecklistItem(
    id: id,
    text: text,
    completed: completed,
    order: newOrder,
    kind: kind,
    parentId: newParentId,
  );

  ChecklistItem copyWith({
    String? id,
    String? text,
    bool? completed,
    int? order,
  }) => ChecklistItem(
    id: id ?? this.id,
    text: text ?? this.text,
    completed: completed ?? this.completed,
    order: order ?? this.order,
    kind: kind,
    parentId: parentId,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChecklistItem &&
          id == other.id &&
          text == other.text &&
          completed == other.completed &&
          order == other.order &&
          kind == other.kind &&
          parentId == other.parentId;

  @override
  int get hashCode => Object.hash(id, text, completed, order, kind, parentId);
}
