import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/features/habits/presentation/habits_screen.dart';

import '../../../support/habits_widget_harness.dart';

/// The habit sheet with the software keyboard open on small phones: the sheet
/// fills the space above the keyboard, keeps its footer visible and does not
/// overflow.
void main() {
  late HabitsWidgetHarness harness;

  setUp(() => harness = HabitsWidgetHarness());

  tearDown(() => harness.dispose());

  const phones = <String, ({Size size, double keyboard})>{
    '390x844': (size: Size(390, 844), keyboard: 336),
    '375x667': (size: Size(375, 667), keyboard: 291),
  };

  for (final entry in phones.entries) {
    testWidgets('keeps the sheet usable with the keyboard open on '
        '${entry.key}', (tester) async {
      try {
        final size = entry.value.size;
        final keyboard = entry.value.keyboard;
        await harness.pump(tester, size: size);
        tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
        tester.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.tap(find.byKey(kHabitsEmptyCreateKey));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final frame = tester.getRect(find.byType(AppSheetFrame));
        final cancel = tester.getRect(find.byKey(kHabitCancelButtonKey));
        final visibleBottom = size.height - keyboard;
        // The footer sits above the keyboard.
        expect(cancel.bottom, lessThanOrEqualTo(visibleBottom));
        expect(frame.bottom, lessThanOrEqualTo(visibleBottom));
        // The sheet is tall: it fills most of the space above the keyboard.
        expect(frame.height, greaterThan(visibleBottom * 0.6));
      } finally {
        harness.cubit.pause();
      }
    });
  }
}
