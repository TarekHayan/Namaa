import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/widgets/app_menu_button.dart';
import 'package:namma_project/app/widgets/app_new_button.dart';
import 'package:namma_project/app/widgets/app_search_field.dart';
import 'package:namma_project/app/widgets/app_swatch_picker.dart';

import '../../../support/shared_widget_harness.dart';

void main() {
  for (final (name, brightness, direction) in kSharedMatrix) {
    testWidgets('the new button taps and keeps a 48 px target ($name)', (
      tester,
    ) async {
      var taps = 0;
      await pumpShared(
        tester,
        Center(
          child: AppNewButton(
            label: 'New map',
            buttonKey: const Key('new'),
            onTap: () => taps++,
          ),
        ),
        brightness: brightness,
        direction: direction,
      );
      expect(find.text('New map'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('new'))).height,
        greaterThanOrEqualTo(AppSizes.touchTarget),
      );
      await tester.tap(find.byKey(const Key('new')));
      expect(taps, 1);
    });

    testWidgets('the search field reports text and clears it ($name)', (
      tester,
    ) async {
      final changes = <String>[];
      await pumpShared(
        tester,
        Center(
          child: AppSearchField(
            hint: 'Search maps',
            clearLabel: 'Clear search',
            fieldKey: const Key('field'),
            clearKey: const Key('clear'),
            onChanged: changes.add,
          ),
        ),
        brightness: brightness,
        direction: direction,
      );
      expect(find.text('Search maps'), findsOneWidget);
      expect(find.byKey(const Key('clear')), findsNothing);
      await tester.enterText(find.byKey(const Key('field')), 'trip');
      await tester.pump();
      expect(changes.last, 'trip');
      expect(find.byKey(const Key('clear')), findsOneWidget);
      await tester.tap(find.byKey(const Key('clear')));
      await tester.pump();
      expect(changes.last, '');
      expect(find.byKey(const Key('clear')), findsNothing);
    });

    testWidgets('the swatch picker marks one and names every color ($name)', (
      tester,
    ) async {
      int? picked;
      await pumpShared(
        tester,
        Center(
          child: AppSwatchPicker(
            selectedIndex: 1,
            onChanged: (index) => picked = index,
            swatches: [
              for (var i = 0; i < 3; i++)
                AppSwatch(
                  key: Key('swatch_$i'),
                  color: AppMapColors.swatches[i].of(brightness),
                  label: 'Color $i',
                ),
            ],
          ),
        ),
        brightness: brightness,
        direction: direction,
      );
      expect(find.bySemanticsLabel('Color 2'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('swatch_0'))).shortestSide,
        AppSizes.touchTarget,
      );
      await tester.tap(find.byKey(const Key('swatch_2')));
      expect(picked, 2);
    });

    testWidgets('a menu entry can carry a key ($name)', (tester) async {
      String? chosen;
      await pumpShared(
        tester,
        Center(
          child: AppMenuButton<String>(
            key: const Key('menu'),
            tooltip: 'More',
            onSelected: (value) => chosen = value,
            entries: const [
              AppMenuEntry(
                key: Key('first'),
                value: 'first',
                label: 'First',
                icon: Icons.add,
              ),
            ],
          ),
        ),
        brightness: brightness,
        direction: direction,
      );
      await tester.tap(find.byKey(const Key('menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('first')));
      await tester.pumpAndSettle();
      expect(chosen, 'first');
      expect(
        AppColors.of(tester.element(find.byKey(const Key('menu')))).brightness,
        brightness,
      );
    });
  }
}
