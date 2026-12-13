import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';

import '../application/map_auto_arrange.dart';
import '../application/map_editor_history.dart';
import '../application/map_graph_commands.dart';
import '../application/map_reconciliation.dart';
import '../application/map_repository.dart';
import '../application/map_settings_commands.dart';
import '../application/map_sync_service.dart';
import '../application/map_task_link_commands.dart';
import '../application/map_task_link_port.dart';
import '../application/map_to_task_commands.dart';
import '../domain/map_node_sizing.dart';
import '../domain/mind_map.dart';
import '../domain/mind_map_node.dart';
import 'map_editor_state.dart';

final class MapEditorCubit extends Cubit<MapEditorState> {
  MapEditorCubit({
    required MapRepository repository,
    required MapGraphCommands commands,
    required MapEditorHistory history,
    required this.ownerId,
    required this.mapId,
    MapTaskLinkPort? tasks,
    MapTaskLinkCommands? taskLinks,
    MapToTaskCommands? toTask,
    MapSettingsCommands? settingsCommands,
    MapSyncService? syncService,
    MapConflictReaderPort? conflictReader,
    CloudSessionPort? session,
  }) : _repository = repository,
       _commands = commands,
       _history = history,
       _tasks = tasks,
       _taskLinks = taskLinks,
       _toTask = toTask,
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
  final MapToTaskCommands? _toTask;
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

  /// Steps this editor is adding or removing right now. The Task and the map
  /// are written one after the other, so until both are done a step with no
  /// idea (or an idea with no step) is not a difference to repair.
  final Set<String> _pendingSteps = {};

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
    Future<AppResult<GraphEdit>> add(String? stepId) => _commands.addNode(
      mapId: mapId,
      kind: kind,
      title: title,
      description: description,
      priority: priority,
      status: status,
      appearance: appearance,
      parentId: parentId,
      stepId: stepId,
      x: x,
      y: y,
      arrange: arrangeContext?.call(),
      expectedOwnerId: ownerId,
    );
    final graph = _graph;
    final taskId = graph == null ? null : _sharedTaskId(graph);
    final tasks = _tasks;
    if (taskId == null || tasks == null || title.trim().isEmpty) {
      return _perform(() => add(null), selectNew: true);
    }
    // The map shares its steps with a Task: the new idea is a new step too.
    // The step takes the idea's id, and the idea is added first.
    final stepId = _newId();
    final draft = MapStepDraft(
      id: stepId,
      text: title.trim(),
      kind: _stepKindOf(kind),
      parentId: _stepParentFor(parentId, forNote: kind == MindMapNodeKind.note),
    );
    _pendingSteps.add(stepId);
    try {
      if (!await _perform(() => add(stepId), selectNew: true, record: false)) {
        return false;
      }
      final added = await tasks.addStep(ownerId, taskId, draft);
      if (added.failureOrNull case final failure?) {
        // The idea stays, as an ordinary one, and the failure is shown.
        final idea = _ideaOfStep(stepId);
        if (idea != null) {
          await _taskLinks?.setStepLink(
            ownerId: ownerId,
            mapId: mapId,
            nodeId: idea.id,
            stepId: null,
          );
          await _refreshConfirmedGraph();
        }
        _lastFailure = failure;
        _emitReady();
        return false;
      }
      await _refreshTask(taskId);
      _emitReady();
      return true;
    } finally {
      _pendingSteps.remove(stepId);
      unawaited(_reconcileSteps());
    }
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

  Future<bool> deleteNode(String id) async {
    Future<AppResult<GraphEdit>> delete() => _commands.deleteNode(
      mapId: mapId,
      nodeId: id,
      confirmed: true,
      arrange: arrangeContext?.call(),
      expectedOwnerId: ownerId,
    );
    final stepId = _liveNode(id)?.stepId;
    final step = stepId == null ? null : _linkedTasks[stepId];
    final tasks = _tasks;
    if (stepId == null || step == null || !step.available || tasks == null) {
      return _perform(delete);
    }
    // The idea goes first, then its step with everything under it; the ideas
    // of those steps follow when the editor next compares the map and Task.
    _pendingSteps.add(stepId);
    try {
      if (!await _perform(delete, record: false)) return false;
      final removed = await tasks.removeStep(ownerId, step.stepTaskId!, stepId);
      if (removed.failureOrNull case final failure?) {
        _lastFailure = failure;
      }
      await _refreshTask(step.stepTaskId!);
      _emitReady();
      return removed.failureOrNull == null;
    } finally {
      _pendingSteps.remove(stepId);
      unawaited(_reconcileSteps());
    }
  }

  Future<bool> setParent(String child, String? parent) async {
    Future<AppResult<GraphEdit>> move() => _commands.setParent(
      mapId: mapId,
      childId: child,
      parentId: parent,
      arrange: arrangeContext?.call(),
      expectedOwnerId: ownerId,
    );
    final node = _liveNode(child);
    final stepId = node?.stepId;
    final step = stepId == null ? null : _linkedTasks[stepId];
    final tasks = _tasks;
    if (node == null ||
        stepId == null ||
        step == null ||
        !step.available ||
        tasks == null) {
      return _perform(move);
    }
    // A step follows its idea to the new group.
    final newParent = _stepParentFor(
      parent,
      forNote: node.kind == MindMapNodeKind.note,
    );
    if (!await _perform(move, record: false)) return false;
    if (newParent == step.stepParentId) return true;
    final moved = await tasks.moveStep(
      ownerId,
      step.stepTaskId!,
      stepId,
      newParent,
    );
    if (moved.failureOrNull case final failure?) _lastFailure = failure;
    await _refreshTask(step.stepTaskId!);
    _emitReady();
    return moved.failureOrNull == null;
  }

  static String _newId() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  /// Whether the map can be turned into a Task: it has no Task yet.
  bool get canTurnIntoTask {
    final graph = _graph;
    return _toTask != null &&
        graph != null &&
        _centralOf(graph)?.taskId == null;
  }

  /// «حوّلها لمهمة»: makes one Task from the map and links the two. Returns
  /// the Task's id, or null when it failed (the failure shows in the editor).
  Future<String?> turnIntoTask() async {
    final commands = _toTask;
    if (commands == null || _busy || !canTurnIntoTask) return null;
    _busy = true;
    _emitReady();
    final AppResult<String> result;
    try {
      result = await commands.turnIntoTask(ownerId: ownerId, mapId: mapId);
    } catch (_) {
      _fail();
      return null;
    } finally {
      _busy = false;
    }
    _lastFailure = result.failureOrNull;
    if (result.valueOrNull != null) {
      await _refreshConfirmedGraph();
      if (_syncService != null) unawaited(_syncService.synchronize());
    }
    _emitReady();
    return result.valueOrNull;
  }

  /// The central idea of [graph].
  MindMapNode? _centralOf(MapGraph graph) {
    for (final node in graph.nodes) {
      if (node.id == graph.map.centralNodeId && !node.isDeleted) return node;
    }
    return null;
  }

  /// The Task the map shares its steps with: the central idea's Task, when
  /// the map was made from a Task or turned into one (or has ideas linked to
  /// steps, as the first such maps had).
  String? _sharedTaskId(MapGraph graph) {
    final taskId = _centralOf(graph)?.taskId;
    if (taskId == null) return null;
    final shared =
        graph.map.settings.stepsLinked ||
        graph.nodes.any((node) => !node.isDeleted && node.stepId != null);
    return shared ? taskId : null;
  }

  MindMapNode? _ideaOfStep(String stepId) {
    for (final node in _graph?.nodes ?? const <MindMapNode>[]) {
      if (!node.isDeleted && node.stepId == stepId) return node;
    }
    return null;
  }

  static MapLinkedStepKind _stepKindOf(MindMapNodeKind kind) => switch (kind) {
    MindMapNodeKind.task => MapLinkedStepKind.step,
    MindMapNodeKind.note => MapLinkedStepKind.note,
    _ => MapLinkedStepKind.group,
  };

  static MindMapNodeKind _ideaKindOf(MapLinkedStepKind kind) => switch (kind) {
    MapLinkedStepKind.step => MindMapNodeKind.task,
    MapLinkedStepKind.group => MindMapNodeKind.branch,
    MapLinkedStepKind.note => MindMapNodeKind.note,
  };

  /// The step an idea under [parentNodeId] sits under in the Task: the top
  /// level for the central idea, the group for an idea under a group, and for
  /// a note its owner. A step holds only notes, so an idea under a step sits
  /// beside it, in the step's own group.
  String? _stepParentFor(String? parentNodeId, {required bool forNote}) {
    final graph = _graph;
    if (parentNodeId == null ||
        graph == null ||
        parentNodeId == graph.map.centralNodeId) {
      return null;
    }
    final stepId = _liveNode(parentNodeId)?.stepId;
    final entry = stepId == null ? null : _linkedTasks[stepId];
    if (stepId == null || entry == null || !entry.available) return null;
    if (forNote || entry.stepKind == MapLinkedStepKind.group) return stepId;
    return entry.stepParentId;
  }

  /// Reads [taskId] again, so the editor knows its steps right after a write
  /// instead of at the next change the Tasks list reports.
  Future<void> _refreshTask(String taskId) async {
    final tasks = _tasks;
    if (tasks == null) return;
    final refreshed = await tasks.readLinkedTask(ownerId, taskId);
    final task = refreshed.valueOrNull;
    if (task == null) return;
    _linkedTasks = {
      for (final entry in _linkedTasks.entries)
        if (entry.key != taskId && entry.value.stepTaskId != taskId)
          entry.key: entry.value,
      ...indexMapLinkedTasks([task]),
    };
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

  /// Keeps the map in line with its Task (010, 2026-12-13): an idea whose step
  /// was renamed takes the new text, an idea whose step was deleted is
  /// deleted, and a step with no idea (added in the Tasks list) gets one under
  /// the idea of its group. Nothing is changed until the map's Task is known
  /// (it may not be synced yet), and these changes are not undoable.
  ///
  /// This is the only way a change reaches the map from the Task. It writes
  /// through the graph commands, never through this cubit's own actions, so
  /// it cannot send the change back to the Task; and a second pass finds
  /// nothing to change, so the two sides settle.
  Future<void> _reconcileSteps() async {
    final graph = _graph;
    if (_reconciling ||
        _busy ||
        _unavailable ||
        graph == null ||
        !_tasksKnown) {
      return;
    }
    final centralTask = _centralOf(graph)?.taskId;
    final mapTask = centralTask == null ? null : _linkedTasks[centralTask];
    _reconciling = true;
    try {
      for (final node in graph.nodes) {
        final stepId = node.stepId;
        if (node.isDeleted ||
            stepId == null ||
            _pendingSteps.contains(stepId)) {
          continue;
        }
        final step = _linkedTasks[stepId];
        if (step == null || !step.available) {
          // Only a step that is gone from a Task that is here is deleted.
          if (mapTask == null || !mapTask.available || _busy) continue;
          await _commands.deleteNode(
            mapId: mapId,
            nodeId: node.id,
            confirmed: true,
            arrange: arrangeContext?.call(),
            expectedOwnerId: ownerId,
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
      if (mapTask != null &&
          mapTask.available &&
          _sharedTaskId(graph) == centralTask) {
        await _addIdeasForNewSteps(graph, mapTask);
      }
    } finally {
      _reconciling = false;
    }
    await _refreshConfirmedGraph();
    _emitReady();
  }

  /// Gives each step of [task] that has no idea one, in tree order so a
  /// group's idea exists before the ideas under it.
  Future<void> _addIdeasForNewSteps(MapGraph graph, MapLinkedTask task) async {
    final ideaOfStep = {
      for (final node in graph.nodes)
        if (!node.isDeleted && node.stepId != null) node.stepId!: node.id,
    };
    for (final step in task.steps) {
      if (_busy) return;
      if (ideaOfStep.containsKey(step.id) || _pendingSteps.contains(step.id)) {
        continue;
      }
      final parent = step.parentId == null
          ? graph.map.centralNodeId
          : ideaOfStep[step.parentId];
      if (parent == null) continue;
      final added = await _commands.addNode(
        mapId: mapId,
        kind: _ideaKindOf(step.kind),
        title: step.text,
        parentId: parent,
        stepId: step.id,
        arrange: arrangeContext?.call(),
        expectedOwnerId: ownerId,
      );
      final edit = added.valueOrNull;
      if (edit == null || edit.nodes.isEmpty) return;
      ideaOfStep[step.id] = edit.nodes.first.after.id;
      _stepTexts[step.id] = step.text;
    }
  }

  Future<bool> setLinkedInProgress(String nodeId) =>
      editNode(nodeId: nodeId, status: MindMapNodeStatus.inProgress);

  Future<bool> completeLinkedTask(String taskId) => _taskAction(taskId, true);
  Future<bool> reopenLinkedTask(String taskId) => _taskAction(taskId, false);

  Future<bool> _taskAction(String taskId, bool complete) async {
    final tasks = _tasks;
    if (tasks == null || _busy || _linkedTasks[taskId]?.isGroup == true) {
      return false;
    }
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
      await _refreshTask(stepTask ?? taskId);
    }
    _emitReady();
    return result.failureOrNull == null;
  }

  Future<bool> undo() => _historyAction(_history.undo);
  Future<bool> redo() => _historyAction(_history.redo);

  Future<bool> _perform(
    Future<AppResult<GraphEdit>> Function() action, {
    bool selectNew = false,
    bool record = true,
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
      // A change that also changes the Task is not undoable: undoing only the
      // map half would leave the two out of line.
      if (record) _history.record(edit);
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
    await _syncSubscription?.cancel();
    await _conflictSubscription?.cancel();
    await _sessionSubscription?.cancel();
    await super.close();
  }
}
