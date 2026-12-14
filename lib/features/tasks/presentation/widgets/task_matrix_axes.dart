import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_effects.dart';

/// The 2x2 grid of the matrix with its axes: «عاجل | غير عاجل» centered over
/// the columns and «مهم | غير مهم» turned upright at the inline-start, centered
/// on each row, each with a hairline. The first column is the urgent one and
/// the first row the important one, so the parts come in the order of
/// [EisenhowerQuadrant.values]. With [stretch] the two parts of a row are as
/// tall as the taller one (the phone's tiles); otherwise they keep their own
/// height and sit at the top (the wide cards). The labels only repeat what
/// each part already says, so they are hidden from screen readers.
class MatrixAxisGrid extends StatelessWidget {
  const MatrixAxisGrid({
    super.key,
    required this.l10n,
    required this.wide,
    required this.stretch,
    required this.part,
  });

  final TasksStrings l10n;

  /// The wide layout: wider tracks and a larger gap between the parts.
  final bool wide;
  final bool stretch;
  final Widget Function(EisenhowerQuadrant quadrant) part;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final style = AppTypography.role(AppTextRole.caption, colors.textSecondary);
    // The side track grows with the text so a turned label never overflows.
    final lineHeight = MediaQuery.textScalerOf(
      context,
    ).scale(AppTypography.fontSizeOf(AppTextRole.caption) * 1.4);
    final side = math.max(
      wide ? AppSizes.matrixAxisSideWide : AppSizes.matrixAxisSide,
      lineHeight,
    );
    final gap = wide ? AppSpacing.s4 : AppSizes.matrixGap;
    final quadrants = EisenhowerQuadrant.values;
    Widget row(
      EisenhowerQuadrant first,
      EisenhowerQuadrant second,
      String label,
    ) {
      final parts = Row(
        crossAxisAlignment: stretch
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.start,
        children: [
          Expanded(child: part(first)),
          SizedBox(width: gap),
          Expanded(child: part(second)),
        ],
      );
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(start: side + AppSpacing.s1),
            child: stretch ? IntrinsicHeight(child: parts) : parts,
          ),
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: side,
            child: ExcludeSemantics(
              child: Stack(
                children: [
                  Center(
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: style,
                      ),
                    ),
                  ),
                  const PositionedDirectional(
                    end: 0,
                    top: 0,
                    bottom: 0,
                    width: 1,
                    child: MatrixAxisLine(vertical: true),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: side + AppSpacing.s1),
            child: Stack(
              children: [
                Container(
                  constraints: BoxConstraints(
                    minHeight: wide
                        ? AppSizes.matrixAxisTopWide
                        : AppSizes.matrixAxisTop,
                  ),
                  padding: const EdgeInsets.only(bottom: AppSpacing.s1 + 1),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          l10n.tasksMatrixUrgent,
                          textAlign: TextAlign.center,
                          style: style,
                        ),
                      ),
                      SizedBox(width: gap),
                      Expanded(
                        child: Text(
                          l10n.tasksMatrixNotUrgent,
                          textAlign: TextAlign.center,
                          style: style,
                        ),
                      ),
                    ],
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 1,
                  child: MatrixAxisLine(vertical: false),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s1),
        row(quadrants[0], quadrants[1], l10n.tasksMatrixImportant),
        SizedBox(height: gap),
        row(quadrants[2], quadrants[3], l10n.tasksMatrixNotImportant),
      ],
    );
  }
}
