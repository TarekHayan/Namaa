import 'layout/map_layout_core.dart';
import 'layout/map_layout_horizontal.dart';
import 'layout/map_layout_radial.dart';
import 'layout/map_layout_tree.dart';
import 'layout/map_layout_vertical.dart';
import 'map_graph.dart';
import 'map_level_look.dart';
import 'map_node_sizing.dart';
import 'map_note_attachments.dart';
import 'mind_map.dart';

export 'layout/map_layout_core.dart' show MapPoint;

/// Deterministic parent-only placement. Side links are deliberately ignored.
///
/// A note stuck beside its parent ([MapNoteAttachments]) takes no slot: it is
/// not placed here, and its parent's box grows to leave room for it.
///
/// The gaps are the approved arrangement spacing (contracts/focus-ui.md,
/// "Arrangement spacing rules"); they are written for the default map spacing
/// of 120 and scale with the map's spacing setting. Every layout is computed
/// for left-to-right and mirrored for Arabic.
abstract final class MapLayoutEngine {
  static Map<String, MapPoint> place(
    MapGraph graph, {
    required MapLayout layout,
    required double spacing,
    bool rtl = false,
    MapNodeSizeOf sizeOf = MapNodeSizing.estimate,
  }) {
    if (!spacing.isFinite || spacing < 20 || spacing > 1000) {
      throw ArgumentError.value(spacing, 'spacing');
    }
    final notes = MapNoteAttachments.of(graph);
    final all = {
      for (final node in graph.nodes.where((n) => !n.isDeleted)) node.id: node,
    };
    final nodes = {
      for (final node in all.values)
        if (!notes.isAttached(node.id)) node.id: node,
    };
    if (layout == MapLayout.freeform) {
      return Map.unmodifiable({
        for (final node in nodes.values) node.id: MapPoint(node.x, node.y),
      });
    }
    if (nodes.isEmpty) return const {};
    final raw = <String, List<String>>{
      for (final id in nodes.keys) id: <String>[],
    };
    final parent = <String, String>{};
    for (final slot in graph.parentSlots.where((slot) => !slot.isDeleted)) {
      if (!nodes.containsKey(slot.childNodeId) ||
          !nodes.containsKey(slot.parentNodeId) ||
          parent.containsKey(slot.childNodeId)) {
        continue;
      }
      parent[slot.childNodeId] = slot.parentNodeId;
      raw[slot.parentNodeId]!.add(slot.childNodeId);
    }
    // Siblings keep creation order (then id, so equal times stay stable).
    for (final list in raw.values) {
      list.sort((a, b) {
        final byTime = nodes[a]!.createdAt.compareTo(nodes[b]!.createdAt);
        return byTime != 0 ? byTime : a.compareTo(b);
      });
    }
    final centralId = graph.map.centralNodeId;
    final roots = nodes.keys.where((id) => !parent.containsKey(id)).toList()
      ..sort();
    final mainRoot = nodes.containsKey(centralId)
        ? centralId
        : (roots.isEmpty ? (nodes.keys.toList()..sort()).first : roots.first);
    // A forest: each idea under one parent, so a corrupt cycle still renders
    // every idea.
    final visited = <String>{};
    final kids = <String, List<String>>{};
    void claim(String id) {
      final list = <String>[];
      for (final child in raw[id]!) {
        if (visited.add(child)) list.add(child);
      }
      kids[id] = list;
      list.forEach(claim);
    }

    visited.add(mainRoot);
    claim(mainRoot);
    final detached = <String>[];
    for (final id in [...roots, ...(nodes.keys.toList()..sort())]) {
      if (visited.add(id)) {
        detached.add(id);
        claim(id);
      }
    }
    final levels = MapLevelLook.levelsOf(graph);
    final noteBoxes = <String, List<MapNodeBox>>{
      for (final node in nodes.values)
        if (notes.notesOf(node.id).isNotEmpty)
          node.id: [
            for (final id in notes.notesOf(node.id))
              sizeOf(all[id]!, levels[id] ?? 1),
          ],
    };
    final f = MapLayoutForest(
      kids: kids,
      box: {
        for (final node in nodes.values)
          node.id: sizeOf(node, levels[node.id] ?? 1),
      },
      k: MapLayoutCore.spacingFactor(spacing),
      mainRoot: mainRoot,
      detached: detached,
      notes: noteBoxes,
      parentOf: parent,
    );
    final result = switch (layout) {
      MapLayout.tree => MapTreeLayout.place(f),
      MapLayout.horizontal => MapHorizontalLayout.place(f),
      MapLayout.vertical => MapVerticalLayout.place(f),
      _ => MapRadialLayout.place(f),
    };
    return Map.unmodifiable({
      for (final entry in result.entries)
        entry.key: MapPoint(
          rtl ? -entry.value.x : entry.value.x,
          entry.value.y,
        ),
    });
  }

  /// Whether the segment passes through the inside of a box.
  static bool segmentCrossesBox(
    double ax,
    double ay,
    double bx,
    double by,
    double left,
    double top,
    double right,
    double bottom,
  ) =>
      MapLayoutCore.segmentCrossesBox(ax, ay, bx, by, left, top, right, bottom);
}
