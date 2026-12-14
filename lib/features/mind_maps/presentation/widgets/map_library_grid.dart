import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/widgets/app_animated_rows.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_staggered_entrance.dart';

const Key kMapLibraryGridKey = Key('mind_map_library_grid');
const Key kMapLibraryLoadingKey = Key('mind_map_library_loading');

/// How many columns the library has at a content [width]: one on a phone, two
/// from 720 px and three from 1100 px.
int mapLibraryColumns(double width) => width >= AppMapSizes.fourColumnsFrom
    ? 4
    : width >= AppMapSizes.twoColumnsFrom
    ? 2
    : 1;

/// The cards of the library in rows of [columns]. Each card is as tall as its
/// own content and a row is as tall as its tallest card. A card the user adds
/// or deletes opens or closes its place; [scope] names what the grid shows
/// (the search), and a change of scope changes the cards without a motion.
class MapLibraryGrid extends StatelessWidget {
  const MapLibraryGrid({
    super.key,
    required this.cards,
    required this.columns,
    required this.padding,
    this.scope,
  });

  /// Each card carries a key that is the same for the same map.
  final List<Widget> cards;
  final int columns;
  final EdgeInsets padding;
  final Object? scope;

  @override
  Widget build(BuildContext context) {
    // Every card carries its own space below it, so the list ends one gap
    // earlier.
    final listPadding = padding.copyWith(
      bottom: math.max(0, padding.bottom - AppMapSizes.gridGap),
    );
    return AppEntranceScope(
      pageKey: 'mind-maps',
      child: AppAnimatedRows(
        scope: scope,
        items: [
          for (var i = 0; i < cards.length; i++)
            AppRowItem(
              id: cards[i].key!,
              child: AppStaggeredEntrance(index: i, child: cards[i]),
            ),
        ],
        builder: (context, entries) => ListView.builder(
          key: kMapLibraryGridKey,
          padding: listPadding,
          itemCount: (entries.length + columns - 1) ~/ columns,
          itemBuilder: (context, row) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var column = 0; column < columns; column++) ...[
                if (column > 0) const SizedBox(width: AppMapSizes.gridGap),
                Expanded(
                  child: row * columns + column < entries.length
                      ? entries[row * columns + column].build(
                          gap: AppMapSizes.gridGap,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Card-shaped bars while the maps load; [label] is what a screen reader hears.
class MapLibrarySkeleton extends StatelessWidget {
  const MapLibrarySkeleton({
    super.key,
    required this.label,
    required this.columns,
    required this.padding,
  });

  final String label;
  final int columns;
  final EdgeInsets padding;

  static const int _rows = 2;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Widget bar(double factor, double height) => FractionallySizedBox(
      widthFactor: factor,
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.surfaceTertiary,
          borderRadius: AppRadii.smAll,
        ),
      ),
    );
    Widget card() => AppCard(
      padding: const EdgeInsets.all(AppSpacing.s3),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: AppMapSizes.thumbAspect,
            child: Container(
              decoration: BoxDecoration(
                color: colors.surfaceTertiary,
                borderRadius: BorderRadius.circular(AppMapSizes.thumbRadius),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s3),
          bar(0.75, AppSizes.skeletonLine),
          const SizedBox(height: AppSpacing.s2),
          bar(0.55, AppSizes.skeletonLine),
          const SizedBox(height: AppSpacing.s3),
          bar(1, AppMapSizes.cardProgress),
        ],
      ),
    );
    return Semantics(
      key: kMapLibraryLoadingKey,
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: ListView(
          padding: padding,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var row = 0; row < _rows; row++) ...[
              if (row > 0) const SizedBox(height: AppMapSizes.gridGap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var column = 0; column < columns; column++) ...[
                    if (column > 0) const SizedBox(width: AppMapSizes.gridGap),
                    Expanded(child: card()),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
