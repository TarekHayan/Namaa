import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_layout.dart';
import '../theme/app_motion.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import '../theme/app_world.dart';
import 'app_text_scale_clamp.dart';

/// The largest text scale the navigation labels grow to.
const double kAppNavigationLabelScaleMax = 1.2;

/// One navigation destination. It belongs to a [world]: when it is active it
/// takes that world's accent, whatever world the page around it is in.
@immutable
final class AppNavItem {
  const AppNavItem({
    required this.label,
    required this.icon,
    required this.world,
    this.onTap,
    this.key,
    this.soonLabel,
    this.tooltip,
  });

  final String label;
  final IconData icon;
  final AppWorld world;
  final VoidCallback? onTap;
  final Key? key;

  /// When set, the destination is a quiet "coming soon" one with this marker.
  final String? soonLabel;

  /// The tooltip; the label when null.
  final String? tooltip;

  bool get soon => soonLabel != null;
}

AppColors _colorsOf(BuildContext context, AppWorld world) =>
    AppColors.inWorld(context, world);

/// The phone bottom bar: equal slots, 72 px high. The active slot's icon sits
/// on its world's soft pill and its label turns bold in the world's accent.
/// A "coming soon" slot shows a small dot.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.items,
    required this.selectedIndex,
  });

  final List<AppNavItem> items;

  /// The active slot, or -1 for none.
  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.navigationBackground,
      shape: Border(top: BorderSide(color: colors.border)),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AppLayout.bottomBarHeight,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavSlot(item: items[i], selected: i == selectedIndex),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The rail of middle widths: the slots stacked, 72 px wide, with tooltips.
class AppNavRail extends StatelessWidget {
  const AppNavRail({
    super.key,
    required this.items,
    required this.selectedIndex,
    this.trailing = const [],
  });

  final List<AppNavItem> items;
  final int selectedIndex;
  final List<AppNavItem> trailing;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.navigationBackground,
      shape: BorderDirectional(end: BorderSide(color: colors.border)),
      child: SafeArea(
        right: false,
        left: false,
        child: SizedBox(
          width: AppLayout.railWidth,
          // A short window (a phone in landscape) scrolls the slots instead of
          // overflowing; a tall one keeps the trailing slots at the bottom.
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      const SizedBox(height: AppSpacing.s3),
                      for (var i = 0; i < items.length; i++)
                        SizedBox(
                          height: AppLayout.bottomBarHeight,
                          child: _NavSlot(
                            item: items[i],
                            selected: i == selectedIndex,
                          ),
                        ),
                      const Spacer(),
                      for (final item in trailing)
                        SizedBox(
                          height: AppLayout.bottomBarHeight,
                          child: _NavSlot(item: item, selected: false),
                        ),
                      const SizedBox(height: AppSpacing.s3),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({required this.item, required this.selected});

  final AppNavItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final base = AppColors.of(context);
    final world = _colorsOf(context, item.world);
    final reduced = AppMotion.reduced(context);
    final color = selected ? world.accentText : base.textSecondary;
    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      excludeSemantics: true,
      child: Tooltip(
        message: item.tooltip ?? item.label,
        child: InkWell(
          key: item.key,
          onTap: item.onTap,
          borderRadius: AppRadii.mdAll,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: AppSizes.navPillWidth,
                height: AppSizes.navPillHeight,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // The pill grows from the icon's centre.
                    AnimatedContainer(
                      duration: reduced ? Duration.zero : AppMotion.navPill,
                      curve: AppMotion.standard,
                      width: selected ? AppSizes.navPillWidth : 0,
                      height: AppSizes.navPillHeight,
                      decoration: BoxDecoration(
                        color: world.accentSoft,
                        borderRadius: AppRadii.fullAll,
                      ),
                    ),
                    Icon(item.icon, size: AppSizes.icon, color: color),
                    if (item.soon)
                      PositionedDirectional(
                        top: AppSpacing.s1,
                        end: AppSpacing.s4,
                        child: Container(
                          width: AppSizes.soonDot,
                          height: AppSizes.soonDot,
                          decoration: BoxDecoration(
                            color: base.textMuted,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s1),
              AppTextScaleClamp(
                max: kAppNavigationLabelScaleMax,
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.role(AppTextRole.caption, color)
                      .copyWith(
                        fontWeight: selected
                            ? AppTypography.role(
                                AppTextRole.labelStrong,
                                color,
                              ).fontWeight
                            : null,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One row of the side bar.
@immutable
sealed class AppSideBarEntry {
  const AppSideBarEntry();
}

/// A world's group header: its icon on a world-colored tile and its name.
/// Collapsed, it becomes a short line in the world's accent.
final class AppSideBarGroup extends AppSideBarEntry {
  const AppSideBarGroup({
    required this.world,
    required this.label,
    this.soonLabel,
    this.onTap,
    this.key,
  });

  final AppWorld world;
  final String label;
  final String? soonLabel;
  final VoidCallback? onTap;
  final Key? key;
}

/// A destination row; [indented] under a group header.
final class AppSideBarItem extends AppSideBarEntry {
  const AppSideBarItem({
    required this.item,
    this.selected = false,
    this.indented = false,
  });

  final AppNavItem item;
  final bool selected;
  final bool indented;
}

/// The desktop side bar: the brand with the collapse control, the entries,
/// and at the bottom the total points and the [footer] entries. Expanded it
/// is 280 px; collapsed it is the 72 px rail with icons and tooltips, the
/// group headers become short world-colored lines and the points a compact
/// badge.
class AppSideBar extends StatelessWidget {
  const AppSideBar({
    super.key,
    required this.brandIcon,
    required this.brandName,
    required this.tagline,
    required this.entries,
    required this.collapsed,
    required this.collapseLabel,
    required this.expandLabel,
    required this.onToggleCollapsed,
    this.footer = const [],
    this.points,
    this.collapseKey,
  });

  final Widget brandIcon;
  final String brandName;
  final String tagline;
  final List<AppSideBarEntry> entries;
  final List<AppSideBarItem> footer;
  final bool collapsed;
  final String collapseLabel;
  final String expandLabel;
  final VoidCallback onToggleCollapsed;
  final Key? collapseKey;

  /// The total points, when known.
  final AppSideBarPoints? points;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduced = AppMotion.reduced(context);
    final toggle = IconButton(
      key: collapseKey,
      tooltip: collapsed ? expandLabel : collapseLabel,
      onPressed: onToggleCollapsed,
      icon: Icon(
        collapsed ? AppIcons.sideBarExpand : AppIcons.sideBarCollapse,
        size: AppSizes.iconMd,
      ),
    );
    return AnimatedContainer(
      duration: reduced ? Duration.zero : AppMotion.sideBarCollapse,
      curve: AppMotion.standard,
      width: collapsed ? AppLayout.railWidth : AppLayout.sideBarWidth,
      child: Material(
        color: colors.navigationBackground,
        shape: BorderDirectional(end: BorderSide(color: colors.border)),
        clipBehavior: Clip.hardEdge,
        child: SafeArea(
          right: false,
          left: false,
          child: OverflowBox(
            alignment: AlignmentDirectional.topStart,
            minWidth: 0,
            maxWidth: collapsed ? AppLayout.railWidth : AppLayout.sideBarWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (collapsed)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.s3,
                    ),
                    child: Center(child: toggle),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.s4),
                    child: Row(
                      children: [
                        brandIcon,
                        const SizedBox(width: AppSpacing.s3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                brandName,
                                style: AppTypography.role(
                                  AppTextRole.heading,
                                  colors.textPrimary,
                                ),
                              ),
                              Text(
                                tagline,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.role(
                                  AppTextRole.caption,
                                  colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        toggle,
                      ],
                    ),
                  ),
                Divider(height: 1, color: colors.border),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.all(
                      collapsed ? AppSpacing.s2 : AppSpacing.s3,
                    ),
                    children: [
                      for (final entry in entries)
                        switch (entry) {
                          AppSideBarGroup() => _SideBarGroupRow(
                            group: entry,
                            collapsed: collapsed,
                          ),
                          AppSideBarItem() => _SideBarItemRow(
                            entry: entry,
                            collapsed: collapsed,
                          ),
                        },
                    ],
                  ),
                ),
                Divider(height: 1, color: colors.border),
                Padding(
                  padding: EdgeInsets.all(
                    collapsed ? AppSpacing.s2 : AppSpacing.s3,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (points != null)
                        _PointsBadge(points: points!, collapsed: collapsed),
                      for (final entry in footer)
                        _SideBarItemRow(entry: entry, collapsed: collapsed),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The user's total points as the side bar shows them: [full] expanded (for
/// example «1,240 XP»), [compact] collapsed («1.2k»), and [label] for screen
/// readers.
@immutable
final class AppSideBarPoints {
  const AppSideBarPoints({
    required this.full,
    required this.compact,
    required this.label,
  });

  final String full;
  final String compact;
  final String label;
}

class _PointsBadge extends StatelessWidget {
  const _PointsBadge({required this.points, required this.collapsed});

  final AppSideBarPoints points;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Text(
      collapsed ? points.compact : points.full,
      maxLines: 1,
      style: AppTypography.role(AppTextRole.labelStrong, colors.accentText),
    );
    return Semantics(
      label: '${points.label}: ${points.full}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.s1),
        child: collapsed
            ? Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s2,
                    vertical: AppSpacing.s1,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: AppRadii.fullAll,
                  ),
                  child: text,
                ),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s3,
                  vertical: AppSpacing.s2,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      points.label,
                      style: AppTypography.role(
                        AppTextRole.caption,
                        colors.textSecondary,
                      ),
                    ),
                    text,
                  ],
                ),
              ),
      ),
    );
  }
}

class _SideBarGroupRow extends StatelessWidget {
  const _SideBarGroupRow({required this.group, required this.collapsed});

  final AppSideBarGroup group;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final base = AppColors.of(context);
    final colors = _colorsOf(context, group.world);
    if (collapsed) {
      return Padding(
        key: group.key,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
        child: Center(
          child: Tooltip(
            message: group.label,
            child: Container(
              width: AppSizes.groupLineWidth,
              height: AppSizes.tabIndicator,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: AppRadii.fullAll,
              ),
            ),
          ),
        ),
      );
    }
    final soon = group.soonLabel != null;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s4, bottom: AppSpacing.s1),
      child: InkWell(
        key: group.key,
        onTap: group.onTap,
        borderRadius: AppRadii.mdAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
            child: Row(
              children: [
                Container(
                  width: AppSizes.worldTileSm,
                  height: AppSizes.worldTileSm,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: AppRadii.smAll,
                  ),
                  child: Icon(
                    AppIcons.world(group.world),
                    size: AppSizes.iconSm,
                    color: colors.onAccentStrong,
                  ),
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Text(
                    group.label,
                    style: AppTypography.role(
                      AppTextRole.bodyStrong,
                      soon ? base.textSecondary : base.textPrimary,
                    ),
                  ),
                ),
                if (soon) AppSoonMarker(label: group.soonLabel!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SideBarItemRow extends StatelessWidget {
  const _SideBarItemRow({required this.entry, required this.collapsed});

  final AppSideBarItem entry;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final item = entry.item;
    final selected = entry.selected;
    final base = AppColors.of(context);
    final colors = _colorsOf(context, item.world);
    final motion = AppMotion.of(item.world);
    final reduced = AppMotion.reduced(context);
    final color = selected
        ? colors.accentText
        : item.soon
        ? base.textSecondary
        : base.textPrimary;
    final row = AnimatedContainer(
      duration: reduced ? Duration.zero : motion.duration,
      curve: motion.curve,
      constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
      padding: collapsed
          ? EdgeInsets.zero
          : EdgeInsetsDirectional.only(
              start: entry.indented ? AppSpacing.s5 : AppSpacing.s3,
              end: AppSpacing.s3,
            ),
      decoration: BoxDecoration(
        color: selected ? colors.accentSoft : Colors.transparent,
        borderRadius: AppRadii.mdAll,
      ),
      child: collapsed
          ? Center(
              child: Icon(item.icon, size: AppSizes.iconMd, color: color),
            )
          : Row(
              children: [
                Icon(item.icon, size: AppSizes.iconMd, color: color),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.role(
                      selected ? AppTextRole.labelStrong : AppTextRole.label,
                      color,
                    ),
                  ),
                ),
                if (item.soon) AppSoonMarker(label: item.soonLabel!),
              ],
            ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s1),
      child: Semantics(
        selected: selected,
        child: Tooltip(
          message: collapsed ? item.tooltip ?? item.label : '',
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: item.key,
              onTap: item.onTap,
              borderRadius: AppRadii.mdAll,
              child: row,
            ),
          ),
        ),
      ),
    );
  }
}

/// The small «قريبًا» marker on a destination that is not built yet.
class AppSoonMarker extends StatelessWidget {
  const AppSoonMarker({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s2,
        vertical: AppSpacing.s1 / 2,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: AppRadii.fullAll,
      ),
      child: Text(
        label,
        style: AppTypography.role(AppTextRole.caption, colors.textMuted),
      ),
    );
  }
}
