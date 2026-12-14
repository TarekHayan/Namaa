import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import 'app_card.dart';
import 'app_ink_surface.dart';

/// One choice of an [AppSegmentedControl]. The [label] is translated by the
/// caller; the [key] goes on the segment so tests can find it.
class AppSegment {
  const AppSegment({required this.label, this.key});

  final String label;
  final Key? key;
}

/// A row (or column when [direction] is [Axis.vertical]) of equal choices in a
/// rounded tray, one selected: the page-level tab switch or a mode selector.
/// The selected segment gets the surface fill and an accent outline. Passing
/// null [onChanged] disables all segments. When [compact] is true, segments use
/// `AppTextRole.label` (14 px, weight 700 selected / 600 unselected) at 1.3 line
/// height, `AppRadii.md` corners, `accentText` when selected, and `cardShadow`.
class AppSegmentedControl extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.segments,
    required this.selectedIndex,
    required this.onChanged,
    this.direction = Axis.horizontal,
    this.semanticLabel,
    this.radioGroup = false,
    this.compact = false,
    this.segmentMinHeight,
  });

  final List<AppSegment> segments;
  final int selectedIndex;
  final ValueChanged<int>? onChanged;
  final Axis direction;
  final String? semanticLabel;
  final bool radioGroup;
  final bool compact;
  final double? segmentMinHeight;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final vertical = direction == Axis.vertical;
    final items = [
      for (var i = 0; i < segments.length; i++) ...[
        if (i > 0)
          SizedBox(
            width: vertical ? 0 : AppSpacing.s1,
            height: vertical ? AppSpacing.s1 : 0,
          ),
        _Segment(
          key: segments[i].key,
          label: segments[i].label,
          selected: i == selectedIndex,
          radioGroup: radioGroup,
          expand: !vertical,
          compact: compact,
          minHeight: segmentMinHeight,
          onTap: enabled ? () => onChanged!(i) : null,
        ),
      ],
    ];
    final card = AppCard(
      tone: AppCardTone.secondary,
      padding: const EdgeInsets.all(AppSpacing.s1),
      child: vertical
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: items,
            )
          : Row(children: items),
    );
    if (semanticLabel == null && !radioGroup) return card;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: semanticLabel,
      role: radioGroup ? SemanticsRole.radioGroup : SemanticsRole.none,
      child: card,
    );
  }
}

final class _Segment extends StatelessWidget {
  const _Segment({
    super.key,
    required this.label,
    required this.selected,
    required this.radioGroup,
    required this.expand,
    required this.compact,
    required this.minHeight,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool radioGroup;
  final bool expand;
  final bool compact;
  final double? minHeight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onTap != null;
    final textColor = !enabled
        ? colors.textMuted
        : selected
        ? (compact ? colors.accentText : colors.accentStrong)
        : colors.textSecondary;
    final labelStyle = compact
        ? AppTypography.role(AppTextRole.label, textColor).copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            height: AppTypography.compactLineHeight,
          )
        : AppTypography.role(AppTextRole.bodyStrong, textColor);
    final radius = compact ? AppRadii.md : AppRadii.lg;
    final surface = AppInkSurface(
      radius: radius,
      color: selected ? colors.surface : Colors.transparent,
      borderColor: selected
          ? (enabled ? colors.primary : colors.border)
          : Colors.transparent,
      minHeight: minHeight ?? AppSizes.touchTarget,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      onTap: onTap,
      child: Center(
        child: Text(label, textAlign: TextAlign.center, style: labelStyle),
      ),
    );
    final content = Semantics(
      button: true,
      inMutuallyExclusiveGroup: radioGroup,
      selected: selected,
      enabled: enabled,
      excludeSemantics: true,
      label: label,
      onTap: onTap,
      child: compact && selected
          ? DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                boxShadow: colors.cardShadow,
              ),
              child: surface,
            )
          : surface,
    );
    return expand ? Expanded(child: content) : content;
  }
}
