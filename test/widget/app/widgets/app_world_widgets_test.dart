import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_world_cover.dart';
import 'package:namma_project/app/widgets/app_world_header.dart';
import 'package:namma_project/app/widgets/app_world_motif.dart';
import 'package:namma_project/app/widgets/app_world_welcome.dart';

import '../../../support/shared_widget_harness.dart';

void main() {
  group('AppWorldTheme', () {
    for (final (name, brightness, direction) in kSharedMatrix) {
      testWidgets('tints the tokens and Material colors per world ($name)', (
        tester,
      ) async {
        final seen = <AppWorld, (AppColors, Color, AppWorld)>{};
        await pumpShared(
          tester,
          Column(
            children: [
              for (final world in AppWorld.values)
                AppWorldTheme(
                  world: world,
                  child: Builder(
                    builder: (context) {
                      seen[world] = (
                        AppColors.of(context),
                        Theme.of(context).colorScheme.primary,
                        AppWorldTheme.of(context),
                      );
                      return const SizedBox.shrink();
                    },
                  ),
                ),
            ],
          ),
          brightness: brightness,
          direction: direction,
        );
        for (final world in AppWorld.values) {
          final (colors, materialPrimary, scoped) = seen[world]!;
          final palette = AppWorldPalettes.of(world, brightness);
          expect(scoped, world);
          expect(colors.world, world);
          expect(colors.primary, palette.accent);
          expect(materialPrimary, palette.accent);
          expect(colors.surface, AppColors.forBrightness(brightness).surface);
        }
      });
    }

    testWidgets('outside any world it is Home', (tester) async {
      late AppWorld world;
      await pumpShared(
        tester,
        Builder(
          builder: (context) {
            world = AppWorldTheme.of(context);
            return const SizedBox.shrink();
          },
        ),
      );
      expect(world, AppWorld.home);
    });
  });

  group('AppWorldCover', () {
    for (final (name, brightness, direction) in kSharedMatrix) {
      testWidgets('name, greeting, summary, icon and motif ($name)', (
        tester,
      ) async {
        await pumpShared(
          tester,
          const AppWorldTheme(
            world: AppWorld.achieve,
            child: AppWorldCover(
              worldName: 'إنجاز',
              title: 'خطوة واحدة الآن تكفي.',
              subtitle: 'أنجزت 3 من 7',
            ),
          ),
          brightness: brightness,
          direction: direction,
        );
        await tester.pumpAndSettle();
        expect(find.text('إنجاز'), findsOneWidget);
        expect(find.text('خطوة واحدة الآن تكفي.'), findsOneWidget);
        expect(find.text('أنجزت 3 من 7'), findsOneWidget);
        expect(find.byIcon(AppIcons.achieve), findsOneWidget);
        expect(find.byType(AppWorldMotif), findsOneWidget);
        expect(
          tester.getSize(find.byType(AppWorldCover)).height,
          greaterThanOrEqualTo(AppWorldCover.phoneHeight),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('long text at 200% on 320 px wraps without overflow', (
      tester,
    ) async {
      await pumpShared(
        tester,
        const SingleChildScrollView(
          child: AppWorldTheme(
            world: AppWorld.serenity,
            child: AppWorldCover(
              worldName: 'سكينة',
              title: 'تمهّل، هذه لحظتك مع الله، وخذ وقتك في كل ذكر.',
              subtitle: 'الصلاة القادمة العصر بعد ساعة وعشر دقائق',
            ),
          ),
        ),
        size: const Size(320, 800),
        textScale: 2,
        direction: TextDirection.rtl,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('AppWorldTabs and AppWorldHeader', () {
    for (final (name, brightness, direction) in kSharedMatrix) {
      testWidgets('selection, taps and the soon marker ($name)', (
        tester,
      ) async {
        var tapped = -1;
        await pumpShared(
          tester,
          AppWorldTheme(
            world: AppWorld.achieve,
            child: Column(
              children: [
                const AppWorldHeader(worldName: 'إنجاز'),
                AppWorldTabs(
                  selectedIndex: 1,
                  onSelected: (index) => tapped = index,
                  tabs: const [
                    AppWorldTab(label: 'نظرة عامة', key: Key('t0')),
                    AppWorldTab(label: 'المهام', key: Key('t1')),
                    AppWorldTab(
                      label: 'التركيز',
                      key: Key('t2'),
                      soonLabel: 'قريبًا',
                    ),
                  ],
                ),
              ],
            ),
          ),
          brightness: brightness,
          direction: direction,
        );
        final colors = AppColors.forWorld(AppWorld.achieve, brightness);
        expect(find.text('إنجاز'), findsOneWidget);
        expect(find.byIcon(AppIcons.achieve), findsOneWidget);
        expect(
          tester.widget<Text>(find.text('المهام')).style!.color,
          colors.accentText,
        );
        expect(
          tester.widget<Text>(find.text('نظرة عامة')).style!.color,
          colors.textSecondary,
        );
        expect(find.text('قريبًا'), findsOneWidget);
        await tester.tap(find.byKey(const Key('t0')));
        expect(tapped, 0);
        expect(tester.getSize(find.byType(AppWorldHeader)).height, 56);
      });
    }
  });

  group('AppWorldWelcome', () {
    for (final (name, brightness, direction) in kSharedMatrix) {
      testWidgets('start and skip both finish the welcome ($name)', (
        tester,
      ) async {
        var done = 0;
        await pumpShared(
          tester,
          AppWorldTheme(
            world: AppWorld.achieve,
            child: AppWorldWelcome(
              worldName: 'إنجاز',
              description: 'مهامك وعاداتك وخرائطك في مكان واحد.',
              tools: const [
                AppWorldWelcomeTool(icon: AppIcons.tasks, label: 'المهام'),
                AppWorldWelcomeTool(icon: AppIcons.matrix, label: 'المصفوفة'),
                AppWorldWelcomeTool(icon: AppIcons.habits, label: 'العادات'),
                AppWorldWelcomeTool(icon: AppIcons.mindMaps, label: 'الخرائط'),
              ],
              startLabel: 'ابدأ',
              skipLabel: 'تخطٍّ',
              startKey: const Key('start'),
              skipKey: const Key('skip'),
              onDone: () => done++,
            ),
          ),
          brightness: brightness,
          direction: direction,
        );
        expect(find.text('إنجاز'), findsOneWidget);
        expect(find.byIcon(AppIcons.habits), findsOneWidget);
        await tester.tap(find.byKey(const Key('start')));
        await tester.tap(find.byKey(const Key('skip')));
        expect(done, 2);
      });
    }

    testWidgets('fits 320 px at 200% text', (tester) async {
      await pumpShared(
        tester,
        AppWorldTheme(
          world: AppWorld.serenity,
          child: AppWorldWelcome(
            worldName: 'سكينة',
            description: 'صلاتك وأذكارك وقيامك في مكان هادئ واحد.',
            tools: const [
              AppWorldWelcomeTool(icon: AppIcons.prayer, label: 'الصلاة'),
              AppWorldWelcomeTool(icon: AppIcons.adhkar, label: 'الأذكار'),
            ],
            startLabel: 'ابدأ',
            skipLabel: 'تخطٍّ',
            onDone: () {},
          ),
        ),
        size: const Size(320, 640),
        textScale: 2,
        direction: TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
