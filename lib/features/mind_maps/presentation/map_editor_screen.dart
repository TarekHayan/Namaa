import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/widgets/app_back_link.dart';
import 'package:namma_project/app/widgets/app_conflicts.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';

import '../application/map_placement.dart';
import '../application/map_sync_service.dart';
import '../domain/map_graph_rules.dart';
import '../domain/map_layout.dart';
import '../domain/map_node_sizing.dart';
import '../domain/mind_map_node.dart';
import 'canvas/map_canvas.dart';
import 'canvas/map_node_metrics.dart';
import 'canvas/map_node_view.dart';
import 'map_editor_cubit.dart';
import 'map_editor_state.dart';
import 'map_labels.dart';
import 'mind_maps_strings.dart';
import 'sheets/map_appearance_sheet.dart';
import 'sheets/map_idea_sheet.dart';
import 'widgets/map_arrange_menu.dart';
import 'widgets/map_editor_parts.dart';
import 'widgets/map_floating_toolbar.dart';
import 'widgets/map_quick_add.dart';
import 'widgets/map_selection_bar.dart';
import 'widgets/map_sheet.dart';
import 'widgets/map_top_bar.dart';

export 'canvas/map_canvas.dart'
    show kMindMapCanvasKey, kMindMapEdgesKey, kMindMapPlaceholderKey;
export 'sheets/map_appearance_sheet.dart';
export 'sheets/map_idea_sheet.dart';
export 'sheets/map_idea_sheet_parts.dart';
export 'widgets/map_arrange_menu.dart'
    show kMindMapArrangeMenuKey, kMindMapMenuAppearanceKey;
export 'widgets/map_editor_parts.dart';
export 'widgets/map_floating_toolbar.dart';
export 'widgets/map_quick_add.dart'
    show
        kMindMapNodeTitleFieldKey,
        kMindMapQuickAddSubmitKey,
        kMindMapQuickAddDockKey,
        kMindMapQuickAddCardKey;
export 'widgets/map_selection_bar.dart';
export 'widgets/map_top_bar.dart';

const Key kMindMapEditorKey = Key('mind_map_editor');
const Key kMindMapSyncFailedBannerKey = Key('mind_map_sync_failed_banner');
const Key kMindMapConflictBannerKey = Key('mind_map_conflict_banner');
const Key kMindMapConflictViewKey = Key('mind_map_conflict_view');
const Key kMindMapConflictsPageKey = Key('mind_map_conflicts_page');
const Key kMindMapConflictsBackKey = Key('mind_map_conflicts_back');
const Key kMindMapIdeaPanelKey = Key('mind_map_idea_panel');
const Key kMindMapArrangeBarrierKey = Key('mind_map_arrange_barrier');

/// The map editor, full screen: one top bar, the canvas, the phone's
/// selection bar or the wide screens' floating toolbar, and the sheets. It
/// reads and changes the map only through [cubit]. [onBack] returns to the
/// library; [onSubmitMap] saves the map's title and description (the title
/// opens the map sheet).
class MapEditorScreen extends StatefulWidget {
  const MapEditorScreen({
    super.key,
    required this.cubit,
    required this.stringsResolver,
    this.onBack,
    this.onSubmitMap,
    this.ownsCubit = true,
  });

  final MapEditorCubit cubit;
  final MindMapsStringsResolver stringsResolver;
  final VoidCallback? onBack;
  final Future<bool> Function(String title, String description)? onSubmitMap;
  final bool ownsCubit;

  @override
  State<MapEditorScreen> createState() => _MapEditorScreenState();
}

class _MapEditorScreenState extends State<MapEditorScreen> {
  final MapCanvasController _canvas = MapCanvasController();
  MapQuickAdd? _quick;
  String? _renamingId;
  final TextEditingController _renameText = TextEditingController();
  final FocusNode _renameFocus = FocusNode(debugLabel: 'Mind map rename');
  String? _renameError;
  String? _linkSource;
  String? _highlightLink;
  String? _highlightNode;
  Timer? _highlightTimer;
  bool _arrangeOpen = false;
  bool _confirmDelete = false;
  bool _showConflicts = false;
  bool _syncingVisible = false;
  Timer? _syncingTimer;
  bool _panelOpen = false;
  String? _panelNodeId;
  int _panelRevision = 0;
  AppSheetController _panelHandle = AppSheetController();
  AppFailure? _toastedFailure;

  MindMapsStrings get _s => widget.stringsResolver(context);
  MapEditorCubit get _cubit => widget.cubit;

  MapEditorReady? get _ready {
    final state = _cubit.state;
    return state is MapEditorReady ? state : null;
  }

  bool get _rtl => Directionality.of(context) == TextDirection.rtl;

  @override
  void initState() {
    super.initState();
    _renameFocus.addListener(_onRenameFocus);
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _syncingTimer?.cancel();
    _quick?.dispose();
    _renameText.dispose();
    _renameFocus.dispose();
    if (widget.ownsCubit) unawaited(_cubit.close());
    super.dispose();
  }

  MindMapNode? _node(String? id) {
    final ready = _ready;
    if (ready == null || id == null) return null;
    for (final node in ready.graph.nodes) {
      if (node.id == id && !node.isDeleted) return node;
    }
    return null;
  }

  String get _centralId => _ready!.graph.map.centralNodeId;

  // Selection -----------------------------------------------------------------

  void _select(String? id) {
    final ready = _ready;
    if (ready == null) return;
    final source = _linkSource;
    if (source != null) {
      _linkTo(source, id, ready);
      return;
    }
    if (_renamingId != null && _renamingId != id) _stopRename();
    final quick = _quick;
    if (quick != null && id != quick.parentId) _closeQuick();
    if (_panelOpen && id != null && id != _panelNodeId) {
      if (_panelHandle.isDirty) {
        _panelHandle.requestClose();
        return;
      }
      setState(() {
        _panelNodeId = id;
        _panelRevision++;
        _panelHandle = AppSheetController();
      });
    }
    setState(() => _confirmDelete = false);
    _cubit.select(id);
  }

  void _linkTo(String source, String? id, MapEditorReady ready) {
    if (id == null || id == source) return;
    final rules = MapGraphRules(ready.graph);
    final existing = rules.sideLink(source, id);
    if (existing != null) {
      _flash(link: existing.id, node: id);
      return;
    }
    if (!rules.canSideLink(source, id)) {
      _flash(node: id);
      return;
    }
    setState(() => _linkSource = null);
    unawaited(_cubit.setSideLink(source, id, true));
  }

  /// Shows an existing link, or the idea it joins, for a moment.
  void _flash({String? link, String? node}) {
    _highlightTimer?.cancel();
    setState(() {
      _highlightLink = link;
      _highlightNode = node;
    });
    _highlightTimer = Timer(AppMotion.coverFade * 4, () {
      if (mounted) {
        setState(() {
          _highlightLink = null;
          _highlightNode = null;
        });
      }
    });
  }

  // Adding --------------------------------------------------------------------

  void _startQuick(String parentId) {
    final parent = _node(parentId);
    if (parent == null) return;
    _closeQuick(notify: false);
    _stopRename();
    final quick = MapQuickAdd(
      parentId: parentId,
      parentTitle: parent.title,
      underCentral: parentId == _centralId,
    );
    setState(() {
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
    if (notify && mounted) setState(() {});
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
    final size = placeholderSize(settings.defaultNode.nodeSize);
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

  bool _adding = false;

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
    quick.focusNode.requestFocus();
    setState(() {});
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

  // Renaming ------------------------------------------------------------------

  void _startRename(String id) {
    final node = _node(id);
    if (node == null) return;
    _closeQuick(notify: false);
    setState(() {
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
    if (mounted) setState(() {});
  }

  void _onRenameFocus() {}

  Future<void> _submitRename() async {
    final id = _renamingId;
    if (id == null) return;
    final title = _renameText.text.trim();
    if (title.isEmpty) {
      setState(() => _renameError = _s.ideaTitleRequired);
      return;
    }
    final node = _node(id);
    _stopRename();
    if (node != null && node.title != title) {
      await _cubit.editNode(nodeId: id, title: title);
    }
  }

  // Idea actions ----------------------------------------------------------------

  Future<void> _statusTap(MindMapNode node) async {
    final ready = _ready;
    if (ready == null || ready.busy) return;
    final toast = AppToast.of(context);
    final strings = _s;
    if (node.taskId != null) {
      final linked = ready.linkedTasks[node.taskId];
      if (linked == null || !linked.available) return;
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

  Future<void> _nudge(String id, double dx, double dy) async {
    final node = _node(id);
    if (node == null) return;
    await _cubit.editNode(nodeId: id, x: node.x + dx, y: node.y + dy);
  }

  void _enterLink(String sourceId) {
    _closeQuick(notify: false);
    _stopRename();
    setState(() {
      _linkSource = sourceId;
      _confirmDelete = false;
    });
    _cubit.select(sourceId);
  }

  Future<void> _deleteSelected() async {
    final id = _ready?.selectedId;
    setState(() => _confirmDelete = false);
    if (id == null || id == _centralId) return;
    await _cubit.deleteNode(id);
  }

  void _onAction(MapIdeaAction action) {
    switch (action) {
      case MapIdeaAction.addSibling:
        _addSibling();
      case MapIdeaAction.delete:
        setState(() => _confirmDelete = true);
    }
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
          setState(() => _confirmDelete = true);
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
      setState(() => _linkSource = null);
    } else if (_arrangeOpen) {
      setState(() => _arrangeOpen = false);
    } else if (_confirmDelete) {
      setState(() => _confirmDelete = false);
    } else {
      _cubit.select(null);
    }
  }

  // Sheets ----------------------------------------------------------------------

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
      setState(() {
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
      ),
    );
  }

  void _closePanel() {
    if (!mounted) return;
    setState(() => _panelOpen = false);
  }

  Future<void> _openAppearance() async {
    final ready = _ready;
    if (ready == null) return;
    setState(() => _arrangeOpen = false);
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

  // State reactions ---------------------------------------------------------------

  void _onState(BuildContext context, MapEditorState state) {
    if (state is! MapEditorReady) return;
    final failure = state.failure;
    if (failure != null && !identical(failure, _toastedFailure)) {
      _toastedFailure = failure;
      AppToast.of(context).show(_s.saveFailed, icon: AppIcons.alert);
    }
    if (state.syncStatus == MapSyncStatus.synchronizing) {
      _syncingTimer ??= Timer(AppMotion.syncNoteDelay, () {
        if (mounted) setState(() => _syncingVisible = true);
      });
    } else {
      _syncingTimer?.cancel();
      _syncingTimer = null;
      if (_syncingVisible) setState(() => _syncingVisible = false);
    }
  }

  Future<bool> _onBack() async {
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    if (_showConflicts) {
      setState(() => _showConflicts = false);
      return true;
    }
    if (_quick != null ||
        _renamingId != null ||
        _linkSource != null ||
        _arrangeOpen ||
        _confirmDelete) {
      _escape();
      return true;
    }
    if (_panelOpen) {
      _panelHandle.requestClose();
      return true;
    }
    return false;
  }

  // Building ----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final page = BlocConsumer<MapEditorCubit, MapEditorState>(
      bloc: _cubit,
      listener: _onState,
      builder: (context, state) {
        final strings = _s;
        final colors = AppColors.of(context);
        return switch (state) {
          MapEditorLoading() => _plain(
            colors,
            strings,
            MapEditorSkeleton(label: strings.loading),
          ),
          MapEditorUnavailable() => _plain(
            colors,
            strings,
            MapEditorGone(strings: strings, onBack: _back),
          ),
          MapEditorReady() =>
            _showConflicts
                ? _conflicts(state, strings)
                : _editor(context, state, strings, colors),
        };
      },
    );
    if (Router.maybeOf(context) == null) return page;
    return BackButtonListener(onBackButtonPressed: _onBack, child: page);
  }

  void _back() => widget.onBack?.call();

  Widget _plain(AppColors colors, MindMapsStrings strings, Widget body) =>
      Scaffold(
        key: kMindMapEditorKey,
        backgroundColor: colors.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppBackLink(label: strings.allMaps, onTap: _back),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      );

  Widget _conflicts(MapEditorReady state, MindMapsStrings strings) =>
      AppConflictsPage(
        pageKey: kMindMapConflictsPageKey,
        backKey: kMindMapConflictsBackKey,
        title: strings.conflictsTitle,
        backLabel: strings.conflictsBackEditor,
        footer: strings.conflictsFooter,
        onBack: () => setState(() => _showConflicts = false),
        entries: [
          for (final conflict in state.conflicts)
            AppConflictEntryCard(
              titleKey: ValueKey<String>('map-conflict-${conflict.id}'),
              title: state.graph.map.title,
              active: AppConflictVersionCard(
                label: strings.conflictActive,
                activeVersion: true,
                child: Text(conflict.activeLabel),
              ),
              saved: AppConflictVersionCard(
                label: strings.conflictSaved,
                activeVersion: false,
                child: Text(conflict.retainedLabel),
              ),
            ),
        ],
      );

  Widget _editor(
    BuildContext context,
    MapEditorReady state,
    MindMapsStrings strings,
    AppColors colors,
  ) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= AppLayout.wideBreakpoint;
    final panelMode = width >= AppLayout.sideBarBreakpoint;
    final graph = state.graph;
    final settings = graph.map.settings;
    final selected = state.selectedId;
    final central = selected != null && selected == graph.map.centralNodeId;
    final addLabel = selected == null || central
        ? strings.addMainIdea
        : strings.addBranch;
    final summary = state.summary;
    final quick = _quick;
    final slot = quick == null ? null : _quickSlot();
    final renaming = _renamingId == null
        ? null
        : MapNodeRename(
            controller: _renameText,
            focusNode: _renameFocus,
            onSubmit: _submitRename,
            onCancel: _stopRename,
            label: strings.renameLabel,
            error: _renameError,
          );
    final banners = <Widget>[
      if (state.conflicts.isNotEmpty)
        KeyedSubtree(
          key: kMindMapConflictBannerKey,
          child: AppBanner(
            message: strings.editorConflictNotice,
            icon: AppIcons.alert,
            actionLabel: strings.conflictView,
            actionKey: kMindMapConflictViewKey,
            onAction: () => setState(() => _showConflicts = true),
          ),
        ),
      if (state.syncStatus == MapSyncStatus.failed)
        KeyedSubtree(
          key: kMindMapSyncFailedBannerKey,
          child: AppBanner(message: strings.syncFailed, icon: AppIcons.offline),
        ),
    ];
    final linkSource = _node(_linkSource);

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MapTopBar(
          strings: strings,
          wide: wide,
          title: graph.map.title,
          progressText: strings.progressLine(
            summary.completedCount,
            summary.nodeCount,
            summary.progressPercent,
          ),
          progress: summary.progressPercent / 100,
          syncing: _syncingVisible,
          canUndo: state.canUndo,
          canRedo: state.canRedo,
          arrangeName: strings.layoutName(settings.layout),
          arrangeOpen: _arrangeOpen,
          onBack: _back,
          onTitle: _openMapSheet,
          onUndo: state.canUndo && !state.busy
              ? () => unawaited(_cubit.undo())
              : null,
          onRedo: state.canRedo && !state.busy
              ? () => unawaited(_cubit.redo())
              : null,
          onArrange: () => setState(() => _arrangeOpen = !_arrangeOpen),
          onAppearance: _openAppearance,
        ),
        for (final banner in banners)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s3,
              AppSpacing.s2,
              AppSpacing.s3,
              0,
            ),
            child: banner,
          ),
        Expanded(
          child: MapCanvas(
            controller: _canvas,
            graph: graph,
            strings: strings,
            selectedId: selected,
            linkedTasks: state.linkedTasks,
            highlightedLink: _highlightLink,
            highlightedNode: _highlightNode,
            rename: renaming,
            renamingId: _renamingId,
            placeholder: quick == null || slot == null
                ? null
                : (parentId: quick.parentId, position: Offset(slot.x, slot.y)),
            onSelect: _select,
            onMove: (id, x, y) => _cubit.editNode(nodeId: id, x: x, y: y),
            onReparent: (id, parentId) =>
                unawaited(_cubit.setParent(id, parentId)),
            onStatusTap: (node) => unawaited(_statusTap(node)),
            onRename: _startRename,
            onCommand: _onCommand,
            onNudge: (id, dx, dy) => unawaited(_nudge(id, dx, dy)),
            overlayBuilder: (context, geometry) => _overlay(
              context,
              geometry,
              state,
              strings,
              wide: wide,
              panel: panelMode && _panelOpen,
              addLabel: addLabel,
              central: central,
              slot: slot,
              linkTitle: linkSource?.title,
            ),
          ),
        ),
        if (!wide && quick != null)
          MapQuickAddDock(
            strings: strings,
            quick: quick,
            onKind: (kind) => setState(() => quick.kind = kind),
            onSubmit: () => unawaited(_submitQuick()),
            onClose: _closeQuick,
          )
        else if (!wide)
          MapSelectionBar(
            strings: strings,
            hasSelection: selected != null,
            central: central,
            addLabel: addLabel,
            confirmingDelete: _confirmDelete,
            onAdd: _addFromSelection,
            onEdit: () => unawaited(_openSheet(selected!)),
            onLink: () => _enterLink(selected!),
            onAction: _onAction,
            onConfirmDelete: () => unawaited(_deleteSelected()),
            onCancelDelete: () => setState(() => _confirmDelete = false),
          ),
      ],
    );
    final menuTop = wide ? AppMapSizes.topBarWide : AppMapSizes.topBarPhone;
    return Scaffold(
      key: kMindMapEditorKey,
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: column),
                if (panelMode && _panelOpen && _panelNodeId != null)
                  Container(
                    key: kMindMapIdeaPanelKey,
                    width: AppLayout.sidePanelWidth,
                    decoration: BoxDecoration(
                      color: colors.surface,
                      border: BorderDirectional(
                        start: BorderSide(color: colors.border),
                      ),
                    ),
                    child: MapIdeaSheet(
                      key: ValueKey<String>('$_panelRevision-$_panelNodeId'),
                      cubit: _cubit,
                      strings: strings,
                      nodeId: _panelNodeId!,
                      placement: AppSheetPlacement.panel,
                      handle: _panelHandle,
                      onClose: _closePanel,
                      onAddLink: (source) {
                        _closePanel();
                        _enterLink(source);
                      },
                    ),
                  ),
              ],
            ),
            if (_arrangeOpen) ...[
              Positioned.fill(
                child: GestureDetector(
                  key: kMindMapArrangeBarrierKey,
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _arrangeOpen = false),
                ),
              ),
              PositionedDirectional(
                top: menuTop - AppSpacing.s1,
                end: wide ? AppMapSizes.arrangeMenuEnd : AppSpacing.s2,
                child: MapArrangeMenu(
                  strings: strings,
                  current: settings.layout,
                  phone: !wide,
                  onSelect: (layout) {
                    setState(() => _arrangeOpen = false);
                    unawaited(
                      _cubit.applyLayout(layout, rtl: _rtl, sizeOf: _sizeOf),
                    );
                  },
                  onAppearance: _openAppearance,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _overlay(
    BuildContext context,
    MapCanvasGeometry geometry,
    MapEditorReady state,
    MindMapsStrings strings, {
    required bool wide,
    required bool panel,
    required String addLabel,
    required bool central,
    required MapPoint? slot,
    required String? linkTitle,
  }) {
    final selected = state.selectedId;
    final anchor = selected == null ? null : geometry.rectOf(selected);
    final quick = _quick;
    final onlyCentral =
        state.graph.nodes.where((node) => !node.isDeleted).length == 1;
    final centralRect = geometry.rectOf(state.graph.map.centralNodeId);
    final showToolbar =
        wide &&
        anchor != null &&
        quick == null &&
        _renamingId == null &&
        _linkSource == null &&
        !panel;
    return Stack(
      children: [
        if (linkTitle != null)
          Positioned(
            top: AppSpacing.s3,
            left: AppSpacing.s3,
            right: AppSpacing.s3,
            child: MapLinkHint(
              strings: strings,
              title: linkTitle,
              onCancel: () => setState(() => _linkSource = null),
            ),
          ),
        if (onlyCentral && centralRect != null && quick == null)
          Positioned(
            left: 0,
            right: 0,
            top: centralRect.bottom + AppSpacing.s4,
            child: Center(
              child: MapCentralHint(
                text: wide
                    ? strings.centralHintDesktop
                    : strings.centralHintPhone,
              ),
            ),
          ),
        if (showToolbar) ...[
          MapFloatingToolbar(
            strings: strings,
            anchor: anchor,
            addLabel: addLabel,
            central: central,
            confirmingDelete: _confirmDelete,
            onAdd: _addFromSelection,
            onEdit: () => unawaited(_openSheet(selected!)),
            onLink: () => _enterLink(selected!),
            onAction: _onAction,
            onConfirmDelete: () => unawaited(_deleteSelected()),
            onCancelDelete: () => setState(() => _confirmDelete = false),
          ),
          if (!_confirmDelete)
            MapAddHandle(
              anchor: anchor,
              label: addLabel,
              onTap: _addFromSelection,
            ),
        ],
        if (wide && quick != null && slot != null)
          MapQuickAddCard(
            strings: strings,
            quick: quick,
            anchor: geometry.viewportOf(Offset(slot.x, slot.y)),
            onKind: (kind) => setState(() => quick.kind = kind),
            onSubmit: () => unawaited(_submitQuick()),
            onClose: _closeQuick,
          ),
        PositionedDirectional(
          bottom: AppSpacing.s3,
          end: AppSpacing.s3,
          child: MapViewControls(
            strings: strings,
            wide: wide,
            onZoomIn: _canvas.zoomIn,
            onZoomOut: _canvas.zoomOut,
            onFit: _canvas.fit,
          ),
        ),
      ],
    );
  }
}
