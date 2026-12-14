import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/today_localization_adapter.dart';
import 'package:namma_project/features/today/domain/today_calendar.dart';
import 'package:namma_project/features/today/domain/today_models.dart';
import 'package:namma_project/features/today/presentation/widgets/today_task_list.dart';

/// 011 T038: the Home row of a project task shows its project's name.
void main() {
  TodayTaskReference task(String id, {String? project}) => TodayTaskReference(
    taskId: id,
    ownerId: 'owner',
    title: 'Task $id',
    scheduledLocalDate: TodayLocalDate(2026, 10, 12),
    scheduledMinuteOfDay: null,
    estimatedDurationMinutes: null,
    isCompleted: false,
    isUrgentImportant: false,
    isOverdue: false,
    ownerOrder: 0,
    projectName: project,
  );

  testWidgets('a project task shows the project name, a standalone one '
      'does not', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        supportedLocales: FoundationLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TodayTaskList(
              tasks: [
                task('a', project: 'Alpha'),
                task('b'),
              ],
              strings: resolveTodayStrings(context),
            ),
          ),
        ),
      ),
    );

    final a = find.descendant(
      of: find.byKey(const ValueKey('today_task_a')),
      matching: find.textContaining('Alpha'),
    );
    final b = find.descendant(
      of: find.byKey(const ValueKey('today_task_b')),
      matching: find.textContaining('Alpha'),
    );
    expect(a, findsOneWidget);
    expect(b, findsNothing);
  });
}
