/// The frame around every page: the navigation in its three layouts, the
/// world header and tabs, the world's colors, device back and full-screen
/// modes. The pages themselves never draw navigation.
library;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:namma_project/core/application/ports/intro_store_port.dart';

import '../l10n/generated/app_localizations.dart';
import '../l10n/today_localization_adapter.dart';
import '../routing/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_layout.dart';
import '../theme/app_motion.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import '../theme/app_world.dart';
import '../theme/app_world_theme.dart';
import '../widgets/app_full_screen.dart';
import '../widgets/app_namaa_mark.dart';
import '../widgets/app_navigation.dart';
import '../widgets/app_sheets.dart';
import '../widgets/app_toast.dart';
import '../widgets/app_world_atmosphere.dart';
import '../widgets/app_world_header.dart';
import 'app_frame_destinations.dart';
import 'app_intro_host.dart';

const Key kFrameBottomBarKey = Key('frame_bottom_bar');
const Key kFrameRailKey = Key('frame_rail');
const Key kFrameSideBarKey = Key('frame_side_bar');
const Key kFrameCollapseKey = Key('frame_collapse');
const Key kFrameMoreKey = Key('frame_more');
const Key kFramePreferencesKey = Key('frame_preferences');
const Key kFrameWorldHeaderKey = Key('frame_world_header');

/// Where the frame keeps the side bar's collapsed state (on this device).
abstract interface class AppFrameSideBarStore {
  Future<bool> readCollapsed();
  Future<void> saveCollapsed(bool collapsed);
}

/// Scrolls a world's page back to the top when its slot is chosen again.
abstract final class AppFrameScroll {
  /// Animates the first vertical scrollable under [root] that is not at the
  /// top. Nothing happens when it is already there.
  static void toTop(BuildContext root) {
    ScrollableState? found;
    void visit(Element element) {
      if (found != null) return;
      if (element is StatefulElement && element.state is ScrollableState) {
        final scrollable = element.state as ScrollableState;
        final vertical =
            axisDirectionToAxis(scrollable.axisDirection) == Axis.vertical;
        if (vertical && scrollable.position.pixels > 0) {
          found = scrollable;
          return;
        }
      }
      element.visitChildElements(visit);
    }

    root.visitChildElements(visit);
    final scrollable = found;
    if (scrollable == null) return;
    final position = scrollable.position;
    final duration = AppMotion.reduced(root)
        ? Duration.zero
        : AppMotion.scrollToTop(position.pixels);
    if (duration == Duration.zero) {
      position.jumpTo(0);
    } else {
      position.animateTo(0, duration: duration, curve: AppMotion.standard);
    }
  }
}

/// The direction of the last tab change inside a world, read by the tab
/// transition: forward slides in the reading direction, back reverses it.
abstract final class AppFrameTabMotion {
  static bool forward = true;
}

class AppFrame extends StatefulWidget {
  const AppFrame({
    super.key,
    required this.location,
    required this.child,
    required this.onWorld,
    required this.onTab,
    required this.onReselect,
    required this.onPreferences,
    required this.sideBarStore,
    this.points,
    this.introStore,
    this.focusOverlay,
    this.pageHost,
  });

  /// The path of the page on screen.
  final String location;

  /// The page area (every world's pages).
  final Widget child;

  /// Opens a world where the user left it.
  final void Function(AppFrameWorld world) onWorld;

  /// Opens one tab of the current world.
  final void Function(AppFrameTab tab) onTab;

  /// The active world was chosen again: scroll its page to the top.
  final VoidCallback onReselect;
  final VoidCallback onPreferences;
  final AppFrameSideBarStore sideBarStore;

  /// The total points for the side bar, when known.
  final int? points;

  /// Where the dismissed intros are remembered; without it no intro shows.
  final IntroStorePort? introStore;

  /// Optional floating overlay rendered inside the page area outside Focus.
  final WidgetBuilder? focusOverlay;

  /// Wraps everything the frame shows on every page (the app-wide question
  /// «المهمة خلصت؟» of Focus lives here: it opens over any page).
  final Widget Function(BuildContext context, Widget child)? pageHost;

  @override
  State<AppFrame> createState() => _AppFrameState();
}

class _AppFrameState extends State<AppFrame> {
  final ValueNotifier<int> _fullScreen = AppFullScreenRequests();
  final ValueNotifier<double> _toastLift = ValueNotifier<double>(0);
  final FocusNode _frameFocus = FocusNode(
    debugLabel: 'AppFrame',
    canRequestFocus: false,
    skipTraversal: true,
  );
  bool _collapsed = false;

  @override
  void initState() {
    super.initState();
    _restoreCollapsed();
  }

  Future<void> _restoreCollapsed() async {
    final collapsed = await widget.sideBarStore.readCollapsed();
    if (mounted && collapsed != _collapsed) {
      setState(() => _collapsed = collapsed);
    }
  }

  void _toggleCollapsed() {
    setState(() => _collapsed = !_collapsed);
    widget.sideBarStore.saveCollapsed(_collapsed);
  }

  @override
  void dispose() {
    _fullScreen.dispose();
    _toastLift.dispose();
    _frameFocus.dispose();
    super.dispose();
  }

  /// Tab and Shift+Tab as usual; but a page with nothing to stop on (its
  /// route holds the focus and has no focusable part) would keep the keyboard
  /// there, so the focus goes on to the frame's first (or last) stop.
  void _moveFocus({required bool forward}) {
    final node = FocusManager.instance.primaryFocus;
    if (node == null) return;
    if (node is! FocusScopeNode || node.traversalDescendants.isNotEmpty) {
      forward ? node.nextFocus() : node.previousFocus();
      return;
    }
    final stops = _frameFocus.traversalDescendants
        .where((stop) => stop.canRequestFocus && stop is! FocusScopeNode)
        .toList();
    if (stops.isEmpty) return;
    (forward ? stops.first : stops.last).requestFocus();
  }

  AppFrameWorld get _world =>
      AppFrameDestinations.worldFor(widget.location) ??
      AppFrameDestinations.worlds.first;

  void _selectWorld(AppFrameWorld world) {
    if (world.world == _world.world) {
      widget.onReselect();
    } else {
      widget.onWorld(world);
    }
  }

  void _selectTab(AppFrameTab tab) {
    final world = _world;
    final current = world.tabFor(widget.location);
    if (current == tab) {
      widget.onReselect();
      return;
    }
    if (current != null) {
      AppFrameTabMotion.forward =
          world.tabs.indexOf(tab) >= world.tabs.indexOf(current);
    }
    widget.onTab(tab);
  }

  void _openMore(BuildContext context) {
    final copy = FoundationLocalizations.of(context);
    final strings = resolveTodayStrings(context);
    showAppBottomSheet<void>(
      context: context,
      builder: (sheet) {
        final colors = AppColors.of(sheet);
        return AppSheetPanel(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: AppSheetHandle()),
                  const SizedBox(height: AppSpacing.s3),
                  Text(
                    copy.dashboardMore,
                    style: AppTypography.role(
                      AppTextRole.heading,
                      colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s3),
                  _MoreRow(
                    key: kFramePreferencesKey,
                    icon: AppIcons.preferences,
                    label: strings.preferences,
                    onTap: () {
                      Navigator.of(sheet).pop();
                      widget.onPreferences();
                    },
                  ),
                  _MoreRow(
                    icon: AppIcons.wellbeing,
                    label: copy.frameWellbeingLater,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _withPageHost(BuildContext context, Widget child) =>
      widget.pageHost?.call(context, child) ?? child;

  @override
  Widget build(BuildContext context) {
    final copy = FoundationLocalizations.of(context);
    final world = _world;
    final atHome = widget.location == kFoundationRootRoute;
    final frame = AppToastLift(
      lift: _toastLift,
      child: AppFullScreenScope(
        requests: _fullScreen,
        child: PopScope(
          // Device back never walks through visited pages: from any world it
          // returns to Home, and from Home it leaves the app.
          canPop: atHome,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) widget.onWorld(AppFrameDestinations.worlds.first);
          },
          // The navigation takes the current world's base too, so the whole
          // window changes with the world, not only the page.
          child: AppWorldTheme(
            world: world.world,
            child: _withPageHost(
              context,
              AppIntroHost(
                location: widget.location,
                store: widget.introStore,
                fullScreen: _fullScreen,
                child: ValueListenableBuilder<int>(
                  valueListenable: _fullScreen,
                  builder: (context, fullScreen, _) => LayoutBuilder(
                    builder: (context, constraints) {
                      final showOverlay =
                          widget.focusOverlay != null &&
                          widget.location != kFocusRoute &&
                          fullScreen == 0;
                      if (!showOverlay && _toastLift.value != 0) {
                        SchedulerBinding.instance.addPostFrameCallback(
                          (_) => _toastLift.value = 0,
                        );
                      }
                      final overlayInset =
                          constraints.maxWidth < AppLayout.railBreakpoint
                          ? AppSpacing.s4
                          : AppSpacing.s6;
                      final page = _PageArea(
                        world: world,
                        location: widget.location,
                        atmosphere: fullScreen == 0,
                        showHeader:
                            fullScreen == 0 &&
                            (AppLayout.navigationFor(constraints.maxWidth) !=
                                    AppNavigationLayout.sideBar ||
                                _collapsed),
                        onTab: _selectTab,
                        focusOverlay: showOverlay ? widget.focusOverlay : null,
                        overlayInset: overlayInset,
                        toastLift: _toastLift,
                        child: widget.child,
                      );
                      if (fullScreen > 0) return page;
                      return switch (AppLayout.navigationFor(
                        constraints.maxWidth,
                      )) {
                        AppNavigationLayout.bottomBar => Scaffold(
                          body: page,
                          bottomNavigationBar: AppBottomBar(
                            key: kFrameBottomBarKey,
                            selectedIndex: AppFrameDestinations.worlds.indexOf(
                              world,
                            ),
                            items: [
                              for (final entry in AppFrameDestinations.worlds)
                                _worldItem(copy, entry),
                              AppNavItem(
                                key: kFrameMoreKey,
                                label: copy.dashboardMore,
                                icon: AppIcons.more,
                                world: AppWorld.home,
                                onTap: () => _openMore(context),
                              ),
                            ],
                          ),
                        ),
                        AppNavigationLayout.rail => Row(
                          children: [
                            AppNavRail(
                              key: kFrameRailKey,
                              selectedIndex: AppFrameDestinations.worlds
                                  .indexOf(world),
                              items: [
                                for (final entry in AppFrameDestinations.worlds)
                                  _worldItem(copy, entry),
                              ],
                              trailing: [
                                AppNavItem(
                                  key: kFrameMoreKey,
                                  label: copy.dashboardMore,
                                  icon: AppIcons.more,
                                  world: AppWorld.home,
                                  onTap: () => _openMore(context),
                                ),
                              ],
                            ),
                            Expanded(child: page),
                          ],
                        ),
                        AppNavigationLayout.sideBar => Row(
                          children: [
                            FocusTraversalGroup(
                              child: _sideBar(context, copy, world),
                            ),
                            Expanded(child: FocusTraversalGroup(child: page)),
                          ],
                        ),
                      };
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Actions(
      actions: <Type, Action<Intent>>{
        NextFocusIntent: CallbackAction<NextFocusIntent>(
          onInvoke: (_) => _moveFocus(forward: true),
        ),
        PreviousFocusIntent: CallbackAction<PreviousFocusIntent>(
          onInvoke: (_) => _moveFocus(forward: false),
        ),
      },
      child: Focus(focusNode: _frameFocus, child: frame),
    );
  }

  AppNavItem _worldItem(FoundationLocalizations copy, AppFrameWorld entry) =>
      AppNavItem(
        key: entry.slotKey,
        label: entry.name(copy),
        icon: AppIcons.world(entry.world),
        world: entry.world,
        soonLabel: entry.soon ? copy.dashboardComingSoon : null,
        onTap: () => _selectWorld(entry),
      );

  Widget _sideBar(
    BuildContext context,
    FoundationLocalizations copy,
    AppFrameWorld active,
  ) {
    final strings = resolveTodayStrings(context);
    final points = widget.points;
    final entries = <AppSideBarEntry>[];
    for (final entry in AppFrameDestinations.worlds) {
      if (entry.tabs.isEmpty && !entry.soon) {
        entries.add(
          AppSideBarItem(
            selected: entry == active,
            item: _worldItem(copy, entry),
          ),
        );
        continue;
      }
      entries.add(
        AppSideBarGroup(
          key: entry.groupKey,
          world: entry.world,
          label: entry.name(copy),
          soonLabel: entry.soon ? copy.dashboardComingSoon : null,
          onTap: entry.soon ? () => _selectWorld(entry) : null,
        ),
      );
      for (final tab in entry.tabs) {
        entries.add(
          AppSideBarItem(
            indented: true,
            selected: widget.location == tab.route,
            item: AppNavItem(
              key: tab.sideBarKey,
              label: tab.sideBarLabel(copy),
              icon: tab.icon,
              world: entry.world,
              soonLabel: tab.soon ? copy.dashboardComingSoon : null,
              onTap: () =>
                  entry == active ? _selectTab(tab) : widget.onTab(tab),
            ),
          ),
        );
      }
    }
    return AppSideBar(
      key: kFrameSideBarKey,
      collapseKey: kFrameCollapseKey,
      brandIcon: const SizedBox.square(
        dimension: AppSizes.touchTarget,
        child: Center(child: AppNamaaMark()),
      ),
      brandName: copy.appTitle,
      tagline: copy.dashboardSidebarTagline,
      entries: entries,
      collapsed: _collapsed,
      collapseLabel: copy.frameCollapse,
      expandLabel: copy.frameExpand,
      onToggleCollapsed: _toggleCollapsed,
      points: points == null
          ? null
          : AppSideBarPoints(
              full: '${AppFramePointsFormat.full(points)} XP',
              compact: AppFramePointsFormat.compact(points),
              label: copy.framePoints,
            ),
      footer: [
        AppSideBarItem(
          item: AppNavItem(
            key: kFramePreferencesKey,
            label: strings.preferences,
            icon: AppIcons.preferences,
            world: AppWorld.home,
            onTap: widget.onPreferences,
          ),
        ),
      ],
    );
  }
}

/// How the side bar writes the total points: Latin digits with a thousands
/// separator, and a short form for the collapsed bar.
abstract final class AppFramePointsFormat {
  static String full(int points) {
    final digits = points.abs().toString();
    final grouped = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) grouped.write(',');
      grouped.write(digits[i]);
    }
    return '${points < 0 ? '-' : ''}$grouped';
  }

  static String compact(int points) {
    if (points.abs() < 1000) return '$points';
    final thousands = points / 1000;
    final text = thousands.abs() >= 100
        ? thousands.round().toString()
        : thousands.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
    return '${text}k';
  }
}

class _PageArea extends StatelessWidget {
  const _PageArea({
    required this.world,
    required this.location,
    required this.showHeader,
    required this.atmosphere,
    required this.onTab,
    required this.overlayInset,
    required this.toastLift,
    required this.child,
    this.focusOverlay,
  });

  final AppFrameWorld world;
  final String location;
  final bool showHeader;

  /// The world's light and symbols show behind the header and the page top.
  final bool atmosphere;
  final void Function(AppFrameTab tab) onTab;
  final double overlayInset;

  /// Told how much room the floating overlay takes, so toasts rise above it.
  final ValueNotifier<double> toastLift;
  final WidgetBuilder? focusOverlay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final copy = FoundationLocalizations.of(context);
    final colors = AppColors.of(context);
    final header = showHeader && world.world != AppWorld.home;
    final tabs = world.tabs;
    final selected = tabs.indexWhere((tab) => tab.route == location);
    // The pattern reaches the header and tabs, then a little below them, so it
    // is gone before the page's content.
    final top = MediaQuery.paddingOf(context).top;
    final headerBlock =
        top +
        AppLayout.worldHeaderHeight +
        (header && tabs.isNotEmpty ? AppLayout.worldTabsHeight : 0);
    final fade = headerBlock + colors.atmosphere.fadeBelowHeader;
    return Material(
      color: colors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (atmosphere)
            Positioned.fill(
              child: AppWorldAtmosphere(fade: fade, scene: header),
            ),
          Column(
            children: [
              if (header) ...[
                SafeArea(
                  bottom: false,
                  child: AppWorldHeader(
                    key: kFrameWorldHeaderKey,
                    worldName: world.name(copy),
                  ),
                ),
                if (tabs.isNotEmpty)
                  AppWorldTabs(
                    selectedIndex: selected,
                    onSelected: (index) => onTab(tabs[index]),
                    tabs: [
                      for (final tab in tabs)
                        AppWorldTab(
                          key: tab.key,
                          label: tab.tabLabel(copy),
                          soonLabel: tab.soon ? copy.dashboardComingSoon : null,
                        ),
                    ],
                  ),
              ],
              Expanded(
                child: _buildBody(
                  context,
                  header
                      ? MediaQuery.removePadding(
                          context: context,
                          removeTop: true,
                          child: child,
                        )
                      // With no header the page itself keeps below the status
                      // bar, while the atmosphere still runs behind it.
                      : atmosphere
                      ? SafeArea(
                          bottom: false,
                          left: false,
                          right: false,
                          child: child,
                        )
                      : child,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, Widget pageChild) {
    final overlay = focusOverlay;
    if (overlay == null) return pageChild;
    return CustomMultiChildLayout(
      delegate: _PageAreaLayoutDelegate(
        inset: overlayInset,
        lift: toastLift,
        safeBottom: MediaQuery.paddingOf(context).bottom,
        textDirection: Directionality.of(context),
      ),
      children: [
        LayoutId(id: _PageAreaSlot.page, child: pageChild),
        LayoutId(id: _PageAreaSlot.overlay, child: overlay(context)),
      ],
    );
  }
}

enum _PageAreaSlot { page, overlay }

class _PageAreaLayoutDelegate extends MultiChildLayoutDelegate {
  _PageAreaLayoutDelegate({
    required this.inset,
    required this.lift,
    required this.safeBottom,
    required this.textDirection,
  });

  final double inset;
  final ValueNotifier<double> lift;
  final double safeBottom;
  final TextDirection textDirection;

  @override
  void performLayout(Size size) {
    final overlaySize = layoutChild(
      _PageAreaSlot.overlay,
      BoxConstraints.loose(size),
    );
    final visible = overlaySize.width > 0 && overlaySize.height > 0;
    final bottomPadding = visible ? overlaySize.height + inset : 0.0;
    if (lift.value != bottomPadding) {
      SchedulerBinding.instance.addPostFrameCallback(
        (_) => lift.value = bottomPadding,
      );
    }
    final pageHeight = (size.height - bottomPadding).clamp(0.0, size.height);
    layoutChild(
      _PageAreaSlot.page,
      BoxConstraints.tightFor(width: size.width, height: pageHeight),
    );
    positionChild(_PageAreaSlot.page, Offset.zero);
    if (visible) {
      final dx = textDirection == TextDirection.rtl
          ? inset
          : (size.width - inset - overlaySize.width).clamp(0.0, size.width);
      final dy = (size.height - safeBottom - inset - overlaySize.height).clamp(
        0.0,
        size.height,
      );
      positionChild(_PageAreaSlot.overlay, Offset(dx, dy));
    } else {
      positionChild(_PageAreaSlot.overlay, Offset.zero);
    }
  }

  @override
  bool shouldRelayout(covariant _PageAreaLayoutDelegate oldDelegate) =>
      oldDelegate.inset != inset ||
      oldDelegate.safeBottom != safeBottom ||
      oldDelegate.textDirection != textDirection;
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onTap != null;
    final color = enabled ? colors.textPrimary : colors.textMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.mdAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
          child: Row(
            children: [
              Icon(icon, size: AppSizes.iconMd, color: color),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.role(AppTextRole.label, color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
