part of 'map_canvas.dart';

/// Taps and drags of ideas, with the drop rules.
extension _MapCanvasGestures on _MapCanvasState {
  void _clearDrag() {
    _draggingId = null;
    _dragLifted = false;
    _dragSubtree = const {};
    _dragDelta = Offset.zero;
    _dropTarget = null;
    _dropTargetId = null;
    _verdict = MapDropVerdict.none;
  }

  Set<String> _subtreeWithNotes(MapGraph graph, String rootId) {
    final children = <String, List<String>>{};
    for (final slot in graph.parentSlots) {
      if (!slot.isDeleted) {
        (children[slot.parentNodeId] ??= []).add(slot.childNodeId);
      }
    }
    final result = <String>{rootId};
    final queue = <String>[rootId];
    while (queue.isNotEmpty) {
      final current = queue.removeLast();
      for (final child in children[current] ?? const <String>[]) {
        if (result.add(child)) queue.add(child);
      }
    }
    return result;
  }

  void _tap(MindMapNode node) {
    _focus.requestFocus();
    if (_lastTapId == node.id && node.id != widget.renamingId) {
      _doubleTapTimer?.cancel();
      _lastTapId = null;
      widget.onRename(node.id);
      return;
    }
    _lastTapId = node.id;
    _doubleTapTimer?.cancel();
    _doubleTapTimer = Timer(AppMotion.doubleTap, () => _lastTapId = null);
    widget.onSelect(node.id);
  }

  void _dragStart(MindMapNode node, DragStartDetails details) {
    _snap.stop();
    _focus.requestFocus();
    widget.onSelect(node.id);
    _update(() {
      _draggingId = node.id;
      _dragLifted = false;
      _pressedId = null;
      _dragSubtree = _subtreeWithNotes(widget.graph, node.id);
      _dragDelta = Offset.zero;
      _dropTarget = null;
      _dropTargetId = null;
      _verdict = MapDropVerdict.none;
      _pointer = _scene.rectOf(node).topLeft + details.localPosition;
    });
  }

  void _dragUpdate(MindMapNode node, DragUpdateDetails details) {
    // Already in the canvas's own space: the gesture sits inside the zoom.
    final change = details.delta;
    final nextDelta = _dragDelta + change;
    final liftedNow =
        !_dragLifted && nextDelta.distance > AppMotion.mapDragThreshold;
    if (liftedNow) {
      unawaited(HapticFeedback.selectionClick());
    }
    final pointer = _pointer + change;
    final target = _scene.hit(
      pointer,
      except: node.id,
      slop: AppMapSizes.dropSlop,
    );
    final verdict = MapDropRules.evaluate(
      widget.graph,
      draggedId: node.id,
      targetId: target?.id,
      canHold: widget.rules?.canHold,
    );
    _update(() {
      _pointer = pointer;
      _dragDelta = nextDelta;
      if (liftedNow) _dragLifted = true;
      _dropTargetId = verdict == MapDropVerdict.none ? null : target?.id;
      _verdict = verdict;
    });
  }

  Future<void> _dragEnd(MindMapNode node) async {
    final delta = _dragDelta;
    final verdict = _verdict;
    final targetId = _dropTargetId;
    if (verdict == MapDropVerdict.valid && targetId != null) {
      unawaited(HapticFeedback.lightImpact());
      final live = {
        for (final n in widget.graph.nodes)
          if (!n.isDeleted && _dragSubtree.contains(n.id))
            n.id: Offset(n.x, n.y) + delta,
      };
      _droppedFrom = live;
      _update(_clearDrag);
      widget.onReparent(node.id, targetId);
      return;
    }
    if (delta.distanceSquared <= 1) {
      _update(_clearDrag);
      return;
    }
    final settings = widget.graph.map.settings;
    // Refused drop or auto-arrange empty drop glides smoothly back (240 ms).
    if (verdict != MapDropVerdict.none ||
        (settings.autoArrange && settings.layout != MapLayout.freeform)) {
      if (AppMotion.reduced(context)) {
        _update(_clearDrag);
        return;
      }
      _update(() => _dropTargetId = null);
      _snapFrom = delta;
      unawaited(_snap.forward(from: 0));
      return;
    }
    _dropTarget = Offset(node.x + delta.dx, node.y + delta.dy);
    try {
      await widget.onMove(node.id, _dropTarget!.dx, _dropTarget!.dy);
    } finally {
      if (mounted && _draggingId == node.id && _dropTarget != null) {
        _update(_clearDrag);
      }
    }
  }

  void _onSnapTick() {
    if (!mounted || _draggingId == null) return;
    final share = AppMotion.standard.transform(_snap.value);
    _update(() {
      _dragDelta = _snapFrom * (1 - share);
      if (_snap.isCompleted) _clearDrag();
    });
  }
}
