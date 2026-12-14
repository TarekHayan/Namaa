import 'package:namma_project/features/mind_maps/application/map_auto_arrange.dart';
import 'package:namma_project/features/mind_maps/application/map_graph_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_placement.dart';
import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/map_graph.dart';
import 'package:namma_project/features/mind_maps/domain/map_node_sizing.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/project_map/application/pair_snapshot.dart';
import 'package:namma_project/features/project_map/application/pair_versioning.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

enum _Act { none, create, revive, update, delete }

final class _Decision {
  const _Decision(
    this.act, {
    this.titleChanged = false,
    this.statusChanged = false,
    this.parentChanged = false,
  });
  final _Act act;
  final bool titleChanged;
  final bool statusChanged;
  final bool parentChanged;
}

/// Works out the writes that make the map agree with the project on the
/// shared facts of FR-023 and FR-025 for some ids: existence, title, parent
/// and, for a task, finished. Positions, colors, side links and the
/// "in progress" state are never touched (FR-026). The same code serves the
/// mirror (a project write just happened) and the repair (research R7); only
/// the [PairVersioning] differs.
final class MapSidePlanner {
  MapSidePlanner(this._s, this._v, {this.rtl = false});

  final PairSnapshot _s;
  final PairVersioning _v;
  final bool rtl;

  MindMapNodeKind _kindOf(String id) {
    final record = _s.recordOf(id)!;
    final item = record.item;
    if (item == null) return MindMapNodeKind.task;
    if (item.isNote) return MindMapNodeKind.note;
    return _s.tree.parentOf(id) == null
        ? MindMapNodeKind.mainIdea
        : MindMapNodeKind.branch;
  }

  String _titleOf(String id) {
    final record = _s.recordOf(id)!;
    return record.item?.title ?? record.task!.title;
  }

  /// The node a record hangs under on the map: its parent branch, or the
  /// central idea. [nodeLiveAfter] says whether a node will exist.
  String _desiredParent(String id, bool Function(String) nodeLiveAfter) {
    final parent = _s.tree.parentOf(id);
    return parent != null && nodeLiveAfter(parent) ? parent : _s.centralId;
  }

  /// True when the stored parent already satisfies the project, including the
  /// one accepted difference: a note kept under a task idea after a
  /// conversion (data-model.md, "Pair matching").
  bool _parentMatches(String id, String desired) {
    final slot = _s.liveSlot(id);
    if (slot == null) return false;
    if (slot.parentNodeId == desired) return true;
    final record = _s.recordOf(id);
    if (record?.item?.isNote ?? false) {
      final held = _s.recordOf(slot.parentNodeId);
      final task = held?.task;
      if (task != null && !task.isDeleted) {
        final up = _s.tree.parentOf(task.id) ?? _s.centralId;
        return up == desired;
      }
    }
    return false;
  }

  _Decision _decide(String id, bool Function(String) nodeLiveAfter) {
    if (id == _s.centralId || id == _s.project.id) {
      return const _Decision(_Act.none);
    }
    final record = _s.recordOf(id);
    if (record == null) return const _Decision(_Act.none);
    final node = _s.nodes[id];
    if (!_s.isLiveRecord(id)) {
      return node != null && !node.isDeleted
          ? const _Decision(_Act.delete)
          : const _Decision(_Act.none);
    }
    final task = record.task;
    final wantsDone = task?.isCompleted ?? false;
    if (node == null) {
      return const _Decision(
        _Act.create,
        titleChanged: true,
        parentChanged: true,
      );
    }
    final desired = _desiredParent(id, nodeLiveAfter);
    final statusChanged =
        task != null &&
        (node.status == MindMapNodeStatus.completed) != wantsDone;
    if (node.isDeleted) {
      return _Decision(
        _Act.revive,
        titleChanged: node.title != _titleOf(id),
        statusChanged: statusChanged,
        parentChanged: true,
      );
    }
    final titleChanged = node.title != _titleOf(id);
    final parentChanged = !_parentMatches(id, desired);
    if (!titleChanged && !statusChanged && !parentChanged) {
      return const _Decision(_Act.none);
    }
    return _Decision(
      _Act.update,
      titleChanged: titleChanged,
      statusChanged: statusChanged,
      parentChanged: parentChanged,
    );
  }

  bool _centralDiffers() =>
      _s.central != null && _s.central!.title != _s.project.name;

  /// The ids among [ids] whose shared facts differ on the map (the project's
  /// own id stands for its name against the central idea).
  Set<String> gaps(Iterable<String> ids) => {
    for (final id in ids)
      if (id == _s.project.id
          ? _centralDiffers()
          : _decide(id, (_) => true).act != _Act.none)
        id,
  };

  /// The map edit for [ids], or null when the map already agrees. [rtl] only
  /// matters for the arrangement of new ideas.
  GraphEdit? plan(Iterable<String> ids) {
    final sorted = ids.toSet().toList()..sort();
    final decisions = <String, _Decision>{};
    // First pass assumes every parent will exist; created parents are known
    // after the nodes below are decided.
    for (final id in sorted) {
      final d = _decide(id, (_) => true);
      if (d.act != _Act.none) decisions[id] = d;
    }
    bool liveAfter(String id) {
      final d = decisions[id];
      if (d != null) return d.act != _Act.delete;
      final node = _s.nodes[id];
      return node != null && !node.isDeleted;
    }

    var latest = _s.project.updatedAt;
    DateTime at(String id, DateTime? current) {
      final source = _s.recordUpdatedAt(id) ?? _s.project.updatedAt;
      final value = _v.updatedAt(source: source, current: current);
      if (value.isAfter(latest)) latest = value;
      return value;
    }

    final nodeDeltas = <GraphDelta<MindMapNode>>[];
    final newNodes = <String>[];
    final nodesAfter = <String, MindMapNode>{..._s.nodes};
    for (final entry in decisions.entries) {
      final id = entry.key;
      final d = entry.value;
      final node = _s.nodes[id];
      final stamp = at(id, node?.updatedAt);
      final revision = _v.revisionId(
        'node/$id/${stamp.microsecondsSinceEpoch}',
      );
      final record = _s.recordOf(id);
      final task = record?.task;
      MindMapNode after;
      switch (d.act) {
        case _Act.create:
          final createdAt = record!.item?.createdAt ?? task!.createdAt;
          after = MindMapNode(
            ownerId: _s.ownerId,
            mapId: _s.graph.map.id,
            id: id,
            kind: _kindOf(id),
            title: _titleOf(id),
            description: task?.description,
            x: 0,
            y: 0,
            status: (task?.isCompleted ?? false)
                ? MindMapNodeStatus.completed
                : MindMapNodeStatus.notStarted,
            statusChangedAt: (task?.isCompleted ?? false) ? stamp : null,
            appearance: unchosenAppearance(_s.graph.map.settings.defaultNode),
            revisionId: revision,
            createdAt: createdAt.isAfter(stamp) ? stamp : createdAt,
            updatedAt: stamp,
          );
          newNodes.add(id);
        case _Act.revive:
          after = copyMapNode(
            node!,
            revisionId: revision,
            updatedAt: stamp,
            title: d.titleChanged ? _titleOf(id) : null,
            status: d.statusChanged ? _statusOf(task!) : null,
            restore: true,
          );
        case _Act.update:
          after = copyMapNode(
            node!,
            revisionId: revision,
            updatedAt: stamp,
            title: d.titleChanged ? _titleOf(id) : null,
            status: d.statusChanged ? _statusOf(task!) : null,
          );
        case _Act.delete:
          after = copyMapNode(
            node!,
            revisionId: revision,
            updatedAt: stamp,
            deletedAt: stamp,
          );
        case _Act.none:
          continue;
      }
      if (d.act == _Act.update && !d.titleChanged && !d.statusChanged) {
        // Only the parent changed: the slot below carries it.
        continue;
      }
      nodesAfter[id] = after;
      nodeDeltas.add(GraphDelta(node, after));
    }
    // A node that only changes parent still counts as live below.

    // --- parents -----------------------------------------------------------
    final want = <String, String?>{};
    for (final entry in decisions.entries) {
      final id = entry.key;
      final d = entry.value;
      if (d.act == _Act.delete) {
        want[id] = null;
      } else if (d.parentChanged) {
        want[id] = _desiredParent(id, liveAfter);
      }
    }
    for (final entry in decisions.entries) {
      if (entry.value.act != _Act.delete) continue;
      for (final slot in _s.slots.values) {
        if (!slot.isDeleted &&
            slot.parentNodeId == entry.key &&
            !want.containsKey(slot.childNodeId)) {
          want[slot.childNodeId] = null;
        }
      }
    }
    final parentAfter = <String, String>{
      for (final slot in _s.slots.values)
        if (!slot.isDeleted) slot.childNodeId: slot.parentNodeId,
    };
    final slotDeltas = <GraphDelta<ParentSlot>>[];
    final linkDeltas = <GraphDelta<SideLink>>[];
    final deletedLinks = <String>{};

    DateTime slotStamp(DateTime? current) =>
        _v.updatedAt(source: latest, current: current);

    bool wouldLoop(String child, String parent) {
      var cursor = parent;
      final seen = <String>{};
      while (seen.add(cursor)) {
        if (cursor == child) return true;
        final up = parentAfter[cursor];
        if (up == null) return false;
        cursor = up;
      }
      return true;
    }

    bool nodeLive(String id) =>
        nodesAfter[id] != null && !nodesAfter[id]!.isDeleted;

    for (final entry in want.entries) {
      final child = entry.key;
      final parent = entry.value;
      final current = _s.slots[child];
      if (parent == null) {
        if (current != null && !current.isDeleted) {
          final stamp = slotStamp(current.updatedAt);
          slotDeltas.add(
            GraphDelta(
              current,
              copyParentSlot(
                current,
                revisionId: _v.revisionId(
                  'slot/$child/${stamp.microsecondsSinceEpoch}',
                ),
                updatedAt: stamp,
                deletedAt: stamp,
              ),
            ),
          );
          parentAfter.remove(child);
        }
        continue;
      }
      if (!nodeLive(child) || !nodeLive(parent) || wouldLoop(child, parent)) {
        continue;
      }
      if (current != null &&
          !current.isDeleted &&
          current.parentNodeId == parent) {
        continue;
      }
      final stamp = slotStamp(current?.updatedAt);
      slotDeltas.add(
        GraphDelta(
          current,
          ParentSlot(
            ownerId: _s.ownerId,
            mapId: _s.graph.map.id,
            childNodeId: child,
            parentNodeId: parent,
            appearance:
                current?.appearance ?? _s.graph.map.settings.defaultConnection,
            revisionId: _v.revisionId(
              'slot/$child/${stamp.microsecondsSinceEpoch}',
            ),
            updatedAt: stamp,
          ),
        ),
      );
      parentAfter[child] = parent;
      // A side link between the same two ideas would clash with the line.
      for (final link in _s.sideLinks) {
        if (link.isDeleted || deletedLinks.contains(link.id)) continue;
        final same =
            (link.firstNodeId == child && link.secondNodeId == parent) ||
            (link.firstNodeId == parent && link.secondNodeId == child);
        if (!same) continue;
        deletedLinks.add(link.id);
        final linkStamp = slotStamp(link.updatedAt);
        linkDeltas.add(
          GraphDelta(
            link,
            copySideLink(
              link,
              revisionId: _v.revisionId(
                'side/${link.id}/${linkStamp.microsecondsSinceEpoch}',
              ),
              updatedAt: linkStamp,
              deletedAt: linkStamp,
            ),
          ),
        );
      }
    }
    // A deleted idea takes its side links with it.
    for (final entry in decisions.entries) {
      if (entry.value.act != _Act.delete) continue;
      for (final link in _s.sideLinks) {
        if (link.isDeleted || deletedLinks.contains(link.id)) continue;
        if (link.firstNodeId != entry.key && link.secondNodeId != entry.key) {
          continue;
        }
        deletedLinks.add(link.id);
        final linkStamp = slotStamp(link.updatedAt);
        linkDeltas.add(
          GraphDelta(
            link,
            copySideLink(
              link,
              revisionId: _v.revisionId(
                'side/${link.id}/${linkStamp.microsecondsSinceEpoch}',
              ),
              updatedAt: linkStamp,
              deletedAt: linkStamp,
            ),
          ),
        );
      }
    }

    // --- the project's name against the central idea --------------------------
    final mapDeltas = <GraphDelta<MindMap>>[];
    if (ids.contains(_s.project.id) && _centralDiffers()) {
      final central = _s.central!;
      final stamp = _v.updatedAt(
        source: _s.project.updatedAt,
        current: central.updatedAt,
      );
      final renamed = copyMapNode(
        central,
        revisionId: _v.revisionId(
          'node/${central.id}/${stamp.microsecondsSinceEpoch}',
        ),
        updatedAt: stamp,
        title: _s.project.name,
      );
      nodeDeltas.add(GraphDelta(central, renamed));
      final map = _s.graph.map;
      final mapStamp = _v.updatedAt(source: stamp, current: map.updatedAt);
      mapDeltas.add(
        GraphDelta(
          map,
          MindMap(
            ownerId: map.ownerId,
            id: map.id,
            title: map.title == central.title ? _s.project.name : map.title,
            description: map.description,
            centralNodeId: map.centralNodeId,
            settings: map.settings,
            revisionId: _v.revisionId(
              'map/${map.id}/${mapStamp.microsecondsSinceEpoch}',
            ),
            createdAt: map.createdAt,
            updatedAt: mapStamp,
          ),
        ),
      );
      if (mapStamp.isAfter(latest)) latest = mapStamp;
    }

    var edit = GraphEdit(
      ownerId: _s.ownerId,
      mapId: _s.graph.map.id,
      maps: mapDeltas,
      nodes: nodeDeltas,
      parentSlots: slotDeltas,
      sideLinks: linkDeltas,
    );
    if (edit.nodes.isEmpty &&
        edit.parentSlots.isEmpty &&
        edit.sideLinks.isEmpty &&
        edit.maps.isEmpty) {
      return null;
    }
    final structural =
        decisions.values.any((d) => d.act != _Act.update) ||
        slotDeltas.isNotEmpty;
    if (structural) edit = _positioned(edit, newNodes, latest);
    return edit;
  }

  MindMapNodeStatus _statusOf(Task task) => task.isCompleted
      ? MindMapNodeStatus.completed
      : MindMapNodeStatus.notStarted;

  GraphEdit _positioned(GraphEdit edit, List<String> newNodes, DateTime now) {
    final settings = _s.graph.map.settings;
    var counter = 0;
    if (settings.autoArrange && settings.layout != MapLayout.freeform) {
      return autoArranged(
        _s.graph,
        edit,
        arrange: (rtl: rtl, sizeOf: null),
        nextId: () => _v.revisionId(
          'arrange/${_s.graph.map.id}/${now.microsecondsSinceEpoch}/${counter++}',
        ),
        now: now,
      );
    }
    if (newNodes.isEmpty) return edit;
    // Without arrangement a new idea goes in the first free spot beside its
    // parent and no other idea moves.
    final after = <String, MindMapNode>{
      for (final node in _s.graph.nodes)
        if (!node.isDeleted) node.id: node,
      for (final delta in edit.nodes) delta.after.id: delta.after,
    };
    final parentOf = <String, String>{
      for (final slot in _s.graph.parentSlots)
        if (!slot.isDeleted) slot.childNodeId: slot.parentNodeId,
      for (final delta in edit.parentSlots)
        if (!delta.after.isDeleted)
          delta.after.childNodeId: delta.after.parentNodeId,
    };
    final boxes = <String, MapBox>{};
    for (final node in after.values) {
      if (node.isDeleted || newNodes.contains(node.id)) continue;
      final size = MapNodeSizing.estimate(node, 1);
      boxes[node.id] = MapBox(node.x, node.y, size.width, size.height);
    }
    final graphAfter = MapGraph(
      map: _s.graph.map,
      nodes: after.values,
      parentSlots: [
        for (final entry in parentOf.entries)
          ParentSlot(
            ownerId: _s.ownerId,
            mapId: _s.graph.map.id,
            childNodeId: entry.key,
            parentNodeId: entry.value,
            revisionId: 'x',
            updatedAt: now,
          ),
      ],
      sideLinks: const [],
    );
    final placed = <String, MindMapNode>{};
    for (final id in newNodes) {
      final node = after[id]!;
      final parent = parentOf[id] ?? _s.centralId;
      final size = MapNodeSizing.estimate(node, 1);
      final point = MapPlacement.childSlot(
        graph: graphAfter,
        boxes: boxes,
        parentId: parent,
        layout: settings.layout,
        spacing: settings.spacing,
        size: (width: size.width, height: size.height),
        rtl: rtl,
      );
      final moved = MindMapNode(
        ownerId: node.ownerId,
        mapId: node.mapId,
        id: node.id,
        kind: node.kind,
        title: node.title,
        description: node.description,
        x: point.x,
        y: point.y,
        status: node.status,
        statusChangedAt: node.statusChangedAt,
        priority: node.priority,
        appearance: node.appearance,
        revisionId: node.revisionId,
        createdAt: node.createdAt,
        updatedAt: node.updatedAt,
      );
      placed[id] = moved;
      boxes[id] = MapBox(point.x, point.y, size.width, size.height);
    }
    return GraphEdit(
      ownerId: edit.ownerId,
      mapId: edit.mapId,
      maps: edit.maps,
      parentSlots: edit.parentSlots,
      sideLinks: edit.sideLinks,
      nodes: [
        for (final delta in edit.nodes)
          placed.containsKey(delta.after.id)
              ? GraphDelta(delta.before, placed[delta.after.id]!)
              : delta,
      ],
    );
  }

  /// [appearance] without a chosen color: its other values stay (a new idea
  /// draws its kind's default).
  static MapNodeAppearance unchosenAppearance(MapNodeAppearance appearance) =>
      MapNodeAppearance(
        icon: appearance.icon,
        shape: appearance.shape,
        nodeSize: appearance.nodeSize,
        textSize: appearance.textSize,
      );
}
