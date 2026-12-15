import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_back_link.dart';
import 'package:namma_project/app/widgets/app_conflicts.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';

import '../application/map_graph_commands.dart' show copyMapNode, copyMindMap;
import '../application/map_placement.dart';
import '../application/map_repository.dart' show MapGraph;
import '../application/map_sound_port.dart';
import '../application/map_sync_service.dart';
import '../domain/map_graph_rules.dart';
import '../domain/map_layout.dart';
import '../domain/map_node_sizing.dart';
import '../domain/mind_map.dart' show MapLayout, MindMapSettings;
import '../domain/mind_map_node.dart';
import 'canvas/map_canvas.dart';
import 'canvas/map_node_metrics.dart';
import 'canvas/map_node_view.dart';
import 'map_editor_cubit.dart';
import 'map_editor_state.dart';
import 'map_labels.dart';
import 'mind_maps_strings.dart';
import 'sheets/map_idea_sheet.dart';
import 'widgets/map_arrange_panel.dart';
import 'widgets/map_editor_parts.dart';
import 'widgets/map_floating_toolbar.dart';
import 'widgets/map_linked_strip.dart';
import 'widgets/map_quick_add.dart';
import 'widgets/map_selection_bar.dart';
import 'widgets/map_sheet.dart';
import 'widgets/map_top_bar.dart';

export 'canvas/map_canvas.dart'
    show kMindMapCanvasKey, kMindMapEdgesKey, kMindMapPlaceholderKey;
export 'sheets/map_idea_sheet.dart';
export 'sheets/map_idea_sheet_parts.dart';
export 'widgets/map_arrange_panel.dart';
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
    this.sound,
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

  /// Plays the task completion sound immediately when a task is completed.
  final MapSoundPort? sound;

  @override
  State<MapEditorScreen> createState() => _MapEditorScreenState();
}

class _MapEditorScreenState extends State<MapEditorScreen> {
  final MapCanvasController _canvas = MapCanvasController();
  MapQuickAdd? _quick;
  String? _renamingId;
  final TextEditingController _renameText = TextEditingController();
  final FocusNode _renameFocus = FocusNode(debugLabel: 'Mind map rename');
  // Holds the editor's keys when nothing inside it has focus.
  final FocusNode _keysFocus = FocusNode(
    debugLabel: 'Mind map editor keys',
    skipTraversal: true,
  );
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
  double? _spacingPreview;
  MapGraph? _previewSource;
  double? _previewForSpacing;
  bool? _previewRtl;
  MapGraph? _previewResult;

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
    widget.sound?.prepare();
    // The map arranges itself after an add or a delete with the sizes drawn
    // here.
    _cubit.arrangeContext = () => (rtl: mounted && _rtl, sizeOf: _sizeOf);
  }

  @override
  void didUpdateWidget(MapEditorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.sound, widget.sound)) {
      widget.sound?.prepare();
    }
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    _syncingTimer?.cancel();
    _quick?.dispose();
    _renameText.dispose();
    _renameFocus.dispose();
    _keysFocus.dispose();
    _cubit.arrangeContext = null;
    _canvas.dispose();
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
    if (_panelOpen && id != _panelNodeId) {
      if (_panelHandle.isDirty) {
        _panelHandle.requestClose();
        return;
      }
      setState(() {
        if (id == null) {
          _panelOpen = false;
          _panelNodeId = null;
        } else {
          _panelNodeId = id;
          _panelRevision++;
          _panelHandle = AppSheetController();
        }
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
    // Esc closes the arrange menu even while focus is on a bar button,
    // outside the canvas's own keys.
    final keyed = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_arrangeOpen) _escape();
        },
      },
      child: Focus(focusNode: _keysFocus, child: page),
    );
    if (Router.maybeOf(context) == null) return keyed;
    return BackButtonListener(onBackButtonPressed: _onBack, child: keyed);
  }

  void _back() => widget.onBack?.call();

  /// Whether anything may be added under [id] (the central idea when null): a
  /// task takes its one note, a note takes nothing, and on a map a project
  /// holds an idea goes only under a branch.
  bool _canAddUnder(MapEditorReady state, String? id) {
    final parentId = id ?? state.graph.map.centralNodeId;
    if (_node(parentId)?.kind == MindMapNodeKind.task) {
      return MapGraphRules(
        state.graph,
      ).canHoldKind(parentId, MindMapNodeKind.note);
    }
    return _node(parentId)?.kind != MindMapNodeKind.note &&
        (state.rules?.canHold(parentId) ?? true);
  }

  /// An idea with ideas under it can go with them or alone.
  bool _asksBelow(MapEditorReady state, String? id) =>
      id != null && MapGraphRules(state.graph).hasIdeasBelow(id);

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

  MapGraph _canvasGraph(MapGraph source) {
    final spacing = _spacingPreview;
    if (spacing == null || source.map.settings.layout == MapLayout.freeform) {
      return source;
    }
    if (identical(_previewSource, source) &&
        _previewForSpacing == spacing &&
        _previewRtl == _rtl &&
        _previewResult != null) {
      return _previewResult!;
    }
    final old = source.map;
    final oldSettings = old.settings;
    final previewSettings = MindMapSettings(
      layout: oldSettings.layout,
      backgroundArgb: oldSettings.backgroundArgb,
      backgroundPattern: oldSettings.backgroundPattern,
      defaultNode: oldSettings.defaultNode,
      defaultConnection: oldSettings.defaultConnection,
      spacing: spacing,
      lineStyle: oldSettings.lineStyle,
      autoArrange: oldSettings.autoArrange,
    );
    final previewMap = copyMindMap(
      old,
      revisionId: old.revisionId,
      updatedAt: old.updatedAt,
      settings: previewSettings,
    );
    final temp = MapGraph(
      map: previewMap,
      nodes: source.nodes,
      parentSlots: source.parentSlots,
      sideLinks: source.sideLinks,
    );
    final placed = MapLayoutEngine.place(
      temp,
      layout: oldSettings.layout,
      spacing: spacing,
      rtl: _rtl,
      sizeOf: _sizeOf,
    );
    final previewGraph = MapGraph(
      map: previewMap,
      nodes: [
        for (final node in source.nodes)
          if (placed[node.id] case final point?)
            copyMapNode(
              node,
              revisionId: node.revisionId,
              updatedAt: node.updatedAt,
              x: point.x,
              y: point.y,
            )
          else
            node,
      ],
      parentSlots: source.parentSlots,
      sideLinks: source.sideLinks,
    );
    _previewSource = source;
    _previewForSpacing = spacing;
    _previewRtl = _rtl;
    _previewResult = previewGraph;
    return previewGraph;
  }

  Widget _editor(
    BuildContext context,
    MapEditorReady state,
    MindMapsStrings strings,
    AppColors colors,
  ) {
    final screenSize = MediaQuery.sizeOf(context);
    final width = screenSize.width;
    final wide = width >= AppLayout.wideBreakpoint;
    final graph = _canvasGraph(state.graph);
    final selected = state.selectedId;
    final selectedNode = _node(selected);
    final central = selected != null && selected == graph.map.centralNodeId;
    final addLabel = selected == null || central
        ? strings.addMainIdea
        : selectedNode?.kind == MindMapNodeKind.task
        ? strings.addNote
        : strings.addBranch;
    final canAdd = _canAddUnder(state, selected);
    final canLink =
        selectedNode != null &&
        selectedNode.kind != MindMapNodeKind.note &&
        selectedNode.kind != MindMapNodeKind.central;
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
    final hasTasks = summary.nodeCount > 0;
    final progressText = hasTasks
        ? strings.progressLine(
            summary.completedCount,
            summary.nodeCount,
            summary.progressPercent,
          )
        : strings.centralNoTasks;
    final projectLabel = widget.onOpenProject == null
        ? null
        : state.rules != null
        ? strings.openProject
        : strings.convertToProject;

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
        _CompactConflictNotice(
          key: kMindMapConflictBannerKey,
          message: strings.editorConflictNotice,
          actionLabel: strings.conflictView,
          onAction: () => setState(() => _showConflicts = true),
        ),
      if (state.syncStatus == MapSyncStatus.failed)
        KeyedSubtree(
          key: kMindMapSyncFailedBannerKey,
          child: AppBanner(message: strings.syncFailed, icon: AppIcons.offline),
        ),
    ];

    final compactWrap =
        width < AppMapSizes.topBarCompactWrapWidth ||
        MediaQuery.textScalerOf(context).scale(14) > 18;
    final topBarApprox = compactWrap
        ? AppMapSizes.topBarHeight * 2
        : AppMapSizes.topBarHeight;
    final topPad = MediaQuery.paddingOf(context).top;
    final topClearance =
        topPad +
        AppMapSizes.topBarMargin * 2 +
        topBarApprox +
        (banners.isEmpty ? 0 : banners.length * 54);
    final viewPadding = EdgeInsets.fromLTRB(
      width < 600 ? 8 : 16,
      topClearance,
      width < 600 ? 8 : 16,
      wide ? 40 : 88,
    );

    final linkSource = _node(_linkSource);
    final showPhoneCapsule =
        !wide &&
        selected != null &&
        quick == null &&
        _renamingId == null &&
        _linkSource == null &&
        !_panelOpen &&
        !_arrangeOpen;
    final showDesktopPopover = wide && _panelOpen && _panelNodeId != null;

    return Scaffold(
      key: kMindMapEditorKey,
      backgroundColor: colors.background,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: MapCanvas(
              controller: _canvas,
              graph: graph,
              changeKind: state.changeKind,
              strings: strings,
              selectedId: selected,
              rules: state.rules,
              highlightedLink: _highlightLink,
              highlightedNode: _highlightNode,
              rename: renaming,
              renamingId: _renamingId,
              viewPadding: viewPadding,
              placeholder:
                  quick == null ||
                      slot == null ||
                      quick.kind == MindMapNodeKind.note
                  ? null
                  : (
                      parentId: quick.parentId,
                      position: Offset(slot.x, slot.y),
                    ),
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
                canLink: canLink,
                popover: showDesktopPopover,
                addLabel: addLabel,
                slot: slot,
                linkTitle: linkSource?.title,
                topClearance: topClearance,
              ),
            ),
          ),
          Positioned(
            top: topPad + AppMapSizes.topBarMargin,
            left: AppMapSizes.topBarMargin,
            right: AppMapSizes.topBarMargin,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MapTopBar(
                  strings: strings,
                  wide: wide,
                  title: graph.map.title,
                  progressText: progressText,
                  hasTasks: hasTasks,
                  progress: summary.progressPercent / 100,
                  syncing: _syncingVisible,
                  linked: rules != null,
                  canUndo: state.canUndo,
                  canRedo: state.canRedo,
                  arrangeOpen: _arrangeOpen,
                  onBack: _back,
                  onTitle: _openMapSheet,
                  onUndo: state.canUndo && !state.busy
                      ? () => unawaited(_cubit.undo())
                      : null,
                  onRedo: state.canRedo && !state.busy
                      ? () => unawaited(_cubit.redo())
                      : null,
                  onArrange: () => unawaited(_openArrange(wide)),
                  onFit: _canvas.fit,
                  onRenameMap: widget.onSubmitMap == null
                      ? null
                      : _openMapSheet,
                  projectLabel: projectLabel,
                  onProject: widget.onOpenProject == null
                      ? null
                      : () => unawaited(_openProject()),
                ),
                for (final banner in banners) ...[
                  const SizedBox(height: AppSpacing.s2),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: wide
                          ? AppMapSizes.topBarDesktopWidth
                          : double.infinity,
                    ),
                    child: banner,
                  ),
                ],
              ],
            ),
          ),
          if (wide && _arrangeOpen)
            Positioned.fill(
              child: GestureDetector(
                key: kMindMapArrangeBarrierKey,
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _arrangeOpen = false),
              ),
            ),
          Positioned(
            top:
                topPad +
                AppMapSizes.topBarMargin +
                topBarApprox +
                AppMapSizes.arrangePanelGap,
            left: AppMapSizes.topBarMargin,
            right: AppMapSizes.topBarMargin,
            child: IgnorePointer(
              ignoring: !(wide && _arrangeOpen),
              child: Center(
                child: _MapAnimatedPresence(
                  visible: wide && _arrangeOpen,
                  builder: () => MapArrangePanel(
                    cubit: _cubit,
                    strings: strings,
                    rtl: _rtl,
                    sizeOf: _sizeOf,
                    maxHeight: math.max(
                      220,
                      screenSize.height - (topPad + topBarApprox + 28),
                    ),
                    onClose: () => setState(() => _arrangeOpen = false),
                    onSpacingPreview: (double? spacing) {
                      if (_spacingPreview != spacing) {
                        setState(() => _spacingPreview = spacing);
                      }
                    },
                    onLayoutApplied: _canvas.fit,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: AppMapSizes.quickAddEdge,
            right: AppMapSizes.quickAddEdge,
            bottom:
                AppMapSizes.quickAddEdge +
                MediaQuery.viewInsetsOf(context).bottom,
            child: SafeArea(
              top: false,
              child: _MapAnimatedPresence(
                visible: !wide && quick != null,
                builder: () => quick == null
                    ? const SizedBox.shrink()
                    : MapQuickAddDock(
                        strings: strings,
                        quick: quick,
                        onKind: (kind) => setState(() => quick.kind = kind),
                        onSubmit: () => unawaited(_submitQuick()),
                        onClose: _closeQuick,
                      ),
              ),
            ),
          ),
          Positioned(
            left: AppMapSizes.topBarMargin,
            right: AppMapSizes.topBarMargin,
            bottom: AppMapSizes.toolsCapsuleBottom,
            child: SafeArea(
              top: false,
              child: Center(
                child: _MapAnimatedPresence(
                  visible: showPhoneCapsule && !(!wide && quick != null),
                  builder: () => selected == null
                      ? const SizedBox.shrink()
                      : MapSelectionBar(
                          strings: strings,
                          canAdd: canAdd,
                          canLink: canLink,
                          confirmingDelete: _confirmDelete,
                          deleteBody: _asksBelow(state, selected)
                              ? strings.deleteBelowBody(state.rules, selected)
                              : null,
                          onAdd: _addFromSelection,
                          onEdit: () => unawaited(_openSheet(selected)),
                          onLink: () => _enterLink(selected),
                          onConfirmDelete: () =>
                              unawaited(_deleteSelected(withBelow: true)),
                          onDeleteAlone: _asksBelow(state, selected)
                              ? () =>
                                    unawaited(_deleteSelected(withBelow: false))
                              : null,
                          onCancelDelete: () =>
                              setState(() => _confirmDelete = false),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _overlay(
    BuildContext context,
    MapCanvasGeometry geometry,
    MapEditorReady state,
    MindMapsStrings strings, {
    required bool wide,
    required bool canLink,
    required bool popover,
    required String addLabel,
    required MapPoint? slot,
    required String? linkTitle,
    required double topClearance,
  }) {
    final colors = AppColors.of(context);
    final selected = state.selectedId;
    final canAdd = _canAddUnder(state, selected);
    final anchor = selected == null ? null : geometry.rectOf(selected);
    final quick = _quick;
    final onlyCentral =
        state.graph.nodes.where((node) => !node.isDeleted).length == 1;
    final centralRect = geometry.rectOf(state.graph.map.centralNodeId);
    final handleDirection = canAdd && selected != null
        ? _addHandleDirection(state.graph, geometry, selected)
        : null;
    final showToolbar =
        wide &&
        anchor != null &&
        !geometry.dragging &&
        quick == null &&
        _renamingId == null &&
        _linkSource == null &&
        !_arrangeOpen &&
        !popover;
    final compactZoom =
        !wide &&
        MediaQuery.sizeOf(context).width < AppMapSizes.topBarCompactWrapWidth;
    final popoverAnchor = _panelNodeId == null
        ? null
        : geometry.rectOf(_panelNodeId!);

    return Stack(
      children: [
        if (linkTitle != null)
          Positioned(
            top: topClearance,
            left: AppMapSizes.topBarMargin,
            right: AppMapSizes.topBarMargin,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: wide
                      ? AppMapSizes.topBarDesktopWidth
                      : double.infinity,
                ),
                child: MapLinkHint(
                  strings: strings,
                  title: linkTitle,
                  onCancel: () => setState(() => _linkSource = null),
                ),
              ),
            ),
          ),
        if (onlyCentral && centralRect != null && quick == null && !popover)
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
          _MapAnimatedPresence(
            visible: true,
            builder: () => MapFloatingToolbar(
              // The «+» beside the idea adds; the bar does only when there is
              // no room for it.
              showAdd: canAdd && handleDirection == null,
              strings: strings,
              anchor: anchor,
              canAdd: canAdd,
              canLink: canLink,
              confirmingDelete: _confirmDelete,
              deleteBody: _asksBelow(state, selected)
                  ? strings.deleteBelowBody(state.rules, selected!)
                  : null,
              topClearance: topClearance,
              onAdd: _addFromSelection,
              onEdit: () => unawaited(_openSheet(selected!)),
              onLink: () => _enterLink(selected!),
              onConfirmDelete: () =>
                  unawaited(_deleteSelected(withBelow: true)),
              onDeleteAlone: _asksBelow(state, selected)
                  ? () => unawaited(_deleteSelected(withBelow: false))
                  : null,
              onCancelDelete: () => setState(() => _confirmDelete = false),
            ),
          ),
          if (!_confirmDelete && handleDirection != null)
            MapAddHandle(
              anchor: anchor,
              direction: handleDirection,
              label: addLabel,
              onTap: _addFromSelection,
            ),
        ],
        Positioned(
          left: AppMapSizes.quickAddEdge,
          right: AppMapSizes.quickAddEdge,
          bottom: AppMapSizes.quickAddDesktopBottom,
          child: _MapAnimatedPresence(
            visible: wide && quick != null,
            builder: () => quick == null
                ? const SizedBox.shrink()
                : MapQuickAddCard(
                    strings: strings,
                    quick: quick,
                    anchor: slot == null
                        ? null
                        : geometry.viewportOf(Offset(slot.x, slot.y)),
                    onKind: (kind) => setState(() => quick.kind = kind),
                    onSubmit: () => unawaited(_submitQuick()),
                    onClose: _closeQuick,
                  ),
          ),
        ),
        CustomSingleChildLayout(
          delegate: _IdeaPopoverLayout(
            anchor: popoverAnchor,
            topClearance: topClearance,
            rtl: _rtl,
          ),
          child: _MapAnimatedPresence(
            visible: popover && _panelNodeId != null,
            builder: () => _panelNodeId == null
                ? const SizedBox.shrink()
                : Material(
                    key: kMindMapIdeaPanelKey,
                    color: colors.surfaceTertiary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppMapSizes.topBarRadius,
                      ),
                      side: BorderSide(color: colors.borderStrong),
                    ),
                    elevation: 8,
                    shadowColor: colors.overlayShadow.first.color,
                    clipBehavior: Clip.antiAlias,
                    child: SizedBox(
                      width: AppMapSizes.ideaPopoverWidth,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: math.min(
                            AppMapSizes.ideaPopoverMaxHeight,
                            math.max(
                              240,
                              geometry.viewport.height - topClearance - 20,
                            ),
                          ),
                        ),
                        child: MapIdeaSheet(
                          key: ValueKey<String>(
                            '$_panelRevision-$_panelNodeId',
                          ),
                          cubit: _cubit,
                          strings: strings,
                          nodeId: _panelNodeId!,
                          placement: AppSheetPlacement.panel,
                          handle: _panelHandle,
                          onClose: _closePanel,
                          taskDetails: widget.taskDetails,
                          onOpenTask: widget.onOpenTask == null
                              ? null
                              : _openTask,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        PositionedDirectional(
          bottom: wide
              ? AppMapSizes.zoomDesktopEdge
              : AppMapSizes.zoomPhoneBottom,
          start: wide
              ? AppMapSizes.zoomDesktopEdge
              : AppMapSizes.zoomPhoneStart,
          child: MapViewControls(
            strings: strings,
            wide: wide,
            compactWrap: compactZoom,
            zoom: _canvas.zoomListenable,
            onZoomIn: _canvas.zoomIn,
            onZoomOut: _canvas.zoomOut,
            onFit: _canvas.fit,
          ),
        ),
      ],
    );
  }
}

class _CompactConflictNotice extends StatelessWidget {
  const _CompactConflictNotice({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context).mapPalette;
    return Material(
      color: palette.conflictBackground,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.lgAll,
        side: BorderSide(color: palette.conflictBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s3,
          vertical: AppSpacing.s2,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                message,
                style: AppTypography.role(
                  AppTextRole.labelStrong,
                  palette.conflictText,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Semantics(
              button: true,
              label: actionLabel,
              excludeSemantics: true,
              onTap: onAction,
              child: InkWell(
                key: kMindMapConflictViewKey,
                onTap: onAction,
                borderRadius: AppRadii.fullAll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s2,
                    vertical: AppSpacing.s1,
                  ),
                  child: AppPill(label: actionLabel, tone: AppPillTone.error),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdeaPopoverLayout extends SingleChildLayoutDelegate {
  const _IdeaPopoverLayout({
    required this.anchor,
    required this.topClearance,
    required this.rtl,
  });

  final Rect? anchor;
  final double topClearance;
  final bool rtl;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const edge = AppMapSizes.ideaPopoverEdge;
    const gap = AppMapSizes.ideaPopoverGap;
    final box = anchor;
    if (box == null) {
      return Offset(
        ((size.width - childSize.width) / 2).clamp(
          edge,
          math.max(edge, size.width - childSize.width - edge),
        ),
        topClearance.clamp(
          edge,
          math.max(edge, size.height - childSize.height - edge),
        ),
      );
    }
    final rightSide = box.right + gap;
    final leftSide = box.left - gap - childSize.width;
    final preferLeft = rtl;
    double x;
    if (preferLeft) {
      x = leftSide >= edge
          ? leftSide
          : (rightSide + childSize.width <= size.width - edge
                ? rightSide
                : leftSide);
    } else {
      x = rightSide + childSize.width <= size.width - edge
          ? rightSide
          : (leftSide >= edge ? leftSide : rightSide);
    }
    x = x.clamp(edge, math.max(edge, size.width - childSize.width - edge));
    final minTop = math.max(edge, topClearance);
    final maxTop = math.max(minTop, size.height - childSize.height - edge);
    final y = (box.top - 20).clamp(minTop, maxTop);
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(covariant _IdeaPopoverLayout old) =>
      old.anchor != anchor ||
      old.topClearance != topClearance ||
      old.rtl != rtl;
}

extension _MapAddHandleDirection on _MapEditorScreenState {
  /// Picks the cardinal side for the desktop "+" handle on [selected]: prefers
  /// the outer side opposite the incoming line, falling back to a free cross
  /// side if a note or child line occupies it — never the incoming side. Null
  /// when the handle would cover another idea on every side (the toolbar still
  /// has the add button).
  Offset? _addHandleDirection(
    MapGraph graph,
    MapCanvasGeometry geometry,
    String selected,
  ) {
    final selectedRect = geometry.rectOf(selected);
    if (selectedRect == null) return Offset(_rtl ? -1 : 1, 0);
    final center = selectedRect.center;

    Offset cardinalOf(Offset delta) {
      if (delta.dx.abs() >= delta.dy.abs()) {
        return Offset(delta.dx >= 0 ? 1 : -1, 0);
      }
      return Offset(0, delta.dy >= 0 ? 1 : -1);
    }

    String? parentId;
    final childIds = <String>[];
    for (final slot in graph.parentSlots) {
      if (slot.isDeleted) continue;
      if (slot.childNodeId == selected) {
        parentId = slot.parentNodeId;
      } else if (slot.parentNodeId == selected) {
        childIds.add(slot.childNodeId);
      }
    }

    Offset? incoming;
    if (parentId != null) {
      final parentRect = geometry.rectOf(parentId);
      if (parentRect != null) {
        incoming = cardinalOf(parentRect.center - center);
      }
    }

    final occupiedByNote = <Offset>{};
    final occupiedByChild = <Offset>{};
    final byId = {
      for (final node in graph.nodes)
        if (!node.isDeleted) node.id: node,
    };
    for (final childId in childIds) {
      final childRect = geometry.rectOf(childId);
      final childNode = byId[childId];
      if (childRect == null || childNode == null) continue;
      final dir = cardinalOf(childRect.center - center);
      if (childNode.kind == MindMapNodeKind.note) {
        occupiedByNote.add(dir);
      } else {
        occupiedByChild.add(dir);
      }
    }

    final outer = incoming == null
        ? Offset(_rtl ? -1 : 1, 0)
        : Offset(-incoming.dx, -incoming.dy);
    final crossA = outer.dx != 0
        ? const Offset(0, 1)
        : Offset(_rtl ? -1 : 1, 0);
    final crossB = Offset(-crossA.dx, -crossA.dy);

    bool covers(Offset dir) {
      const half = AppMapSizes.handleArea / 2;
      final disc = Rect.fromCircle(
        center:
            center +
            Offset(
              dir.dx * (selectedRect.width / 2 + half),
              dir.dy * (selectedRect.height / 2 + half),
            ),
        radius: AppMapSizes.handleDisc / 2,
      );
      return byId.keys.any(
        (id) =>
            id != selected && (geometry.rectOf(id)?.overlaps(disc) ?? false),
      );
    }

    final candidates = <Offset>[
      outer,
      crossA,
      crossB,
      // The toolbar sits above the idea.
    ].where((dir) => dir.dy >= 0 && !covers(dir)).toList();
    for (final c in candidates) {
      if (!occupiedByNote.contains(c) && !occupiedByChild.contains(c)) {
        return c;
      }
    }
    for (final c in candidates) {
      if (!occupiedByNote.contains(c)) return c;
    }
    return null;
  }
}

/// Opens with a 160 ms fade + 8 px upward rise ([AppMotion.standard]) and
/// closes with a 120 ms fade ([AppMotion.accelerate]). Reduced motion uses a
/// <= 100 ms fade only.
class _MapAnimatedPresence extends StatefulWidget {
  const _MapAnimatedPresence({required this.visible, required this.builder});

  final bool visible;
  final Widget Function() builder;

  @override
  State<_MapAnimatedPresence> createState() => _MapAnimatedPresenceState();
}

class _MapAnimatedPresenceState extends State<_MapAnimatedPresence>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Widget? _closingSnapshot;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
          vsync: this,
          duration: AppMotion.mapOverlayOpen,
          reverseDuration: AppMotion.mapOverlayClose,
          value: widget.visible ? 1 : 0,
          animationBehavior: AnimationBehavior.preserve,
        )..addStatusListener((status) {
          if (status == AnimationStatus.dismissed && mounted) {
            setState(() => _closingSnapshot = null);
          }
        });
    if (widget.visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !widget.visible) return;
        final reduced = AppMotion.reduced(context);
        _controller
          ..duration = reduced
              ? AppMotion.mapReducedFade
              : AppMotion.mapOverlayOpen
          ..forward(from: 0);
      });
    }
  }

  @override
  void didUpdateWidget(_MapAnimatedPresence oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reduced = AppMotion.reduced(context);
    if (!oldWidget.visible && widget.visible) {
      _closingSnapshot = null;
      _controller
        ..duration = reduced
            ? AppMotion.mapReducedFade
            : AppMotion.mapOverlayOpen
        ..forward(from: 0);
    } else if (oldWidget.visible && !widget.visible) {
      _closingSnapshot = oldWidget.builder();
      _controller
        ..reverseDuration = reduced
            ? AppMotion.mapReducedFade
            : AppMotion.mapOverlayClose
        ..reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible && _controller.isDismissed) {
      return const SizedBox.shrink();
    }
    final closing = !widget.visible;
    // The same tree open and closing, so what is inside keeps its state while
    // it fades (an idea editor must not start again for a deleted idea).
    final child = IgnorePointer(
      ignoring: closing,
      child: ExcludeSemantics(
        excluding: closing,
        child: closing
            ? _closingSnapshot ?? const SizedBox.shrink()
            : widget.builder(),
      ),
    );
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, built) {
        final reduced = AppMotion.reduced(context);
        final raw = _controller.value;
        final curve = closing ? AppMotion.accelerate : AppMotion.standard;
        final t = reduced ? raw : curve.transform(raw);
        final dy = closing || reduced
            ? 0.0
            : AppMotion.mapOverlayRise * (1.0 - t);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset(0, dy), child: built),
        );
      },
      child: child,
    );
  }
}
