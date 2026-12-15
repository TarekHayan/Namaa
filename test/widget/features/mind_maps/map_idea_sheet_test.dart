import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/features/mind_maps/domain/map_graph_rules.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';

import '../../../support/mind_maps_editor_fixture.dart';

void main() {
  late EditorFixture fx;

  setUp(() => fx = EditorFixture());
  tearDown(() => fx.harness.dispose());

  MindMapNode saved(String id) =>
      fx.state.graph.nodes.firstWhere((node) => node.id == id);

  String? parentOf(String id) =>
      MapGraphRules(fx.state.graph).parentSlot(id)?.parentNodeId;

  /// Opens the sheet of [id] from the selection bar (a phone) or the toolbar.
  Future<void> openSheet(WidgetTester tester, String id) async {
    await tester.tap(fx.node(id));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kMindMapEditKey));
    await tester.pumpAndSettle();
    expect(find.byKey(kMindMapIdeaSheetKey), findsOneWidget);
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(kMindMapNodeSaveKey));
    await tester.tap(find.byKey(kMindMapNodeSaveKey));
    await tester.pumpAndSettle();
  }

  group('content, status and priority', () {
    testWidgets('«حفظ» saves them together', (tester) async {
      await fx.mount(tester);
      await openSheet(tester, fx.site.designId);
      expect(find.text('Main idea'), findsOneWidget);
      await tester.enterText(
        find.byKey(kMindMapIdeaTitleFieldKey),
        'Visual design',
      );
      await tester.ensureVisible(find.byKey(kMindMapAppearanceToggleKey));
      await tester.tap(find.byKey(kMindMapAppearanceToggleKey));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(kMindMapIdeaDescriptionKey),
        'Colors and type',
      );
      await tester.pumpAndSettle();
      // Nothing is saved before «حفظ».
      expect(saved(fx.site.designId).title, 'Design');
      await save(tester);
      expect(find.byKey(kMindMapIdeaSheetKey), findsNothing);
      final node = saved(fx.site.designId);
      expect(node.title, 'Visual design');
      expect(node.description, 'Colors and type');
    });

    testWidgets('a blank title is refused', (tester) async {
      await fx.mount(tester);
      await openSheet(tester, fx.site.designId);
      await tester.enterText(find.byKey(kMindMapIdeaTitleFieldKey), '  ');
      await save(tester);
      expect(find.byKey(kMindMapIdeaTitleErrorKey), findsOneWidget);
      expect(find.byKey(kMindMapIdeaSheetKey), findsOneWidget);
      expect(saved(fx.site.designId).title, 'Design');
    });

    testWidgets('closing with changes asks before discarding them', (
      tester,
    ) async {
      await fx.mount(tester);
      await openSheet(tester, fx.site.designId);
      await tester.enterText(find.byKey(kMindMapIdeaTitleFieldKey), 'Changed');
      await tester.tap(find.byKey(kMindMapIdeaCancelKey));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.byKey(kMindMapIdeaKeepKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapIdeaSheetKey), findsOneWidget);
      await tester.tap(find.byKey(kMindMapIdeaCloseKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapIdeaDiscardKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapIdeaSheetKey), findsNothing);
      expect(saved(fx.site.designId).title, 'Design');
    });

    testWidgets('closing without changes does not ask', (tester) async {
      await fx.mount(tester);
      await openSheet(tester, fx.site.designId);
      await tester.tap(find.byKey(kMindMapIdeaCancelKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapIdeaSheetKey), findsNothing);
    });

    testWidgets('the central idea has no parent row and no delete', (
      tester,
    ) async {
      await fx.mount(tester);
      await openSheet(tester, fx.site.centralId);
      expect(find.byKey(kMindMapParentPickerKey), findsNothing);
      expect(find.byKey(kMindMapSheetDeleteKey), findsNothing);
      expect(find.text('Central idea'), findsOneWidget);
    });
  });

  group('links', () {
    testWidgets('the sheet has no task link section (011 FR-029)', (
      tester,
    ) async {
      await fx.mount(tester);
      await openSheet(tester, fx.site.designId);
      await tester.ensureVisible(find.byKey(kMindMapAppearanceToggleKey));
      await tester.tap(find.byKey(kMindMapAppearanceToggleKey));
      await tester.pumpAndSettle();
      expect(find.text('Linked task'), findsNothing);
      expect(find.text('Link a task'), findsNothing);
      expect(find.text('Links'), findsOneWidget);
    });

    testWidgets('the parent chooser offers only valid parents', (tester) async {
      await fx.mount(tester);
      await openSheet(tester, fx.site.designId);
      await tester.ensureVisible(find.byKey(kMindMapAppearanceToggleKey));
      await tester.tap(find.byKey(kMindMapAppearanceToggleKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(kMindMapParentPickerKey));
      expect(find.text('Site plan'), findsWidgets);
      await tester.tap(find.byKey(kMindMapParentPickerKey));
      await tester.pumpAndSettle();
      // «Home page» is Design's own child and Design is itself: not offered.
      expect(
        find.byKey(ValueKey('mind-map-parent-${fx.site.homeId}')),
        findsNothing,
      );
      expect(
        find.byKey(ValueKey('mind-map-parent-${fx.site.designId}')),
        findsNothing,
      );
      expect(
        find.byKey(ValueKey('mind-map-parent-${fx.site.contentId}')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('mind-map-parent-${fx.site.centralId}')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('mind-map-parent-independent')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(ValueKey('mind-map-parent-${fx.site.contentId}')),
      );
      await tester.pumpAndSettle();
      expect(parentOf(fx.site.designId), fx.site.centralId);
      await save(tester);
      expect(parentOf(fx.site.designId), fx.site.contentId);
    });

    testWidgets('«مستقلة» detaches the idea from its parent', (tester) async {
      await fx.mount(tester);
      await openSheet(tester, fx.site.designId);
      await tester.ensureVisible(find.byKey(kMindMapAppearanceToggleKey));
      await tester.tap(find.byKey(kMindMapAppearanceToggleKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(kMindMapParentPickerKey));
      await tester.tap(find.byKey(kMindMapParentPickerKey));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('mind-map-parent-independent')),
      );
      await tester.pumpAndSettle();
      await save(tester);
      expect(parentOf(fx.site.designId), isNull);
    });

    testWidgets('a side link is removed only after saving', (tester) async {
      await fx.seed();
      await fx.harness.sideLink(
        fx.site.mapId,
        fx.site.designId,
        fx.site.contentId,
      );
      await fx.mount(tester);
      await openSheet(tester, fx.site.designId);
      await tester.ensureVisible(find.byKey(kMindMapAppearanceToggleKey));
      await tester.tap(find.byKey(kMindMapAppearanceToggleKey));
      await tester.pumpAndSettle();
      final remove = find.byKey(
        ValueKey('mind-map-unlink-${fx.site.contentId}'),
      );
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await tester.pumpAndSettle();
      expect(remove, findsNothing);
      expect(fx.state.graph.sideLinks, hasLength(1));
      await save(tester);
      expect(fx.state.graph.sideLinks, isEmpty);
    });
  });

  group('appearance', () {
    testWidgets('picking each of the six colors stores its value', (
      tester,
    ) async {
      const expected = [
        0xFF336A88,
        0xFF76557E,
        0xFF8A4F62,
        0xFF885346,
        0xFF77602D,
        0xFF397054,
      ];
      for (var i = 0; i < 6; i++) {
        await fx.mount(tester);
        await openSheet(tester, fx.site.contentId);
        await tester.ensureVisible(find.byKey(kMindMapAppearanceToggleKey));
        await tester.tap(find.byKey(kMindMapAppearanceToggleKey));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('mind_map_color_6')), findsNothing);
        final swatch = find.byKey(ValueKey('mind_map_color_$i'));
        await tester.ensureVisible(swatch);
        await tester.tap(swatch);
        await tester.pumpAndSettle();
        await save(tester);
        expect(saved(fx.site.contentId).appearance.argb, expected[i]);
      }
    });

    testWidgets('is collapsed, previews live and saves the choices', (
      tester,
    ) async {
      await fx.mount(tester);
      await openSheet(tester, fx.site.contentId);
      await tester.ensureVisible(find.byKey(kMindMapAppearanceToggleKey));
      expect(find.byKey(const ValueKey('mind_map_color_0')), findsNothing);
      await tester.tap(find.byKey(kMindMapAppearanceToggleKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('mind_map_color_3')),
      );
      await tester.tap(find.byKey(const ValueKey('mind_map_color_3')));
      await tester.pumpAndSettle();
      final before = saved(fx.site.contentId).appearance;
      await save(tester);
      final appearance = saved(fx.site.contentId).appearance;
      expect(appearance.argb, AppMapColors.storedArgb(3));
      expect(find.byKey(const ValueKey('mind_map_shape_pill')), findsNothing);
      expect(find.byKey(const ValueKey('mind_map_size_large')), findsNothing);
      // There is no icon choice any more, and the saved icon stays as it was.
      expect(find.byKey(const ValueKey('mind_map_icon_moon')), findsNothing);
      expect(find.byKey(const ValueKey('mind_map_icon_none')), findsNothing);
      expect(appearance.icon, before.icon);
    });

    testWidgets('with no color chosen the kind default is marked and a pick '
        'wins', (tester) async {
      // The seeded idea is a main idea: blue (swatch 0) is its default.
      await fx.mount(tester);
      await openSheet(tester, fx.site.contentId);
      expect(
        saved(fx.site.contentId).appearance.argb,
        MapNodeAppearance.notChosenArgb,
      );
      await tester.ensureVisible(find.byKey(kMindMapAppearanceToggleKey));
      await tester.tap(find.byKey(kMindMapAppearanceToggleKey));
      await tester.pumpAndSettle();
      Finder swatch(int i) => find.byKey(ValueKey('mind_map_color_$i'));
      bool selected(int i) =>
          tester.getSemantics(swatch(i)).flagsCollection.isSelected ==
          Tristate.isTrue;
      expect(selected(0), isTrue);
      expect(selected(1), isFalse);
      await tester.ensureVisible(swatch(1));
      await tester.tap(swatch(1));
      await tester.pumpAndSettle();
      expect(selected(1), isTrue);
      expect(selected(0), isFalse);
      await save(tester);
      expect(
        saved(fx.site.contentId).appearance.argb,
        AppMapColors.storedArgb(1),
      );
    });
  });

  group('delete', () {
    testWidgets('asks inside the sheet and deletes at once', (tester) async {
      await fx.mount(tester);
      await openSheet(tester, fx.site.contentId);
      await tester.ensureVisible(find.byKey(kMindMapAppearanceToggleKey));
      await tester.tap(find.byKey(kMindMapAppearanceToggleKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(kMindMapSheetDeleteKey));
      await tester.tap(find.byKey(kMindMapSheetDeleteKey));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      await tester.ensureVisible(find.byKey(kMindMapSheetDeleteCancelKey));
      await tester.tap(find.byKey(kMindMapSheetDeleteCancelKey));
      await tester.pumpAndSettle();
      expect(fx.state.graph.nodes, hasLength(4));
      await tester.ensureVisible(find.byKey(kMindMapSheetDeleteKey));
      await tester.tap(find.byKey(kMindMapSheetDeleteKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(kMindMapSheetDeleteConfirmKey));
      await tester.tap(find.byKey(kMindMapSheetDeleteConfirmKey));
      await tester.pumpAndSettle();
      expect(fx.state.graph.nodes, hasLength(3));
      expect(find.byKey(kMindMapIdeaSheetKey), findsNothing);
    });
  });

  group('wide screens', () {
    testWidgets('a sheet below 720 px and a popover from 720 px', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(900, 800));
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapEditKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapIdeaSheetKey), findsOneWidget);
      expect(find.byKey(kMindMapIdeaPanelKey), findsOneWidget);
    });

    testWidgets('a side panel from 1100 px that follows the selection', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1300, 900));
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapEditKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapIdeaPanelKey), findsOneWidget);
      expect(
        tester.getSize(find.byKey(kMindMapIdeaPanelKey)).width,
        AppMapSizes.ideaPopoverWidth,
      );
      expect(
        tester
            .widget<TextField>(find.byKey(kMindMapIdeaTitleFieldKey))
            .controller!
            .text,
        'Design',
      );
      // The canvas stays interactive: another idea switches the panel.
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(kMindMapIdeaTitleFieldKey))
            .controller!
            .text,
        'Content',
      );
      expect(fx.state.selectedId, fx.site.contentId);
    });

    testWidgets('the panel asks before another idea replaces unsaved edits', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1300, 900));
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapEditKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(kMindMapIdeaTitleFieldKey), 'Edited');
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(fx.state.selectedId, fx.site.designId);
      await tester.tap(find.byKey(kMindMapIdeaKeepKey));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(kMindMapIdeaTitleFieldKey))
            .controller!
            .text,
        'Edited',
      );
    });

    testWidgets('the panel closes with its button', (tester) async {
      await fx.mount(tester, size: const Size(1300, 900));
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapEditKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapIdeaCancelKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapIdeaPanelKey), findsNothing);
    });
  });

  group('looks', () {
    for (final locale in ['en', 'ar']) {
      testWidgets('$locale at 320 px and 200%', (tester) async {
        await fx.seed();
        await fx.harness.sideLink(
          fx.site.mapId,
          fx.site.designId,
          fx.site.contentId,
        );
        await fx.mount(
          tester,
          size: const Size(320, 640),
          locale: Locale(locale),
          textScale: 2,
        );
        await openSheet(tester, fx.site.contentId);
        await tester.ensureVisible(find.byKey(kMindMapAppearanceToggleKey));
        await tester.tap(find.byKey(kMindMapAppearanceToggleKey));
        await tester.pumpAndSettle();
        expect(tester.takeException()?.toString(), isNull);
      });
    }
  });
}
