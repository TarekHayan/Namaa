import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/data/local/local_intro_store.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';

import '../../../../support/foundation_test_support.dart';

/// A preferences table in memory; every other part of the port is unused.
class _Preferences implements LocalStorePort {
  _Preferences({this.failReads = false, this.failWrites = false});

  final Map<String, String> saved = {};
  final bool failReads;
  final bool failWrites;
  int writes = 0;

  AppFailure get _failure => AppFailure(
    category: AppFailureCategory.persistence,
    recoverable: true,
    messageKey: 'test.failure',
    occurredAt: DateTime.utc(2026, 11, 23),
  );

  @override
  Future<AppResult<String?>> readPreference(String key) async => failReads
      ? AppResult<String?>.failure(_failure)
      : AppResult<String?>.success(saved[key]);

  @override
  Future<AppResult<void>> savePreference(String key, String value) async {
    writes++;
    if (failWrites) return AppResult<void>.failure(_failure);
    saved[key] = value;
    return const AppResult.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('LocalIntroStore over the preferences table', () {
    test('nothing is dismissed at first', () async {
      final store = LocalIntroStore(_Preferences());
      expect(await store.isDismissed('achieve.welcome'), isFalse);
    });

    test('dismiss remembers one intro and no other', () async {
      final prefs = _Preferences();
      final store = LocalIntroStore(prefs);
      await store.dismiss(['achieve.tasks']);
      expect(await store.isDismissed('achieve.tasks'), isTrue);
      expect(await store.isDismissed('achieve.welcome'), isFalse);
      expect(await store.isDismissed('achieve.habits'), isFalse);
      expect(prefs.saved, {LocalIntroStore.preferenceKey: 'achieve.tasks'});
    });

    test('several dismissals accumulate and are kept on the device', () async {
      final prefs = _Preferences();
      final store = LocalIntroStore(prefs);
      await store.dismiss(['achieve.welcome']);
      await store.dismiss(['achieve.matrix', 'achieve.tasks']);
      // A new store (the next run of the app) reads what was kept.
      final next = LocalIntroStore(prefs);
      for (final id in ['achieve.welcome', 'achieve.matrix', 'achieve.tasks']) {
        expect(await next.isDismissed(id), isTrue, reason: id);
      }
      expect(await next.isDismissed('achieve.habits'), isFalse);
    });

    test('dismissing one that is already dismissed writes nothing', () async {
      final prefs = _Preferences();
      final store = LocalIntroStore(prefs);
      await store.dismiss(['achieve.tasks']);
      await store.dismiss(['achieve.tasks']);
      expect(prefs.writes, 1);
    });

    test('reset forgets every flag, in memory and on the device', () async {
      final prefs = _Preferences();
      final store = LocalIntroStore(prefs);
      await store.dismiss(['achieve.welcome', 'achieve.tasks']);
      await store.reset();
      expect(await store.isDismissed('achieve.welcome'), isFalse);
      expect(await store.isDismissed('achieve.tasks'), isFalse);
      expect(
        await LocalIntroStore(prefs).isDismissed('achieve.tasks'),
        isFalse,
      );
      // The intros can be dismissed again afterwards.
      await store.dismiss(['achieve.tasks']);
      expect(await LocalIntroStore(prefs).isDismissed('achieve.tasks'), isTrue);
    });

    test('a failed read counts as nothing dismissed', () async {
      final store = LocalIntroStore(_Preferences(failReads: true));
      expect(await store.isDismissed('achieve.welcome'), isFalse);
    });

    test('a failed write keeps the choice for this run', () async {
      final store = LocalIntroStore(_Preferences(failWrites: true));
      await store.dismiss(['achieve.welcome']);
      expect(await store.isDismissed('achieve.welcome'), isTrue);
    });

    test('quick writes in a row all land, in order', () async {
      final prefs = _Preferences();
      final store = LocalIntroStore(prefs);
      await Future.wait([
        store.dismiss(['a.one']),
        store.dismiss(['a.two']),
        store.dismiss(['a.three']),
      ]);
      expect(prefs.saved[LocalIntroStore.preferenceKey], 'a.one,a.three,a.two');
    });
  });

  group('LocalIntroStore over the encrypted database', () {
    final key = List<int>.generate(32, (i) => 0x30 + i);
    late TemporaryDatabasePath path;

    setUp(() => path = TemporaryDatabasePath());
    tearDown(() => path.dispose());

    test(
      'the flags survive a restart in the existing preferences table',
      () async {
        final file = path.allocate();
        var database = await FoundationDatabase.openEncrypted(
          path: file,
          key: key,
        );
        var store = LocalIntroStore(DriftLocalStore(database));
        await store.dismiss(['achieve.welcome', 'achieve.tasks']);
        await database.close();

        database = await FoundationDatabase.openEncrypted(path: file, key: key);
        store = LocalIntroStore(DriftLocalStore(database));
        expect(await store.isDismissed('achieve.welcome'), isTrue);
        expect(await store.isDismissed('achieve.tasks'), isTrue);
        expect(await store.isDismissed('achieve.habits'), isFalse);
        await store.reset();
        await database.close();

        database = await FoundationDatabase.openEncrypted(path: file, key: key);
        store = LocalIntroStore(DriftLocalStore(database));
        expect(await store.isDismissed('achieve.welcome'), isFalse);
        await database.close();
      },
    );
  });
}
