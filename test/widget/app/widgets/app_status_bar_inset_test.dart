import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/widgets/app_status_bar_inset.dart';

void main() {
  testWidgets('the app starts below the status bar and the pages see no top '
      'inset', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.reset);
    late EdgeInsets inner;
    const page = Key('page');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.namaa,
        builder: (context, child) => AppStatusBarInset(child: child!),
        home: Builder(
          builder: (context) {
            inner = MediaQuery.paddingOf(context);
            return const SizedBox.expand(key: page);
          },
        ),
      ),
    );

    expect(tester.getTopLeft(find.byKey(page)).dy, 47);
    expect(inner.top, 0);
    // The bottom stays with the navigation bar, which keeps clear of it.
    expect(inner.bottom, 34);
  });
}
