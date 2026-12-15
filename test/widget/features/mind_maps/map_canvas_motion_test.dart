import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/canvas/map_canvas.dart';
import 'package:namma_project/features/mind_maps/presentation/canvas/map_edge_painter.dart';

import '../../../support/mind_maps_editor_fixture.dart';

void main() {
  late EditorFixture fx;

  setUp(() => fx = EditorFixture());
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
    testWidgets('grows from its parent, 260 ms after 120 ms, and draws its '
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
      expect(
        scaleOf(tester, ads),
        closeTo(AppMotion.mapAddSlideFromScale, 0.001),
      );
      expect(lines(tester)[ads]!.draw, closeTo(0, 0.001));

      // 120 ms: the delay is over, the idea has not started; the line is half drawn.
      await ms(tester, 120);
      expect(opacityOf(tester, ads), closeTo(0, 0.001));
      expect(scaleOf(tester, ads), closeTo(AppMotion.mapAddFromScale, 0.01));
      final line120 = AppMotion.standard.transform(120 / 240);
      expect(lines(tester)[ads]!.draw, closeTo(line120, 0.01));

      // 170 ms: half way through the 340 ms slide from parent.
      await ms(tester, 50);
      final slideHalf = AppMotion.standard.transform(0.5);
      final middle = centerOf(tester, ads);

      // 250 ms: half way through the idea's 260 ms grow (120 + 130).
      await ms(tester, 80);
      final half = AppMotion.standard.transform(0.5);
      expect(opacityOf(tester, ads), closeTo(half, 0.01));
      expect(
        scaleOf(tester, ads),
        closeTo(
          AppMotion.mapAddFromScale + (1 - AppMotion.mapAddFromScale) * half,
          0.01,
        ),
      );
      expect(lines(tester)[ads]!.draw, closeTo(1, 0.01));

      await tester.pumpAndSettle();
      final place = centerOf(tester, ads);
      expect(opacityOf(tester, ads), 1);
      expect(
        (middle - Offset.lerp(parent, place, slideHalf)!).distance,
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
    testWidgets('shrinks into its parent, 200 ms, and its line is erased', (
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

      await ms(tester, 100);
      final half = AppMotion.standard.transform(0.5);
      expect(opacityOf(tester, home), closeTo(1 - half, 0.01));
      expect(
        scaleOf(tester, home),
        closeTo(1 - (1 - AppMotion.mapDeleteToScale) * half, 0.01),
      );
      expect(
        (centerOf(tester, home) - Offset.lerp(from, parent, half)!).distance,
        lessThan(1.5),
      );
      expect(lines(tester)[home]!.draw, closeTo(1 - half, 0.01));

      await ms(tester, 101);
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

    testWidgets('with reduced motion it fades in place, 100 ms', (
      tester,
    ) async {
      reduceMotion(tester);
      // The motion under test is the idea's own; the others stay put.
      fx.keepPositions = true;
      await fx.mount(tester, size: const Size(1200, 900));
      final home = fx.site.homeId;
      final from = centerOf(tester, home);
      await fx.cubit.deleteNode(home);
      await tester.pump();
      await ms(tester, 50);
      expect(opacityOf(tester, home), closeTo(0.5, 0.02));
      expect(scaleOf(tester, home), 1);
      expect(centerOf(tester, home), from);
      await ms(tester, 51);
      await tester.pump();
      expect(fx.node(home), findsNothing);
    });
  });

  group('a new arrangement', () {
    testWidgets('moves every idea in a straight line, 420 ms, with its '
        'size unchanged', (tester) async {
      await fx.mount(tester, size: const Size(1200, 900));
      final ids = [fx.site.designId, fx.site.contentId, fx.site.homeId];
      final sizes = {for (final id in ids) id: tester.getSize(fx.node(id))};
      await fx.cubit.applyLayout(MapLayout.tree, rtl: false);
      await tester.pump();
      // The view re-fits after the first frame; measure from the next one.
      await ms(tester, 1);
      final start = {for (final id in ids) id: centerOf(tester, id)};
      await ms(tester, 209);
      final middle = {for (final id in ids) id: centerOf(tester, id)};
      await ms(tester, 211);
      final end = {for (final id in ids) id: centerOf(tester, id)};
      await tester.pumpAndSettle();
      final place = {for (final id in ids) id: centerOf(tester, id)};

      final left = 1 - AppMotion.standard.transform(210 / 420);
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
    testWidgets('after a delete the others fold then glide to the arranged '
        'places, 200 ms + 260 ms', (tester) async {
      await fx.mount(tester, size: const Size(1200, 900));
      final ids = [fx.site.designId, fx.site.contentId];
      await fx.cubit.deleteNode(fx.site.homeId);
      await tester.pump();
      await ms(tester, 1);
      final start = {for (final id in ids) id: centerOf(tester, id)};
      await ms(tester, 329);
      final middle = {for (final id in ids) id: centerOf(tester, id)};
      await tester.pumpAndSettle();
      final place = {for (final id in ids) id: centerOf(tester, id)};
      final left = 1 - AppMotion.standard.transform(130 / 260);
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
      await fx.cubit.setAutoArrange(false);
      await tester.pump();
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
