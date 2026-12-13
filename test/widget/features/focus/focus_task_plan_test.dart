import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/theme/app_digits.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_task_done_host.dart';

import '../../../support/focus_plan_harness.dart';
import '../../../support/focus_test_support.dart';

void main() {
  setUpAll(useLatinDigits);

  late PlanHarness h;
  late FocusCubit cubit;

  Future<void> setUp(
    WidgetTester tester,
    List<FocusTaskOption> tasks, {
    Size size = const Size(390, 1200),
    bool withActions = true,
    Map<String, int> focused = const {},
  }) async {
    h = PlanHarness();
    h.tasks.latest = tasks;
    focused.forEach(h.sessions.seed);
    h.session.emit(
      const CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: 'owner-a',
      ),
    );
    await tester.pump();
    await tester.pump();
    cubit = FocusCubit(
      ownerId: 'owner-a',
      service: h.service,
      clock: h.clock,
      tasks: h.tasks,
      sessions: h.sessions,
      plans: withActions ? h.plans : null,
    );
    addTearDown(() {
      unawaited(cubit.close());
      unawaited(h.dispose());
    });
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: AppTheme.namaa,
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        home: AppWorldTheme(
          world: AppWorld.achieve,
          child: FocusTaskDoneHost(
            coordinator: h.plans,
            stringsResolver: resolveFocusStrings,
            child: FocusScreen(
              cubit: cubit,
              stringsResolver: resolveFocusStrings,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> link(WidgetTester tester, String id) async {
    await cubit.linkTask(h.tasks.latest.firstWhere((task) => task.id == id));
    await tester.pump();
    await tester.pump();
  }

  Future<void> runSession(WidgetTester tester, int minutes) async {
    await tester.ensureVisible(find.byKey(kFocusStartPauseKey));
    await tester.tap(find.byKey(kFocusStartPauseKey));
    await tester.pump();
    await tester.pump();
    h.clock.advance(Duration(minutes: minutes));
    await tester.pump(Duration(minutes: minutes));
    await tester.pump();
    await tester.pump();
  }

  FocusTimer timer() => cubit.state.timer;

  group('a task with a focus setup', () {
    testWidgets('linking it gives the timer its lengths and shows the setup', (
      tester,
    ) async {
      await setUp(tester, [planTask('t1', 60, kPlan)]);
      expect(timer().lengths.focusMinutes, 25);

      await tester.tap(find.byKey(kFocusTaskFieldKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Task t1'));
      await tester.pumpAndSettle();

      expect(timer().taskLink?.taskId, 't1');
      expect(timer().lengths.focusMinutes, 25);
      expect(timer().lengths.shortBreakMinutes, 5);
      expect(timer().lengths.longBreakMinutes, 20);
      expect(find.byKey(kFocusPlanLineKey), findsOneWidget);
      expect(find.text('جلسة 1 من 3'), findsOneWidget);
      expect(
        find.text('تركيز 25 د · استراحة 5 د · طويلة 20 د كل 2 جلسات'),
        findsOneWidget,
      );
      expect(find.byKey(kFocusPlanEditKey), findsOneWidget);
    });

    testWidgets('the last session is only the remainder of the duration', (
      tester,
    ) async {
      await setUp(tester, [planTask('t1', 60, kPlan)], focused: {'t1': 50});
      await link(tester, 't1');

      expect(timer().lengths.focusMinutes, 10);
      expect(find.text('جلسة 3 من 3'), findsOneWidget);
      expect(findCountdown('10:00'), findsOneWidget);
    });

    testWidgets(
      'after each session the next break is prepared: short, then long after every second',
      (tester) async {
        await setUp(tester, [planTask('t1', 60, kPlan)]);
        await link(tester, 't1');

        await runSession(tester, 25);
        expect(timer().mode, FocusMode.shortBreak);
        expect(timer().status, FocusTimerStatus.idle);
        expect(findCountdown('05:00'), findsOneWidget);

        // The break runs, then the second focus session is a full one.
        await runSession(tester, 5);
        expect(timer().mode, FocusMode.focus);
        expect(timer().lengths.focusMinutes, 25);
        expect(findCountdown('25:00'), findsOneWidget);

        await runSession(tester, 25);
        // The second session ends the pair: a long break, then 10 minutes
        // are left for the last session.
        expect(timer().mode, FocusMode.longBreak);
        expect(timer().status, FocusTimerStatus.idle);
        expect(findCountdown('20:00'), findsOneWidget);
        expect(timer().lengths.focusMinutes, 10);

        await runSession(tester, 20);
        expect(timer().mode, FocusMode.focus);
        expect(findCountdown('10:00'), findsOneWidget);
        expect(find.byKey(kFocusTaskDonePanelKey), findsNothing);
      },
    );

    testWidgets(
      'after the last session no break is prepared and «المهمة خلصت؟» asks; «أيوه» completes the task',
      (tester) async {
        await setUp(tester, [planTask('t1', 60, kPlan)], focused: {'t1': 50});
        await link(tester, 't1');

        await runSession(tester, 10);

        expect(find.byKey(kFocusTaskDonePanelKey), findsOneWidget);
        expect(find.text('المهمة خلصت؟'), findsOneWidget);
        expect(timer().mode, FocusMode.focus);
        // The user's own lengths are back.
        expect(timer().lengths.focusMinutes, 25);
        expect(timer().lengths.shortBreakMinutes, 5);
        expect(timer().lengths.longBreakMinutes, 15);

        await tester.tap(find.byKey(kFocusTaskDoneYesKey));
        await tester.pumpAndSettle();

        expect(h.actions.completed, ['t1']);
        expect(timer().taskLink, isNull);
        expect(find.text('تم إنجاز المهمة'), findsOneWidget);
      },
    );

    testWidgets(
      '«لسه» keeps the task open and Focus keeps the global lengths',
      (tester) async {
        await setUp(tester, [planTask('t1', 60, kPlan)], focused: {'t1': 50});
        await link(tester, 't1');

        await runSession(tester, 10);
        await tester.tap(find.byKey(kFocusTaskDoneNoKey));
        await tester.pumpAndSettle();

        expect(h.actions.completed, isEmpty);
        expect(timer().taskLink?.taskId, 't1');
        expect(timer().mode, FocusMode.focus);
        expect(timer().lengths.focusMinutes, 25);
        expect(findCountdown('25:00'), findsOneWidget);
        // Extra time still runs as a normal session.
        await runSession(tester, 25);
        expect(find.byKey(kFocusTaskDonePanelKey), findsNothing);
        expect(timer().mode, FocusMode.shortBreak);
      },
    );

    testWidgets(
      '«تعديل الإعداد» opens the four steppers and saves to the task',
      (tester) async {
        await setUp(tester, [planTask('t1', 60, kPlan)]);
        await link(tester, 't1');

        await tester.ensureVisible(find.byKey(kFocusPlanEditKey));
        await tester.tap(find.byKey(kFocusPlanEditKey));
        await tester.pumpAndSettle();

        expect(find.byKey(kFocusPlanSheetKey), findsOneWidget);
        expect(find.text('إعداد التركيز للمهمة'), findsOneWidget);
        expect(find.text('استراحة طويلة بعد كل … جلسات'), findsOneWidget);
        String valueOf(Key key) =>
            tester.widget<TextField>(find.byKey(key)).controller!.text;
        expect(valueOf(kFocusPlanFocusFieldKey), '25');
        expect(valueOf(kFocusPlanShortFieldKey), '5');
        expect(valueOf(kFocusPlanLongFieldKey), '20');
        expect(valueOf(kFocusPlanEveryFieldKey), '2');

        await tester.enterText(find.byKey(kFocusPlanFocusFieldKey), '30');
        await tester.enterText(find.byKey(kFocusPlanEveryFieldKey), '3');
        await tester.pump();
        await tester.tap(find.byKey(kFocusCustomSaveKey));
        await tester.pumpAndSettle();

        expect(h.actions.saved.single.$1, 't1');
        expect(h.actions.saved.single.$2.focusMinutes, 30);
        expect(h.actions.saved.single.$2.longBreakEvery, 3);
        expect(find.byKey(kFocusPlanSheetKey), findsNothing);
        // The saved setup reaches the timer through the task stream.
        expect(timer().lengths.focusMinutes, 30);
        expect(findCountdown('30:00'), findsOneWidget);
      },
    );
  });

  group('a task with a duration and no focus setup', () {
    testWidgets(
      'linking it sets the setup up by itself from the user lengths, and «تعديل الإعداد» opens it',
      (tester) async {
        await setUp(tester, [planTask('t1', 60)]);
        expect(h.actions.saved, isEmpty);
        await link(tester, 't1');

        // Saved once, as if the setup were switched on: the user's lengths
        // and a long break every 4 sessions.
        expect(h.actions.saved, hasLength(1));
        expect(h.actions.saved.single.$1, 't1');
        final plan = h.actions.saved.single.$2;
        expect(plan.focusMinutes, 25);
        expect(plan.shortBreakMinutes, 5);
        expect(plan.longBreakMinutes, 15);
        expect(plan.longBreakEvery, 4);
        expect(find.byKey(kFocusPlanSummaryKey), findsOneWidget);
        expect(find.byKey(kFocusPlanEditKey), findsOneWidget);
        expect(timer().lengths.focusMinutes, 25);

        await tester.ensureVisible(find.byKey(kFocusPlanEditKey));
        await tester.tap(find.byKey(kFocusPlanEditKey));
        await tester.pumpAndSettle();

        String valueOf(Key key) =>
            tester.widget<TextField>(find.byKey(key)).controller!.text;
        expect(valueOf(kFocusPlanFocusFieldKey), '25');
        expect(valueOf(kFocusPlanShortFieldKey), '5');
        expect(valueOf(kFocusPlanLongFieldKey), '15');
        expect(valueOf(kFocusPlanEveryFieldKey), '4');

        await tester.enterText(find.byKey(kFocusPlanFocusFieldKey), '20');
        await tester.pump();
        await tester.tap(find.byKey(kFocusCustomSaveKey));
        await tester.pumpAndSettle();

        expect(h.actions.saved, hasLength(2));
        expect(h.actions.saved.last.$2.focusMinutes, 20);
        expect(timer().lengths.focusMinutes, 20);
        expect(find.byKey(kFocusPlanSummaryKey), findsOneWidget);
      },
    );

    testWidgets('the automatic focus length is clamped to the task duration', (
      tester,
    ) async {
      await setUp(tester, [planTask('t1', 20)]);
      await link(tester, 't1');

      // The 25 minute default is lowered to the 20 minute duration.
      expect(h.actions.saved.single.$2.focusMinutes, 20);
      expect(timer().lengths.focusMinutes, 20);

      await tester.ensureVisible(find.byKey(kFocusPlanEditKey));
      await tester.tap(find.byKey(kFocusPlanEditKey));
      await tester.pumpAndSettle();

      String valueOf(Key key) =>
          tester.widget<TextField>(find.byKey(key)).controller!.text;
      expect(valueOf(kFocusPlanFocusFieldKey), '20');
      await tester.enterText(find.byKey(kFocusPlanFocusFieldKey), '21');
      await tester.pump();
      expect(find.text('أدخل رقمًا من 1 إلى 20'), findsOneWidget);
      final save = tester.widget(find.byKey(kFocusCustomSaveKey));
      expect(save is AppButton && save.onPressed != null, isFalse);
    });

    testWidgets(
      'a refused automatic save is not retried: no setup shows and the timer keeps the user lengths',
      (tester) async {
        await setUp(tester, [planTask('t1', 60)]);
        h.actions.failSave = true;
        await link(tester, 't1');

        expect(h.actions.saved, isEmpty);
        expect(timer().taskLink?.taskId, 't1');
        expect(timer().lengths.focusMinutes, 25);
        expect(find.byKey(kFocusPlanSummaryKey), findsNothing);
        expect(find.byKey(kFocusPlanEditKey), findsNothing);
      },
    );

    testWidgets(
      'a refused save from the setup sheet keeps it open and says so',
      (tester) async {
        await setUp(tester, [planTask('t1', 60)]);
        await link(tester, 't1');

        await tester.ensureVisible(find.byKey(kFocusPlanEditKey));
        await tester.tap(find.byKey(kFocusPlanEditKey));
        await tester.pumpAndSettle();
        h.actions.failSave = true;
        await tester.tap(find.byKey(kFocusCustomSaveKey));
        await tester.pump();
        await tester.pump();

        expect(find.byKey(kFocusPlanSheetKey), findsOneWidget);
        expect(find.text('تعذّر حفظ إعداد التركيز'), findsOneWidget);
      },
    );

    testWidgets('the custom lengths of a linked task stop at its duration', (
      tester,
    ) async {
      await setUp(tester, [planTask('t1', 20)]);
      await link(tester, 't1');

      await tester.ensureVisible(find.byKey(kFocusPresetCustomKey));
      await tester.tap(find.byKey(kFocusPresetCustomKey));
      await tester.pumpAndSettle();

      String valueOf(Key key) =>
          tester.widget<TextField>(find.byKey(key)).controller!.text;
      expect(valueOf(kFocusCustomFocusFieldKey), '20');
      await tester.enterText(find.byKey(kFocusCustomFocusFieldKey), '25');
      await tester.pump();
      expect(find.text('أدخل رقمًا من 1 إلى 20'), findsOneWidget);
    });
  });

  group('a task without a duration', () {
    testWidgets(
      'global lengths, no counter, no setup, asked after each session',
      (tester) async {
        await setUp(tester, [planTask('t1', null)]);
        await link(tester, 't1');

        expect(find.byKey(kFocusPlanLineKey), findsNothing);
        expect(h.actions.saved, isEmpty);
        expect(timer().lengths.focusMinutes, 25);

        await runSession(tester, 25);
        expect(timer().mode, FocusMode.shortBreak);
        expect(timer().lengths.focusMinutes, 25);
        // No duration means no end to reach: «المهمة خلصت؟» is asked after
        // every completed session (FR-063).
        expect(find.byKey(kFocusTaskDonePanelKey), findsOneWidget);
        expect(find.text('المهمة خلصت؟'), findsOneWidget);
      },
    );

    testWidgets(
      'without a way to write tasks no setup is made and the edit button is hidden',
      (tester) async {
        await setUp(tester, [planTask('t1', 60)], withActions: false);
        await link(tester, 't1');

        expect(h.actions.saved, isEmpty);
        expect(find.byKey(kFocusPlanEditKey), findsNothing);
      },
    );
  });
}
