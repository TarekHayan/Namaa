import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_staggered_entrance.dart';

const Key kMapLibraryGridKey = Key('mind_map_library_grid');
const Key kMapLibraryLoadingKey = Key('mind_map_library_loading');

/// How many columns the library has at a content [width]: one on a phone, two
/// from 720 px and three from 1100 px.
int mapLibraryColumns(double width) => width >= AppMapSizes.threeColumnsFrom
    ? 3
    : width >= AppMapSizes.twoColumnsFrom
    ? 2
    : 1;

/// The cards of the library in rows of [columns]. Each card is as tall as its
/// own content and a row is as tall as its tallest card.
class MapLibraryGrid extends StatelessWidget {
  const MapLibraryGrid({
    super.key,
    required this.cards,
    required this.columns,
    required this.padding,
  });

  final List<Widget> cards;
  final int columns;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final rows = (cards.length + columns - 1) ~/ columns;
    return AppEntranceScope(
      pageKey: 'mind-maps',
      child: ListView.separated(
        key: kMapLibraryGridKey,
        padding: padding,
        itemCount: rows,
        separatorBuilder: (_, _) => const SizedBox(height: AppMapSizes.gridGap),
        itemBuilder: (context, row) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var column = 0; column < columns; column++) ...[
              if (column > 0) const SizedBox(width: AppMapSizes.gridGap),
              Expanded(
                child: row * columns + column < cards.length
                    ? AppStaggeredEntrance(
                        index: row * columns + column,
                        child: cards[row * columns + column],
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ],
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
      padding: const EdgeInsets.all(AppSpacing.s4),
      child: Column(
        children: [
          bar(0.6, AppSizes.skeletonLine),
          const SizedBox(height: AppSpacing.s3),
          bar(0.9, AppSizes.skeletonLine),
          const SizedBox(height: AppSpacing.s2),
          bar(0.75, AppSizes.skeletonLine),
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
