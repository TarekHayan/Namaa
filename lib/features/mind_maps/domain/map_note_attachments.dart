import 'dart:math' as math;

import 'layout/map_layout_core.dart';
import 'map_graph.dart';
import 'map_node_sizing.dart';
import 'mind_map.dart';
import 'mind_map_node.dart';

/// Which side of the note bubble its curved tail points toward (facing its parent).
enum MapNoteTailSide { left, right, top, bottom }

/// Where one attached note sits on the canvas and which side its tail faces.
final class MapNotePlacement {
  const MapNotePlacement({required this.center, required this.tailSide});

  final MapPoint center;
  final MapNoteTailSide tailSide;
}

/// Which notes are stuck beside their parent idea (owner, 2026-12-13).
///
/// A note is a reminder, not work: it is not a tree idea. It has no line, no
/// status and takes no slot in an arrangement; it is drawn as a small bubble
/// beside its parent (on the side away from the incoming line) and moves with
/// it. Legacy/synced parents with several notes keep showing all of them
/// stacked.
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

  /// Space between a parent and its notes (bridged by the tail), and between
  /// stacked legacy notes.
  static const double gap = 12;
  static const double stackGap = 6;
  static const double verticalInset = 14;
  static const double horizontalBottomInset = 4;

  final Map<String, String> _parentOf;
  final Map<String, List<String>> _notesOf;

  bool get isEmpty => _parentOf.isEmpty;

  /// Whether [id] is a note drawn beside its parent.
  bool isAttached(String id) => _parentOf.containsKey(id);

  String? parentOf(String noteId) => _parentOf[noteId];

  /// The notes stuck beside [parentId], oldest first.
  List<String> notesOf(String parentId) => _notesOf[parentId] ?? const [];

  /// Legacy symmetric offsets (kept for existing helpers).
  static List<MapPoint> offsets(
    MapNodeBox parent,
    List<MapNodeBox> notes, {
    bool rtl = false,
  }) {
    final total = stackHeight(notes);
    var top = -total / 2;
    final result = <MapPoint>[];
    for (final note in notes) {
      final dx = parent.width / 2 + gap + note.width / 2;
      result.add(MapPoint(rtl ? -dx : dx, top + note.height / 2));
      top += note.height + stackGap;
    }
    return result;
  }

  /// Places [notes] beside [parentCenter] on the side away from the incoming
  /// line from [grandParentCenter], according to [layout] and [rtl]. When
  /// [hasChildren] is true, notes sit on the cross side instead so they never
  /// lie across the outgoing lines to children.
  static List<MapNotePlacement> placeForParent({
    required MapNodeBox parentSize,
    required MapPoint parentCenter,
    required MapPoint? grandParentCenter,
    required List<MapNodeBox> notes,
    required MapLayout layout,
    required bool rtl,
    bool hasChildren = false,
  }) {
    if (notes.isEmpty) return const [];
    final bool vertical;
    final double sign;
    switch (layout) {
      case MapLayout.tree:
      case MapLayout.vertical:
        if (hasChildren) {
          vertical = false;
          sign = rtl ? -1.0 : 1.0;
        } else {
          vertical = true;
          sign =
              grandParentCenter == null || parentCenter.y >= grandParentCenter.y
              ? 1.0
              : -1.0;
        }
      case MapLayout.horizontal:
        if (hasChildren) {
          vertical = true;
          sign = 1.0;
        } else {
          vertical = false;
          sign = grandParentCenter != null
              ? (parentCenter.x >= grandParentCenter.x ? 1.0 : -1.0)
              : (rtl ? -1.0 : 1.0);
        }
      case MapLayout.radial:
      case MapLayout.freeform:
        if (grandParentCenter == null) {
          vertical = hasChildren;
          sign = hasChildren ? 1.0 : (rtl ? -1.0 : 1.0);
        } else {
          final dx = parentCenter.x - grandParentCenter.x;
          final dy = parentCenter.y - grandParentCenter.y;
          final radialVertical = dy.abs() > dx.abs() * 1.4;
          if (hasChildren ? !radialVertical : radialVertical) {
            vertical = true;
            sign = dy >= 0 ? 1.0 : -1.0;
          } else {
            vertical = false;
            sign = dx == 0 ? (rtl ? -1.0 : 1.0) : (dx > 0 ? 1.0 : -1.0);
          }
        }
    }

    final totalH = stackHeight(notes);
    final result = <MapNotePlacement>[];
    if (vertical) {
      final tailSide = sign >= 0 ? MapNoteTailSide.top : MapNoteTailSide.bottom;
      var cursorY = sign >= 0
          ? parentCenter.y + parentSize.height / 2 + gap
          : parentCenter.y - parentSize.height / 2 - gap;
      final towardRight = grandParentCenter == null
          ? !rtl
          : parentCenter.x >= grandParentCenter.x;
      for (final note in notes) {
        final double x;
        if (layout == MapLayout.radial ||
            (hasChildren && grandParentCenter == null)) {
          x = parentCenter.x;
        } else if (hasChildren && layout == MapLayout.horizontal) {
          // Keep note inside the incoming side so it stays clear of outgoing
          // child lines leaving the opposite edge.
          final pLeft = parentCenter.x - parentSize.width / 2;
          final pRight = parentCenter.x + parentSize.width / 2;
          x = towardRight
              ? math.min(
                  pRight - note.width / 2,
                  pLeft + verticalInset + note.width / 2,
                )
              : math.max(
                  pLeft + note.width / 2,
                  pRight - verticalInset - note.width / 2,
                );
        } else {
          x = rtl
              ? parentCenter.x +
                    parentSize.width / 2 -
                    verticalInset -
                    note.width / 2
              : parentCenter.x -
                    parentSize.width / 2 +
                    verticalInset +
                    note.width / 2;
        }
        final y = sign >= 0
            ? cursorY + note.height / 2
            : cursorY - note.height / 2;
        result.add(
          MapNotePlacement(center: MapPoint(x, y), tailSide: tailSide),
        );
        cursorY += sign * (note.height + stackGap);
      }
      return result;
    }

    final tailSide = sign >= 0 ? MapNoteTailSide.left : MapNoteTailSide.right;
    if (hasChildren &&
        (layout == MapLayout.vertical || layout == MapLayout.tree)) {
      final downward =
          grandParentCenter == null || parentCenter.y >= grandParentCenter.y;
      if (!downward) {
        var cursorTop =
            parentCenter.y - parentSize.height / 2 + horizontalBottomInset;
        for (final note in notes) {
          final x =
              parentCenter.x +
              sign * (parentSize.width / 2 + gap + note.width / 2);
          final y = cursorTop + note.height / 2;
          result.add(
            MapNotePlacement(center: MapPoint(x, y), tailSide: tailSide),
          );
          cursorTop += note.height + stackGap;
        }
        return result;
      }
      var cursorBottom =
          parentCenter.y + parentSize.height / 2 - horizontalBottomInset;
      for (final note in notes) {
        final x =
            parentCenter.x +
            sign * (parentSize.width / 2 + gap + note.width / 2);
        final y = cursorBottom - note.height / 2;
        result.add(
          MapNotePlacement(center: MapPoint(x, y), tailSide: tailSide),
        );
        cursorBottom -= note.height + stackGap;
      }
      return result;
    }

    // A single note sits near the parent's bottom edge so its curved bottom
    // tail connects cleanly to the side; multiple stacked notes center on it.
    var cursorBottom = notes.length == 1
        ? parentCenter.y + parentSize.height / 2 - horizontalBottomInset
        : parentCenter.y + totalH / 2;
    for (final note in notes) {
      final x =
          parentCenter.x + sign * (parentSize.width / 2 + gap + note.width / 2);
      final y = cursorBottom - note.height / 2;
      result.add(MapNotePlacement(center: MapPoint(x, y), tailSide: tailSide));
      cursorBottom -= note.height + stackGap;
    }
    return result;
  }

  /// Symmetric bounding box for generic callers.
  static MapNodeBox reserved(MapNodeBox parent, List<MapNodeBox> notes) {
    if (notes.isEmpty) return parent;
    final widest = widestNote(notes);
    final height = stackHeight(notes);
    return MapNodeBox(
      parent.width + 2 * (gap + widest),
      math.max(parent.height, height),
    );
  }

  static double widestNote(List<MapNodeBox> notes) {
    var widest = 0.0;
    for (final note in notes) {
      if (note.width > widest) widest = note.width;
    }
    return widest;
  }

  static double stackHeight(List<MapNodeBox> notes) {
    var total = 0.0;
    for (final note in notes) {
      total += note.height;
    }
    return notes.isEmpty ? 0 : total + stackGap * (notes.length - 1);
  }
}
