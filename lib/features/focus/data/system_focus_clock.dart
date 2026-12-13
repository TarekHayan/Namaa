import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';

/// The device clock and time zone behind [FocusClockPort].
final class SystemFocusClock implements FocusClockPort {
  const SystemFocusClock();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();

  @override
  int localOffsetMinutesAt(DateTime utc) =>
      utc.toLocal().timeZoneOffset.inMinutes;

  /// Computed from the offset with the session's own rule, so a recorded
  /// session's date and offset always agree.
  @override
  String localDateAt(DateTime utc) =>
      FocusSession.localDateFor(utc, localOffsetMinutesAt(utc));
}
