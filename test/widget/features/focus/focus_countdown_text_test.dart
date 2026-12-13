import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_countdown_text.dart';

/// Thmanyah Sans digits differ in width and the font has no `tnum`, so the
/// countdown draws fixed-width cells: only the changing digit may change.
void main() {
  Future<void> loadProjectFont(WidgetTester tester) async {
    await tester.runAsync(() async {
      final loader = FontLoader(kProjectFontFamily)
        ..addFont(
          rootBundle.load('assets/fonts/thmanyah_sans/thmanyahsans-Bold.otf'),
        );
      await loader.load();
    });
  }

  Future<Size> sizeFor(WidgetTester tester, Duration remaining) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: MediaQuery(
          data: const MediaQueryData(),
          child: Center(
            child: FocusCountdownText(
              key: ValueKey(remaining),
              remaining: remaining,
              semanticsLabel: (_) => 'label',
              style: const TextStyle(
                fontFamily: kProjectFontFamily,
                fontSize: 48,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
    return tester.getSize(find.byType(FocusCountdownText));
  }

  testWidgets('the width is the same for 11:11, 10:41, 00:24 and 00:00', (
    tester,
  ) async {
    await loadProjectFont(tester);
    final wide = await sizeFor(
      tester,
      const Duration(minutes: 11, seconds: 11),
    );
    for (final remaining in const [
      Duration(minutes: 10, seconds: 41),
      Duration(seconds: 24),
      Duration.zero,
      Duration(minutes: 25),
    ]) {
      final size = await sizeFor(tester, remaining);
      expect(size.width, wide.width, reason: '$remaining');
      expect(size.height, wide.height, reason: '$remaining');
    }
  });

  testWidgets('a digit sits in the same place when the others change', (
    tester,
  ) async {
    await loadProjectFont(tester);
    await sizeFor(tester, const Duration(minutes: 11, seconds: 11));
    final first = tester.getTopLeft(find.byType(FocusCountdownText));
    final colonA = tester.getCenter(find.text(':'));
    await sizeFor(tester, Duration.zero);
    expect(tester.getTopLeft(find.byType(FocusCountdownText)), first);
    expect(tester.getCenter(find.text(':')), colonA);
  });

  testWidgets('exposes one semantics node with the label and the text', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await sizeFor(tester, const Duration(minutes: 25));
    expect(find.bySemanticsLabel('label'), findsOneWidget);
    expect(
      tester.widget<FocusCountdownText>(find.byType(FocusCountdownText)).text,
      '25:00',
    );
    semantics.dispose();
  });
}
