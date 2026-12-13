import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_card.dart';

import '../../application/focus_session_repository.dart';
import '../focus_strings.dart';

const Key kFocusStatsKey = Key('focus_stats');

/// Three all-time Focus totals (completed sessions, focus minutes, and Focus
/// XP) laid out in a row on normal widths and stacked vertically into
/// value/label rows below [AppLayout.focusScaledCompactWidth] at 200% text.
class FocusStats extends StatelessWidget {
  const FocusStats({super.key, required this.totals, required this.strings});

  final FocusTotals totals;
  final FocusStrings strings;

  @override
  Widget build(BuildContext context) {
    final items = [
      (value: '${totals.sessions}', label: strings.statsSessions),
      (value: '${totals.minutes}', label: strings.statsMinutes),
      (value: '${totals.xp}', label: strings.statsXp),
    ];
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) >= 2 &&
        MediaQuery.sizeOf(context).width < AppLayout.focusScaledCompactWidth;

    return Semantics(
      key: kFocusStatsKey,
      container: true,
      explicitChildNodes: true,
      label: strings.statsLabel,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackTiles =
              stacked ||
              (MediaQuery.textScalerOf(context).scale(1) >= 2 &&
                  constraints.maxWidth < AppLayout.focusScaledCompactWidth);
          if (stackTiles) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.s2),
                  _StatTile(
                    value: items[i].value,
                    label: items[i].label,
                    stacked: true,
                  ),
                ],
              ],
            );
          }
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.s2),
                  Expanded(
                    child: _StatTile(
                      value: items[i].value,
                      label: items[i].label,
                      stacked: false,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.value,
    required this.label,
    required this.stacked,
  });

  final String value;
  final String label;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final valueStyle = AppTypography.role(
      AppTextRole.title,
      colors.accentText,
    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final labelStyle = AppTypography.role(
      AppTextRole.label,
      colors.textSecondary,
    );

    return MergeSemantics(
      child: AppCard(
        elevated: true,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.focusStatPaddingH,
          vertical: AppSpacing.s3,
        ),
        child: stacked
            ? Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(value, style: valueStyle),
                  const SizedBox(width: AppSpacing.s3),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.end,
                      style: labelStyle,
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: valueStyle),
                  const SizedBox(height: AppSizes.focusStatLineGap),
                  Text(label, style: labelStyle),
                ],
              ),
      ),
    );
  }
}
