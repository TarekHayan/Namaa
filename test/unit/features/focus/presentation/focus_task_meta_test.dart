import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/theme/app_digits.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/presentation/focus_strings.dart';
import 'package:namma_project/features/focus/presentation/focus_task_meta.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('ar');
    await initializeDateFormatting('en');
    useLatinDigits();
  });

  Future<FocusStrings> stringsFor(String languageCode) async {
    final l10n = await FoundationLocalizations.delegate.load(
      Locale(languageCode),
    );
    return FocusStringsAdapter(l10n);
  }

  group('formatFocusTaskMeta', () {
    final today = DateTime(2026, 12);

    test(
      'today with scheduledTime returns time only (with optional doFirst)',
      () async {
        final ar = await stringsFor('ar');
        final en = await stringsFor('en');

        final withTime = FocusTaskOption(
          id: 't1',
          title: 'Task',
          scheduledDate: DateTime(2026, 12, 1, 18, 30),
          scheduledTime: DateTime(2026, 12, 1, 10, 5),
          doFirst: false,
        );
        final withTimeUrgent = FocusTaskOption(
          id: 't2',
          title: 'Task',
          scheduledDate: DateTime(2026, 12),
          scheduledTime: DateTime(2026, 12, 1, 14),
          doFirst: true,
        );

        expect(formatFocusTaskMeta(withTime, today, ar), '10:05');
        expect(formatFocusTaskMeta(withTime, today, en), '10:05');
        expect(
          formatFocusTaskMeta(withTimeUrgent, today, ar),
          '14:00 · ${ar.taskDoFirst}',
        );
        expect(
          formatFocusTaskMeta(withTimeUrgent, today, en),
          '14:00 · ${en.taskDoFirst}',
        );
      },
    );

    test(
      'today without scheduledTime returns Today label (with optional doFirst)',
      () async {
        final ar = await stringsFor('ar');
        final en = await stringsFor('en');

        final todayNoTime = FocusTaskOption(
          id: 't3',
          title: 'Task',
          scheduledDate: DateTime(2026, 12),
          doFirst: false,
        );
        final todayUrgent = FocusTaskOption(
          id: 't4',
          title: 'Task',
          scheduledDate: DateTime(2026, 12),
          doFirst: true,
        );

        expect(formatFocusTaskMeta(todayNoTime, today, ar), ar.taskToday);
        expect(formatFocusTaskMeta(todayNoTime, today, en), en.taskToday);
        expect(
          formatFocusTaskMeta(todayUrgent, today, ar),
          '${ar.taskToday} · ${ar.taskDoFirst}',
        );
        expect(
          formatFocusTaskMeta(todayUrgent, today, en),
          '${en.taskToday} · ${en.taskDoFirst}',
        );
      },
    );

    test(
      'tomorrow returns Tomorrow label regardless of scheduledTime (with optional doFirst)',
      () async {
        final ar = await stringsFor('ar');
        final en = await stringsFor('en');

        final tomorrow = FocusTaskOption(
          id: 't5',
          title: 'Task',
          scheduledDate: DateTime(2026, 12, 2),
          scheduledTime: DateTime(2026, 12, 2, 9),
          doFirst: false,
        );
        final tomorrowUrgent = FocusTaskOption(
          id: 't6',
          title: 'Task',
          scheduledDate: DateTime(2026, 12, 2),
          doFirst: true,
        );

        expect(formatFocusTaskMeta(tomorrow, today, ar), ar.taskTomorrow);
        expect(formatFocusTaskMeta(tomorrow, today, en), en.taskTomorrow);
        expect(
          formatFocusTaskMeta(tomorrowUrgent, today, ar),
          '${ar.taskTomorrow} · ${ar.taskDoFirst}',
        );
        expect(
          formatFocusTaskMeta(tomorrowUrgent, today, en),
          '${en.taskTomorrow} · ${en.taskDoFirst}',
        );
      },
    );

    test(
      'any other day uses Tasks day pattern (with optional doFirst)',
      () async {
        final ar = await stringsFor('ar');
        final en = await stringsFor('en');

        final later = FocusTaskOption(
          id: 't7',
          title: 'Task',
          scheduledDate: DateTime(2026, 12, 5),
          scheduledTime: DateTime(2026, 12, 5, 11, 30),
          doFirst: false,
        );
        final pastUrgent = FocusTaskOption(
          id: 't8',
          title: 'Task',
          scheduledDate: DateTime(2026, 11, 29),
          doFirst: true,
        );

        expect(
          formatFocusTaskMeta(later, today, ar),
          ar.formatTaskDay(later.scheduledDate!),
        );
        expect(
          formatFocusTaskMeta(later, today, en),
          en.formatTaskDay(later.scheduledDate!),
        );
        expect(
          formatFocusTaskMeta(pastUrgent, today, ar),
          '${ar.formatTaskDay(pastUrgent.scheduledDate!)} · ${ar.taskDoFirst}',
        );
        expect(
          formatFocusTaskMeta(pastUrgent, today, en),
          '${en.formatTaskDay(pastUrgent.scheduledDate!)} · ${en.taskDoFirst}',
        );
      },
    );
  });
}
