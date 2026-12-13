import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';

import '../../../../support/schema_history_support.dart';

/// A database create or upgrade can stop after any write, for example when
/// the app is killed. Drift runs no transaction around it and writes
/// `user_version` last, so the next open runs every step again. These tests
/// prove that the next open always finishes the work.
void main() {
  final key = List<int>.generate(32, (index) => index + 100);
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('namaa_interrupted_');
  });
  tearDown(() => directory.deleteSync(recursive: true));

  String file(String name) => '${directory.path}/$name.sqlite';

  Future<FoundationDatabase> open(
    String path, {
    int schemaVersion = kFoundationSchemaVersion,
    QueryInterceptor? interceptor,
  }) => FoundationDatabase.openEncrypted(
    path: path,
    key: key,
    schemaVersion: schemaVersion,
    interceptor: interceptor,
  );

  // Version 0 is a first launch, which has no database file yet.
  for (var version = 0; version < kFoundationSchemaVersion; version++) {
    final start = version == 0 ? 'a first launch' : 'an upgrade from v$version';
    test(
      '$start can stop before any write and still finish',
      () async {
        final path = file('database');
        if (version > 0) {
          await (await openHistoricalSchema(path, key, version)).close();
        }

        // One uninterrupted open. Before each write, the file is copied: the
        // copy is what a kill at that moment leaves on the disk.
        final writes = <String>[];
        final database = await open(
          path,
          interceptor: _BeforeEachWrite((sql) {
            _copyDatabase(path, file('stop_${writes.length}'));
            writes.add(sql);
          }),
        );
        final expected = await _describe(database);
        await database.close();
        // Guards the test: Drift's own statements and its last write are seen.
        expect(
          writes,
          contains(anyOf(contains('CREATE TABLE'), contains('ALTER TABLE'))),
        );
        expect(writes.last, _versionWrite);

        for (final (index, write) in writes.indexed) {
          final reason = 'stopped before write ${index + 1}: $write';
          final FoundationDatabase reopened;
          try {
            reopened = await open(file('stop_$index'));
          } catch (error) {
            fail('$reason\nThe next open failed: $error');
          }
          try {
            expect(await _describe(reopened), expected, reason: reason);
          } finally {
            await reopened.close();
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }

  test('a first create that fails halfway is finished by the next '
      'open', () async {
    final path = file('database');
    var indexes = 0;
    await expectLater(
      open(
        path,
        interceptor: _BeforeEachWrite((sql) {
          if (sql.startsWith('CREATE INDEX') && ++indexes == 2) {
            throw StateError('injected create failure');
          }
        }),
      ),
      throwsA(anything),
    );
    expect(indexes, 2);

    final database = await open(path);
    final control = await open(file('control'));
    try {
      expect(await _describe(database), await _describe(control));
    } finally {
      await database.close();
      await control.close();
    }
  });

  // An older build that opens a newer database lowers its version, so the
  // next current build runs the old steps on up-to-date rows.
  test('running the v6 step again keeps a real habit count', () async {
    final path = file('database');
    var database = await open(path);
    await database.rawExecute(
      'INSERT INTO habit_day_records (account_id, habit_id, local_date, '
      'completed_at, earned_while_due, recorded_utc_offset_minutes, '
      "updated_at, daily_count) VALUES ('owner', 'habit', '2026-11-15', "
      '1763200000, 1, 120, 1763200000, 5)',
    );
    await database.close();
    await (await open(path, schemaVersion: 5)).close();

    database = await open(path);
    try {
      expect(
        await database.rawScalar('SELECT daily_count FROM habit_day_records'),
        5,
      );
    } finally {
      await database.close();
    }
  });
}

const _versionWrite = 'user_version';

/// Calls [onWrite] before every write of a create or upgrade, and before
/// Drift writes `user_version` after them.
final class _BeforeEachWrite extends QueryInterceptor {
  _BeforeEachWrite(this.onWrite);

  final void Function(String sql) onWrite;

  // Creates and upgrades run on an executor that Drift passes to the
  // database's beforeOpen, so that executor is intercepted too.
  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) =>
      executor.ensureOpen(_InterceptedUser(user, onWrite));
}

final class _InterceptedUser implements QueryExecutorUser {
  _InterceptedUser(this._user, this._onWrite);

  final QueryExecutorUser _user;
  final void Function(String sql) _onWrite;

  @override
  int get schemaVersion => _user.schemaVersion;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {
    await _user.beforeOpen(
      executor.interceptWith(_WriteInterceptor(_onWrite)),
      details,
    );
    _onWrite(_versionWrite);
  }
}

final class _WriteInterceptor extends QueryInterceptor {
  _WriteInterceptor(this._onWrite);

  final void Function(String sql) _onWrite;

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    _onWrite(statement);
    return super.runCustom(executor, statement, args);
  }

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    _onWrite(statement);
    return super.runInsert(executor, statement, args);
  }

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    _onWrite(statement);
    return super.runUpdate(executor, statement, args);
  }

  @override
  Future<int> runDelete(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    _onWrite(statement);
    return super.runDelete(executor, statement, args);
  }

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) => throw UnsupportedError(
    'A migration used a batch, which this test cannot stop inside.',
  );
}

/// Copies the database and SQLite's side files, when there are any.
void _copyDatabase(String from, String to) {
  for (final suffix in ['', '-journal', '-wal', '-shm']) {
    final source = File('$from$suffix');
    if (source.existsSync()) source.copySync('$to$suffix');
  }
}

/// The columns, indexes and rows of [database]. The rows of the migration
/// journal are left out, because every attempt adds one.
Future<Map<String, Object>> _describe(FoundationDatabase database) async {
  Future<List<Map<String, Object?>>> read(String sql) async => [
    for (final row in await database.customSelect(sql).get()) row.data,
  ];
  return {
    'indexes': await read(
      "SELECT name, sql FROM sqlite_master WHERE type = 'index' "
      'ORDER BY name',
    ),
    for (final table in (await tableNames(database)).toList()..sort()) ...{
      '$table columns': {
        for (final column in await read('PRAGMA table_info($table)'))
          column['name']: {...column}..remove('cid'),
      },
      if (table != 'migration_journal')
        '$table rows': await read('SELECT * FROM $table'),
    },
  };
}
