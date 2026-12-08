import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/theme/app_digits.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/presentation/focus_history_when.dart';
import 'package:namma_project/features/focus/presentation/focus_strings.dart';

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

  FocusSession sessionAt({
    required DateTime completedAtUtc,
    int offsetMinutes = 120,
  }) {
    return FocusSession(
      accountId: 'owner-a',
      sessionId: 's-1',
      durationMinutes: 25,
      taskId: null,
      taskTitle: null,
      completedAtUtc: completedAtUtc,
      localDate: FocusSession.localDateFor(completedAtUtc, offsetMinutes),
      localOffsetMinutes: offsetMinutes,
    );
  }

  group('formatFocusHistoryWhen', () {
    final today = DateTime(2026, 12);

    test(
      'formats today with stored local time in Latin digits (AR & EN)',
      () async {
        final ar = await stringsFor('ar');
        final en = await stringsFor('en');

        // 15:50 UTC + 120 min = 17:50 on 2026-12-01.
        final session = sessionAt(
          completedAtUtc: DateTime.utc(2026, 12, 1, 15, 50),
        );

        expect(formatFocusHistoryWhen(session, today, ar), 'اليوم · 17:50');
        expect(formatFocusHistoryWhen(session, today, en), 'Today · 17:50');
      },
    );

    test(
      'formats yesterday including across month and year boundaries',
      () async {
        final ar = await stringsFor('ar');
        final en = await stringsFor('en');

        // 19:40 UTC + 120 min = 21:40 on 2026-11-30.
        final session = sessionAt(
          completedAtUtc: DateTime.utc(2026, 11, 30, 19, 40),
        );
        expect(formatFocusHistoryWhen(session, today, ar), 'أمس · 21:40');
        expect(formatFocusHistoryWhen(session, today, en), 'Yesterday · 21:40');

        // Across year boundary: today = 2026-01-01, session = 2025-12-31 23:15 (+120).
        final jan1 = DateTime(2026);
        final dec31 = sessionAt(
          completedAtUtc: DateTime.utc(2025, 12, 31, 21, 15),
        );
        expect(formatFocusHistoryWhen(dec31, jan1, ar), 'أمس · 23:15');
        expect(formatFocusHistoryWhen(dec31, jan1, en), 'Yesterday · 23:15');
      },
    );

    test(
      'formats another day in the same year without year and another year with year',
      () async {
        final ar = await stringsFor('ar');
        final en = await stringsFor('en');

        final sameYear = sessionAt(
          completedAtUtc: DateTime.utc(2026, 11, 17, 16, 10),
        );
        expect(
          formatFocusHistoryWhen(sameYear, today, ar),
          '17 نوفمبر · 18:10',
        );
        expect(
          formatFocusHistoryWhen(sameYear, today, en),
          '17 November · 18:10',
        );

        final otherYear = sessionAt(
          completedAtUtc: DateTime.utc(2025, 11, 17, 16, 10),
        );
        expect(
          formatFocusHistoryWhen(otherYear, today, ar),
          '17 نوفمبر 2025 · 18:10',
        );
        expect(
          formatFocusHistoryWhen(otherYear, today, en),
          '17 November 2025 · 18:10',
        );
      },
    );

    test(
      'uses stored localDate and localOffsetMinutes instead of UTC or device zone',
      () async {
        final ar = await stringsFor('ar');
        final en = await stringsFor('en');

        // 2026-12-01 02:15 UTC with -300 min (UTC-5) -> 2026-11-30 21:15 (Yesterday).
        final negativeOffset = sessionAt(
          completedAtUtc: DateTime.utc(2026, 12, 1, 2, 15),
          offsetMinutes: -300,
        );
        expect(negativeOffset.localDate, '2026-11-30');
        expect(
          formatFocusHistoryWhen(negativeOffset, today, ar),
          'أمس · 21:15',
        );
        expect(
          formatFocusHistoryWhen(negativeOffset, today, en),
          'Yesterday · 21:15',
        );

        // 2026-11-30 20:05 UTC with +330 min (UTC+5:30) -> 2026-12-01 01:35 (Today).
        final positiveHalfHour = sessionAt(
          completedAtUtc: DateTime.utc(2026, 11, 30, 20, 5),
          offsetMinutes: 330,
        );
        expect(positiveHalfHour.localDate, '2026-12-01');
        expect(
          formatFocusHistoryWhen(positiveHalfHour, today, ar),
          'اليوم · 01:35',
        );
        expect(
          formatFocusHistoryWhen(positiveHalfHour, today, en),
          'Today · 01:35',
        );
      },
    );
  });
}
