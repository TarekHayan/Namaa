import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/preferences/app_preferences_sheet.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/foundation/application/locale_preferences.dart';
import 'package:namma_project/features/foundation/presentation/state/locale_cubit.dart';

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
  Future<LocaleCubit> pumpSheet(WidgetTester tester, _Store store) async {
    final locale = LocaleCubit(
      restore: RestoreLocalePreferenceUseCase(localStore: store),
      save: SaveLocalePreferenceUseCase(localStore: store),
    );
    addTearDown(locale.close);
    await tester.pumpWidget(
      BlocProvider<LocaleCubit>.value(
        value: locale,
        child: MaterialApp(
          localizationsDelegates:
              FoundationLocalizations.localizationsDelegates,
          supportedLocales: FoundationLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAppPreferencesSheet(context),
                child: const Text('Open preferences'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open preferences'));
    await tester.pumpAndSettle();
    return locale;
  }

  testWidgets('the language choice uses the existing persisted preference', (
    tester,
  ) async {
    final store = _Store();
    final locale = await pumpSheet(tester, store);
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(locale.state.languageCode, 'ar');
    expect(store.saved, containsPair('locale', 'ar'));
  });

  testWidgets('the sheet holds the language only: no appearance section', (
    tester,
  ) async {
    final store = _Store();
    await pumpSheet(tester, store);
    expect(find.byKey(kPreferencesSheetKey), findsOneWidget);
    expect(find.byKey(kPreferencesArabicKey), findsOneWidget);
    expect(find.byKey(kPreferencesEnglishKey), findsOneWidget);
    expect(find.text('Appearance'), findsNothing);
    expect(find.text('System'), findsNothing);
    expect(find.text('Light'), findsNothing);
    expect(find.text('Dark'), findsNothing);
    expect(find.byType(Switch), findsNothing);
    // Only the two language choices are segments.
    expect(find.byType(SegmentedButton<int>), findsNothing);
    expect(store.saved, isEmpty);
  });
}
