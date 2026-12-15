import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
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

/// The compact zoom group in a corner of the canvas: minus, live percent,
/// plus and fit. Wraps cleanly onto two rows on narrow 320 px screens.
class MapViewControls extends StatelessWidget {
  const MapViewControls({
    super.key,
    required this.strings,
    required this.wide,
    required this.zoom,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onFit,
    this.compactWrap = false,
  });

  final MindMapsStrings strings;
  final bool wide;
  final ValueListenable<double> zoom;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onFit;
  final bool compactWrap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final btnSize = wide ? AppMapSizes.toolSmall : AppMapSizes.tool;
    Widget button(Key key, IconData icon, String label, VoidCallback onTap) =>
        IconButton(
          key: key,
          tooltip: label,
          onPressed: onTap,
          constraints: BoxConstraints(minWidth: btnSize, minHeight: btnSize),
          icon: Icon(icon, size: AppSizes.iconSm, color: colors.textSecondary),
        );

    final fitButton = Semantics(
      button: true,
      label: strings.fit,
      excludeSemantics: true,
      onTap: onFit,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: kMindMapFitKey,
          onTap: onFit,
          borderRadius: AppRadii.mdAll,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: btnSize),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s2 + 2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    AppIcons.fullscreen,
                    size: AppSizes.iconSm,
                    color: colors.accentText,
                  ),
                  const SizedBox(width: AppSpacing.s1),
                  Flexible(
                    child: Text(
                      strings.fit,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.role(
                        AppTextRole.captionStrong,
                        colors.accentText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final percentReadout = ValueListenableBuilder<double>(
      valueListenable: zoom,
      builder: (context, scale, _) => Container(
        constraints: const BoxConstraints(
          minWidth: AppMapSizes.zoomPercentMinWidth,
        ),
        alignment: Alignment.center,
        child: Text(
          '${(scale * 100).round()}%',
          maxLines: 1,
          softWrap: false,
          textDirection: TextDirection.ltr,
          style: AppTypography.role(
            AppTextRole.captionStrong,
            colors.textSecondary,
          ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    );

    final content = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        button(kMindMapZoomOutKey, AppIcons.minus, strings.zoomOut, onZoomOut),
        percentReadout,
        button(kMindMapZoomInKey, AppIcons.add, strings.zoomIn, onZoomIn),
        fitButton,
      ],
    );

    final viewportWidth = MediaQuery.sizeOf(context).width;
    final largeText = MediaQuery.textScalerOf(context).scale(12) > 16;
    final maxWrapWidth = compactWrap
        ? math.min(
            viewportWidth - 2 * AppMapSizes.zoomPhoneStart,
            largeText ? 240.0 : AppMapSizes.zoomSmallWrapMaxWidth,
          )
        : double.infinity;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWrapWidth),
      child: Material(
        color: colors.surface.withValues(alpha: AppMapSizes.topBarAlpha),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppMapSizes.zoomGroupRadius),
          side: BorderSide(color: colors.borderStrong),
        ),
        elevation: 3,
        shadowColor: colors.raisedShadow.first.color,
        child: Padding(padding: const EdgeInsets.all(2), child: content),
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
      constraints: const BoxConstraints(maxWidth: AppMapSizes.quickAddWidth),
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
          // A narrow phone shrinks the placeholder map instead of cutting it.
          child: FittedBox(
            fit: BoxFit.scaleDown,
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
      ),
    );
  }
}

/// Shown when the map is deleted on another device or becomes unavailable.
class MapEditorGone extends StatelessWidget {
  const MapEditorGone({super.key, required this.strings, required this.onBack});

  final MindMapsStrings strings;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: kMindMapGoneKey,
    child: AppEmptyCard(
      icon: AppIcons.mindMaps,
      title: strings.notFound,
      body: '',
      actionLabel: strings.allMaps,
      actionKey: kMindMapGoneBackKey,
      onAction: onBack,
    ),
  );
}
