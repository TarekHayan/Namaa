import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';

const Key kMindMapLinkedStripKey = Key('mind_map_linked_strip');
const Key kMindMapLinkedStripOpenKey = Key('mind_map_linked_strip_open');

/// The one-line strip under the top bar of a map a project holds: «مرتبطة
/// بمشروع» with the project's name, and a button that opens the project. The
/// name gives way (one line, an ellipsis) before the button does, so the strip
/// keeps its height at large text on a narrow phone.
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
        color: colors.accentSoft,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: colors.border),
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
              // Its own width, up to half the strip: the name gets the rest.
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
