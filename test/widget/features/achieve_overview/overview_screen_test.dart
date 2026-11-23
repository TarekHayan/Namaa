import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/widgets/app_character.dart';
import 'package:namma_project/app/widgets/app_world_scene.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_screen.dart';
import 'package:namma_project/features/achieve_overview/presentation/widgets/overview_cards.dart';
import 'package:namma_project/features/achieve_overview/presentation/widgets/overview_cover.dart';

import '../../../support/overview_harness.dart';

const _map = OverviewMap(
  id: 'map-1',
  title: 'خطة الموقع الجديد',
  nodeCount: 8,
  completedCount: 3,
  progressPercent: 37,
);

/// Seven tasks for today, three done.
List<OverviewTask> _week() => [
  overviewTask('done-a', done: true),
  overviewTask('done-b', done: true),
  overviewTask('done-c', done: true),
  overviewTask('late', title: 'تسديد فاتورة الإنترنت', minute: 17 * 60),
  overviewTask(
    'review',
    title: 'مراجعة عرض المشروع قبل الاجتماع',
    minute: 10 * 60,
    first: true,
  ),
  overviewTask('plan', title: 'تجهيز خطة المذاكرة للأسبوع القادم'),
  overviewTask('other-day', day: DateTime(2026, 11, 20)),
];

/// The cover's scene (the page also shows Bud in its «no open tasks» row).
AppWorldScene _cover(WidgetTester tester) => tester.widget<AppWorldScene>(
  find.descendant(
    of: find.byKey(kOverviewCoverKey),
    matching: find.byType(AppWorldScene),
  ),
);

void main() {
  group('loading and failure', () {
    testWidgets('loading shows a skeleton announced once, no data', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final harness = OverviewHarness();
      await harness.pump(tester, settle: false);
      expect(find.byKey(kOverviewLoadingKey), findsOneWidget);
      expect(find.byKey(kOverviewCoverKey), findsNothing);
      expect(find.bySemanticsLabel('جارٍ تحميل النظرة العامة'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('a source that fails offers a retry', (tester) async {
      final harness = OverviewHarness();
      await harness.pump(tester, settle: false);
      harness.tasks.source.addError(StateError('boom'));
      await tester.pumpAndSettle();
      expect(find.byKey(kOverviewFailureKey), findsOneWidget);
      expect(find.text('تعذر تحميل النظرة العامة.'), findsOneWidget);
      harness.seed(tasks: [overviewTask('a')]);
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.byKey(kOverviewFailureKey), findsNothing);
      expect(find.byKey(kOverviewTasksCardKey), findsOneWidget);
    });
  });

  group('the overview of a day', () {
    testWidgets('cover: the evening greeting, the date and the progress', (
      tester,
    ) async {
      final harness = OverviewHarness();
      harness.seed(tasks: _week(), map: _map);
      await harness.pump(tester);
      expect(find.byKey(kOverviewCoverKey), findsOneWidget);
      expect(find.text('مساء الخير'), findsOneWidget);
      expect(find.text('الخميس 19 نوفمبر'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(kOverviewChipKey),
          matching: find.text('3 من 6 مهام اليوم'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the morning has its own greeting and sky', (tester) async {
      final harness = OverviewHarness(now: DateTime(2026, 11, 19, 8));
      harness.seed(tasks: _week());
      await harness.pump(tester);
      expect(find.text('صباح الخير'), findsOneWidget);
      final scene = _cover(tester);
      expect(scene.evening, isFalse);
      expect(scene.moment, AppSceneMoment.cover);
    });

    testWidgets('the flag climbs with the tasks done', (tester) async {
      final harness = OverviewHarness();
      harness.seed(tasks: _week());
      await harness.pump(tester);
      var scene = _cover(tester);
      expect(scene.done, OverviewCover.sceneDone(6, 3));
      expect(scene.total, OverviewCover.sceneTotal(6));
      harness.tasks.emit([
        for (final task in _week().take(5))
          overviewTask(task.id, done: true, title: task.title),
      ]);
      await tester.pumpAndSettle();
      scene = _cover(tester);
      expect(scene.done, scene.total);
      expect(scene.motion, AppSceneMotion.celebration);
    });

    testWidgets('scene steps are three to nine whatever the day holds', (
      tester,
    ) async {
      expect(OverviewCover.sceneTotal(0), 3);
      expect(OverviewCover.sceneTotal(2), 3);
      expect(OverviewCover.sceneTotal(7), 7);
      expect(OverviewCover.sceneTotal(30), 9);
      expect(OverviewCover.sceneDone(0, 0), 0);
      expect(OverviewCover.sceneDone(2, 2), 3);
      expect(OverviewCover.sceneDone(30, 15), 4);
    });

    testWidgets('today: the next three open tasks, timed first', (
      tester,
    ) async {
      final harness = OverviewHarness();
      harness.seed(tasks: _week());
      await harness.pump(tester);
      expect(find.byKey(kOverviewTasksCardKey), findsOneWidget);
      expect(find.text('مهام اليوم'), findsOneWidget);
      expect(find.text('كل المهام'), findsOneWidget);
      // Done tasks and tasks of another day are not listed.
      expect(find.byKey(const ValueKey('overview-task-done-a')), findsNothing);
      expect(
        find.byKey(const ValueKey('overview-task-other-day')),
        findsNothing,
      );
      final rows = [
        for (final id in ['review', 'late', 'plan'])
          tester.getTopLeft(find.byKey(ValueKey('overview-task-$id'))).dy,
      ];
      expect(rows, orderedEquals([...rows]..sort()));
      expect(find.text('10:00 · افعل أولاً'), findsOneWidget);
      expect(find.text('17:00'), findsOneWidget);
      expect(find.text('اليوم'), findsOneWidget);
    });

    testWidgets('only three rows are listed', (tester) async {
      final harness = OverviewHarness();
      harness.seed(tasks: [for (var i = 0; i < 6; i++) overviewTask('t$i')]);
      await harness.pump(tester);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('overview-task-'),
        ),
        findsNWidgets(kOverviewTaskRows),
      );
    });

    testWidgets('habits: the summary line and the due habits as habit rows', (
      tester,
    ) async {
      final harness = OverviewHarness();
      harness.seed(
        tasks: _week(),
        habits: [
          overviewHabit('read', name: 'قراءة 10 صفحات', streak: 5),
          overviewHabit('words', name: 'حفظ كلمات جديدة', done: true),
          overviewHabit('gym', name: 'رياضة'),
          overviewHabit('rest', name: 'يوم راحة', due: false),
        ],
      );
      await harness.pump(tester);
      expect(find.byKey(kOverviewHabitsCardKey), findsOneWidget);
      expect(find.text('أنجزت 1 من 3 عادات مطلوبة اليوم'), findsOneWidget);
      expect(find.text('قراءة 10 صفحات'), findsOneWidget);
      expect(find.text('رياضة'), findsOneWidget);
      expect(find.text('حفظ كلمات جديدة'), findsOneWidget);
      // A habit that is not due today is not listed.
      expect(find.text('يوم راحة'), findsNothing);
      // Open ones first, the finished one after.
      expect(
        tester.getTopLeft(find.text('قراءة 10 صفحات')).dy,
        lessThan(tester.getTopLeft(find.text('حفظ كلمات جديدة')).dy),
      );
    });

    testWidgets('latest map: its title and progress', (tester) async {
      final handle = tester.ensureSemantics();
      final harness = OverviewHarness();
      harness.seed(tasks: _week(), map: _map);
      await harness.pump(tester);
      expect(find.byKey(kOverviewMapCardKey), findsOneWidget);
      expect(find.text('آخر خريطة'), findsOneWidget);
      expect(find.text('خطة الموقع الجديد'), findsOneWidget);
      expect(find.text('3 من 8 · 37%'), findsOneWidget);
      expect(
        find.bySemanticsLabel('آخر خريطة: خطة الموقع الجديد، 3 من 8'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('no map: the card is not shown; focus is quiet «قريبًا»', (
      tester,
    ) async {
      final harness = OverviewHarness();
      harness.seed(tasks: _week());
      await harness.pump(tester);
      expect(find.byKey(kOverviewMapCardKey), findsNothing);
      expect(find.byKey(kOverviewFocusCardKey), findsOneWidget);
      expect(find.text('تركيز'), findsOneWidget);
      expect(find.text('قريبًا'), findsOneWidget);
    });

    testWidgets('English: the same page in LTR', (tester) async {
      final harness = OverviewHarness();
      harness.seed(tasks: _week(), map: _map);
      await harness.pump(tester, locale: const Locale('en'));
      expect(find.text('Good evening'), findsOneWidget);
      expect(find.text('Thursday, 19 November'), findsOneWidget);
      expect(find.text('3 of 6 tasks today'), findsOneWidget);
      expect(find.text('Today’s tasks'), findsOneWidget);
      expect(find.text('All tasks'), findsOneWidget);
      expect(find.text('Latest map'), findsOneWidget);
      expect(find.text('Focus'), findsOneWidget);
    });
  });

  group('the first visit', () {
    testWidgets('welcomes with one step and what the tools are', (
      tester,
    ) async {
      final harness = OverviewHarness();
      harness.seed();
      await harness.pump(tester);
      expect(find.text('خطوتك الأولى'), findsOneWidget);
      expect(
        find.text('مكان هادئ لمهامك وعاداتك. ابدأ بخطوة واحدة.'),
        findsOneWidget,
      );
      expect(find.text('أضف مهمتك الأولى'), findsOneWidget);
      expect(find.text('ما ستجده في «إنجاز»'), findsOneWidget);
      expect(find.text('ما تريد إنجازه اليوم وبعده.'), findsOneWidget);
      expect(find.text('خطوات صغيرة تتكرر.'), findsOneWidget);
      expect(find.text('أفكار كبيرة مقسّمة إلى فروع.'), findsOneWidget);
      // No cards of data and no progress chip.
      expect(find.byKey(kOverviewTasksCardKey), findsNothing);
      expect(find.byKey(kOverviewHabitsCardKey), findsNothing);
      expect(find.byKey(kOverviewChipKey), findsNothing);
      expect(_cover(tester).done, 0);
    });

    testWidgets('«أضف مهمتك الأولى» opens a new task', (tester) async {
      final harness = OverviewHarness();
      harness.seed();
      await harness.pump(tester);
      await tester.tap(find.byKey(kOverviewFirstTaskKey));
      await tester.pump();
      expect(harness.opened, ['first task']);
    });

    testWidgets('a task on another day is enough to skip the welcome', (
      tester,
    ) async {
      final harness = OverviewHarness();
      harness.seed(tasks: [overviewTask('later', day: DateTime(2026, 12))]);
      await harness.pump(tester);
      expect(find.byKey(kOverviewIntroCardKey), findsNothing);
      expect(find.byKey(kOverviewTasksCardKey), findsOneWidget);
      expect(find.text('لا مهام مفتوحة لليوم.'), findsOneWidget);
      // Nothing was planned for today, so «بُرعُم» waits; it celebrates only
      // when today's tasks are done.
      final bud = tester.widget<AppWorldScene>(
        find.descendant(
          of: find.byKey(kOverviewNoOpenCharacterKey),
          matching: find.byType(AppWorldScene),
        ),
      );
      expect(bud.pose, AppCharacterPose.wait);
    });
  });

  group('everything done', () {
    testWidgets('says so and shows the finished scene', (tester) async {
      final harness = OverviewHarness();
      harness.seed(
        tasks: [for (var i = 0; i < 7; i++) overviewTask('d$i', done: true)],
        habits: [overviewHabit('read', done: true)],
      );
      await harness.pump(tester);
      expect(
        find.descendant(
          of: find.byKey(kOverviewChipKey),
          matching: find.text('أنجزت كل مهام اليوم'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(kOverviewNoOpenKey), findsOneWidget);
      expect(find.text('لا مهام مفتوحة لليوم.'), findsOneWidget);
      final scene = _cover(tester);
      expect(scene.done, scene.total);
      // The cover keeps its flat scene; Bud celebrates in the empty row.
      expect(scene.moment, AppSceneMoment.cover);
      final bud = tester.widget<AppWorldScene>(
        find.descendant(
          of: find.byKey(kOverviewNoOpenCharacterKey),
          matching: find.byType(AppWorldScene),
        ),
      );
      expect(bud.moment, AppSceneMoment.pose);
      expect(bud.pose, AppCharacterPose.celebrate);
    });
  });

  group('checking off', () {
    testWidgets('a task uses the Tasks path: points toast and undo', (
      tester,
    ) async {
      final harness = OverviewHarness();
      harness.seed(tasks: _week());
      await harness.pump(tester);
      await tester.tap(find.byKey(const ValueKey('overview-task-review')));
      await tester.pumpAndSettle();
      expect(harness.tasks.completed, ['review']);
      expect(harness.tasks.days.single, DateTime(2026, 11, 19));
      expect(find.text('أحسنت! +20 XP'), findsOneWidget);
      expect(find.byKey(kOverviewUndoKey), findsOneWidget);
      // The row stays a moment, filled, before it leaves the list.
      harness.tasks.emit([
        for (final task in _week())
          if (task.id == 'review')
            overviewTask('review', title: task.title, done: true)
          else
            task,
      ]);
      await tester.pump();
      expect(
        find.byKey(const ValueKey('overview-task-review')),
        findsOneWidget,
      );
      await tester.pump(AppMotion.completedRowHold);
      await tester.pump();
      expect(find.byKey(const ValueKey('overview-task-review')), findsNothing);
      await tester.tap(find.byKey(kOverviewUndoKey));
      await tester.pumpAndSettle();
      expect(harness.tasks.reopened, ['review']);
    });

    testWidgets('a task that earned its points before shows the plain toast', (
      tester,
    ) async {
      final harness = OverviewHarness();
      harness.tasks.xp = 0;
      harness.seed(tasks: _week());
      await harness.pump(tester);
      await tester.tap(find.byKey(const ValueKey('overview-task-plan')));
      await tester.pumpAndSettle();
      expect(find.text('اكتملت المهمة'), findsOneWidget);
    });

    testWidgets('a day that changed refreshes and says nothing was saved', (
      tester,
    ) async {
      final harness = OverviewHarness();
      harness.tasks.failWith = AppFailure.recoverable(
        category: AppFailureCategory.validation,
        messageKey: 'tasks.validation.stale_day',
        occurredAt: DateTime.utc(2026, 11, 19),
      );
      harness.seed(tasks: _week());
      await harness.pump(tester);
      await tester.tap(find.byKey(const ValueKey('overview-task-plan')));
      await tester.pumpAndSettle();
      expect(harness.tasks.completed, isEmpty);
      expect(
        find.text(
          'بدأ يوم جديد فتحدّثت القائمة، ولم يُحفظ الإنجاز. حاول مرة أخرى.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a habit check-in and a counter «+1» go to the Habits path', (
      tester,
    ) async {
      final harness = OverviewHarness();
      harness.seed(
        tasks: _week(),
        habits: [
          overviewHabit('read', name: 'قراءة'),
          overviewHabit('water', name: 'ماء', target: 8, count: 2),
        ],
      );
      await harness.pump(tester);
      await tester.tap(find.byKey(const ValueKey('habit-complete-read')));
      await tester.pump();
      expect(harness.habits.checkedIn, ['read@2026-11-19']);
      await tester.tap(find.text('+1'));
      await tester.pump();
      expect(harness.habits.incremented, ['water']);
    });

    testWidgets('a finished habit is undone by its check', (tester) async {
      final harness = OverviewHarness();
      harness.seed(
        tasks: _week(),
        habits: [overviewHabit('read', name: 'قراءة', done: true)],
      );
      await harness.pump(tester);
      await tester.tap(find.byKey(const ValueKey('habit-undo-read')));
      await tester.pump();
      expect(harness.habits.undone, ['read']);
    });
  });

  group('navigation', () {
    testWidgets('«كل المهام», «فتح العادات» and the latest map', (
      tester,
    ) async {
      final harness = OverviewHarness();
      harness.seed(
        tasks: _week(),
        habits: [overviewHabit('read', name: 'قراءة')],
        map: _map,
      );
      await harness.pump(tester);
      await tester.tap(find.byKey(kOverviewAllTasksKey));
      await tester.tap(find.byKey(kOverviewOpenHabitsKey));
      await tester.tap(find.byKey(kOverviewMapCardKey));
      await tester.tap(find.text('قراءة'));
      await tester.pump();
      expect(harness.opened, ['tasks', 'habits', 'map', 'habits']);
    });
  });

  group('layout', () {
    testWidgets('a phone is one column', (tester) async {
      final harness = OverviewHarness();
      harness.seed(
        tasks: _week(),
        habits: [overviewHabit('read', name: 'قراءة')],
        map: _map,
      );
      await harness.pump(tester);
      final tasks = tester.getRect(find.byKey(kOverviewTasksCardKey));
      final habits = tester.getRect(find.byKey(kOverviewHabitsCardKey));
      expect(tasks.left, habits.left);
      expect(tasks.bottom, lessThanOrEqualTo(habits.top));
    });

    for (final locale in const [Locale('ar'), Locale('en')]) {
      testWidgets('wider is two columns, in reading order '
          '(${locale.languageCode})', (tester) async {
        final harness = OverviewHarness();
        harness.seed(
          tasks: _week(),
          habits: [overviewHabit('read', name: 'قراءة')],
          map: _map,
        );
        await harness.pump(tester, locale: locale, size: const Size(1280, 900));
        final tasks = tester.getRect(find.byKey(kOverviewTasksCardKey));
        final habits = tester.getRect(find.byKey(kOverviewHabitsCardKey));
        expect(tasks.top, habits.top);
        if (locale.languageCode == 'ar') {
          expect(tasks.left, greaterThan(habits.left));
        } else {
          expect(tasks.left, lessThan(habits.left));
        }
        expect(tester.takeException(), isNull);
      });
    }

    for (final locale in const [Locale('ar'), Locale('en')]) {
      for (final size in const [Size(320, 640), Size(768, 1024)]) {
        testWidgets('no overflow at ${size.width.toInt()} px with 200% text '
            '(${locale.languageCode})', (tester) async {
          final harness = OverviewHarness();
          harness.seed(
            tasks: _week(),
            habits: [
              overviewHabit('read', name: 'قراءة طويلة جدًا لعنوان عادة'),
              overviewHabit('water', target: 8, count: 2),
            ],
            map: _map,
          );
          await harness.pump(tester, locale: locale, size: size, textScale: 2);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('colors come from the Achieve world of the theme', (
      tester,
    ) async {
      final harness = OverviewHarness();
      harness.seed(tasks: _week());
      await harness.pump(tester);
      final context = tester.element(find.byKey(kOverviewScreenKey));
      final colors = AppColors.of(context);
      expect(colors.background, const Color(0xFF0B212D));
    });
  });
}
