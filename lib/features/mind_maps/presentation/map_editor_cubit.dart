import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';

import '../application/linked_map_rules.dart';
import '../application/map_auto_arrange.dart';
import '../application/map_editor_history.dart';
import '../application/map_graph_commands.dart';
import '../application/map_project_port.dart';
import '../application/map_reconciliation.dart';
import '../application/map_repository.dart';
import '../application/map_settings_commands.dart';
import '../application/map_sync_service.dart';
import '../domain/map_graph_rules.dart';
import '../domain/map_node_sizing.dart';
import '../domain/mind_map.dart';
import '../domain/mind_map_node.dart';
import 'map_editor_state.dart';

/// The failure of an edit a linked map's project does not allow.
const String kLinkedRuleFailureKey = 'mind_maps.error.linked_rule';

final class MapEditorCubit extends Cubit<MapEditorState> {
  MapEditorCubit({
    required MapRepository repository,
    required MapGraphCommands commands,
    required MapEditorHistory history,
    required this.ownerId,
    required this.mapId,
    MapProjectPort? project,
    MapSettingsCommands? settingsCommands,
    MapSyncService? syncService,
    MapConflictReaderPort? conflictReader,
    CloudSessionPort? session,
  }) : _repository = repository,
       _commands = commands,
       _history = history,
       _project = project,
       _settingsCommands = settingsCommands,
       _syncService = syncService,
       _session = session,
       super(const MapEditorLoading()) {
    if (syncService != null) {
      _syncSubscription = syncService.snapshots.listen((_) => _emitReady());
      unawaited(syncService.synchronize());
    }
    if (conflictReader != null) {
      _conflictSubscription = conflictReader
          .watchConflicts(ownerId, mapId)
          .listen((items) {
            _conflicts = items;
            _emitReady();
          });
    }
    if (session != null) {
      _sessionSubscription = session.observeSession().listen((snapshot) {
        if (snapshot.status != CloudSessionStatus.signedIn ||
            snapshot.accountId != ownerId) {
          _markUnavailable(null);
        }
      });
    }
    if (project != null) {
      _projectSubscription = project.watch(ownerId, mapId).listen(
        (link) {
          _link = link;
          _emitReady();
        },
        // A failed read leaves the last known link: the rules stay.
        onError: (Object _, StackTrace _) {},
      );
    }
    _subscription = _repository
        .watchGraph(ownerId: ownerId, mapId: mapId)
        .listen(
          (graph) {
            if (isClosed || _unavailable) return;
            if (graph == null) {
              emit(const MapEditorUnavailable(null));
            } else {
              final firstLoad = _graph == null;
              _graph = graph;
              if (!firstLoad && !_updatingLocally) {
                _changeKind = MapChangeKind.sync;
                _graphVersion++;
              }
              if (!graph.nodes.any((n) => n.id == _selectedId)) {
                _selectedId = null;
              }
              _emitReady();
            }
          },
          onError: (Object error, StackTrace stack) {
            if (!isClosed && !_unavailable) {
              emit(MapEditorUnavailable(_failure()));
            }
          },
        );
  }

  final MapRepository _repository;
  final MapGraphCommands _commands;
  final MapEditorHistory _history;
  final MapProjectPort? _project;
  StreamSubscription<MapProjectLink?>? _projectSubscription;
  MapProjectLink? _link;
  final MapSettingsCommands? _settingsCommands;
  final MapSyncService? _syncService;
  final CloudSessionPort? _session;
  CloudSessionPort? get session => _session;
  final String ownerId;
  final String mapId;
  StreamSubscription<MapGraph?>? _subscription;
  StreamSubscription<MapSyncSnapshot>? _syncSubscription;
  StreamSubscription<List<MapConflictView>>? _conflictSubscription;
  StreamSubscription<CloudSessionSnapshot>? _sessionSubscription;
  List<MapConflictView> _conflicts = [];
  MapGraph? _graph;

  /// Tells the cubit what only the screen knows when the map arranges itself
  /// after an add, a delete or a new parent: the text direction and the size
  /// each idea is drawn at. Set by the editor screen.
  MapAutoArrange Function()? arrangeContext;
  String? _selectedId;
  AppFailure? _lastFailure;
  bool _busy = false;
  bool _unavailable = false;
  bool _updatingLocally = false;
  MapChangeKind _changeKind = MapChangeKind.initial;
  int _graphVersion = 0;

  /// The map is no longer reachable (signed out or another account): stop
  /// listening so a later emission cannot bring the editor back to Ready.
  void _markUnavailable(AppFailure? failure) {
    _unavailable = true;
    _graph = null;
    _conflicts = [];
    unawaited(_subscription?.cancel());
    unawaited(_syncSubscription?.cancel());
    unawaited(_conflictSubscription?.cancel());
    if (!isClosed) emit(MapEditorUnavailable(failure));
  }

  /// Selects an idea, or clears the selection with null.
  void select(String? id) {
    if (id == null || (_graph?.nodes.any((node) => node.id == id) ?? false)) {
      _selectedId = id;
      _emitReady();
    }
  }

  Future<bool> addNode({
    required MindMapNodeKind kind,
    required String title,
    String? description,
    MindMapNodePriority priority = MindMapNodePriority.medium,
    MindMapNodeStatus status = MindMapNodeStatus.notStarted,
    MapNodeAppearance? appearance,
    String? parentId,
    double x = 0,
    double y = 0,
  }) async {
    final rules = _rules();
    if (rules != null &&
        parentId != null &&
        kind != MindMapNodeKind.note &&
        !rules.canHold(parentId)) {
      return _refuse();
    }
    return _perform(
      () => _commands.addNode(
        mapId: mapId,
        kind: kind,
        title: title,
        description: description,
        priority: priority,
        status: status,
        appearance: appearance,
        parentId: parentId,
        x: x,
        y: y,
        arrange: arrangeContext?.call(),
        expectedOwnerId: ownerId,
      ),
      kind: MapChangeKind.add,
      selectNew: true,
    );
  }

  Future<bool> editNode({
    required String nodeId,
    String? title,
    String? description,
    bool editDescription = false,
    MindMapNodePriority? priority,
    MapNodeAppearance? appearance,
    MindMapNodeStatus? status,
    double? x,
    double? y,
  }) async {
    final rules = _rules();
    if (rules != null && status != null) {
      final node = rules.graph.nodes
          .where((n) => n.id == nodeId && !n.isDeleted)
          .firstOrNull;
      // On a map a project holds only a task idea takes a state by hand; a
      // branch's state is worked out and a note has none (FR-027).
      if (node != null && status != node.status && !rules.canTick(nodeId)) {
        return _refuse();
      }
    }
    return _editNode(
      nodeId: nodeId,
      title: title,
      description: description,
      editDescription: editDescription,
      priority: priority,
      appearance: appearance,
      status: status,
      x: x,
      y: y,
    );
  }

  Future<bool> _editNode({
    required String nodeId,
    String? title,
    String? description,
    bool editDescription = false,
    MindMapNodePriority? priority,
    MapNodeAppearance? appearance,
    MindMapNodeStatus? status,
    double? x,
    double? y,
  }) => _perform(
    () => _commands.editNode(
      mapId: mapId,
      nodeId: nodeId,
      title: title,
      description: description,
      editDescription: editDescription,
      priority: priority,
      appearance: appearance,
      status: status,
      x: x,
      y: y,
      expectedOwnerId: ownerId,
    ),
    kind: MapChangeKind.edit,
  );

  /// Deletes an idea with the notes stuck to it, and with everything under it
  /// when [withBelow].
  Future<bool> deleteNode(String id, {bool withBelow = false}) => _perform(
    () => _commands.deleteNode(
      mapId: mapId,
      nodeId: id,
      confirmed: true,
      cascade: withBelow,
      // On a map a project holds, what stays keeps a place in the project.
      lift: _link != null,
      arrange: arrangeContext?.call(),
      expectedOwnerId: ownerId,
    ),
    kind: MapChangeKind.delete,
  );

  Future<bool> setParent(String child, String? parent) {
    final rules = _rules();
    if (rules != null &&
        parent != null &&
        MapGraphRules(rules.graph).node(child)?.kind != MindMapNodeKind.note &&
        !rules.canHold(parent)) {
      return Future.value(_refuse());
    }
    return _perform(
      () => _commands.setParent(
        mapId: mapId,
        childId: child,
        parentId: parent,
        arrange: arrangeContext?.call(),
        expectedOwnerId: ownerId,
      ),
      kind: MapChangeKind.edit,
    );
  }

  Future<bool> setSideLink(String a, String b, bool connected) => _perform(
    () => _commands.setSideLink(
      mapId: mapId,
      firstId: a,
      secondId: b,
      connected: connected,
      expectedOwnerId: ownerId,
    ),
    kind: MapChangeKind.edit,
  );

  Future<bool> updateSettings(MindMapSettings settings) => _perform(
    () => _commands.updateSettings(
      mapId: mapId,
      settings: settings,
      expectedOwnerId: ownerId,
    ),
    kind: MapChangeKind.edit,
  );

  Future<bool> saveSettings(
    MindMapSettings settings, {
    required bool rtl,
    MapNodeSizeOf? sizeOf,
  }) {
    final commands = _settingsCommands;
    final graph = _graph;
    if (commands == null || graph == null) return Future.value(false);
    final layoutChanged = settings.layout != graph.map.settings.layout;
    final spacingChanged = settings.spacing != graph.map.settings.spacing;
    return _perform(
      () =>
          (layoutChanged || spacingChanged) &&
              settings.layout != MapLayout.freeform
          ? commands.applyLayout(
              mapId: mapId,
              layout: settings.layout,
              rtl: rtl,
              settings: settings,
              sizeOf: sizeOf,
              expectedOwnerId: ownerId,
            )
          : commands.saveSettings(
              mapId: mapId,
              settings: settings,
              expectedOwnerId: ownerId,
            ),
      kind: layoutChanged
          ? MapChangeKind.arrange
          : spacingChanged
          ? MapChangeKind.spacing
          : MapChangeKind.edit,
    );
  }

  /// Turns the map's automatic arrangement on or off. Turning it on arranges
  /// the map at once, in the same edit.
  Future<bool> setAutoArrange(bool value) {
    final commands = _settingsCommands;
    if (commands == null) return Future.value(false);
    return _perform(
      () => commands.setAutoArrange(
        mapId: mapId,
        autoArrange: value,
        arrange: arrangeContext?.call(),
        expectedOwnerId: ownerId,
      ),
      kind: value ? MapChangeKind.arrange : MapChangeKind.edit,
    );
  }

  Future<bool> setLineStyle(MapLineStyle style) {
    final commands = _settingsCommands;
    if (commands == null) return Future.value(false);
    return _perform(
      () => commands.setLineStyle(
        mapId: mapId,
        lineStyle: style,
        expectedOwnerId: ownerId,
      ),
      kind: MapChangeKind.edit,
    );
  }

  /// Arranges the map; [sizeOf] is the canvas's real measurement of each
  /// idea, so the layout uses the sizes that are drawn.
  Future<bool> applyLayout(
    MapLayout layout, {
    required bool rtl,
    MapNodeSizeOf? sizeOf,
  }) {
    final commands = _settingsCommands;
    if (commands == null) return Future.value(false);
    return _perform(
      () => commands.applyLayout(
        mapId: mapId,
        layout: layout,
        rtl: rtl,
        sizeOf: sizeOf,
        expectedOwnerId: ownerId,
      ),
      kind: MapChangeKind.arrange,
    );
  }

  Future<bool> undo() =>
      _historyAction(_history.undo, kind: MapChangeKind.undo);
  Future<bool> redo() =>
      _historyAction(_history.redo, kind: MapChangeKind.redo);

  Future<bool> _perform(
    Future<AppResult<GraphEdit>> Function() action, {
    required MapChangeKind kind,
    bool selectNew = false,
  }) async {
    if (_busy) return false;
    _busy = true;
    _updatingLocally = true;
    _emitReady();
    final AppResult<GraphEdit> result;
    try {
      result = await action();
    } catch (_) {
      _updatingLocally = false;
      return _fail();
    } finally {
      _busy = false;
    }
    _lastFailure = result.failureOrNull;
    if (result.valueOrNull case final edit?) {
      _history.record(edit);
      if (selectNew && edit.nodes.isNotEmpty) {
        _selectedId = edit.nodes.first.after.id;
      }
      _changeKind = kind;
      _graphVersion++;
      await _refreshConfirmedGraph();
      if (_syncService != null) unawaited(_syncService.synchronize());
    }
    _updatingLocally = false;
    _emitReady();
    return result.failureOrNull == null;
  }

  Future<bool> _historyAction(
    Future<AppResult<void>> Function() action, {
    required MapChangeKind kind,
  }) async {
    if (_busy) return false;
    _busy = true;
    _updatingLocally = true;
    _emitReady();
    final AppResult<void> result;
    try {
      result = await action();
    } catch (_) {
      _updatingLocally = false;
      return _fail();
    } finally {
      _busy = false;
    }
    _lastFailure = result.failureOrNull;
    if (result.failureOrNull == null) {
      _changeKind = kind;
      _graphVersion++;
      await _refreshConfirmedGraph();
      if (_syncService != null) unawaited(_syncService.synchronize());
    }
    _updatingLocally = false;
    _emitReady();
    return result.failureOrNull == null;
  }

  /// A thrown error becomes the ordinary save failure; the editor stays alive.
  bool _fail() {
    _busy = false;
    _lastFailure = AppFailure.recoverable(
      category: AppFailureCategory.persistence,
      messageKey: 'mind_maps.error.save',
      occurredAt: DateTime.now().toUtc(),
    );
    _emitReady();
    return false;
  }

  /// The rules of the map's project while a live project holds it, else null
  /// (a free map keeps every behavior it had).
  LinkedMapRules? _rules() {
    final graph = _graph;
    final link = _link;
    return graph == null || link == null ? null : LinkedMapRules(graph, link);
  }

  /// An edit the map's project does not allow: nothing is written.
  bool _refuse() {
    _lastFailure = AppFailure.recoverable(
      category: AppFailureCategory.validation,
      messageKey: kLinkedRuleFailureKey,
      occurredAt: DateTime.now().toUtc(),
    );
    _emitReady();
    return false;
  }

  /// Whether this map can be turned into a project.
  bool get canHaveProject => _project != null;

  /// The project of this map: the live linked one, or a new one made from it
  /// (all or nothing). Null when it failed; the failure is shown.
  Future<String?> openProject() async {
    final port = _project;
    if (port == null) return null;
    final result = await port.projectOf(ownerId, mapId);
    final id = result.valueOrNull;
    if (id == null) {
      _lastFailure = result.failureOrNull;
      _emitReady();
    }
    return id;
  }

  void clearFailure() {
    _lastFailure = null;
    _emitReady();
  }

  Future<void> retrySync() async {
    await _syncService?.synchronize();
  }

  Future<void> _refreshConfirmedGraph() async {
    final read = await _repository.readGraph(ownerId: ownerId, mapId: mapId);
    if (read.valueOrNull case final graph?) {
      _graph = graph;
      if (!graph.nodes.any((node) => node.id == _selectedId)) {
        _selectedId = null;
      }
    } else if (read.failureOrNull case final failure?) {
      _lastFailure = failure;
    }
  }

  void _emitReady() {
    final graph = _graph;
    if (isClosed || _unavailable || graph == null) return;
    emit(
      MapEditorReady(
        graph: graph,
        selectedId: _selectedId,
        canUndo: _history.canUndo,
        canRedo: _history.canRedo,
        busy: _busy,
        failure: _lastFailure,
        syncStatus: _syncService?.snapshot.status ?? MapSyncStatus.idle,
        conflicts: _conflicts,
        rules: _rules(),
        changeKind: _changeKind,
        graphVersion: _graphVersion,
      ),
    );
  }

  AppFailure _failure() => AppFailure.recoverable(
    category: AppFailureCategory.persistence,
    messageKey: 'mind_maps.error.load',
    occurredAt: DateTime.now().toUtc(),
  );

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _projectSubscription?.cancel();
    await _syncSubscription?.cancel();
    await _conflictSubscription?.cancel();
    await _sessionSubscription?.cancel();
    await super.close();
  }
}
