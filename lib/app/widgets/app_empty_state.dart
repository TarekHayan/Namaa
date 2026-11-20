import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_icon_badge.dart';
import 'app_world_motif.dart';

/// A centered empty state: a round icon badge, an optional title, an optional
/// body and an optional action. Callers pass the translated text and the
/// action widget (usually an `AppButton`).
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    this.title,
    this.body,
    this.action,
    this.badgeSize = defaultBadgeSize,
    this.iconSize = defaultIconSize,
    this.tone = AppBadgeTone.accent,
  });

  /// The badge and icon sizes when the caller does not choose.
  static const double defaultBadgeSize = 88;
  static const double defaultIconSize = 40;

  final IconData icon;
  final String? title;
  final String? body;
  final Widget? action;
  final double badgeSize;
  final double iconSize;
  final AppBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final parts = <Widget>[
      AppIconBadge(icon: icon, size: badgeSize, iconSize: iconSize, tone: tone),
      if (title != null)
        Text(
          title!,
          textAlign: TextAlign.center,
          style: AppTypography.role(AppTextRole.heading, colors.textPrimary),
        ),
      if (body != null)
        Text(
          body!,
          textAlign: TextAlign.center,
          style: AppTypography.role(AppTextRole.body, colors.textSecondary),
        ),
      ?action,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
      child: Column(
        children: [
          for (var i = 0; i < parts.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            parts[i],
          ],
        ],
      ),
    );
  }
}

/// An empty list in a card: a badge, a title, an optional body and an optional
/// action. With [motif] it is the full first-use state with the world's
/// pattern behind it; without, the quieter state of an empty filter. The
/// action is the primary button with [motif] or [primaryAction], and carries
/// [actionIcon] when given.
class AppEmptyCard extends StatelessWidget {
  const AppEmptyCard({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
    this.actionKey,
    this.actionIcon,
    this.motif = false,
    this.primaryAction = false,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;
  final IconData? actionIcon;
  final bool motif;
  final bool primaryAction;

  @override
  Widget build(BuildContext context) {
    final action = actionLabel == null || onAction == null
        ? null
        : AppButton(
            key: actionKey,
            label: actionLabel!,
            onPressed: onAction,
            look: AppButtonLook.refined,
            icon: actionIcon,
            variant: motif || primaryAction
                ? AppButtonVariant.primary
                : AppButtonVariant.secondary,
          );
    return AppCard(
      radius: AppRadii.xl,
      child: ClipRRect(
        borderRadius: AppRadii.xlAll,
        child: Stack(
          children: [
            if (motif) const Positioned.fill(child: AppWorldMotif()),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.s4,
                vertical: motif ? AppSpacing.s8 : AppSpacing.s4,
              ),
              child: SizedBox(
                width: double.infinity,
                child: AppEmptyState(
                  icon: icon,
                  title: title,
                  body: body,
                  action: action,
                  badgeSize: motif
                      ? AppEmptyState.defaultBadgeSize
                      : AppSizes.worldTileLg + AppSpacing.s2,
                  iconSize: motif
                      ? AppEmptyState.defaultIconSize
                      : AppSizes.iconLg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
