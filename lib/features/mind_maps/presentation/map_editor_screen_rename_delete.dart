part of 'map_editor_screen.dart';

/// Renaming an idea in place and deleting the selected idea.
extension _MapEditorRenameDelete on _MapEditorScreenState {
  void _startRename(String id) {
    final node = _node(id);
    if (node == null) return;
    _closeQuick(notify: false);
    _update(() {
      _renamingId = id;
      _renameError = null;
      _renameText.text = node.title;
      _renameText.selection = TextSelection(
        baseOffset: 0,
        extentOffset: node.title.length,
      );
    });
    _cubit.select(id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _renameFocus.requestFocus();
    });
  }

  void _stopRename() {
    if (_renamingId == null) return;
    _renamingId = null;
    _renameError = null;
    if (mounted) _update(() {});
  }

  Future<void> _submitRename() async {
    final id = _renamingId;
    if (id == null) return;
    final title = _renameText.text.trim();
    if (title.isEmpty) {
      _update(() => _renameError = _s.ideaTitleRequired);
      return;
    }
    final node = _node(id);
    _stopRename();
    if (node != null && node.title != title) {
      await _cubit.editNode(nodeId: id, title: title);
    }
  }

  Future<void> _deleteSelected({required bool withBelow}) async {
    final id = _ready?.selectedId;
    _update(() => _confirmDelete = false);
    if (id == null || id == _centralId) return;
    await _cubit.deleteNode(id, withBelow: withBelow);
  }
}
