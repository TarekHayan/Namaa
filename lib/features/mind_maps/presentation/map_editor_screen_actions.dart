part of 'map_editor_screen.dart';

/// Idea actions: status taps, nudges, links, keyboard commands and escape.
extension _MapEditorActions on _MapEditorScreenState {
  Future<void> _statusTap(MindMapNode node) async {
    final ready = _ready;
    // A note is a reminder: it has no status.
    if (ready == null || ready.busy || node.kind == MindMapNodeKind.note) {
      return;
    }
    final toast = AppToast.of(context);
    final strings = _s;
    if (node.isLinked) {
      final linked = ready.linkedTasks[node.linkRef];
      // A group is done when the steps under it are: it is not ticked by hand.
      if (linked == null || !linked.available || linked.isGroup) return;
      if (linked.completed) {
        await _cubit.reopenLinkedTask(linked.id);
        return;
      }
      final done = await _cubit.completeLinkedTask(linked.id);
      if (done) {
        toast.show(
          strings.taskCompleted(linked.title ?? node.title),
          actionLabel: strings.undo,
          duration: AppMotion.undoToast,
          onAction: () => unawaited(_cubit.reopenLinkedTask(linked.id)),
        );
      }
      return;
    }
    final next = switch (node.status) {
      MindMapNodeStatus.notStarted => MindMapNodeStatus.inProgress,
      MindMapNodeStatus.inProgress => MindMapNodeStatus.completed,
      MindMapNodeStatus.completed => MindMapNodeStatus.notStarted,
    };
    await _cubit.editNode(nodeId: node.id, status: next);
  }

  /// «حوّلها لمهمة»: one Task from the map, linked both ways.
  Future<void> _turnIntoTask() async {
    final toast = AppToast.of(context);
    final strings = _s;
    final taskId = await _cubit.turnIntoTask();
    if (taskId != null) toast.show(strings.turnedIntoTask);
  }

  Future<void> _nudge(String id, double dx, double dy) async {
    final settings = _ready?.graph.map.settings;
    if (settings != null &&
        settings.autoArrange &&
        settings.layout != MapLayout.freeform) {
      return; // The map arranges itself: an idea does not move by hand.
    }
    _pendingNudges[id] = (_pendingNudges[id] ?? Offset.zero) + Offset(dx, dy);
    if (_nudging) return;
    _nudging = true;
    try {
      while (_pendingNudges.isNotEmpty && mounted) {
        final next = _pendingNudges.entries.first;
        _pendingNudges.remove(next.key);
        final node = _node(next.key);
        if (node == null) continue;
        final done = await _cubit.editNode(
          nodeId: next.key,
          x: node.x + next.value.dx,
          y: node.y + next.value.dy,
        );
        if (!done) _pendingNudges.clear();
      }
    } finally {
      _nudging = false;
      _pendingNudges.clear();
    }
  }

  void _enterLink(String sourceId) {
    _closeQuick(notify: false);
    _stopRename();
    _update(() {
      _linkSource = sourceId;
      _confirmDelete = false;
    });
    _cubit.select(sourceId);
  }

  void _onCommand(MapKeyCommand command) {
    final ready = _ready;
    if (ready == null) return;
    final selected = ready.selectedId;
    switch (command) {
      case MapKeyCommand.addChild:
        _addFromSelection();
      case MapKeyCommand.addSibling:
        _addSibling();
      case MapKeyCommand.rename:
        if (selected != null) _startRename(selected);
      case MapKeyCommand.openSheet:
        if (selected != null) unawaited(_openSheet(selected));
      case MapKeyCommand.delete:
        if (selected != null && selected != _centralId) {
          _update(() => _confirmDelete = true);
        }
      case MapKeyCommand.undo:
        unawaited(_cubit.undo());
      case MapKeyCommand.redo:
        unawaited(_cubit.redo());
      case MapKeyCommand.escape:
        _escape();
    }
  }

  void _escape() {
    if (_quick != null) {
      _closeQuick();
    } else if (_renamingId != null) {
      _stopRename();
    } else if (_linkSource != null) {
      _update(() => _linkSource = null);
    } else if (_arrangeOpen) {
      _update(() => _arrangeOpen = false);
    } else if (_confirmDelete) {
      _update(() => _confirmDelete = false);
    } else {
      _cubit.select(null);
    }
  }
}
