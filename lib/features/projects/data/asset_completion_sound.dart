import 'package:audioplayers/audioplayers.dart';
import 'package:namma_project/features/projects/application/completion_sound_port.dart';

/// Thin seam over `AudioPlayer` so tests can check the asset, the audio
/// context, reuse and error swallowing without platform channels.
abstract interface class CompletionSoundPlayer {
  Future<void> stop();

  Future<void> playAsset(String path, {required AudioContext context});
}

final class _AudioPlayersSoundPlayer implements CompletionSoundPlayer {
  _AudioPlayersSoundPlayer() : _player = AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> playAsset(String path, {required AudioContext context}) =>
      _player.play(AssetSource(path), ctx: context);
}

/// Plays the bundled completion sounds over `audioplayers` with a
/// non-exclusive audio context, so the user's music keeps playing and the
/// phone's silent mode is respected. One player: a new sound stops the last.
final class AssetCompletionSound implements CompletionSoundPort {
  AssetCompletionSound({CompletionSoundPlayer Function()? playerFactory})
    : _playerFactory = playerFactory ?? _AudioPlayersSoundPlayer.new;

  /// Relative to `assets/`, matching `audioplayers`'s `AssetSource` prefix.
  static const Map<CompletionSound, String> assetPaths = {
    CompletionSound.task: 'sounds/completion_task.wav',
    CompletionSound.branch: 'sounds/completion_branch.wav',
    CompletionSound.project: 'sounds/completion_project.wav',
  };

  final CompletionSoundPlayer Function() _playerFactory;
  CompletionSoundPlayer? _player;

  static AudioContext _audioContext() => AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.assistanceSonification,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  @override
  Future<void> play(CompletionSound sound) async {
    try {
      // Created on first play so DI and widget tests never touch the channel.
      final player = _player ??= _playerFactory();
      await player.stop();
      await player.playAsset(assetPaths[sound]!, context: _audioContext());
    } catch (_) {
      // A sound failure must never disturb the check.
    }
  }
}
