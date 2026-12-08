import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/features/mind_maps/presentation/map_icons.dart';

void main() {
  group('idea colors', () {
    final colors = AppColors.home;

    test(
      'there are six distinct ones, each stored once and drawn by the theme',
      () {
        expect(AppMapColors.stored, hasLength(6));
        expect(AppMapColors.stored.toSet(), hasLength(6));
        expect(colors.mapNodes, hasLength(6));
        expect(colors.mapNodes.toSet(), hasLength(6));
        expect(colors.mapNodes, const [
          Color(0xFF4DA3FF),
          Color(0xFFA57BFF),
          Color(0xFFFF5C5C),
          Color(0xFFFF9F43),
          Color(0xFFFFD43B),
          Color(0xFF3DDC84),
        ]);
      },
    );

    // Blue, purple, yellow, orange, green, blue, red, green, purple, orange.
    const earlierToNow = [0, 1, 4, 3, 5, 0, 2, 5, 1, 3];

    test('an earlier stored or legacy value draws as its mapped color', () {
      expect(AppMapColors.earlierStored, hasLength(10));
      expect(AppMapColors.legacyArgb, hasLength(10));
      for (var i = 0; i < 10; i++) {
        for (final value in [
          AppMapColors.earlierStored[i],
          AppMapColors.legacyArgb[i],
        ]) {
          expect(AppMapColors.indexOf(value), earlierToNow[i]);
          expect(
            AppMapColors.resolve(value, colors),
            colors.mapNodes[earlierToNow[i]],
          );
        }
      }
    });

    test('the default appearance color is blue', () {
      expect(AppMapColors.indexOf(0xff10b981), 0);
    });

    test('a pick stores the value maps already saved for that color', () {
      const expected = [
        0xFF336A88,
        0xFF76557E,
        0xFF8A4F62,
        0xFF885346,
        0xFF77602D,
        0xFF397054,
      ];
      for (var i = 0; i < 6; i++) {
        final stored = AppMapColors.storedArgb(i);
        expect(stored, expected[i]);
        expect(AppMapColors.indexOf(stored), i);
        expect(AppMapColors.resolve(stored, colors), colors.mapNodes[i]);
      }
    });

    test('the old slate connection default draws as the first idea color', () {
      expect(
        AppMapColors.resolve(AppMapColors.legacyConnectionSlate, colors),
        colors.mapNodes.first,
      );
    });

    test('an unknown color draws as it is', () {
      expect(AppMapColors.resolve(0xff123456, colors), const Color(0xff123456));
      expect(AppMapColors.indexOf(0xff123456), isNull);
    });
  });

  group('idea icons', () {
    test('the sixteen current icons draw as themselves', () {
      expect(kMapIconChoices, hasLength(16));
      for (final id in kMapIconChoices) {
        expect(canonicalMapIcon(id), id);
        expect(mapIconData(id), isNotNull);
      }
      expect(mapIconData('target'), AppIcons.target);
      expect(mapIconData('maps'), AppIcons.mindMaps);
    });

    test('«بدون» draws nothing and stays as stored', () {
      expect(canonicalMapIcon(mapIconNone), mapIconNone);
      expect(mapIconData(mapIconNone), isNull);
    });

    test('every old stored icon draws as the nearest current one', () {
      const old = [
        'target',
        'book',
        'code',
        'sparkles',
        'star',
        'lightbulb',
        'idea',
        'flag',
        'compass',
        'layers',
        'briefcase',
        'heart',
        'zap',
        'folder',
        'award',
        'rocket',
        'coffee',
        'task',
        'note',
      ];
      for (final id in old) {
        expect(kMapIconChoices, contains(canonicalMapIcon(id)), reason: id);
        expect(mapIconData(id), isNotNull, reason: id);
      }
      // The default icon of every new idea.
      expect(canonicalMapIcon('idea'), 'sparkle');
    });

    test('an unknown id draws the default sparkle', () {
      expect(canonicalMapIcon('mystery'), 'sparkle');
      expect(mapIconData('mystery'), AppIcons.sparkle);
    });
  });
}
