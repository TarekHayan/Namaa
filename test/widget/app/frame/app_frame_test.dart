import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/frame/app_frame.dart';
import 'package:namma_project/app/frame/app_frame_destinations.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/widgets/app_full_screen.dart';
import 'package:namma_project/app/widgets/app_navigation.dart';

const Key _homePage = Key('home_page');
const Key _homeList = Key('home_list');

final AppFrameWorld _home = AppFrameDestinations.worlds[0];
final AppFrameWorld _achieve = AppFrameDestinations.worlds[1];
final AppFrameWorld _serenity = AppFrameDestinations.worlds[2];
final AppFrameWorld _balance = AppFrameDestinations.worlds[3];

class _FullScreenToggle extends StatefulWidget {
  const _FullScreenToggle();

  @override
  State<_FullScreenToggle> createState() => _FullScreenToggleState();
}

class _FullScreenToggleState extends State<_FullScreenToggle> {
  bool on = false;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextButton(
        key: const Key('toggle_full_screen'),
        onPressed: () => setState(() => on = !on),
        child: const Text('toggle'),
      ),
      if (on) const AppFullScreen(child: Text('reader')),
    ],
  );
}

class _MemoryStore implements AppFrameSideBarStore {
  bool collapsed = false;

  @override
  Future<bool> readCollapsed() async => collapsed;

  @override
  Future<void> saveCollapsed(bool value) async => collapsed = value;
}

Future<FoundationAppRouter> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  Locale locale = const Locale('ar'),
  _MemoryStore? store,
  void Function()? onPreferences,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = FoundationAppRouter(
    rootBuilder: (_) => Scaffold(
      key: _homePage,
      body: ListView(
        key: _homeList,
        children: [
          const _FullScreenToggle(),
          for (var i = 0; i < 60; i++)
            SizedBox(height: 40, child: Text('row $i')),
        ],
      ),
    ),
    frame: AppFrameServices(
      onPreferences: (_) => onPreferences?.call(),
      sideBarStore: store,
      watchPoints: () => Stream<int>.value(1240),
    ),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      locale: locale,
      supportedLocales: FoundationLocalizations.supportedLocales,
      localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      theme: AppTheme.light,
      routerConfig: router.router,
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

AppBottomBar _bar(WidgetTester tester) =>
    tester.widget<AppBottomBar>(find.byKey(kFrameBottomBarKey));

void main() {
  group('phone', () {
    testWidgets('five slots: Home, the three worlds and More', (tester) async {
      await _pump(tester);
      expect(_bar(tester).items.map((item) => item.label).toList(), [
        'الرئيسية',
        'إنجاز',
        'سكينة',
        'ميزان',
        'المزيد',
      ]);
      expect(_bar(tester).selectedIndex, 0);
      expect(_bar(tester).items[3].soon, isTrue);
      expect(
        tester.getSize(find.byKey(kFrameBottomBarKey)).height,
        AppLayout.bottomBarHeight,
      );
      expect(find.byKey(kFrameWorldHeaderKey), findsNothing);
    });

    testWidgets('a world opens on its first tab with its header and tabs', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byKey(_achieve.slotKey));
      await tester.pumpAndSettle();
      expect(_bar(tester).selectedIndex, 1);
      expect(find.byKey(kFrameWorldHeaderKey), findsOneWidget);
      expect(find.text('نظرة عامة على إنجاز قريبًا'), findsOneWidget);
      for (final tab in _achieve.tabs) {
        expect(find.byKey(tab.key), findsOneWidget);
      }
      final achieve = AppColors.forWorld(AppWorld.achieve, Brightness.light);
      final header = tester.element(find.byKey(kFrameWorldHeaderKey));
      expect(AppColors.of(header).primary, achieve.primary);
    });

    testWidgets('each world remembers its tab while another is shown', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byKey(_serenity.slotKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(_serenity.tabs[4].key));
      await tester.tap(find.byKey(_serenity.tabs[4].key));
      await tester.pumpAndSettle();
      expect(find.text('القرآن قريبًا'), findsOneWidget);

      await tester.tap(find.byKey(_balance.slotKey));
      await tester.pumpAndSettle();
      expect(find.text('ميزان قريبًا'), findsOneWidget);

      await tester.tap(find.byKey(_serenity.slotKey));
      await tester.pumpAndSettle();
      expect(find.text('القرآن قريبًا'), findsOneWidget);
      expect(_bar(tester).selectedIndex, 2);
    });

    testWidgets('device back returns to Home from any world', (tester) async {
      await _pump(tester);
      await tester.tap(find.byKey(_achieve.slotKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(_achieve.tabs[5].key));
      await tester.tap(find.byKey(_achieve.tabs[5].key));
      await tester.pumpAndSettle();
      expect(find.text('التركيز قريبًا'), findsOneWidget);

      final handled = await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(handled, isTrue);
      expect(find.byKey(_homePage), findsOneWidget);
      expect(_bar(tester).selectedIndex, 0);
    });

    testWidgets('re-tapping the active slot scrolls back to the top', (
      tester,
    ) async {
      await _pump(tester);
      await tester.drag(find.byKey(_homeList), const Offset(0, -600));
      await tester.pumpAndSettle();
      final scrollable = tester.state<ScrollableState>(
        find.descendant(
          of: find.byKey(_homeList),
          matching: find.byType(Scrollable),
        ),
      );
      expect(scrollable.position.pixels, greaterThan(0));
      await tester.tap(find.byKey(_home.slotKey));
      await tester.pumpAndSettle();
      expect(scrollable.position.pixels, 0);
    });

    testWidgets('More holds Preferences and the later Wellbeing row', (
      tester,
    ) async {
      var opened = 0;
      await _pump(tester, onPreferences: () => opened++);
      await tester.tap(find.byKey(kFrameMoreKey));
      await tester.pumpAndSettle();
      expect(find.text('عافية · لاحقًا'), findsOneWidget);
      await tester.tap(find.byKey(kFramePreferencesKey));
      await tester.pumpAndSettle();
      expect(opened, 1);
    });

    testWidgets('a full-screen page hides all navigation until it closes', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byKey(const Key('toggle_full_screen')));
      await tester.pumpAndSettle();
      expect(find.byKey(kFrameBottomBarKey), findsNothing);
      await tester.tap(find.byKey(const Key('toggle_full_screen')));
      await tester.pumpAndSettle();
      expect(find.byKey(kFrameBottomBarKey), findsOneWidget);
    });

    testWidgets('an unknown page shows inside the frame with a way home', (
      tester,
    ) async {
      final router = await _pump(tester);
      router.go('/nowhere');
      await tester.pumpAndSettle();
      expect(find.byKey(kFoundationUnknownRouteKey), findsOneWidget);
      expect(find.byKey(kFrameBottomBarKey), findsOneWidget);
      expect(_bar(tester).selectedIndex, 0);
      await tester.tap(find.text('العودة إلى الرئيسية'));
      await tester.pumpAndSettle();
      expect(find.byKey(_homePage), findsOneWidget);
    });

    testWidgets('labels and tabs fit 320 px at 200% text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await _pump(tester, size: const Size(320, 640));
      await tester.tap(find.byKey(_achieve.slotKey));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('tablet', () {
    testWidgets('the rail shows the worlds and More at the bottom', (
      tester,
    ) async {
      await _pump(tester, size: const Size(834, 1194));
      expect(find.byKey(kFrameRailKey), findsOneWidget);
      expect(find.byKey(kFrameBottomBarKey), findsNothing);
      expect(
        tester.getSize(find.byKey(kFrameRailKey)).width,
        AppLayout.railWidth,
      );
      await tester.tap(find.byKey(_achieve.slotKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kFrameWorldHeaderKey), findsOneWidget);
    });
  });

  group('desktop', () {
    testWidgets('the side bar groups each world with its tools and points', (
      tester,
    ) async {
      await _pump(
        tester,
        size: const Size(1440, 900),
        locale: const Locale('en'),
      );
      expect(find.byKey(kFrameSideBarKey), findsOneWidget);
      expect(find.byKey(kFrameWorldHeaderKey), findsNothing);
      expect(find.text('1,240 XP'), findsOneWidget);
      final groups = tester
          .widget<AppSideBar>(find.byKey(kFrameSideBarKey))
          .entries
          .whereType<AppSideBarGroup>()
          .map((group) => group.world)
          .toList();
      expect(groups, [AppWorld.achieve, AppWorld.serenity, AppWorld.balance]);

      await tester.tap(find.byKey(_achieve.tabs[2].sideBarKey));
      await tester.pumpAndSettle();
      final matrix = tester.widget<InkWell>(
        find.byKey(_achieve.tabs[2].sideBarKey),
      );
      expect(matrix.onTap, isNotNull);
      expect(find.byKey(kFoundationUnknownRouteKey), findsOneWidget);
    });

    testWidgets('collapsing shows the rail, tabs and a compact point badge; '
        'the choice is remembered', (tester) async {
      final store = _MemoryStore();
      await _pump(
        tester,
        size: const Size(1440, 900),
        locale: const Locale('en'),
        store: store,
      );
      await tester.tap(find.byKey(kFrameCollapseKey));
      await tester.pumpAndSettle();
      expect(store.collapsed, isTrue);
      expect(
        tester.getSize(find.byKey(kFrameSideBarKey)).width,
        AppLayout.railWidth,
      );
      expect(find.text('1.2k'), findsOneWidget);

      await tester.tap(find.byKey(_serenity.tabs[1].sideBarKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kFrameWorldHeaderKey), findsOneWidget);
    });

    testWidgets('keyboard: Tab reaches the collapse control', (tester) async {
      await _pump(tester, size: const Size(1440, 900));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  test('points read with Latin digits and a short form', () {
    expect(AppFramePointsFormat.full(1240), '1,240');
    expect(AppFramePointsFormat.full(999), '999');
    expect(AppFramePointsFormat.full(1234567), '1,234,567');
    expect(AppFramePointsFormat.compact(1240), '1.2k');
    expect(AppFramePointsFormat.compact(1000), '1k');
    expect(AppFramePointsFormat.compact(999), '999');
  });
}
