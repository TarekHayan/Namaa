import '../domain/map_graph.dart';
import '../domain/map_layout.dart';
import '../domain/map_node_sizing.dart';
import '../domain/mind_map.dart';
import '../domain/mind_map_node.dart';
import 'map_commands.dart';
import 'map_graph_commands.dart';

/// What the arrangement needs to know that only the screen knows: whether the
/// text runs right to left, and the size each idea is drawn at (the pure
/// estimate when [sizeOf] is null).
typedef MapAutoArrange = ({bool rtl, MapNodeSizeOf? sizeOf});

/// Adds to [edit] the moves that arrange the map again in its current layout,
/// when the map has automatic arrangement on. The moves join the same edit, so
/// one save writes them and one undo puts every idea back.
///
/// The arrangement is computed on [graph] as [edit] leaves it (the new idea
/// and its line in, a deleted idea out, a changed parent). A new idea takes
/// its place in the arrangement, so it stays first in the edit's nodes (the
/// editor selects it).
GraphEdit autoArranged(
  MapGraph graph,
  GraphEdit edit, {
  required MapAutoArrange? arrange,
  required MapIdSource nextId,
  required DateTime now,
}) {
  final settings = graph.map.settings;
  if (arrange == null ||
      !settings.autoArrange ||
      settings.layout == MapLayout.freeform) {
    return edit;
  }
  final afterNodes = <String, MindMapNode>{
    for (final node in graph.nodes) node.id: node,
    for (final delta in edit.nodes) delta.after.id: delta.after,
  };
  final afterSlots = {
    for (final slot in graph.parentSlots) slot.id: slot,
    for (final delta in edit.parentSlots) delta.after.id: delta.after,
  };
  final arranged = MapGraph(
    map: graph.map,
    nodes: afterNodes.values,
    parentSlots: afterSlots.values,
    sideLinks: graph.sideLinks,
  );
  final positions = MapLayoutEngine.place(
    arranged,
    layout: settings.layout,
    spacing: settings.spacing,
    rtl: arrange.rtl,
    sizeOf: arrange.sizeOf ?? MapNodeSizing.estimate,
  );
  bool moved(MindMapNode node) {
    final point = positions[node.id];
    return point != null && (point.x != node.x || point.y != node.y);
  }

  MindMapNode placed(MindMapNode node, {String? revisionId, DateTime? at}) {
    final point = positions[node.id]!;
    return copyMapNode(
      node,
      revisionId: revisionId ?? node.revisionId,
      updatedAt: at ?? node.updatedAt,
      x: point.x,
      y: point.y,
    );
  }

  final inEdit = {for (final delta in edit.nodes) delta.after.id};
  // Ideas that only move get their version ids from [nextId] in this order.
  // The stored order of the ideas differs from device to device, so the walk
  // is by id: two devices arranging the same map then write the same versions
  // (a repair of a linked pair must meet as one version).
  final stored = [...graph.nodes]..sort((a, b) => a.id.compareTo(b.id));
  return GraphEdit(
    ownerId: edit.ownerId,
    mapId: edit.mapId,
    maps: edit.maps,
    parentSlots: edit.parentSlots,
    sideLinks: edit.sideLinks,
    nodes: [
      for (final delta in edit.nodes)
        !delta.after.isDeleted && moved(delta.after)
            ? GraphDelta(delta.before, placed(delta.after))
            : delta,
      for (final node in stored)
        if (!node.isDeleted && !inEdit.contains(node.id) && moved(node))
          GraphDelta(
            node,
            placed(
              node,
              revisionId: nextId(),
              at: now.isAfter(node.updatedAt)
                  ? now
                  : node.updatedAt.add(const Duration(microseconds: 1)),
            ),
          ),
    ],
  );
}
