import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/mind_maps_strings_adapter.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/features/mind_maps/application/map_commands.dart';
import 'package:namma_project/features/mind_maps/data/drift_map_repository.dart';
import 'package:namma_project/features/mind_maps/data/map_payload_codec.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_state.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_cubit.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_screen.dart';

import '../test/support/foundation_test_support.dart';
import '../test/support/mind_maps_test_support.dart';

/// Adds one idea through the quick-add field and leaves the field open.
Future<void> addIdea(WidgetTester tester, String title) async {
  final field = find.byKey(kMindMapNodeTitleFieldKey);
  await tester.showKeyboard(field);
  await tester.enterText(field, title);
  await tester.testTextInput.receiveAction(TextInputAction.done);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Arabic touch route and English desktop keyboard controls', (
    tester,
  ) async {
    final temp = TemporaryDatabasePath();
    final database = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: List<int>.generate(32, (index) => 0x70 + index),
    );
    const session = TasksPreviewSession();
    final ids = MindMapsTestIds();
    final clock = MindMapsTestClock();
    final maps = DriftMapRepository(
      database: database,
      codec: const MapPayloadCodec(),
    );
    final cubit = MapLibraryCubit(
      repository: maps,
      commands: MapCommands(
        repository: maps,
        session: session,
        nextId: ids.nextOperationId,
        nowUtc: clock.nextVersion,
      ),
      session: session,
    );
    final router = FoundationAppRouter(
      rootBuilder: (_) => const Scaffold(body: Text('root')),
      mindMapsSession: session,
      mindMapsBuilder: (_, owner) => MapLibraryScreen(
        cubit: cubit,
        ownerId: owner,
        stringsResolver: resolveMindMapsStrings,
      ),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      await cubit.close();
      await database.close();
      temp.dispose();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    Widget app(Locale locale) => MaterialApp.router(
      locale: locale,
      localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      supportedLocales: FoundationLocalizations.supportedLocales,
      routerConfig: router.router,
    );

    final mobile =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
    if (!mobile) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
    }
    await tester.pumpWidget(app(const Locale('ar')));
    router.go(kMindMapsRoute);
    await tester.pumpAndSettle();
    // The library loads from the database; on a slow device the first settle
    // can end while it is still loading, so wait for the page itself.
    for (var i = 0; i < 100; i++) {
      if (find.byKey(kMapLibraryCreateKey).evaluate().isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(kMapLibraryCreateKey), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byKey(kMapLibraryCreateKey))),
      TextDirection.rtl,
    );
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(kMapLibraryTitleFieldKey),
      'خطة Namaa 2026',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kMapLibrarySaveKey));
    await tester.pumpAndSettle();
    // Creating a map opens it in the full-screen editor. Saving writes to the
    // database first, so on a slow device wait for the editor itself.
    for (var i = 0; i < 100; i++) {
      if (find.byKey(kMindMapEditorKey).evaluate().isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(kMindMapEditorKey), findsOneWidget);
    final editor = tester
        .widget<MapEditorScreen>(find.byType(MapEditorScreen))
        .cubit;
    Future<void> waitForEditor(bool Function(MapEditorReady) matches) async {
      final current = editor.state;
      if (current is MapEditorReady && matches(current)) return;
      await editor.stream
          .where((state) => state is MapEditorReady)
          .cast<MapEditorReady>()
          .firstWhere(matches)
          .timeout(const Duration(seconds: 10));
    }

    // Progress counts tasks only: a new map has none (the bar and the
    // central idea both say so).
    expect(find.text('لا مهام بعد'), findsWidgets);

    // The tools show for a chosen idea: «إضافة» on the central idea adds a
    // main idea under it.
    // (Choosing it by touch is in the editor's widget tests; on a phone the
    // central idea can sit under the top bar.)
    final centralId = (editor.state as MapEditorReady).graph.map.centralNodeId;
    editor.select(centralId);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kMindMapAddNodeKey));
    await tester.pumpAndSettle();
    await addIdea(tester, 'فرع Alpha');
    await waitForEditor((ready) => ready.graph.nodes.length == 2);
    await tester.pumpAndSettle();
    expect(find.text('لا مهام بعد'), findsWidgets);

    // Escape closes the field.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(kMindMapNodeTitleFieldKey), findsNothing);
    // A task counts in the progress; a note beside it (added by the command)
    // does not.
    expect(
      await editor.addNode(
        kind: MindMapNodeKind.task,
        title: 'مهمة Gamma',
        parentId: (editor.state as MapEditorReady).graph.map.centralNodeId,
      ),
      isTrue,
    );
    await waitForEditor((ready) => ready.graph.nodes.length == 3);
    final arTask = (editor.state as MapEditorReady).graph.nodes.singleWhere(
      (node) => node.kind == MindMapNodeKind.task,
    );
    expect(
      await editor.addNode(
        kind: MindMapNodeKind.note,
        title: 'ملاحظة Beta',
        parentId: arTask.id,
      ),
      isTrue,
    );
    await waitForEditor((ready) => ready.graph.nodes.length == 4);
    await tester.pumpAndSettle();
    expect(find.text('0 من 1 · 0%'), findsWidgets);
    final graph = (await maps.readGraph(
      ownerId: kTasksPreviewAccountId,
      mapId:
          (await maps.watchGraphs(kTasksPreviewAccountId).first).single.map.id,
    )).valueOrNull!;
    expect(graph.parentSlots, hasLength(3));
    expect(graph.nodes.any((node) => node.kind == MindMapNodeKind.note), true);
    expect(
      graph.nodes.where((node) => node.kind == MindMapNodeKind.mainIdea),
      hasLength(1),
    );

    if (!mobile) tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpWidget(app(const Locale('en')));
    await tester.pumpAndSettle();
    expect(find.byKey(kMindMapEditorKey), findsOneWidget);
    expect(find.text('0 of 1 · 0%'), findsWidgets);
    expect(find.byKey(kMindMapCanvasKey), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byKey(kMindMapCanvasKey))),
      TextDirection.ltr,
    );
    final canvasFocus = tester.widget<Focus>(
      find
          .descendant(
            of: find.byKey(kMindMapCanvasKey),
            matching: find.byType(Focus),
          )
          .first,
    );
    editor.select(null);
    canvasFocus.focusNode!.requestFocus();
    await tester.pump();
    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    final before = viewer.transformationController!.value.clone();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(viewer.transformationController!.value, isNot(before));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.pump();
    expect(find.byKey(kMindMapFitKey), findsOneWidget);
  });

  testWidgets('English keyboard walkthrough uses visible map controls', (
    tester,
  ) async {
    if (defaultTargetPlatform != TargetPlatform.windows) return;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    final temp = TemporaryDatabasePath();
    final database = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: List<int>.generate(32, (index) => 0x90 + index),
    );
    const session = TasksPreviewSession();
    final ids = MindMapsTestIds();
    final clock = MindMapsTestClock();
    final maps = DriftMapRepository(
      database: database,
      codec: const MapPayloadCodec(),
    );
    final cubit = MapLibraryCubit(
      repository: maps,
      commands: MapCommands(
        repository: maps,
        session: session,
        nextId: ids.nextOperationId,
        nowUtc: clock.nextVersion,
      ),
      session: session,
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await cubit.close();
      await database.close();
      temp.dispose();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        supportedLocales: FoundationLocalizations.supportedLocales,
        home: MapLibraryScreen(
          cubit: cubit,
          ownerId: kTasksPreviewAccountId,
          stringsResolver: resolveMindMapsStrings,
        ),
      ),
    );
    await tester.pumpAndSettle();

    bool focusWithin(Finder target) {
      final focused = FocusManager.instance.primaryFocus?.context;
      if (focused == null) return false;
      final targetElement = tester.element(target);
      if (identical(focused, targetElement)) return true;
      var found = false;
      focused.visitAncestorElements((ancestor) {
        if (identical(ancestor, targetElement)) found = true;
        return !found;
      });
      return found;
    }

    Future<void> tabTo(Finder target) async {
      expect(target, findsOneWidget);
      for (var step = 0; step < 120; step++) {
        if (focusWithin(target)) return;
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      fail('Tab could not reach $target');
    }

    Future<void> enter(Finder target) async {
      await tabTo(target);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
    }

    await enter(find.byKey(kMapLibraryCreateKey));
    await tabTo(find.byKey(kMapLibraryTitleFieldKey));
    await tester.enterText(
      find.byKey(kMapLibraryTitleFieldKey),
      'Keyboard map',
    );
    await enter(find.byKey(kMapLibrarySaveKey));
    await tester.pumpAndSettle();
    // Creating the map opened it in the editor.
    expect(find.byKey(kMindMapEditorKey), findsOneWidget);
    final graph = (await maps.watchGraphs(kTasksPreviewAccountId).first).single;
    final editor = tester
        .widget<MapEditorScreen>(find.byType(MapEditorScreen))
        .cubit;

    // The canvas is one Tab stop; inside it Tab adds a child.
    await tabTo(find.byKey(kMindMapCanvasKey));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await addIdea(tester, 'Child idea');
    await tester.pumpAndSettle();
    // Progress counts tasks only, and there is none yet.
    expect(find.text('No tasks yet'), findsWidgets);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(kMindMapNodeTitleFieldKey), findsNothing);
    expect(
      await editor.addNode(
        kind: MindMapNodeKind.task,
        title: 'Keyboard task',
        parentId: graph.map.centralNodeId,
      ),
      isTrue,
    );
    final enTask = (editor.state as MapEditorReady).graph.nodes.singleWhere(
      (node) => node.kind == MindMapNodeKind.task,
    );
    expect(
      await editor.addNode(
        kind: MindMapNodeKind.note,
        title: 'Keyboard note',
        parentId: enTask.id,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.text('0 of 1 · 0%'), findsWidgets);
    expect(
      (await maps.readGraph(
        ownerId: kTasksPreviewAccountId,
        mapId: graph.map.id,
      )).valueOrNull!.nodes.any((node) => node.kind == MindMapNodeKind.note),
      isTrue,
    );

    // Space opens the sheet of the selected idea.
    expect((editor.state as MapEditorReady).selectedId, isNotNull);
    await tabTo(find.byKey(kMindMapCanvasKey));
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.byKey(kMindMapIdeaSheetKey), findsOneWidget);
    await enter(find.byKey(kMindMapIdeaCancelKey));
    expect(find.byKey(kMindMapIdeaSheetKey), findsNothing);
    expect(find.text('0 of 1 · 0%'), findsWidgets);
  });
}
