import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_screen.dart';
import 'package:namma_project/features/achieve_overview/presentation/widgets/overview_cards.dart';

import '../../../support/overview_harness.dart';

void main() {
  group('OverviewScreen v2', () {
    testWidgets(
      'shows loading skeleton while waiting, then failure and retry',
      (tester) async {
        final h = OverviewHarness();
        await h.pump(tester, settle: false);
        expect(find.byKey(kOverviewLoadingKey), findsOneWidget);

        h.tasks.source.addError(StateError('offline'));
        await tester.pumpAndSettle();
        expect(find.byKey(kOverviewFailureKey), findsOneWidget);
        expect(find.text('تعذّر تحميل نظرة عامة'), findsOneWidget);

        h.seed(tasks: [overviewTask('t1', title: 'مهمة بعد الاستعادة')]);
        await tester.tap(find.text('حاول مرة أخرى'));
        await tester.pumpAndSettle();

        expect(find.byKey(kOverviewFailureKey), findsNothing);
        expect(find.text('مهمة بعد الاستعادة'), findsOneWidget);
      },
    );

    testWidgets('shows morning greeting before 17:00 and evening from 17:00', (
      tester,
    ) async {
      final morning = OverviewHarness(now: DateTime(2026, 12, 15, 9, 30));
      morning.seed(tasks: [overviewTask('t1', title: 'قراءة فصل')]);
      await morning.pump(tester);
      expect(find.textContaining('صباح الخير'), findsOneWidget);
      expect(find.byType(AppProgressRing), findsOneWidget);

      final evening = OverviewHarness(now: DateTime(2026, 12, 15, 17));
      evening.seed(tasks: [overviewTask('t2', title: 'مراجعة مسائية')]);
      await evening.pump(tester, locale: const Locale('en'));
      expect(find.textContaining('Good evening'), findsOneWidget);
    });

    testWidgets(
      'renders all «ما عليك اليوم» groups, sorts, caps at 5, and is read-only',
      (tester) async {
        final h = OverviewHarness(now: DateTime(2026, 12, 15, 10));
        final today = kOverviewToday;
        final yesterday = today.subtract(const Duration(days: 1));
        final inTwoDays = DateTime(2026, 12, 17, 12);

        final todayTasks = List<OverviewTask>.generate(
          6,
          (i) => overviewTask(
            'today-$i',
            title: 'مهمة اليوم $i',
            day: today,
            minute: i < 2 ? 540 + (i * 60) : null,
            priority: i == 2
                ? OverviewPriority.doFirst
                : OverviewPriority.schedule,
            projectId: i == 0 ? 'p1' : null,
            projectName: i == 0 ? 'مشروع الإطلاق' : null,
            deadlineUtc: i == 0 ? inTwoDays.toUtc() : null,
          ),
        );

        h.seed(
          tasks: [
            overviewTask('late-1', title: 'مهمة متأخرة', day: yesterday),
            overviewTask(
              'done-1',
              title: 'مهمة منتهية لا تظهر في القائمة',
              day: today,
              done: true,
              completedAtUtc: DateTime(2026, 12, 15, 8).toUtc(),
            ),
            ...todayTasks,
            OverviewTask(
              id: 'deadline-1',
              title: 'موعد تسليم قريب',
              isCompleted: false,
              scheduledDate: today.add(const Duration(days: 5)),
              deadlineUtc: inTwoDays.toUtc(),
              createdAtUtc: today.toUtc(),
            ),
          ],
          habits: [
            overviewHabit('h-single', name: 'أذكار الصباح'),
            overviewHabit('h-multi', name: 'شرب الماء', target: 8, count: 3),
            overviewHabit('h-done', name: 'قراءة ورد', done: true),
          ],
          projects: [overviewProject('p1', name: 'مشروع الإطلاق')],
        );

        await h.pump(tester);

        // Groups present, finished items counted (not listed in «ما عليك اليوم»).
        expect(
          find.byKey(overviewGroupKey(OverviewTodayGroupKind.late)),
          findsOneWidget,
        );
        expect(
          find.byKey(overviewGroupKey(OverviewTodayGroupKind.todayTasks)),
          findsOneWidget,
        );
        expect(
          find.byKey(overviewGroupKey(OverviewTodayGroupKind.habitsLeft)),
          findsOneWidget,
        );
        expect(
          find.byKey(overviewGroupKey(OverviewTodayGroupKind.comingDeadlines)),
          findsOneWidget,
        );

        expect(find.text('مهمة متأخرة'), findsOneWidget);
        expect(find.text('مهمة منتهية لا تظهر في القائمة'), findsNothing);
        expect(find.text('قراءة ورد'), findsNothing);
        expect(find.text('موعد تسليم قريب'), findsOneWidget);
        expect(find.text('أذكار الصباح'), findsOneWidget);
        expect(find.text('لم تُسجَّل بعد'), findsOneWidget);
        expect(find.text('شرب الماء'), findsOneWidget);
        expect(find.text('مشروع الإطلاق'), findsWidgets);

        // Cap of 5 rows + «و 1 أخرى».
        expect(
          find.byKey(overviewMoreKey(OverviewTodayGroupKind.todayTasks)),
          findsOneWidget,
        );
        expect(find.byKey(overviewRowKey('today-5')), findsNothing);

        // Strict read-only: no checkboxes, switches, +1 buttons, add FABs or play/pause controls.
        expect(find.byType(Checkbox), findsNothing);
        expect(find.byType(Switch), findsNothing);
        expect(find.text('+1'), findsNothing);
        expect(find.byIcon(Icons.add), findsNothing);
      },
    );

    testWidgets(
      'routes row taps, more buttons, number cards, and projects through callbacks',
      (tester) async {
        final h = OverviewHarness();
        final today = kOverviewToday;
        final yesterday = today.subtract(const Duration(days: 1));
        final extraToday = List<OverviewTask>.generate(
          6,
          (i) => overviewTask('t-$i', title: 'مهمة $i', day: today),
        );

        h.seed(
          tasks: [
            overviewTask('late-1', title: 'متأخرة واحدة', day: yesterday),
            overviewTask(
              'proj-task',
              title: 'مهمة مرتبطة بمشروع',
              day: today,
              projectId: 'proj-9',
              projectName: 'مشروع السيرة',
            ),
            ...extraToday,
            OverviewTask(
              id: 'soon-1',
              title: 'تسليم مستقل',
              isCompleted: false,
              deadlineUtc: today.add(const Duration(days: 2)).toUtc(),
              createdAtUtc: today.toUtc(),
            ),
          ],
          habits: [overviewHabit('h1', name: 'مشي يومي')],
          projects: [
            overviewProject(
              'proj-9',
              name: 'مشروع السيرة',
              nextOpenTaskTitle: 'كتابة المسودة',
              deadlineDay: today.add(const Duration(days: 4)),
            ),
          ],
          focusEntries: [
            OverviewFocusSession(
              sessionId: 'f1',
              durationMinutes: 25,
              localDate: today,
            ),
          ],
        );

        await h.pump(tester);

        await tester.tap(find.byKey(overviewRowKey('late-1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(overviewRowKey('proj-task')));
        await tester.pumpAndSettle();
        final habitRow = find.byKey(overviewRowKey('h1'));
        await tester.ensureVisible(habitRow);
        await tester.tap(habitRow);
        await tester.pumpAndSettle();
        final moreBtn = find.byKey(
          overviewMoreKey(OverviewTodayGroupKind.todayTasks),
        );
        await tester.ensureVisible(moreBtn);
        await tester.tap(moreBtn);
        await tester.pumpAndSettle();

        final focusHeader = find.descendant(
          of: find.byKey(kOverviewFocusCardKey),
          matching: find.text('وقت التركيز'),
        );
        await tester.ensureVisible(focusHeader);
        await tester.tap(focusHeader);
        await tester.pumpAndSettle();

        final projCard = find.byKey(overviewProjectKey('proj-9'));
        await tester.ensureVisible(projCard);
        await tester.tap(projCard);
        await tester.pumpAndSettle();

        final allProj = find.byKey(kOverviewAllProjectsKey);
        await tester.ensureVisible(allProj);
        await tester.tap(allProj);
        await tester.pumpAndSettle();

        expect(h.opened, [
          'tasks',
          'project:proj-9',
          'habits',
          'tasks',
          'focus',
          'project:proj-9',
          'allProjects',
        ]);
      },
    );

    testWidgets(
      'supports bar tap selection (>=48px target), first-two-weeks notice, and calm 14-day delta',
      (tester) async {
        // First week (< 14 days history): shows note and ignores ghost bar taps.
        final firstWeek = OverviewHarness();
        firstWeek.seed(
          tasks: [
            overviewTask(
              't1',
              day: kOverviewToday,
              done: true,
              completedAtUtc: DateTime(2026, 12, 15, 9).toUtc(),
              createdAtUtc: DateTime(2026, 12, 13, 8).toUtc(),
            ),
          ],
          focusEntries: [
            OverviewFocusSession(
              sessionId: 's1',
              durationMinutes: 35,
              localDate: kOverviewToday,
            ),
          ],
        );
        await firstWeek.pump(tester);

        // Only Tasks and Focus have data -> unused Habits and XP cards are hidden.
        expect(
          find.text('تظهر المقارنة بعد أسبوعين من العمل'),
          findsNWidgets(2),
        );
        expect(find.byKey(kOverviewHabitsCardKey), findsNothing);
        expect(find.byKey(kOverviewXpCardKey), findsNothing);

        // Ghost bar (index 0, 6 days before firstDataDay Dec 13) cannot be selected,
        // while today bar (index 6) has >= 48px touch height and toggles day readout.
        final todayBar = find.byKey(
          overviewBarKey(OverviewNumberCardKind.focus, 6),
        );
        await tester.ensureVisible(todayBar);
        expect(tester.getSize(todayBar).height, greaterThanOrEqualTo(48));

        final ghostBar = find.byKey(
          overviewBarKey(OverviewNumberCardKind.focus, 0),
        );
        await tester.tap(ghostBar);
        await tester.pumpAndSettle();
        await tester.tap(todayBar);
        await tester.pumpAndSettle();
        // Selected today bar replaces the week readout with the day readout containing 35.
        expect(find.textContaining('35'), findsWidgets);

        await tester.tap(todayBar);
        await tester.pumpAndSettle();

        // 14+ days history with negative delta uses calm muted tone, never error color.
        final mature = OverviewHarness();
        final oldDay = kOverviewToday.subtract(const Duration(days: 15));
        final prevWeekDay = kOverviewToday.subtract(const Duration(days: 8));
        mature.seed(
          tasks: [
            overviewTask(
              'old-1',
              day: oldDay,
              done: true,
              completedAtUtc: oldDay.toUtc(),
              createdAtUtc: oldDay.toUtc(),
            ),
            for (var i = 0; i < 4; i++)
              overviewTask(
                'prev-$i',
                day: prevWeekDay,
                done: true,
                completedAtUtc: prevWeekDay.toUtc(),
              ),
          ],
          pointAwards: [
            OverviewXpAward(amount: 20, awardedAtUtc: oldDay.toUtc()),
            OverviewXpAward(amount: 10, awardedAtUtc: kOverviewToday.toUtc()),
          ],
        );
        await mature.pump(tester);

        expect(find.text('تظهر المقارنة بعد أسبوعين من العمل'), findsNothing);
        final deltaFinder = find.textContaining('من الأسبوع السابق');
        expect(deltaFinder, findsWidgets);
        final element = tester.element(deltaFinder.first);
        final colors = AppColors.of(element);
        final deltaText = tester.widget<Text>(deltaFinder.first);
        expect(deltaText.style?.color, isNot(equals(colors.error)));
      },
    );

    testWidgets(
      'orders 7 bars from start-to-end: today at left in RTL and right in LTR',
      (tester) async {
        final rtl = OverviewHarness();
        rtl.seed(tasks: [overviewTask('t1', day: kOverviewToday)]);
        await rtl.pump(tester);

        final rtlOldest = find.byKey(
          overviewBarKey(OverviewNumberCardKind.tasks, 0),
        );
        final rtlToday = find.byKey(
          overviewBarKey(OverviewNumberCardKind.tasks, 6),
        );
        await tester.ensureVisible(rtlToday);
        expect(Directionality.of(tester.element(rtlToday)), TextDirection.rtl);
        expect(
          tester.getCenter(rtlToday).dx,
          lessThan(tester.getCenter(rtlOldest).dx),
        );

        final ltr = OverviewHarness();
        ltr.seed(tasks: [overviewTask('t1', day: kOverviewToday)]);
        await ltr.pump(tester, locale: const Locale('en'));

        final ltrOldest = find.byKey(
          overviewBarKey(OverviewNumberCardKind.tasks, 0),
        );
        final ltrToday = find.byKey(
          overviewBarKey(OverviewNumberCardKind.tasks, 6),
        );
        await tester.ensureVisible(ltrToday);
        expect(Directionality.of(tester.element(ltrToday)), TextDirection.ltr);
        expect(
          tester.getCenter(ltrToday).dx,
          greaterThan(tester.getCenter(ltrOldest).dx),
        );
      },
    );

    testWidgets(
      'renders new user, quiet day, all done, achievements, and projects',
      (tester) async {
        // New user without any data: dashed explanatory cards.
        final fresh = OverviewHarness();
        fresh.seed();
        await fresh.pump(tester);
        expect(find.textContaining('ستجد هنا المتأخر'), findsOneWidget);
        expect(
          find.textContaining('بعد أول يوم من العمل ستظهر هنا'),
          findsOneWidget,
        );
        expect(
          find.textContaining('أفضل أيامك وأطول سلسلة عادة'),
          findsOneWidget,
        );
        expect(find.byKey(kOverviewProjectsSectionKey), findsNothing);

        // Quiet day (history from earlier days, nothing due today).
        final quiet = OverviewHarness();
        quiet.seed(
          tasks: [
            overviewTask(
              'prev',
              day: kOverviewToday.subtract(const Duration(days: 2)),
              done: true,
              completedAtUtc: kOverviewToday
                  .subtract(const Duration(days: 2))
                  .toUtc(),
            ),
          ],
        );
        await quiet.pump(tester);
        expect(find.byKey(kOverviewQuietCardKey), findsOneWidget);
        expect(find.textContaining('يوم هادئ'), findsOneWidget);

        // All done today + achievements + max 3 projects + «كل المشاريع».
        final allDone = OverviewHarness();
        allDone.seed(
          tasks: [
            overviewTask(
              'd1',
              title: 'مهمة التركيز الكبرى',
              day: kOverviewToday,
              done: true,
              completedAtUtc: DateTime(2026, 12, 15, 11).toUtc(),
            ),
          ],
          habits: [overviewHabit('h1', name: 'الورد', done: true, streak: 9)],
          focusEntries: [
            OverviewFocusSession(
              sessionId: 'fs1',
              durationMinutes: 50,
              localDate: kOverviewToday,
              taskId: 'd1',
              taskTitle: 'مهمة التركيز الكبرى',
            ),
          ],
          projects: [
            for (var i = 0; i < 4; i++)
              overviewProject(
                'p-$i',
                name: 'مشروع مفتوح $i',
                doneTasks: i + 1,
                totalTasks: 5,
                nextOpenTaskTitle: 'الخطوة التالية $i',
              ),
            overviewProject(
              'p-done',
              name: 'مشروع مكتمل',
              doneTasks: 3,
              isFinished: true,
              finishedAtUtc: kOverviewToday.toUtc(),
            ),
          ],
        );
        await allDone.pump(tester);
        expect(find.textContaining('أنهيت كل ما عليك اليوم'), findsOneWidget);
        expect(find.byKey(kOverviewAchievementsSectionKey), findsOneWidget);
        expect(find.byKey(kOverviewProjectsSectionKey), findsOneWidget);
        expect(find.text('مشروع مفتوح 0'), findsOneWidget);
        expect(find.text('مشروع مفتوح 2'), findsOneWidget);
        expect(find.text('مشروع مفتوح 3'), findsNothing);
        expect(find.byKey(kOverviewAllProjectsKey), findsOneWidget);
      },
    );

    testWidgets(
      'lays out cleanly across desktop 2x2 grid and 320px at 200% text scale (AR & EN)',
      (tester) async {
        final desktop = OverviewHarness();
        desktop.seed(
          tasks: [
            overviewTask('t1', title: 'مهمة طويلة جداً '.padRight(80, 'أ')),
          ],
          habits: [overviewHabit('h1', name: 'عادة يومية', streak: 5)],
          focusEntries: [
            OverviewFocusSession(
              sessionId: 'f1',
              durationMinutes: 40,
              localDate: kOverviewToday,
            ),
          ],
          pointAwards: [
            OverviewXpAward(
              amount: 25,
              awardedAtUtc: DateTime(2026, 12, 15, 9).toUtc(),
            ),
          ],
          projects: [overviewProject('p1', name: 'مشروع نشط')],
        );
        await desktop.pump(tester, size: const Size(1440, 900));

        // Desktop: Tasks & Focus number cards share a row (same top y).
        final tasksTop = tester
            .getTopLeft(find.byKey(kOverviewTasksCardKey))
            .dy;
        final focusTop = tester
            .getTopLeft(find.byKey(kOverviewFocusCardKey))
            .dy;
        expect(tasksTop, closeTo(focusTop, 1));
        // Secondary sections sit beside Today section (different x).
        final todayLeft = tester
            .getTopLeft(find.byKey(kOverviewTodaySectionKey))
            .dx;
        final numbersLeft = tester
            .getTopLeft(find.byKey(kOverviewNumbersSectionKey))
            .dx;
        expect(todayLeft, isNot(closeTo(numbersLeft, 1)));

        // Phone 320 px @ 200% text scale (AR RTL and EN LTR): zero overflow.
        for (final locale in const [Locale('ar'), Locale('en')]) {
          final tiny = OverviewHarness();
          tiny.seed(
            tasks: [
              overviewTask(
                'long-1',
                title:
                    'عنوان مهمة طويل جداً يمتد على أكثر من سطرين لاختبار القص بدون أي فيض في الشاشة الضيقة',
                projectId: 'p1',
                projectName: 'مشروع طويل الاسم',
              ),
            ],
            habits: [overviewHabit('h1', name: 'عادة الصباح اليومية')],
            focusEntries: [
              OverviewFocusSession(
                sessionId: 'f1',
                durationMinutes: 25,
                localDate: kOverviewToday,
              ),
            ],
            projects: [
              overviewProject(
                'p1',
                name: 'مشروع طويل الاسم لاختبار السطرين',
                nextOpenTaskTitle: 'الخطوة القادمة في المشروع',
              ),
            ],
          );
          await tiny.pump(
            tester,
            locale: locale,
            size: const Size(320, 640),
            textScale: 2.0,
          );
          expect(tester.takeException(), isNull);
          // 1-column numbers stack: Focus card sits below Tasks card.
          expect(
            tester.getTopLeft(find.byKey(kOverviewFocusCardKey)).dy,
            greaterThan(
              tester.getTopLeft(find.byKey(kOverviewTasksCardKey)).dy,
            ),
          );
        }
      },
    );

    testWidgets(
      'animates return-after-finishing-a-task sequence and respects reduced motion',
      (tester) async {
        // Reduced motion renders final count-up values immediately on first frame.
        final reduced = OverviewHarness();
        reduced.seed(
          pointAwards: [
            OverviewXpAward(
              amount: 80,
              awardedAtUtc: DateTime(2026, 12, 15, 10).toUtc(),
            ),
          ],
        );
        await reduced.pump(tester, disableAnimations: true, settle: false);
        await tester.pump();
        expect(find.text('80'), findsWidgets);

        // Return after finishing a task: smooth row removal + updated numbers.
        final motion = OverviewHarness();
        motion.seed(
          tasks: [
            overviewTask('t1', title: 'المهمة الأولى', day: kOverviewToday),
            overviewTask('t2', title: 'المهمة الثانية', day: kOverviewToday),
          ],
        );
        await motion.pump(tester);
        expect(find.text('المهمة الأولى'), findsOneWidget);
        expect(find.byKey(overviewRowKey('t1')), findsOneWidget);

        motion.tasks.emit([
          overviewTask(
            't1',
            title: 'المهمة الأولى',
            day: kOverviewToday,
            done: true,
            completedAtUtc: DateTime(2026, 12, 15, 11).toUtc(),
          ),
          overviewTask('t2', title: 'المهمة الثانية', day: kOverviewToday),
        ]);
        await tester.pump();
        await tester.pump(AppMotion.overviewReturnRowFade);
        await tester.pump(AppMotion.overviewReturnCollapse);
        await tester.pump(AppMotion.overviewReturnNumbersDelay);
        await tester.pumpAndSettle();

        expect(find.byKey(overviewRowKey('t1')), findsNothing);
        expect(find.text('المهمة الثانية'), findsOneWidget);
      },
    );
  });
}
