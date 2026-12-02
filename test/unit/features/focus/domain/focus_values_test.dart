import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';

/// A supplementary-plane character: one code point, two UTF-16 units.
const _wide = '\u{1D400}';

/// T007: the Focus domain values and their rules (data-model.md).
void main() {
  group('FocusMode', () {
    test('stores and parses its three codes', () {
      expect(
        {for (final mode in FocusMode.values) mode: mode.code},
        {
          FocusMode.focus: 'focus',
          FocusMode.shortBreak: 'short_break',
          FocusMode.longBreak: 'long_break',
        },
      );
      for (final mode in FocusMode.values) {
        expect(FocusMode.parse(mode.code), mode);
      }
    });

    test('rejects an unknown code', () {
      for (final code in ['', 'Focus', 'shortBreak', 'break']) {
        expect(() => FocusMode.parse(code), throwsArgumentError, reason: code);
      }
    });
  });

  group('FocusPreset', () {
    test('25/5 is 25 / 5 / 15 and 50/10 is 50 / 10 / 20', () {
      expect(
        FocusPreset.p25x5.lengths,
        FocusLengths(
          focusMinutes: 25,
          shortBreakMinutes: 5,
          longBreakMinutes: 15,
        ),
      );
      expect(
        FocusPreset.p50x10.lengths,
        FocusLengths(
          focusMinutes: 50,
          shortBreakMinutes: 10,
          longBreakMinutes: 20,
        ),
      );
    });

    test('custom has no lengths of its own, and 25/5 is the default', () {
      expect(FocusPreset.custom.lengths, isNull);
      expect(FocusPreset.defaultPreset, FocusPreset.p25x5);
    });

    test('stores and parses its codes and rejects an unknown one', () {
      expect(FocusPreset.values.map((preset) => preset.code), [
        'p25_5',
        'p50_10',
        'custom',
      ]);
      for (final preset in FocusPreset.values) {
        expect(FocusPreset.parse(preset.code), preset);
      }
      expect(() => FocusPreset.parse('p15_5'), throwsArgumentError);
    });
  });

  group('FocusLengths', () {
    FocusLengths lengths({int focus = 25, int short = 5, int long = 15}) =>
        FocusLengths(
          focusMinutes: focus,
          shortBreakMinutes: short,
          longBreakMinutes: long,
        );

    test('each mode reads its own length', () {
      final value = lengths();
      expect(value.minutesFor(FocusMode.focus), 25);
      expect(value.minutesFor(FocusMode.shortBreak), 5);
      expect(value.minutesFor(FocusMode.longBreak), 15);
    });

    test('1 and 180 are accepted for every mode', () {
      for (final minutes in [1, 180]) {
        expect(
          () => lengths(focus: minutes, short: minutes, long: minutes),
          returnsNormally,
          reason: '$minutes',
        );
      }
    });

    test('0 and 181 are rejected for every mode', () {
      for (final minutes in [0, 181]) {
        expect(() => lengths(focus: minutes), throwsArgumentError);
        expect(() => lengths(short: minutes), throwsArgumentError);
        expect(() => lengths(long: minutes), throwsArgumentError);
      }
    });
  });

  group('FocusTaskLink', () {
    test('a blank task ID is rejected', () {
      for (final id in ['', '  ']) {
        expect(
          () => FocusTaskLink(taskId: id, titleSnapshot: 'Title'),
          throwsArgumentError,
        );
        expect(
          () => FocusTaskLink.snapshot(taskId: id, title: 'Title'),
          throwsArgumentError,
        );
      }
    });

    test('a stored title must be trimmed, not blank and at most 2000', () {
      for (final title in ['', '   ', ' Title', 'Title ', _wide * 2001]) {
        expect(
          () => FocusTaskLink(taskId: 'task', titleSnapshot: title),
          throwsArgumentError,
        );
      }
      // 2000 code points, although they take 4000 UTF-16 units.
      expect(
        () => FocusTaskLink(taskId: 'task', titleSnapshot: _wide * 2000),
        returnsNormally,
      );
    });

    test('the snapshot is trimmed, and a blank title is rejected', () {
      expect(
        FocusTaskLink.snapshot(
          taskId: 'task',
          title: '  Write report\n',
        ).titleSnapshot,
        'Write report',
      );
      expect(
        () => FocusTaskLink.snapshot(taskId: 'task', title: ' \n '),
        throwsArgumentError,
      );
    });

    test('a longer title is cut to 2000 whole code points', () {
      final link = FocusTaskLink.snapshot(
        taskId: 'task',
        title: '${_wide * 2000}tail',
      );
      expect(link.titleSnapshot, _wide * 2000);
      expect(link.titleSnapshot.runes.length, 2000);
    });

    test('a cut that ends on a space stays trimmed', () {
      final link = FocusTaskLink.snapshot(
        taskId: 'task',
        title: '${'a' * 1999} tail',
      );
      expect(link.titleSnapshot, 'a' * 1999);
    });
  });

  group('FocusSession', () {
    FocusSession session({
      String accountId = 'owner',
      String sessionId = 'session',
      int durationMinutes = 25,
      String? taskId,
      String? taskTitle,
      DateTime? completedAtUtc,
      String localDate = '2026-11-24',
      int localOffsetMinutes = 120,
    }) => FocusSession(
      accountId: accountId,
      sessionId: sessionId,
      durationMinutes: durationMinutes,
      taskId: taskId,
      taskTitle: taskTitle,
      completedAtUtc: completedAtUtc ?? DateTime.utc(2026, 11, 24, 10, 25),
      localDate: localDate,
      localOffsetMinutes: localOffsetMinutes,
    );

    test('accepts 1 and 180 minutes and rejects 0 and 181', () {
      expect(() => session(durationMinutes: 1), returnsNormally);
      expect(() => session(durationMinutes: 180), returnsNormally);
      expect(() => session(durationMinutes: 0), throwsArgumentError);
      expect(() => session(durationMinutes: 181), throwsArgumentError);
    });

    test('a blank owner or session ID is rejected', () {
      expect(() => session(accountId: ' '), throwsArgumentError);
      expect(() => session(sessionId: ''), throwsArgumentError);
    });

    test('the task ID and title are both present or both absent', () {
      expect(() => session(), returnsNormally);
      expect(
        () => session(taskId: 'task', taskTitle: 'Title'),
        returnsNormally,
      );
      expect(() => session(taskId: 'task'), throwsArgumentError);
      expect(() => session(taskTitle: 'Title'), throwsArgumentError);
      expect(
        () => session(taskId: ' ', taskTitle: 'Title'),
        throwsArgumentError,
      );
    });

    test('the title is 1 to 2000 code points after trimming', () {
      expect(
        () => session(taskId: 'task', taskTitle: _wide * 2000),
        returnsNormally,
      );
      for (final title in ['', '   ', ' Title ', _wide * 2001]) {
        expect(
          () => session(taskId: 'task', taskTitle: title),
          throwsArgumentError,
        );
      }
    });

    test('completedAtUtc must be UTC', () {
      expect(
        () => session(completedAtUtc: DateTime(2026, 11, 24, 10, 25)),
        throwsArgumentError,
      );
    });

    test('the offset is -1080 to 1080 minutes', () {
      expect(
        () => session(localOffsetMinutes: 1080, localDate: '2026-11-25'),
        returnsNormally,
      );
      expect(
        () => session(localOffsetMinutes: -1080, localDate: '2026-11-23'),
        returnsNormally,
      );
      expect(
        () => session(localOffsetMinutes: 1081, localDate: '2026-11-25'),
        throwsArgumentError,
      );
      expect(
        () => session(localOffsetMinutes: -1081, localDate: '2026-11-23'),
        throwsArgumentError,
      );
    });

    test('the local date is the civil date at the offset', () {
      final lateUtc = DateTime.utc(2026, 11, 24, 22, 30);
      expect(
        () => session(completedAtUtc: lateUtc, localDate: '2026-11-25'),
        returnsNormally,
      );
      expect(() => session(completedAtUtc: lateUtc), throwsArgumentError);
      expect(
        () => session(
          completedAtUtc: DateTime.utc(2027, 1, 1, 0, 30),
          localOffsetMinutes: -60,
          localDate: '2026-12-31',
        ),
        returnsNormally,
      );
    });

    test('the local date is a strict YYYY-MM-DD', () {
      for (final date in ['2026-11-24T00:00', '24-11-2026', '2026-2-3', '']) {
        expect(
          () => session(localDate: date),
          throwsArgumentError,
          reason: date,
        );
      }
      // The right day, but not zero-padded.
      expect(
        () => session(
          completedAtUtc: DateTime.utc(2026, 2, 3, 10),
          localDate: '2026-2-3',
        ),
        throwsArgumentError,
      );
    });
  });
}
