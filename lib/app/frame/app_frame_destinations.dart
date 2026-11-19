/// Where everything in the app frame lives: each world, its tabs and their
/// routes. The bottom bar, the rail, the side bar, the world tabs and the
/// router all read this one list.
library;

import 'package:flutter/widgets.dart';

import '../l10n/generated/app_localizations.dart';
import '../routing/app_routes.dart';
import '../theme/app_icons.dart';
import '../theme/app_world.dart';

/// One tab of a world.
@immutable
final class AppFrameTab {
  const AppFrameTab({
    required this.route,
    required this.icon,
    required this.tabLabel,
    required this.sideBarLabel,
    this.soon = false,
  });

  final String route;
  final IconData icon;

  /// The short name in the world's tab strip («الخرائط»).
  final String Function(FoundationLocalizations) tabLabel;

  /// The name in the side bar («الخرائط الذهنية»).
  final String Function(FoundationLocalizations) sideBarLabel;

  /// Not built yet: the tab opens the world's "coming soon" page.
  final bool soon;

  Key get key => ValueKey<String>('frame_tab$route');
  Key get sideBarKey => ValueKey<String>('frame_side$route');
}

/// One world of the frame, in navigation order.
@immutable
final class AppFrameWorld {
  const AppFrameWorld({
    required this.world,
    required this.root,
    required this.name,
    this.tabs = const [],
    this.soon = false,
  });

  final AppWorld world;

  /// The world's first page: where it opens the first time.
  final String root;
  final String Function(FoundationLocalizations) name;
  final List<AppFrameTab> tabs;

  /// The whole world is not built yet.
  final bool soon;

  Key get slotKey => ValueKey<String>('frame_slot_${world.name}');
  Key get groupKey => ValueKey<String>('frame_group_${world.name}');

  /// The tab showing [path], or null when [path] is not one of its tabs.
  AppFrameTab? tabFor(String path) {
    for (final tab in tabs) {
      if (tab.route == path) return tab;
    }
    return null;
  }

  bool owns(String path) => path == root || tabFor(path) != null;
}

abstract final class AppFrameDestinations {
  static final List<AppFrameWorld> worlds = [
    AppFrameWorld(
      world: AppWorld.home,
      root: kFoundationRootRoute,
      name: (l) => l.worldHome,
    ),
    AppFrameWorld(
      world: AppWorld.achieve,
      root: kAchieveRoute,
      name: (l) => l.worldAchieve,
      tabs: [
        AppFrameTab(
          route: kAchieveRoute,
          icon: AppIcons.overview,
          tabLabel: (l) => l.tabOverview,
          sideBarLabel: (l) => l.tabOverview,
        ),
        AppFrameTab(
          route: kTasksRoute,
          icon: AppIcons.tasks,
          tabLabel: (l) => l.tabTasks,
          sideBarLabel: (l) => l.tabTasks,
        ),
        AppFrameTab(
          route: kMatrixRoute,
          icon: AppIcons.matrix,
          tabLabel: (l) => l.tabMatrix,
          sideBarLabel: (l) => l.tabMatrix,
        ),
        AppFrameTab(
          route: kHabitsRoute,
          icon: AppIcons.habits,
          tabLabel: (l) => l.tabHabits,
          sideBarLabel: (l) => l.tabHabits,
        ),
        AppFrameTab(
          route: kMindMapsRoute,
          icon: AppIcons.mindMaps,
          tabLabel: (l) => l.tabMindMaps,
          sideBarLabel: (l) => l.mindMapsTitle,
        ),
        AppFrameTab(
          route: kFocusRoute,
          icon: AppIcons.focus,
          tabLabel: (l) => l.tabFocus,
          sideBarLabel: (l) => l.tabFocus,
          soon: true,
        ),
      ],
    ),
    AppFrameWorld(
      world: AppWorld.serenity,
      root: kSerenityRoute,
      name: (l) => l.worldSerenity,
      tabs: [
        AppFrameTab(
          route: kSerenityRoute,
          icon: AppIcons.overview,
          tabLabel: (l) => l.tabOverview,
          sideBarLabel: (l) => l.tabOverview,
        ),
        AppFrameTab(
          route: kPrayerRoute,
          icon: AppIcons.prayer,
          tabLabel: (l) => l.tabTimes,
          sideBarLabel: (l) => l.prayerTitle,
        ),
        AppFrameTab(
          route: kAdhkarRoute,
          icon: AppIcons.adhkar,
          tabLabel: (l) => l.tabAdhkar,
          sideBarLabel: (l) => l.tabAdhkar,
        ),
        AppFrameTab(
          route: kQiyamRoute,
          icon: AppIcons.qiyam,
          tabLabel: (l) => l.tabQiyam,
          sideBarLabel: (l) => l.tabQiyam,
        ),
        AppFrameTab(
          route: kQuranRoute,
          icon: AppIcons.quran,
          tabLabel: (l) => l.tabQuran,
          sideBarLabel: (l) => l.tabQuran,
          soon: true,
        ),
        AppFrameTab(
          route: kCountersRoute,
          icon: AppIcons.counters,
          tabLabel: (l) => l.tabCounters,
          sideBarLabel: (l) => l.tabCounters,
          soon: true,
        ),
      ],
    ),
    AppFrameWorld(
      world: AppWorld.balance,
      root: kBalanceRoute,
      name: (l) => l.worldBalance,
      soon: true,
    ),
  ];

  /// The world that owns [path]; null for a path that is no page.
  static AppFrameWorld? worldFor(String path) {
    for (final world in worlds) {
      if (world.owns(path)) return world;
    }
    return null;
  }

  static AppFrameWorld of(AppWorld world) =>
      worlds.firstWhere((entry) => entry.world == world);
}
