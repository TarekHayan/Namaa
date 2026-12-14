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
import 'package:namma_project/app/widgets/app_side_panel_slot.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';

import '../application/map_placement.dart';
import '../application/map_sync_service.dart';
import '../domain/map_graph_rules.dart';
import '../domain/map_layout.dart';
import '../domain/map_node_sizing.dart';
import '../domain/mind_map.dart' show MapLayout;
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
import 'widgets/map_linked_strip.dart';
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
    show
        kMindMapArrangeMenuKey,
        kMindMapAutoArrangeKey,
        kMindMapMenuAppearanceKey,
        kMindMapMenuProjectKey;
export 'widgets/map_editor_parts.dart';
export 'widgets/map_floating_toolbar.dart';
export 'widgets/map_linked_strip.dart';
export 'widgets/map_quick_add.dart'
    show
        kMindMapNodeTitleFieldKey,
        kMindMapQuickAddSubmitKey,
        kMindMapQuickAddDockKey,
        kMindMapQuickAddCardKey;
export 'widgets/map_selection_bar.dart';
export 'widgets/map_top_bar.dart';

part 'map_editor_screen_actions.dart';
part 'map_editor_screen_quick_add.dart';
part 'map_editor_screen_rename_delete.dart';
part 'map_editor_screen_sheets.dart';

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
    this.onOpenProject,
    this.taskDetails,
    this.onOpenTask,
    this.returnsToProject = false,
  });

  final MapEditorCubit cubit;
  final MindMapsStringsResolver stringsResolver;
  final VoidCallback? onBack;
  final Future<bool> Function(String title, String description)? onSubmitMap;
  final bool ownsCubit;

  /// Shows the project entry of the menu and the linked strip's button; gets
  /// the id of the project to show (011 T052).
  final ValueChanged<String>? onOpenProject;

  /// The dates of a project task in its idea's sheet, and the task's own sheet.
  final MapTaskDetailsBuilder? taskDetails;
  final MapTaskOpener? onOpenTask;

  /// The map was opened from its project's page: Esc and device back go back
  /// there, as [onBack] does.
  final bool returnsToProject;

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

  /// `setState` for the part files' extensions (it is protected).
  void _update(VoidCallback fn) => setState(fn);

  @override
  void initState() {
    super.initState();
    // The map arranges itself after an add or a delete with the sizes drawn
    // here.
    _cubit.arrangeContext = () => (rtl: mounted && _rtl, sizeOf: _sizeOf);
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _syncingTimer?.cancel();
    _quick?.dispose();
    _renameText.dispose();
    _renameFocus.dispose();
    _cubit.arrangeContext = null;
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

  bool _adding = false;

  /// Moves from a held arrow key arrive faster than a write finishes: they
  /// are summed per idea and applied one after another from the latest
  /// position, so none is lost.
  final Map<String, Offset> _pendingNudges = {};
  bool _nudging = false;

  // State reactions ---------------------------------------------------------------

  void _onState(BuildContext context, MapEditorState state) {
    if (state is! MapEditorReady) return;
    final failure = state.failure;
    if (failure != null && !identical(failure, _toastedFailure)) {
      _toastedFailure = failure;
      AppToast.of(context).show(
        failure.messageKey == kLinkedRuleFailureKey
            ? _s.linkedRuleRefused
            : _s.saveFailed,
        icon: AppIcons.alert,
      );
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
    if (widget.returnsToProject) {
      _back();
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

  /// Whether an idea may be added under [id] (the central idea when null):
  /// not under a note, and on a map a project holds only under a branch.
  bool _canAddUnder(MapEditorReady state, String? id) {
    final node = _node(id);
    if (node?.kind == MindMapNodeKind.note) return false;
    final rules = state.rules;
    return rules == null || rules.canHold(id ?? state.graph.map.centralNodeId);
  }

  /// On a linked map, deleting an idea with ideas under it deletes them too,
  /// so the question says so with the number of tasks.
  bool _deletesBelow(MapEditorReady state, String? id) =>
      id != null && state.rules != null && state.rules!.below(id).isNotEmpty;

  String? _deleteTitle(MapEditorReady state, String? id) =>
      _deletesBelow(state, id) ? _s.deleteLinkedQuestion : null;

  String? _deleteBody(MapEditorReady state, String? id) =>
      _deletesBelow(state, id)
      ? _s.deleteLinkedBody(state.rules!.tasksBelow(id!))
      : null;

  void _openTask(String taskId) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onOpenTask?.call(context, _cubit.ownerId, taskId);
      });

  Future<void> _openProject() async {
    final open = widget.onOpenProject;
    if (open == null) return;
    final id = await _cubit.openProject();
    if (!mounted) return;
    if (id == null) {
      AppToast.of(context).show(_s.projectOpenFailed, icon: AppIcons.alert);
      return;
    }
    open(id);
  }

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
    // A note is a reminder: nothing is added under it.
    final canAdd = _canAddUnder(state, selected);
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
    final rules = state.rules;
    final banners = <Widget>[
      if (rules != null)
        MapLinkedStrip(
          key: kMindMapLinkedStripKey,
          message: strings.linkedStripProject(rules.projectName),
          actionLabel: widget.onOpenProject == null
              ? null
              : strings.openProject,
          onAction: widget.onOpenProject == null
              ? null
              : () => unawaited(_openProject()),
        ),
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
            rules: state.rules,
            highlightedLink: _highlightLink,
            highlightedNode: _highlightNode,
            rename: renaming,
            renamingId: _renamingId,
            placeholder:
                quick == null ||
                    slot == null ||
                    quick.kind == MindMapNodeKind.note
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
            canAdd: canAdd,
            addLabel: addLabel,
            confirmingDelete: _confirmDelete,
            deleteTitle: _deleteTitle(state, selected),
            deleteBody: _deleteBody(state, selected),
            onAdd: _addFromSelection,
            onEdit: () => unawaited(_openSheet(selected!)),
            onLink: () => _enterLink(selected!),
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
                AppSidePanelSlot(
                  open: panelMode && _panelOpen && _panelNodeId != null,
                  builder: (context) => Container(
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
                      taskDetails: widget.taskDetails,
                      onOpenTask: widget.onOpenTask == null ? null : _openTask,
                    ),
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
                  maxHeight:
                      MediaQuery.sizeOf(context).height -
                      menuTop -
                      AppSpacing.s4,
                  autoArrange: settings.autoArrange,
                  onAutoArrange: (value) =>
                      unawaited(_cubit.setAutoArrange(value)),
                  projectLabel: widget.onOpenProject == null
                      ? null
                      : state.rules != null
                      ? strings.openProject
                      : strings.convertToProject,
                  onProject: widget.onOpenProject == null
                      ? null
                      : () {
                          setState(() => _arrangeOpen = false);
                          unawaited(_openProject());
                        },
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
    required MapPoint? slot,
    required String? linkTitle,
  }) {
    final selected = state.selectedId;
    final canAdd = _canAddUnder(state, selected);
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
            canAdd: canAdd,
            addLabel: addLabel,
            confirmingDelete: _confirmDelete,
            deleteTitle: _deleteTitle(state, selected),
            deleteBody: _deleteBody(state, selected),
            onAdd: _addFromSelection,
            onEdit: () => unawaited(_openSheet(selected!)),
            onLink: () => _enterLink(selected!),
            onConfirmDelete: () => unawaited(_deleteSelected()),
            onCancelDelete: () => setState(() => _confirmDelete = false),
          ),
          if (!_confirmDelete && canAdd)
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
