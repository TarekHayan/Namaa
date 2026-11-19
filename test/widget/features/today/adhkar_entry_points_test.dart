import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/features/today/presentation/dashboard_preview_data.dart';
import 'package:namma_project/features/today/presentation/widgets/prayer_track_hub.dart';
import 'package:namma_project/features/today/presentation/widgets/today_preview_scope.dart';
import 'package:namma_project/features/today/presentation/widgets/today_quick_hubs.dart';

/// T035: the entries to the real Adhkar screen (Home quick hub, Track hub
/// tile, sidebar item) and the Adhkar section's Track highlight. An entry
/// that is not wired keeps its "coming soon" behavior.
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
    testWidgets('the Adhkar hub opens the screen when wired', (tester) async {
      phone(tester);
      var opened = 0;
      await tester.pumpWidget(
        app(
          Scaffold(
            body: SingleChildScrollView(
              child: TodayQuickHubs(
                colors: AppColors.light,
                onAdhkar: () => opened++,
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
      expect(opened, 1);
      expect(previews, isEmpty);
    });

    testWidgets('unwired, the Adhkar hub opens its section page', (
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
      await tester.tap(find.text(copy.dashboardComingSoonAdhkarTitle));
      await tester.pumpAndSettle();
      expect(previews, [DashboardPreviewFeature.adhkar]);
    });
  });

  group('Track hub tile', () {
    testWidgets('the Adhkar tile is active when wired; the rest stay locked', (
      tester,
    ) async {
      phone(tester);
      var opened = 0;
      await tester.pumpWidget(
        app(PrayerTrackHub(onPrayer: () {}, onAdhkar: () => opened++)),
      );
      await tester.tap(find.byKey(const Key('prayer_track_3')));
      await tester.pump();
      expect(opened, 1);
      final adhkar = tester.widget<ListTile>(
        find.byKey(const Key('prayer_track_3')),
      );
      expect(adhkar.subtitle, isNull);
      expect((adhkar.trailing! as Icon).icon, Icons.chevron_right);
      for (final locked in const [1, 2, 4]) {
        expect(
          tester
              .widget<ListTile>(find.byKey(Key('prayer_track_$locked')))
              .onTap,
          isNull,
          reason: 'Focus, Quran and Qiyam stay coming soon',
        );
      }
    });

    testWidgets('unwired, the Adhkar tile stays coming soon', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(PrayerTrackHub(onPrayer: () {})));
      final adhkar = tester.widget<ListTile>(
        find.byKey(const Key('prayer_track_3')),
      );
      expect(adhkar.onTap, isNull);
      expect(adhkar.subtitle, isNotNull);
    });
  });
}
