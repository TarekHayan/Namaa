import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/habits_strings_adapter.dart';
import 'package:namma_project/app/l10n/overview_strings_adapter.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/routing/owner_entry_intent.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_screen.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_state.dart';
import 'package:namma_project/features/achieve_overview/presentation/widgets/overview_cards.dart';
import 'package:namma_project/features/achieve_overview/presentation/widgets/overview_cover.dart';

import '../../support/overview_harness.dart';

/// The overview inside the real router: the Achieve root is the overview, and
/// each of its links opens the right tab with the right entry request.
void main() {
  testWidgets('the Achieve root is the overview and its links open the tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final harness = OverviewHarness();
    harness.seed(
      tasks: [overviewTask('a', title: 'مهمة اليوم')],
      habits: [overviewHabit('h', name: 'عادة')],
      map: const OverviewMap(
        id: 'm',
        title: 'خريطة',
        nodeCount: 4,
        completedCount: 1,
        progressPercent: 25,
      ),
    );
    addTearDown(() {
      harness.cubit.pause();
      unawaited(harness.cubit.close());
      harness.tasks.source.close();
      harness.habits.source.close();
      harness.maps.source.close();
      harness.focus.source.close();
    });
    OwnerEntryIntent? taskIntent;
    OpenLatestMapRequest? mapRequest;
    late final FoundationAppRouter router;
    Widget marker(String name) => Builder(
      builder: (context) {
        if (name == 'tasks') {
          taskIntent = OwnerEntryIntentScope.maybeOf(context);
        }
        if (name == 'maps') {
          mapRequest = OwnerEntryIntentScope.mapRequestOf(context);
        }
        return Text('page $name');
      },
    );
    router = FoundationAppRouter(
      rootBuilder: (_) => const Text('home'),
      overviewSession: const TasksPreviewSession(),
      overviewBuilder: (context, accountId) => OverviewScreen(
        cubit: harness.cubit,
        scope: OverviewScope.account(accountId),
        stringsResolver: resolveOverviewStrings,
        habitsStringsResolver: resolveHabitsStrings,
        clock: () => harness.now,
        onOpenTasks: () => router.go(kTasksRoute),
        onOpenHabits: () => router.go(kHabitsRoute),
        onOpenLatestMap: () =>
            router.router.go(kMindMapsRoute, extra: OpenLatestMapRequest()),
        onOpenFocus: () => router.go(kFocusRoute),
        onAddFirstTask: () =>
            router.router.go(kTasksRoute, extra: OwnerEntryIntent.newTask),
      ),
      cloudSession: const TasksPreviewSession(),
      tasksBuilder: (_, _) => marker('tasks'),
      habitsSession: const TasksPreviewSession(),
      habitsBuilder: (_, _) => marker('habits'),
      mindMapsSession: const TasksPreviewSession(),
      mindMapsBuilder: (_, _) => marker('maps'),
      focusSession: const TasksPreviewSession(),
      focusBuilder: (_, _) => marker('focus'),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        locale: const Locale('ar'),
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        theme: AppTheme.namaa,
        routerConfig: router.router,
      ),
    );
    await tester.pumpAndSettle();

    // Opens on the overview of «إنجاز».
    router.go(kAchieveRoute);
    await tester.pumpAndSettle();
    expect(find.byKey(kOverviewScreenKey), findsOneWidget);
    expect(find.byKey(kOverviewCoverKey), findsOneWidget);
    expect(find.text('مهمة اليوم'), findsOneWidget);

    // «كل المهام».
    await tester.tap(find.byKey(kOverviewAllTasksKey));
    await tester.pumpAndSettle();
    expect(find.text('page tasks'), findsOneWidget);
    expect(taskIntent, isNull);

    // The latest map: every tap is a new request.
    router.go(kAchieveRoute);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kOverviewMapCardKey));
    await tester.pumpAndSettle();
    expect(find.text('page maps'), findsOneWidget);
    final first = mapRequest;
    expect(first, isNotNull);

    router.go(kAchieveRoute);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kOverviewMapCardKey));
    await tester.pumpAndSettle();
    expect(mapRequest, isNotNull);
    expect(identical(mapRequest, first), isFalse);

    // «فتح العادات».
    router.go(kAchieveRoute);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kOverviewOpenHabitsKey));
    await tester.pumpAndSettle();
    expect(find.text('page habits'), findsOneWidget);

    // «التركيز».
    router.go(kAchieveRoute);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kOverviewFocusCardKey));
    await tester.pumpAndSettle();
    expect(find.text('page focus'), findsOneWidget);
  });

  testWidgets('without an overview the Achieve root says it is unavailable', (
    tester,
  ) async {
    final router = FoundationAppRouter(rootBuilder: (_) => const Text('home'));
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        theme: AppTheme.namaa,
        routerConfig: router.router,
      ),
    );
    router.go(kAchieveRoute);
    await tester.pumpAndSettle();
    expect(find.byKey(kFoundationUnknownRouteKey), findsOneWidget);
  });
}
