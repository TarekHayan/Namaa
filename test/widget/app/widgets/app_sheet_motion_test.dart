import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';
import 'package:namma_project/app/widgets/app_side_panel_slot.dart';

import '../../../support/shared_widget_harness.dart';

const Key _panel = Key('panel');
const double _sheetHeight = 300;
const Size _phone = Size(400, 800);

Widget _sheetOpener() => Builder(
  builder: (context) => TextButton(
    key: const Key('open'),
    onPressed: () => showAppBottomSheet<void>(
      context: context,
      builder: (_) => const SizedBox(
        key: _panel,
        height: _sheetHeight,
        child: Text('sheet'),
      ),
    ),
    child: const Text('open'),
  ),
);

Widget _reduced(Widget child) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child,
  ),
);

Future<void> _ms(WidgetTester tester, int ms) =>
    tester.pump(Duration(milliseconds: ms));

/// How far below its place the sheet's bottom edge is drawn.
double _below(WidgetTester tester) =>
    tester.getBottomLeft(find.byKey(_panel)).dy - _phone.height;

double _scrimAlpha(WidgetTester tester) =>
    tester.widget<ModalBarrier>(find.byType(ModalBarrier).last).color!.a;

double _fade(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find
          .ancestor(
            of: find.byKey(_panel),
            matching: find.byType(FadeTransition),
          )
          .first,
    )
    .opacity
    .value;

void main() {
  final scrim = AppColors.home.scrim.a;

  group('bottom sheet', () {
    testWidgets('rises over 280 ms on the standard curve', (tester) async {
      await pumpShared(tester, _sheetOpener());
      await tester.tap(find.byKey(const Key('open')));
      await tester.pump();
      expect(_below(tester), closeTo(_sheetHeight, 0.5));
      await _ms(tester, 140);
      expect(
        _below(tester),
        closeTo(_sheetHeight * (1 - AppMotion.standard.transform(0.5)), 1),
      );
      await _ms(tester, 141);
      expect(_below(tester), closeTo(0, 0.5));
    });

    testWidgets('falls over 200 ms on the accelerate curve', (tester) async {
      await pumpShared(tester, _sheetOpener());
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byKey(_panel))).pop();
      await tester.pump();
      expect(_below(tester), closeTo(0, 0.5));
      await _ms(tester, 100);
      expect(
        _below(tester),
        closeTo(_sheetHeight * AppMotion.accelerate.transform(0.5), 1),
      );
      await _ms(tester, 101);
      await tester.pump();
      expect(find.byKey(_panel), findsNothing);
    });

    testWidgets('the scrim fades in over 200 ms and out over 160 ms', (
      tester,
    ) async {
      await pumpShared(tester, _sheetOpener());
      await tester.tap(find.byKey(const Key('open')));
      await tester.pump();
      expect(_scrimAlpha(tester), closeTo(0, 0.001));
      await _ms(tester, 100);
      expect(
        _scrimAlpha(tester),
        closeTo(scrim * AppMotion.standard.transform(0.5), 0.01),
      );
      await _ms(tester, 100);
      expect(_scrimAlpha(tester), closeTo(scrim, 0.001));
      await tester.pumpAndSettle();
      expect(_scrimAlpha(tester), closeTo(scrim, 0.001));

      Navigator.of(tester.element(find.byKey(_panel))).pop();
      await tester.pump();
      await _ms(tester, 80);
      expect(
        _scrimAlpha(tester),
        closeTo(scrim * (1 - AppMotion.accelerate.transform(0.5)), 0.01),
      );
      await _ms(tester, 81);
      expect(_scrimAlpha(tester), closeTo(0, 0.001));
    });

    testWidgets('with reduced motion the panel and scrim only fade, 100 ms', (
      tester,
    ) async {
      await pumpShared(tester, _reduced(_sheetOpener()));
      await tester.tap(find.byKey(const Key('open')));
      await tester.pump();
      await _ms(tester, 50);
      expect(_below(tester), closeTo(0, 0.5));
      expect(_fade(tester), closeTo(0.5, 0.02));
      expect(_scrimAlpha(tester), closeTo(scrim * 0.5, 0.02));
      await _ms(tester, 51);
      expect(_fade(tester), closeTo(1, 0.001));
      expect(_scrimAlpha(tester), closeTo(scrim, 0.001));

      Navigator.of(tester.element(find.byKey(_panel))).pop();
      await tester.pump();
      await _ms(tester, 50);
      expect(_below(tester), closeTo(0, 0.5));
      expect(_fade(tester), closeTo(0.5, 0.02));
      await _ms(tester, 51);
      await tester.pump();
      expect(find.byKey(_panel), findsNothing);
    });
  });

  group('side panel', () {
    Widget page(ValueNotifier<bool> open) => Row(
      children: [
        const Expanded(child: SizedBox.expand()),
        ValueListenableBuilder(
          valueListenable: open,
          builder: (context, isOpen, _) => AppSidePanelSlot(
            open: isOpen,
            builder: (context) => const SizedBox(
              key: _panel,
              width: 440,
              height: 800,
              child: Text('panel'),
            ),
          ),
        ),
      ],
    );

    double leftEdge(WidgetTester tester) =>
        tester.getTopLeft(find.byKey(_panel)).dx;

    for (final (name, direction) in kSharedMatrix) {
      // The panel is the last child of the row: at the right in English and at
      // the left in Arabic, the end edge, where it comes from.
      final rtl = direction == TextDirection.rtl;
      final sign = rtl ? -1 : 1;
      final rest = rtl ? 0.0 : 1100.0 - 440;

      testWidgets('opens from the end edge, 280 ms, standard ($name)', (
        tester,
      ) async {
        final open = ValueNotifier(false);
        await pumpShared(
          tester,
          page(open),
          direction: direction,
          size: const Size(1100, 800),
        );
        expect(find.byKey(_panel), findsNothing);
        open.value = true;
        await tester.pump();
        expect(leftEdge(tester), closeTo(rest + sign * 440, 0.5));
        await _ms(tester, 140);
        expect(
          leftEdge(tester),
          closeTo(
            rest + sign * 440 * (1 - AppMotion.standard.transform(0.5)),
            1,
          ),
        );
        await _ms(tester, 141);
        expect(leftEdge(tester), closeTo(rest, 0.5));
      });

      testWidgets('closes to the end edge, 200 ms, accelerate ($name)', (
        tester,
      ) async {
        final open = ValueNotifier(true);
        await pumpShared(
          tester,
          page(open),
          direction: direction,
          size: const Size(1100, 800),
        );
        expect(leftEdge(tester), closeTo(rest, 0.5));
        open.value = false;
        await tester.pump();
        await _ms(tester, 100);
        expect(
          leftEdge(tester),
          closeTo(rest + sign * 440 * AppMotion.accelerate.transform(0.5), 1),
        );
        await _ms(tester, 101);
        await tester.pump();
        expect(find.byKey(_panel), findsNothing);
      });
    }

    testWidgets('with reduced motion it only fades, 100 ms', (tester) async {
      final open = ValueNotifier(false);
      await pumpShared(
        tester,
        _reduced(page(open)),
        size: const Size(1100, 800),
      );
      open.value = true;
      await tester.pump();
      await _ms(tester, 50);
      expect(leftEdge(tester), closeTo(1100 - 440, 0.5));
      expect(
        tester
            .widget<Opacity>(
              find
                  .ancestor(
                    of: find.byKey(_panel),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        closeTo(0.5, 0.02),
      );
    });

    testWidgets('a panel that is leaving takes no taps', (tester) async {
      final open = ValueNotifier(true);
      await pumpShared(tester, page(open), size: const Size(1100, 800));
      open.value = false;
      await tester.pump();
      await _ms(tester, 20);
      expect(
        tester
            .widget<IgnorePointer>(
              find
                  .ancestor(
                    of: find.byKey(_panel),
                    matching: find.byType(IgnorePointer),
                  )
                  .first,
            )
            .ignoring,
        isTrue,
      );
      await _ms(tester, 300);
    });
  });
}
