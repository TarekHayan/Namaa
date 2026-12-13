import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';

import '../../../support/shared_widget_harness.dart';

void main() {
  group('AppProgressRing', () {
    testWidgets('defaults strokeCap to butt and accepts rounded cap', (
      tester,
    ) async {
      await pumpShared(
        tester,
        const Column(
          children: [
            AppProgressRing(
              key: Key('default_ring'),
              progress: 0.4,
              strokeWidth: 10,
              size: 120,
            ),
            AppProgressRing(
              key: Key('round_ring'),
              progress: 0.4,
              strokeWidth: 12,
              size: 220,
              strokeCap: StrokeCap.round,
            ),
          ],
        ),
      );

      final defaultRing = tester.widget<AppProgressRing>(
        find.byKey(const Key('default_ring')),
      );
      final roundRing = tester.widget<AppProgressRing>(
        find.byKey(const Key('round_ring')),
      );
      expect(defaultRing.strokeCap, StrokeCap.butt);
      expect(roundRing.strokeCap, StrokeCap.round);
    });
  });
}
