import 'layout/map_layout_core.dart';
import 'map_graph.dart';
import 'map_node_sizing.dart';
import 'mind_map_node.dart';

/// Which notes are stuck beside their parent idea (owner, 2026-12-13).
///
/// A note is a reminder, not work: it is not a tree idea. It has no line, no
/// status and takes no slot in an arrangement; it is drawn as a small card
/// beside its parent and moves with it. Several notes of one parent stack.
///
/// A note that has ideas under it (old data) keeps being drawn as an ordinary
/// idea, and so is a note with no parent.
final class MapNoteAttachments {
  const MapNoteAttachments._(this._parentOf, this._notesOf);

  factory MapNoteAttachments.of(MapGraph graph) {
    final live = <String, MindMapNode>{
      for (final node in graph.nodes)
        if (!node.isDeleted) node.id: node,
    };
    final parents = <String, String>{};
    final hasChildren = <String>{};
    for (final slot in graph.parentSlots) {
      if (slot.isDeleted ||
          !live.containsKey(slot.childNodeId) ||
          !live.containsKey(slot.parentNodeId)) {
        continue;
      }
      parents.putIfAbsent(slot.childNodeId, () => slot.parentNodeId);
      hasChildren.add(slot.parentNodeId);
    }
    final parentOf = <String, String>{};
    final notesOf = <String, List<MindMapNode>>{};
    for (final node in live.values) {
      final parent = parents[node.id];
      if (node.kind != MindMapNodeKind.note ||
          parent == null ||
          hasChildren.contains(node.id)) {
        continue;
      }
      parentOf[node.id] = parent;
      (notesOf[parent] ??= []).add(node);
    }
    return MapNoteAttachments._(parentOf, {
      for (final entry in notesOf.entries)
        entry.key: [for (final node in entry.value..sort(_creation)) node.id],
    });
  }

  /// No notes.
  static const empty = MapNoteAttachments._({}, {});

  static int _creation(MindMapNode a, MindMapNode b) {
    final byTime = a.createdAt.compareTo(b.createdAt);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  }

  /// Space between a parent and its notes, and between stacked notes.
  static const double gap = 10;
  static const double stackGap = 6;

  final Map<String, String> _parentOf;
  final Map<String, List<String>> _notesOf;

  bool get isEmpty => _parentOf.isEmpty;

  /// Whether [id] is a note drawn beside its parent.
  bool isAttached(String id) => _parentOf.containsKey(id);

  String? parentOf(String noteId) => _parentOf[noteId];

  /// The notes stuck beside [parentId], oldest first.
  List<String> notesOf(String parentId) => _notesOf[parentId] ?? const [];

  /// The centers of stacked notes relative to the parent's center, on the
  /// right of the parent (the left when [rtl]).
  static List<MapPoint> offsets(
    MapNodeBox parent,
    List<MapNodeBox> notes, {
    bool rtl = false,
  }) {
    final total = _stackHeight(notes);
    var top = -total / 2;
    final result = <MapPoint>[];
    for (final note in notes) {
      final dx = parent.width / 2 + gap + note.width / 2;
      result.add(MapPoint(rtl ? -dx : dx, top + note.height / 2));
      top += note.height + stackGap;
    }
    return result;
  }

  /// The box an arrangement reserves for a parent and its notes: wide enough
  /// on both sides (so the parent stays centered) and as tall as the stack.
  static MapNodeBox reserved(MapNodeBox parent, List<MapNodeBox> notes) {
    if (notes.isEmpty) return parent;
    var widest = 0.0;
    for (final note in notes) {
      if (note.width > widest) widest = note.width;
    }
    final height = _stackHeight(notes);
    return MapNodeBox(
      parent.width + 2 * (gap + widest),
      height > parent.height ? height : parent.height,
    );
  }

  static double _stackHeight(List<MapNodeBox> notes) {
    var total = 0.0;
    for (final note in notes) {
      total += note.height;
    }
    return notes.isEmpty ? 0 : total + stackGap * (notes.length - 1);
  }
}
