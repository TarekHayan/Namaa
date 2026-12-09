import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/widgets/app_toast.dart';

import '../../../support/shared_widget_harness.dart';

const Key _toast = Key('toast');

Widget _page({bool reduced = false}) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
    child: Builder(
      builder: (context) => TextButton(
        key: const Key('show'),
        onPressed: () => AppToast.of(context).show('Deleted', key: _toast),
        child: const Text('show'),
      ),
    ),
  ),
);

Future<void> _ms(WidgetTester tester, int ms) =>
    tester.pump(Duration(milliseconds: ms));

double _opacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(of: find.text('Deleted'), matching: find.byType(Opacity))
          .first,
    )
    .opacity;

double _rise(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .ancestor(of: find.text('Deleted'), matching: find.byType(Transform))
          .first,
    )
    .transform
    .getTranslation()
    .y;

void main() {
  testWidgets('the toast waits 120 ms, then rises 24 px and fades in, 200 ms', (
    tester,
  ) async {
    await pumpShared(tester, _page());
    await tester.tap(find.byKey(const Key('show')));
    await tester.pump();
    expect(find.byKey(_toast), findsOneWidget);
    expect(_opacity(tester), 0);
    await _ms(tester, 120);
    expect(_opacity(tester), 0);
    expect(_rise(tester), closeTo(AppMotion.toastRise, 0.01));
    await _ms(tester, 100);
    final half = AppMotion.standard.transform(0.5);
    expect(_opacity(tester), closeTo(half, 0.01));
    expect(_rise(tester), closeTo(AppMotion.toastRise * (1 - half), 0.1));
    await _ms(tester, 101);
    expect(_opacity(tester), 1);
    expect(_rise(tester), 0);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('with reduced motion the toast only fades, 100 ms', (
    tester,
  ) async {
    await pumpShared(tester, _page(reduced: true));
    await tester.tap(find.byKey(const Key('show')));
    await tester.pump();
    await _ms(tester, 50);
    expect(_opacity(tester), closeTo(0.5, 0.02));
    expect(_rise(tester), 0);
    await _ms(tester, 51);
    expect(_opacity(tester), 1);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });
}
