import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/widgets/app_card_to_page.dart';

Widget _host(ValueNotifier<bool> open, {Rect? origin, bool reduced = false}) =>
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(400, 800),
          disableAnimations: reduced,
        ),
        child: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: open,
            builder: (context, isOpen, _) => AppCardToPage(
              open: isOpen,
              origin: origin,
              base: const SizedBox.expand(key: Key('base')),
              pageBuilder: (context) => const SizedBox.expand(key: Key('page')),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('the page grows from the card in 280 ms and shrinks in 220', (
    tester,
  ) async {
    final open = ValueNotifier(false);
    const card = Rect.fromLTWH(20, 100, 360, 90);
    await tester.pumpWidget(_host(open, origin: card));
    expect(find.byKey(const Key('page')), findsNothing);

    open.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));
    final mid = tester.getSize(find.byType(ClipRRect).last);
    expect(mid.height, greaterThan(90));
    expect(mid.height, lessThan(600));

    await tester.pump(const Duration(milliseconds: 141));
    expect(tester.getSize(find.byKey(const Key('page'))).height, 600);

    open.value = false;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    expect(find.byKey(const Key('page')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 111));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page')), findsNothing);
    expect(find.byKey(const Key('base'), skipOffstage: false), findsOneWidget);
  });

  testWidgets('without a card the page only fades', (tester) async {
    final open = ValueNotifier(false);
    await tester.pumpWidget(_host(open));
    open.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getSize(find.byKey(const Key('page'))).height, 600);
    await tester.pumpAndSettle();
  });

  testWidgets('with reduced motion it is a short fade and it ends', (
    tester,
  ) async {
    final open = ValueNotifier(false);
    await tester.pumpWidget(
      _host(open, origin: const Rect.fromLTWH(20, 100, 360, 90), reduced: true),
    );
    open.value = true;
    await tester.pump();
    await tester.pump(AppMotion.sideReduced + const Duration(milliseconds: 1));
    expect(tester.getSize(find.byKey(const Key('page'))).height, 600);
    open.value = false;
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page')), findsNothing);
  });
}
