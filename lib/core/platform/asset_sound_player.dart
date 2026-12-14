import 'package:audioplayers/audioplayers.dart';

/// Non-exclusive audio context so UI sounds respect silent mode and never
/// stop another app's audio.
AudioContext nonExclusiveSoundAudioContext() => AudioContext(
  android: const AudioContextAndroid(
    contentType: AndroidContentType.sonification,
    usageType: AndroidUsageType.assistanceSonification,
    audioFocus: AndroidAudioFocus.none,
  ),
  iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
);

/// Thin seam over `AudioPlayer` so tests can check the asset, audio context,
/// reuse, and error swallowing without platform channels.
abstract interface class AssetSoundPlayer {
  Future<void> stop();

  Future<void> playAsset(String path, {required AudioContext context});

  /// Loads [path] without playing it.
  Future<void> prepareAsset(String path, {required AudioContext context});
}

/// Extension of [AssetSoundPlayer] for sounds that vary gain at play time
/// (such as Habit's quieter >12 counter tick).
abstract interface class ScaledAssetSoundPlayer implements AssetSoundPlayer {
  Future<void> playAssetScaled(
    String path, {
    required AudioContext context,
    double volume = 1.0,
  });
}

/// Shared `audioplayers` implementation backed by a single reused [AudioPlayer].
final class AudioPlayersAssetSoundPlayer implements ScaledAssetSoundPlayer {
  AudioPlayersAssetSoundPlayer() : _player = AudioPlayer();

  final AudioPlayer _player;

  /// The asset currently loaded in [_player].
  String? _loaded;

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> playAsset(String path, {required AudioContext context}) =>
      playAssetScaled(path, context: context);

  @override
  Future<void> playAssetScaled(
    String path, {
    required AudioContext context,
    double volume = 1.0,
  }) async {
    await prepareAsset(path, context: context);
    await _player.setVolume(volume);
    await _player.resume();
  }

  @override
  Future<void> prepareAsset(
    String path, {
    required AudioContext context,
  }) async {
    if (_loaded == path) return;
    if (_loaded == null) {
      // Keep the sound loaded when it ends so repeated ticks start at once.
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setAudioContext(context);
    }
    await _player.setSource(AssetSource(path));
    _loaded = path;
  }
}
