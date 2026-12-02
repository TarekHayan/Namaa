import 'package:audioplayers/audioplayers.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';

/// Thin seam over `AudioPlayer` so tests can verify asset path, audio context,
/// lazy creation, reuse, and error swallowing without platform channels.
abstract interface class FocusChimePlayer {
  Future<void> stop();

  Future<void> playAsset(String path, {required AudioContext context});
}

final class _AudioPlayersChimePlayer implements FocusChimePlayer {
  _AudioPlayersChimePlayer() : _player = AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> playAsset(String path, {required AudioContext context}) =>
      _player.play(AssetSource(path), ctx: context);
}

/// Plays the bundled Focus chime over `audioplayers` using a non-exclusive
/// audio context so background music is never stopped (FR-007).
final class AssetFocusChime implements FocusChimePort {
  AssetFocusChime({FocusChimePlayer Function()? playerFactory})
    : _playerFactory = playerFactory ?? _defaultPlayerFactory;

  /// Relative to `assets/`, matching `audioplayers`'s `AssetSource` prefix.
  static const String assetPath = 'sounds/focus_chime.wav';

  final FocusChimePlayer Function() _playerFactory;
  FocusChimePlayer? _player;

  static FocusChimePlayer _defaultPlayerFactory() => _AudioPlayersChimePlayer();

  static AudioContext _audioContext() => AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.assistanceSonification,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  @override
  Future<void> play() async {
    try {
      // Create on first play so DI and widget tests never touch the channel.
      final player = _player ??= _playerFactory();
      await player.stop();
      await player.playAsset(assetPath, context: _audioContext());
    } catch (_) {
      // Chime failures must never disrupt recording or the timer.
    }
  }
}
