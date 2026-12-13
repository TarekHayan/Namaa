import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/widgets/app_staggered_entrance.dart';

Widget _page({
  String pageKey = 'p',
  int count = 12,
  bool reduced = false,
  bool lazy = false,
  int shown = 12,
}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: AppEntranceScope(
      pageKey: pageKey,
      child: lazy
          ? ListView.builder(
              itemCount: count,
              itemExtent: 100,
              itemBuilder: (context, i) => AppStaggeredEntrance(
                index: i,
                child: SizedBox(height: 100, child: Text('row $i')),
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < shown; i++)
                  AppStaggeredEntrance(index: i, child: Text('row $i')),
              ],
            ),
    ),
  ),
);

double _opacity(WidgetTester tester, int i) {
  final finder = find.ancestor(
    of: find.text('row $i'),
    matching: find.byType(Opacity),
  );
  return finder.evaluate().isEmpty
      ? 1
      : tester.widget<Opacity>(finder.first).opacity;
}

double _dy(WidgetTester tester, int i) {
  final finder = find.ancestor(
    of: find.text('row $i'),
    matching: find.byType(Transform),
  );
  return finder.evaluate().isEmpty
      ? 0
      : tester.widget<Transform>(finder.first).transform.getTranslation().y;
}

void main() {
  setUp(AppEntranceScope.resetSession);

  test('the delay of item i is min(i, 8) x 28 ms', () {
    expect(AppStaggeredEntrance.delayOf(0), Duration.zero);
    expect(AppStaggeredEntrance.delayOf(3), const Duration(milliseconds: 84));
    expect(AppStaggeredEntrance.delayOf(8), const Duration(milliseconds: 224));
    expect(AppStaggeredEntrance.delayOf(30), const Duration(milliseconds: 224));
  });

  testWidgets('items enter one after another, capped, and settle', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    expect(_opacity(tester, 0), 0);
    expect(_opacity(tester, 8), 0);

    await tester.pump(const Duration(milliseconds: 80));
    expect(_opacity(tester, 0), greaterThan(0)); // started at 0 ms
    expect(_opacity(tester, 3), 0); // starts at 84 ms
    expect(_dy(tester, 0), inExclusiveRange(0, 8));
    expect(_opacity(tester, 8), 0);

    await tester.pump(const Duration(milliseconds: 150)); // 230 ms
    expect(_opacity(tester, 8), inExclusiveRange(0, 1));
    expect(_opacity(tester, 11), inExclusiveRange(0, 1)); // same start as 8

    await tester.pump(const Duration(milliseconds: 160)); // 390 ms
    for (var i = 0; i < 12; i++) {
      expect(_opacity(tester, i), 1);
      expect(_dy(tester, i), 0);
    }
    await tester.pumpAndSettle();
  });

  testWidgets('only the first opening of a page animates', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_page());
    expect(_opacity(tester, 0), 1);
    expect(_opacity(tester, 5), 1);

    // Another page still animates.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_page(pageKey: 'other'));
    expect(_opacity(tester, 0), 0);
    await tester.pumpAndSettle();
  });

  testWidgets('rows added later or built by scrolling do not animate', (
    tester,
  ) async {
    await tester.pumpWidget(_page(shown: 2));
    await tester.pumpAndSettle();
    await tester.pumpWidget(_page());
    expect(_opacity(tester, 5), 1);
    expect(_opacity(tester, 11), 1);

    AppEntranceScope.resetSession();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_page(lazy: true, count: 40));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -2500));
    await tester.pump();
    expect(find.text('row 30'), findsOneWidget);
    expect(_opacity(tester, 30), 1);
    expect(_dy(tester, 30), 0);
  });

  testWidgets('reduced motion: all together, 100 ms fade, no rise', (
    tester,
  ) async {
    await tester.pumpWidget(_page(reduced: true));
    expect(_opacity(tester, 0), 0);
    await tester.pump(const Duration(milliseconds: 50));
    final first = _opacity(tester, 0);
    expect(first, inExclusiveRange(0, 1));
    expect(_opacity(tester, 8), first);
    expect(_opacity(tester, 11), first);
    expect(_dy(tester, 5), 0);
    await tester.pump(const Duration(milliseconds: 60));
    expect(_opacity(tester, 11), 1);
    await tester.pumpAndSettle();
  });
}
