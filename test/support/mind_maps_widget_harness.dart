/// A widget-test harness for the Mind Maps screens: an in-memory graph store
/// behind the real commands and cubits, a controllable Tasks port, and a
/// `pump` that mounts a screen in the Achieve world with the app's themes.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/mind_maps/application/map_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_editor_history.dart';
import 'package:namma_project/features/mind_maps/application/map_from_task_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_graph_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_project_port.dart';
import 'package:namma_project/features/mind_maps/application/map_reconciliation.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/application/map_settings_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_task_link_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_task_link_port.dart';
import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_cubit.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_cubit.dart';

import 'mind_maps_test_support.dart';

/// An in-memory store with the streams of the real repository. Persistence
/// and rollback are tested against Drift separately.
final class MemoryMapRepository implements MapRepository {
  final StreamController<void> _changes = StreamController<void>.broadcast(
    sync: true,
  );
  final Map<String, MindMap> _maps = {};
  final Map<String, MindMapNode> _nodes = {};
  final Map<String, ParentSlot> _slots = {};
  final Map<String, SideLink> _links = {};

  /// Makes the next commit fail, as a store that cannot write.
  bool failCommits = false;

  MapGraph? _snapshot(String ownerId, String mapId) {
    final map = _maps[mapId];
    if (map == null || map.ownerId != ownerId || map.isDeleted) return null;
    final nodes = _nodes.values
        .where((node) => node.mapId == mapId && !node.isDeleted)
        .toList();
    final ids = nodes.map((node) => node.id).toSet();
    return MapGraph(
      map: map,
      nodes: nodes,
      parentSlots: _slots.values.where(
        (slot) =>
            slot.mapId == mapId &&
            !slot.isDeleted &&
            ids.contains(slot.childNodeId) &&
            ids.contains(slot.parentNodeId),
      ),
      sideLinks: _links.values.where(
        (link) =>
            link.mapId == mapId &&
            !link.isDeleted &&
            ids.contains(link.firstNodeId) &&
            ids.contains(link.secondNodeId),
      ),
    );
  }

  List<MapGraph> _owned(String ownerId) => [
    for (final id in _maps.keys) ?_snapshot(ownerId, id),
  ];

  @override
  Future<AppResult<MapGraph?>> readGraph({
    required String ownerId,
    required String mapId,
  }) async => AppResult.success(_snapshot(ownerId, mapId));

  @override
  Stream<MapGraph?> watchGraph({
    required String ownerId,
    required String mapId,
  }) => Stream.multi((controller) {
    final subscription = _changes.stream.listen(
      (_) => controller.add(_snapshot(ownerId, mapId)),
    );
    controller.add(_snapshot(ownerId, mapId));
    controller.onCancel = subscription.cancel;
  });

  @override
  Stream<List<MapGraph>> watchGraphs(String ownerId) =>
      Stream.multi((controller) {
        final subscription = _changes.stream.listen(
          (_) => controller.add(_owned(ownerId)),
        );
        controller.add(_owned(ownerId));
        controller.onCancel = subscription.cancel;
      });

  @override
  Future<AppResult<void>> commit(MapWriteBatch batch) async {
    if (failCommits) {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.persistence,
          messageKey: 'mind_maps.test.write',
          occurredAt: DateTime.utc(2026),
        ),
      );
    }
    if (!await batch.verifyOwner()) throw StateError('owner changed');
    for (final change in batch.maps) {
      _maps[change.value.id] = change.value;
    }
    for (final change in batch.nodes) {
      _nodes[change.value.id] = change.value;
    }
    for (final change in batch.parentSlots) {
      _slots[change.value.id] = change.value;
    }
    for (final change in batch.sideLinks) {
      _links[change.value.id] = change.value;
    }
    _changes.add(null);
    return const AppResult.success(null);
  }

  Future<void> close() => _changes.close();
}

/// A Tasks port the test controls: a linked task and another one to choose.
class FakeMapTasks implements MapTaskLinkPort {
  final StreamController<List<MapLinkedTask>> _changes =
      StreamController<List<MapLinkedTask>>.broadcast(sync: true);
  bool completed = false;
  bool unavailable = false;
  bool pickerFails = false;
  int completes = 0;
  int reopens = 0;

  /// The linked task's checklist steps, in order. Tests change them with
  /// [setSteps]; the port's step actions change them too.
  List<MapLinkedStep> steps = const [];

  /// Replaces the steps and tells the watchers, as a Task edit would.
  void setSteps(List<MapLinkedStep> value) {
    steps = value;
    publish();
  }

  MapLinkedTask get task => unavailable
      ? const MapLinkedTask.unavailable('task')
      : MapLinkedTask.available(
          id: 'task',
          title: 'Write proposal',
          completed: completed,
          completionChangedAt: DateTime.utc(2026),
          steps: steps,
        );

  MapLinkedTask get other => MapLinkedTask.available(
    id: 'other',
    title: 'Other task',
    completed: false,
    completionChangedAt: DateTime.utc(2026),
  );

  void publish() => _changes.add([task, other]);

  @override
  Future<AppResult<void>> ensurePickerReady(String expectedOwner) async =>
      pickerFails
      ? AppResult.failure(
          AppFailure.recoverable(
            category: AppFailureCategory.persistence,
            messageKey: 'mind_maps.test.picker',
            occurredAt: DateTime.utc(2026),
          ),
        )
      : const AppResult.success(null);

  @override
  Stream<List<MapLinkedTask>> watchAccessibleTasks(String expectedOwner) {
    late StreamController<List<MapLinkedTask>> controller;
    StreamSubscription<List<MapLinkedTask>>? subscription;
    controller = StreamController<List<MapLinkedTask>>(
      onListen: () {
        subscription = _changes.stream.listen(controller.add);
        controller.add([task, other]);
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<AppResult<MapLinkedTask>> readLinkedTask(
    String expectedOwner,
    String taskId,
  ) async => AppResult.success(taskId == 'task' ? task : other);

  @override
  Future<AppResult<void>> setStepCompleted(
    String expectedOwner,
    String taskId,
    String stepId, {
    required bool completed,
  }) async {
    stepCompletions++;
    setSteps([
      for (final step in steps)
        step.id == stepId
            ? MapLinkedStep(id: step.id, text: step.text, completed: completed)
            : step,
    ]);
    return const AppResult.success(null);
  }

  int stepCompletions = 0;
  int stepRenames = 0;

  @override
  Future<AppResult<void>> renameStep(
    String expectedOwner,
    String taskId,
    String stepId,
    String text,
  ) async {
    stepRenames++;
    setSteps([
      for (final step in steps)
        step.id == stepId
            ? MapLinkedStep(id: step.id, text: text, completed: step.completed)
            : step,
    ]);
    return const AppResult.success(null);
  }

  @override
  Future<AppResult<void>> complete(String expectedOwner, String taskId) async {
    completed = true;
    completes++;
    publish();
    return const AppResult.success(null);
  }

  @override
  Future<AppResult<void>> reopen(String expectedOwner, String taskId) async {
    completed = false;
    reopens++;
    publish();
    return const AppResult.success(null);
  }

  Future<void> close() => _changes.close();
}

/// The ids of the map [MindMapsHarness.seedSite] builds.
final class SiteMap {
  const SiteMap({
    required this.mapId,
    required this.centralId,
    required this.designId,
    required this.contentId,
    required this.homeId,
  });

  final String mapId;
  final String centralId;
  final String designId;
  final String contentId;
  final String homeId;
}

/// The whole fixture of a Mind Maps widget test.
final class MindMapsHarness {
  MindMapsHarness({this.tasks}) {
    commands = MapCommands(
      repository: repo,
      session: session,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    );
    graph = MapGraphCommands(
      repository: repo,
      session: session,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    );
  }

  final FakeMapTasks? tasks;
  final MindMapsTestSession session = MindMapsTestSession();
  final MindMapsTestIds ids = MindMapsTestIds();
  final MindMapsTestClock clock = MindMapsTestClock();
  final MemoryMapRepository repo = MemoryMapRepository();
  late final MapCommands commands;
  late final MapGraphCommands graph;

  /// Makes a map from a Task (null without a Tasks port).
  late final MapFromTaskCommands? fromTask = tasks == null
      ? null
      : MapFromTaskCommands(
          repository: repo,
          tasks: tasks!,
          session: session,
          nextId: ids.nextOperationId,
          nowUtc: clock.nextVersion,
        );
  final List<MapEditorCubit> _editors = [];
  final List<MapLibraryCubit> _libraries = [];

  Future<MindMap> createMap(String title, {String? description}) async =>
      (await commands.createMap(
        title: title,
        description: description,
      )).valueOrNull!;

  /// Adds an idea through the real command and returns it.
  Future<MindMapNode> addNode(
    String mapId,
    String title, {
    String? parentId,
    MindMapNodeKind kind = MindMapNodeKind.branch,
    double x = 0,
    double y = 0,
    String? description,
    MapNodeAppearance? appearance,
    MindMapNodeStatus status = MindMapNodeStatus.notStarted,
  }) async {
    final edit = (await graph.addNode(
      mapId: mapId,
      kind: kind,
      title: title,
      description: description,
      parentId: parentId,
      x: x,
      y: y,
      appearance: appearance,
      status: status,
    )).valueOrNull!;
    return edit.nodes.first.after;
  }

  /// A small map: «Site plan» with «Design» (holding «Home page») and
  /// «Content» under it, laid out in a row.
  Future<SiteMap> seedSite() async {
    final map = await createMap('Site plan');
    final design = await addNode(
      map.id,
      'Design',
      kind: MindMapNodeKind.mainIdea,
      parentId: map.centralNodeId,
      x: 250,
      y: -90,
    );
    final content = await addNode(
      map.id,
      'Content',
      kind: MindMapNodeKind.mainIdea,
      parentId: map.centralNodeId,
      x: 250,
      y: 90,
    );
    final home = await addNode(
      map.id,
      'Home page',
      parentId: design.id,
      x: 500,
      y: -90,
    );
    return SiteMap(
      mapId: map.id,
      centralId: map.centralNodeId,
      designId: design.id,
      contentId: content.id,
      homeId: home.id,
    );
  }

  Future<void> sideLink(String mapId, String a, String b) async {
    await graph.setSideLink(
      mapId: mapId,
      firstId: a,
      secondId: b,
      connected: true,
    );
  }

  Future<void> link(String mapId, String nodeId, String? taskId) async {
    final port = tasks!;
    await MapTaskLinkCommands(
      repository: repo,
      tasks: port,
      session: session,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    ).setLink(
      ownerId: kMindMapsTestAccountA,
      mapId: mapId,
      nodeId: nodeId,
      taskId: taskId,
    );
  }

  MapEditorCubit editor(
    String mapId, {
    MapConflictReaderPort? conflicts,
    MapProjectPort? project,
  }) {
    final cubit = MapEditorCubit(
      project: project,
      repository: repo,
      commands: graph,
      history: MapEditorHistory(
        repository: repo,
        session: session,
        ownerId: kMindMapsTestAccountA,
        mapId: mapId,
        nextId: ids.nextOperationId,
        nowUtc: clock.nextVersion,
      ),
      settingsCommands: MapSettingsCommands(
        repository: repo,
        session: session,
        nextId: ids.nextOperationId,
        nowUtc: clock.nextVersion,
      ),
      tasks: tasks,
      taskLinks: tasks == null
          ? null
          : MapTaskLinkCommands(
              repository: repo,
              tasks: tasks!,
              session: session,
              nextId: ids.nextOperationId,
              nowUtc: clock.nextVersion,
            ),
      session: session,
      conflictReader: conflicts,
      ownerId: kMindMapsTestAccountA,
      mapId: mapId,
    );
    _editors.add(cubit);
    return cubit;
  }

  MapLibraryCubit library() {
    final cubit = MapLibraryCubit(
      repository: repo,
      commands: commands,
      session: session,
      tasks: tasks,
      fromTask: fromTask,
    );
    _libraries.add(cubit);
    return cubit;
  }

  Future<void> dispose() async {
    // Closing a cubit that listens to a fake stream is not awaited: under the
    // test's fake clock the cancel only completes once the test has ended.
    for (final cubit in _editors) {
      if (!cubit.isClosed) unawaited(cubit.close());
    }
    for (final cubit in _libraries) {
      if (!cubit.isClosed) unawaited(cubit.close());
    }
    unawaited(tasks?.close());
    await session.dispose();
    unawaited(repo.close());
  }
}

/// Mounts [home] in the Achieve world. [size] is the window, [locale] the
/// language ('ar' is right to left), [textScale] the
/// user's text size.
Future<void> pumpMapsApp(
  WidgetTester tester,
  Widget home, {
  Size size = const Size(390, 844),
  Locale locale = const Locale('en'),
  double textScale = 1,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      theme: AppTheme.namaa,
      supportedLocales: FoundationLocalizations.supportedLocales,
      localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      home: AppWorldTheme(world: AppWorld.achieve, child: home),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// A project that holds a map, for the editor's tests: it answers with a fixed
/// link and counts what was asked of it.
final class FakeMapProject implements MapProjectPort {
  FakeMapProject({
    required this.projectId,
    required this.projectName,
    Set<String> tickable = const {},
    this.linkedMaps = const {},
  }) : _link = MapProjectLink(
         projectId: projectId,
         projectName: projectName,
         tickable: tickable,
       );

  final String projectId;
  final String projectName;
  MapProjectLink _link;
  final StreamController<MapProjectLink?> _changes =
      StreamController<MapProjectLink?>.broadcast();
  int opened = 0;

  /// The maps the library shows as held by a project.
  final Set<String> linkedMaps;

  void tickableIs(Set<String> ids) {
    _link = MapProjectLink(
      projectId: projectId,
      projectName: projectName,
      tickable: ids,
    );
    _changes.add(_link);
  }

  @override
  Stream<MapProjectLink?> watch(String ownerId, String mapId) async* {
    yield _link;
    yield* _changes.stream;
  }

  @override
  Stream<Set<String>> watchLinkedMaps(String ownerId) =>
      Stream.value(linkedMaps);

  @override
  Future<AppResult<String>> projectOf(String ownerId, String mapId) async {
    opened++;
    return AppResult.success(projectId);
  }
}
