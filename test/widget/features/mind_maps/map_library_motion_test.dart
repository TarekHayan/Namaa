import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/mind_maps_strings_adapter.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_cubit.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_state.dart';

import '../../../support/mind_maps_test_support.dart';
import '../../../support/mind_maps_widget_harness.dart';

void main() {
  late MindMapsHarness harness;
  late MapLibraryCubit cubit;

  setUp(() {
    harness = MindMapsHarness();
    cubit = harness.library();
  });
  tearDown(() => harness.dispose());

  /// A grid row of no height is not "on stage" for the finders, so look past
  /// that.
  Finder slot(String id) => find.byKey(
    ValueKey<Object>(ValueKey('mind-map-card-$id')),
    skipOffstage: false,
  );
  Finder card(String id) =>
      find.byKey(ValueKey('mind-map-card-$id'), skipOffstage: false);

  Future<void> ms(WidgetTester tester, int ms) =>
      tester.pump(Duration(milliseconds: ms));

  double opacityOf(WidgetTester tester, String id) {
    final finder = find.descendant(
      of: slot(id),
      matching: find.byType(Opacity, skipOffstage: false),
    );
    return finder.evaluate().isEmpty
        ? 1
        : (finder.evaluate().first.widget as Opacity).opacity;
  }

  Future<List<String>> mount(WidgetTester tester) async {
    final ids = [
      for (final title in ['One', 'Two', 'Three'])
        (await harness.createMap(title)).id,
    ];
    await pumpMapsApp(
      tester,
      MapLibraryScreen(
        cubit: cubit,
        ownerId: kMindMapsTestAccountA,
        stringsResolver: resolveMindMapsStrings,
      ),
    );
    return ids;
  }

  String idOf(String title) => (cubit.state as MapLibraryReady).maps
      .firstWhere((summary) => summary.map.title == title)
      .map
      .id;

  testWidgets('a deleted map card fades 100 ms, then its place closes 160 ms', (
    tester,
  ) async {
    await mount(tester);
    final doomed = idOf('Two');
    final height = tester.getSize(slot(doomed)).height;
    final top = tester.getTopLeft(slot(doomed)).dy;
    final others = [
      for (final summary in (cubit.state as MapLibraryReady).maps)
        if (summary.map.id != doomed) summary.map.id,
    ];
    final after = {for (final id in others) id: tester.getTopLeft(card(id)).dy};
    await cubit.delete(doomed, confirmed: true);
    await tester.pump();
    await tester.pump();
    expect(card(doomed), findsOneWidget);

    await ms(tester, 50);
    expect(
      opacityOf(tester, doomed),
      closeTo(1 - AppMotion.accelerate.transform(0.5), 0.05),
    );
    await ms(tester, 110);
    final open = 1 - AppMotion.standard.transform(0.5);
    expect(tester.getSize(slot(doomed)).height, closeTo(open * height, 1.5));

    await ms(tester, 120);
    await tester.pump();
    expect(card(doomed), findsNothing);
    for (final id in others) {
      final was = after[id]!;
      expect(
        tester.getTopLeft(card(id)).dy,
        anyOf(closeTo(was, 1.5), closeTo(was - height, 1.5)),
        reason: '$id from $top',
      );
    }
  });

  testWidgets('an added map card opens its place, then fades in', (
    tester,
  ) async {
    await mount(tester);
    final id = (await cubit.create('Four', null)).valueOrNull!.id;
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(tester.getSize(slot(id)).height, closeTo(0, 1));
    expect(opacityOf(tester, id), closeTo(0, 0.01));
    await ms(tester, 100);
    expect(tester.getSize(slot(id)).height, greaterThan(1));
    await ms(tester, 300);
    expect(opacityOf(tester, id), 1);
    expect(tester.getSize(slot(id)).height, greaterThan(40));
  });

  // The signed-in session of a trial run is a stream that can be heard once, so
  // building the editor a second time while it opens stops the app.
  for (final reduced in [false, true]) {
    testWidgets('opening a map builds its editor once, reduced: $reduced', (
      tester,
    ) async {
      if (reduced) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }
      await mount(tester);
      for (var round = 0; round < 2; round++) {
        await tester.tap(card(idOf('Two')));
        await tester.pump();
        await ms(tester, 60);
        final editor = tester.state(find.byType(MapEditorScreen));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.state(find.byType(MapEditorScreen)), same(editor));
        await tester.tap(find.byKey(kMindMapBackKey));
        await tester.pumpAndSettle();
        expect(find.byType(MapEditorScreen), findsNothing);
      }
    });
  }
}
