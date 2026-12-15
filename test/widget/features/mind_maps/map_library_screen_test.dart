import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/mind_maps_strings_adapter.dart';
import 'package:namma_project/app/widgets/app_full_screen.dart';
import 'package:namma_project/app/widgets/app_linear_progress.dart';
import 'package:namma_project/core/application/navigation/owner_entry_intent.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/map_labels.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_cubit.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_state.dart';
import 'package:namma_project/features/mind_maps/presentation/widgets/map_library_card.dart';
import 'package:namma_project/features/mind_maps/presentation/widgets/map_library_grid.dart';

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

  Widget screen() => MapLibraryScreen(
    cubit: cubit,
    ownerId: kMindMapsTestAccountA,
    stringsResolver: resolveMindMapsStrings,
  );

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) => pumpMapsApp(
    tester,
    screen(),
    size: size,
    locale: locale,
    textScale: textScale,
  );

  Future<String> seed(
    String title, {
    String? description,
    int ideas = 0,
    MindMapNodeKind kind = MindMapNodeKind.task,
  }) async {
    final map = await harness.createMap(title, description: description);
    for (var i = 0; i < ideas; i++) {
      await harness.addNode(
        map.id,
        '$title idea $i',
        kind: kind,
        parentId: map.centralNodeId,
        status: i == 0
            ? MindMapNodeStatus.completed
            : MindMapNodeStatus.notStarted,
      );
    }
    return map.id;
  }

  group('the library', () {
    testWidgets('has no title card: the new-map button and search come first', (
      tester,
    ) async {
      await seed('Plan');
      await open(tester);
      expect(find.byKey(kMapLibraryCreateKey), findsOneWidget);
      expect(find.byKey(kMapLibrarySearchKey), findsOneWidget);
      expect(find.text('Mind Maps'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('a card shows title, thumbnail, progress, counts and day', (
      tester,
    ) async {
      final id = await seed(
        'Website plan',
        description: 'Pages and launch',
        ideas: 3,
      );
      await open(tester);
      final card = find.byKey(ValueKey('mind-map-$id'));
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text('Website plan')),
        findsOneWidget,
      );
      // Only task ideas count toward progress: 3 tasks, 1 done.
      expect(find.text('1 of 3'), findsOneWidget);
      expect(
        tester
            .widget<AppLinearProgress>(
              find.descendant(
                of: card,
                matching: find.byType(AppLinearProgress),
              ),
            )
            .progress,
        closeTo(0.33, 0.01),
      );
      expect(find.textContaining('Edited'), findsOneWidget);
    });

    testWidgets('counts and labels are Arabic', (tester) async {
      await seed('خريطة', ideas: 2);
      await open(tester, locale: const Locale('ar'));
      expect(find.text('1 من 2'), findsOneWidget);
      expect(tester.takeException()?.toString(), isNull);
    });

    testWidgets('the edited label says today, yesterday or a date', (
      tester,
    ) async {
      late String today;
      late String yesterday;
      late String older;
      await pumpMapsApp(
        tester,
        Builder(
          builder: (context) {
            final strings = resolveMindMapsStrings(context);
            final now = DateTime(2026, 11, 21, 12);
            today = strings.editedLabel(
              DateTime(2026, 11, 21, 8, 5),
              now,
              'en',
            );
            yesterday = strings.editedLabel(
              DateTime(2026, 11, 20, 23),
              now,
              'en',
            );
            older = strings.editedLabel(DateTime(2026, 11, 3, 9), now, 'en');
            return const SizedBox();
          },
        ),
      );
      expect(today, 'Edited today 08:05');
      expect(yesterday, 'Edited yesterday');
      expect(older, 'Edited Nov 3');
    });
  });

  group('states', () {
    testWidgets('first use shows the empty card with a create action', (
      tester,
    ) async {
      await open(tester);
      expect(find.byKey(kMapLibraryEmptyKey), findsOneWidget);
      expect(find.text('No maps yet. Create your first one.'), findsOneWidget);
      await tester.tap(find.byKey(kMapLibraryEmptyCreateKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMapSheetKey), findsOneWidget);
    });

    testWidgets('a search without results offers to clear it', (tester) async {
      await seed('Trip');
      await open(tester);
      await tester.enterText(find.byKey(kMapLibrarySearchKey), 'zzz');
      await tester.pumpAndSettle();
      expect(find.byKey(kMapLibraryEmptySearchKey), findsOneWidget);
      expect(find.text('No maps match “zzz”.'), findsOneWidget);
      await tester.tap(find.byKey(kMapLibraryClearSearchKey).last);
      await tester.pumpAndSettle();
      expect(find.byKey(kMapLibraryEmptySearchKey), findsNothing);
      expect(find.text('Trip'), findsOneWidget);
    });

    testWidgets('card skeletons show while the maps load', (tester) async {
      await pumpMapsApp(
        tester,
        const Scaffold(
          body: MapLibrarySkeleton(
            label: 'Loading maps…',
            columns: 2,
            padding: EdgeInsets.all(16),
          ),
        ),
      );
      expect(find.byKey(kMapLibraryLoadingKey), findsOneWidget);
      expect(find.bySemanticsLabel('Loading maps…'), findsOneWidget);
      expect(tester.takeException()?.toString(), isNull);
    });
  });

  group('the card menu', () {
    testWidgets('rename opens the map sheet filled in and saves', (
      tester,
    ) async {
      final id = await seed('Old name', description: 'Words');
      await open(tester);
      await tester.tap(find.byKey(ValueKey('mind-map-menu-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('mind-map-rename-$id')));
      await tester.pumpAndSettle();
      expect(find.byKey(kMapSheetKey), findsOneWidget);
      expect(find.text('Old name'), findsWidgets);
      await tester.enterText(find.byKey(kMapLibraryTitleFieldKey), 'New name');
      await tester.tap(find.byKey(kMapLibrarySaveKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMapSheetKey), findsNothing);
      expect(find.text('New name'), findsOneWidget);
      expect(find.text('Old name'), findsNothing);
    });

    testWidgets('edit description focuses the description and saves it', (
      tester,
    ) async {
      final id = await seed('Map');
      await open(tester);
      await tester.tap(find.byKey(ValueKey('mind-map-menu-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('mind-map-description-$id')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(kMapLibraryDescriptionFieldKey),
        'A new description',
      );
      await tester.tap(find.byKey(kMapLibrarySaveKey));
      await tester.pumpAndSettle();
      final ready = cubit.state as MapLibraryReady;
      expect(ready.maps.single.map.description, 'A new description');
    });

    testWidgets('duplicate is instant and shows a toast', (tester) async {
      final id = await seed('Original');
      await open(tester);
      await tester.tap(find.byKey(ValueKey('mind-map-menu-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('mind-map-duplicate-$id')));
      await tester.pumpAndSettle();
      expect(find.text('Map duplicated'), findsOneWidget);
      expect((cubit.state as MapLibraryReady).maps, hasLength(2));
    });

    testWidgets('delete asks inside the card', (tester) async {
      final id = await seed('Doomed');
      await open(tester);
      await tester.tap(find.byKey(ValueKey('mind-map-menu-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('mind-map-delete-$id')));
      await tester.pumpAndSettle();
      expect(find.text('Delete “Doomed”?'), findsOneWidget);
      expect(
        find.text('The map and all its ideas will be deleted.'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      await tester.tap(find.byKey(kMapLibraryCancelDeleteKey));
      await tester.pumpAndSettle();
      expect(find.text('Doomed'), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('mind-map-menu-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('mind-map-delete-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMapLibraryConfirmDeleteKey));
      await tester.pumpAndSettle();
      expect(find.text('Doomed'), findsNothing);
      expect(find.byKey(kMapLibraryEmptyKey), findsOneWidget);
    });
  });

  group('the map sheet', () {
    testWidgets('a blank title is refused, then create opens the editor', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byKey(kMapLibraryCreateKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMapLibrarySaveKey));
      await tester.pumpAndSettle();
      expect(find.text('Write a title for the map'), findsOneWidget);
      await tester.enterText(find.byKey(kMapLibraryTitleFieldKey), 'Biology');
      await tester.tap(find.byKey(kMapLibrarySaveKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapEditorKey), findsOneWidget);
      expect(find.text('Biology'), findsWidgets);
    });

    testWidgets('closing with changes asks before discarding them', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byKey(kMapLibraryCreateKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(kMapLibraryTitleFieldKey), 'Draft');
      await tester.tap(find.byKey(kMapSheetCancelKey));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.byKey(kMapSheetKeepEditingKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMapSheetKey), findsOneWidget);
      await tester.tap(find.byKey(kMapSheetCancelKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMapSheetDiscardKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMapSheetKey), findsNothing);
    });
  });

  group('opening a map', () {
    testWidgets('the editor is full screen and back returns to the library', (
      tester,
    ) async {
      for (var i = 0; i < 12; i++) {
        await seed('Map $i', description: 'Some words about map $i');
      }
      final requests = ValueNotifier<int>(0);
      addTearDown(requests.dispose);
      await pumpMapsApp(
        tester,
        AppFullScreenScope(requests: requests, child: screen()),
      );
      final grid = find.byKey(kMapLibraryGridKey);
      await tester.drag(grid, const Offset(0, -300));
      await tester.pumpAndSettle();
      double offset() => tester
          .state<ScrollableState>(
            find.descendant(of: grid, matching: find.byType(Scrollable)),
          )
          .position
          .pixels;
      final before = offset();
      expect(before, greaterThan(100));
      await tester.tap(find.byType(MapLibraryCard).hitTestable().first);
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapEditorKey), findsOneWidget);
      expect(requests.value, 1);
      await tester.tap(find.byKey(kMindMapBackKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapEditorKey), findsNothing);
      expect(requests.value, 0);
      expect(offset(), before);
    });
  });

  group('a request to open the latest map', () {
    Widget host(ValueNotifier<OpenLatestMapRequest?> request) =>
        ValueListenableBuilder<OpenLatestMapRequest?>(
          valueListenable: request,
          builder: (context, value, _) => MapLibraryScreen(
            cubit: cubit,
            ownerId: kMindMapsTestAccountA,
            stringsResolver: resolveMindMapsStrings,
            openLatest: value,
          ),
        );

    testWidgets('opens the first listed map in the editor, once per request', (
      tester,
    ) async {
      await seed('Older plan');
      await seed('Newest plan');
      final request = ValueNotifier<OpenLatestMapRequest?>(null);
      addTearDown(request.dispose);
      await pumpMapsApp(tester, host(request));
      expect(find.byKey(kMindMapEditorKey), findsNothing);

      final first = OpenLatestMapRequest();
      request.value = first;
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapEditorKey), findsOneWidget);
      expect(find.text('Newest plan'), findsWidgets);
      expect(find.text('Older plan'), findsNothing);

      // Back to the library: the handled request does not open it again.
      await tester.tap(find.byKey(kMindMapBackKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapEditorKey), findsNothing);
      request.value = first;
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapEditorKey), findsNothing);

      // A new request (another tap on the overview) opens it again.
      request.value = OpenLatestMapRequest();
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapEditorKey), findsOneWidget);
    });

    testWidgets('waits for the library, and clears a search first', (
      tester,
    ) async {
      await seed('Alpha plan');
      await seed('Beta plan');
      final request = ValueNotifier<OpenLatestMapRequest?>(null);
      addTearDown(request.dispose);
      await pumpMapsApp(tester, host(request));
      await tester.enterText(find.byKey(kMapLibrarySearchKey), 'Alpha');
      await tester.pumpAndSettle();
      request.value = OpenLatestMapRequest();
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapEditorKey), findsOneWidget);
      expect(find.text('Beta plan'), findsWidgets);
    });

    testWidgets('a library with no maps opens nothing', (tester) async {
      final request = ValueNotifier<OpenLatestMapRequest?>(
        OpenLatestMapRequest(),
      );
      addTearDown(request.dispose);
      await pumpMapsApp(tester, host(request));
      expect(find.byKey(kMindMapEditorKey), findsNothing);
      expect(find.byKey(kMapLibraryEmptyKey), findsOneWidget);
    });
  });

  group('columns', () {
    Future<int> columnsAt(WidgetTester tester, double width) async {
      for (var i = 0; i < 4; i++) {
        await seed('Map $i-$width');
      }
      await open(tester, size: Size(width, 1600));
      final lefts = <int>{};
      for (final summary in (cubit.state as MapLibraryReady).maps) {
        lefts.add(
          tester
              .getTopLeft(find.byKey(ValueKey('mind-map-${summary.map.id}')))
              .dx
              .round(),
        );
      }
      return lefts.length;
    }

    testWidgets('one below 360 px', (tester) async {
      expect(await columnsAt(tester, 340), 1);
    });
    testWidgets('two from 360 px', (tester) async {
      expect(await columnsAt(tester, 800), 2);
    });
    testWidgets('four from 900 px', (tester) async {
      expect(await columnsAt(tester, 1200), 4);
    });
  });

  group('looks', () {
    for (final locale in ['en', 'ar']) {
      testWidgets('$locale at 320 px and 200%', (tester) async {
        await seed(
          'A map with a rather long title that wraps over two lines of text',
          description:
              'And a description that is long enough to need two lines too',
          ideas: 2,
        );
        await open(
          tester,
          size: const Size(320, 640),
          locale: Locale(locale),
          textScale: 2,
        );
        expect(tester.takeException()?.toString(), isNull);
        expect(find.byKey(kMapLibraryCreateKey), findsOneWidget);
      });
    }
  });
}
