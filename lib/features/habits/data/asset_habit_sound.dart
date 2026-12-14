import 'package:audioplayers/audioplayers.dart';
import 'package:namma_project/core/platform/asset_sound_player.dart';
import 'package:namma_project/features/habits/application/habit_sound_port.dart';

/// Plays the bundled habit sounds over the shared non-exclusive
/// [ScaledAssetSoundPlayer] so other apps keep playing and phone silent mode is
/// respected. Every sound keeps its own loaded player, so it starts with the
/// tap; each new sound stops the previous one.
final class AssetHabitSound implements HabitSoundPort {
  AssetHabitSound({ScaledAssetSoundPlayer Function()? playerFactory})
    : _playerFactory = playerFactory ?? AudioPlayersAssetSoundPlayer.new;

  static const List<String> tickAssetPaths = [
    'sounds/habit_tick_c5.wav',
    'sounds/habit_tick_d5.wav',
    'sounds/habit_tick_e5.wav',
    'sounds/habit_tick_g5.wav',
    'sounds/habit_tick_a5.wav',
    'sounds/habit_tick_c6.wav',
  ];

  static const String doneAssetPath = 'sounds/habit_done.wav';
  static const String milestoneAssetPath = 'sounds/habit_milestone.wav';
  static const String allDoneAssetPath = 'sounds/habit_all_done.wav';

  /// Relative volume multiplier applied for counter targets above 12 (~0.07
  /// vs 0.11 per HabitsSpec).
  static const double quietTickVolume = 0.55;

  static String pathFor(HabitSoundRequest request) => switch (request.kind) {
    HabitSoundKind.tick =>
      tickAssetPaths[request.pitchStep.clamp(0, tickAssetPaths.length - 1)],
    HabitSoundKind.done => doneAssetPath,
    HabitSoundKind.milestone => milestoneAssetPath,
    HabitSoundKind.allDone => allDoneAssetPath,
  };

  final ScaledAssetSoundPlayer Function() _playerFactory;
  final Map<String, ScaledAssetSoundPlayer> _players = {};
  ScaledAssetSoundPlayer? _playing;
  Future<void>? _prepared;

  static AudioContext _audioContext() => nonExclusiveSoundAudioContext();

  ScaledAssetSoundPlayer _playerOf(String path) =>
      _players.putIfAbsent(path, _playerFactory);

  @override
  Future<void> prepare() => _prepared ??= _prepareAll();

  Future<void> _prepareAll() async {
    for (final path in [
      doneAssetPath,
      ...tickAssetPaths,
      milestoneAssetPath,
      allDoneAssetPath,
    ]) {
      try {
        await _playerOf(path).prepareAsset(path, context: _audioContext());
      } catch (_) {
        // This sound then loads when the user taps.
      }
    }
  }

  @override
  Future<void> play(HabitSoundRequest request) async {
    try {
      final path = pathFor(request);
      final player = _playerOf(path);
      final previous = _playing;
      _playing = player;
      await previous?.stop();
      await player.playAssetScaled(
        path,
        context: _audioContext(),
        volume: request.kind == HabitSoundKind.tick && request.quiet
            ? quietTickVolume
            : 1.0,
      );
    } catch (_) {
      // Never disturb a check-in on audio failure.
    }
  }
}
