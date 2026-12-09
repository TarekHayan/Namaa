part of 'map_canvas.dart';

/// An idea that was just deleted and is still on its way out.
final class _MapExit {
  const _MapExit({
    required this.node,
    required this.size,
    required this.metrics,
    required this.from,
    required this.parentId,
  });

  /// The idea as it was (still live), drawn while it leaves.
  final MindMapNode node;
  final Size size;
  final MapTextMetrics metrics;

  /// Where it was shown, a saved position.
  final Offset from;

  /// The idea it shrinks toward, when it had one that is still shown.
  final String? parentId;
}

/// What moves after the map changed (Claude Design, Achieve motion): new
/// ideas grow from their parent and their line is drawn, deleted ideas shrink
/// into their parent and their line is erased, and the others glide to their
/// new places. One timeline, [total] long, plays them all; each part has its
/// own delay, length and curve. With reduced motion ideas only fade in place
/// and nothing glides.
final class _MapMotion {
  _MapMotion({
    required this.moves,
    required this.enters,
    required this.exits,
    required this.exitSlots,
    required this.reduced,
  });

  /// The ideas that glide, by id, with the saved position they start from.
  final Map<String, Offset> moves;

  /// The new ideas, by id, with the id of their parent.
  final Map<String, String?> enters;

  /// The deleted ideas, by id.
  final Map<String, _MapExit> exits;

  /// The lines of the deleted ideas.
  final List<ParentSlot> exitSlots;
  final bool reduced;

  MapGraph? _displayGraph;
  MapGraph? _displayFor;

  Duration get total {
    var longest = moves.isEmpty ? Duration.zero : AppMotion.mapMove;
    if (enters.isNotEmpty) {
      final enter = reduced
          ? AppMotion.mapIdeaEnterReduced
          : AppMotion.mapIdeaEnterDelay + AppMotion.mapIdeaEnter;
      if (enter > longest) longest = enter;
    }
    if (exits.isNotEmpty) {
      final exit = reduced
          ? AppMotion.mapIdeaExitReduced
          : AppMotion.mapIdeaExit;
      if (exit > longest) longest = exit;
    }
    return longest;
  }

  /// The sizes of the ideas that leave.
  Map<String, Size> get exitSizes => {
    for (final entry in exits.entries) entry.key: entry.value.size,
  };

  /// [graph] with the deleted ideas and their lines back in it.
  MapGraph displayGraph(MapGraph graph) {
    if (!identical(_displayFor, graph)) {
      _displayFor = graph;
      _displayGraph = MapGraph(
        map: graph.map,
        nodes: [...graph.nodes, for (final exit in exits.values) exit.node],
        parentSlots: [...graph.parentSlots, ...exitSlots],
        sideLinks: graph.sideLinks,
      );
    }
    return _displayGraph!;
  }

  /// A share, 0 to 1, of a step of [length] that starts at [delay]
  /// (microseconds), on [curve].
  static double _share(
    double elapsed,
    Duration delay,
    Duration length,
    Curve curve,
  ) => curve.transform(
    ((elapsed - delay.inMicroseconds) / length.inMicroseconds).clamp(0.0, 1.0),
  );

  double _enterShare(double elapsed) => reduced
      ? _share(
          elapsed,
          Duration.zero,
          AppMotion.mapIdeaEnterReduced,
          Curves.linear,
        )
      : _share(
          elapsed,
          AppMotion.mapIdeaEnterDelay,
          AppMotion.mapIdeaEnter,
          AppMotion.standard,
        );

  double _exitShare(double elapsed) => reduced
      ? _share(
          elapsed,
          Duration.zero,
          AppMotion.mapIdeaExitReduced,
          Curves.linear,
        )
      : _share(
          elapsed,
          Duration.zero,
          AppMotion.mapIdeaExit,
          AppMotion.accelerate,
        );

  /// Where the ideas that move, come or go are drawn, a saved position by id,
  /// [elapsed] microseconds into the timeline. [graph] is the final map.
  Map<String, Offset> positionsAt(double elapsed, MapGraph graph) {
    final glide = _share(
      elapsed,
      Duration.zero,
      AppMotion.mapMove,
      AppMotion.standard,
    );
    final base = <String, Offset>{};
    for (final node in graph.nodes) {
      if (node.isDeleted) continue;
      final to = Offset(node.x, node.y);
      final from = moves[node.id];
      base[node.id] = from == null ? to : Offset.lerp(from, to, glide)!;
    }
    Offset around(String? parentId, Offset fallback) => parentId == null
        ? fallback
        : base[parentId] ?? exits[parentId]?.from ?? fallback;
    final positions = <String, Offset>{
      for (final id in moves.keys) id: ?base[id],
    };
    final enter = _enterShare(elapsed);
    for (final entry in enters.entries) {
      final to = base[entry.key];
      if (to == null) continue;
      positions[entry.key] = reduced
          ? to
          : Offset.lerp(around(entry.value, to), to, enter)!;
    }
    final exit = _exitShare(elapsed);
    for (final entry in exits.entries) {
      final exiting = entry.value;
      positions[entry.key] = reduced
          ? exiting.from
          : Offset.lerp(
              exiting.from,
              around(exiting.parentId, exiting.from),
              exit,
            )!;
    }
    return positions;
  }

  /// The scale and strength of an idea that comes or goes, or null for one
  /// that just stays.
  ({double scale, double opacity})? visualOf(String id, double elapsed) {
    if (enters.containsKey(id)) {
      final share = _enterShare(elapsed);
      return (
        scale: reduced
            ? 1
            : AppMotion.mapIdeaFromScale +
                  (1 - AppMotion.mapIdeaFromScale) * share,
        opacity: share,
      );
    }
    if (exits.containsKey(id)) {
      final share = _exitShare(elapsed);
      return (
        scale: reduced ? 1 : 1 - (1 - AppMotion.mapIdeaFromScale) * share,
        opacity: 1 - share,
      );
    }
    return null;
  }

  /// How much of the line of each idea that comes or goes is drawn.
  Map<String, MapEdgeMotion> edgesAt(double elapsed) {
    final edges = <String, MapEdgeMotion>{};
    final enter = _enterShare(elapsed);
    final draw = reduced
        ? 1.0
        : _share(
            elapsed,
            Duration.zero,
            AppMotion.mapLineDraw,
            AppMotion.standard,
          );
    for (final id in enters.keys) {
      edges[id] = MapEdgeMotion(draw: draw, opacity: reduced ? enter : 1);
    }
    final exit = _exitShare(elapsed);
    for (final id in exits.keys) {
      edges[id] = MapEdgeMotion(
        draw: reduced ? 1 : 1 - exit,
        opacity: reduced ? 1 - exit : 1,
      );
    }
    return edges;
  }
}

/// Playing the motion of a changed map.
extension _MapCanvasMotion on _MapCanvasState {
  double get _elapsed =>
      _motion.value * (_motion.duration?.inMicroseconds ?? 0).toDouble();

  void _onMotionStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      _update(() => _plan = null);
    }
  }

  /// Works out what moves between [old]'s map and the current one and starts
  /// it. A new change replaces a motion that is still playing, at once; the
  /// ideas that move start from where they are drawn now. [movedByHand] is
  /// the idea the user was dragging: it never animates.
  void _planMotion(
    MapCanvas old, {
    required String? movedByHand,
    required Map<String, Size> oldSizes,
    required Map<String, MapTextMetrics> oldMetrics,
  }) {
    final before = old.graph;
    final after = widget.graph;
    if (identical(before, after)) return;
    if (before.map.id != after.map.id) {
      _stopMotion();
      return;
    }
    MindMapNode? firstOf(MapGraph graph, String id) {
      for (final node in graph.nodes) {
        if (node.id == id && !node.isDeleted) return node;
      }
      return null;
    }

    final oldLive = {
      for (final node in before.nodes)
        if (!node.isDeleted && oldSizes.containsKey(node.id)) node.id: node,
    };
    final newLive = {
      for (final node in after.nodes)
        if (!node.isDeleted) node.id: node,
    };
    final added = [
      for (final id in newLive.keys)
        if (!oldLive.containsKey(id)) id,
    ];
    final removed = [
      for (final id in oldLive.keys)
        if (!newLive.containsKey(id)) id,
    ];
    final reduced = AppMotion.reduced(context);
    final shown = _plan?.positionsAt(_elapsed, before) ?? const {};
    Offset shownOf(MindMapNode node) =>
        shown[node.id] ?? Offset(node.x, node.y);

    final moves = <String, Offset>{};
    for (final entry in newLive.entries) {
      final was = oldLive[entry.key];
      if (was == null || entry.key == movedByHand) continue;
      final from = shownOf(was);
      if ((from - Offset(entry.value.x, entry.value.y)).distance > 0.5) {
        moves[entry.key] = from;
      }
    }
    final settingsChanged =
        before.map.settings.layout != after.map.settings.layout ||
        before.map.settings.spacing != after.map.settings.spacing;
    // One idea that moved is the user moving it (a drag, a nudge): that stays
    // instant. Several moving together are a layout: they glide.
    final glide =
        !reduced &&
        moves.isNotEmpty &&
        (moves.length > 1 ||
            added.isNotEmpty ||
            removed.isNotEmpty ||
            settingsChanged);
    if (!glide) moves.clear();
    if (added.isEmpty && removed.isEmpty && moves.isEmpty) return;

    String? parentOf(MapGraph graph, String id, Map<String, Object> live) {
      for (final slot in graph.parentSlots) {
        if (!slot.isDeleted &&
            slot.childNodeId == id &&
            live.containsKey(slot.parentNodeId)) {
          return slot.parentNodeId;
        }
      }
      return null;
    }

    final exits = <String, _MapExit>{};
    for (final id in removed) {
      final node = firstOf(before, id)!;
      final metrics = oldMetrics[id];
      if (metrics == null) continue;
      exits[id] = _MapExit(
        node: node,
        size: oldSizes[id]!,
        metrics: metrics,
        from: shownOf(node),
        parentId: parentOf(before, id, oldLive),
      );
    }
    final exitSlots = [
      for (final slot in before.parentSlots)
        if (!slot.isDeleted &&
            (exits.containsKey(slot.childNodeId) ||
                exits.containsKey(slot.parentNodeId)) &&
            oldLive.containsKey(slot.childNodeId) &&
            oldLive.containsKey(slot.parentNodeId))
          slot,
    ];
    _plan = _MapMotion(
      moves: moves,
      enters: {for (final id in added) id: parentOf(after, id, newLive)},
      exits: exits,
      exitSlots: exitSlots,
      reduced: reduced,
    );
    _motion
      ..duration = _plan!.total
      ..forward(from: 0);
  }

  /// Ends a motion at once.
  void _stopMotion() {
    _motion.stop();
    _plan = null;
  }
}
