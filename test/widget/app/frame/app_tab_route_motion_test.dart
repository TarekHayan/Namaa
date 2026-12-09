import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/frame/app_frame.dart';
import 'package:namma_project/app/frame/app_frame_transitions.dart';
import 'package:namma_project/app/theme/app_world.dart';

/// Shows page [name] of a world's tab Navigator, so a change of [name] is a
/// tab switch.
class _Host extends StatelessWidget {
  const _Host({required this.name, this.rtl = true, this.reduced = false});

  final String name;
  final bool rtl;
  final bool reduced;

  @override
  Widget build(BuildContext context) => MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
    ),
    home: Navigator(
      pages: [
        AppTabPage<void>(
          key: ValueKey<String>(name),
          world: AppWorld.achieve,
          child: Center(child: Text(name)),
        ),
      ],
      onDidRemovePage: (_) {},
    ),
  );
}

double _opacity(WidgetTester tester, String text) {
  final finder = find.ancestor(
    of: find.text(text, skipOffstage: false),
    matching: find.byType(Opacity),
  );
  if (finder.evaluate().isEmpty) return 1;
  return tester.widget<Opacity>(finder.first).opacity;
}

double _dx(WidgetTester tester, String text) => tester
    .widget<Transform>(
      find
          .ancestor(
            of: find.text(text, skipOffstage: false),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform
    .getTranslation()
    .x;

Future<void> _switch(
  WidgetTester tester, {
  bool forward = true,
  bool rtl = true,
  bool reduced = false,
}) async {
  await tester.pumpWidget(_Host(name: 'A', rtl: rtl, reduced: reduced));
  await tester.pumpAndSettle();
  AppFrameTabMotion.forward = forward;
  await tester.pumpWidget(_Host(name: 'B', rtl: rtl, reduced: reduced));
  // The animations start ticking on the next frame.
  await tester.pump();
}

void main() {
  tearDown(() => AppFrameTabMotion.forward = true);

  testWidgets('the old page leaves first, the new one enters after the gap', (
    tester,
  ) async {
    await _switch(tester);
    await tester.pump(const Duration(milliseconds: 50));
    expect(_opacity(tester, 'A'), inExclusiveRange(0, 1));
    expect(_opacity(tester, 'B'), 0);

    await tester.pump(const Duration(milliseconds: 60)); // 110 ms
    expect(_opacity(tester, 'A'), 0);
    expect(_opacity(tester, 'B'), 0);

    await tester.pump(const Duration(milliseconds: 90)); // 200 ms
    expect(_opacity(tester, 'A'), 0);
    expect(_opacity(tester, 'B'), inExclusiveRange(0, 1));

    await tester.pump(const Duration(milliseconds: 80)); // 280 ms
    expect(_opacity(tester, 'B'), 1);
    expect(_dx(tester, 'B'), 0);
    await tester.pumpAndSettle();
    expect(find.text('A'), findsNothing);
  });

  testWidgets('forward in Arabic enters from the left, back from the right', (
    tester,
  ) async {
    await _switch(tester);
    await tester.pump(const Duration(milliseconds: 130));
    expect(_dx(tester, 'B'), lessThan(0));
    await tester.pumpAndSettle();

    await _switch(tester, forward: false);
    await tester.pump(const Duration(milliseconds: 130));
    expect(_dx(tester, 'B'), greaterThan(0));
    await tester.pumpAndSettle();
  });

  testWidgets('in English forward enters from the right', (tester) async {
    await _switch(tester, rtl: false);
    await tester.pump(const Duration(milliseconds: 130));
    expect(_dx(tester, 'B'), greaterThan(0));
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion: shorter fades and no slide', (tester) async {
    await _switch(tester, reduced: true);
    await tester.pump(const Duration(milliseconds: 40));
    expect(_opacity(tester, 'A'), inExclusiveRange(0, 1));
    expect(_opacity(tester, 'B'), 0);

    await tester.pump(const Duration(milliseconds: 50)); // 90 ms
    expect(_opacity(tester, 'A'), 0);
    expect(_opacity(tester, 'B'), inExclusiveRange(0, 1));
    expect(_dx(tester, 'B'), 0);

    await tester.pump(const Duration(milliseconds: 90)); // 180 ms
    expect(_opacity(tester, 'B'), 1);
    await tester.pumpAndSettle();
  });
}
