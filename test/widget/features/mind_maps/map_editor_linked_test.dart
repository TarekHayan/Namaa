import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';

import '../../../support/mind_maps_editor_fixture.dart';
import '../../../support/mind_maps_widget_harness.dart';

/// The map editor on a map a project holds (011 T050, T051).
void main() {
  late EditorFixture fx;
  late FakeMapProject project;
  late String copyId;

  setUp(() {
    fx = EditorFixture();
    project = FakeMapProject(projectId: 'p1', projectName: 'Launch');
  });
  tearDown(() => fx.harness.dispose());

  Future<void> mount(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    Locale locale = const Locale('en'),
    double textScale = 1,
    bool linked = true,
    List<String>? opened,
    bool returns = false,
    VoidCallback? onBack,
  }) async {
    await fx.seed();
    // «Write copy» is a task idea under «Content».
    final node = await fx.harness.addNode(
      fx.site.mapId,
      'Write copy',
      kind: MindMapNodeKind.task,
      parentId: fx.site.contentId,
      x: 500,
      y: 90,
    );
    copyId = node.id;
    project.tickableIs({copyId, fx.site.homeId});
    await fx.mount(
      tester,
      size: size,
      locale: locale,
      textScale: textScale,
      project: linked ? project : null,
      onOpenProject: opened?.add,
      returnsToProject: returns,
      onBack: onBack,
    );
  }

  testWidgets('the strip names the project and opens it', (tester) async {
    final opened = <String>[];
    await mount(tester, opened: opened);
    expect(find.byKey(kMindMapLinkedStripKey), findsOneWidget);
    expect(find.text('Linked to the project “Launch”'), findsOneWidget);
    await tester.tap(find.byKey(kMindMapLinkedStripOpenKey));
    await tester.pumpAndSettle();
    expect(opened, ['p1']);
    expect(project.opened, 1);
  });

  testWidgets('a task\'s dates on a free map offer a project; converting '
      'saves the unsaved title first', (tester) async {
    await fx.seed();
    final node = await fx.harness.addNode(
      fx.site.mapId,
      'Write copy',
      kind: MindMapNodeKind.task,
      parentId: fx.site.contentId,
      x: 500,
      y: 90,
    );
    // A project port, but no project holds this map yet.
    final free = FakeMapProject(
      projectId: 'p2',
      projectName: 'New',
      free: true,
    );
    await fx.mount(tester, project: free);
    await tester.tap(fx.node(node.id));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kMindMapEditKey));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(kMindMapIdeaTitleFieldKey),
      'Write the copy',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(kMindMapTaskConvertKey), findsNothing);
    await tester.ensureVisible(find.byKey(kMindMapTaskStartKey));
    await tester.tap(find.byKey(kMindMapTaskStartKey));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(kMindMapTaskConvertKey));
    await tester.tap(find.byKey(kMindMapTaskConvertKey));
    await tester.pumpAndSettle();
    expect(free.opened, 1);
    expect(
      fx.state.graph.nodes.singleWhere((n) => n.id == node.id).title,
      'Write the copy',
    );
  });

  testWidgets('a free map shows no strip and no project entry', (tester) async {
    await mount(tester, linked: false, opened: <String>[]);
    expect(find.byKey(kMindMapLinkedStripKey), findsNothing);
    await tester.tap(find.byKey(kMindMapMoreKey));
    await tester.pumpAndSettle();
    expect(find.text('Turn into a project'), findsOneWidget);
    expect(find.text('Open the project'), findsNothing);
  });

  testWidgets('the menu opens the project of a linked map', (tester) async {
    final opened = <String>[];
    await mount(tester, opened: opened);
    await tester.tap(find.byKey(kMindMapMoreKey));
    await tester.pumpAndSettle();
    expect(find.byKey(kMindMapMenuProjectKey), findsOneWidget);
    expect(find.text('Open the project'), findsWidgets);
    await tester.tap(find.byKey(kMindMapMenuProjectKey));
    await tester.pumpAndSettle();
    expect(opened, ['p1']);
  });

  testWidgets('only a task is ticked; a branch shows its worked-out state', (
    tester,
  ) async {
    await mount(tester);
    // The branch's mark is a read-only picture; the task's mark is a button.
    expect(
      find.byKey(ValueKey('mind-map-node-status-badge-${fx.site.contentId}')),
      findsNothing,
    );
    expect(
      find.byKey(ValueKey('mind-map-node-status-badge-$copyId')),
      findsOneWidget,
    );
    expect(
      await fx.cubit.editNode(
        nodeId: fx.site.contentId,
        status: MindMapNodeStatus.completed,
      ),
      isFalse,
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        "A project's map does not allow this: only a task is ticked, and only a note goes under a task.",
      ),
      findsOneWidget,
    );
    expect(
      await fx.cubit.editNode(
        nodeId: copyId,
        status: MindMapNodeStatus.completed,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    // The branch above it follows its task.
    expect(
      fx.state.rules!.branchStatus(fx.site.contentId),
      MindMapNodeStatus.completed,
    );
  });

  testWidgets(
    'a task takes one note only, nothing else; a branch takes ideas',
    (tester) async {
      await mount(tester);
      await tester.tap(fx.node(copyId));
      await tester.pumpAndSettle();
      // A task with no note allows adding its one note, never a task/branch.
      expect(find.byKey(kMindMapAddNodeKey), findsOneWidget);
      expect(
        await fx.cubit.addNode(
          kind: MindMapNodeKind.task,
          title: 'x',
          parentId: copyId,
        ),
        isFalse,
      );
      expect(
        await fx.cubit.addNode(
          kind: MindMapNodeKind.note,
          title: 'first note',
          parentId: copyId,
        ),
        isTrue,
      );
      await tester.pumpAndSettle();
      // Once the task holds a note, the Add button is disabled and a second
      // note is refused.
      expect(
        tester
            .widget<InkWell>(
              find.descendant(
                of: find.byKey(kMindMapAddNodeKey),
                matching: find.byType(InkWell),
              ),
            )
            .onTap,
        isNull,
      );
      expect(
        await fx.cubit.addNode(
          kind: MindMapNodeKind.note,
          title: 'second note',
          parentId: copyId,
        ),
        isFalse,
      );
      await tester.pumpAndSettle();
      fx.cubit.select(fx.site.contentId);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<InkWell>(
              find.descendant(
                of: find.byKey(kMindMapAddNodeKey),
                matching: find.byType(InkWell),
              ),
            )
            .onTap,
        isNotNull,
      );
      expect(await fx.cubit.setParent(fx.site.homeId, copyId), isFalse);
    },
  );

  testWidgets('deleting a branch asks with the count and takes its tasks', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(fx.node(fx.site.contentId));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(find.text('Delete this idea?'), findsOneWidget);
    expect(
      find.text(
        'It has 1 project task under it. If you delete it alone, what is under it takes its place.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(kMindMapDeleteConfirmKey));
    await tester.pumpAndSettle();
    final live = fx.state.graph.nodes
        .where((n) => !n.isDeleted)
        .map((n) => n.id);
    expect(live, isNot(contains(fx.site.contentId)));
    expect(live, isNot(contains(copyId)));
    expect(live, contains(fx.site.designId));
  });

  testWidgets('a free map keeps the loose-children question', (tester) async {
    await mount(tester, linked: false);
    await tester.tap(fx.node(fx.site.contentId));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(find.text('Delete this idea?'), findsOneWidget);
    expect(
      find.text(
        'It has ideas under it. If you delete it alone, they stay as independent ideas.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Esc and device back return to the project', (tester) async {
    var backs = 0;
    await mount(tester, returns: true, onBack: () => backs++);
    await tester.tap(fx.node(fx.site.designId));
    await tester.pumpAndSettle();
    // The first Esc only clears the selection; the next one goes back.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(backs, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(backs, 1);
  });

  for (final linked in [false, true]) {
    testWidgets(
      'phone 320 px, 200% text, Arabic: no overflow (linked: $linked)',
      (tester) async {
        await mount(
          tester,
          size: const Size(320, 640),
          locale: const Locale('ar'),
          textScale: 2,
          opened: <String>[],
          linked: linked,
        );
        expect(
          find.byKey(kMindMapLinkedStripKey),
          linked ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(kMindMapMoreKey));
        await tester.pumpAndSettle();
        expect(find.byKey(kMindMapMenuProjectKey), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
