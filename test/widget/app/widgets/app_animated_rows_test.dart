import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/widgets/app_animated_rows.dart';

const double _rowHeight = 56;

Widget _list(
  ValueNotifier<List<String>> rows, {
  ValueNotifier<Object?>? scope,
  bool reduced = false,
  Duration? closeDuration,
}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([rows, ?scope]),
        builder: (context, _) => AppAnimatedRows(
          scope: scope?.value,
          closeDuration: closeDuration,
          items: [
            for (final id in rows.value)
              AppRowItem(
                id: id,
                child: SizedBox(height: _rowHeight, child: Text(id)),
              ),
          ],
          builder: (context, entries) =>
              Column(children: [for (final entry in entries) entry.build()]),
        ),
      ),
    ),
  ),
);

Finder _row(String id) => find.byKey(ValueKey<Object>(id));

double _height(WidgetTester tester, String id) =>
    tester.getSize(_row(id)).height;

double _opacity(WidgetTester tester, String id) {
  final finder = find.ancestor(
    of: find.text(id),
    matching: find.byType(Opacity),
  );
  return finder.evaluate().isEmpty
      ? 1
      : tester.widget<Opacity>(finder.first).opacity;
}

double _rise(WidgetTester tester, String id) {
  final finder = find.ancestor(
    of: find.text(id),
    matching: find.byType(Transform),
  );
  return finder.evaluate().isEmpty
      ? 0
      : tester.widget<Transform>(finder.first).transform.getTranslation().y;
}

Future<void> _ms(WidgetTester tester, int ms) =>
    tester.pump(Duration(milliseconds: ms));

void main() {
  testWidgets('the rows of the first build just show', (tester) async {
    final rows = ValueNotifier(['a', 'b']);
    await tester.pumpWidget(_list(rows));
    expect(_height(tester, 'a'), _rowHeight);
    expect(_opacity(tester, 'a'), 1);
    await _ms(tester, 50);
    expect(_height(tester, 'b'), _rowHeight);
  });

  testWidgets('an added row opens its gap, then fades in and drops', (
    tester,
  ) async {
    final rows = ValueNotifier(['a']);
    await tester.pumpWidget(_list(rows));
    rows.value = ['new', 'a'];
    await tester.pump();
    // Start: no gap, the row below has not moved, the new row is invisible.
    expect(_height(tester, 'new'), 0);
    expect(tester.getTopLeft(find.text('a')).dy, 0);
    expect(_opacity(tester, 'new'), 0);

    // 60 ms: the gap is opening; the row has not started to fade.
    await _ms(tester, 60);
    final gap60 = AppMotion.standard.transform(60 / 200) * _rowHeight;
    expect(_height(tester, 'new'), closeTo(gap60, 0.5));
    expect(tester.getTopLeft(find.text('a')).dy, closeTo(gap60, 0.5));
    expect(_opacity(tester, 'new'), 0);

    // 140 ms: the row is half way through its 160 ms fade and drop.
    await _ms(tester, 80);
    final fade = AppMotion.standard.transform(80 / 160);
    expect(_opacity(tester, 'new'), closeTo(fade, 0.01));
    expect(
      _rise(tester, 'new'),
      closeTo(-AppMotion.rowEnterRise * (1 - fade), 0.1),
    );

    // 200 ms: the gap is fully open; 220 ms: the row is fully there.
    await _ms(tester, 60);
    expect(_height(tester, 'new'), _rowHeight);
    await _ms(tester, 20);
    expect(_opacity(tester, 'new'), 1);
    expect(_rise(tester, 'new'), 0);
    expect(tester.getTopLeft(find.text('a')).dy, _rowHeight);
  });

  testWidgets('a deleted row fades, then its gap closes', (tester) async {
    final rows = ValueNotifier(['a', 'b', 'c']);
    await tester.pumpWidget(_list(rows));
    rows.value = ['a', 'c'];
    await tester.pump();
    // The row is still there, whole.
    expect(find.text('b'), findsOneWidget);
    expect(_height(tester, 'b'), _rowHeight);
    expect(_opacity(tester, 'b'), 1);

    // 50 ms into the 100 ms fade (accelerate); the gap has not started.
    await _ms(tester, 50);
    expect(
      _opacity(tester, 'b'),
      closeTo(1 - AppMotion.accelerate.transform(0.5), 0.01),
    );
    expect(_height(tester, 'b'), _rowHeight);

    // 80 ms: faded for 100 ms still; the collapse begins. 160 ms: half way.
    await _ms(tester, 110);
    expect(_opacity(tester, 'b'), 0);
    final open = 1 - AppMotion.standard.transform(80 / 160);
    expect(_height(tester, 'b'), closeTo(open * _rowHeight, 0.5));
    expect(
      tester.getTopLeft(find.text('c')).dy,
      closeTo(_rowHeight + open * _rowHeight, 0.5),
    );

    // 240 ms: gone, and the row below is in its place.
    await _ms(tester, 100);
    expect(find.text('b'), findsNothing);
    expect(tester.getTopLeft(find.text('c')).dy, _rowHeight);
  });

  testWidgets('a close duration of 160 ms shortens the whole leave', (
    tester,
  ) async {
    final rows = ValueNotifier(['a', 'b', 'c']);
    await tester.pumpWidget(
      _list(rows, closeDuration: AppMotion.projectFoldClose),
    );
    rows.value = ['a', 'c'];
    await tester.pump();
    expect(find.text('b'), findsOneWidget);
    // Half way through the leave, the row is partly closed.
    await _ms(tester, 80);
    expect(_height(tester, 'b'), lessThan(_rowHeight));
    expect(find.text('b'), findsOneWidget);
    await _ms(tester, 81);
    expect(find.text('b'), findsNothing);
    expect(tester.getTopLeft(find.text('c')).dy, _rowHeight);
  });

  testWidgets('a leaving row takes no taps', (tester) async {
    var taps = 0;
    final rows = ValueNotifier(['a']);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: rows,
            builder: (context, ids, _) => AppAnimatedRows(
              items: [
                for (final id in ids)
                  AppRowItem(
                    id: id,
                    child: GestureDetector(
                      onTap: () => taps++,
                      child: SizedBox(height: _rowHeight, child: Text(id)),
                    ),
                  ),
              ],
              builder: (context, entries) => Column(
                children: [for (final entry in entries) entry.build()],
              ),
            ),
          ),
        ),
      ),
    );
    rows.value = [];
    await tester.pump();
    await _ms(tester, 20);
    await tester.tap(find.text('a'), warnIfMissed: false);
    expect(taps, 0);
    await _ms(tester, 300);
  });

  testWidgets('a change of scope changes the rows without a motion', (
    tester,
  ) async {
    final rows = ValueNotifier(['a', 'b']);
    final scope = ValueNotifier<Object?>('all');
    await tester.pumpWidget(_list(rows, scope: scope));
    rows.value = ['b', 'c'];
    scope.value = 'done';
    await tester.pump();
    expect(find.text('a'), findsNothing);
    expect(_height(tester, 'c'), _rowHeight);
    expect(_opacity(tester, 'c'), 1);
  });

  testWidgets('with reduced motion an added row only fades, 100 ms', (
    tester,
  ) async {
    final rows = ValueNotifier(['a']);
    await tester.pumpWidget(_list(rows, reduced: true));
    rows.value = ['new', 'a'];
    await tester.pump();
    expect(_height(tester, 'new'), _rowHeight);
    expect(_opacity(tester, 'new'), 0);
    await _ms(tester, 50);
    expect(_opacity(tester, 'new'), closeTo(0.5, 0.01));
    expect(_rise(tester, 'new'), 0);
    expect(_height(tester, 'new'), _rowHeight);
    await _ms(tester, 50);
    expect(_opacity(tester, 'new'), 1);
  });

  testWidgets('with reduced motion a deleted row fades 80 ms, then is gone', (
    tester,
  ) async {
    final rows = ValueNotifier(['a', 'b']);
    await tester.pumpWidget(_list(rows, reduced: true));
    rows.value = ['a'];
    await tester.pump();
    await _ms(tester, 40);
    expect(_opacity(tester, 'b'), closeTo(0.5, 0.01));
    expect(_height(tester, 'b'), _rowHeight);
    await _ms(tester, 41);
    await tester.pump();
    expect(find.text('b'), findsNothing);
  });

  testWidgets('a new change cancels the motion that is playing', (
    tester,
  ) async {
    final rows = ValueNotifier(['a', 'b']);
    await tester.pumpWidget(_list(rows));
    rows.value = ['a'];
    await tester.pump();
    await _ms(tester, 40);
    // Bring it back while it leaves: it is just there again.
    rows.value = ['a', 'b'];
    await tester.pump();
    expect(_opacity(tester, 'b'), 1);
    expect(_height(tester, 'b'), _rowHeight);
    await _ms(tester, 400);
    expect(find.text('b'), findsOneWidget);
  });
}
