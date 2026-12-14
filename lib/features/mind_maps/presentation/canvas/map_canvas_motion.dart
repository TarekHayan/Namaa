part of 'map_canvas.dart';

/// An idea that was just deleted (or removed by undo/sync) and is still on
/// its way out.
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

/// Entry parameters for one newly added or opening idea/note.
final class _MapEnterSpec {
  const _MapEnterSpec({
    required this.parentId,
    required this.isNote,
    required this.delay,
    required this.duration,
    required this.lineDelay,
    required this.lineDuration,
    required this.fromScale,
    required this.slideScale,
    required this.slideDuration,
    required this.verticalDrop,
    required this.drawLine,
    required this.slideFromParent,
  });

  final String? parentId;
  final bool isNote;
  final Duration delay;
  final Duration duration;
  final Duration lineDelay;
  final Duration lineDuration;
  final double fromScale;
  final double slideScale;
  final Duration slideDuration;
  final double verticalDrop;
  final bool drawLine;
  final bool slideFromParent;
}

/// Unified timeline driving map opening, add idea/note, delete subtree (fold
/// then close gap), undo/redo restore, arrangement/spacing glides and quiet sync
/// updates. Any new change interrupts the active timeline from its current
/// interpolated positions.
final class _MapMotion {
  _MapMotion({
    required this.moves,
    required this.moveDelay,
    required this.moveDuration,
    required this.enters,
    required this.exits,
    required this.exitDuration,
    required this.exitSlots,
    required this.reduced,
    this.quietExits = false,
  });

  /// Ideas that glide, by id, with the saved position they start from.
  final Map<String, Offset> moves;
  final Duration moveDelay;
  final Duration moveDuration;

  /// New or opening ideas, by id.
  final Map<String, _MapEnterSpec> enters;

  /// Deleted/exiting ideas, by id.
  final Map<String, _MapExit> exits;
  final Duration exitDuration;

  /// Parent lines of exiting ideas.
  final List<ParentSlot> exitSlots;
  final bool reduced;
  final bool quietExits;

  MapGraph? _displayGraph;
  MapGraph? _displayFor;

  Duration get total {
    var longest = Duration.zero;
    if (moves.isNotEmpty) {
      final moveEnd = moveDelay + (reduced ? Duration.zero : moveDuration);
      if (moveEnd > longest) longest = moveEnd;
    }
    for (final spec in enters.values) {
      if (reduced) {
        if (AppMotion.mapReducedFade > longest) {
          longest = AppMotion.mapReducedFade;
        }
      } else {
        final nodeEnd = spec.delay + spec.duration;
        final slideEnd = spec.slideDuration;
        final lineEnd = spec.drawLine
            ? spec.lineDelay + spec.lineDuration
            : Duration.zero;
        final maxSpec = nodeEnd > slideEnd
            ? (nodeEnd > lineEnd ? nodeEnd : lineEnd)
            : (slideEnd > lineEnd ? slideEnd : lineEnd);
        if (maxSpec > longest) longest = maxSpec;
      }
    }
    if (exits.isNotEmpty) {
      final exitEnd = reduced ? AppMotion.mapReducedFade : exitDuration;
      if (exitEnd > longest) longest = exitEnd;
    }
    return longest;
  }

  /// The sizes of the ideas that leave.
  Map<String, Size> get exitSizes => {
    for (final entry in exits.entries) entry.key: entry.value.size,
  };

  /// [graph] with exiting ideas and their lines back in it.
  MapGraph displayGraph(MapGraph graph) {
    if (!identical(_displayFor, graph)) {
      _displayFor = graph;
      _displayGraph = exits.isEmpty
          ? graph
          : MapGraph(
              map: graph.map,
              nodes: [
                ...graph.nodes,
                for (final exit in exits.values) exit.node,
              ],
              parentSlots: [...graph.parentSlots, ...exitSlots],
              sideLinks: graph.sideLinks,
            );
    }
    return _displayGraph!;
  }

  static double _share(
    double elapsed,
    Duration delay,
    Duration length,
    Curve curve,
  ) {
    if (length <= Duration.zero) {
      return elapsed >= delay.inMicroseconds ? 1.0 : 0.0;
    }
    final raw = ((elapsed - delay.inMicroseconds) / length.inMicroseconds)
        .clamp(0.0, 1.0);
    return curve.transform(raw);
  }

  double _exitShare(double elapsed) => reduced || quietExits
      ? _share(elapsed, Duration.zero, AppMotion.mapReducedFade, Curves.linear)
      : _share(elapsed, Duration.zero, exitDuration, AppMotion.standard);

  /// Where ideas are drawn, in saved coordinates, at [elapsed] microseconds.
  Map<String, Offset> positionsAt(double elapsed, MapGraph graph) {
    final glide = reduced
        ? 1.0
        : _share(elapsed, moveDelay, moveDuration, AppMotion.standard);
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
    for (final entry in enters.entries) {
      final to = base[entry.key];
      if (to == null) continue;
      final spec = entry.value;
      if (reduced) {
        positions[entry.key] = to;
      } else if (spec.verticalDrop != 0) {
        final t = _share(
          elapsed,
          spec.delay,
          spec.duration,
          AppMotion.standard,
        );
        final start = Offset(to.dx, to.dy - spec.verticalDrop);
        positions[entry.key] = Offset.lerp(start, to, t)!;
      } else if (spec.slideFromParent && spec.parentId != null) {
        final t = _share(
          elapsed,
          Duration.zero,
          spec.slideDuration,
          AppMotion.standard,
        );
        positions[entry.key] = Offset.lerp(around(spec.parentId, to), to, t)!;
      } else {
        positions[entry.key] = to;
      }
    }
    final exit = _exitShare(elapsed);
    for (final entry in exits.entries) {
      final exiting = entry.value;
      positions[entry.key] = reduced || quietExits
          ? exiting.from
          : Offset.lerp(
              exiting.from,
              around(exiting.parentId, exiting.from),
              exit,
            )!;
    }
    return positions;
  }

  /// Scale and opacity for an entering or exiting idea, or null when steady.
  ({double scale, double opacity})? visualOf(String id, double elapsed) {
    final spec = enters[id];
    if (spec != null) {
      if (reduced) {
        final opacity = _share(
          elapsed,
          Duration.zero,
          AppMotion.mapReducedFade,
          Curves.linear,
        );
        return (scale: 1.0, opacity: opacity);
      }
      final opacity = _share(
        elapsed,
        spec.delay,
        spec.duration,
        AppMotion.standard,
      );
      final double scale;
      if (spec.slideScale != spec.fromScale && spec.delay > Duration.zero) {
        if (elapsed <= spec.delay.inMicroseconds) {
          final slidePart = _share(
            elapsed,
            Duration.zero,
            spec.delay,
            AppMotion.standard,
          );
          scale =
              spec.slideScale + (spec.fromScale - spec.slideScale) * slidePart;
        } else {
          scale = spec.fromScale + (1 - spec.fromScale) * opacity;
        }
      } else {
        scale = spec.fromScale + (1 - spec.fromScale) * opacity;
      }
      return (scale: scale, opacity: opacity);
    }
    if (exits.containsKey(id)) {
      final share = _exitShare(elapsed);
      return (
        scale: reduced || quietExits
            ? 1.0
            : 1.0 - (1.0 - AppMotion.mapDeleteToScale) * share,
        opacity: 1.0 - share,
      );
    }
    return null;
  }

  /// How much of the parent line of each entering/exiting idea is drawn.
  Map<String, MapEdgeMotion> edgesAt(double elapsed) {
    final edges = <String, MapEdgeMotion>{};
    for (final entry in enters.entries) {
      final spec = entry.value;
      if (!spec.drawLine) continue;
      if (reduced) {
        final op = _share(
          elapsed,
          Duration.zero,
          AppMotion.mapReducedFade,
          Curves.linear,
        );
        edges[entry.key] = MapEdgeMotion(opacity: op);
      } else {
        final draw = _share(
          elapsed,
          spec.lineDelay,
          spec.lineDuration,
          AppMotion.standard,
        );
        edges[entry.key] = MapEdgeMotion(draw: draw);
      }
    }
    final exit = _exitShare(elapsed);
    for (final id in exits.keys) {
      edges[id] = MapEdgeMotion(
        draw: reduced || quietExits ? 1.0 : 1.0 - exit,
        opacity: reduced || quietExits ? 1.0 - exit : 1.0,
      );
    }
    return edges;
  }
}

/// Playing opening and edit motions on [_MapCanvasState].
extension _MapCanvasMotion on _MapCanvasState {
  double get _elapsed =>
      _motion.value * (_motion.duration?.inMicroseconds ?? 0).toDouble();

  void _onMotionStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      _update(() => _plan = null);
    }
  }

  /// Plays the level-by-level map opening reveal once per map opening (total
  /// <= 655 ms even for 45+ ideas).
  void _planOpenMotion(MapGraph graph) {
    final live = <String, MindMapNode>{
      for (final node in graph.nodes)
        if (!node.isDeleted) node.id: node,
    };
    if (live.isEmpty) return;

    final levels = MapLevelLook.levelsOf(graph);
    final notes = MapNoteAttachments.of(graph);
    final parentOf = <String, String>{};
    final childrenOf = <String, List<MindMapNode>>{};
    for (final slot in graph.parentSlots) {
      if (slot.isDeleted) continue;
      final child = live[slot.childNodeId];
      if (child == null || !live.containsKey(slot.parentNodeId)) continue;
      parentOf.putIfAbsent(child.id, () => slot.parentNodeId);
      if (child.kind != MindMapNodeKind.note) {
        (childrenOf[slot.parentNodeId] ??= []).add(child);
      }
    }
    final siblingOrder = <String, int>{};
    for (final kids in childrenOf.values) {
      kids.sort((a, b) {
        final cmp = a.createdAt.compareTo(b.createdAt);
        return cmp != 0 ? cmp : a.id.compareTo(b.id);
      });
      for (var i = 0; i < kids.length; i++) {
        siblingOrder[kids[i].id] = i;
      }
    }

    final reduced = AppMotion.reduced(context);
    final enters = <String, _MapEnterSpec>{};
    for (final node in live.values) {
      if (notes.isAttached(node.id)) {
        final parentId = parentOf[node.id];
        final pLevel = math.min(
          parentId == null ? 0 : (levels[parentId] ?? 1),
          AppMotion.mapOpenLevelCap,
        );
        final pOrd = parentId == null ? 0 : (siblingOrder[parentId] ?? 0);
        final pDelay = pLevel == 0
            ? Duration.zero
            : Duration(
                milliseconds:
                    pLevel * AppMotion.mapOpenLevelStep.inMilliseconds +
                    (pOrd % AppMotion.mapOpenSiblingMod) *
                        AppMotion.mapOpenSiblingStep.inMilliseconds,
              );
        enters[node.id] = _MapEnterSpec(
          parentId: parentId,
          isNote: true,
          delay: pDelay,
          duration: AppMotion.mapOpenNode,
          lineDelay: Duration.zero,
          lineDuration: Duration.zero,
          fromScale: AppMotion.mapOpenFromScale,
          slideScale: AppMotion.mapOpenFromScale,
          slideDuration: AppMotion.mapOpenNode,
          verticalDrop: 0,
          drawLine: false,
          slideFromParent: false,
        );
        continue;
      }

      final level = node.kind == MindMapNodeKind.central
          ? 0
          : math.min(levels[node.id] ?? 1, AppMotion.mapOpenLevelCap);
      final ord = siblingOrder[node.id] ?? 0;
      if (level == 0) {
        enters[node.id] = const _MapEnterSpec(
          parentId: null,
          isNote: false,
          delay: Duration.zero,
          duration: AppMotion.mapOpenCentral,
          lineDelay: Duration.zero,
          lineDuration: Duration.zero,
          fromScale: AppMotion.mapOpenFromScale,
          slideScale: AppMotion.mapOpenFromScale,
          slideDuration: AppMotion.mapOpenCentral,
          verticalDrop: 0,
          drawLine: false,
          slideFromParent: false,
        );
      } else {
        final nodeDelay = Duration(
          milliseconds:
              level * AppMotion.mapOpenLevelStep.inMilliseconds +
              (ord % AppMotion.mapOpenSiblingMod) *
                  AppMotion.mapOpenSiblingStep.inMilliseconds,
        );
        final lineDelay = Duration(
          milliseconds:
              (level - 1) * AppMotion.mapOpenLevelStep.inMilliseconds +
              AppMotion.mapOpenLineDelay.inMilliseconds,
        );
        enters[node.id] = _MapEnterSpec(
          parentId: parentOf[node.id],
          isNote: false,
          delay: nodeDelay,
          duration: AppMotion.mapOpenNode,
          lineDelay: lineDelay,
          lineDuration: AppMotion.mapOpenLine,
          fromScale: AppMotion.mapOpenFromScale,
          slideScale: AppMotion.mapOpenFromScale,
          slideDuration: AppMotion.mapOpenNode,
          verticalDrop: 0,
          drawLine: parentOf[node.id] != null,
          slideFromParent: false,
        );
      }
    }

    _plan = _MapMotion(
      moves: const {},
      moveDelay: Duration.zero,
      moveDuration: Duration.zero,
      enters: enters,
      exits: const {},
      exitDuration: Duration.zero,
      exitSlots: const [],
      reduced: reduced,
    );
    _motion
      ..duration = _plan!.total
      ..forward(from: 0);
  }

  /// Works out what moves between [old]'s map and the current one and starts
  /// it, interrupting any running timeline from its current positions.
  void _planMotion(
    MapCanvas old, {
    required String? movedByHand,
    Map<String, Offset>? droppedFrom,
    required Map<String, Size> oldSizes,
    required Map<String, MapTextMetrics> oldMetrics,
  }) {
    final before = old.graph;
    final after = widget.graph;
    if (identical(before, after)) return;
    if (before.map.id != after.map.id) {
      _stopMotion();
      _openedMapId = null;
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
        droppedFrom?[node.id] ?? shown[node.id] ?? Offset(node.x, node.y);

    final moves = <String, Offset>{};
    for (final entry in newLive.entries) {
      final was = oldLive[entry.key];
      if (was == null || entry.key == movedByHand) continue;
      final from = shownOf(was);
      if ((from - Offset(entry.value.x, entry.value.y)).distance > 0.5) {
        moves[entry.key] = from;
      }
    }

    final kind = widget.changeKind;
    final layoutChanged =
        kind == MapChangeKind.arrange ||
        before.map.settings.layout != after.map.settings.layout;
    final spacingChanged =
        kind == MapChangeKind.spacing ||
        before.map.settings.spacing != after.map.settings.spacing;

    final glide =
        !reduced &&
        moves.isNotEmpty &&
        (droppedFrom != null ||
            moves.length > 1 ||
            added.isNotEmpty ||
            removed.isNotEmpty ||
            layoutChanged ||
            spacingChanged);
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

    final fromSync = kind == MapChangeKind.sync;
    final fromUndoRedo =
        kind == MapChangeKind.undo || kind == MapChangeKind.redo;
    final fromDelete = kind == MapChangeKind.delete;

    final enters = <String, _MapEnterSpec>{};
    for (final id in added) {
      final node = newLive[id]!;
      final parentId = parentOf(after, id, newLive);
      final isNote = node.kind == MindMapNodeKind.note;
      if (fromSync) {
        enters[id] = _MapEnterSpec(
          parentId: parentId,
          isNote: isNote,
          delay: Duration.zero,
          duration: AppMotion.mapReducedFade,
          lineDelay: Duration.zero,
          lineDuration: Duration.zero,
          fromScale: 1.0,
          slideScale: 1.0,
          slideDuration: Duration.zero,
          verticalDrop: 0,
          drawLine: false,
          slideFromParent: false,
        );
      } else if (fromUndoRedo) {
        enters[id] = _MapEnterSpec(
          parentId: parentId,
          isNote: isNote,
          delay: Duration.zero,
          duration: AppMotion.mapUndoRestore,
          lineDelay: Duration.zero,
          lineDuration: AppMotion.mapUndoRestore,
          fromScale: AppMotion.mapDeleteToScale,
          slideScale: AppMotion.mapDeleteToScale,
          slideDuration: AppMotion.mapUndoRestore,
          verticalDrop: 0,
          drawLine: !isNote && parentId != null,
          slideFromParent: true,
        );
      } else if (isNote) {
        enters[id] = _MapEnterSpec(
          parentId: parentId,
          isNote: true,
          delay: Duration.zero,
          duration: AppMotion.mapAddNote,
          lineDelay: Duration.zero,
          lineDuration: Duration.zero,
          fromScale: AppMotion.mapNoteFromScale,
          slideScale: AppMotion.mapNoteFromScale,
          slideDuration: AppMotion.mapAddSlide,
          verticalDrop: AppMotion.mapNoteDropDistance,
          drawLine: false,
          slideFromParent: false,
        );
      } else {
        enters[id] = _MapEnterSpec(
          parentId: parentId,
          isNote: false,
          delay: AppMotion.mapAddIdeaDelay,
          duration: AppMotion.mapAddIdea,
          lineDelay: Duration.zero,
          lineDuration: AppMotion.mapAddLine,
          fromScale: AppMotion.mapAddFromScale,
          slideScale: AppMotion.mapAddSlideFromScale,
          slideDuration: AppMotion.mapAddSlide,
          verticalDrop: 0,
          drawLine: parentId != null,
          slideFromParent: true,
        );
      }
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

    final Duration moveDelay;
    final Duration moveDuration;
    if (fromDelete && !reduced && exits.isNotEmpty) {
      moveDelay = AppMotion.mapDeleteFold;
      moveDuration = AppMotion.mapDeleteCloseGap;
    } else if (droppedFrom != null) {
      moveDelay = Duration.zero;
      moveDuration = AppMotion.mapDragSettle;
    } else if (layoutChanged) {
      moveDelay = Duration.zero;
      moveDuration = AppMotion.mapArrangeMove;
    } else if (spacingChanged) {
      moveDelay = Duration.zero;
      moveDuration = AppMotion.mapSpacingMove;
    } else if (added.isNotEmpty && !fromSync && !fromUndoRedo) {
      moveDelay = Duration.zero;
      moveDuration = AppMotion.mapAddSlide;
    } else {
      moveDelay = Duration.zero;
      moveDuration = AppMotion.mapUndoRestore;
    }

    _plan = _MapMotion(
      moves: moves,
      moveDelay: moveDelay,
      moveDuration: moveDuration,
      enters: enters,
      exits: exits,
      exitDuration: AppMotion.mapDeleteFold,
      exitSlots: exitSlots,
      reduced: reduced,
      quietExits: fromSync,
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
