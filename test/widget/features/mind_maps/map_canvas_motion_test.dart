import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/canvas/map_canvas.dart';
import 'package:namma_project/features/mind_maps/presentation/canvas/map_edge_painter.dart';

import '../../../support/mind_maps_editor_fixture.dart';
import '../../../support/mind_maps_widget_harness.dart';

void main() {
  late EditorFixture fx;

  setUp(() => fx = EditorFixture(FakeMapTasks()));
  tearDown(() => fx.harness.dispose());

  Future<void> ms(WidgetTester tester, int ms) =>
      tester.pump(Duration(milliseconds: ms));

  Offset centerOf(WidgetTester tester, String id) =>
      tester.getCenter(fx.node(id));

  String idOf(String title) => fx.state.graph.nodes
      .firstWhere((node) => node.title == title && !node.isDeleted)
      .id;

  /// What the lines are doing now, by child idea.
  Map<String, MapEdgeMotion> lines(WidgetTester tester) =>
      (tester.widget<CustomPaint>(find.byKey(kMindMapEdgesKey)).painter!
              as MapEdgePainter)
          .motion;

  double opacityOf(WidgetTester tester, String id) => tester
      .widget<Opacity>(
        find.descendant(of: fx.node(id), matching: find.byType(Opacity)).first,
      )
      .opacity;

  double scaleOf(WidgetTester tester, String id) => tester
      .widget<Transform>(
        find
            .descendant(of: fx.node(id), matching: find.byType(Transform))
            .first,
      )
      .transform
      .entry(0, 0);

  Future<void> addAds(WidgetTester tester) async {
    await fx.cubit.addNode(
      kind: MindMapNodeKind.branch,
      title: 'Ads',
      parentId: fx.site.designId,
      x: 500,
      y: -230,
    );
    await tester.pump();
  }

  void reduceMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  group('a new idea', () {
    testWidgets('grows from its parent, 200 ms after 40 ms, and draws its '
        'line', (tester) async {
      // The motion under test is the idea's own; the others stay put.
      fx.keepPositions = true;
      await fx.mount(tester, size: const Size(1200, 900));
      final parent = centerOf(tester, fx.site.designId);
      await addAds(tester);
      final ads = idOf('Ads');

      // The first frame: at the parent's centre, small and invisible.
      expect((centerOf(tester, ads) - parent).distance, lessThan(1));
      expect(opacityOf(tester, ads), closeTo(0, 0.001));
      expect(scaleOf(tester, ads), closeTo(AppMotion.mapIdeaFromScale, 0.001));
      expect(lines(tester)[ads]!.draw, closeTo(0, 0.001));

      // 40 ms: the delay is over, the idea has not started; the line has.
      await ms(tester, 40);
      expect(opacityOf(tester, ads), closeTo(0, 0.001));
      final line40 = AppMotion.standard.transform(40 / 200);
      expect(lines(tester)[ads]!.draw, closeTo(line40, 0.01));

      // 140 ms: the idea is half way through its own 200 ms.
      await ms(tester, 100);
      final half = AppMotion.standard.transform(0.5);
      expect(opacityOf(tester, ads), closeTo(half, 0.01));
      expect(
        scaleOf(tester, ads),
        closeTo(
          AppMotion.mapIdeaFromScale + (1 - AppMotion.mapIdeaFromScale) * half,
          0.01,
        ),
      );
      final middle = centerOf(tester, ads);
      expect(
        lines(tester)[ads]!.draw,
        closeTo(AppMotion.standard.transform(140 / 200), 0.01),
      );

      await tester.pumpAndSettle();
      final place = centerOf(tester, ads);
      expect(opacityOf(tester, ads), 1);
      expect(
        (middle - Offset.lerp(parent, place, half)!).distance,
        lessThan(1.5),
      );
      expect(lines(tester), isEmpty);
    });

    testWidgets('with reduced motion it fades in place, 100 ms', (
      tester,
    ) async {
      reduceMotion(tester);
      // The motion under test is the idea's own; the others stay put.
      fx.keepPositions = true;
      await fx.mount(tester, size: const Size(1200, 900));
      await addAds(tester);
      final ads = idOf('Ads');
      final place = centerOf(tester, ads);
      expect(opacityOf(tester, ads), 0);
      await ms(tester, 50);
      expect(opacityOf(tester, ads), closeTo(0.5, 0.02));
      expect(scaleOf(tester, ads), 1);
      expect(centerOf(tester, ads), place);
      expect(lines(tester)[ads]!.opacity, closeTo(0.5, 0.02));
      expect(lines(tester)[ads]!.draw, 1);
      await ms(tester, 51);
      await tester.pump();
      expect(lines(tester), isEmpty);
    });
  });

  group('a deleted idea', () {
    testWidgets('shrinks into its parent, 160 ms, and its line is erased', (
      tester,
    ) async {
      // The motion under test is the idea's own; the others stay put.
      fx.keepPositions = true;
      await fx.mount(tester, size: const Size(1200, 900));
      final home = fx.site.homeId;
      final from = centerOf(tester, home);
      final parent = centerOf(tester, fx.site.designId);
      await fx.cubit.deleteNode(home);
      await tester.pump();

      expect(fx.node(home), findsOneWidget);
      expect(opacityOf(tester, home), 1);
      expect(scaleOf(tester, home), 1);
      expect(lines(tester)[home]!.draw, 1);

      await ms(tester, 80);
      final half = AppMotion.accelerate.transform(0.5);
      expect(opacityOf(tester, home), closeTo(1 - half, 0.01));
      expect(
        scaleOf(tester, home),
        closeTo(1 - (1 - AppMotion.mapIdeaFromScale) * half, 0.01),
      );
      expect(
        (centerOf(tester, home) - Offset.lerp(from, parent, half)!).distance,
        lessThan(1.5),
      );
      expect(lines(tester)[home]!.draw, closeTo(1 - half, 0.01));

      await ms(tester, 81);
      await tester.pump();
      expect(fx.node(home), findsNothing);
      expect(lines(tester), isEmpty);
    });

    testWidgets('a leaving idea takes no touches', (tester) async {
      await fx.mount(tester, size: const Size(1200, 900));
      await fx.cubit.deleteNode(fx.site.homeId);
      await tester.pump();
      await ms(tester, 20);
      expect(
        find.descendant(
          of: fx.node(fx.site.homeId),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('with reduced motion it fades in place, 80 ms', (tester) async {
      reduceMotion(tester);
      // The motion under test is the idea's own; the others stay put.
      fx.keepPositions = true;
      await fx.mount(tester, size: const Size(1200, 900));
      final home = fx.site.homeId;
      final from = centerOf(tester, home);
      await fx.cubit.deleteNode(home);
      await tester.pump();
      await ms(tester, 40);
      expect(opacityOf(tester, home), closeTo(0.5, 0.02));
      expect(scaleOf(tester, home), 1);
      expect(centerOf(tester, home), from);
      await ms(tester, 41);
      await tester.pump();
      expect(fx.node(home), findsNothing);
    });
  });

  group('a new arrangement', () {
    testWidgets('moves every idea in a straight line, 320 ms, with its '
        'size unchanged', (tester) async {
      await fx.mount(tester, size: const Size(1200, 900));
      final ids = [fx.site.designId, fx.site.contentId, fx.site.homeId];
      final sizes = {for (final id in ids) id: tester.getSize(fx.node(id))};
      await fx.cubit.applyLayout(MapLayout.tree, rtl: false);
      await tester.pump();
      // The view re-fits after the first frame; measure from the next one.
      await ms(tester, 1);
      final start = {for (final id in ids) id: centerOf(tester, id)};
      await ms(tester, 159);
      final middle = {for (final id in ids) id: centerOf(tester, id)};
      await ms(tester, 161);
      final end = {for (final id in ids) id: centerOf(tester, id)};
      await tester.pumpAndSettle();
      final place = {for (final id in ids) id: centerOf(tester, id)};

      final left = 1 - AppMotion.standard.transform(160 / 320);
      var moved = 0;
      for (final id in ids) {
        final from = start[id]! - place[id]!;
        if (from.distance > 4) moved++;
        // Half way in time it has covered the standard curve's share of the
        // straight way.
        expect(
          ((middle[id]! - place[id]!) - from * left).distance,
          lessThan(3),
          reason: id,
        );
        expect((end[id]! - place[id]!).distance, lessThan(1.5), reason: id);
        expect(tester.getSize(fx.node(id)), sizes[id], reason: id);
      }
      expect(moved, greaterThan(0));
    });

    testWidgets('with reduced motion the ideas jump', (tester) async {
      reduceMotion(tester);
      await fx.mount(tester, size: const Size(1200, 900));
      await fx.cubit.applyLayout(MapLayout.tree, rtl: false);
      await tester.pump();
      await ms(tester, 1);
      final first = centerOf(tester, fx.site.homeId);
      await tester.pumpAndSettle();
      expect(centerOf(tester, fx.site.homeId), first);
    });
  });

  group('auto-arrange', () {
    testWidgets('after a delete the others glide to the arranged places, '
        '320 ms', (tester) async {
      await fx.mount(tester, size: const Size(1200, 900));
      final ids = [fx.site.designId, fx.site.contentId];
      await fx.cubit.deleteNode(fx.site.homeId);
      await tester.pump();
      await ms(tester, 1);
      final start = {for (final id in ids) id: centerOf(tester, id)};
      await ms(tester, 159);
      final middle = {for (final id in ids) id: centerOf(tester, id)};
      await tester.pumpAndSettle();
      final place = {for (final id in ids) id: centerOf(tester, id)};
      final left = 1 - AppMotion.standard.transform(160 / 320);
      var moved = 0;
      for (final id in ids) {
        final from = start[id]! - place[id]!;
        if (from.distance > 4) moved++;
        expect(
          ((middle[id]! - place[id]!) - from * left).distance,
          lessThan(3),
          reason: id,
        );
      }
      expect(moved, greaterThan(0));
    });
  });

  group('dragging', () {
    testWidgets('an idea moved by hand stays instant', (tester) async {
      await fx.mount(tester, size: const Size(1200, 900));
      final id = fx.site.contentId;
      final gesture = await tester.startGesture(centerOf(tester, id));
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, 14));
        await tester.pump();
      }
      await gesture.up();
      await tester.pump();
      await tester.pump();
      final dropped = centerOf(tester, id);
      expect(lines(tester), isEmpty);
      await ms(tester, 100);
      expect(centerOf(tester, id), dropped);
      await tester.pumpAndSettle();
      expect(centerOf(tester, id), dropped);
    });
  });

  testWidgets('opening a map plays no motion', (tester) async {
    await fx.mount(tester, size: const Size(1200, 900));
    expect(lines(tester), isEmpty);
    final home = centerOf(tester, fx.site.homeId);
    await ms(tester, 100);
    expect(lines(tester), isEmpty);
    expect(centerOf(tester, fx.site.homeId), home);
  });
}
