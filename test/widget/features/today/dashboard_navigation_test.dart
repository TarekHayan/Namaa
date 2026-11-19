import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/today_localization_adapter.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/features/today/domain/today_agenda.dart';
import 'package:namma_project/features/today/domain/today_calendar.dart';
import 'package:namma_project/features/today/domain/today_models.dart';
import 'package:namma_project/features/today/domain/today_projection.dart';
import 'package:namma_project/features/today/domain/today_scope.dart';
import 'package:namma_project/features/today/domain/today_section.dart';
import 'package:namma_project/features/today/presentation/dashboard_preview_data.dart';
import 'package:namma_project/features/today/presentation/today_dashboard_view.dart';
import 'package:namma_project/features/today/presentation/today_state.dart';
import 'package:namma_project/features/today/presentation/widgets/today_timeline_section.dart';

TodayState _createTestState({int xpAmount = 250}) {
  final day = TodayLocalDate(2026, 10, 24);
  final task = TodayTaskReference(
    taskId: 'task-1',
    ownerId: 'test-user',
    title: 'Test urgent task',
    scheduledLocalDate: day,
    scheduledMinuteOfDay: 600,
    estimatedDurationMinutes: 30,
    isCompleted: false,
    isUrgentImportant: true,
    isOverdue: false,
    ownerOrder: 1,
  );
  final habit = TodayHabitReference(
    habitId: 'habit-1',
    ownerId: 'test-user',
    name: 'Test daily habit',
    localDate: day,
    isDue: true,
    isCompleted: false,
    earnedWhileDue: false,
    currentStreak: 3,
    ownerOrder: 1,
  );

  return TodayState.loading(
    TodayScope.account(accountId: 'test-user', generation: 1),
    TodayCalendar(
      localDate: day,
      nowUtc: DateTime.utc(2026, 10, 24, 10),
      utcOffsetMinutes: 180,
      dayStartUtc: DateTime.utc(2026, 10, 24),
      nextDayStartUtc: DateTime.utc(2026, 10, 25),
      projectionRevision: 1,
    ),
  ).copyWith(
    xp: TodaySection<TodayXpSummary>.available(
      TodayXpSummary(awards: const [], amount: xpAmount),
    ),
    tasks: TodaySection<TodayTaskSummary>.available(
      TodayTaskSummary(
        items: [task],
        completedCount: 0,
        overdueCount: 0,
        doFirst: [task],
      ),
    ),
    habits: TodaySection<TodayHabitSummary>.available(
      TodayHabitSummary(items: [habit], completedCount: 0),
    ),
  );
}

Widget _wrapView({
  required TodayState state,
  required VoidCallback onTasks,
  required VoidCallback onHabits,
  required VoidCallback onPreferences,
  VoidCallback? onNewTask,
  VoidCallback? onNewHabit,
  VoidCallback? onTaskMatrix,
  VoidCallback? onTaskOverdue,
  VoidCallback? onPrayer,
  void Function(String, bool)? onSetTaskCompleted,
  ValueChanged<DashboardPreviewFeature>? onOpenPreview,
}) {
  return MaterialApp(
    localizationsDelegates: FoundationLocalizations.localizationsDelegates,
    supportedLocales: FoundationLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: Builder(
      builder: (context) => TodayDashboardView(
        state: state,
        strings: resolveTodayStrings(context),
        onRefresh: () {},
        onTasks: onTasks,
        onHabits: onHabits,
        onPreferences: onPreferences,
        onNewTask: onNewTask,
        onNewHabit: onNewHabit,
        onTaskMatrix: onTaskMatrix,
        onTaskOverdue: onTaskOverdue,
        onPrayer: onPrayer,
        onOpenPreview: onOpenPreview,
        onRetryTasks: () {},
        onRetryHabits: () {},
        onRetryXp: () {},
        onSetTaskCompleted: onSetTaskCompleted ?? (_, _) {},
        onSetHabitCompleted: (_, _) {},
      ),
    ),
  );
}

void main() {
  group('T037 Dashboard Navigation Tests', () {
    testWidgets('timeline places timed owner tasks among sample checkpoints', (
      tester,
    ) async {
      TodayTaskReference task(String id, int minute) => TodayTaskReference(
        taskId: id,
        ownerId: 'test-user',
        title: id,
        scheduledLocalDate: TodayLocalDate(2026, 10, 24),
        scheduledMinuteOfDay: minute,
        estimatedDurationMinutes: 30,
        isCompleted: false,
        isUrgentImportant: false,
        isOverdue: false,
        ownerOrder: 1,
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates:
              FoundationLocalizations.localizationsDelegates,
          supportedLocales: FoundationLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => SingleChildScrollView(
                child: TodayTimelineSection(
                  agenda: TodayAgenda(
                    timed: [task('late', 18 * 60), task('early', 5 * 60)],
                    untimed: const [],
                  ),
                  currentMinuteOfDay: 10 * 60,
                  strings: resolveTodayStrings(context),
                  colors: AppColors.light,
                  onOpenTasks: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final copy = FoundationLocalizations.of(
        tester.element(find.byType(TodayTimelineSection)),
      );
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('today_timeline_task_early')))
            .dy,
        lessThan(tester.getTopLeft(find.text(copy.dashboardAdhkarMorning)).dy),
      );
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('today_timeline_task_late')))
            .dy,
        greaterThan(
          tester.getTopLeft(find.text(copy.dashboardFocusPomodoroTitle)).dy,
        ),
      );
    });
    testWidgets('task cards open Tasks while explicit actions complete them', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var opens = 0;
      var completions = 0;
      await tester.pumpWidget(
        _wrapView(
          state: _createTestState(),
          onTasks: () => opens++,
          onHabits: () {},
          onPreferences: () {},
          onSetTaskCompleted: (_, _) => completions++,
        ),
      );
      await tester.pumpAndSettle();

      final timelineCard = find.byKey(
        const ValueKey('today_timeline_task_task-1'),
      );
      await Scrollable.ensureVisible(
        tester.element(timelineCard),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(timelineCard);
      expect(opens, 1);
      expect(completions, 0);

      final priorityCard = find.byKey(
        const ValueKey('today_priority_task_task-1'),
      );
      await Scrollable.ensureVisible(
        tester.element(priorityCard),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(priorityCard);
      expect(opens, 2);
      expect(completions, 0);

      await tester.tap(find.byKey(const ValueKey('today_task_action_task-1')));
      expect(completions, 1);
    });

    testWidgets('pending task action is visible and cannot be repeated', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var completions = 0;
      await tester.pumpWidget(
        _wrapView(
          state: _createTestState().copyWith(
            taskActions: const {
              'task-1': TodayActionFeedback(TodayActionPhase.pending, true),
            },
          ),
          onTasks: () {},
          onHabits: () {},
          onPreferences: () {},
          onSetTaskCompleted: (_, _) => completions++,
        ),
      );
      await tester.pumpAndSettle();
      final action = find.byKey(const ValueKey('today_task_action_task-1'));
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      expect(find.text('Saving…'), findsWidgets);
      expect(tester.widget<IconButton>(action).onPressed, isNull);
      expect(completions, 0);
    });

    testWidgets(
      'Prayer quick hub opens Prayer and other hubs open their section pages',
      (tester) async {
        tester.view.physicalSize = const Size(400 * 3, 1600 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var prayerOpened = 0;
        final opened = <DashboardPreviewFeature>[];
        await tester.pumpWidget(
          _wrapView(
            state: _createTestState(),
            onTasks: () {},
            onHabits: () {},
            onPreferences: () {},
            onPrayer: () => prayerOpened++,
            onOpenPreview: opened.add,
          ),
        );
        await tester.pumpAndSettle();

        final prayerHub = find.descendant(
          of: find.byKey(kDashboardHubsGroup),
          matching: find.text('Prayer times'),
        );
        await tester.ensureVisible(prayerHub);
        await tester.tap(prayerHub);
        expect(prayerOpened, 1);

        final hubTitles = ['Focus', 'Quran', 'Adhkar', 'Qiyam', 'Counters'];

        for (final title in hubTitles) {
          final hubFinder = find.descendant(
            of: find.byKey(kDashboardHubsGroup),
            matching: find.text(title),
          );
          expect(hubFinder, findsOneWidget);
          await Scrollable.ensureVisible(
            tester.element(hubFinder),
            alignment: 0.5,
          );
          await tester.pumpAndSettle();
          await tester.tap(hubFinder);
          await tester.pumpAndSettle();
        }
        expect(opened, [
          DashboardPreviewFeature.focus,
          DashboardPreviewFeature.quran,
          DashboardPreviewFeature.adhkar,
          DashboardPreviewFeature.qiyam,
          DashboardPreviewFeature.counters,
        ]);
      },
    );

    testWidgets('Each preview card opens its section page', (tester) async {
      tester.view.physicalSize = const Size(400 * 3, 2400 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var prayerOpened = 0;
      final opened = <DashboardPreviewFeature>[];
      await tester.pumpWidget(
        _wrapView(
          state: _createTestState(),
          onTasks: () {},
          onHabits: () {},
          onPreferences: () {},
          onPrayer: () => prayerOpened++,
          onOpenPreview: opened.add,
        ),
      );
      await tester.pumpAndSettle();

      // 1. Prayer Card
      await tester.ensureVisible(find.byKey(kDashboardPrayerGroup));
      await tester.tap(find.byKey(kDashboardPrayerGroup));
      await tester.pumpAndSettle();
      expect(prayerOpened, 1);

      // 2. Quran Card
      await tester.ensureVisible(find.byKey(kDashboardQuranGroup));
      final quranBtn = find.descendant(
        of: find.byKey(kDashboardQuranGroup),
        matching: find.text('Continue reading'),
      );
      await tester.ensureVisible(quranBtn);
      await tester.tap(quranBtn);
      await tester.pumpAndSettle();
      expect(opened.last, DashboardPreviewFeature.quran);

      // 3. Finance Card
      await tester.ensureVisible(find.byKey(kDashboardFinanceGroup));
      final financeDetails = find.descendant(
        of: find.byKey(kDashboardFinanceGroup),
        matching: find.byIcon(Icons.arrow_forward_ios_rounded),
      );
      await tester.ensureVisible(financeDetails);
      await tester.tap(financeDetails);
      await tester.pumpAndSettle();
      expect(opened.last, DashboardPreviewFeature.finance);

      // 4. Counters Card
      await tester.ensureVisible(find.byKey(kDashboardCountersGroup));
      final counterHeader = find.descendant(
        of: find.byKey(kDashboardCountersGroup),
        matching: find.byIcon(Icons.arrow_forward_ios_rounded),
      );
      await tester.ensureVisible(counterHeader);
      await tester.tap(counterHeader);
      await tester.pumpAndSettle();
      expect(opened.last, DashboardPreviewFeature.counters);
    });
  });
}
