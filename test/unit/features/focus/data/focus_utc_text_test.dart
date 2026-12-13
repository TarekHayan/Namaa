import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';

/// Part 1 (4): UTC ISO-8601 formatting with six fractional digits.
void main() {
  test('always writes six fractional digits and trailing Z in UTC', () {
    expect(
      focusUtcText(DateTime.utc(2026, 11, 24, 10, 25)),
      '2026-11-24T10:25:00.000000Z',
    );
    expect(
      focusUtcText(DateTime.utc(2026, 11, 24, 10, 25, 0, 123)),
      '2026-11-24T10:25:00.123000Z',
    );
    expect(
      focusUtcText(DateTime.utc(2026, 11, 24, 10, 25, 0, 1, 234)),
      '2026-11-24T10:25:00.001234Z',
    );

    final utc = DateTime.utc(2026, 11, 24, 10, 25, 0, 0, 5);
    expect(focusUtcText(utc.toLocal()), focusUtcText(utc));
  });

  test('text order matches chronological order across microsecond steps', () {
    final times = [
      DateTime.utc(2026, 11, 24, 10, 25),
      DateTime.utc(2026, 11, 24, 10, 25, 0, 0, 1),
      DateTime.utc(2026, 11, 24, 10, 25, 0, 1),
      DateTime.utc(2026, 11, 24, 10, 25, 0, 999, 999),
    ];
    final formatted = [for (final t in times) focusUtcText(t)];
    final sorted = [...formatted]..sort();
    expect(formatted, sorted);
  });
}
