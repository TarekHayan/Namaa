import 'package:flutter/painting.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';

import '../../application/map_repository.dart';
import '../../domain/mind_map_node.dart';

/// Resolves the family colour for every node in a [MapGraph] without altering
/// stored data:
/// - Central uses its chosen colour if set, otherwise [AppColors.primary].
/// - Any other node uses its own chosen colour if set; otherwise it inherits
///   from its nearest main-idea / branch ancestor (or top-level sibling index
///   under central when none in the chain has a chosen colour).
final class MapColorFamily {
  MapColorFamily(MapGraph graph, this.colors)
    : _centralId = graph.map.centralNodeId {
    final live = <String, MindMapNode>{};
    for (final node in graph.nodes) {
      if (!node.isDeleted) live[node.id] = node;
    }
    _live = live;

    final parents = <String, String>{};
    for (final slot in graph.parentSlots) {
      if (slot.isDeleted) continue;
      if (live.containsKey(slot.childNodeId) &&
          live.containsKey(slot.parentNodeId)) {
        parents.putIfAbsent(slot.childNodeId, () => slot.parentNodeId);
      }
    }
    _parentOf = parents;

    final topKids = <MindMapNode>[];
    for (final node in live.values) {
      if (node.kind == MindMapNodeKind.note) continue;
      if (parents[node.id] == _centralId) topKids.add(node);
    }
    topKids.sort((a, b) {
      final byTime = a.createdAt.compareTo(b.createdAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
    _topIndex = {for (var i = 0; i < topKids.length; i++) topKids[i].id: i};
  }

  final AppColors colors;
  final String _centralId;
  late final Map<String, MindMapNode> _live;
  late final Map<String, String> _parentOf;
  late final Map<String, int> _topIndex;
  final Map<String, Color> _cache = {};

  /// Default palette index when an idea (or standalone preview) has no chosen
  /// colour and no coloured ancestor.
  static int? defaultColorIndex(MindMapNodeKind kind) => switch (kind) {
    MindMapNodeKind.central => null,
    MindMapNodeKind.mainIdea => AppMapColors.blue,
    MindMapNodeKind.branch => AppMapColors.purple,
    MindMapNodeKind.task => AppMapColors.green,
    MindMapNodeKind.note => AppMapColors.yellow,
  };

  Color of(MindMapNode node) => _cache.putIfAbsent(node.id, () {
    if (node.kind == MindMapNodeKind.central || node.id == _centralId) {
      return node.appearance.colorChosen
          ? AppMapColors.resolve(node.appearance.argb, colors)
          : colors.primary;
    }
    if (node.appearance.colorChosen) {
      return AppMapColors.resolve(node.appearance.argb, colors);
    }
    var current = node;
    var top = node;
    final seen = <String>{node.id};
    while (true) {
      final parentId = _parentOf[current.id];
      if (parentId == null || parentId == _centralId) break;
      final parent = _live[parentId];
      if (parent == null || !seen.add(parentId)) break;
      top = parent;
      if (parent.appearance.colorChosen) {
        return AppMapColors.resolve(parent.appearance.argb, colors);
      }
      current = parent;
    }
    final topIdx = _topIndex[top.id];
    if (topIdx != null) {
      return colors.mapNodes[topIdx % colors.mapNodes.length];
    }
    final fallback = defaultColorIndex(node.kind);
    return fallback == null ? colors.primary : colors.mapNodes[fallback];
  });
}
