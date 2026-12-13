/// The single source of time for every Focus transition and command.
abstract interface class FocusClockPort {
  DateTime nowUtc();

  /// The device's UTC offset, in minutes, at [utc].
  int localOffsetMinutesAt(DateTime utc);

  /// The device's civil date (`YYYY-MM-DD`) at [utc]. It always matches
  /// [localOffsetMinutesAt] for the same instant.
  String localDateAt(DateTime utc);
}
