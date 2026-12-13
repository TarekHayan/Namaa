import 'checklist_item.dart';

/// The checklist of a Task read as a tree (010, 2026-12-13): top-level items,
/// groups that hold steps, notes and other groups, and notes under their
/// owner. Nothing here is stored; a group's done state is derived from the
/// steps under it, so it can never disagree with them.
final class ChecklistTree {
  factory ChecklistTree(Iterable<ChecklistItem> items) {
    final ordered = [...items]..sort((a, b) => a.order.compareTo(b.order));
    final children = <String?, List<ChecklistItem>>{};
    for (final item in ordered) {
      (children[item.parentId] ??= []).add(item);
    }
    return ChecklistTree._(ordered, children);
  }

  const ChecklistTree._(this.items, this._children);

  /// Every item in sibling order (the order the Task stores them in).
  final List<ChecklistItem> items;
  final Map<String?, List<ChecklistItem>> _children;

  /// The items directly under [parentId] (null: the top level), in order.
  List<ChecklistItem> childrenOf(String? parentId) =>
      _children[parentId] ?? const [];

  /// The notes directly under [ownerId] (null: notes of the Task itself).
  List<ChecklistItem> notesOf(String? ownerId) => [
    for (final item in childrenOf(ownerId))
      if (item.isNote) item,
  ];

  /// The items under [parentId] that show as lines of their own: steps and
  /// groups (notes show as a mark on their owner instead).
  List<ChecklistItem> linesUnder(String? parentId) => [
    for (final item in childrenOf(parentId))
      if (!item.isNote) item,
  ];

  /// Every item below [id], at any depth.
  List<ChecklistItem> descendantsOf(String id) {
    final result = <ChecklistItem>[];
    void walk(String parent) {
      for (final child in childrenOf(parent)) {
        result.add(child);
        walk(child.id);
      }
    }

    walk(id);
    return result;
  }

  /// The steps (the only checkable items) under [id], at any depth.
  List<ChecklistItem> stepsUnder(String id) => [
    for (final item in descendantsOf(id))
      if (item.isStep) item,
  ];

  /// A step is done when ticked; a group when it holds steps and all are
  /// ticked; a note is never done.
  bool isDone(ChecklistItem item) {
    if (item.isStep) return item.completed;
    if (item.isNote) return false;
    final steps = stepsUnder(item.id);
    return steps.isNotEmpty && steps.every((step) => step.completed);
  }

  /// All checkable steps of the Task: what the «2/5» counter counts.
  int get stepCount => items.where((item) => item.isStep).length;
  int get doneStepCount =>
      items.where((item) => item.isStep && item.completed).length;
}
