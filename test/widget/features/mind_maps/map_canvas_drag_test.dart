import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/domain/map_graph_rules.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/canvas/map_canvas.dart';

import '../../../support/mind_maps_editor_fixture.dart';
import '../../../support/mind_maps_widget_harness.dart';

void main() {
  late EditorFixture fx;

  setUp(() => fx = EditorFixture(FakeMapTasks()));
  tearDown(() => fx.harness.dispose());

  String? parentOf(String id) =>
      MapGraphRules(fx.state.graph).parentSlot(id)?.parentNodeId;

  MindMapNode saved(String id) =>
      fx.state.graph.nodes.firstWhere((node) => node.id == id);

  /// Drags [id] over [target]'s center in steps and returns the gesture, still
  /// held, so a test can look at the drop label first.
  Future<TestGesture> dragOnto(
    WidgetTester tester,
    String id,
    Finder target,
  ) async {
    final gesture = await tester.startGesture(tester.getCenter(fx.node(id)));
    final to = tester.getCenter(target);
    final from = tester.getCenter(fx.node(id));
    for (var step = 1; step <= 8; step++) {
      await gesture.moveTo(Offset.lerp(from, to, step / 8)!);
      await tester.pump();
    }
    return gesture;
  }

  testWidgets('dropping on empty canvas only moves the idea', (tester) async {
    await fx.mount(tester, size: const Size(1200, 900));
    final before = saved(fx.site.contentId);
    final gesture = await dragOnto(
      tester,
      fx.site.contentId,
      find.byKey(kMindMapCanvasKey),
    );
    await gesture.moveBy(const Offset(0, 120));
    await tester.pump();
    expect(find.byKey(kMindMapGhostKey), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    final after = saved(fx.site.contentId);
    expect(after.x, isNot(before.x));
    expect(parentOf(fx.site.contentId), fx.site.centralId);
  });

  testWidgets('a valid target is named and the drop changes the parent', (
    tester,
  ) async {
    await fx.mount(tester, size: const Size(1200, 900));
    final gesture = await dragOnto(
      tester,
      fx.site.contentId,
      fx.node(fx.site.homeId),
    );
    expect(find.text('Move under “Home page”'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(parentOf(fx.site.contentId), fx.site.homeId);
  });

  testWidgets('dropping on the central idea is allowed', (tester) async {
    await fx.mount(tester, size: const Size(1200, 900));
    final gesture = await dragOnto(
      tester,
      fx.site.homeId,
      fx.node(fx.site.centralId),
    );
    expect(find.text('Move under “Site plan”'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(parentOf(fx.site.homeId), fx.site.centralId);
  });

  testWidgets('one of its own descendants is refused and nothing changes', (
    tester,
  ) async {
    await fx.mount(tester, size: const Size(1200, 900));
    final before = saved(fx.site.designId);
    final gesture = await dragOnto(
      tester,
      fx.site.designId,
      fx.node(fx.site.homeId),
    );
    expect(find.text('Cannot move under its own branch'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(parentOf(fx.site.designId), fx.site.centralId);
    expect(saved(fx.site.designId).x, before.x);
    expect(saved(fx.site.designId).y, before.y);
  });

  testWidgets('the central idea cannot move under another idea', (
    tester,
  ) async {
    await fx.mount(tester, size: const Size(1200, 900));
    final gesture = await dragOnto(
      tester,
      fx.site.centralId,
      fx.node(fx.site.designId),
    );
    expect(
      find.text('The central idea cannot move under another idea'),
      findsOneWidget,
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(parentOf(fx.site.centralId), isNull);
    expect(saved(fx.site.centralId).x, 0);
  });

  testWidgets('dragging the central idea over empty canvas moves it', (
    tester,
  ) async {
    await fx.mount(tester, size: const Size(1200, 900));
    final gesture = await tester.startGesture(
      tester.getCenter(fx.node(fx.site.centralId)),
    );
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 60));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(saved(fx.site.centralId).y, greaterThan(40));
  });
}
