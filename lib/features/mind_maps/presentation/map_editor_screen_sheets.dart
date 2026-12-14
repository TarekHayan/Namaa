part of 'map_editor_screen.dart';

/// Opening the idea panel, appearance and map sheets.
extension _MapEditorSheets on _MapEditorScreenState {
  Future<void> _openSheet(String id) async {
    if (_node(id) == null) return;
    _closeQuick(notify: false);
    _stopRename();
    final width = MediaQuery.sizeOf(context).width;
    if (width >= AppLayout.sideBarBreakpoint) {
      if (_panelOpen && _panelHandle.isDirty) {
        _panelHandle.requestClose();
        return;
      }
      _update(() {
        _panelOpen = true;
        _panelNodeId = id;
        _panelRevision++;
        _panelHandle = AppSheetController();
      });
      return;
    }
    final strings = _s;
    await showAppSheetHost(
      context,
      (placement, close) => MapIdeaSheet(
        cubit: _cubit,
        strings: strings,
        nodeId: id,
        placement: placement,
        onClose: close,
        onAddLink: (source) =>
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _enterLink(source);
            }),
        taskDetails: widget.taskDetails,
        onOpenTask: widget.onOpenTask == null ? null : _openTask,
      ),
    );
  }

  void _closePanel() {
    if (!mounted) return;
    _update(() => _panelOpen = false);
  }

  Future<void> _openAppearance() async {
    final ready = _ready;
    if (ready == null) return;
    _update(() => _arrangeOpen = false);
    final strings = _s;
    final rtl = _rtl;
    await showAppSheetHost(
      context,
      (placement, close) => MapAppearanceSheet(
        strings: strings,
        settings: ready.graph.map.settings,
        placement: placement,
        onClose: close,
        onSave: (settings) =>
            _cubit.saveSettings(settings, rtl: rtl, sizeOf: _sizeOf),
        onLineStyle: _cubit.setLineStyle,
      ),
    );
  }

  Future<void> _openMapSheet() async {
    final submit = widget.onSubmitMap;
    final ready = _ready;
    if (submit == null || ready == null) return;
    final strings = _s;
    await showAppSheetHost(
      context,
      (placement, close) => MapSheet(
        strings: strings,
        placement: placement,
        onClose: close,
        initialTitle: ready.graph.map.title,
        initialDescription: ready.graph.map.description,
        onSubmit: submit,
      ),
    );
  }
}
