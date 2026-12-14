import '../domain/map_graph.dart';
import '../domain/map_graph_rules.dart';
import '../domain/mind_map_node.dart';

/// What dropping a dragged idea on another idea would do.
enum MapDropVerdict {
  /// Not over a target (or over its own parent): the idea only moves.
  none,

  /// The dragged idea becomes a child of the target.
  valid,

  /// The target is a descendant of the dragged idea.
  invalidBranch,

  /// The central idea cannot move under another idea.
  invalidCentral,

  /// The two ideas are already joined by a visual link.
  invalidLinked,

  /// A note cannot have ideas under it.
  invalidNote,

  /// The task already has a note (one note per task).
  invalidNoteLimit,

  /// A task takes a note and nothing else.
  invalidTask,

  /// A note goes only under a task.
  invalidNoteHome,
}

abstract final class MapDropRules {
  /// The verdict for dragging [draggedId] over [targetId] (null when the
  /// pointer is over empty canvas). Dropping on the central idea is valid.
  static MapDropVerdict evaluate(
    MapGraph graph, {
    required String draggedId,
    required String? targetId,
    bool Function(String id)? canHold,
  }) {
    if (targetId == null || targetId == draggedId) return MapDropVerdict.none;
    final rules = MapGraphRules(graph);
    final dragged = rules.node(draggedId);
    if (dragged == null || rules.node(targetId) == null) {
      return MapDropVerdict.none;
    }
    if (dragged.kind == MindMapNodeKind.central) {
      return MapDropVerdict.invalidCentral;
    }
    if (rules.parentSlot(draggedId)?.parentNodeId == targetId) {
      return MapDropVerdict.none;
    }
    if (rules.node(targetId)!.kind == MindMapNodeKind.note) {
      return MapDropVerdict.invalidNote;
    }
    if (!rules.canHoldKind(targetId, dragged.kind, exceptNodeId: draggedId)) {
      if (dragged.kind != MindMapNodeKind.note) {
        return MapDropVerdict.invalidTask;
      }
      return rules.node(targetId)!.kind == MindMapNodeKind.task
          ? MapDropVerdict.invalidNoteLimit
          : MapDropVerdict.invalidNoteHome;
    }
    if (dragged.kind != MindMapNodeKind.note &&
        canHold != null &&
        !canHold(targetId)) {
      return MapDropVerdict.invalidTask;
    }
    if (rules.canParent(draggedId, targetId)) return MapDropVerdict.valid;
    return rules.sideLink(draggedId, targetId) != null
        ? MapDropVerdict.invalidLinked
        : MapDropVerdict.invalidBranch;
  }
}
