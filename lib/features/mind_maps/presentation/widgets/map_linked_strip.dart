import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';

const Key kMindMapLinkedStripKey = Key('mind_map_linked_strip');
const Key kMindMapLinkedStripOpenKey = Key('mind_map_linked_strip_open');

/// The compact floating strip under the editor top bar for a map linked to a
/// project, showing the project's name and an action to open it.
class MapLinkedStrip extends StatelessWidget {
  const MapLinkedStrip({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final direction = Directionality.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
      padding: const EdgeInsetsDirectional.only(start: AppSpacing.s3),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          colors.accentSoft,
          colors.surface.withValues(alpha: AppMapSizes.topBarAlpha),
        ),
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: colors.borderStrong),
        boxShadow: colors.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, limits) => Row(
          children: [
            Icon(
              AppIcons.project,
              size: AppSizes.iconMd,
              color: colors.accentText,
            ),
            const SizedBox(width: AppSpacing.s2),
            Expanded(
              child: Text(
                message,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: AppTypography.directionFor(message, direction),
                style: AppTypography.role(
                  AppTextRole.labelStrong,
                  colors.textPrimary,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null)
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: limits.maxWidth / 2),
                child: Semantics(
                  button: true,
                  label: actionLabel,
                  excludeSemantics: true,
                  onTap: onAction,
                  child: InkWell(
                    key: kMindMapLinkedStripOpenKey,
                    onTap: onAction,
                    borderRadius: AppRadii.mdAll,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSizes.touchTarget,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s3,
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            actionLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.role(
                              AppTextRole.labelStrong,
                              colors.accentText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
