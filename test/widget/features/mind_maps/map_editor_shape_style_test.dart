import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_state.dart';

import '../../../support/mind_maps_widget_harness.dart';

void main() {
  late MindMapsHarness harness;
  setUp(() => harness = MindMapsHarness());
  tearDown(() => harness.dispose());

  test('the editor undoes and redoes the line style', () async {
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
    expect(node.id, isNotEmpty);
    expect(await cubit.setLineStyle(MapLineStyle.elbow), true);
    expect(ready().graph.map.settings.lineStyle, MapLineStyle.elbow);

    expect(await cubit.undo(), true);
    expect(ready().graph.map.settings.lineStyle, MapLineStyle.curved);
    expect(await cubit.redo(), true);
    expect(ready().graph.map.settings.lineStyle, MapLineStyle.elbow);
  });
}
