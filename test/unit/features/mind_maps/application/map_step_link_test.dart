import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/application/map_queries.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/application/map_task_link_port.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_cubit.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_state.dart';

import '../../../../support/mind_maps_test_support.dart';
import '../../../../support/mind_maps_widget_harness.dart';

/// 010 T139-T141: «تحويل لخريطة ذهنية» builds a map from a Task (the Task is
/// the central idea, each step a linked branch in step order), and a linked
/// step and its branch follow each other.
const _steps = [
  MapLinkedStep(id: 'step-a', text: 'Draft', completed: false),
  MapLinkedStep(id: 'step-b', text: 'Review', completed: false),
  MapLinkedStep(id: 'step-c', text: 'Send', completed: true),
];

Future<void> _settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<MapGraph> _graph(MindMapsHarness harness, String mapId) async =>
    (await harness.repo.readGraph(
      ownerId: kMindMapsTestAccountA,
      mapId: mapId,
    )).valueOrNull!;

MindMapNode _byStep(MapGraph graph, String stepId) =>
    graph.nodes.firstWhere((node) => node.stepId == stepId);

void main() {
  late FakeMapTasks tasks;
  late MindMapsHarness harness;

  setUp(() {
    tasks = FakeMapTasks()..steps = _steps;
    harness = MindMapsHarness(tasks: tasks);
  });

  tearDown(() => harness.dispose());

  Future<String> convert() async {
    final created = await harness.fromTask!.createFromTask(
      ownerId: kMindMapsTestAccountA,
      taskId: 'task',
      rtl: true,
    );
    return created.valueOrNull!.id;
  }

  group('creating a map from a task', () {
    test('the Task is the central idea and each step a linked branch, in '
        'step order', () async {
      final mapId = await convert();
      final graph = await _graph(harness, mapId);
      expect(graph.map.title, 'Write proposal');
      final central = graph.nodes.firstWhere(
        (node) => node.id == graph.map.centralNodeId,
      );
      expect(central.kind, MindMapNodeKind.central);
      expect(central.title, 'Write proposal');
      expect(central.taskId, 'task');
      expect(central.stepId, isNull);

      final branches = graph.nodes.where((n) => n.id != central.id).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      expect(
        [for (final n in branches) n.stepId],
        ['step-a', 'step-b', 'step-c'],
      );
      expect([for (final n in branches) n.title], ['Draft', 'Review', 'Send']);
      expect(branches.every((n) => n.taskId == null), isTrue);
      expect(branches.every((n) => n.kind == MindMapNodeKind.mainIdea), isTrue);
      expect(graph.parentSlots.map((slot) => slot.parentNodeId).toSet(), {
        central.id,
      });
      expect(graph.parentSlots, hasLength(3));
      // The map is arranged: the branches are not all on the centre.
      expect({
        for (final n in graph.nodes) (n.x, n.y),
      }, hasLength(graph.nodes.length));
    });

    test('a task with no steps makes a map of its central idea', () async {
      tasks.steps = const [];
      final graph = await _graph(harness, await convert());
      expect(graph.nodes, hasLength(1));
      expect(graph.nodes.single.taskId, 'task');
    });

    test('a task that is gone makes no map', () async {
      tasks.unavailable = true;
      final created = await harness.fromTask!.createFromTask(
        ownerId: kMindMapsTestAccountA,
        taskId: 'task',
        rtl: false,
      );
      expect(created.failureOrNull, isNotNull);
      expect(
        await harness.repo.watchGraphs(kMindMapsTestAccountA).first,
        isEmpty,
      );
    });

    test('the library cubit creates it and lists the new map', () async {
      final library = harness.library();
      await library.load(kMindMapsTestAccountA);
      final created = await library.createFromTask('task', rtl: true);
      expect(created.failureOrNull, isNull);
      final graph = await _graph(harness, created.valueOrNull!.id);
      expect(graph.nodes, hasLength(4));
    });
  });

  group('a linked step and its branch', () {
    late String mapId;
    late MapEditorCubit cubit;

    setUp(() async {
      mapId = await convert();
      cubit = harness.editor(mapId);
      await _settle();
    });

    MapEditorReady ready() => cubit.state as MapEditorReady;

    MindMapNodeStatus? status(String stepId) => MapQueries.visibleStatus(
      _byStep(ready().graph, stepId),
      ready().linkedTasks,
    );

    test(
      'ticking the step in the task completes its branch, and back',
      () async {
        expect(status('step-a'), MindMapNodeStatus.notStarted);
        expect(status('step-c'), MindMapNodeStatus.completed);
        await tasks.setStepCompleted('o', 'task', 'step-a', completed: true);
        await _settle();
        expect(status('step-a'), MindMapNodeStatus.completed);
        await tasks.setStepCompleted('o', 'task', 'step-a', completed: false);
        await _settle();
        expect(status('step-a'), MindMapNodeStatus.notStarted);
      },
    );

    test('completing the branch in the map ticks the step, and back', () async {
      expect(await cubit.completeLinkedTask('step-b'), isTrue);
      expect(tasks.steps.firstWhere((s) => s.id == 'step-b').completed, isTrue);
      expect(status('step-b'), MindMapNodeStatus.completed);
      expect(tasks.completes, 0, reason: 'the Task itself is untouched');
      expect(await cubit.reopenLinkedTask('step-b'), isTrue);
      expect(
        tasks.steps.firstWhere((s) => s.id == 'step-b').completed,
        isFalse,
      );
      expect(status('step-b'), MindMapNodeStatus.notStarted);
    });

    test('renaming the step renames its branch', () async {
      tasks.setSteps([
        for (final s in _steps)
          s.id == 'step-a'
              ? MapLinkedStep(id: s.id, text: 'Write draft', completed: false)
              : s,
      ]);
      await _settle();
      expect(_byStep(ready().graph, 'step-a').title, 'Write draft');
      // A second, unrelated change does not touch the title again.
      final before = _byStep(ready().graph, 'step-a').revisionId;
      tasks.publish();
      await _settle();
      expect(_byStep(ready().graph, 'step-a').revisionId, before);
    });

    test('renaming the branch renames the step', () async {
      final node = _byStep(ready().graph, 'step-b');
      expect(await cubit.editNode(nodeId: node.id, title: 'Peer review'), true);
      await _settle();
      expect(tasks.stepRenames, 1);
      expect(
        tasks.steps.firstWhere((s) => s.id == 'step-b').text,
        'Peer review',
      );
      expect(_byStep(ready().graph, 'step-b').title, 'Peer review');
    });

    test('a step deleted in the task leaves its branch as an ordinary idea, '
        'the others stay linked', () async {
      tasks.setSteps([_steps[0], _steps[2]]);
      await _settle();
      final graph = ready().graph;
      final node = graph.nodes.firstWhere((n) => n.title == 'Review');
      expect(node.stepId, isNull);
      expect(node.taskId, isNull);
      expect(graph.parentSlots, hasLength(3));
      expect(_byStep(graph, 'step-a').title, 'Draft');
      expect(_byStep(graph, 'step-c').title, 'Send');
    });

    test('a branch deleted in the map leaves its step in the task', () async {
      final node = _byStep(ready().graph, 'step-a');
      expect(await cubit.deleteNode(node.id), isTrue);
      await _settle();
      expect(tasks.steps.map((s) => s.id), ['step-a', 'step-b', 'step-c']);
      expect(ready().graph.nodes.any((n) => n.id == node.id), isFalse);
    });

    test('nothing is unlinked while the map\'s task is not known', () async {
      tasks.unavailable = true;
      tasks.publish();
      await _settle();
      expect(_byStep(ready().graph, 'step-a').stepId, 'step-a');
    });
  });
}
