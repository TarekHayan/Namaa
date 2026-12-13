import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/focus/data/system_focus_clock.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';

/// T018: the device clock. The expected values come from Dart's own local
/// time, so the test holds in any time zone.
void main() {
  const clock = SystemFocusClock();

  test('nowUtc samples the device time in UTC', () {
    final before = DateTime.now().toUtc();
    final sampled = clock.nowUtc();
    final after = DateTime.now().toUtc();
    expect(sampled.isUtc, isTrue);
    expect(sampled.isBefore(before), isFalse);
    expect(sampled.isAfter(after), isFalse);
  });

  // Winter, summer, and both sides of a UTC midnight and of a new year.
  final instants = [
    DateTime.utc(2026, 1, 5, 12),
    DateTime.utc(2026, 7, 5, 12),
    DateTime.utc(2026, 11, 24, 23, 59, 59),
    DateTime.utc(2026, 11, 25),
    DateTime.utc(2026, 12, 31, 23, 30),
    DateTime.utc(2027, 1, 1, 0, 30),
  ];

  for (final utc in instants) {
    test('the offset and date are the device ones at $utc', () {
      final local = utc.toLocal();
      final date = clock.localDateAt(utc);
      expect(clock.localOffsetMinutesAt(utc), local.timeZoneOffset.inMinutes);
      expect(date, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      expect(date.split('-').map(int.parse), [
        local.year,
        local.month,
        local.day,
      ]);
    });

    test('a session recorded at $utc accepts the date and offset', () {
      expect(
        () => FocusSession(
          accountId: 'owner',
          sessionId: 'session',
          durationMinutes: 25,
          taskId: null,
          taskTitle: null,
          completedAtUtc: utc,
          localDate: clock.localDateAt(utc),
          localOffsetMinutes: clock.localOffsetMinutesAt(utc),
        ),
        returnsNormally,
      );
    });
  }
}
