import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/focus/data/asset_focus_chime.dart';

class _FakeChimePlayer implements FocusChimePlayer {
  final List<String> log = [];
  final List<(String path, AudioContext context)> played = [];
  Object? stopError;
  Object? playError;
  bool asyncError = false;

  @override
  Future<void> stop() {
    log.add('stop');
    final err = stopError;
    if (err != null) {
      return asyncError ? Future<void>.error(err) : throw err;
    }
    return Future<void>.value();
  }

  @override
  Future<void> playAsset(String path, {required AudioContext context}) {
    log.add('play');
    played.add((path, context));
    final err = playError;
    if (err != null) {
      return asyncError ? Future<void>.error(err) : throw err;
    }
    return Future<void>.value();
  }
}

/// T031: `AssetFocusChime` lazy player creation, non-exclusive audio context,
/// stop-before-play, and swallowed errors.
void main() {
  test(
    'does not create player in constructor; reuses it and stops before play',
    () async {
      var factoryCalls = 0;
      final player = _FakeChimePlayer();
      final chime = AssetFocusChime(
        playerFactory: () {
          factoryCalls++;
          return player;
        },
      );

      expect(factoryCalls, 0);

      await chime.play();
      expect(factoryCalls, 1);
      expect(player.log, ['stop', 'play']);
      expect(player.played, hasLength(1));

      final (path, ctx) = player.played.single;
      expect(path, 'sounds/focus_chime.wav');
      expect(
        ctx.android,
        const AudioContextAndroid(
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.assistanceSonification,
          audioFocus: AndroidAudioFocus.none,
        ),
      );
      expect(ctx.iOS.category, AVAudioSessionCategory.ambient);
      expect(ctx.iOS.options, isEmpty);

      await chime.play();
      expect(factoryCalls, 1);
      expect(player.log, ['stop', 'play', 'stop', 'play']);
    },
  );

  test('swallows sync and async errors from factory, stop, and play', () async {
    var shouldThrowInFactory = true;
    final player = _FakeChimePlayer();
    final chime = AssetFocusChime(
      playerFactory: () {
        if (shouldThrowInFactory) {
          throw StateError('channel unavailable');
        }
        return player;
      },
    );

    await expectLater(chime.play(), completes);

    // Recovers once player creation succeeds.
    shouldThrowInFactory = false;
    player.stopError = StateError('sync stop error');
    await expectLater(chime.play(), completes);

    player
      ..stopError = StateError('async stop error')
      ..asyncError = true;
    await expectLater(chime.play(), completes);

    player
      ..stopError = null
      ..playError = StateError('sync play error')
      ..asyncError = false;
    await expectLater(chime.play(), completes);

    player
      ..playError = StateError('async play error')
      ..asyncError = true;
    await expectLater(chime.play(), completes);
  });
}
