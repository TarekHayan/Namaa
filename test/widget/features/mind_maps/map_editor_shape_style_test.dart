import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_state.dart';

import '../../../support/mind_maps_widget_harness.dart';

void main() {
  late MindMapsHarness harness;
  setUp(() => harness = MindMapsHarness());
  tearDown(() => harness.dispose());

  test('the editor undoes and redoes shape, reset and line style', () async {
    final map = await harness.createMap('Looks');
    final node = await harness.addNode(
      map.id,
      'A',
      parentId: map.centralNodeId,
    );
    final cubit = harness.editor(map.id);
    MapEditorReady ready() => cubit.state as MapEditorReady;
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    MapNodeShape? shape() => ready().graph.nodes
        .singleWhere((n) => n.id == node.id)
        .appearance
        .shape;

    expect(await cubit.setNodeShape(node.id, MapNodeShape.square), true);
    expect(shape(), MapNodeShape.square);
    expect(await cubit.resetNodeShape(node.id), true);
    expect(shape(), isNull);
    expect(await cubit.setLineStyle(MapLineStyle.elbow), true);
    expect(ready().graph.map.settings.lineStyle, MapLineStyle.elbow);

    expect(await cubit.undo(), true);
    expect(ready().graph.map.settings.lineStyle, MapLineStyle.curved);
    expect(await cubit.undo(), true);
    expect(shape(), MapNodeShape.square);
    expect(await cubit.undo(), true);
    expect(shape(), isNull);
    expect(await cubit.redo(), true);
    expect(shape(), MapNodeShape.square);
    expect(await cubit.redo(), true);
    expect(await cubit.redo(), true);
    expect(ready().graph.map.settings.lineStyle, MapLineStyle.elbow);
  });
}
