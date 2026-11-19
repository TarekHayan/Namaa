import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_layout.dart';
import '../theme/app_motion.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import '../theme/app_world_theme.dart';

/// The header of a world on phone and tablet: the world's icon tile and name,
/// with optional actions at the end. 56 px high.
class AppWorldHeader extends StatelessWidget {
  const AppWorldHeader({
    super.key,
    required this.worldName,
    this.actions = const [],
  });

  final String worldName;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox(
      height: AppLayout.worldHeaderHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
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
                AppIcons.world(AppWorldTheme.of(context)),
                size: AppSizes.iconSm,
                color: colors.onAccentStrong,
              ),
            ),
            const SizedBox(width: AppSpacing.s3),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  worldName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.role(
                    AppTextRole.heading,
                    colors.textPrimary,
                  ),
                ),
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}

/// One tab of a world's tab strip.
@immutable
final class AppWorldTab {
  const AppWorldTab({required this.label, this.key, this.icon, this.soonLabel});

  final String label;
  final Key? key;
  final IconData? icon;

  /// When set, the tab is a quiet "coming soon" tab with this marker.
  final String? soonLabel;
}

/// The tab strip under a world's header: the world's tools, the active one in
/// the world's accent with a 3 px indicator. It scrolls sideways when the
/// tools don't fit. 48 px high.
class AppWorldTabs extends StatelessWidget {
  const AppWorldTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<AppWorldTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final motion = AppMotion.of(AppWorldTheme.of(context));
    return Material(
      type: MaterialType.transparency,
      shape: Border(bottom: BorderSide(color: colors.border)),
      child: SizedBox(
        height: AppLayout.worldTabsHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
          itemCount: tabs.length,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s1),
          itemBuilder: (context, index) {
            final tab = tabs[index];
            final selected = index == selectedIndex;
            final soon = tab.soonLabel != null;
            final color = selected
                ? colors.accentText
                : soon
                ? colors.textMuted
                : colors.textSecondary;
            return Semantics(
              selected: selected,
              button: true,
              child: InkWell(
                key: tab.key,
                onTap: () => onSelected(index),
                borderRadius: AppRadii.mdAll,
                child: AnimatedContainer(
                  duration: motion.duration,
                  curve: motion.curve,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s3,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: selected ? colors.primary : Colors.transparent,
                        width: AppSizes.tabIndicator,
                      ),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (tab.icon != null) ...[
                        Icon(tab.icon, size: AppSizes.iconMd, color: color),
                        const SizedBox(width: AppSpacing.s2),
                      ],
                      Text(
                        tab.label,
                        style: AppTypography.role(
                          selected
                              ? AppTextRole.labelStrong
                              : AppTextRole.label,
                          color,
                        ),
                      ),
                      if (soon) ...[
                        const SizedBox(width: AppSpacing.s1),
                        Text(
                          tab.soonLabel!,
                          style: AppTypography.role(
                            AppTextRole.caption,
                            colors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
