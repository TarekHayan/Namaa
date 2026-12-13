import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/mind_maps_strings_adapter.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/features/mind_maps/application/map_reconciliation.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/widgets/map_sheet.dart';

import '../../../support/mind_maps_editor_fixture.dart';
import '../../../support/mind_maps_widget_harness.dart';

void main() {
  late FakeMapTasks tasks;
  late EditorFixture fx;

  /// The distance between two ideas on screen: it grows with the zoom.
  double spread(WidgetTester tester) =>
      (tester.getCenter(fx.node(fx.site.centralId)) -
              tester.getCenter(fx.node(fx.site.homeId)))
          .distance;

  setUp(() {
    tasks = FakeMapTasks();
    fx = EditorFixture(tasks);
  });
  tearDown(() => fx.harness.dispose());

  group('top bar', () {
    testWidgets('wide: title, progress, undo, redo, arrange and appearance', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 800));
      expect(find.byKey(kMindMapEditorKey), findsOneWidget);
      expect(find.text('Site plan'), findsWidgets);
      expect(find.text('0 of 4 · 0%'), findsOneWidget);
      expect(find.text('Arrange · Radial'), findsOneWidget);
      expect(find.text('Map appearance'), findsOneWidget);
      expect(find.text('All maps'), findsOneWidget);
      expect(find.byKey(kMindMapMoreKey), findsNothing);
      expect(
        tester
            .widget<IconButton>(
              find.descendant(
                of: find.byKey(kMindMapUndoKey),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('phone: back and a ⋮ that holds arrange and appearance', (
      tester,
    ) async {
      await fx.mount(tester);
      expect(find.byKey(kMindMapApplyLayoutKey), findsNothing);
      expect(find.byKey(kMindMapSettingsKey), findsNothing);
      await tester.tap(find.byKey(kMindMapMoreKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapArrangeMenuKey), findsOneWidget);
      for (final name in ['Radial', 'Tree', 'Horizontal', 'Vertical', 'Free']) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.byKey(kMindMapMenuAppearanceKey), findsOneWidget);
    });

    testWidgets('choosing an arrangement applies it and marks it', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 800));
      await tester.tap(find.byKey(kMindMapApplyLayoutKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mind_map_arrange_tree')));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapArrangeMenuKey), findsNothing);
      expect(fx.state.graph.map.settings.layout, MapLayout.tree);
      expect(find.text('Arrange · Tree'), findsOneWidget);
    });

    testWidgets('the arrange menu closes on a tap away and on Escape', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 800));
      await tester.tap(find.byKey(kMindMapApplyLayoutKey));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(kMindMapArrangeBarrierKey),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapArrangeMenuKey), findsNothing);
    });

    testWidgets('undo and redo follow the map edits', (tester) async {
      await fx.mount(tester, size: const Size(1200, 800));
      await fx.cubit.editNode(nodeId: fx.site.designId, title: 'Looks');
      await tester.pumpAndSettle();
      expect(find.text('Looks'), findsOneWidget);
      await tester.tap(find.byKey(kMindMapUndoKey));
      await tester.pumpAndSettle();
      expect(find.text('Design'), findsOneWidget);
      await tester.tap(find.byKey(kMindMapRedoKey));
      await tester.pumpAndSettle();
      expect(find.text('Looks'), findsOneWidget);
    });

    testWidgets('the title opens the map sheet and saves a new title', (
      tester,
    ) async {
      var submitted = '';
      await fx.mount(
        tester,
        size: const Size(1200, 800),
        onSubmitMap: (title, description) async {
          submitted = title;
          return true;
        },
      );
      await tester.tap(find.byKey(kMindMapTitleKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMapSheetKey), findsOneWidget);
      await tester.enterText(find.byKey(kMapLibraryTitleFieldKey), 'Renamed');
      await tester.tap(find.byKey(kMapLibrarySaveKey));
      await tester.pumpAndSettle();
      expect(submitted, 'Renamed');
    });
  });

  group('map appearance', () {
    testWidgets(
      'saves the background and spacing, and keeps the stored defaults',
      (tester) async {
        await fx.mount(tester, size: const Size(1200, 900));
        await tester.tap(find.byKey(kMindMapSettingsKey));
        await tester.pumpAndSettle();
        expect(find.byKey(kMapAppearanceSheetKey), findsOneWidget);
        final before = fx.state.graph.map.settings;
        await tester.tap(
          find.byKey(const ValueKey('mind_map_background_grid')),
        );
        await tester.ensureVisible(find.byKey(kMapSpacingSliderKey));
        await tester.pumpAndSettle();
        await tester.drag(
          find.byKey(kMapSpacingSliderKey),
          const Offset(80, 0),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(kMapAppearanceSaveKey));
        await tester.pumpAndSettle();
        final settings = fx.state.graph.map.settings;
        expect(settings.backgroundPattern, MapCanvasPattern.grid);
        expect(settings.defaultNode.argb, before.defaultNode.argb);
        expect(settings.defaultConnection.pattern, MapLinePattern.solid);
        expect(
          settings.defaultConnection.width,
          before.defaultConnection.width,
        );
        expect(settings.spacing, greaterThan(120));
        expect(find.byKey(kMapAppearanceSheetKey), findsNothing);
      },
    );

    testWidgets('has no new-idea color, link look or thickness section', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 900));
      await tester.tap(find.byKey(kMindMapSettingsKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMapAppearanceSheetKey), findsOneWidget);
      expect(find.text('Color of new ideas'), findsNothing);
      expect(find.text('Style of new links'), findsNothing);
      expect(find.text('Solid'), findsNothing);
      expect(find.text('Dashed'), findsNothing);
      expect(find.text('Dotted'), findsNothing);
      for (var i = 0; i < 6; i++) {
        expect(find.byKey(ValueKey('mind_map_new_color_$i')), findsNothing);
      }
      for (final name in const ['solid', 'dashed', 'dotted']) {
        expect(find.byKey(ValueKey('mind_map_line_$name')), findsNothing);
      }
      for (final width in const ['1.5', '2.5', '4.0']) {
        expect(find.byKey(ValueKey('mind_map_width_$width')), findsNothing);
      }
      // What stays: the background, the line shape and the spacing.
      expect(find.text('Line shape'), findsOneWidget);
      expect(find.byKey(kMapSpacingSliderKey), findsOneWidget);
    });

    testWidgets('does not offer the arrangement, and asks before discarding', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 900));
      await tester.tap(find.byKey(kMindMapSettingsKey));
      await tester.pumpAndSettle();
      expect(find.text('Radial'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('mind_map_background_dots')));
      await tester.tap(find.byKey(kMapAppearanceCancelKey));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.byKey(kMapAppearanceDiscardKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMapAppearanceSheetKey), findsNothing);
      expect(
        fx.state.graph.map.settings.backgroundPattern,
        MapCanvasPattern.theme,
      );
    });
  });

  group('selection', () {
    testWidgets('phone: only «add main idea» until something is selected', (
      tester,
    ) async {
      await fx.mount(tester);
      expect(find.byKey(kMindMapSelectionBarKey), findsOneWidget);
      expect(find.text('Add main idea'), findsOneWidget);
      expect(find.byKey(kMindMapEditKey), findsNothing);
      expect(find.byKey(kMindMapLinkKey), findsNothing);
    });

    testWidgets('phone: the central idea has add, edit and link only', (
      tester,
    ) async {
      await fx.mount(tester);
      await tester.tap(fx.node(fx.site.centralId));
      await tester.pumpAndSettle();
      expect(find.text('Add main idea'), findsOneWidget);
      expect(find.byKey(kMindMapEditKey), findsOneWidget);
      expect(find.byKey(kMindMapLinkKey), findsOneWidget);
      expect(find.byIcon(AppIcons.more), findsNothing);
    });

    testWidgets('phone: another idea gets «add branch» and no ⋮ menu', (
      tester,
    ) async {
      await fx.mount(tester);
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      expect(find.text('Add branch'), findsOneWidget);
      expect(find.byKey(kMindMapEditKey), findsOneWidget);
      expect(find.byKey(kMindMapLinkKey), findsOneWidget);
      expect(find.byIcon(AppIcons.more), findsNothing);
      expect(find.text('Add sibling'), findsNothing);
    });

    testWidgets('phone: the Delete key asks inside the bar and then deletes', (
      tester,
    ) async {
      await fx.mount(tester);
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      expect(
        find.text('Delete this idea? Its children stay as independent ideas.'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      await tester.tap(find.byKey(kMindMapDeleteCancelKey));
      await tester.pumpAndSettle();
      expect(fx.state.graph.nodes, hasLength(4));
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapDeleteConfirmKey));
      await tester.pumpAndSettle();
      expect(fx.state.graph.nodes, hasLength(3));
    });

    testWidgets('a tap on empty canvas clears the selection', (tester) async {
      await fx.mount(tester);
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      expect(fx.state.selectedId, fx.site.designId);
      await tester.tapAt(const Offset(20, 130));
      await tester.pumpAndSettle();
      expect(fx.state.selectedId, isNull);
    });

    testWidgets('wide: a toolbar above the idea and the «+» handle', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 800));
      expect(find.byKey(kMindMapToolbarKey), findsNothing);
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapToolbarKey), findsOneWidget);
      expect(find.byKey(kMindMapHandleKey), findsOneWidget);
      final toolbar = tester.getRect(find.byKey(kMindMapToolbarKey));
      final idea = tester.getRect(fx.node(fx.site.designId));
      expect(toolbar.bottom, lessThan(idea.top));
      // The handle sits on the outer edge, in the direction children grow.
      final handle = tester.getCenter(find.byKey(kMindMapHandleKey));
      expect(handle.dx, greaterThan(idea.right));
      await tester.tap(find.byKey(kMindMapHandleKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapQuickAddCardKey), findsOneWidget);
      expect(find.byKey(kMindMapToolbarKey), findsNothing);
    });

    testWidgets('wide: the toolbar has no ⋮ menu; the Delete key confirms', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 800));
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapToolbarKey), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(kMindMapToolbarKey),
          matching: find.byIcon(AppIcons.more),
        ),
        findsNothing,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapDeleteConfirmKey));
      await tester.pumpAndSettle();
      expect(fx.state.graph.nodes, hasLength(3));
    });

    testWidgets('wide: the handle is on the other side in Arabic', (
      tester,
    ) async {
      await fx.mount(
        tester,
        size: const Size(1200, 800),
        locale: const Locale('ar'),
      );
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      final idea = tester.getRect(fx.node(fx.site.designId));
      expect(
        tester.getCenter(find.byKey(kMindMapHandleKey)).dx,
        lessThan(idea.left),
      );
    });
  });

  group('quick add', () {
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byKey(kMindMapNodeTitleFieldKey), text);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    MindMapNode byTitle(String title) =>
        fx.state.graph.nodes.firstWhere((node) => node.title == title);

    testWidgets('from the central idea: main idea chips, brainstorming loop', (
      tester,
    ) async {
      // The free slot of the field is under test, not the arrangement.
      fx.keepPositions = true;
      await fx.mount(tester);
      await tester.tap(find.byKey(kMindMapAddNodeKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapQuickAddDockKey), findsOneWidget);
      expect(find.text('Main idea'), findsOneWidget);
      expect(find.text('Task'), findsOneWidget);
      expect(find.text('Note'), findsOneWidget);
      expect(find.text('Under “Site plan”'), findsOneWidget);
      expect(find.byKey(kMindMapPlaceholderKey), findsOneWidget);
      await type(tester, 'Marketing');
      final first = byTitle('Marketing');
      expect(first.kind, MindMapNodeKind.mainIdea);
      expect(
        fx.state.graph.parentSlots
            .singleWhere((slot) => slot.childNodeId == first.id)
            .parentNodeId,
        fx.site.centralId,
      );
      expect(first.x, greaterThan(0));
      expect(fx.state.selectedId, first.id);
      // The field stays open for another child of the same parent.
      expect(find.byKey(kMindMapNodeTitleFieldKey), findsOneWidget);
      expect(find.text('Next idea title…'), findsOneWidget);
      await type(tester, 'Launch');
      final second = byTitle('Launch');
      expect(
        fx.state.graph.parentSlots
            .singleWhere((slot) => slot.childNodeId == second.id)
            .parentNodeId,
        fx.site.centralId,
      );
      expect(
        (second.x - first.x).abs() + (second.y - first.y).abs(),
        greaterThan(40),
      );
    });

    testWidgets('under another idea the first kind is «branch»', (
      tester,
    ) async {
      fx.keepPositions = true;
      await fx.mount(tester);
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapAddNodeKey));
      await tester.pumpAndSettle();
      expect(find.text('Branch'), findsOneWidget);
      expect(find.text('Under “Design”'), findsOneWidget);
      await type(tester, 'Colors');
      expect(byTitle('Colors').kind, MindMapNodeKind.branch);
      expect(byTitle('Colors').x, greaterThan(250));
    });

    testWidgets('the task and note chips set the kind', (tester) async {
      await fx.mount(tester);
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapAddNodeKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mind_map_quick_kind_task')));
      await tester.pumpAndSettle();
      await type(tester, 'Buy fonts');
      expect(byTitle('Buy fonts').kind, MindMapNodeKind.task);
      await tester.tap(find.byKey(const ValueKey('mind_map_quick_kind_note')));
      await tester.pumpAndSettle();
      await type(tester, 'Ask the client');
      expect(byTitle('Ask the client').kind, MindMapNodeKind.note);
    });

    testWidgets('a blank title closes the field and saves nothing', (
      tester,
    ) async {
      await fx.mount(tester);
      await tester.tap(find.byKey(kMindMapAddNodeKey));
      await tester.pumpAndSettle();
      await type(tester, '   ');
      expect(find.byKey(kMindMapNodeTitleFieldKey), findsNothing);
      expect(fx.state.graph.nodes, hasLength(4));
    });

    testWidgets('Escape and a tap away close it', (tester) async {
      await fx.mount(tester);
      await tester.tap(find.byKey(kMindMapAddNodeKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(kMindMapNodeTitleFieldKey), 'Half');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapNodeTitleFieldKey), findsNothing);
      expect(fx.state.graph.nodes, hasLength(4));
      await tester.tap(find.byKey(kMindMapAddNodeKey));
      await tester.pumpAndSettle();
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapNodeTitleFieldKey), findsNothing);
    });

    testWidgets('wide: a card beside the dashed spot, same loop', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 800));
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapAddNodeKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapQuickAddCardKey), findsOneWidget);
      final spot = tester.getRect(find.byKey(kMindMapPlaceholderKey));
      final card = tester.getRect(find.byKey(kMindMapQuickAddCardKey));
      expect(card.left, greaterThan(spot.center.dx));
      await type(tester, 'Photos');
      expect(byTitle('Photos').kind, MindMapNodeKind.branch);
    });
  });

  group('auto-arrange', () {
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byKey(kMindMapNodeTitleFieldKey), text);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    Map<String, Offset> positions() => {
      for (final n in fx.state.graph.nodes)
        if (!n.isDeleted) n.id: Offset(n.x, n.y),
    };

    testWidgets('the arrange menu holds the switch, on by default', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 800));
      expect(fx.state.graph.map.settings.autoArrange, isTrue);
      await tester.tap(find.byKey(kMindMapApplyLayoutKey));
      await tester.pumpAndSettle();
      expect(find.text('Auto-arrange'), findsOneWidget);
      expect(
        tester.widget<Switch>(find.byKey(kMindMapAutoArrangeKey)).value,
        isTrue,
      );
      await tester.tap(find.byKey(kMindMapAutoArrangeKey));
      await tester.pumpAndSettle();
      expect(fx.state.graph.map.settings.autoArrange, isFalse);
      expect(
        tester.widget<Switch>(find.byKey(kMindMapAutoArrangeKey)).value,
        isFalse,
      );
      // The choice only saves; nothing moved.
      expect(positions()[fx.site.designId], const Offset(250, -90));
    });

    testWidgets('adding an idea arranges the map again, and undo puts it '
        'back', (tester) async {
      await fx.mount(tester);
      final before = positions();
      await tester.tap(find.byKey(kMindMapAddNodeKey));
      await tester.pumpAndSettle();
      await type(tester, 'Marketing');
      final after = positions();
      expect(after.length, before.length + 1);
      expect(after[fx.site.designId], isNot(before[fx.site.designId]));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await fx.cubit.undo();
      await tester.pumpAndSettle();
      expect(positions(), before);
    });

    testWidgets('with it off an add moves nothing', (tester) async {
      await fx.mount(tester);
      await fx.cubit.setAutoArrange(false);
      final before = positions();
      await tester.tap(find.byKey(kMindMapAddNodeKey));
      await tester.pumpAndSettle();
      await type(tester, 'Marketing');
      final after = positions();
      for (final entry in before.entries) {
        expect(after[entry.key], entry.value, reason: entry.key);
      }
    });

    testWidgets('deleting an idea arranges the rest, and undo restores', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 800));
      final before = positions();
      await fx.cubit.deleteNode(fx.site.homeId);
      await tester.pumpAndSettle();
      final after = positions();
      expect(after.containsKey(fx.site.homeId), isFalse);
      expect(after[fx.site.designId], isNot(before[fx.site.designId]));
      await fx.cubit.undo();
      await tester.pumpAndSettle();
      expect(positions(), before);
    });
  });

  group('rename in place', () {
    Future<void> doubleTap(WidgetTester tester, String id) async {
      await tester.tap(fx.node(id));
      await tester.tap(fx.node(id));
      await tester.pumpAndSettle();
    }

    testWidgets('a double tap turns the title into a field', (tester) async {
      await fx.mount(tester);
      await doubleTap(tester, fx.site.designId);
      final field = find.descendant(
        of: fx.node(fx.site.designId),
        matching: find.byType(TextField),
      );
      expect(field, findsOneWidget);
      await tester.enterText(field, 'Visual design');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Visual design'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('a blank title is refused with a line under the field', (
      tester,
    ) async {
      await fx.mount(tester);
      await doubleTap(tester, fx.site.designId);
      await tester.enterText(find.byType(TextField), '  ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Write the idea’s title'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(
        fx.state.graph.nodes.any((node) => node.title == 'Design'),
        isTrue,
      );
    });

    testWidgets('Escape cancels and F2 starts it from the keyboard', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 800));
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.f2);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Never saved');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Content'), findsOneWidget);
    });
  });

  group('status marks', () {
    testWidgets('a map idea cycles through the three states', (tester) async {
      await fx.mount(tester);
      final badge = find.byKey(
        ValueKey('mind-map-node-status-badge-${fx.site.contentId}'),
      );
      MindMapNodeStatus status() => fx.state.graph.nodes
          .firstWhere((node) => node.id == fx.site.contentId)
          .status;
      await tester.tap(badge);
      await tester.pumpAndSettle();
      expect(status(), MindMapNodeStatus.inProgress);
      await tester.tap(badge);
      await tester.pumpAndSettle();
      expect(status(), MindMapNodeStatus.completed);
      expect(find.text('1 of 4 · 25%'), findsOneWidget);
      await tester.tap(badge);
      await tester.pumpAndSettle();
      expect(status(), MindMapNodeStatus.notStarted);
    });

    testWidgets('the central idea has no status mark', (tester) async {
      await fx.mount(tester);
      expect(
        find.byKey(ValueKey('mind-map-node-status-badge-${fx.site.centralId}')),
        findsNothing,
      );
    });

    testWidgets('a linked idea completes the real task, with an undo toast', (
      tester,
    ) async {
      await fx.seed();
      await fx.harness.link(fx.site.mapId, fx.site.contentId, 'task');
      await fx.mount(tester);
      final badge = find.byKey(
        ValueKey('mind-map-node-status-badge-${fx.site.contentId}'),
      );
      await tester.tap(badge);
      await tester.pumpAndSettle();
      expect(tasks.completes, 1);
      expect(find.text('Task “Write proposal” is done'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
      // It never passes through «in progress».
      expect(
        fx.state.graph.nodes
            .firstWhere((node) => node.id == fx.site.contentId)
            .status,
        MindMapNodeStatus.notStarted,
      );
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(tasks.reopens, 1);
      expect(tasks.completed, isFalse);
    });

    testWidgets('a completed linked idea reopens the task on a tap', (
      tester,
    ) async {
      tasks.completed = true;
      await fx.seed();
      await fx.harness.link(fx.site.mapId, fx.site.contentId, 'task');
      await fx.mount(tester);
      await tester.tap(
        find.byKey(ValueKey('mind-map-node-status-badge-${fx.site.contentId}')),
      );
      await tester.pumpAndSettle();
      expect(tasks.reopens, 1);
      expect(find.text('Undo'), findsNothing);
    });

    testWidgets('a failed save shows the calm toast', (tester) async {
      await fx.mount(tester);
      fx.harness.repo.failCommits = true;
      await tester.tap(
        find.byKey(ValueKey('mind-map-node-status-badge-${fx.site.contentId}')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Could not save the change. Try again.'),
        findsOneWidget,
      );
    });
  });

  group('link mode', () {
    testWidgets('creates a dashed side link and ends the mode', (tester) async {
      await fx.mount(tester);
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapLinkKey));
      await tester.pumpAndSettle();
      expect(
        find.text('Choose the idea to link with “Design”'),
        findsOneWidget,
      );
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapLinkHintKey), findsNothing);
      expect(fx.state.graph.sideLinks, hasLength(1));
    });

    testWidgets('an idea already linked adds nothing and highlights it', (
      tester,
    ) async {
      await fx.seed();
      await fx.harness.sideLink(
        fx.site.mapId,
        fx.site.designId,
        fx.site.contentId,
      );
      await fx.mount(tester);
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapLinkKey));
      await tester.pumpAndSettle();
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pump();
      expect(fx.state.graph.sideLinks, hasLength(1));
      expect(find.byKey(kMindMapLinkHintKey), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 2));
    });

    testWidgets('«cancel» and Escape leave the mode', (tester) async {
      await fx.mount(tester, size: const Size(1200, 800));
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapLinkKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapLinkCancelKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapLinkHintKey), findsNothing);
      expect(fx.state.graph.sideLinks, isEmpty);
    });
  });

  group('keyboard', () {
    testWidgets('arrows move the selection to the nearest idea', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 800));
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(fx.state.selectedId, fx.site.homeId);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(fx.state.selectedId, fx.site.designId);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(fx.state.selectedId, fx.site.contentId);
    });

    testWidgets('Tab leaves the canvas when a note is selected', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 800));
      expect(
        await fx.cubit.addNode(
          kind: MindMapNodeKind.note,
          title: 'Reminder',
          parentId: fx.site.designId,
        ),
        isTrue,
      );
      await tester.pumpAndSettle();
      final note = fx.state.graph.nodes.singleWhere(
        (node) => node.title == 'Reminder',
      );
      await tester.tap(fx.node(note.id));
      await tester.pumpAndSettle();
      expect(fx.state.selectedId, note.id);
      final canvas = FocusManager.instance.primaryFocus;
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, isNot(canvas));
      expect(find.byKey(kMindMapQuickAddCardKey), findsNothing);
    });

    testWidgets('Tab adds a child, Enter a sibling, Escape closes', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1200, 800));
      await tester.tap(fx.node(fx.site.designId));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapQuickAddCardKey), findsOneWidget);
      expect(find.text('Branch'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapQuickAddCardKey), findsNothing);
      await tester.tap(fx.node(fx.site.homeId));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      // A sibling of «Home page» is a child of «Design».
      expect(find.text('Under “Design”'), findsNothing);
      expect(find.byKey(kMindMapQuickAddCardKey), findsOneWidget);
    });

    testWidgets('Space opens the sheet, Delete asks, Ctrl+Z undoes', (
      tester,
    ) async {
      await fx.mount(tester);
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapIdeaSheetKey), findsOneWidget);
      await tester.tap(find.byKey(kMindMapIdeaCloseKey));
      await tester.pumpAndSettle();
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapDeleteConfirmKey), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapDeleteConfirmKey), findsNothing);
      await fx.cubit.editNode(nodeId: fx.site.contentId, title: 'Texts');
      await tester.pumpAndSettle();
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.text('Content'), findsOneWidget);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.text('Texts'), findsOneWidget);
    });

    testWidgets('Alt+arrows move the selected idea', (tester) async {
      fx.keepPositions = true;
      await fx.mount(tester, size: const Size(1200, 800));
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      final moved = fx.state.graph.nodes.firstWhere(
        (node) => node.id == fx.site.contentId,
      );
      expect(moved.y, 90 + AppMapSizes.nudge);
      expect(moved.x, 250);
    });

    testWidgets('held Alt+arrow presses do not lose moves', (tester) async {
      fx.keepPositions = true;
      await fx.mount(tester, size: const Size(1200, 800));
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      final moved = fx.state.graph.nodes.firstWhere(
        (node) => node.id == fx.site.contentId,
      );
      expect(moved.y, 90 + 4 * AppMapSizes.nudge);
    });

    testWidgets('F fits and + and − zoom without errors', (tester) async {
      await fx.mount(tester, size: const Size(1200, 800));
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      final before = spread(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.pumpAndSettle();
      expect(spread(tester), greaterThan(before));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyEvent(LogicalKeyboardKey.minus);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pumpAndSettle();
      expect(tester.takeException()?.toString(), isNull);
    });
  });

  group('view controls', () {
    testWidgets('wide: zoom in, zoom out and fit', (tester) async {
      await fx.mount(tester, size: const Size(1200, 800));
      expect(find.byKey(kMindMapZoomInKey), findsOneWidget);
      expect(find.byKey(kMindMapZoomOutKey), findsOneWidget);
      final before = spread(tester);
      await tester.tap(find.byKey(kMindMapZoomInKey));
      await tester.pumpAndSettle();
      expect(spread(tester), greaterThan(before));
      await tester.tap(find.byKey(kMindMapFitKey));
      await tester.pumpAndSettle();
      expect(spread(tester), closeTo(before, 0.01));
    });

    testWidgets('phone: only «fit map»', (tester) async {
      await fx.mount(tester);
      expect(find.byKey(kMindMapFitKey), findsOneWidget);
      expect(find.byKey(kMindMapZoomInKey), findsNothing);
      expect(find.byKey(kMindMapZoomOutKey), findsNothing);
    });

    testWidgets('descriptions hide below 60% zoom', (tester) async {
      await fx.seed();
      await fx.harness.addNode(
        fx.site.mapId,
        'Marketing',
        parentId: fx.site.centralId,
        x: -250,
        description: 'Channels and messages',
      );
      await fx.mount(tester, size: const Size(1200, 800));
      expect(find.text('Channels and messages'), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(kMindMapZoomOutKey));
        await tester.pumpAndSettle();
      }
      expect(find.text('Channels and messages'), findsNothing);
      expect(find.text('Marketing'), findsOneWidget);
    });
  });

  group('banners and states', () {
    testWidgets('an idea unavailable task shows a broken link mark', (
      tester,
    ) async {
      await fx.seed();
      await fx.harness.link(fx.site.mapId, fx.site.contentId, 'task');
      await fx.mount(tester);
      tasks.unavailable = true;
      tasks.publish();
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: fx.node(fx.site.contentId),
          matching: find.byIcon(AppIcons.unlink),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a conflict banner opens the read-only differences page', (
      tester,
    ) async {
      await fx.seed();
      await fx.mount(
        tester,
        conflicts: FakeConflicts(
          Stream.value([
            MapConflictView(
              id: 'c1',
              mapId: fx.site.mapId,
              entityType: 'mind_map',
              entityId: fx.site.mapId,
              activeLabel: 'Active title',
              retainedLabel: 'Saved title',
              unresolved: true,
            ),
          ]),
        ),
      );
      expect(find.byKey(kMindMapConflictBannerKey), findsOneWidget);
      await tester.tap(find.byKey(kMindMapConflictViewKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapConflictsPageKey), findsOneWidget);
      expect(find.text('Active title'), findsOneWidget);
      expect(find.text('Saved title'), findsOneWidget);
      await tester.tap(find.byKey(kMindMapConflictsBackKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapConflictsPageKey), findsNothing);
    });

    testWidgets('a deleted map shows «no longer available» and a way back', (
      tester,
    ) async {
      var back = false;
      await fx.mount(tester, onBack: () => back = true);
      await fx.harness.commands.deleteMap(
        mapId: fx.site.mapId,
        confirmed: true,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapGoneKey), findsOneWidget);
      expect(find.text('This map is no longer available.'), findsOneWidget);
      await tester.tap(find.byKey(kMindMapGoneBackKey));
      expect(back, isTrue);
    });

    testWidgets('the lone central idea shows the hint', (tester) async {
      final map = await fx.harness.createMap('Empty');
      final cubit = fx.harness.editor(map.id);
      await pumpMapsApp(
        tester,
        MapEditorScreen(cubit: cubit, stringsResolver: resolveMindMapsStrings),
      );
      expect(find.byKey(kMindMapCentralHintKey), findsOneWidget);
      expect(
        find.text('Tap the idea and press “+” to add a main idea'),
        findsOneWidget,
      );
    });
  });

  group('looks', () {
    for (final locale in ['en', 'ar']) {
      for (final size in const [Size(320, 640), Size(834, 1000)]) {
        testWidgets('$locale ${size.width.toInt()} px', (tester) async {
          await fx.seed();
          await fx.harness.addNode(
            fx.site.mapId,
            'A long title that has to wrap over several lines of text',
            parentId: fx.site.designId,
            x: 500,
            description: 'And a description that is also long enough',
            appearance: const MapNodeAppearance(
              argb: 0xffa855f7,
              icon: 'rocket',
              shape: MapNodeShape.circle,
              nodeSize: MapSize.large,
            ),
          );
          await fx.mount(
            tester,
            size: size,
            locale: Locale(locale),
            textScale: size.width < 400 ? 2 : 1,
          );
          await tester.tap(fx.node(fx.site.designId));
          await tester.pumpAndSettle();
          expect(tester.takeException()?.toString(), isNull);
          expect(find.byKey(kMindMapEditorKey), findsOneWidget);
        });
      }
    }
  });
}
