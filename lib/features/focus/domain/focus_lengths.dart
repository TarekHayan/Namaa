import 'package:namma_project/features/focus/domain/focus_mode.dart';

/// Every timer length, and the recorded length of a session, is a whole
/// number of minutes in this range (FR-004).
const int kFocusMinMinutes = 1;
const int kFocusMaxMinutes = 180;

/// One whole-minute length per mode.
final class FocusLengths {
  FocusLengths({
    required this.focusMinutes,
    required this.shortBreakMinutes,
    required this.longBreakMinutes,
  }) {
    for (final minutes in [focusMinutes, shortBreakMinutes, longBreakMinutes]) {
      if (minutes < kFocusMinMinutes || minutes > kFocusMaxMinutes) {
        throw ArgumentError.value(minutes, 'minutes');
      }
    }
  }

  final int focusMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;

  int minutesFor(FocusMode mode) => switch (mode) {
    FocusMode.focus => focusMinutes,
    FocusMode.shortBreak => shortBreakMinutes,
    FocusMode.longBreak => longBreakMinutes,
  };

  @override
  bool operator ==(Object other) =>
      other is FocusLengths &&
      other.focusMinutes == focusMinutes &&
      other.shortBreakMinutes == shortBreakMinutes &&
      other.longBreakMinutes == longBreakMinutes;

  @override
  int get hashCode =>
      Object.hash(focusMinutes, shortBreakMinutes, longBreakMinutes);
}

/// The length presets. [custom] is what the timer becomes after a nudge, so
/// it has no lengths of its own.
enum FocusPreset {
  p25x5('p25_5'),
  p50x10('p50_10'),
  custom('custom');

  const FocusPreset(this.code);

  /// The preset of a timer with no saved state.
  static const FocusPreset defaultPreset = p25x5;

  /// The stored code (data-model.md).
  final String code;

  /// The preset's lengths; null for [custom].
  FocusLengths? get lengths => switch (this) {
    p25x5 => FocusLengths(
      focusMinutes: 25,
      shortBreakMinutes: 5,
      longBreakMinutes: 15,
    ),
    p50x10 => FocusLengths(
      focusMinutes: 50,
      shortBreakMinutes: 10,
      longBreakMinutes: 20,
    ),
    custom => null,
  };

  static FocusPreset parse(String code) => values.firstWhere(
    (preset) => preset.code == code,
    orElse: () => throw ArgumentError.value(code, 'code'),
  );
}
