/// The map editor under test in the widget tests: the seeded site map, its
/// cubit and a `mount` that shows the editor screen.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/mind_maps_strings_adapter.dart';
import 'package:namma_project/features/mind_maps/application/map_project_port.dart';
import 'package:namma_project/features/mind_maps/application/map_reconciliation.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_cubit.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_state.dart';

import 'mind_maps_widget_harness.dart';

/// The map editor under test: the seeded site map and its cubit.
final class EditorFixture {
  EditorFixture(this.tasks) : harness = MindMapsHarness(tasks: tasks);

  final FakeMapTasks tasks;
  final MindMapsHarness harness;
  SiteMap? _site;

  /// The seeded site map (created on first use, so a test can add to it
  /// before the editor is mounted).
  SiteMap get site => _site!;

  Future<void> seed() async => _site ??= await harness.seedSite();
  late MapEditorCubit cubit;

  /// Switches the map's automatic arrangement off once mounted, for tests of
  /// something that the arrangement would move (it is on for every map).
  bool keepPositions = false;

  MapEditorReady get state => cubit.state as MapEditorReady;

  Finder node(String id) => find.byKey(ValueKey('mind-map-canvas-node-$id'));

  Future<void> mount(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    Locale locale = const Locale('en'),
    double textScale = 1,
    VoidCallback? onBack,
    Future<bool> Function(String, String)? onSubmitMap,
    MapConflictReaderPort? conflicts,
    MapProjectPort? project,
    ValueChanged<String>? onOpenProject,
    bool returnsToProject = false,
  }) async {
    await seed();
    cubit = harness.editor(site.mapId, conflicts: conflicts, project: project);
    await pumpMapsApp(
      tester,
      MapEditorScreen(
        cubit: cubit,
        stringsResolver: resolveMindMapsStrings,
        onBack: onBack,
        onSubmitMap: onSubmitMap,
        onOpenProject: onOpenProject,
        returnsToProject: returnsToProject,
      ),
      size: size,
      locale: locale,
      textScale: textScale,
    );
    if (keepPositions) {
      await cubit.setAutoArrange(false);
      await tester.pumpAndSettle();
    }
  }
}

final class FakeConflicts implements MapConflictReaderPort {
  const FakeConflicts(this._stream);

  final Stream<List<MapConflictView>> _stream;

  @override
  Stream<List<MapConflictView>> watchConflicts(String ownerId, String mapId) =>
      _stream;
}
