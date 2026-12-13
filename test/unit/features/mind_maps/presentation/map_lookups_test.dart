import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';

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
}
