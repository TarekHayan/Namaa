import 'package:audioplayers/audioplayers.dart';
import 'package:namma_project/features/projects/application/completion_sound_port.dart';

/// Thin seam over `AudioPlayer` so tests can check the asset, the audio
/// context, reuse and error swallowing without platform channels.
abstract interface class CompletionSoundPlayer {
  Future<void> stop();

  Future<void> playAsset(String path, {required AudioContext context});

  /// Loads [path] without playing it.
  Future<void> prepareAsset(String path, {required AudioContext context});
}

final class _AudioPlayersSoundPlayer implements CompletionSoundPlayer {
  _AudioPlayersSoundPlayer() : _player = AudioPlayer();

  final AudioPlayer _player;

  /// The asset the player holds, ready to start.
  String? _loaded;

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> playAsset(String path, {required AudioContext context}) async {
    await prepareAsset(path, context: context);
    await _player.resume();
  }

  @override
  Future<void> prepareAsset(
    String path, {
    required AudioContext context,
  }) async {
    if (_loaded == path) return;
    if (_loaded == null) {
      // Keep the sound loaded when it ends: the next tick starts at once.
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setAudioContext(context);
    }
    await _player.setSource(AssetSource(path));
    _loaded = path;
  }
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
