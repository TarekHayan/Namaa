import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/frame/app_frame_pages.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/widgets/app_world_cover.dart';

void main() {
  testWidgets('a soon page with no world header starts below the status bar', (
    tester,
  ) async {
    // Home has no header: on an iPhone the page itself keeps clear of the
    // clock and the notch.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 47);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.namaa,
        home: const Material(
          child: AppWorldSoonPage(
            worldName: 'Home',
            title: 'Soon',
            body: 'This section opens in a later version.',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.byType(AppWorldCover)).dy, greaterThan(47));
  });
}
