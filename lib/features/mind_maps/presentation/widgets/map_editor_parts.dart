import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';

import '../mind_maps_strings.dart';

const Key kMindMapFitKey = Key('mind_map_fit');
const Key kMindMapZoomInKey = Key('mind_map_zoom_in');
const Key kMindMapZoomOutKey = Key('mind_map_zoom_out');
const Key kMindMapLinkHintKey = Key('mind_map_link_hint');
const Key kMindMapLinkCancelKey = Key('mind_map_link_cancel');
const Key kMindMapCentralHintKey = Key('mind_map_central_hint');
const Key kMindMapLoadingKey = Key('mind_map_loading');
const Key kMindMapGoneKey = Key('mind_map_gone');
const Key kMindMapGoneBackKey = Key('mind_map_gone_back');

/// The view controls in a corner of the canvas: zoom in, zoom out and fit on
/// wide screens, only «احتواء الخريطة» on a phone.
class MapViewControls extends StatelessWidget {
  const MapViewControls({
    super.key,
    required this.strings,
    required this.wide,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onFit,
  });

  final MindMapsStrings strings;
  final bool wide;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onFit;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Widget button(Key key, IconData icon, String label, VoidCallback onTap) =>
        IconButton(
          key: key,
          tooltip: label,
          onPressed: onTap,
          constraints: const BoxConstraints(
            minWidth: AppMapSizes.tool,
            minHeight: AppMapSizes.tool,
          ),
          icon: Icon(icon, size: AppSizes.iconMd, color: colors.textPrimary),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: colors.border),
        boxShadow: colors.raisedShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (wide) ...[
            button(kMindMapZoomInKey, AppIcons.add, strings.zoomIn, onZoomIn),
            button(
              kMindMapZoomOutKey,
              AppIcons.minus,
              strings.zoomOut,
              onZoomOut,
            ),
          ],
          button(kMindMapFitKey, AppIcons.target, strings.fit, onFit),
        ],
      ),
    );
  }
}

/// The bar at the top of the canvas while a visual link is being made.
class MapLinkHint extends StatelessWidget {
  const MapLinkHint({
    super.key,
    required this.strings,
    required this.title,
    required this.onCancel,
  });

  final MindMapsStrings strings;
  final String title;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: kMindMapLinkHintKey,
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.s3,
          end: AppSpacing.s2,
          top: AppSpacing.s2,
          bottom: AppSpacing.s2,
        ),
        decoration: BoxDecoration(
          color: colors.primary,
          borderRadius: AppRadii.lgAll,
          boxShadow: colors.raisedShadow,
        ),
        child: Row(
          children: [
            Icon(
              AppIcons.link,
              size: AppSizes.iconMd,
              color: colors.onAccentStrong,
            ),
            const SizedBox(width: AppSpacing.s3),
            Expanded(
              child: Text(
                strings.linkHint(title),
                style: AppTypography.role(
                  AppTextRole.labelStrong,
                  colors.onAccentStrong,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            AppButton(
              key: kMindMapLinkCancelKey,
              label: strings.cancel,
              look: AppButtonLook.refined,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.small,
              onPressed: onCancel,
            ),
          ],
        ),
      ),
    );
  }
}

/// The hint under the lone central idea.
class MapCentralHint extends StatelessWidget {
  const MapCentralHint({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      key: kMindMapCentralHintKey,
      constraints: const BoxConstraints(
        maxWidth: AppMapSizes.quickAddWidth + AppSpacing.s5,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s3,
        vertical: AppSpacing.s3,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: colors.border),
        boxShadow: colors.raisedShadow,
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTypography.role(AppTextRole.label, colors.textSecondary),
      ),
    );
  }
}

/// Idea-shaped bars while the map loads.
class MapEditorSkeleton extends StatelessWidget {
  const MapEditorSkeleton({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Widget block(double width, double height, double radius) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.surfaceTertiary,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    return Semantics(
      key: kMindMapLoadingKey,
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              block(
                AppMapSizes.centralKind.width / 2,
                AppMapSizes.centralKind.height,
                AppMapSizes.centralKind.radius,
              ),
              const SizedBox(width: AppSpacing.s10),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.s6),
                    block(
                      AppMapSizes.branchKind.width,
                      AppMapSizes.branchKind.height,
                      AppRadii.md,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «هذه الخريطة لم تعد متاحة.» with the way back to the library.
class MapEditorGone extends StatelessWidget {
  const MapEditorGone({super.key, required this.strings, required this.onBack});

  final MindMapsStrings strings;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Center(
    child: KeyedSubtree(
      key: kMindMapGoneKey,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s6),
        child: AppEmptyCard(
          icon: AppIcons.mindMaps,
          title: strings.notFound,
          actionLabel: strings.allMaps,
          actionKey: kMindMapGoneBackKey,
          primaryAction: true,
          onAction: onBack,
        ),
      ),
    ),
  );
}
