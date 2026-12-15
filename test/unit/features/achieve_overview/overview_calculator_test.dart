import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_calculator.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';

void main() {
  final today = DateTime(2026, 12, 15);
  final morning = DateTime(2026, 12, 15, 9, 30);
  final evening = DateTime(2026, 12, 15, 17);

  OverviewTask task(
    String id, {
    String? title,
    DateTime? scheduledDate,
    int? minute,
    bool done = false,
    OverviewPriority priority = OverviewPriority.schedule,
    DateTime? completedAtUtc,
    DateTime? createdAtUtc,
    DateTime? deadlineUtc,
    String? projectId,
    String? projectName,
  }) => OverviewTask(
    id: id,
    title: title ?? 'Task $id',
    scheduledDate: scheduledDate,
    scheduledMinuteOfDay: minute,
    isCompleted: done,
    priority: priority,
    completedAtUtc: completedAtUtc,
    createdAtUtc: createdAtUtc ?? today.toUtc(),
    deadlineUtc: deadlineUtc,
    projectId: projectId,
    projectName: projectName,
  );

  OverviewHabit habit(
    String id, {
    String? name,
    int target = 1,
    int todayCount = 0,
    bool todayDone = false,
    bool todayDue = true,
    int streak = 0,
    DateTime? earliestDate,
    List<OverviewHabitDayStatus> recentDays = const [],
  }) => OverviewHabit(
    id: id,
    name: name ?? 'Habit $id',
    target: target,
    todayCount: todayCount,
    todayDone: todayDone,
    todayDue: todayDue,
    streak: streak,
    earliestDate: earliestDate ?? today,
    recentDays: recentDays,
  );

  group('greeting and brief rules', () {
    test('evening threshold starts at 17:00 local time', () {
      final before = computeOverview(
        OverviewInput(now: DateTime(2026, 12, 15, 16, 59)),
      );
      final at = computeOverview(OverviewInput(now: evening));
      expect(before.isEvening, isFalse);
      expect(at.isEvening, isTrue);
    });

    test('new user has empty collections and newUser mode', () {
      final snap = computeOverview(OverviewInput(now: morning));
      expect(snap.isNewUser, isTrue);
      expect(snap.mode, OverviewPageMode.newUser);
      expect(snap.brief.kind, OverviewBriefKind.newUser);
      expect(snap.brief.hasProgress, isFalse);
      expect(snap.numberCards, isEmpty);
      expect(snap.achievements, isEmpty);
      expect(snap.projectsInProgress, isEmpty);
    });

    test('nothing due today and no late/deadlines yields quiet mode', () {
      final snap = computeOverview(
        OverviewInput(
          now: morning,
          tasks: [
            task(
              'old',
              scheduledDate: DateTime(2026, 12, 10),
              done: true,
              completedAtUtc: DateTime(2026, 12, 10, 12).toUtc(),
            ),
          ],
        ),
      );
      expect(snap.isNewUser, isFalse);
      expect(snap.mode, OverviewPageMode.quiet);
      expect(snap.brief.kind, OverviewBriefKind.nothingToday);
      expect(snap.todayGroups, isEmpty);
    });

    test('all due today finished and nothing late yields allDone mode', () {
      final snap = computeOverview(
        OverviewInput(
          now: morning,
          tasks: [
            task(
              't1',
              scheduledDate: today,
              done: true,
              completedAtUtc: morning.toUtc(),
            ),
          ],
          habits: [habit('h1', todayDone: true, todayCount: 1)],
        ),
      );
      expect(snap.mode, OverviewPageMode.allDone);
      expect(snap.brief.kind, OverviewBriefKind.allDone);
      expect(snap.brief.doneToday, 2);
      expect(snap.brief.totalDueToday, 2);
      expect(snap.brief.progressPercent, 100);
    });

    test('only coming deadlines sets deadlinesOnly brief kind', () {
      final snap = computeOverview(
        OverviewInput(
          now: morning,
          tasks: [task('dl', deadlineUtc: DateTime(2026, 12, 17, 10).toUtc())],
        ),
      );
      expect(snap.mode, OverviewPageMode.normal);
      expect(snap.brief.kind, OverviewBriefKind.deadlinesOnly);
      expect(
        snap.todayGroups.single.kind,
        OverviewTodayGroupKind.comingDeadlines,
      );
    });

    test(
      'remaining brief picks earliest timed task, truncates > 28 chars, and flags yesterday-only late',
      () {
        final snap = computeOverview(
          OverviewInput(
            now: morning,
            tasks: [
              task('late1', scheduledDate: DateTime(2026, 12, 14)),
              task('late2', scheduledDate: DateTime(2026, 12, 14)),
              task(
                't_later',
                title: 'Later task',
                scheduledDate: today,
                minute: 15 * 60,
              ),
              task(
                't_early',
                title: '123456789012345678901234567890', // 30 chars
                scheduledDate: today,
                minute: 9 * 60 + 30,
              ),
            ],
            habits: [habit('h1')],
          ),
        );
        expect(snap.brief.kind, OverviewBriefKind.remaining);
        expect(snap.brief.openTasksCount, 2);
        expect(snap.brief.openHabitsCount, 1);
        expect(snap.brief.lateTasksCount, 2);
        expect(snap.brief.allLateAreYesterday, isTrue);
        expect(snap.brief.nextAppointmentMinuteOfDay, 9 * 60 + 30);
        expect(snap.brief.nextAppointmentTitle!.length, 28);
        expect(snap.brief.nextAppointmentTitle!.endsWith('…'), isTrue);
      },
    );

    test('allLateAreYesterday is false if any late task is > 1 day late', () {
      final snap = computeOverview(
        OverviewInput(
          now: morning,
          tasks: [
            task('l1', scheduledDate: DateTime(2026, 12, 14)),
            task('l2', scheduledDate: DateTime(2026, 12, 12)),
          ],
        ),
      );
      expect(snap.brief.lateTasksCount, 2);
      expect(snap.brief.allLateAreYesterday, isFalse);
    });
  });

  group('on you today groups, ordering, and 5-row cap', () {
    test('orders late oldest-first and today timed-then-priority', () {
      final snap = computeOverview(
        OverviewInput(
          now: morning,
          projects: [
            const OverviewProject(
              id: 'p1',
              name: 'Namaa',
              doneTasks: 1,
              totalTasks: 3,
              isFinished: false,
            ),
          ],
          tasks: [
            task('l_new', scheduledDate: DateTime(2026, 12, 14)),
            task('l_old', scheduledDate: DateTime(2026, 12, 11)),
            task(
              't_elim',
              scheduledDate: today,
              priority: OverviewPriority.eliminate,
            ),
            task(
              't_do',
              scheduledDate: today,
              priority: OverviewPriority.doFirst,
              projectId: 'p1',
            ),
            task(
              't_14',
              scheduledDate: today,
              minute: 14 * 60,
              priority: OverviewPriority.delegate,
            ),
            task(
              't_10',
              scheduledDate: today,
              minute: 10 * 60,
              deadlineUtc: DateTime(2026, 12, 17, 12).toUtc(),
            ),
            // Finished tasks are counted, not listed.
            task(
              't_done',
              scheduledDate: today,
              done: true,
              completedAtUtc: morning.toUtc(),
            ),
            // Future task with deadline in 2 days goes to comingDeadlines.
            task(
              'dl_future',
              scheduledDate: DateTime(2026, 12, 20),
              deadlineUtc: DateTime(2026, 12, 17, 9).toUtc(),
            ),
            // Deadline 4 days away is outside the 3-day window.
            task('dl_far', deadlineUtc: DateTime(2026, 12, 19, 9).toUtc()),
          ],
        ),
      );

      final lateGroup = snap.todayGroups.firstWhere(
        (g) => g.kind == OverviewTodayGroupKind.late,
      );
      expect(lateGroup.rows.map((r) => r.id), ['l_old', 'l_new']);
      expect((lateGroup.rows.first as OverviewTaskRow).daysLate, 4);

      final todayGroup = snap.todayGroups.firstWhere(
        (g) => g.kind == OverviewTodayGroupKind.todayTasks,
      );
      expect(todayGroup.rows.map((r) => r.id), [
        't_10',
        't_14',
        't_do',
        't_elim',
      ]);
      final doRow = todayGroup.rows[2] as OverviewTaskRow;
      expect(doRow.projectId, 'p1');
      expect(doRow.projectName, 'Namaa');
      expect((todayGroup.rows[0] as OverviewTaskRow).daysUntilDeadline, 2);

      final dlGroup = snap.todayGroups.firstWhere(
        (g) => g.kind == OverviewTodayGroupKind.comingDeadlines,
      );
      expect(dlGroup.rows.map((r) => r.id), ['dl_future']);
    });

    test('caps each group at 5 rows with overflowCount', () {
      final snap = computeOverview(
        OverviewInput(
          now: morning,
          tasks: [
            for (var i = 0; i < 8; i++) task('t$i', scheduledDate: today),
          ],
        ),
      );
      final group = snap.todayGroups.single;
      expect(group.totalCount, 8);
      expect(group.rows, hasLength(5));
      expect(group.overflowCount, 3);
      expect(group.hasMore, isTrue);
    });
  });

  group('number cards and 14-day comparison rule', () {
    test('firstDataDay 13 days ago hides comparison and ghosts earlier days', () {
      // Today is Dec 15; first data is Dec 13 (2 days ago -> bars 0..3 are ghost).
      final dec13 = DateTime(2026, 12, 13);
      final snap = computeOverview(
        OverviewInput(
          now: morning,
          tasks: [
            task(
              'a',
              scheduledDate: dec13,
              createdAtUtc: dec13.toUtc(),
              done: true,
              completedAtUtc: DateTime(2026, 12, 13, 12).toUtc(),
            ),
            task('b', scheduledDate: today, createdAtUtc: dec13.toUtc()),
          ],
        ),
      );
      expect(snap.hasComparison, isFalse);
      expect(snap.firstDataDay, dec13);
      final tasksCard = snap.numberCards.single;
      expect(tasksCard.kind, OverviewNumberCardKind.tasks);
      expect(tasksCard.hasComparison, isFalse);
      expect(tasksCard.delta, isNull);
      expect(tasksCard.bars.take(4).every((b) => b.isGhost), isTrue);
      expect(tasksCard.bars[4].value, 1); // Dec 13
      expect(tasksCard.bars[5].value, 0); // Dec 14
      expect(tasksCard.bars[6].value, 0); // Dec 15
      expect(tasksCard.bars[6].isToday, isTrue);

      // Exactly 13 days ago (Dec 2) -> still < 14 days ago -> no comparison.
      final dec2 = DateTime(2026, 12, 2);
      final snap13 = computeOverview(
        OverviewInput(
          now: morning,
          tasks: [task('t', scheduledDate: dec2, createdAtUtc: dec2.toUtc())],
        ),
      );
      expect(snap13.hasComparison, isFalse);
    });

    test('firstDataDay >= 14 days ago computes 7-day vs prior-7-day delta', () {
      final dec1 = DateTime(2026, 12); // 14 days before Dec 15
      final snap = computeOverview(
        OverviewInput(
          now: morning,
          tasks: [
            // Prior week (Dec 2..8): 3 completed tasks.
            for (var d = 2; d <= 4; d++)
              task(
                'pw$d',
                scheduledDate: DateTime(2026, 12, d),
                createdAtUtc: dec1.toUtc(),
                done: true,
                completedAtUtc: DateTime(2026, 12, d, 12).toUtc(),
              ),
            // Current week (Dec 9..15): 1 completed task (today).
            task(
              'cw1',
              scheduledDate: today,
              createdAtUtc: dec1.toUtc(),
              done: true,
              completedAtUtc: DateTime(2026, 12, 15, 8).toUtc(),
            ),
          ],
          focusEntries: [
            // Prior week: 60 min
            OverviewFocusSession(
              sessionId: 'f1',
              durationMinutes: 60,
              localDate: DateTime(2026, 12, 5),
            ),
            // Current week: 90 min (2 sessions today)
            OverviewFocusSession(
              sessionId: 'f2',
              durationMinutes: 45,
              localDate: today,
            ),
            OverviewFocusSession(
              sessionId: 'f3',
              durationMinutes: 45,
              localDate: today,
            ),
          ],
          pointAwards: [
            OverviewXpAward(
              amount: 40,
              awardedAtUtc: DateTime(2026, 12, 3, 12).toUtc(),
            ),
            OverviewXpAward(
              amount: 40,
              awardedAtUtc: DateTime(2026, 12, 15, 8).toUtc(),
            ),
          ],
        ),
      );

      expect(snap.hasComparison, isTrue);

      final tasksCard = snap.numberCards.firstWhere(
        (c) => c.kind == OverviewNumberCardKind.tasks,
      );
      expect(tasksCard.weekSummaryValue, 1);
      expect(tasksCard.previousWeekSummaryValue, 3);
      expect(tasksCard.delta, -2);

      final focusCard = snap.numberCards.firstWhere(
        (c) => c.kind == OverviewNumberCardKind.focus,
      );
      expect(focusCard.todayValue, 90);
      expect(focusCard.todayTotal, 2);
      expect(focusCard.weekSummaryValue, 90);
      expect(focusCard.previousWeekSummaryValue, 60);
      expect(focusCard.delta, 30);

      final xpCard = snap.numberCards.firstWhere(
        (c) => c.kind == OverviewNumberCardKind.xp,
      );
      expect(xpCard.todayValue, 40);
      expect(xpCard.delta, 0);
    });

    test('habits card computes per-day commitment % and longest streak', () {
      final dec1 = DateTime(2026, 12);
      final weekDays = [
        for (var i = 13; i >= 0; i--) overviewAddDays(today, -i),
      ];
      final snap = computeOverview(
        OverviewInput(
          now: morning,
          habits: [
            habit(
              'h1',
              name: 'Adhkar',
              streak: 14,
              todayDone: true,
              todayCount: 1,
              earliestDate: dec1,
              recentDays: [
                for (final d in weekDays)
                  OverviewHabitDayStatus(date: d, due: true, done: true),
              ],
            ),
            habit(
              'h2',
              name: 'Reading',
              streak: 3,
              earliestDate: dec1,
              recentDays: [
                for (final d in weekDays)
                  OverviewHabitDayStatus(
                    date: d,
                    due: true,
                    done: d.isBefore(DateTime(2026, 12, 9)),
                  ),
              ],
            ),
          ],
        ),
      );

      final habitsCard = snap.numberCards.single;
      expect(habitsCard.kind, OverviewNumberCardKind.habits);
      expect(habitsCard.todayValue, 1);
      expect(habitsCard.todayTotal, 2);
      expect(habitsCard.todayCommitmentPercent, 50);
      expect(habitsCard.longestStreak, 14);
      expect(habitsCard.weekSummaryValue, 50);
      expect(habitsCard.previousWeekSummaryValue, 100);
      expect(habitsCard.delta, -50);
    });

    test('unused sections are omitted from numberCards', () {
      final snap = computeOverview(
        OverviewInput(
          now: morning,
          tasks: [task('t1', scheduledDate: today)],
        ),
      );
      expect(snap.numberCards.map((c) => c.kind), [
        OverviewNumberCardKind.tasks,
      ]);
    });
  });

  group('achievements and projects in progress', () {
    test('achievements include only true lines for this week', () {
      final snap = computeOverview(
        OverviewInput(
          now: morning,
          tasks: [
            task(
              't1',
              title: 'Design',
              scheduledDate: DateTime(2026, 12, 14),
              done: true,
              completedAtUtc: DateTime(2026, 12, 14, 10).toUtc(),
            ),
            task(
              't2',
              title: 'Build',
              scheduledDate: DateTime(2026, 12, 14),
              done: true,
              completedAtUtc: DateTime(2026, 12, 14, 15).toUtc(),
            ),
          ],
          habits: [habit('h1', name: 'Fajr', streak: 12)],
          projects: [
            OverviewProject(
              id: 'p_old',
              name: 'Old Project',
              doneTasks: 3,
              totalTasks: 3,
              isFinished: true,
              finishedAtUtc: DateTime(2026, 12, 5, 12).toUtc(), // > 7 days ago
            ),
            OverviewProject(
              id: 'p_week',
              name: 'Week Project',
              doneTasks: 4,
              totalTasks: 4,
              isFinished: true,
              finishedAtUtc: DateTime(2026, 12, 13, 18).toUtc(),
            ),
          ],
          focusEntries: [
            OverviewFocusSession(
              sessionId: 'f_old',
              durationMinutes: 300,
              localDate: DateTime(2026, 12), // outside this week
              taskId: 't_old',
              taskTitle: 'Old task',
            ),
            OverviewFocusSession(
              sessionId: 'f1',
              durationMinutes: 50,
              localDate: DateTime(2026, 12, 14),
              taskId: 't1',
              taskTitle: 'Design',
            ),
          ],
        ),
      );

      expect(snap.achievements, hasLength(4));
      final bestDay = snap.achievements[0] as OverviewBestDayAchievement;
      expect(bestDay.date, DateTime(2026, 12, 14));
      expect(bestDay.tasksDone, 2);

      final streak = snap.achievements[1] as OverviewStreakAchievement;
      expect(streak.habitName, 'Fajr');
      expect(streak.days, 12);

      final proj = snap.achievements[2] as OverviewFinishedProjectAchievement;
      expect(proj.projectId, 'p_week');

      final focus = snap.achievements[3] as OverviewTopFocusAchievement;
      expect(focus.taskId, 't1');
      expect(focus.minutes, 50);
    });

    test(
      'projects in progress filters out finished, sorts by nearest date, caps at 3',
      () {
        final snap = computeOverview(
          OverviewInput(
            now: morning,
            projects: [
              const OverviewProject(
                id: 'done',
                name: 'Done',
                doneTasks: 2,
                totalTasks: 2,
                isFinished: true,
              ),
              OverviewProject(
                id: 'p_nodate',
                name: 'No date',
                doneTasks: 1,
                totalTasks: 4,
                isFinished: false,
                nextOpenTaskTitle: 'Step A',
              ),
              OverviewProject(
                id: 'p_later',
                name: 'Later',
                doneTasks: 2,
                totalTasks: 5,
                isFinished: false,
                deadlineDay: DateTime(2026, 12, 20),
                nextOpenTaskTitle: 'Step B',
              ),
              OverviewProject(
                id: 'p_today',
                name: 'Today',
                doneTasks: 3,
                totalTasks: 6,
                isFinished: false,
                openDates: [today],
                deadlineDay: DateTime(2026, 12, 25),
                nextOpenTaskTitle: 'Step C',
              ),
              OverviewProject(
                id: 'p_tomorrow',
                name: 'Tomorrow',
                doneTasks: 0,
                totalTasks: 2,
                isFinished: false,
                openDates: [DateTime(2026, 12, 16)],
              ),
            ],
          ),
        );

        expect(snap.projectsInProgress.map((p) => p.id), [
          'p_today',
          'p_tomorrow',
          'p_later',
        ]);
        expect(snap.projectsInProgress.first.daysUntilNearestDate, 0);
        expect(snap.projectsInProgress.first.nextOpenTaskTitle, 'Step C');
      },
    );
  });
}
