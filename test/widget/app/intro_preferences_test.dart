import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/preferences/app_preferences_sheet.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/foundation/application/locale_preferences.dart';
import 'package:namma_project/features/foundation/presentation/state/locale_cubit.dart';

import '../../support/intro_test_support.dart';

class _Store implements LocalStorePort {
  final saved = <String, String>{};

  @override
  Future<AppResult<String?>> readPreference(String key) async =>
      AppResult.success(saved[key]);

  @override
  Future<AppResult<void>> savePreference(String key, String value) async {
    saved[key] = value;
    return const AppResult.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<void> pumpSheet(
    WidgetTester tester, {
    MemoryIntroStore? intros,
    Locale locale = const Locale('ar'),
  }) async {
    final store = _Store();
    final cubit = LocaleCubit(
      restore: RestoreLocalePreferenceUseCase(localStore: store),
      save: SaveLocalePreferenceUseCase(localStore: store),
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<LocaleCubit>.value(
        value: cubit,
        child: MaterialApp(
          locale: locale,
          theme: AppTheme.namaa,
          localizationsDelegates:
              FoundationLocalizations.localizationsDelegates,
          supportedLocales: FoundationLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    showAppPreferencesSheet(context, introStore: intros),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('«إعادة عرض التعريفات» sits under the language, with its help', (
    tester,
  ) async {
    await pumpSheet(tester, intros: MemoryIntroStore());
    expect(find.byKey(kPreferencesReplayIntrosKey), findsOneWidget);
    expect(find.text('إعادة عرض التعريفات'), findsOneWidget);
    expect(
      find.text('تظهر كل التعريفات مرة أخرى عند دخول كل عالم وتبويب.'),
      findsOneWidget,
    );
    // The language stays the sheet's first control.
    expect(
      tester.getTopLeft(find.byKey(kPreferencesArabicKey)).dy,
      lessThan(tester.getTopLeft(find.byKey(kPreferencesReplayIntrosKey)).dy),
    );
    // The row is a comfortable touch target.
    expect(
      tester.getSize(find.byKey(kPreferencesReplayIntrosKey)).height,
      greaterThanOrEqualTo(64),
    );
  });

  testWidgets('English wording', (tester) async {
    await pumpSheet(
      tester,
      intros: MemoryIntroStore(),
      locale: const Locale('en'),
    );
    expect(find.text('Show intros again'), findsOneWidget);
    expect(
      find.text(
        'All intros will show again when you enter each world and tab.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a build with no intro store has no such row', (tester) async {
    await pumpSheet(tester);
    expect(find.byKey(kPreferencesReplayIntrosKey), findsNothing);
    expect(find.text('إعادة عرض التعريفات'), findsNothing);
  });

  testWidgets(
    'tapping clears every flag and shows the toast, opening nothing',
    (tester) async {
      final intros = MemoryIntroStore({'achieve.welcome', 'achieve.tasks'});
      await pumpSheet(tester, intros: intros);
      await tester.tap(find.byKey(kPreferencesReplayIntrosKey));
      await tester.pumpAndSettle();
      expect(intros.resets, 1);
      expect(intros.dismissed, isEmpty);
      expect(find.text('ستظهر التعريفات مرة أخرى'), findsOneWidget);
      // Nothing opens straight away: no intro, and the sheet has closed so the
      // toast is not hidden behind its scrim.
      expect(find.byKey(kPreferencesSheetKey), findsNothing);
      expect(find.byKey(const Key('intro_dialog')), findsNothing);
    },
  );

  testWidgets('the English toast', (tester) async {
    await pumpSheet(
      tester,
      intros: MemoryIntroStore({'achieve.welcome'}),
      locale: const Locale('en'),
    );
    await tester.tap(find.byKey(kPreferencesReplayIntrosKey));
    await tester.pumpAndSettle();
    expect(find.text('Intros will show again'), findsOneWidget);
  });
}
