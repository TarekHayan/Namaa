import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_conflicts.dart';
import 'package:namma_project/app/widgets/app_full_screen.dart';
import 'package:namma_project/app/widgets/app_new_button.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/app/widgets/app_search_field.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_status_view.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/core/application/navigation/owner_entry_intent.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/mind_maps/application/map_editor_history.dart';
import 'package:namma_project/features/mind_maps/application/map_graph_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_project_port.dart';
import 'package:namma_project/features/mind_maps/application/map_queries.dart';
import 'package:namma_project/features/mind_maps/application/map_settings_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_sound_port.dart';
import 'package:namma_project/features/mind_maps/application/map_sync_service.dart';

import 'map_editor_cubit.dart';
import 'map_editor_screen.dart';
import 'map_library_cubit.dart';
import 'map_library_state.dart';
import 'mind_maps_strings.dart';
import 'widgets/map_library_card.dart';
import 'widgets/map_library_grid.dart';
import 'widgets/map_library_states.dart';
import 'widgets/map_new_sheet.dart';
import 'widgets/map_sheet.dart';

export 'widgets/map_library_card.dart'
    show kMapLibraryConfirmDeleteKey, kMapLibraryCancelDeleteKey;
export 'widgets/map_library_grid.dart'
    show kMapLibraryGridKey, kMapLibraryLoadingKey, mapLibraryColumns;
export 'widgets/map_library_states.dart'
    show
        kMapLibraryEmptyKey,
        kMapLibraryEmptyCreateKey,
        kMapLibraryEmptySearchKey,
        kMapLibraryClearSearchKey;
export 'widgets/map_sheet.dart'
    show
        kMapSheetKey,
        kMapSheetCloseKey,
        kMapLibraryTitleFieldKey,
        kMapLibraryDescriptionFieldKey,
        kMapLibrarySaveKey,
        kMapSheetCancelKey,
        kMapSheetDiscardKey,
        kMapSheetKeepEditingKey,
        kMapSheetFailureKey;

const Key kMapLibraryCreateKey = Key('mind_map_create');
const Key kMapLibrarySearchKey = Key('mind_map_search');
const Key kMapLibrarySyncingKey = Key('mind_map_library_syncing');
const Key kMapLibrarySyncFailedBannerKey = Key(
  'mind_map_library_sync_failed_banner',
);
const Key kMapLibraryConflictBannerKey = Key(
  'mind_map_library_conflict_banner',
);
const Key kMapLibraryConflictViewKey = Key('mind_map_library_conflict_view');
const Key kMapLibraryConflictsPageKey = Key('mind_map_library_conflicts_page');
const Key kMapLibraryConflictsBackKey = Key('mind_map_library_conflicts_back');

/// The maps tab of «إنجاز»: «خريطة جديدة» and the search field pinned on top,
/// the maps as cards below, and the map sheet. Opening a map shows the editor
/// full screen (the app frame steps aside) with the library kept under it, so
/// «كل الخرائط» and device back return to the same scroll position. The screen
/// owns the editor's cubit, so it is closed with the editor and when the
/// account changes.
class MapLibraryScreen extends StatefulWidget {
  const MapLibraryScreen({
    super.key,
    required this.cubit,
    required this.ownerId,
    required this.stringsResolver,
    this.openLatest,
    this.project,
    this.onOpenProject,
    this.taskDetails,
    this.onOpenTask,
    this.onReturnToProject,
    this.sound,
  });

  final MapLibraryCubit cubit;
  final String ownerId;
  final MindMapsStringsResolver stringsResolver;

  /// A request to open the first listed map (the most recently edited) in the
  /// editor, as soon as the library has it. A new request opens it again.
  final OpenLatestMapRequest? openLatest;

  /// The way to the projects the maps are linked to (011 T051). Null hides
  /// every project entry and strip: the library is as it was.
  final MapProjectPort? project;

  /// Shows the project with this id (the strip, the menus).
  final ValueChanged<String>? onOpenProject;

  /// Handed to the editor: see [MapEditorScreen.taskDetails].
  final MapTaskDetailsBuilder? taskDetails;
  final MapTaskOpener? onOpenTask;

  /// A map opened from a project's page goes back there, at the scroll the
  /// page had, when the editor's back, Esc or device back is used.
  final void Function(String projectId, double scroll)? onReturnToProject;

  /// Task completion sound forwarded to the editor.
  final MapSoundPort? sound;

  @override
  State<MapLibraryScreen> createState() => _MapLibraryScreenState();
}

class _MapLibraryScreenState extends State<MapLibraryScreen>
    with SingleTickerProviderStateMixin {
  MapEditorCubit? _editor;
  Stream<CloudSessionSnapshot>? _editorSession;
  bool _editorRevoked = false;
  bool _showConflicts = false;
  bool _syncingVisible = false;
  Timer? _syncingTimer;
  OpenLatestMapRequest? _handledRequest;

  /// The request that opened the open map, when it came from a project.
  OpenLatestMapRequest? _openedFrom;
  Set<String> _linkedMaps = const {};
  StreamSubscription<Set<String>>? _linkedSub;
  final TextEditingController _search = TextEditingController();
  final GlobalKey _newButtonKey = GlobalKey();
  late final AnimationController _openCtrl;
  Rect? _openSourceRect;

  MindMapsStrings get _strings => widget.stringsResolver(context);

  @override
  void initState() {
    super.initState();
    _openCtrl = AnimationController(
      vsync: this,
      duration: AppMotion.mapOpenFromCard,
      value: 1,
      animationBehavior: AnimationBehavior.preserve,
    );
    widget.cubit.load(widget.ownerId);
    _watchLinked();
    _consumeRequest(widget.cubit.state);
  }

  void _watchLinked() {
    unawaited(_linkedSub?.cancel());
    _linkedSub = widget.project?.watchLinkedMaps(widget.ownerId).listen((ids) {
      if (mounted) setState(() => _linkedMaps = ids);
    }, onError: (Object _, StackTrace _) {});
  }

  @override
  void didUpdateWidget(MapLibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ownerId != widget.ownerId) {
      _releaseEditor();
      _showConflicts = false;
      _search.clear();
      widget.cubit.load(widget.ownerId);
      _watchLinked();
    }
    if (oldWidget.openLatest != widget.openLatest) {
      _consumeRequest(widget.cubit.state);
    }
  }

  void _consumeRequest(MapLibraryState state) {
    final request = widget.openLatest;
    if (request == null || identical(request, _handledRequest)) return;
    if (state is! MapLibraryReady || state.ownerId != widget.ownerId) return;
    if (state.searchText.isNotEmpty) {
      // The latest map is the first of the whole library, not of a search.
      _clearSearch();
      return;
    }
    final wanted = request.mapId;
    if (state.maps.isEmpty) return;
    // A named map may not be listed yet (it was just created): wait for it.
    if (wanted != null && !state.maps.any((m) => m.map.id == wanted)) return;
    _handledRequest = request;
    final id = wanted ?? state.maps.first.map.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _editor == null) _openMap(id, from: request);
    });
  }

  @override
  void dispose() {
    final editor = _editor;
    if (editor != null && !editor.isClosed) unawaited(editor.close());
    _syncingTimer?.cancel();
    unawaited(_linkedSub?.cancel());
    _openCtrl.dispose();
    _search.dispose();
    super.dispose();
  }

  void _releaseEditor() {
    final editor = _editor;
    _editor = null;
    _editorSession = null;
    _editorRevoked = false;
    _openedFrom = null;
    if (editor != null && !editor.isClosed) unawaited(editor.close());
  }

  void _closeEditor() {
    setState(_releaseEditor);
  }

  // The editor -------------------------------------------------------------

  void _openMap(String mapId, {OpenLatestMapRequest? from, Rect? sourceRect}) {
    final session = widget.cubit.session;
    if (session == null) return;
    final repository = widget.cubit.repository;
    final editor = MapEditorCubit(
      repository: repository,
      commands: MapGraphCommands(repository: repository, session: session),
      history: MapEditorHistory(
        repository: repository,
        session: session,
        ownerId: widget.ownerId,
        mapId: mapId,
      ),
      settingsCommands: MapSettingsCommands(
        repository: repository,
        session: session,
      ),
      project: widget.project,
      syncService: widget.cubit.syncService,
      conflictReader: widget.cubit.conflictReader,
      session: session,
      ownerId: widget.ownerId,
      mapId: mapId,
    );
    final reduced = AppMotion.reduced(context);
    setState(() {
      _editor = editor;
      _openedFrom = from?.fromProjectId == null ? null : from;
      _editorSession = session.observeSession();
      _editorRevoked = false;
      _openSourceRect = sourceRect;
    });
    _openCtrl
      ..duration = reduced
          ? AppMotion.mapReducedFade
          : AppMotion.mapOpenFromCard
      ..forward(from: 0);
  }

  /// The editor's back: the library, or the project the map was opened from.
  void _editorBack() {
    final from = _openedFrom;
    final back = widget.onReturnToProject;
    if (from != null && back != null) {
      back(from.fromProjectId!, from.fromScroll);
      return;
    }
    _closeEditor();
  }

  Widget _editorLayer(MapEditorCubit editor, MindMapsStrings strings) {
    final colors = AppColors.of(context);
    return StreamBuilder<CloudSessionSnapshot>(
      stream: _editorSession,
      builder: (context, snapshot) {
        if (snapshot.data == null && !_editorRevoked) {
          return ColoredBox(color: colors.clear);
        }
        if (snapshot.data?.status != CloudSessionStatus.signedIn ||
            snapshot.data?.accountId != widget.ownerId) {
          _editorRevoked = true;
        }
        if (_editorRevoked) {
          return Scaffold(
            backgroundColor: colors.clear,
            body: AppStatusView.error(
              title: strings.signInRequired,
              actionLabel: strings.allMaps,
              onAction: _closeEditor,
            ),
          );
        }
        return MapEditorScreen(
          cubit: editor,
          stringsResolver: widget.stringsResolver,
          onBack: _editorBack,
          returnsToProject: _openedFrom != null,
          onOpenProject: widget.project == null ? null : widget.onOpenProject,
          taskDetails: widget.taskDetails,
          onOpenTask: widget.onOpenTask,
          onSubmitMap: (title, description) =>
              _submitEditorMap(editor.mapId, title, description),
          sound: widget.sound,
          ownsCubit: false,
        );
      },
    );
  }

  /// Saves the title and description of the open map from the editor's map
  /// sheet; only what changed is written.
  Future<bool> _submitEditorMap(
    String mapId,
    String title,
    String description,
  ) async {
    final state = widget.cubit.state;
    MapSummary? current;
    if (state is MapLibraryReady) {
      for (final summary in state.maps) {
        if (summary.map.id == mapId) current = summary;
      }
    }
    final map = current?.map;
    var ok = true;
    if (map == null || title != map.title) {
      ok = (await widget.cubit.rename(mapId, title)).failureOrNull == null;
    }
    if (ok && (map == null || description != (map.description ?? '').trim())) {
      ok =
          (await widget.cubit.describe(
            mapId,
            description.isEmpty ? null : description,
          )).failureOrNull ==
          null;
    }
    return ok;
  }

  // Sheets and card actions ------------------------------------------------

  /// «خريطة جديدة»: empty (the map sheet), or from a project that has no map.
  /// With no such project, the map sheet opens at once.
  Future<void> _newMap() async {
    final port = widget.project;
    var projects = const <MapProjectChoice>[];
    if (port != null) {
      try {
        projects = await port.watchProjectsWithoutMap(widget.ownerId).first;
      } on Object {
        projects = const [];
      }
    }
    if (!mounted) return;
    if (projects.isEmpty) {
      await _showSheet();
      return;
    }
    final strings = _strings;
    await showMapNewMenu(
      context,
      anchorKey: _newButtonKey,
      strings: strings,
      onScratch: () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_showSheet());
        });
      },
      onFromProject: () {
        if (!mounted) return;
        unawaited(
          showMapNewSheet(
            context,
            builder: (close) => MapNewSheet(
              strings: strings,
              onClose: close,
              projects: projects,
              projectsOnly: true,
              onScratch: () {},
              onFromProject: (projectId) async {
                final rtl = Directionality.of(context) == TextDirection.rtl;
                final created = await port!.mapFromProject(
                  widget.ownerId,
                  projectId,
                  rtl: rtl,
                );
                final mapId = created.valueOrNull;
                if (mapId != null && mounted) {
                  unawaited(widget.cubit.syncService?.synchronize());
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _openMap(mapId);
                  });
                }
                return created.failureOrNull == null;
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _showSheet({
    String? mapId,
    String? title,
    String? description,
    bool focusDescription = false,
  }) async {
    final strings = _strings;
    final toast = AppToast.of(context);
    await showAppSheetHost(
      context,
      heightFactor: AppMapSizes.phoneSheetMaxHeightFactor,
      sizeToContent: true,
      (placement, close) => MapSheet(
        strings: strings,
        placement: placement,
        onClose: close,
        initialTitle: title,
        initialDescription: description,
        focusDescription: focusDescription,
        onSubmit: (newTitle, newDescription) async {
          if (mapId == null) {
            final created = await widget.cubit.create(
              newTitle,
              newDescription.isEmpty ? null : newDescription,
            );
            final map = created.valueOrNull;
            if (map != null && mounted) {
              // The sheet closes first, then the new map opens.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _openMap(map.id);
              });
            }
            return created.failureOrNull == null;
          }
          var ok = true;
          if (newTitle != title) {
            ok =
                (await widget.cubit.rename(mapId, newTitle)).failureOrNull ==
                null;
          }
          if (ok && newDescription != (description ?? '').trim()) {
            ok =
                (await widget.cubit.describe(
                  mapId,
                  newDescription.isEmpty ? null : newDescription,
                )).failureOrNull ==
                null;
          }
          if (!ok) toast.show(strings.saveFailed, icon: AppIcons.alert);
          return ok;
        },
      ),
    );
  }

  /// «تحويل لمشروع» or «فتح المشروع» from a card: the project of the map is
  /// made or found, then shown.
  Future<void> _projectOf(String mapId) async {
    final toast = AppToast.of(context);
    final strings = _strings;
    final result = await widget.project!.projectOf(widget.ownerId, mapId);
    if (!mounted) return;
    final id = result.valueOrNull;
    if (id == null) {
      toast.show(strings.projectOpenFailed, icon: AppIcons.alert);
      return;
    }
    widget.onOpenProject!(id);
  }

  Future<void> _duplicate(String mapId) async {
    final toast = AppToast.of(context);
    final strings = _strings;
    final result = await widget.cubit.duplicate(mapId);
    if (result.failureOrNull == null) {
      toast.show(strings.duplicated);
    } else {
      toast.show(strings.saveFailed, icon: AppIcons.alert);
    }
  }

  /// Deletes a map, and first the project that holds it when [withProject]:
  /// if the project stays, so does the map.
  Future<void> _delete(String mapId, {bool withProject = false}) async {
    final toast = AppToast.of(context);
    final strings = _strings;
    if (withProject) {
      final gone = await widget.project!.deleteProjectOf(widget.ownerId, mapId);
      if (gone.failureOrNull != null) {
        toast.show(strings.saveFailed, icon: AppIcons.alert);
        return;
      }
    }
    final result = await widget.cubit.delete(mapId, confirmed: true);
    if (result.failureOrNull != null) {
      toast.show(strings.saveFailed, icon: AppIcons.alert);
    }
  }

  void _clearSearch() {
    _search.clear();
    widget.cubit.search('');
  }

  // State reactions --------------------------------------------------------

  void _onState(MapLibraryState state) {
    _consumeRequest(state);
    if (state is! MapLibraryReady) return;
    // «جارٍ المزامنة…» only shows after a sync has lasted a while.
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
    if (_editor != null) {
      _closeEditor();
      return true;
    }
    if (_showConflicts) {
      setState(() => _showConflicts = false);
      return true;
    }
    return false;
  }

  // Building ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final strings = _strings;
    final colors = AppColors.of(context);
    final editor = _editor;
    final library = BlocConsumer<MapLibraryCubit, MapLibraryState>(
      bloc: widget.cubit,
      listener: (context, state) => _onState(state),
      builder: (context, state) => switch (state) {
        MapLibraryInitial() || MapLibraryLoading() => _frame(
          colors,
          LayoutBuilder(
            builder: (context, constraints) => MapLibrarySkeleton(
              label: strings.loading,
              columns: mapLibraryColumns(constraints.maxWidth),
              padding: _padding(constraints.maxWidth),
            ),
          ),
        ),
        MapLibraryFailure() => _frame(
          colors,
          AppStatusView.error(
            title: strings.loadFailure,
            actionLabel: strings.retry,
            onAction: widget.cubit.retry,
          ),
        ),
        MapLibraryReady(:final ownerId) when ownerId != widget.ownerId =>
          _frame(colors, const Center(child: CircularProgressIndicator())),
        MapLibraryReady() => _ready(context, state, strings, colors),
      },
    );
    final stack = Stack(
      fit: StackFit.expand,
      children: [
        // The library stays mounted under the editor so its scroll position,
        // search and menus come back as they were.
        Offstage(
          offstage: editor != null,
          child: ExcludeFocus(
            excluding: editor != null,
            child: TickerMode(enabled: editor == null, child: library),
          ),
        ),
        if (editor != null)
          Positioned.fill(
            child: AppFullScreen(
              child: _buildOpenTransition(
                context,
                _editorLayer(editor, strings),
              ),
            ),
          ),
      ],
    );
    // Outside a Router (a bare MaterialApp) there is no dispatcher to
    // listen to.
    if (Router.maybeOf(context) == null) return stack;
    return BackButtonListener(onBackButtonPressed: _onBack, child: stack);
  }

  EdgeInsets _padding(double width) {
    final side = AppLayout.pagePaddingFor(width);
    return EdgeInsets.fromLTRB(side, 0, side, AppSpacing.s6);
  }

  Widget _frame(AppColors colors, Widget body) => Scaffold(
    backgroundColor: colors.clear,
    resizeToAvoidBottomInset: false,
    body: SafeArea(child: body),
  );

  Widget _ready(
    BuildContext context,
    MapLibraryReady state,
    MindMapsStrings strings,
    AppColors colors,
  ) {
    if (_showConflicts) return _conflictsPage(state, strings);
    final localeName = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    return _frame(
      colors,
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppMapSizes.libraryMaxWidth,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = mapLibraryColumns(width);
              final padding = _padding(width);
              final newButton = KeyedSubtree(
                key: _newButtonKey,
                child: AppNewButton(
                  label: strings.create,
                  onTap: _newMap,
                  buttonKey: kMapLibraryCreateKey,
                ),
              );
              final search = AppSearchField(
                controller: _search,
                hint: strings.search,
                clearLabel: strings.clearSearch,
                onChanged: widget.cubit.search,
                fieldKey: kMapLibrarySearchKey,
                clearKey: kMapLibraryClearSearchKey,
              );
              final Widget body;
              if (state.maps.isEmpty) {
                body = ListView(
                  padding: padding,
                  children: [
                    state.hasMaps
                        ? MapLibraryNoResult(
                            strings: strings,
                            query: state.searchText,
                            onClear: _clearSearch,
                          )
                        : MapLibraryEmpty(strings: strings, onCreate: _newMap),
                  ],
                );
              } else {
                body = MapLibraryGrid(
                  columns: columns,
                  padding: padding,
                  scope: state.searchText,
                  cards: [
                    for (final summary in state.maps)
                      MapLibraryCard(
                        key: ValueKey('mind-map-card-${summary.map.id}'),
                        summary: summary,
                        strings: strings,
                        now: now,
                        localeName: localeName,
                        onOpen: () => _openMap(summary.map.id),
                        onOpenRect: (rect) =>
                            _openMap(summary.map.id, sourceRect: rect),
                        onRename: () => _showSheet(
                          mapId: summary.map.id,
                          title: summary.map.title,
                          description: summary.map.description,
                        ),
                        onDescribe: () => _showSheet(
                          mapId: summary.map.id,
                          title: summary.map.title,
                          description: summary.map.description,
                          focusDescription: true,
                        ),
                        onDuplicate: () => _duplicate(summary.map.id),
                        onDelete: () => _delete(summary.map.id),
                        onDeleteWithProject: widget.project == null
                            ? null
                            : () => _delete(summary.map.id, withProject: true),
                        linked: _linkedMaps.contains(summary.map.id),
                        onProject:
                            widget.project == null ||
                                widget.onOpenProject == null
                            ? null
                            : () => unawaited(_projectOf(summary.map.id)),
                      ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      padding.left,
                      AppSpacing.s4,
                      padding.right,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (width >= AppLayout.wideBreakpoint)
                          Row(
                            children: [
                              IntrinsicWidth(child: newButton),
                              const SizedBox(width: AppSpacing.s2),
                              Expanded(child: search),
                            ],
                          )
                        else ...[
                          newButton,
                          const SizedBox(height: AppSpacing.s2),
                          search,
                        ],
                        if (state.conflicts.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.s2),
                          KeyedSubtree(
                            key: kMapLibraryConflictBannerKey,
                            child: AppBanner(
                              message: strings.libraryConflictNotice,
                              icon: AppIcons.alert,
                              actionLabel: strings.conflictView,
                              actionKey: kMapLibraryConflictViewKey,
                              onAction: () =>
                                  setState(() => _showConflicts = true),
                            ),
                          ),
                        ],
                        if (state.syncStatus == MapSyncStatus.failed) ...[
                          const SizedBox(height: AppSpacing.s2),
                          KeyedSubtree(
                            key: kMapLibrarySyncFailedBannerKey,
                            child: AppBanner(
                              message: strings.syncFailed,
                              icon: AppIcons.offline,
                            ),
                          ),
                        ],
                        if (_syncingVisible) ...[
                          const SizedBox(height: AppSpacing.s2),
                          AppSyncingNote(
                            key: kMapLibrarySyncingKey,
                            text: strings.syncing,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.s4),
                      ],
                    ),
                  ),
                  Expanded(child: body),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _conflictsPage(MapLibraryReady state, MindMapsStrings strings) {
    final titles = {
      for (final summary in state.maps) summary.map.id: summary.map.title,
    };
    return AppConflictsPage(
      pageKey: kMapLibraryConflictsPageKey,
      backKey: kMapLibraryConflictsBackKey,
      title: strings.conflictsTitle,
      backLabel: strings.conflictsBackLibrary,
      footer: strings.conflictsFooter,
      onBack: () => setState(() => _showConflicts = false),
      entries: [
        for (final conflict in state.conflicts)
          AppConflictEntryCard(
            titleKey: ValueKey<String>('map-conflict-${conflict.id}'),
            title: titles[conflict.mapId] ?? strings.conflictEntry,
            active: AppConflictVersionCard(
              label: strings.conflictActive,
              activeVersion: true,
              child: _conflictLabel(conflict.activeLabel),
            ),
            saved: AppConflictVersionCard(
              label: strings.conflictSaved,
              activeVersion: false,
              child: _conflictLabel(conflict.retainedLabel),
            ),
          ),
      ],
    );
  }

  Widget _conflictLabel(String label) => Builder(
    builder: (context) => Text(
      label,
      textDirection: AppTypography.directionFor(
        label,
        Directionality.of(context),
      ),
      style: AppTypography.role(
        AppTextRole.bodyStrong,
        AppColors.of(context).textPrimary,
      ),
    ),
  );

  /// Expands the editor from the tapped library card's rect over 240 ms
  /// (radius 24 -> 0, opacity 0.4 -> 1), or fades in cleanly when the card rect
  /// is unavailable or reduced motion is active.
  ///
  /// The wrappers stay the same from the first frame to the last: changing them
  /// would build the editor again, and its session stream can be heard once.
  Widget _buildOpenTransition(BuildContext context, Widget child) {
    return LayoutBuilder(
      builder: (layoutContext, constraints) => AnimatedBuilder(
        animation: _openCtrl,
        builder: (context, inner) {
          final reduced = AppMotion.reduced(context);
          final raw = _openCtrl.value.clamp(0.0, 1.0);
          final t = reduced ? raw : AppMotion.standard.transform(raw);
          final full = constraints.biggest;
          final rect = _openSourceRect;
          final grows =
              t < 1 &&
              !reduced &&
              rect != null &&
              !full.isEmpty &&
              rect.width > 0 &&
              rect.height > 0;
          var opacity = t;
          var offset = Offset.zero;
          var sx = 1.0;
          var sy = 1.0;
          if (grows) {
            final box = layoutContext.findRenderObject();
            final origin = box is RenderBox && box.hasSize
                ? box.localToGlobal(Offset.zero)
                : Offset.zero;
            final from = rect.center - origin - full.center(Offset.zero);
            offset = from * (1 - t);
            sx = rect.width / full.width + (1 - rect.width / full.width) * t;
            sy =
                rect.height / full.height + (1 - rect.height / full.height) * t;
            opacity =
                AppMotion.mapOpenCardFromOpacity +
                (1 - AppMotion.mapOpenCardFromOpacity) * t;
          }
          return Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: offset,
              child: Transform.scale(
                scaleX: sx.clamp(0.05, 1.0),
                scaleY: sy.clamp(0.05, 1.0),
                child: ClipRRect(
                  clipBehavior: grows ? Clip.antiAlias : Clip.none,
                  borderRadius: BorderRadius.circular(
                    grows ? AppMotion.mapOpenCardFromRadius * (1 - t) : 0,
                  ),
                  child: inner,
                ),
              ),
            ),
          );
        },
        child: child,
      ),
    );
  }
}
