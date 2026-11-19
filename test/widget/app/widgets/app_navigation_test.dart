import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/widgets/app_navigation.dart';

import '../../../support/shared_widget_harness.dart';

List<AppNavItem> _items(List<String> taps) => [
  for (final (key, label, world) in [
    ('home', 'الرئيسية', AppWorld.home),
    ('achieve', 'إنجاز', AppWorld.achieve),
    ('serenity', 'سكينة', AppWorld.serenity),
    ('balance', 'ميزان', AppWorld.balance),
  ])
    AppNavItem(
      key: Key(key),
      label: label,
      icon: AppIcons.world(world),
      world: world,
      soonLabel: world == AppWorld.balance ? 'قريبًا' : null,
      onTap: () => taps.add(key),
    ),
];

void main() {
  for (final (name, brightness, direction) in kSharedMatrix) {
    testWidgets('bottom bar: the active slot takes its world color ($name)', (
      tester,
    ) async {
      final taps = <String>[];
      await pumpShared(
        tester,
        Align(
          alignment: Alignment.bottomCenter,
          child: AppBottomBar(items: _items(taps), selectedIndex: 2),
        ),
        brightness: brightness,
        direction: direction,
      );
      expect(
        tester.widget<Text>(find.text('سكينة')).style!.color,
        AppColors.forWorld(AppWorld.serenity, brightness).accentText,
      );
      expect(
        tester.widget<Text>(find.text('إنجاز')).style!.color,
        AppColors.forBrightness(brightness).textSecondary,
      );
      expect(
        tester.getSize(find.byType(AppBottomBar)).height,
        AppLayout.bottomBarHeight,
      );
      for (final key in ['home', 'achieve', 'serenity', 'balance']) {
        await tester.tap(find.byKey(Key(key)));
      }
      expect(taps, ['home', 'achieve', 'serenity', 'balance']);
    });

    testWidgets('side bar: groups, items, points, collapse ($name)', (
      tester,
    ) async {
      var collapsed = false;
      var toggles = 0;
      Widget bar() => AppSideBar(
        brandIcon: const SizedBox.square(dimension: 48),
        brandName: 'نماء',
        tagline: 'مساحتك ليوم متزن',
        collapsed: collapsed,
        collapseLabel: 'طيّ',
        expandLabel: 'توسيع',
        collapseKey: const Key('collapse'),
        onToggleCollapsed: () => toggles++,
        points: const AppSideBarPoints(
          full: '1,240 XP',
          compact: '1.2k',
          label: 'مجموع نقاطك',
        ),
        entries: [
          const AppSideBarGroup(world: AppWorld.achieve, label: 'إنجاز'),
          AppSideBarItem(
            indented: true,
            selected: true,
            item: AppNavItem(
              key: const Key('tasks'),
              label: 'المهام',
              icon: AppIcons.tasks,
              world: AppWorld.achieve,
              onTap: () {},
            ),
          ),
          const AppSideBarGroup(
            world: AppWorld.balance,
            label: 'ميزان',
            soonLabel: 'قريبًا',
          ),
        ],
      );
      await pumpShared(
        tester,
        StatefulBuilder(
          builder: (context, setState) => Row(
            children: [
              bar(),
              TextButton(
                key: const Key('flip'),
                onPressed: () => setState(() => collapsed = !collapsed),
                child: const Text('flip'),
              ),
            ],
          ),
        ),
        size: const Size(800, 900),
        brightness: brightness,
        direction: direction,
      );
      expect(
        tester.getSize(find.byType(AppSideBar)).width,
        AppLayout.sideBarWidth,
      );
      expect(
        tester.widget<Text>(find.text('المهام')).style!.color,
        AppColors.forWorld(AppWorld.achieve, brightness).accentText,
      );
      expect(find.text('1,240 XP'), findsOneWidget);
      expect(find.text('قريبًا'), findsOneWidget);
      await tester.tap(find.byKey(const Key('collapse')));
      expect(toggles, 1);

      await tester.tap(find.byKey(const Key('flip')));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(AppSideBar)).width,
        AppLayout.railWidth,
      );
      expect(find.text('1.2k'), findsOneWidget);
      expect(find.text('المهام'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
