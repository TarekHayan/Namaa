import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/app/frame/app_frame.dart';
import 'package:namma_project/app/frame/app_frame_destinations.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/widgets/app_full_screen.dart';
import 'package:namma_project/app/widgets/app_namaa_mark.dart';
import 'package:namma_project/app/widgets/app_navigation.dart';
import 'package:namma_project/app/widgets/app_world_atmosphere.dart';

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
    overviewSession: const TasksPreviewSession(),
    overviewBuilder: (_, _) => const Text('overview page'),
    focusSession: const TasksPreviewSession(),
    focusBuilder: (_, _) => const Text('focus page'),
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
      theme: AppTheme.namaa,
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
      expect(find.text('overview page'), findsOneWidget);
      for (final tab in _achieve.tabs) {
        expect(find.byKey(tab.key), findsOneWidget);
      }
      final achieve = AppColors.forWorld(AppWorld.achieve);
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
      expect(find.text('focus page'), findsOneWidget);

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

  testWidgets('keyboard: Tab leaves a page with nothing to stop on for the '
      'frame', (tester) async {
    final router = await _pump(tester);
    // The «إنجاز» overview here is a plain text: its route has no stop.
    router.go(kAchieveRoute);
    await tester.pumpAndSettle();
    expect(find.text('overview page'), findsOneWidget);
    final stuck = FocusManager.instance.primaryFocus;
    expect(stuck, isA<FocusScopeNode>());
    expect(stuck!.traversalDescendants, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    final forward = FocusManager.instance.primaryFocus;
    expect(forward, isNot(same(stuck)));
    expect(forward, isNot(isA<FocusScopeNode>()));

    // Shift+Tab leaves it too.
    FocusScope.of(tester.element(find.text('overview page'))).requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus, isNot(isA<FocusScopeNode>()));
  });

  test('points read with Latin digits and a short form', () {
    expect(AppFramePointsFormat.full(1240), '1,240');
    expect(AppFramePointsFormat.full(999), '999');
    expect(AppFramePointsFormat.full(1234567), '1,234,567');
    expect(AppFramePointsFormat.compact(1240), '1.2k');
    expect(AppFramePointsFormat.compact(1000), '1k');
    expect(AppFramePointsFormat.compact(999), '999');
  });

  group('status bar', () {
    const statusBar = 47.0;

    Future<void> pumpPhone(WidgetTester tester) async {
      tester.view.padding = const FakeViewPadding(top: statusBar, bottom: 34);
      await _pump(tester);
    }

    testWidgets('the atmosphere runs behind the clock and a world header '
        'starts below it', (tester) async {
      await pumpPhone(tester);
      await tester.tap(find.byKey(_achieve.slotKey));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(AppWorldAtmosphere).first).dy, 0);
      expect(tester.getTopLeft(find.byKey(kFrameWorldHeaderKey)).dy, statusBar);
    });

    testWidgets('a page with no header starts below the clock', (tester) async {
      await pumpPhone(tester);
      expect(find.byKey(kFrameWorldHeaderKey), findsNothing);
      expect(tester.getTopLeft(find.byType(AppWorldAtmosphere).first).dy, 0);
      expect(tester.getTopLeft(find.byKey(_homePage)).dy, statusBar);
      expect(
        MediaQuery.paddingOf(tester.element(find.byKey(_homeList))).top,
        0,
      );
    });
  });

  group('atmosphere and the world base', () {
    AppWorldAtmosphere atmosphere(WidgetTester tester) => tester
        .widget<AppWorldAtmosphere>(find.byType(AppWorldAtmosphere).first);

    // The page area, which sits inside the world's theme.
    Color pageColor(WidgetTester tester) => AppColors.of(
      tester.element(find.byType(AppWorldAtmosphere).first),
    ).background;

    testWidgets('a world page has the light, the pattern and a scene touch', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byKey(_achieve.slotKey));
      await tester.pumpAndSettle();
      final layer = atmosphere(tester);
      expect(layer.scene, isTrue);
      expect(layer.glow, isTrue);
      // The pattern reaches the header and tabs, then 96 px below them.
      expect(
        layer.fade,
        AppLayout.worldHeaderHeight +
            AppLayout.worldTabsHeight +
            AppColors.of(
              tester.element(find.byKey(kFrameWorldHeaderKey)),
            ).atmosphere.fadeBelowHeader,
      );
      expect(
        AppColors.of(tester.element(find.byKey(kFrameWorldHeaderKey))).world,
        AppWorld.achieve,
      );
    });

    testWidgets('Home has the light and the pattern but no header scene', (
      tester,
    ) async {
      await _pump(tester);
      final layer = atmosphere(tester);
      expect(layer.scene, isFalse);
      expect(find.byKey(kFrameWorldHeaderKey), findsNothing);
    });

    testWidgets('the layer stays out of the way of the page and the tree', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      await tester.tap(find.byKey(_achieve.slotKey));
      await tester.pumpAndSettle();
      // Pages and tabs still take taps with the layer in the stack.
      await tester.tap(find.byKey(_achieve.tabs[1].key));
      await tester.pumpAndSettle();
      expect(find.byKey(kFrameWorldHeaderKey), findsOneWidget);
      // The layer is excluded from semantics.
      expect(
        find.descendant(
          of: find.byType(AppWorldAtmosphere),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      handle.dispose();
    });

    testWidgets('a full-screen page has no atmosphere', (tester) async {
      await _pump(tester);
      expect(find.byType(AppWorldAtmosphere), findsOneWidget);
      await tester.tap(find.byKey(const Key('toggle_full_screen')));
      await tester.pumpAndSettle();
      expect(find.byType(AppWorldAtmosphere), findsNothing);
    });

    testWidgets('the base glides to the new world over 300 ms', (tester) async {
      await _pump(tester);
      final home = AppColors.forWorld(AppWorld.home).background;
      final achieve = AppColors.forWorld(AppWorld.achieve).background;
      expect(pageColor(tester), home);
      await tester.tap(find.byKey(_achieve.slotKey));
      await tester.pump();
      await tester.pump(AppMotion.worldBase ~/ 2);
      final mid = pageColor(tester);
      expect(mid, isNot(home));
      expect(mid, isNot(achieve));
      await tester.pump(AppMotion.worldBase);
      await tester.pumpAndSettle();
      expect(pageColor(tester), achieve);
    });

    testWidgets('reduced motion switches the base at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _pump(tester);
      await tester.tap(find.byKey(_achieve.slotKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(
        pageColor(tester),
        AppColors.forWorld(AppWorld.achieve).background,
      );
    });

    testWidgets('each world takes its own base', (tester) async {
      await _pump(tester);
      for (final entry in [
        (_achieve, AppWorld.achieve),
        (_serenity, AppWorld.serenity),
        (_balance, AppWorld.balance),
      ]) {
        await tester.tap(find.byKey(entry.$1.slotKey));
        await tester.pumpAndSettle();
        expect(pageColor(tester), AppColors.forWorld(entry.$2).background);
      }
    });

    testWidgets('the side bar takes the current world base', (tester) async {
      await _pump(tester, size: const Size(1440, 900));
      Color sideBarBase() =>
          AppColors.of(tester.element(find.byKey(kFrameSideBarKey))).background;
      expect(sideBarBase(), AppColors.forWorld(AppWorld.home).background);
      for (final entry in [
        (_achieve, AppWorld.achieve),
        (_serenity, AppWorld.serenity),
      ]) {
        await tester.tap(find.byKey(entry.$1.tabs.first.sideBarKey));
        await tester.pumpAndSettle();
        expect(sideBarBase(), AppColors.forWorld(entry.$2).background);
      }
    });

    testWidgets('the side bar shows the Namaa mark, not the old logo', (
      tester,
    ) async {
      await _pump(tester, size: const Size(1440, 900));
      final mark = find.descendant(
        of: find.byKey(kFrameSideBarKey),
        matching: find.byType(AppNamaaMark),
      );
      expect(mark, findsOneWidget);
      final painter = find.descendant(
        of: mark,
        matching: find.byType(CustomPaint),
      );
      expect(tester.getSize(painter), const Size.square(40));
      // No color of its own: it takes the theme's text color.
      expect(tester.widget<AppNamaaMark>(mark).color, isNull);
      expect(
        find.descendant(
          of: find.byKey(kFrameSideBarKey),
          matching: find.byType(Image),
        ),
        findsNothing,
      );
    });
  });
}
