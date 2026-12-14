import 'package:audioplayers/audioplayers.dart';
import 'package:namma_project/core/platform/asset_sound_player.dart';
import 'package:namma_project/features/projects/application/completion_sound_port.dart';

export 'package:namma_project/core/platform/asset_sound_player.dart'
    show AssetSoundPlayer, nonExclusiveSoundAudioContext;

/// Thin seam over [AssetSoundPlayer] kept under its original name for tests.
typedef CompletionSoundPlayer = AssetSoundPlayer;

/// Plays the bundled completion sounds over `audioplayers` with a
/// non-exclusive audio context, so the user's music keeps playing and the
/// phone's silent mode is respected. One player: a new sound stops the last.
final class AssetCompletionSound implements CompletionSoundPort {
  AssetCompletionSound({CompletionSoundPlayer Function()? playerFactory})
    : _playerFactory = playerFactory ?? AudioPlayersAssetSoundPlayer.new;

  /// Relative to `assets/`, matching `audioplayers`'s `AssetSource` prefix.
  static const Map<CompletionSound, String> assetPaths = {
    CompletionSound.task: 'sounds/completion_task.wav',
    CompletionSound.branch: 'sounds/completion_branch.wav',
    CompletionSound.project: 'sounds/completion_project.wav',
  };

  final CompletionSoundPlayer Function() _playerFactory;
  CompletionSoundPlayer? _player;

  static AudioContext _audioContext() => nonExclusiveSoundAudioContext();

  @override
  Future<void> prepare() async {
    if (_player != null) return;
    try {
      final player = _player = _playerFactory();
      await player.prepareAsset(
        assetPaths[CompletionSound.task]!,
        context: _audioContext(),
      );
    } catch (_) {
      // The first sound then loads when it plays.
    }
  }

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
