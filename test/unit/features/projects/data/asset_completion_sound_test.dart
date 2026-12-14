import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/projects/application/completion_sound_port.dart';
import 'package:namma_project/features/projects/data/asset_completion_sound.dart';

final class _Player implements CompletionSoundPlayer {
  final List<String> log = [];
  final List<(String, AudioContext)> played = [];
  Object? playError;

  @override
  Future<void> prepareAsset(
    String path, {
    required AudioContext context,
  }) async => log.add('prepare');

  @override
  Future<void> stop() async => log.add('stop');

  @override
  Future<void> playAsset(String path, {required AudioContext context}) async {
    log.add('play');
    if (playError != null) throw playError!;
    played.add((path, context));
  }
}

/// Returns (sampleRate, channels, bits, samples) of a 16-bit PCM WAV.
({int rate, int channels, int bits, List<int> samples}) _readWav(File file) {
  final bytes = file.readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
  expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
  var offset = 12;
  int rate = 0, channels = 0, bits = 0;
  while (offset + 8 <= bytes.length) {
    final id = String.fromCharCodes(bytes.sublist(offset, offset + 4));
    final size = data.getUint32(offset + 4, Endian.little);
    if (id == 'fmt ') {
      channels = data.getUint16(offset + 10, Endian.little);
      rate = data.getUint32(offset + 12, Endian.little);
      bits = data.getUint16(offset + 22, Endian.little);
    } else if (id == 'data') {
      return (
        rate: rate,
        channels: channels,
        bits: bits,
        samples: [
          for (var i = 0; i < size ~/ 2; i++)
            data.getInt16(offset + 8 + i * 2, Endian.little),
        ],
      );
    }
    offset += 8 + size + (size.isOdd ? 1 : 0);
  }
  fail('no data chunk');
}

void main() {
  group('AssetCompletionSound', () {
    test('creates the player lazily, reuses it, stops before play', () async {
      var made = 0;
      final player = _Player();
      final sound = AssetCompletionSound(
        playerFactory: () {
          made++;
          return player;
        },
      );
      expect(made, 0);
      await sound.play(CompletionSound.task);
      await sound.play(CompletionSound.project);
      expect(made, 1);
      expect(player.log, ['stop', 'play', 'stop', 'play']);
      expect(player.played.map((e) => e.$1), [
        'sounds/completion_task.wav',
        'sounds/completion_project.wav',
      ]);
      final ctx = player.played.first.$2;
      expect(ctx.android.audioFocus, AndroidAudioFocus.none);
      expect(ctx.iOS.category, AVAudioSessionCategory.ambient);
    });

    test('swallows player errors', () async {
      final player = _Player()..playError = StateError('x');
      final sound = AssetCompletionSound(playerFactory: () => player);
      await sound.play(CompletionSound.branch);
      expect(player.log, ['stop', 'play']);
    });
  });

  group('bundled files', () {
    const expectedMs = {
      CompletionSound.task: 330,
      CompletionSound.branch: 640,
      CompletionSound.project: 1480,
    };
    for (final sound in CompletionSound.values) {
      test('${sound.name}: valid, audible, not clipped, ends silent', () {
        final path = AssetCompletionSound.assetPaths[sound]!;
        final file = File('assets/$path');
        expect(file.existsSync(), isTrue, reason: path);
        final wav = _readWav(file);
        expect(wav.channels, 1);
        expect(wav.bits, 16);
        expect(wav.rate, 44100);
        expect(
          (wav.samples.length * 1000 / wav.rate).round(),
          expectedMs[sound],
        );
        final peak = wav.samples
            .map((s) => s.abs())
            .reduce((a, b) => a > b ? a : b);
        expect(peak, greaterThan(8000), reason: 'not silent');
        expect(peak, lessThan(29000), reason: 'not clipped');
        // No click at the end: the last 5 ms is tiny and ends at zero.
        expect(wav.samples.last, 0);
        final tail = wav.samples.sublist(wav.samples.length - 220);
        expect(
          tail.map((s) => s.abs()).reduce((a, b) => a > b ? a : b),
          lessThan(1500),
        );
      });
    }
  });
}
