import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';

import '../mind_maps_strings.dart';

const Key kMapLibraryEmptyKey = Key('mind_map_empty_library');
const Key kMapLibraryEmptyCreateKey = Key('mind_map_empty_create');
const Key kMapLibraryEmptySearchKey = Key('mind_map_empty_search');
const Key kMapLibraryClearSearchKey = Key('mind_map_clear_search');

/// The first-use state: the Achieve motif, a line about maps and «خريطة جديدة».
class MapLibraryEmpty extends StatelessWidget {
  const MapLibraryEmpty({
    super.key,
    required this.strings,
    required this.onCreate,
  });

  final MindMapsStrings strings;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: kMapLibraryEmptyKey,
    child: AppEmptyCard(
      motif: true,
      icon: AppIcons.mindMaps,
      title: strings.emptyLibrary,
      body: strings.emptyLibraryHint,
      actionLabel: strings.create,
      actionKey: kMapLibraryEmptyCreateKey,
      onAction: onCreate,
    ),
  );
}

/// The state of a search that matches nothing, with «مسح البحث».
class MapLibraryNoResult extends StatelessWidget {
  const MapLibraryNoResult({
    super.key,
    required this.strings,
    required this.query,
    required this.onClear,
  });

  final MindMapsStrings strings;
  final String query;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: kMapLibraryEmptySearchKey,
    child: AppEmptyCard(
      icon: AppIcons.search,
      title: strings.emptySearch(query.trim()),
      body: strings.emptySearchHint,
      actionLabel: strings.clearSearch,
      actionKey: kMapLibraryClearSearchKey,
      onAction: onClear,
    ),
  );
}
