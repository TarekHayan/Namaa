import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/overview_strings_adapter.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/routing/owner_entry_intent.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_screen.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_state.dart';
import 'package:namma_project/features/achieve_overview/presentation/widgets/overview_cards.dart';

import '../../support/overview_harness.dart';

/// The overview inside the real router: the Achieve root is the overview, and
/// each of its taps opens the right tab with the right entry request.
void main() {
  testWidgets('the Achieve root is the overview and its taps open the tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final harness = OverviewHarness();
    harness.seed(
      tasks: [overviewTask('a', title: 'مهمة اليوم')],
      projects: [
        overviewProject(
          'p1',
          name: 'مشروع نماء',
          nextOpenTaskTitle: 'الخطوة ١',
        ),
      ],
      habits: [overviewHabit('h', name: 'عادة')],
      focusEntries: [
        OverviewFocusSession(
          sessionId: 's1',
          durationMinutes: 25,
          localDate: kOverviewToday,
        ),
      ],
    );
    addTearDown(() {
      harness.cubit.pause();
      unawaited(harness.cubit.close());
      harness.closeSources();
    });
    OwnerEntryIntent? taskIntent;
    OpenProjectRequest? projectRequest;
    late final FoundationAppRouter router;
    Widget marker(String name) => Builder(
      builder: (context) {
        if (name == 'tasks') {
          taskIntent = OwnerEntryIntentScope.maybeOf(context);
          projectRequest = OwnerEntryIntentScope.projectRequestOf(context);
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
        clock: () => harness.now,
        onOpenTasks: () => router.go(kTasksRoute),
        onOpenProject: (id) =>
            router.router.go(kTasksRoute, extra: OpenProjectRequest(id)),
        onOpenAllProjects: () => router.router.go(
          kTasksRoute,
          extra: OwnerEntryIntent.tasksProjects,
        ),
        onOpenHabits: () => router.go(kHabitsRoute),
        onOpenFocus: () => router.go(kFocusRoute),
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
    expect(find.byKey(kOverviewBriefCardKey), findsOneWidget);
    expect(find.text('مهمة اليوم'), findsOneWidget);

    // Tapping a standalone task row opens Tasks.
    await tester.tap(find.byKey(overviewRowKey('a')));
    await tester.pumpAndSettle();
    expect(find.text('page tasks'), findsOneWidget);
    expect(taskIntent, isNull);

    // Tapping a project opens Tasks with OpenProjectRequest.
    router.go(kAchieveRoute);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(overviewProjectKey('p1')));
    await tester.pumpAndSettle();
    expect(find.text('page tasks'), findsOneWidget);
    expect(projectRequest?.projectId, 'p1');

    // Tapping «كل المشاريع» opens Tasks with tasksProjects intent.
    router.go(kAchieveRoute);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(kOverviewAllProjectsKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kOverviewAllProjectsKey));
    await tester.pumpAndSettle();
    expect(find.text('page tasks'), findsOneWidget);
    expect(taskIntent, OwnerEntryIntent.tasksProjects);

    // Tapping a habit row opens Habits.
    router.go(kAchieveRoute);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(overviewRowKey('h')));
    await tester.pumpAndSettle();
    expect(find.text('page habits'), findsOneWidget);

    // Tapping the Focus number card header opens Focus.
    router.go(kAchieveRoute);
    await tester.pumpAndSettle();
    await tester.tap(find.text('وقت التركيز'));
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
