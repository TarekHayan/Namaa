part of 'map_canvas.dart';

/// Taps and drags of ideas, with the drop rules.
extension _MapCanvasGestures on _MapCanvasState {
  void _clearDrag() {
    _draggingId = null;
    _dragDelta = Offset.zero;
    _dropTarget = null;
    _dropTargetId = null;
    _verdict = MapDropVerdict.none;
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
      _dragDelta = Offset.zero;
      _dropTarget = null;
      _dropTargetId = null;
      _verdict = MapDropVerdict.none;
      _pointer = _scene.rectOf(node).topLeft + details.localPosition;
    });
  }

  void _dragUpdate(MindMapNode node, DragUpdateDetails details) {
    final change = details.delta / _scale;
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
      _dragDelta += change;
      _dropTargetId = verdict == MapDropVerdict.none ? null : target?.id;
      _verdict = verdict;
    });
  }

  Future<void> _dragEnd(MindMapNode node) async {
    final delta = _dragDelta;
    final verdict = _verdict;
    final targetId = _dropTargetId;
    if (verdict == MapDropVerdict.valid && targetId != null) {
      _update(_clearDrag);
      widget.onReparent(node.id, targetId);
      return;
    }
    if (verdict != MapDropVerdict.none || delta.distanceSquared <= 1) {
      _update(_clearDrag);
      return;
    }
    final settings = widget.graph.map.settings;
    if (settings.autoArrange && settings.layout != MapLayout.freeform) {
      // The map arranges itself: nothing is saved, the idea glides back.
      if (AppMotion.reduced(context)) {
        _update(_clearDrag);
        return;
      }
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
