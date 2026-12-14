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

  /// An idea already has a note (one note per idea).
  invalidNoteLimit,

  /// On a map a project holds, a task cannot have ideas under it either.
  invalidProject,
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
    if (canHold != null && !canHold(targetId)) {
      return MapDropVerdict.invalidProject;
    }
    if (dragged.kind == MindMapNodeKind.note &&
        rules.hasNoteChild(targetId, exceptNodeId: draggedId)) {
      return MapDropVerdict.invalidNoteLimit;
    }
    if (rules.canParent(draggedId, targetId)) return MapDropVerdict.valid;
    return rules.sideLink(draggedId, targetId) != null
        ? MapDropVerdict.invalidLinked
        : MapDropVerdict.invalidBranch;
  }
}
