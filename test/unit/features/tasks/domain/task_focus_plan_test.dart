import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
import 'package:namma_project/features/tasks/domain/task_rules.dart';

/// 010 T144-T145: the rules of a task's own focus plan and its codec.
void main() {
  TaskFocusPlan plan({int focus = 25}) => TaskFocusPlan(
    focusMinutes: focus,
    shortBreakMinutes: 5,
    longBreakMinutes: 15,
  );

  group('TaskFocusPlan limits', () {
    test('long break every defaults to 4 and takes 2..8', () {
      expect(plan().longBreakEvery, 4);
      for (final every in [2, 8]) {
        expect(plan().copyWith(longBreakEvery: every).longBreakEvery, every);
      }
      expect(() => plan().copyWith(longBreakEvery: 1), throwsArgumentError);
      expect(() => plan().copyWith(longBreakEvery: 9), throwsArgumentError);
    });

    test('minutes take 1..180', () {
      expect(plan(focus: 1).focusMinutes, 1);
      expect(plan(focus: 180).focusMinutes, 180);
      expect(() => plan(focus: 0), throwsArgumentError);
      expect(() => plan(focus: 181), throwsArgumentError);
      expect(() => plan().copyWith(shortBreakMinutes: 0), throwsArgumentError);
      expect(() => plan().copyWith(longBreakMinutes: 181), throwsArgumentError);
    });
  });

  group('TaskRules focus plan', () {
    test('no plan is always valid', () {
      expect(
        TaskRules.isFocusPlanValid(plan: null, durationMinutes: null),
        isTrue,
      );
    });

    test('a plan needs an estimated duration', () {
      expect(
        TaskRules.isFocusPlanValid(plan: plan(), durationMinutes: null),
        isFalse,
      );
    });

    test('the focus length may not exceed the duration, equal is fine', () {
      expect(
        TaskRules.isFocusPlanValid(plan: plan(), durationMinutes: 24),
        isFalse,
      );
      expect(
        TaskRules.isFocusPlanValid(plan: plan(), durationMinutes: 25),
        isTrue,
      );
      expect(
        TaskRules.isFocusPlanValid(plan: plan(), durationMinutes: 120),
        isTrue,
      );
    });

    test('lowering the duration below the focus length clamps it', () {
      final outcome = TaskRules.reconcileFocusPlan(
        plan: plan(),
        durationMinutes: 20,
      );
      expect(outcome.clamped, isTrue);
      expect(outcome.removed, isFalse);
      expect(outcome.plan, plan(focus: 20));
    });

    test('a duration that still fits keeps the plan untouched', () {
      final outcome = TaskRules.reconcileFocusPlan(
        plan: plan(),
        durationMinutes: 25,
      );
      expect(outcome.clamped, isFalse);
      expect(outcome.plan, plan());
    });

    test('clearing the duration removes the plan', () {
      final outcome = TaskRules.reconcileFocusPlan(
        plan: plan(),
        durationMinutes: null,
      );
      expect(outcome.removed, isTrue);
      expect(outcome.plan, isNull);
    });

    test('no plan stays no plan', () {
      final outcome = TaskRules.reconcileFocusPlan(
        plan: null,
        durationMinutes: null,
      );
      expect(outcome.plan, isNull);
      expect(outcome.removed, isFalse);
      expect(outcome.clamped, isFalse);
    });
  });

  group('TaskPayloadCodec focus plan', () {
    const codec = TaskPayloadCodec();
    Task task({TaskFocusPlan? focusPlan}) => Task.create(
      id: 't',
      accountId: 'a',
      title: 'Task',
      scheduledDate: DateTime(2026, 12, 13),
      createdAt: DateTime.utc(2026, 12, 13),
      estimatedDurationMinutes: 120,
      focusPlan: focusPlan,
    );

    test('round-trips a plan', () {
      final original = task(focusPlan: plan().copyWith(longBreakEvery: 3));
      final decoded = codec.decode(codec.encode(original));
      expect(decoded.focusPlan, original.focusPlan);
      expect(decoded, original);
    });

    test('a task without a plan writes no key and reads back as none', () {
      final encoded = codec.encode(task());
      expect(encoded, isNot(contains('focusPlan')));
      expect(codec.decode(encoded).focusPlan, isNull);
    });

    test('a payload from an older client (no key) has no plan', () {
      final legacy = codec
          .encode(task(focusPlan: plan()))
          .replaceAll(RegExp(r'"focusPlan":\{[^}]*\},'), '');
      expect(legacy, isNot(contains('focusPlan')));
      expect(codec.decode(legacy).focusPlan, isNull);
    });

    test('a malformed plan is a format error', () {
      final bad = codec
          .encode(task(focusPlan: plan()))
          .replaceAll('"longBreakEvery":4', '"longBreakEvery":99');
      expect(() => codec.decode(bad), throwsFormatException);
    });
  });
}
