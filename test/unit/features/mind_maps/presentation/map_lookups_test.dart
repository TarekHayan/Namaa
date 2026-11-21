import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/features/mind_maps/presentation/map_icons.dart';

void main() {
  group('idea colors', () {
    test('there are ten, each with a light and a dark value', () {
      expect(AppMapColors.swatches, hasLength(10));
      expect(AppMapColors.legacyArgb, hasLength(10));
      for (final swatch in AppMapColors.swatches) {
        expect(swatch.light, isNot(swatch.dark));
      }
    });

    test('an old palette color draws as the swatch at the same position', () {
      for (var i = 0; i < 10; i++) {
        final legacy = AppMapColors.legacyArgb[i];
        expect(AppMapColors.indexOf(legacy), i);
        expect(
          AppMapColors.resolve(legacy, Brightness.light),
          AppMapColors.swatches[i].light,
        );
        expect(
          AppMapColors.resolve(legacy, Brightness.dark),
          AppMapColors.swatches[i].dark,
        );
      }
    });

    test('the new light values map to themselves', () {
      for (var i = 0; i < 10; i++) {
        final stored = AppMapColors.storedArgb(i);
        expect(AppMapColors.indexOf(stored), i);
        expect(
          AppMapColors.resolve(stored, Brightness.light),
          AppMapColors.swatches[i].light,
        );
        expect(
          AppMapColors.resolve(stored, Brightness.dark),
          AppMapColors.swatches[i].dark,
        );
      }
    });

    test('the old slate connection default draws as the first swatch', () {
      expect(
        AppMapColors.resolve(
          AppMapColors.legacyConnectionSlate,
          Brightness.light,
        ),
        AppMapColors.swatches.first.light,
      );
    });

    test('an unknown color draws as it is', () {
      expect(
        AppMapColors.resolve(0xff123456, Brightness.light),
        const Color(0xff123456),
      );
      expect(
        AppMapColors.resolve(0xff123456, Brightness.dark),
        const Color(0xff123456),
      );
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
