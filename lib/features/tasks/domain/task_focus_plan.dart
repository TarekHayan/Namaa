/// Limits of a task's own focus (Pomodoro) settings (010, 2026-12-13). They
/// mirror the Focus timer limits (1..180 whole minutes) without importing the
/// Focus feature.
const int kTaskFocusMinMinutes = 1;
const int kTaskFocusMaxMinutes = 180;

/// «a long break after every N focus sessions» is chosen from this range.
const int kTaskFocusLongBreakEveryMin = 2;
const int kTaskFocusLongBreakEveryMax = 8;
const int kTaskFocusLongBreakEveryDefault = 4;

/// A task's own focus settings: how long each focus session and each break
/// is, and after how many focus sessions the long break comes. All four values
/// travel together; a task either has a plan or has none.
final class TaskFocusPlan {
  TaskFocusPlan({
    required this.focusMinutes,
    required this.shortBreakMinutes,
    required this.longBreakMinutes,
    this.longBreakEvery = kTaskFocusLongBreakEveryDefault,
  }) {
    for (final minutes in [focusMinutes, shortBreakMinutes, longBreakMinutes]) {
      if (minutes < kTaskFocusMinMinutes || minutes > kTaskFocusMaxMinutes) {
        throw ArgumentError.value(minutes, 'minutes');
      }
    }
    if (longBreakEvery < kTaskFocusLongBreakEveryMin ||
        longBreakEvery > kTaskFocusLongBreakEveryMax) {
      throw ArgumentError.value(longBreakEvery, 'longBreakEvery');
    }
  }

  final int focusMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int longBreakEvery;

  TaskFocusPlan copyWith({
    int? focusMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? longBreakEvery,
  }) => TaskFocusPlan(
    focusMinutes: focusMinutes ?? this.focusMinutes,
    shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
    longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
    longBreakEvery: longBreakEvery ?? this.longBreakEvery,
  );

  @override
  bool operator ==(Object other) =>
      other is TaskFocusPlan &&
      other.focusMinutes == focusMinutes &&
      other.shortBreakMinutes == shortBreakMinutes &&
      other.longBreakMinutes == longBreakMinutes &&
      other.longBreakEvery == longBreakEvery;

  @override
  int get hashCode => Object.hash(
    focusMinutes,
    shortBreakMinutes,
    longBreakMinutes,
    longBreakEvery,
  );

  @override
  String toString() =>
      'TaskFocusPlan($focusMinutes/$shortBreakMinutes/$longBreakMinutes '
      'every $longBreakEvery)';
}

/// What a focus plan becomes when the estimated duration changes.
final class TaskFocusPlanOutcome {
  const TaskFocusPlanOutcome({
    required this.plan,
    this.clamped = false,
    this.removed = false,
  });

  /// The plan to keep, or null when there is none.
  final TaskFocusPlan? plan;

  /// The focus length was lowered to the new duration; the UI shows a note.
  final bool clamped;

  /// The plan was dropped because the duration was cleared.
  final bool removed;
}
