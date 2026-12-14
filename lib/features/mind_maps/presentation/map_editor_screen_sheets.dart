part of 'map_editor_screen.dart';

/// Opening the idea panel, appearance and map sheets.
extension _MapEditorSheets on _MapEditorScreenState {
  Future<void> _openSheet(String id) async {
    if (_node(id) == null) return;
    _closeQuick(notify: false);
    _stopRename();
    final size = MediaQuery.sizeOf(context);
    if (size.width >= AppLayout.wideBreakpoint) {
      if (_panelOpen && _panelHandle.isDirty) {
        _panelHandle.requestClose();
        return;
      }
      _update(() {
        _arrangeOpen = false;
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
      heightFactor: AppMapSizes.phoneSheetMaxHeightFactor,
      sizeToContent: true,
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

  Future<void> _openArrange(bool wide) async {
    if (wide) {
      _update(() {
        _arrangeOpen = !_arrangeOpen;
        if (_arrangeOpen) _panelOpen = false;
      });
      return;
    }
    final strings = _s;
    final rtl = _rtl;
    _update(() => _arrangeOpen = true);
    try {
      await showAppSheetHost(
        context,
        heightFactor: AppMapSizes.phoneSheetMaxHeightFactor,
        sizeToContent: true,
        (placement, close) => MapArrangePanel(
          cubit: _cubit,
          strings: strings,
          rtl: rtl,
          sizeOf: _sizeOf,
          sheetPlacement: placement,
          onClose: close,
          onSpacingPreview: (double? spacing) {
            if (_spacingPreview != spacing && mounted) {
              _update(() => _spacingPreview = spacing);
            }
          },
          onLayoutApplied: _canvas.fit,
        ),
      );
    } finally {
      if (mounted) _update(() => _arrangeOpen = false);
    }
  }

  Future<void> _openMapSheet() async {
    final submit = widget.onSubmitMap;
    final ready = _ready;
    if (submit == null || ready == null) return;
    final strings = _s;
    await showAppSheetHost(
      context,
      heightFactor: AppMapSizes.phoneSheetMaxHeightFactor,
      sizeToContent: true,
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
