/// Controls how the device shows the full-screen Focus timer (FR-025).
///
/// Entering keeps the screen awake and, where the platform has one, takes the
/// window full screen (desktop) or hides the system bars (phone). Leaving
/// restores everything that entering changed. Both calls are idempotent and
/// never throw: a platform that cannot do it simply keeps its current look.
abstract interface class FocusDisplayPort {
  Future<void> enterFullscreen();

  Future<void> exitFullscreen();
}
