import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/namaa_theme.dart';

/// WCAG relative luminance of an opaque color.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _ratio(Color a, Color b) {
  final x = _luminance(a);
  final y = _luminance(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  final theme = NamaaTheme.namaa;

  group('«نماء»', () {
    test('holds every world with a base and an accent family', () {
      expect(theme.id, 'namaa');
      for (final world in AppWorld.values) {
        final base = theme.baseOf(world);
        final accent = theme.accentOf(world);
        expect(base.background.a, 1, reason: '$world page is opaque');
        expect(base.surface.a, 1);
        expect(base.surfaceSecondary.a, 1);
        expect(base.surfaceTertiary.a, 1);
        expect(accent.accent.a, 1);
        expect(accent.strong.a, 1);
        expect(accent.text.a, 1);
        expect(accent.soft.a, lessThan(1));
        expect(accent.track.a, lessThan(1));
        expect(theme.atmosphere.symbols[world], hasLength(4));
      }
      expect(theme.mapNodes, hasLength(6));
      expect(theme.mapNodes.toSet(), hasLength(6));
    });

    test('every world has its own deep base and the surfaces step up', () {
      final pages = {
        for (final world in AppWorld.values) theme.baseOf(world).background,
      };
      expect(pages, hasLength(AppWorld.values.length));
      for (final world in AppWorld.values) {
        final base = theme.baseOf(world);
        final steps = [
          base.background,
          base.surface,
          base.surfaceSecondary,
          base.surfaceTertiary,
        ];
        for (var i = 1; i < steps.length; i++) {
          expect(
            _luminance(steps[i]),
            greaterThan(_luminance(steps[i - 1])),
            reason: '$world surface $i is lighter than the one under it',
          );
        }
        // Deep: nothing near black.
        expect(_luminance(base.background), greaterThan(0.005));
        expect(_luminance(base.background), lessThan(0.05));
      }
    });

    test('the owner values of the final table', () {
      expect(
        theme.baseOf(AppWorld.achieve).background,
        const Color(0xFF0B212D),
      );
      expect(theme.baseOf(AppWorld.home).background, const Color(0xFF0D2318));
      expect(
        theme.baseOf(AppWorld.serenity).background,
        const Color(0xFF261829),
      );
      expect(
        theme.baseOf(AppWorld.balance).background,
        const Color(0xFF221E14),
      );
      expect(
        theme.baseOf(AppWorld.wellbeing).background,
        const Color(0xFF2D1812),
      );
      expect(theme.accentOf(AppWorld.achieve).accent, const Color(0xFF92C6E5));
      expect(theme.semantic.errorText, const Color(0xFFFCA5A5));
      expect(theme.atmosphere.patternPeak, 0.14);
      expect(theme.atmosphere.glowTop, 0.22);
      expect(theme.atmosphere.fadeBelowHeader, 96);
    });

    test('every text token reads at 4.5:1 on every surface of every world', () {
      for (final world in AppWorld.values) {
        final colors = AppColors.forWorld(world);
        final surfaces = {
          'page': colors.background,
          'surface 1': colors.surface,
          'surface 2': colors.surfaceSecondary,
          'surface 3': colors.surfaceTertiary,
        };
        final texts = {
          'text': colors.textPrimary,
          'text 2': colors.textSecondary,
          'text 3': colors.textMuted,
          'accent text': colors.accentText,
          'accent strong': colors.secondary,
          'warning text': colors.warningText,
          'error text': colors.errorText,
          'info text': colors.infoText,
        };
        for (final surface in surfaces.entries) {
          for (final text in texts.entries) {
            expect(
              _ratio(text.value, surface.value),
              greaterThanOrEqualTo(4.5),
              reason: '$world: ${text.key} on ${surface.key}',
            );
          }
        }
      }
    });

    test('filled controls keep their text at 4.5:1', () {
      for (final world in AppWorld.values) {
        final colors = AppColors.forWorld(world);
        expect(
          _ratio(colors.onAccentStrong, colors.primary),
          greaterThanOrEqualTo(4.5),
          reason: '$world accent fill',
        );
        expect(
          _ratio(colors.onError, colors.error),
          greaterThanOrEqualTo(4.5),
          reason: '$world error fill',
        );
      }
    });
  });

  group('AppColors', () {
    test('forWorld resolves the active theme once per world', () {
      for (final world in AppWorld.values) {
        expect(
          identical(AppColors.forWorld(world), AppColors.forWorld(world)),
          isTrue,
        );
        expect(AppColors.forWorld(world).world, world);
      }
      expect(AppColors.home.world, AppWorld.home);
    });

    test('lerp glides the base between worlds and ends on the target', () {
      final a = AppColors.forWorld(AppWorld.home);
      final b = AppColors.forWorld(AppWorld.achieve);
      expect(a.lerp(b, 0), a);
      expect(a.lerp(b, 1), b);
      final mid = a.lerp(b, 0.5);
      expect(mid.background, Color.lerp(a.background, b.background, 0.5));
      expect(mid.primary, Color.lerp(a.primary, b.primary, 0.5));
      expect(mid.mapNodes, b.mapNodes);
    });

    test('the clear token lets the atmosphere show through a page', () {
      expect(AppColors.home.clear.a, 0);
    });
  });

  group('AppTheme', () {
    test(
      'is one ThemeData built from the theme, with Material on its base',
      () {
        final data = AppTheme.namaa;
        expect(data.brightness, theme.materialBrightness);
        expect(data.extension<NamaaTheme>(), same(theme));
        expect(data.extension<AppColors>(), AppColors.home);
        expect(data.scaffoldBackgroundColor, AppColors.home.background);
        expect(data.colorScheme.primary, AppColors.home.primary);
      },
    );

    test('a world re-bases the theme and keeps the active theme object', () {
      final achieve = AppTheme.forWorld(AppTheme.namaa, AppWorld.achieve);
      expect(
        achieve.extension<AppColors>(),
        AppColors.forWorld(AppWorld.achieve),
      );
      expect(achieve.extension<NamaaTheme>(), same(theme));
      expect(
        achieve.scaffoldBackgroundColor,
        theme.baseOf(AppWorld.achieve).background,
      );
    });

    test('a second theme is just one more object: no screen changes', () {
      // «ليالي»-style proof: another table of values, built with the same
      // constructors. Nothing else in the app has to know about it.
      final second = NamaaTheme(
        id: 'second',
        materialBrightness: Brightness.dark,
        bases: {
          for (final world in AppWorld.values)
            world: AppWorldBase(
              background: const Color(0xFF1C1B32),
              surface: const Color(0xFF25243E),
              surfaceSecondary: const Color(0xFF2F2E4A),
              surfaceTertiary: const Color(0xFF3A3957),
              textPrimary: const Color(0xFFF6F6FB),
              textSecondary: const Color(0xFFCFCFDE),
              textMuted: const Color(0xFFB5B6C6),
              border: const Color(0x1CFFFFFF),
              borderStrong: const Color(0x33FFFFFF),
            ),
        },
        accents: {
          for (final world in AppWorld.values)
            world: AppWorldPalette(
              accent: const Color(0xFFE0B771),
              strong: const Color(0xFFF7DEB5),
              soft: const Color(0x29E0B771),
              track: const Color(0x33E0B771),
              onAccent: const Color(0xFF120E22),
              text: const Color(0xFFEDC889),
            ),
        },
        semantic: theme.semantic,
        elevations: theme.elevations,
        mapNodes: theme.mapNodes,
        priorities: theme.priorities,
        atmosphere: theme.atmosphere,
      );
      final data = AppTheme.forTheme(second);
      expect(data.extension<NamaaTheme>(), same(second));
      expect(data.scaffoldBackgroundColor, const Color(0xFF1C1B32));
      final inWorld = AppTheme.forWorld(data, AppWorld.balance);
      expect(inWorld.extension<AppColors>()!.primary, const Color(0xFFE0B771));
      // The default theme is untouched.
      expect(
        AppColors.forWorld(AppWorld.balance).primary,
        isNot(const Color(0xFFE0B771)),
      );
    });
  });
}
