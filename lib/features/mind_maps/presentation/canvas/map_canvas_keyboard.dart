part of 'map_canvas.dart';

/// Keyboard handling while the canvas itself holds the focus.
extension _MapCanvasKeyboard on _MapCanvasState {
  bool get _noteSelected => widget.graph.nodes.any(
    (node) => node.id == widget.selectedId && node.kind == MindMapNodeKind.note,
  );

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    // Only the canvas itself reacts: a field inside an idea keeps its keys.
    if (!_focus.hasPrimaryFocus) return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final keyboard = HardwareKeyboard.instance;
    final command = keyboard.isControlPressed || keyboard.isMetaPressed;
    final shift = keyboard.isShiftPressed;
    final alt = keyboard.isAltPressed;
    final arrow = switch (key) {
      LogicalKeyboardKey.arrowLeft => MapArrow.left,
      LogicalKeyboardKey.arrowRight => MapArrow.right,
      LogicalKeyboardKey.arrowUp => MapArrow.up,
      LogicalKeyboardKey.arrowDown => MapArrow.down,
      _ => null,
    };
    final selected = widget.selectedId;
    if (arrow != null && !command) {
      if (alt) {
        if (selected != null) {
          final (dx, dy) = switch (arrow) {
            MapArrow.left => (-AppMapSizes.nudge, 0.0),
            MapArrow.right => (AppMapSizes.nudge, 0.0),
            MapArrow.up => (0.0, -AppMapSizes.nudge),
            MapArrow.down => (0.0, AppMapSizes.nudge),
          };
          widget.onNudge(selected, dx, dy);
        }
      } else if (selected == null) {
        _pan(switch (arrow) {
          MapArrow.left => const Offset(AppMapSizes.keyPan, 0),
          MapArrow.right => const Offset(-AppMapSizes.keyPan, 0),
          MapArrow.up => const Offset(0, AppMapSizes.keyPan),
          MapArrow.down => const Offset(0, -AppMapSizes.keyPan),
        });
      } else {
        final next = MapKeyboardNav.nearest(
          centers: {
            for (final n in _scene.nodes)
              n.id: MapPoint(
                _scene.center(n).dx - _scene.origin.dx,
                _scene.center(n).dy - _scene.origin.dy,
              ),
          },
          from: selected,
          arrow: arrow,
        );
        if (next != null) widget.onSelect(next);
      }
      return KeyEventResult.handled;
    }
    if (command) {
      if (key == LogicalKeyboardKey.keyZ) {
        widget.onCommand(shift ? MapKeyCommand.redo : MapKeyCommand.undo);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyY) {
        widget.onCommand(MapKeyCommand.redo);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    switch (key) {
      case LogicalKeyboardKey.equal:
      case LogicalKeyboardKey.add:
      case LogicalKeyboardKey.numpadAdd:
        _zoom(AppMapSizes.zoomStep);
      case LogicalKeyboardKey.minus:
      case LogicalKeyboardKey.numpadSubtract:
        _zoom(1 / AppMapSizes.zoomStep);
      case LogicalKeyboardKey.keyF:
        _fit();
      case LogicalKeyboardKey.keyC:
        _center();
      // A note takes no children, so Tab moves the focus on from it.
      case LogicalKeyboardKey.tab when !shift && !_noteSelected:
        widget.onCommand(MapKeyCommand.addChild);
      case LogicalKeyboardKey.enter:
      case LogicalKeyboardKey.numpadEnter:
        widget.onCommand(MapKeyCommand.addSibling);
      case LogicalKeyboardKey.f2:
        widget.onCommand(MapKeyCommand.rename);
      case LogicalKeyboardKey.space:
        widget.onCommand(MapKeyCommand.openSheet);
      case LogicalKeyboardKey.delete:
      case LogicalKeyboardKey.backspace:
        widget.onCommand(MapKeyCommand.delete);
      case LogicalKeyboardKey.escape:
        widget.onCommand(MapKeyCommand.escape);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }
}
