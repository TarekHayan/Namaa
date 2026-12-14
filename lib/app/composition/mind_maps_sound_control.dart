import 'dart:async';

import 'package:namma_project/features/mind_maps/application/map_sound_port.dart';
import 'package:namma_project/features/projects/application/completion_sound_port.dart';

/// Connects Mind Maps task completion to the shared task completion sound and
/// preference switch without introducing a cross-feature import in `mind_maps`.
final class AppMindMapSound implements MapSoundPort {
  AppMindMapSound({
    required CompletionSoundPort sound,
    required CompletionSoundPreferencePort preference,
  }) : _sound = sound,
       _preference = preference;

  final CompletionSoundPort _sound;
  final CompletionSoundPreferencePort _preference;

  /// Cached synchronously so taps start audio without waiting on async storage.
  bool _enabled = true;

  Future<void> _syncPreference() async {
    try {
      _enabled = await _preference.isEnabled();
      if (_enabled) await _sound.prepare();
    } catch (_) {
      // Audio readiness must never block editing or task completion.
    }
  }

  @override
  void prepare() {
    unawaited(_syncPreference());
  }

  @override
  void playTaskCompleted() {
    if (_enabled) {
      unawaited(_sound.play(CompletionSound.task));
    }
    // Refresh preference cleanly in the background for subsequent taps.
    unawaited(_syncPreference());
  }
}
