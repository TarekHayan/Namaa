/// Formats [utc] as UTC ISO-8601 with six fractional digits and a trailing `Z`
/// (`YYYY-MM-DDTHH:mm:ss.ffffffZ`). Always keeping six fractional digits makes
/// SQLite text order match chronological order.
String focusUtcText(DateTime utc) {
  final u = utc.toUtc();
  String pad(int value, int width) => '$value'.padLeft(width, '0');
  return '${pad(u.year, 4)}-${pad(u.month, 2)}-${pad(u.day, 2)}'
      'T${pad(u.hour, 2)}:${pad(u.minute, 2)}:${pad(u.second, 2)}'
      '.${pad(u.millisecond, 3)}${pad(u.microsecond, 3)}Z';
}
