import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/focus/domain/focus_task_schedule.dart';

/// 010 T146: how a task's duration is split into focus sessions and breaks.
void main() {
  FocusTaskSchedule schedule({
    required int duration,
    required int focus,
    int every = 4,
    int focused = 0,
  }) => FocusTaskSchedule.of(
    durationMinutes: duration,
    focusMinutes: focus,
    longBreakEvery: every,
    focusedMinutes: focused,
  )!;

  test('no usable duration or focus length gives no schedule', () {
    expect(
      FocusTaskSchedule.of(durationMinutes: null, focusMinutes: 25),
      isNull,
    );
    expect(FocusTaskSchedule.of(durationMinutes: 0, focusMinutes: 25), isNull);
    expect(FocusTaskSchedule.of(durationMinutes: 60, focusMinutes: 0), isNull);
  });

  test('120 / 25 / every 4: 5 sessions, the last is 20, long break after the '
      '4th, none after the last', () {
    final s = schedule(duration: 120, focus: 25);
    expect(s.totalSessions, 5);
    expect(s.nextFocusMinutes, 25);
    expect(s.nextSessionNumber, 1);
    expect(s.breakAfter(1), FocusScheduledBreak.shortBreak);
    expect(s.breakAfter(3), FocusScheduledBreak.shortBreak);
    expect(s.breakAfter(4), FocusScheduledBreak.longBreak);
    expect(s.breakAfter(5), FocusScheduledBreak.none);

    final last = schedule(duration: 120, focus: 25, focused: 100);
    expect(last.completedSessions, 4);
    expect(last.nextSessionNumber, 5);
    expect(last.nextFocusMinutes, 20);
    expect(last.breakAfterNext, FocusScheduledBreak.none);
    expect(last.done, isFalse);
  });

  test('60 / 60: one session and no break', () {
    final s = schedule(duration: 60, focus: 60);
    expect(s.totalSessions, 1);
    expect(s.nextFocusMinutes, 60);
    expect(s.breakAfterNext, FocusScheduledBreak.none);
  });

  test('90 / 25 with 50 focused: next is 25, then a 15 to finish', () {
    final s = schedule(duration: 90, focus: 25, focused: 50);
    expect(s.totalSessions, 4);
    expect(s.completedSessions, 2);
    expect(s.nextSessionNumber, 3);
    expect(s.nextFocusMinutes, 25);
    expect(s.breakAfterNext, FocusScheduledBreak.shortBreak);

    final after = schedule(duration: 90, focus: 25, focused: 75);
    expect(after.nextSessionNumber, 4);
    expect(after.nextFocusMinutes, 15);
    expect(after.breakAfterNext, FocusScheduledBreak.none);
  });

  test('a custom rhythm: long break after every 2nd session', () {
    final s = schedule(duration: 100, focus: 20, every: 2, focused: 20);
    expect(s.nextSessionNumber, 2);
    expect(s.breakAfterNext, FocusScheduledBreak.longBreak);
    expect(s.breakAfter(4), FocusScheduledBreak.longBreak);
    expect(s.breakAfter(5), FocusScheduledBreak.none);
  });

  test('done once the focused minutes reach the duration', () {
    final s = schedule(duration: 90, focus: 25, focused: 90);
    expect(s.done, isTrue);
    expect(s.nextFocusMinutes, 0);
    expect(s.breakAfterNext, FocusScheduledBreak.none);
    expect(s.completedSessions, s.totalSessions);

    final over = schedule(duration: 90, focus: 25, focused: 200);
    expect(over.done, isTrue);
    expect(over.nextSessionNumber, over.totalSessions);
    expect(over.nextFocusMinutes, 0);
  });

  test('the next session never takes the total past the duration', () {
    for (final focused in [0, 7, 30, 59, 60, 61, 89]) {
      final s = schedule(duration: 90, focus: 25, focused: focused);
      expect(focused + s.nextFocusMinutes, lessThanOrEqualTo(90));
    }
  });
}
