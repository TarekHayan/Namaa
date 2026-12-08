/// The three timer modes. Only a completed [focus] run is recorded.
enum FocusMode {
  focus('focus'),
  shortBreak('short_break'),
  longBreak('long_break');

  const FocusMode(this.code);

  /// The stored code (data-model.md).
  final String code;

  static FocusMode parse(String code) => values.firstWhere(
    (mode) => mode.code == code,
    orElse: () => throw ArgumentError.value(code, 'code'),
  );
}
