import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_theme.dart';

/// The LTR and RTL matrix every shared widget test runs over. The app has one
/// theme with fixed colors, so direction is the only variant.
const List<(String, TextDirection)> kSharedMatrix = [
  ('ltr', TextDirection.ltr),
  ('rtl', TextDirection.rtl),
];

/// Pumps [child] in a Material app with the app's one theme and the given
/// text direction.
Future<void> pumpShared(
  WidgetTester tester,
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  Size size = const Size(400, 800),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      theme: AppTheme.namaa,
      builder: (context, app) =>
          Directionality(textDirection: direction, child: app!),
      home: Scaffold(body: SafeArea(child: child)),
    ),
  );
}
