import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/widgets/map_editor_parts.dart';

import '../../../support/mind_maps_widget_harness.dart';

void main() {
  for (final width in [320.0, 390.0]) {
    testWidgets('the loading placeholder fits a $width-wide phone', (
      tester,
    ) async {
      await pumpMapsApp(
        tester,
        const Scaffold(body: MapEditorSkeleton(label: 'Loading')),
        size: Size(width, 600),
        settle: false,
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byKey(kMindMapLoadingKey), findsOneWidget);
      expect(
        tester.getSize(find.byKey(kMindMapLoadingKey)).width,
        lessThanOrEqualTo(width),
      );
    });
  }
}
