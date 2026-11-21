import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/features/mind_maps/presentation/map_icons.dart';

void main() {
  group('idea colors', () {
    final colors = AppColors.home;

    test('there are ten, each stored once and drawn by the theme', () {
      expect(AppMapColors.stored, hasLength(10));
      expect(AppMapColors.stored.toSet(), hasLength(10));
      expect(AppMapColors.legacyArgb, hasLength(10));
      expect(colors.mapNodes, hasLength(10));
      expect(colors.mapNodes.toSet(), hasLength(10));
    });

    test(
      'an old palette color draws as the idea color at the same position',
      () {
        for (var i = 0; i < 10; i++) {
          final legacy = AppMapColors.legacyArgb[i];
          expect(AppMapColors.indexOf(legacy), i);
          expect(AppMapColors.resolve(legacy, colors), colors.mapNodes[i]);
        }
      },
    );

    test('the stored values map to themselves', () {
      for (var i = 0; i < 10; i++) {
        final stored = AppMapColors.storedArgb(i);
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
