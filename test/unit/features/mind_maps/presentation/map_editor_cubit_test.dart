import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_state.dart';

import '../../../../support/mind_maps_test_support.dart';
import '../../../../support/mind_maps_widget_harness.dart';

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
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
}
