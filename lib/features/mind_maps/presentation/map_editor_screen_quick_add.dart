part of 'map_editor_screen.dart';

/// Adding ideas: the quick-add field, its slot and the add shortcuts.
extension _MapEditorQuickAdd on _MapEditorScreenState {
  void _startQuick(String parentId) {
    final parent = _node(parentId);
    // A note is a reminder: nothing goes under it.
    if (parent == null || parent.kind == MindMapNodeKind.note) return;
    // On a map a project holds, ideas go only under a branch.
    final rules = _ready?.rules;
    if (rules != null && !rules.canHold(parentId)) return;
    _closeQuick(notify: false);
    _stopRename();
    final ready = _ready;
    final allowNote =
        ready == null || !MapGraphRules(ready.graph).hasNoteChild(parentId);
    final quick = MapQuickAdd(
      parentId: parentId,
      parentTitle: parent.title,
      underCentral: parentId == _centralId,
      allowNote: allowNote,
    );
    _update(() {
      _quick = quick;
      _confirmDelete = false;
      _arrangeOpen = false;
    });
    _cubit.select(parentId);
    final slot = _quickSlot();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The canvas usually holds the focus (a key opened the field), and
      // autofocus does not take it away.
      if (identical(_quick, quick)) quick.focusNode.requestFocus();
      if (slot != null) _canvas.ensureVisible(Offset(slot.x, slot.y));
    });
  }

  void _closeQuick({bool notify = true}) {
    final quick = _quick;
    if (quick == null) return;
    _quick = null;
    // The field is disposed after the frame that stops drawing it.
    WidgetsBinding.instance.addPostFrameCallback((_) => quick.dispose());
    if (notify && mounted) _update(() {});
  }

  /// The saved position of the next idea of the open quick add.
  MapPoint? _quickSlot() {
    final quick = _quick;
    final ready = _ready;
    if (quick == null || ready == null) return null;
    final sizes = _canvas.sizes;
    final boxes = <String, MapBox>{
      for (final node in ready.graph.nodes)
        if (!node.isDeleted && sizes.containsKey(node.id))
          node.id: MapBox(
            node.x,
            node.y,
            sizes[node.id]!.width,
            sizes[node.id]!.height,
          ),
    };
    if (!boxes.containsKey(quick.parentId)) return null;
    final settings = ready.graph.map.settings;
    final size = placeholderSizeForKind(quick.kind);
    return MapPlacement.childSlot(
      graph: ready.graph,
      boxes: boxes,
      parentId: quick.parentId,
      layout: settings.layout,
      spacing: settings.spacing,
      size: (width: size.width, height: size.height),
      rtl: _rtl,
    );
  }

  /// The size each idea is drawn at, so an arrangement is computed with the
  /// sizes the canvas shows (the pure estimate when the canvas has none yet).
  MapNodeBox _sizeOf(MindMapNode node, int level) {
    final size = _canvas.sizes[node.id];
    return size == null
        ? MapNodeSizing.estimate(node, level)
        : MapNodeBox(size.width, size.height);
  }

  Future<void> _submitQuick() async {
    final quick = _quick;
    // Enter can arrive twice (the key and the keyboard's «done»).
    if (quick == null || _adding) return;
    final title = quick.controller.text.trim();
    if (title.isEmpty) {
      _closeQuick();
      return;
    }
    final slot = _quickSlot() ?? const MapPoint(0, 0);
    unawaited(HapticFeedback.selectionClick());
    _adding = true;
    final added = await _cubit.addNode(
      kind: quick.kind,
      title: title,
      parentId: quick.parentId,
      x: slot.x,
      y: slot.y,
    );
    _adding = false;
    if (!mounted || _quick != quick || !added) return;
    quick.controller.clear();
    quick.added = true;
    if (quick.kind == MindMapNodeKind.note) {
      quick.allowNote = false;
      quick.kind = quick.positionalKind;
    }
    quick.focusNode.requestFocus();
    _update(() {});
  }

  void _addFromSelection() {
    final ready = _ready;
    if (ready == null) return;
    _startQuick(ready.selectedId ?? _centralId);
  }

  void _addSibling() {
    final ready = _ready;
    if (ready == null) return;
    final selected = ready.selectedId;
    if (selected == null || selected == _centralId) {
      _startQuick(_centralId);
      return;
    }
    final parent = MapGraphRules(ready.graph).parentSlot(selected);
    _startQuick(parent?.parentNodeId ?? _centralId);
  }
}
