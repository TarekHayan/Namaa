import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/tasks/domain/task_rules.dart';

void main() {
  final day = DateTime(2026, 10, 8);
  final start = DateTime(2026, 10, 8, 10);

  bool allowed(DateTime? deadline, {DateTime? time}) =>
      TaskRules.isDeadlineAfterStart(
        scheduledDate: day,
        scheduledTime: time,
        deadline: deadline,
      );

  group('TaskRules.isDeadlineAfterStart', () {
    test('no deadline is always allowed', () {
      expect(allowed(null, time: start), isTrue);
    });

    test('a deadline on an earlier day is rejected', () {
      expect(allowed(DateTime(2026, 10, 7, 23), time: start), isFalse);
      expect(allowed(DateTime(2026, 10, 7, 23)), isFalse);
    });

    test('same day, earlier or equal time is rejected', () {
      expect(allowed(DateTime(2026, 10, 8, 9, 59), time: start), isFalse);
      expect(allowed(DateTime(2026, 10, 8, 10), time: start), isFalse);
    });

    test('same day, later time is allowed', () {
      expect(allowed(DateTime(2026, 10, 8, 10, 1), time: start), isTrue);
    });

    test('a start without a time accepts any time on the start day', () {
      expect(allowed(DateTime(2026, 10, 8)), isTrue);
      expect(allowed(DateTime(2026, 10, 8, 23, 59)), isTrue);
    });

    test('a later day is allowed', () {
      expect(allowed(DateTime(2026, 10, 9), time: start), isTrue);
    });

    test('a UTC deadline is compared in local time', () {
      expect(allowed(DateTime(2026, 10, 8, 9).toUtc(), time: start), isFalse);
      expect(allowed(DateTime(2026, 10, 8, 11).toUtc(), time: start), isTrue);
    });
  });
}
