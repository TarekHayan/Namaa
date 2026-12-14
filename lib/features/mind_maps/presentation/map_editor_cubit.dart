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
import '../application/map_task_link_commands.dart';
import '../application/map_task_link_port.dart';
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
    MapTaskLinkPort? tasks,
    MapProjectPort? project,
    MapTaskLinkCommands? taskLinks,
    MapSettingsCommands? settingsCommands,
    MapSyncService? syncService,
    MapConflictReaderPort? conflictReader,
    CloudSessionPort? session,
  }) : _repository = repository,
       _commands = commands,
       _history = history,
       _tasks = tasks,
       _taskLinks = taskLinks,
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
    if (tasks != null) {
      _taskSubscription = tasks
          .watchAccessibleTasks(ownerId)
          .listen(
            (items) {
              _linkedTasks = indexMapLinkedTasks(items);
              _tasksKnown = true;
              _emitReady();
              unawaited(_reconcileSteps());
            },
            onError: (_, _) {
              // Keep the last known tasks so linked ideas do not all flip to
              // "unavailable" because of one failed read.
              _lastFailure = _failure();
              _emitReady();
            },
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
              _graph = graph;
              if (!graph.nodes.any((n) => n.id == _selectedId)) {
                _selectedId = null;
              }
              _emitReady();
              unawaited(_reconcileSteps());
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
  final MapTaskLinkPort? _tasks;
  final MapTaskLinkCommands? _taskLinks;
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
  StreamSubscription<List<MapLinkedTask>>? _taskSubscription;
  StreamSubscription<MapSyncSnapshot>? _syncSubscription;
  StreamSubscription<List<MapConflictView>>? _conflictSubscription;
  StreamSubscription<CloudSessionSnapshot>? _sessionSubscription;
  List<MapConflictView> _conflicts = [];
  Map<String, MapLinkedTask> _linkedTasks = {};
  bool _tasksKnown = false;
  bool _reconciling = false;

  /// The text each linked step had when the editor last compared it with its
  /// idea, so only a real change of the step is copied to the idea.
  final Map<String, String> _stepTexts = {};
  MapGraph? _graph;

  /// Tells the cubit what only the screen knows when the map arranges itself
  /// after an add, a delete or a new parent: the text direction and the size
  /// each idea is drawn at. Set by the editor screen.
  MapAutoArrange Function()? arrangeContext;
  String? _selectedId;
  AppFailure? _lastFailure;
  bool _busy = false;
  bool _unavailable = false;

  /// The map is no longer reachable (signed out or another account): stop
  /// listening so a later emission cannot bring the editor back to Ready.
  void _markUnavailable(AppFailure? failure) {
    _unavailable = true;
    _graph = null;
    _linkedTasks = {};
    _conflicts = [];
    unawaited(_subscription?.cancel());
    unawaited(_taskSubscription?.cancel());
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
    if (rules != null && parentId != null && !rules.canHold(parentId)) {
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
    // An idea linked to a step renames the step too; the step goes first so
    // the idea never gets ahead of the Task it follows.
    if (title != null && !await _renameLinkedStep(nodeId, title)) return false;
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
  );

  Future<bool> deleteNode(String id) => _perform(
    () => _commands.deleteNode(
      mapId: mapId,
      nodeId: id,
      confirmed: true,
      // On a map a project holds, deleting an idea deletes what is under it.
      cascade: _link != null,
      arrange: arrangeContext?.call(),
      expectedOwnerId: ownerId,
    ),
  );

  Future<bool> setParent(String child, String? parent) {
    final rules = _rules();
    if (rules != null && parent != null && !rules.canHold(parent)) {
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
  );

  Future<bool> updateSettings(MindMapSettings settings) => _perform(
    () => _commands.updateSettings(
      mapId: mapId,
      settings: settings,
      expectedOwnerId: ownerId,
    ),
  );

  Future<bool> saveSettings(
    MindMapSettings settings, {
    required bool rtl,
    MapNodeSizeOf? sizeOf,
  }) {
    final commands = _settingsCommands;
    final graph = _graph;
    if (commands == null || graph == null) return Future.value(false);
    final layoutChanged =
        settings.layout != graph.map.settings.layout ||
        settings.spacing != graph.map.settings.spacing;
    return _perform(
      () => layoutChanged && settings.layout != MapLayout.freeform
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
    );
  }

  MapTaskLinkPort? get taskPort => _tasks;

  Future<bool> setTaskLink(String nodeId, String? taskId) {
    final commands = _taskLinks;
    if (commands == null) return Future.value(false);
    return _perform(
      () => commands.setLink(
        ownerId: ownerId,
        mapId: mapId,
        nodeId: nodeId,
        taskId: taskId,
      ),
    );
  }

  MindMapNode? _liveNode(String nodeId) {
    for (final node in _graph?.nodes ?? const <MindMapNode>[]) {
      if (node.id == nodeId && !node.isDeleted) return node;
    }
    return null;
  }

  /// Renames the step of the idea [nodeId] (when it has one) to [title].
  Future<bool> _renameLinkedStep(String nodeId, String title) async {
    final node = _liveNode(nodeId);
    final stepId = node?.stepId;
    final tasks = _tasks;
    final step = stepId == null ? null : _linkedTasks[stepId];
    final text = title.trim();
    if (stepId == null ||
        tasks == null ||
        step == null ||
        !step.available ||
        step.title == text) {
      return true;
    }
    final result = await tasks.renameStep(
      ownerId,
      step.stepTaskId!,
      stepId,
      text,
    );
    if (result.failureOrNull != null) {
      _lastFailure = result.failureOrNull;
      _emitReady();
      return false;
    }
    _stepTexts[stepId] = text;
    return true;
  }

  /// Keeps the ideas linked to steps in line with the Task: an idea whose step
  /// was renamed takes the new text, and an idea whose step was deleted turns
  /// into an ordinary idea. Nothing is changed until the map's Task is known
  /// (it may not be synced yet), and these changes are not undoable.
  Future<void> _reconcileSteps() async {
    final graph = _graph;
    if (_reconciling ||
        _busy ||
        _unavailable ||
        graph == null ||
        !_tasksKnown) {
      return;
    }
    final central = graph.nodes.where((n) => n.id == graph.map.centralNodeId);
    final centralTask = central.isEmpty ? null : central.first.taskId;
    final mapTask = centralTask == null ? null : _linkedTasks[centralTask];
    _reconciling = true;
    try {
      for (final node in graph.nodes) {
        final stepId = node.stepId;
        if (node.isDeleted || stepId == null) continue;
        final step = _linkedTasks[stepId];
        if (step == null || !step.available) {
          // Only a step that is gone from a Task that is here is deleted.
          if (mapTask == null || !mapTask.available || _busy) continue;
          await _taskLinks?.setStepLink(
            ownerId: ownerId,
            mapId: mapId,
            nodeId: node.id,
            stepId: null,
          );
          _stepTexts.remove(stepId);
          continue;
        }
        final seen = _stepTexts[stepId];
        _stepTexts[stepId] = step.title!;
        if ((seen == null || seen != step.title) &&
            node.title != step.title &&
            !_busy) {
          await _commands.editNode(
            mapId: mapId,
            nodeId: node.id,
            title: step.title,
            expectedOwnerId: ownerId,
          );
        }
      }
    } finally {
      _reconciling = false;
    }
    await _refreshConfirmedGraph();
    _emitReady();
  }

  Future<bool> setLinkedInProgress(String nodeId) =>
      editNode(nodeId: nodeId, status: MindMapNodeStatus.inProgress);

  Future<bool> completeLinkedTask(String taskId) => _taskAction(taskId, true);
  Future<bool> reopenLinkedTask(String taskId) => _taskAction(taskId, false);

  Future<bool> _taskAction(String taskId, bool complete) async {
    final tasks = _tasks;
    if (tasks == null || _busy) return false;
    // [taskId] is a step's id when the idea is linked to a step.
    final stepTask = _linkedTasks[taskId]?.stepTaskId;
    _busy = true;
    _emitReady();
    final AppResult<void> result;
    try {
      result = stepTask != null
          ? await tasks.setStepCompleted(
              ownerId,
              stepTask,
              taskId,
              completed: complete,
            )
          : complete
          ? await tasks.complete(ownerId, taskId)
          : await tasks.reopen(ownerId, taskId);
    } catch (_) {
      return _fail();
    } finally {
      _busy = false;
    }
    _lastFailure = result.failureOrNull;
    if (result.failureOrNull == null) {
      final refreshed = await tasks.readLinkedTask(ownerId, stepTask ?? taskId);
      if (refreshed.valueOrNull case final task?) {
        _linkedTasks = {
          ..._linkedTasks,
          ...indexMapLinkedTasks([task]),
        };
      }
    }
    _emitReady();
    return result.failureOrNull == null;
  }

  Future<bool> undo() => _historyAction(_history.undo);
  Future<bool> redo() => _historyAction(_history.redo);

  Future<bool> _perform(
    Future<AppResult<GraphEdit>> Function() action, {
    bool selectNew = false,
  }) async {
    if (_busy) return false;
    _busy = true;
    _emitReady();
    final AppResult<GraphEdit> result;
    try {
      result = await action();
    } catch (_) {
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
      await _refreshConfirmedGraph();
      if (_syncService != null) unawaited(_syncService.synchronize());
    }
    _emitReady();
    return result.failureOrNull == null;
  }

  Future<bool> _historyAction(Future<AppResult<void>> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _emitReady();
    final AppResult<void> result;
    try {
      result = await action();
    } catch (_) {
      return _fail();
    } finally {
      _busy = false;
    }
    _lastFailure = result.failureOrNull;
    if (result.failureOrNull == null) {
      await _refreshConfirmedGraph();
      if (_syncService != null) unawaited(_syncService.synchronize());
    }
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
        linkedTasks: _linkedTasks,
        syncStatus: _syncService?.snapshot.status ?? MapSyncStatus.idle,
        conflicts: _conflicts,
        rules: _rules(),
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
    await _taskSubscription?.cancel();
    await _projectSubscription?.cancel();
    await _syncSubscription?.cancel();
    await _conflictSubscription?.cancel();
    await _sessionSubscription?.cancel();
    await super.close();
  }
}
