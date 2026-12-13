import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/widgets/app_number_stepper.dart';

void main() {
  const fieldKey = Key('stepper_field');
  const minusKey = Key('stepper_minus');
  const plusKey = Key('stepper_plus');
  const clearKey = Key('stepper_clear');

  late TextEditingController controller;
  late FocusNode focusNode;
  var changes = 0;

  setUp(() {
    changes = 0;
    controller = TextEditingController();
    focusNode = FocusNode();
  });
  tearDown(() {
    controller.dispose();
    focusNode.dispose();
  });

  Future<void> pump(
    WidgetTester tester, {
    String text = '',
    int? firstValue,
    String? clearLabel,
    double textScale = 1,
  }) async {
    controller.text = text;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.namaa,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: Center(
                child: AppNumberStepper(
                  fieldKey: fieldKey,
                  controller: controller,
                  focusNode: focusNode,
                  min: 5,
                  max: 600,
                  step: 5,
                  firstValue: firstValue,
                  emptyHint: firstValue == null ? null : '—',
                  minusLabel: 'minus',
                  plusLabel: 'plus',
                  semanticLabel: 'minutes',
                  unit: 'min',
                  clearLabel: clearLabel,
                  clearKey: clearKey,
                  minusKey: minusKey,
                  plusKey: plusKey,
                  onChanged: () => changes++,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool enabled(WidgetTester tester, Key key) =>
      tester
          .widget<InkWell>(
            find.descendant(
              of: find.byKey(key),
              matching: find.byType(InkWell),
            ),
          )
          .onTap !=
      null;

  testWidgets('+ and - move by the step', (tester) async {
    await pump(tester, text: '30');
    await tester.tap(find.byKey(plusKey));
    await tester.pump();
    expect(controller.text, '35');
    await tester.tap(find.byKey(minusKey));
    await tester.tap(find.byKey(minusKey));
    await tester.pump();
    expect(controller.text, '25');
    expect(changes, 3);
  });

  testWidgets('clamps at max and min', (tester) async {
    await pump(tester, text: '598');
    await tester.tap(find.byKey(plusKey));
    await tester.pump();
    expect(controller.text, '600');
    expect(enabled(tester, plusKey), isFalse);

    controller.text = '7';
    await tester.pump();
    await tester.tap(find.byKey(minusKey));
    await tester.pump();
    expect(controller.text, '5');
    expect(enabled(tester, minusKey), isFalse);
  });

  testWidgets('typing in the box works and updates the buttons', (
    tester,
  ) async {
    await pump(tester, text: '30');
    await tester.enterText(find.byKey(fieldKey), '597');
    await tester.pump();
    expect(changes, 1);
    await tester.tap(find.byKey(plusKey));
    await tester.pump();
    expect(controller.text, '600');
  });

  testWidgets('empty without firstValue: both buttons off', (tester) async {
    await pump(tester);
    expect(enabled(tester, plusKey), isFalse);
    expect(enabled(tester, minusKey), isFalse);
  });

  testWidgets('empty with firstValue: hint, + starts, - off, x clears', (
    tester,
  ) async {
    await pump(tester, firstValue: 15, clearLabel: 'clear');
    expect(find.text('—'), findsOneWidget);
    expect(find.text('min'), findsNothing);
    expect(find.byKey(clearKey), findsNothing);
    expect(enabled(tester, minusKey), isFalse);

    await tester.tap(find.byKey(plusKey));
    await tester.pump();
    expect(controller.text, '15');
    expect(find.text('min'), findsOneWidget);

    await tester.tap(find.byKey(plusKey));
    await tester.pump();
    expect(controller.text, '20');

    await tester.tap(find.byKey(clearKey));
    await tester.pump();
    expect(controller.text, '');
    expect(find.byKey(clearKey), findsNothing);
    expect(find.text('—'), findsOneWidget);
  });

  testWidgets('large text puts the buttons under the box', (tester) async {
    await pump(tester, text: '30', textScale: 2);
    final box = tester.getRect(find.byKey(fieldKey));
    final plus = tester.getRect(find.byKey(plusKey));
    expect(plus.top, greaterThan(box.bottom));
  });
}
