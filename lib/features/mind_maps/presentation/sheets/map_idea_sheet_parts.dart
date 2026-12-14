import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';

const Key kMindMapIdeaDerivedStatusKey = Key('mind_map_idea_derived_status');
const Key kMindMapParentPickerKey = Key('mind_map_parent_picker');
const Key kMindMapTaskStartKey = Key('mind_map_task_start');
const Key kMindMapTaskEndKey = Key('mind_map_task_end');
const Key kMindMapTaskConvertKey = Key('mind_map_task_convert');

/// One option of a [MapChoiceList].
final class MapChoice {
  const MapChoice({required this.id, required this.title, this.meta, this.key});

  final String id;
  final String title;
  final String? meta;
  final Key? key;
}

/// A single-choice list of rows with a round radio, in one bordered group.
class MapChoiceList extends StatelessWidget {
  const MapChoiceList({
    super.key,
    required this.choices,
    required this.selectedId,
    required this.onSelect,
  });

  final List<MapChoice> choices;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final direction = Directionality.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < choices.length; i++) ...[
            if (i > 0) Divider(height: 1, color: colors.border),
            Builder(
              builder: (context) {
                final choice = choices[i];
                final selected = choice.id == selectedId;
                return Semantics(
                  inMutuallyExclusiveGroup: true,
                  checked: selected,
                  button: true,
                  label: choice.title,
                  excludeSemantics: true,
                  onTap: () => onSelect(choice.id),
                  child: Material(
                    color: selected ? colors.accentSoft : Colors.transparent,
                    child: InkWell(
                      key: choice.key,
                      onTap: () => onSelect(choice.id),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: AppSizes.optionTile,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s3,
                            vertical: AppSpacing.s2,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: AppSizes.choiceRadio,
                                height: AppSizes.choiceRadio,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selected
                                        ? colors.primary
                                        : colors.textMuted,
                                    width: AppSizes.outline,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: selected
                                    ? Container(
                                        width: AppSizes.dotMd,
                                        height: AppSizes.dotMd,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: colors.primary,
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: AppSpacing.s3),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      choice.title,
                                      textDirection: AppTypography.directionFor(
                                        choice.title,
                                        direction,
                                      ),
                                      style: AppTypography.role(
                                        AppTextRole.bodyStrong,
                                        colors.textPrimary,
                                      ),
                                    ),
                                    if (choice.meta != null)
                                      Text(
                                        choice.meta!,
                                        style: AppTypography.role(
                                          AppTextRole.caption,
                                          colors.textSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// A side link of the idea: a dashed sample, the other idea's title and
/// «فصل الرابط».
class MapSideLinkRow extends StatelessWidget {
  const MapSideLinkRow({
    super.key,
    required this.title,
    required this.removeLabel,
    required this.onRemove,
    this.removeKey,
  });

  final String title;
  final String removeLabel;
  final VoidCallback onRemove;
  final Key? removeKey;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.s3,
        end: AppSpacing.s1,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: AppRadii.mdAll,
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: AppSizes.icon,
              height: AppSizes.dotSm,
              child: CustomPaint(
                painter: _DashSamplePainter(color: colors.textSecondary),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s3),
          Expanded(
            child: Text(
              title,
              textDirection: AppTypography.directionFor(
                title,
                Directionality.of(context),
              ),
              style: AppTypography.role(
                AppTextRole.labelStrong,
                colors.textPrimary,
              ),
            ),
          ),
          Flexible(
            child: TextButton(
              key: removeKey,
              onPressed: onRemove,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, AppSizes.touchTarget),
                foregroundColor: colors.textSecondary,
              ),
              child: Text(
                removeLabel,
                textAlign: TextAlign.center,
                style: AppTypography.role(
                  AppTextRole.captionStrong,
                  colors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashSamplePainter extends CustomPainter {
  const _DashSamplePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = AppMapSizes.sideLineWidth
      ..strokeCap = StrokeCap.round;
    for (
      var x = 0.0;
      x < size.width;
      x += AppMapSizes.sideDash + AppMapSizes.sideGap
    ) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(
          (x + AppMapSizes.sideDash).clamp(0, size.width),
          size.height / 2,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashSamplePainter old) => old.color != color;
}

/// The quiet note at the end of a chooser: nothing to choose.
class MapChooserMessage extends StatelessWidget {
  const MapChooserMessage({super.key, required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s4,
        vertical: AppSpacing.s8,
      ),
      child: Column(
        children: [
          if (icon != null)
            Icon(icon, size: AppSizes.iconLg, color: colors.textSecondary),
          const SizedBox(height: AppSpacing.s2),
          Semantics(
            liveRegion: true,
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: AppTypography.role(
                AppTextRole.bodyStrong,
                colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
