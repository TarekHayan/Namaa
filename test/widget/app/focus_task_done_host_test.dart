import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/theme/app_digits.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_task_done_host.dart';

import '../../support/focus_plan_harness.dart';

/// The «المهمة خلصت؟» question opens on any page of the app frame, not only
/// on Focus (010, 2026-12-13).
void main() {
  setUpAll(useLatinDigits);

  late PlanHarness h;
  late FoundationAppRouter router;
  final sounds = <String>[];

  Future<void> pumpApp(WidgetTester tester) async {
    sounds.clear();
    h = PlanHarness();
    h.tasks.latest = [planTask('t1', 60, kPlan)];
    h.sessions.seed('t1', 50);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    router = FoundationAppRouter(
      rootBuilder: (_) => const Scaffold(body: Text('home page')),
      cloudSession: const TasksPreviewSession(),
      tasksBuilder: (_, _) => const Scaffold(
        key: Key('tasks_page'),
        body: Center(child: Text('tasks page')),
      ),
      frame: AppFrameServices(
        pageHost: (context, child) => FocusTaskDoneHost(
          coordinator: h.plans,
          stringsResolver: resolveFocusStrings,
          onUserCompleted: sounds.add,
          child: child,
        ),
      ),
    );
    addTearDown(() {
      router.dispose();
      unawaited(h.dispose());
    });
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router.router,
        locale: const Locale('ar'),
        theme: AppTheme.namaa,
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      ),
    );
    h.session.emit(
      const CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: 'owner-a',
      ),
    );
    router.go(kTasksRoute);
    await tester.pumpAndSettle();
    await h.plans.linkTask(h.tasks.latest.first);
    await tester.pump();
  }

  /// Runs the final 10 minute session to its end with Focus closed.
  Future<void> finishFinalSession(WidgetTester tester) async {
    await h.service.start();
    await tester.pump();
    h.clock.advance(const Duration(minutes: 10));
    await tester.pump(const Duration(minutes: 10));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('it opens on the Tasks tab after the final session and '
      '«أيوه» completes the task', (tester) async {
    await pumpApp(tester);
    expect(find.byKey(const Key('tasks_page')), findsOneWidget);
    expect(find.byKey(kFocusScreenKey), findsNothing);
    expect(find.byKey(kFocusTaskDonePanelKey), findsNothing);

    await finishFinalSession(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(kFocusTaskDonePanelKey), findsOneWidget);
    expect(sounds, isEmpty, reason: 'the question itself is silent');
    expect(find.text('المهمة خلصت؟'), findsOneWidget);
    expect(find.byKey(const Key('tasks_page')), findsOneWidget);

    await tester.tap(find.byKey(kFocusTaskDoneYesKey));
    await tester.pumpAndSettle();

    expect(h.actions.completed, ['t1']);
    // The completion sound comes only after the person's answer (011).
    expect(sounds, ['t1']);
    expect(h.plans.pendingDone, isNull);
    expect(h.service.current.timer.taskLink, isNull);
    expect(find.text('تم إنجاز المهمة'), findsOneWidget);
  });

  testWidgets('«لسه» clears the question and keeps the task open', (
    tester,
  ) async {
    await pumpApp(tester);
    await finishFinalSession(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(kFocusTaskDoneNoKey));
    await tester.pumpAndSettle();

    expect(find.byKey(kFocusTaskDonePanelKey), findsNothing);
    expect(h.actions.completed, isEmpty);
    expect(sounds, isEmpty);
    expect(h.plans.pendingDone, isNull);
    expect(h.service.current.timer.taskLink?.taskId, 't1');
  });

  testWidgets('it waits while the app is in the background', (tester) async {
    await pumpApp(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await finishFinalSession(tester);
    await tester.pumpAndSettle();
    expect(h.plans.pendingDone, isNotNull);
    expect(find.byKey(kFocusTaskDonePanelKey), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.byKey(kFocusTaskDonePanelKey), findsOneWidget);
  });

  testWidgets('it waits while another dialog is open', (tester) async {
    await pumpApp(tester);
    final context = tester.element(find.byKey(const Key('tasks_page')));
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(
          key: Key('other_dialog'),
          content: Text('another dialog'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await finishFinalSession(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('other_dialog')), findsOneWidget);
    expect(find.byKey(kFocusTaskDonePanelKey), findsNothing);

    Navigator.of(context, rootNavigator: true).pop();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('other_dialog')), findsNothing);
    expect(find.byKey(kFocusTaskDonePanelKey), findsOneWidget);
  });
}
