import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:namma_project/app/composition/habits_preview_adapters.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/habits_strings_adapter.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/features/habits/application/habit_commands.dart';
import 'package:namma_project/features/habits/data/drift_habit_repository.dart';
import 'package:namma_project/features/habits/data/habit_payload_codec.dart';
import 'package:namma_project/features/habits/presentation/habits_cubit.dart';
import 'package:namma_project/features/habits/presentation/habits_screen.dart';

import '../test/support/foundation_test_support.dart';
import '../test/support/habits_test_support.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Arabic RTL and English Habit routes work on mobile and desktop',
    (tester) async {
      final path = TemporaryDatabasePath();
      final database = await FoundationDatabase.openEncrypted(
        path: path.allocate(),
        key: List<int>.generate(32, (i) => i + 130),
      );
      final clock = HabitsTestClock();
      final ids = HabitsTestIds();
      final repository = DriftHabitRepository(
        database: database,
        codec: const HabitPayloadCodec(),
      );
      final cubit = HabitsCubit(
        repository: repository,
        commands: HabitCommands(
          repository: repository,
          session: const HabitsPreviewSession(),
          nowUtc: clock.utcNow,
          localCalendar: clock.captureLocalCalendar,
          nextHabitId: ids.nextHabitId,
          nextRevisionId: ids.nextRevisionId,
          nextOperationId: ids.nextOperationId,
        ),
        localCalendar: clock.captureLocalCalendar,
      );
      final router = FoundationAppRouter(
        rootBuilder: (_) => const Scaffold(body: Text('root')),
        habitsSession: const HabitsPreviewSession(),
        habitsBuilder: (_, accountId) => HabitsScreen(
          cubit: cubit,
          accountId: accountId,
          stringsResolver: resolveHabitsStrings,
        ),
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        router.dispose();
        await cubit.close();
        await database.close();
        path.dispose();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 800);
      // The platform reports the keyboard in real device pixels (about 3x on
      // an iPhone), which is far taller than this 390x800 logical window. Keep
      // it out so the sheet is not squeezed to nothing by an impossible inset.
      tester.view.viewInsets = FakeViewPadding.zero;
      Widget app(Locale locale) => MaterialApp.router(
        locale: locale,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        supportedLocales: FoundationLocalizations.supportedLocales,
        routerConfig: router.router,
      );
      await tester.pumpWidget(app(const Locale('ar')));
      router.go(kHabitsRoute);
      await tester.pumpAndSettle();
      // A slow simulator can settle before the first route frame lands.
      for (var i = 0; i < 100; i++) {
        if (find.byKey(kHabitsMobileLayoutKey).evaluate().isNotEmpty) break;
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(kHabitsMobileLayoutKey), findsOneWidget);
      // No app bar of its own: the button and the first-use state.
      expect(find.byType(AppBar), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(kHabitsEmptyCreateKey),
          matching: find.text('عادة جديدة'),
        ),
        findsOneWidget,
      );
      expect(find.text('لا توجد عادات بعد'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byKey(kHabitsMobileLayoutKey))),
        TextDirection.rtl,
      );
      // On a device the sheet can still be moving (route and keyboard inset)
      // when the first settle ends, so a tap waits until its target can be hit.
      Future<void> tapWhenHittable(Key key) async {
        final target = find.byKey(key).hitTestable();
        for (var i = 0; i < 100 && target.evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.tap(target);
      }

      await tester.tap(find.byKey(kHabitsEmptyCreateKey));
      await tester.pumpAndSettle();
      await tapWhenHittable(kHabitNameFieldKey);
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(kHabitNameFieldKey),
                matching: find.byType(EditableText),
              ),
            )
            .focusNode
            .hasFocus,
        isTrue,
      );
      await tester.enterText(find.byKey(kHabitNameFieldKey), 'قراءة');
      await tester.pumpAndSettle();
      await tapWhenHittable(kHabitCancelButtonKey);
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsNothing);

      tester.view.physicalSize = const Size(1000, 800);
      await tester.pumpWidget(app(const Locale('en')));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitsDesktopLayoutKey), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(kHabitsEmptyCreateKey),
          matching: find.text('New habit'),
        ),
        findsOneWidget,
      );
      expect(find.text('No habits yet'), findsOneWidget);
    },
  );
}
