import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/features/today/presentation/dashboard_preview_data.dart';
import 'package:namma_project/features/today/presentation/widgets/prayer_track_hub.dart';
import 'package:namma_project/features/today/presentation/widgets/today_preview_scope.dart';
import 'package:namma_project/features/today/presentation/widgets/today_quick_hubs.dart';

/// T049: the entries to the real Qiyam screen (Home quick hub, Track hub
/// tile, sidebar item) and the Qiyam section's Track highlight. An entry that
/// is not wired keeps its "coming soon" behavior.
void main() {
  final previews = <DashboardPreviewFeature>[];
  setUp(previews.clear);

  Widget app(Widget home) => MaterialApp(
    localizationsDelegates: FoundationLocalizations.localizationsDelegates,
    supportedLocales: FoundationLocalizations.supportedLocales,
    home: TodayPreviewScope(onOpen: previews.add, child: home),
  );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('Home quick hub', () {
    testWidgets('the Qiyam hub opens the screen when wired', (tester) async {
      phone(tester);
      var opened = 0;
      await tester.pumpWidget(
        app(
          Scaffold(
            body: SingleChildScrollView(
              child: TodayQuickHubs(
                colors: AppColors.light,
                onQiyam: () => opened++,
              ),
            ),
          ),
        ),
      );
      final copy = FoundationLocalizations.of(
        tester.element(find.byType(TodayQuickHubs)),
      );
      await tester.tap(find.text(copy.dashboardComingSoonQiyamTitle));
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(previews, isEmpty);
    });

    testWidgets('wiring Qiyam leaves the Adhkar hub on its own entry', (
      tester,
    ) async {
      phone(tester);
      var adhkar = 0;
      var qiyam = 0;
      await tester.pumpWidget(
        app(
          Scaffold(
            body: SingleChildScrollView(
              child: TodayQuickHubs(
                colors: AppColors.light,
                onAdhkar: () => adhkar++,
                onQiyam: () => qiyam++,
              ),
            ),
          ),
        ),
      );
      final copy = FoundationLocalizations.of(
        tester.element(find.byType(TodayQuickHubs)),
      );
      await tester.tap(find.text(copy.dashboardComingSoonAdhkarTitle));
      await tester.pumpAndSettle();
      expect((adhkar, qiyam), (1, 0));
    });

    testWidgets('unwired, the Qiyam hub opens its section page', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        app(
          Scaffold(
            body: SingleChildScrollView(
              child: TodayQuickHubs(colors: AppColors.light),
            ),
          ),
        ),
      );
      final copy = FoundationLocalizations.of(
        tester.element(find.byType(TodayQuickHubs)),
      );
      await tester.tap(find.text(copy.dashboardComingSoonQiyamTitle));
      await tester.pumpAndSettle();
      expect(previews, [DashboardPreviewFeature.qiyam]);
    });
  });

  group('Track hub tile', () {
    testWidgets('the Qiyam tile is active when wired; Focus and Quran stay '
        'locked', (tester) async {
      phone(tester);
      var opened = 0;
      await tester.pumpWidget(
        app(PrayerTrackHub(onPrayer: () {}, onQiyam: () => opened++)),
      );
      await tester.tap(find.byKey(const Key('prayer_track_4')));
      await tester.pump();
      expect(opened, 1);
      final qiyam = tester.widget<ListTile>(
        find.byKey(const Key('prayer_track_4')),
      );
      expect(qiyam.subtitle, isNull);
      expect((qiyam.trailing! as Icon).icon, Icons.chevron_right);
      for (final locked in const [1, 2, 3]) {
        expect(
          tester
              .widget<ListTile>(find.byKey(Key('prayer_track_$locked')))
              .onTap,
          isNull,
          reason: 'Focus, Quran and (unwired) Adhkar stay coming soon',
        );
      }
    });

    testWidgets('unwired, the Qiyam tile stays coming soon', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(PrayerTrackHub(onPrayer: () {})));
      final qiyam = tester.widget<ListTile>(
        find.byKey(const Key('prayer_track_4')),
      );
      expect(qiyam.onTap, isNull);
      expect(qiyam.subtitle, isNotNull);
    });
  });
}
