import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/namaa_theme.dart';

import '../../../support/shared_widget_harness.dart';

void main() {
  group('AppColors design tokens', () {
    test(
      'Home carries «نماء»: its base, its accent and the semantic colors',
      () {
        final home = AppColors.home;
        final theme = NamaaTheme.namaa;
        expect(home.world, AppWorld.home);
        expect(home.background, const Color(0xFF0D2318));
        expect(home.primary, theme.accentOf(AppWorld.home).accent);
        expect(home.accentStrong, home.primary);
        expect(home.onAccentStrong, const Color(0xFF050805));
        expect(home.track, theme.accentOf(AppWorld.home).track);
        expect(home.errorSoft, const Color(0x24EF4444));
        expect(home.error, const Color(0xFFDC2626));
        expect(home.errorText, const Color(0xFFFCA5A5));
        expect(home.onError, const Color(0xFFFFFFFF));
        expect(home.scrim, const Color(0xA8000000));
      },
    );

    test('elevation is neutral, with no accent glow', () {
      expect(AppColors.home.cardShadow, isEmpty);
      expect(AppColors.home.overlayShadow.single.blurRadius, 32);
      expect(AppColors.home.raisedShadow.single.blurRadius, 16);
    });

    test('a world takes its own base and accent; the rest is shared', () {
      final home = AppColors.home;
      final theme = NamaaTheme.namaa;
      for (final world in AppWorld.values) {
        final tinted = AppColors.forWorld(world);
        final palette = theme.accentOf(world);
        final base = theme.baseOf(world);
        expect(tinted.world, world);
        expect(tinted.primary, palette.accent);
        expect(tinted.accentText, palette.text);
        expect(tinted.onAccentStrong, palette.onAccent);
        expect(tinted.accentSoft, palette.soft);
        expect(tinted.track, palette.track);
        expect(tinted.background, base.background);
        expect(tinted.surface, base.surface);
        expect(tinted.surfaceSecondary, base.surfaceSecondary);
        expect(tinted.surfaceTertiary, base.surfaceTertiary);
        expect(tinted.textPrimary, base.textPrimary);
        expect(tinted.error, home.error);
        expect(tinted.warningText, home.warningText);
        expect(tinted.mapNodes, home.mapNodes);
        expect(identical(AppColors.forWorld(world), tinted), isTrue);
        expect(identical(home.copyWith(world: world), tinted), isTrue);
      }
    });

    for (final (name, direction) in kSharedMatrix) {
      testWidgets('of() follows the active theme ($name)', (tester) async {
        late AppColors seen;
        await pumpShared(
          tester,
          Builder(
            builder: (context) {
              seen = AppColors.of(context);
              return const SizedBox();
            },
          ),
          direction: direction,
        );
        expect(seen, AppColors.home);
      });
    }
  });

  group('AppLayout', () {
    for (final (width, wide) in [(719.0, false), (720.0, true)]) {
      testWidgets('width $width is ${wide ? 'wide' : 'narrow'}', (
        tester,
      ) async {
        late bool seen;
        await pumpShared(
          tester,
          Builder(
            builder: (context) {
              seen = AppLayout.isWide(context);
              return const SizedBox();
            },
          ),
          size: Size(width, 800),
        );
        expect(seen, wide);
      });
    }
  });

  group('AppTypography helpers', () {
    test('fixed is an exact size with no family and a 1.5 default height', () {
      final style = AppTypography.fixed(
        17,
        FontWeight.w700,
        const Color(0xFF123456),
      );
      expect(style.fontSize, 17);
      expect(style.fontWeight, FontWeight.w700);
      expect(style.color, const Color(0xFF123456));
      expect(style.height, 1.5);
      expect(style.fontFamily, isNull);
      expect(
        AppTypography.fixed(
          14,
          FontWeight.w400,
          const Color(0xFF000000),
          height: 1.7,
        ).height,
        1.7,
      );
    });

    test('directionFor reads the first strong character', () {
      expect(
        AppTypography.directionFor('مرحبا', TextDirection.ltr),
        TextDirection.rtl,
      );
      expect(
        AppTypography.directionFor('Hello', TextDirection.rtl),
        TextDirection.ltr,
      );
      expect(
        AppTypography.directionFor('123', TextDirection.rtl),
        TextDirection.rtl,
        reason: 'no strong character keeps the fallback',
      );
      expect(
        AppTypography.directionFor('', TextDirection.ltr),
        TextDirection.ltr,
      );
    });
  });
}
