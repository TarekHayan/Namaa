import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/widgets/app_chip_button.dart';

import '../../../support/shared_widget_harness.dart';

AppColors _colors(Brightness brightness) =>
    brightness == Brightness.dark ? AppColors.dark : AppColors.light;

BoxDecoration _pill(WidgetTester tester) =>
    tester
            .widget<Container>(
              find
                  .descendant(
                    of: find.byType(AppChipButton),
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .decoration!
        as BoxDecoration;

void main() {
  group('AppChipButton', () {
    for (final (name, brightness, direction) in kSharedMatrix) {
      testWidgets('draws the selected and the quiet look ($name)', (
        tester,
      ) async {
        final colors = _colors(brightness);
        await pumpShared(
          tester,
          const Align(
            alignment: AlignmentDirectional.topStart,
            child: AppChipButton(label: 'Today', selected: false, onTap: null),
          ),
          brightness: brightness,
          direction: direction,
        );
        expect(_pill(tester).color, colors.surface);

        await pumpShared(
          tester,
          const Align(
            alignment: AlignmentDirectional.topStart,
            child: AppChipButton(
              label: 'Overdue',
              selected: true,
              onTap: null,
              count: '3',
            ),
          ),
          brightness: brightness,
          direction: direction,
        );
        expect(_pill(tester).color, colors.accentSoft);
        expect(find.text('3'), findsOneWidget);
        // 36 px pill in a 48 px tap area.
        expect(tester.getSize(find.byType(AppChipButton)).height, 48);
        expect(
          tester
              .getSize(
                find
                    .descendant(
                      of: find.byType(AppChipButton),
                      matching: find.byType(Container),
                    )
                    .first,
              )
              .height,
          36,
        );
      });
    }

    testWidgets('taps, and shows a caret or a clear mark', (tester) async {
      var taps = 0;
      await pumpShared(
        tester,
        Column(
          children: [
            AppChipButton(
              key: const Key('menu'),
              label: 'Category',
              selected: false,
              trailing: AppChipTrailing.caret,
              onTap: () => taps++,
            ),
            AppChipButton(
              key: const Key('chosen'),
              label: 'Work',
              selected: true,
              trailing: AppChipTrailing.clear,
              semanticLabel: 'Work, clear',
              onTap: () => taps += 10,
            ),
          ],
        ),
      );
      expect(find.byIcon(AppIcons.expand), findsOneWidget);
      expect(find.byIcon(AppIcons.close), findsOneWidget);
      await tester.tap(find.byKey(const Key('menu')));
      await tester.tap(find.byKey(const Key('chosen')));
      expect(taps, 11);
    });

    testWidgets('shows the focus ring while it has keyboard focus', (
      tester,
    ) async {
      final colors = _colors(Brightness.light);
      await pumpShared(
        tester,
        AppChipButton(label: 'All', selected: false, onTap: () {}),
      );
      expect(_pill(tester).boxShadow, isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(_pill(tester).boxShadow, colors.focusRing);
    });
  });
}
