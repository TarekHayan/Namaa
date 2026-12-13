import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/app/widgets/app_select_field.dart';

import '../../../support/shared_widget_harness.dart';

void main() {
  for (final (name, direction) in kSharedMatrix) {
    testWidgets('a labeled field with the counted decoration ($name)', (
      tester,
    ) async {
      final colors = AppColors.home;
      late InputDecoration decoration;
      await pumpShared(
        tester,
        Builder(
          builder: (context) {
            decoration = appCountedFieldDecoration(
              AppColors.of(context),
              counterText: '9 / 60',
              counterKey: const Key('counter'),
              counterError: false,
              helperText: 'A short helper',
            );
            return AppLabeledField(
              label: 'Group name',
              field: TextField(key: const Key('field'), decoration: decoration),
            );
          },
        ),
        direction: direction,
      );
      expect(find.text('Group name'), findsOneWidget);
      expect(find.text('9 / 60'), findsOneWidget);
      expect(find.text('A short helper'), findsOneWidget);
      expect(decoration.filled, isTrue);
      expect(decoration.fillColor, colors.surfaceSecondary);
      expect(
        (decoration.enabledBorder! as OutlineInputBorder).borderSide.color,
        colors.border,
      );
      final focused = decoration.focusedBorder! as OutlineInputBorder;
      expect(focused.borderSide.color, colors.primary);
      expect(focused.borderSide.width, 1.5);
      expect(focused.borderRadius, BorderRadius.circular(16));
      // The label sits above the field.
      expect(
        tester.getBottomLeft(find.text('Group name')).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byKey(const Key('field'))).dy),
      );
    });

    testWidgets('an error shows its note, and the counter stays left to '
        'right ($name)', (tester) async {
      final colors = AppColors.home;
      await pumpShared(
        tester,
        Builder(
          builder: (context) => TextField(
            decoration: appCountedFieldDecoration(
              AppColors.of(context),
              counterText: '61 / 60',
              counterKey: const Key('counter'),
              counterError: true,
              errorText: 'Enter 1 to 60 characters.',
            ),
          ),
        ),
        direction: direction,
      );
      expect(find.text('Enter 1 to 60 characters.'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('counter'))).style!.color,
        colors.errorText,
      );
      final counterDirection = tester.widget<Directionality>(
        find
            .ancestor(
              of: find.byKey(const Key('counter')),
              matching: find.byType(Directionality),
            )
            .first,
      );
      expect(counterDirection.textDirection, TextDirection.ltr);
    });

    testWidgets(
      'AppSelectField tokens, states, semantics, and directionality ($name)',
      (tester) async {
        final colors = AppColors.home;
        var taps = 0;
        final semantics = tester.ensureSemantics();
        try {
          await pumpShared(
            tester,
            Column(
              children: [
                AppSelectField(
                  key: const Key('selected_field'),
                  value:
                      'Write tests for Focus picker that could overflow a line',
                  icon: AppIcons.tasks,
                  semanticsLabel: 'Linked task',
                  dialogHint: 'Choose a task',
                  onTap: () => taps++,
                ),
                AppSelectField(
                  key: const Key('placeholder_field'),
                  value: 'No task',
                  icon: AppIcons.tasks,
                  isPlaceholder: true,
                  semanticsLabel: 'Linked task',
                  dialogHint: 'Choose a task',
                  onTap: () => taps++,
                ),
                AppSelectField(
                  key: const Key('disabled_field'),
                  value: 'No task',
                  icon: AppIcons.tasks,
                  isPlaceholder: true,
                  semanticsLabel: 'Linked task',
                  dialogHint: 'Choose a task',
                  onTap: null,
                ),
              ],
            ),
            direction: direction,
          );

          final size = tester.getSize(find.byKey(const Key('selected_field')));
          expect(size.height, greaterThanOrEqualTo(56));

          final decoration =
              tester
                      .widget<Container>(
                        find
                            .descendant(
                              of: find.byKey(const Key('selected_field')),
                              matching: find.byType(Container),
                            )
                            .first,
                      )
                      .decoration!
                  as BoxDecoration;
          expect(decoration.color, colors.surfaceSecondary);
          expect(decoration.borderRadius, BorderRadius.circular(14));
          expect(decoration.border, Border.all(color: colors.borderStrong));

          final selectedText = tester.widget<Text>(
            find.descendant(
              of: find.byKey(const Key('selected_field')),
              matching: find.byType(Text),
            ),
          );
          expect(selectedText.maxLines, 1);
          expect(selectedText.overflow, TextOverflow.ellipsis);
          expect(selectedText.style!.fontWeight, FontWeight.w600);
          expect(selectedText.style!.color, colors.textPrimary);

          final placeholderText = tester.widget<Text>(
            find.descendant(
              of: find.byKey(const Key('placeholder_field')),
              matching: find.byType(Text),
            ),
          );
          expect(placeholderText.style!.color, colors.textSecondary);

          final icons = tester
              .widgetList<Icon>(
                find.descendant(
                  of: find.byKey(const Key('selected_field')),
                  matching: find.byType(Icon),
                ),
              )
              .toList();
          expect(icons.first.icon, AppIcons.tasks);
          expect(icons.first.size, 20);
          expect(icons.last.icon, AppIcons.chevronForward);
          expect(icons.last.size, 18);
          expect(icons.last.color, colors.textSecondary);
          expect(AppIcons.chevronForward.matchTextDirection, isTrue);

          // Leading icon starts before chevron in reading order.
          final leadingX = tester
              .getCenter(find.byIcon(AppIcons.tasks).first)
              .dx;
          final trailingX = tester
              .getCenter(find.byIcon(AppIcons.chevronForward).first)
              .dx;
          expect(
            leadingX < trailingX,
            direction == TextDirection.ltr,
            reason: 'leading icon precedes trailing chevron in $name',
          );

          final selectedSem = tester.getSemantics(
            find.byKey(const Key('selected_field')),
          );
          expect(selectedSem.flagsCollection.isButton, isTrue);
          expect(selectedSem.flagsCollection.isEnabled, Tristate.isTrue);
          expect(selectedSem.hint, 'Choose a task');

          final disabledSem = tester.getSemantics(
            find.byKey(const Key('disabled_field')),
          );
          expect(disabledSem.flagsCollection.isButton, isTrue);
          expect(disabledSem.flagsCollection.isEnabled, Tristate.isFalse);

          await tester.tap(find.byKey(const Key('selected_field')));
          expect(taps, 1);
          await tester.tap(find.byKey(const Key('disabled_field')));
          expect(taps, 1);

          // Keyboard focus ring & Enter activation.
          FocusManager.instance.highlightStrategy =
              FocusHighlightStrategy.alwaysTraditional;
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final focusedDeco =
              tester
                      .widget<Container>(
                        find
                            .descendant(
                              of: find.byKey(const Key('selected_field')),
                              matching: find.byType(Container),
                            )
                            .first,
                      )
                      .decoration!
                  as BoxDecoration;
          expect(focusedDeco.boxShadow, colors.focusRing);
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pump();
          expect(taps, 2);
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
