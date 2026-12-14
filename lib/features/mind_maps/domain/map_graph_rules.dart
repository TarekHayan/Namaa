import 'map_connection.dart';
import 'map_graph.dart';
import 'mind_map_node.dart';

/// Checks the visible graph. Side links never participate in ancestry.
final class MapGraphRules {
  MapGraphRules(this.graph);

  final MapGraph graph;

  MindMapNode? node(String id) {
    for (final candidate in graph.nodes) {
      if (candidate.id == id &&
          !candidate.isDeleted &&
          candidate.ownerId == graph.map.ownerId &&
          candidate.mapId == graph.map.id) {
        return candidate;
      }
    }
    return null;
  }

  ParentSlot? parentSlot(String childId) {
    for (final slot in graph.parentSlots) {
      if (slot.childNodeId == childId && !slot.isDeleted) {
        return slot;
      }
    }
    return null;
  }

  SideLink? sideLink(String a, String b) {
    for (final link in graph.sideLinks) {
      if (!link.isDeleted &&
          _pair(link.firstNodeId, link.secondNodeId) == _pair(a, b)) {
        return link;
      }
    }
    return null;
  }

  /// Whether [parentId] already has a live note child (ignoring [exceptNodeId]).
  bool hasNoteChild(String parentId, {String? exceptNodeId}) {
    for (final slot in graph.parentSlots) {
      if (slot.isDeleted || slot.parentNodeId != parentId) continue;
      if (slot.childNodeId == exceptNodeId) continue;
      final child = node(slot.childNodeId);
      if (child != null && child.kind == MindMapNodeKind.note) {
        return true;
      }
    }
    return false;
  }

  Iterable<MindMapNode> _childrenOf(String parentId) => graph.parentSlots
      .where((slot) => !slot.isDeleted && slot.parentNodeId == parentId)
      .map((slot) => node(slot.childNodeId))
      .nonNulls;

  /// The notes stuck to [parentId]: they belong to it and go with it.
  List<String> stuckNotesOf(String parentId) => [
    for (final child in _childrenOf(parentId))
      if (child.kind == MindMapNodeKind.note && _childrenOf(child.id).isEmpty)
        child.id,
  ];

  /// Whether [parentId] holds ideas other than the notes stuck to it.
  bool hasIdeasBelow(String parentId) =>
      _childrenOf(parentId).length > stuckNotesOf(parentId).length;

  /// Whether the user may put an idea of [kind] under [parentId] now: a task
  /// takes one note and nothing else, and a note goes only under a task. A note
  /// takes nothing. [exceptNodeId] is the idea being moved.
  bool canHoldKind(
    String parentId,
    MindMapNodeKind kind, {
    String? exceptNodeId,
  }) {
    final isNote = kind == MindMapNodeKind.note;
    return switch (node(parentId)?.kind) {
      null || MindMapNodeKind.note => false,
      MindMapNodeKind.task =>
        isNote && !hasNoteChild(parentId, exceptNodeId: exceptNodeId),
      _ => !isNote,
    };
  }

  /// Whether the user may put [childId] under [parentId] now. Stored and synced
  /// links are checked with [canParent] only, so older maps that break
  /// [canHoldKind] stay valid.
  bool canMoveUnder(String childId, String parentId) =>
      canParent(childId, parentId) &&
      canHoldKind(parentId, node(childId)!.kind, exceptNodeId: childId);

  bool canParent(String childId, String parentId) {
    final child = node(childId);
    if (child == null ||
        child.kind == MindMapNodeKind.central ||
        node(parentId) == null ||
        node(parentId)!.kind == MindMapNodeKind.note ||
        childId == parentId) {
      return false;
    }
    if (sideLink(childId, parentId) != null) {
      return false;
    }
    final visited = <String>{};
    var current = parentId;
    while (visited.add(current)) {
      if (current == childId) {
        return false;
      }
      final parent = parentSlot(current);
      if (parent == null) {
        return true;
      }
      current = parent.parentNodeId;
    }
    return false;
  }

  bool canSideLink(String a, String b) {
    if (a == b ||
        node(a) == null ||
        node(b) == null ||
        sideLink(a, b) != null) {
      return false;
    }
    return !graph.parentSlots.any(
      (slot) =>
          !slot.isDeleted &&
          _pair(slot.childNodeId, slot.parentNodeId) == _pair(a, b),
    );
  }

  List<ParentSlot> incidentParentSlots(String id) => [
    for (final slot in graph.parentSlots)
      if (!slot.isDeleted &&
          (slot.childNodeId == id || slot.parentNodeId == id))
        slot,
  ];

  List<SideLink> incidentSideLinks(String id) => [
    for (final link in graph.sideLinks)
      if (!link.isDeleted &&
          (link.firstNodeId == id || link.secondNodeId == id))
        link,
  ];

  String _pair(String a, String b) =>
      a.compareTo(b) < 0 ? '$a\u0000$b' : '$b\u0000$a';
}
