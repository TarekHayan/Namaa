import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/tasks_strings_adapter.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_pulse_glow.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_row.dart';

import '../../../support/tasks_widget_harness.dart';

final Task _open = testTask(id: 't1', title: 'Report');
final Task _done = testTask(
  id: 't1',
  title: 'Report',
  completedAt: DateTime.utc(2026, 10, 8, 9),
);

Future<ValueNotifier<Task>> _pump(
  WidgetTester tester, {
  required Task task,
  bool showXp = true,
  bool reduced = false,
}) async {
  final notifier = ValueNotifier<Task>(task);
  addTearDown(notifier.dispose);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      theme: AppTheme.namaa,
      supportedLocales: FoundationLocalizations.supportedLocales,
      localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: AppWorldTheme(
          world: AppWorld.achieve,
          child: Scaffold(
            body: Builder(
              builder: (context) => ValueListenableBuilder<Task>(
                valueListenable: notifier,
                builder: (context, value, _) => TaskRow(
                  task: value,
                  l10n: resolveTasksStrings(context),
                  today: DateTime(2026, 10, 8),
                  nowUtc: DateTime.utc(2026, 10, 8, 12),
                  showXp: showXp,
                  justCompleted: false,
                  swipeEnabled: false,
                  onOpen: () {},
                  onToggleComplete: () {},
                  onMovePriority: (_) {},
                  onDelete: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return notifier;
}

final Finder _chip = find.byKey(const ValueKey<String>('task-xp-rising-t1'));
final Finder _label = find.byKey(
  const ValueKey<String>('task-completed-at-t1'),
);

AppColors _colors(WidgetTester tester) =>
    AppColors.of(tester.element(find.byType(TaskRow)));

Color _background(WidgetTester tester) =>
    (tester
                .widget<AnimatedContainer>(
                  find
                      .ancestor(
                        of: find.byKey(const ValueKey<String>('task-t1')),
                        matching: find.byType(AnimatedContainer),
                      )
                      .first,
                )
                .decoration!
            as BoxDecoration)
        .color!;

Color _titleColor(WidgetTester tester) =>
    tester.widget<Text>(find.text('Report')).style!.color!;

double _labelOpacity(WidgetTester tester) => tester
    .widget<Opacity>(find.ancestor(of: _label, matching: find.byType(Opacity)))
    .opacity;

double _labelDy(WidgetTester tester) => tester
    .widget<Transform>(
      find.ancestor(of: _label, matching: find.byType(Transform)).first,
    )
    .transform
    .getTranslation()
    .y;

double _chipOpacity(WidgetTester tester) => tester
    .widget<Opacity>(find.ancestor(of: _chip, matching: find.byType(Opacity)))
    .opacity;

double _chipDy(WidgetTester tester) => tester
    .widget<Transform>(
      find.ancestor(of: _chip, matching: find.byType(Transform)).first,
    )
    .transform
    .getTranslation()
    .y;

void main() {
  group('completing a task', () {
    testWidgets('the row settles and the label and points chip play', (
      tester,
    ) async {
      final task = await _pump(tester, task: _open);
      final colors = _colors(tester);
      expect(_background(tester), colors.surface);
      expect(_titleColor(tester), colors.textPrimary);
      expect(_chip, findsNothing);
      expect(_label, findsNothing);

      task.value = _done;
      await tester.pump(); // 0 ms
      expect(_chip, findsOneWidget);
      expect(_chipOpacity(tester), 0);
      expect(_background(tester), colors.surface);

      // About 120 ms: the label starts, the row is part way, the chip is in.
      await tester.pump(const Duration(milliseconds: 120));
      expect(_labelOpacity(tester), 0);
      expect(_labelDy(tester), AppMotion.completeLabelRise);
      expect(_background(tester), isNot(colors.surface));
      expect(_background(tester), isNot(colors.surfaceSecondary));
      expect(_titleColor(tester), isNot(colors.textPrimary));
      expect(_chipOpacity(tester), greaterThan(0));
      // The circle plays its own moment although its tap area changed key.
      expect(find.byType(AppPulseGlow), findsOneWidget);

      // 240 ms: the row has settled; the chip is at its peak.
      await tester.pump(const Duration(milliseconds: 120));
      expect(_background(tester), colors.surfaceSecondary);
      expect(_titleColor(tester), colors.textSecondary);
      expect(_chipOpacity(tester), greaterThan(0.5));
      expect(_chipDy(tester), lessThan(AppMotion.pointsStartY));

      // 400 ms: the label is in place.
      await tester.pump(const Duration(milliseconds: 160));
      expect(_labelOpacity(tester), 1);
      expect(_labelDy(tester), 0);
      expect(_chip, findsOneWidget);

      // 740 ms: the whole moment is over.
      await tester.pump(const Duration(milliseconds: 341));
      expect(_chip, findsNothing);
      expect(_background(tester), colors.surfaceSecondary);
    });

    testWidgets('a task completed without points shows no chip', (
      tester,
    ) async {
      final task = await _pump(tester, task: _open, showXp: false);
      task.value = _done;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(_chip, findsNothing);
      expect(_labelOpacity(tester), closeTo(1, 0.001));
    });

    testWidgets('reduced motion fades the label; the points hold, then fade', (
      tester,
    ) async {
      final task = await _pump(tester, task: _open, reduced: true);
      task.value = _done;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_labelOpacity(tester), closeTo(0.5, 0.05));
      expect(_labelDy(tester), 0);
      await tester.pump(const Duration(milliseconds: 50));
      expect(_labelOpacity(tester), 1);

      expect(_chipOpacity(tester), 1);
      expect(_chipDy(tester), 0);
      await tester.pump(const Duration(milliseconds: 750));
      expect(_chipOpacity(tester), 1);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_chipOpacity(tester), closeTo(0.5, 0.1));
      await tester.pump(const Duration(milliseconds: 52));
      expect(_chip, findsNothing);
    });
  });

  group('undoing a completion', () {
    testWidgets('puts the row back in 160 ms and shows no points chip', (
      tester,
    ) async {
      final task = await _pump(tester, task: _done, showXp: false);
      final colors = _colors(tester);
      task.value = _open;
      await tester.pump();
      expect(_chip, findsNothing);
      expect(_label, findsOneWidget);

      await tester.pump(const Duration(milliseconds: 50));
      expect(_labelOpacity(tester), closeTo(0.5, 0.05));
      expect(_chip, findsNothing);
      expect(_background(tester), isNot(colors.surfaceSecondary));

      await tester.pump(const Duration(milliseconds: 111));
      expect(_background(tester), colors.surface);
      expect(_titleColor(tester), colors.textPrimary);
      expect(_label, findsNothing);
      expect(_chip, findsNothing);
    });

    testWidgets('undoing after a completion with points shows no chip', (
      tester,
    ) async {
      final task = await _pump(tester, task: _open);
      task.value = _done;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_chip, findsOneWidget);
      task.value = _open;
      await tester.pump();
      expect(_chip, findsNothing);
    });
  });

  testWidgets('a page opening with a completed task shows its final state', (
    tester,
  ) async {
    await _pump(tester, task: _done, showXp: false);
    final colors = _colors(tester);
    expect(_background(tester), colors.surfaceSecondary);
    expect(_titleColor(tester), colors.textSecondary);
    expect(_labelOpacity(tester), 1);
    expect(_labelDy(tester), 0);
    expect(_chip, findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_background(tester), colors.surfaceSecondary);
    expect(_chip, findsNothing);
  });
}
