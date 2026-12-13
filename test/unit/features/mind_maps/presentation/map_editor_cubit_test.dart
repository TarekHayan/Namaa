import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/mind_maps/application/map_task_link_port.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_state.dart';

import '../../../../support/mind_maps_test_support.dart';
import '../../../../support/mind_maps_widget_harness.dart';

final class _ThrowingTasks extends FakeMapTasks {
  bool throwOnComplete = true;
  bool errorStream = false;

  @override
  Future<AppResult<void>> complete(String expectedOwner, String taskId) async {
    if (throwOnComplete) throw StateError('adapter failed');
    return super.complete(expectedOwner, taskId);
  }

  @override
  Stream<List<MapLinkedTask>> watchAccessibleTasks(String expectedOwner) {
    if (!errorStream) return super.watchAccessibleTasks(expectedOwner);
    final controller = StreamController<List<MapLinkedTask>>();
    controller.add([task, other]);
    Timer.run(() => controller.addError(StateError('boom')));
    return controller.stream;
  }
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test(
    'a thrown error becomes a failure and the editor stays usable',
    () async {
      final tasks = _ThrowingTasks();
      final harness = MindMapsHarness(tasks: tasks);
      final map = await harness.createMap('Ideas');
      final cubit = harness.editor(map.id);
      await _settle();

      expect(await cubit.completeLinkedTask('task'), false);
      var state = cubit.state as MapEditorReady;
      expect(state.busy, false);
      expect(state.failure, isNotNull);

      tasks.throwOnComplete = false;
      cubit.clearFailure();
      expect(await cubit.completeLinkedTask('task'), true);
      expect(await cubit.editNode(nodeId: map.centralNodeId, title: 'X'), true);
      state = cubit.state as MapEditorReady;
      expect(state.busy, false);
      await harness.dispose();
    },
  );

  test(
    'once unavailable, later graph emissions do not revive the editor',
    () async {
      final harness = MindMapsHarness();
      final map = await harness.createMap('Ideas');
      final cubit = harness.editor(map.id);
      await _settle();
      expect(cubit.state, isA<MapEditorReady>());

      harness.session.signOut();
      await _settle();
      expect(cubit.state, isA<MapEditorUnavailable>());
      harness.session.switchTo(kMindMapsTestAccountA);
      await harness.graph.addNode(
        mapId: map.id,
        kind: MindMapNodeKind.branch,
        title: 'Late',
      );
      await _settle();
      expect(cubit.state, isA<MapEditorUnavailable>());
      await harness.dispose();
    },
  );

  test('a task stream error keeps the last known linked tasks', () async {
    final tasks = _ThrowingTasks()..errorStream = true;
    final harness = MindMapsHarness(tasks: tasks);
    final map = await harness.createMap('Ideas');
    final cubit = harness.editor(map.id);
    await _settle();
    await _settle();
    final state = cubit.state as MapEditorReady;
    expect(state.failure, isNotNull);
    expect(state.linkedTasks.keys, containsAll(['task', 'other']));
    await harness.dispose();
  });
}
