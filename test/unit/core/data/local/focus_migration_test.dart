import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';

import '../../../../support/foundation_test_support.dart';
import '../../../../support/schema_history_support.dart';

/// 010 T013: every historical local schema (v1…v11) upgrades to v12 with all
/// its rows kept, a fresh v12 has `focus_sessions` with its two indexes, and
/// a failed v12 step leaves v11 readable and recoverable.
void main() {
  final key = List<int>.generate(32, (index) => index + 90);

  /// Every row of every table of [version], except the migration journal.
  Future<Map<String, List<Map<String, Object?>>>> contents(
    FoundationDatabase db,
    int version,
  ) async => {
    for (final table in schemaTables(version).difference({'migration_journal'}))
      table: [
        for (final row in await db.customSelect('SELECT * FROM $table').get())
          Map.of(row.data),
      ],
  };

  /// [after] still has every value of [before]. Later steps may add columns;
  /// v8 drops `completion_xp`, and v5 and v6 backfill columns they add.
  void expectKept(
    Map<String, List<Map<String, Object?>>> before,
    Map<String, List<Map<String, Object?>>> after,
  ) {
    for (final MapEntry(key: table, value: rows) in before.entries) {
      expect(after[table], hasLength(rows.length), reason: table);
      for (final (index, row) in rows.indexed) {
        final kept = Map.of(row)..remove('completion_xp');
        final actual = after[table]![index];
        expect(
          {for (final column in kept.keys) column: actual[column]},
          kept,
          reason: table,
        );
      }
    }
  }

  Future<List<String>> indexColumns(FoundationDatabase db, String index) async {
    final rows = await db.customSelect('PRAGMA index_info($index)').get();
    return [for (final row in rows) row.read<String>('name')];
  }

  Future<void> expectFocusSchema(FoundationDatabase db) async {
    expect(await tableNames(db), schemaTables(15));
    final columns = await db
        .customSelect('PRAGMA table_info(focus_sessions)')
        .get();
    // Column name: (type, not null, position in the primary key).
    expect(
      {
        for (final row in columns)
          row.read<String>('name'): (
            row.read<String>('type'),
            row.read<int>('notnull') == 1,
            row.read<int>('pk'),
          ),
      },
      {
        'account_id': ('TEXT', true, 1),
        'session_id': ('TEXT', true, 2),
        'duration_minutes': ('INTEGER', true, 0),
        'task_id': ('TEXT', false, 0),
        'task_title': ('TEXT', false, 0),
        'completed_at': ('TEXT', true, 0),
        'local_date': ('TEXT', true, 0),
        'local_offset_minutes': ('INTEGER', true, 0),
      },
    );
    expect(await indexColumns(db, 'focus_sessions_owner_completed'), [
      'account_id',
      'completed_at',
      'session_id',
    ]);
    expect(await indexColumns(db, 'focus_sessions_owner_day'), [
      'account_id',
      'local_date',
    ]);
  }

  const insertSession =
      'INSERT INTO focus_sessions (account_id, session_id, '
      'duration_minutes, completed_at, local_date, local_offset_minutes) '
      "VALUES ('owner', 'session-1', 25, '2026-11-24T10:25:00.000000Z', "
      "'2026-11-24', 120)";

  test('the schema is v12, and v12 only adds focus_sessions', () {
    expect(kFoundationSchemaVersion, 15);
    expect(schemaTables(12).difference(schemaTables(11)), {'focus_sessions'});
    expect(schemaTables(11).difference(schemaTables(12)), isEmpty);
  });

  for (var version = 1; version <= 11; version++) {
    test('v$version upgrades to v12, keeps every row and restarts', () async {
      final temp = TemporaryDatabasePath();
      FoundationDatabase? db;
      try {
        final path = temp.allocate();
        db = await openHistoricalSchema(path, key, version);
        final before = await contents(db, version);
        // Guards the seed: an empty table would prove nothing.
        expect(
          before.entries
              .where((table) => table.value.isEmpty)
              .map((t) => t.key),
          everyElement(
            isIn({
              'foundation_audit_log',
              'mind_map_node_records',
              'mind_map_side_links',
              'prayer_device_preferences',
            }),
          ),
        );
        await db.close();

        db = await FoundationDatabase.openEncrypted(path: path, key: key);
        expect(db.schemaVersion, 15);
        expect(await db.journalStatusFor(15), 'completed');
        await expectFocusSchema(db);
        expectKept(before, await contents(db, version));
        await db.rawExecute(insertSession);
        await db.close();

        // A restart runs no migration and keeps the old and new rows.
        db = await FoundationDatabase.openEncrypted(
          path: path,
          key: key,
          testMigrationHook: (migrator, from, to, step) async =>
              fail('a restart ran migration step $step'),
        );
        expectKept(before, await contents(db, version));
        expect(
          await db.rawScalar('SELECT session_id FROM focus_sessions'),
          'session-1',
        );
      } finally {
        await db?.close();
        temp.dispose();
      }
    });
  }

  test('a fresh v12 has focus_sessions with its two indexes', () async {
    final temp = TemporaryDatabasePath();
    final db = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: key,
    );
    try {
      expect(db.schemaVersion, 15);
      expect(await db.journalStatusFor(15), 'completed');
      await expectFocusSchema(db);
    } finally {
      await db.close();
      temp.dispose();
    }
  });

  test('v11 to v12 runs only the v12 step, once', () async {
    final temp = TemporaryDatabasePath();
    FoundationDatabase? db;
    try {
      final path = temp.allocate();
      db = await openHistoricalSchema(path, key, 11);
      await db.close();
      final steps = <String>[];
      db = await FoundationDatabase.openEncrypted(
        path: path,
        key: key,
        testMigrationHook: (migrator, from, to, step) async =>
            steps.add('$from>$to@$step'),
      );
      expect(steps, ['11>15@12', '11>15@13', '11>15@14', '11>15@15']);
    } finally {
      await db?.close();
      temp.dispose();
    }
  });

  test('a v12 step that fails halfway keeps v11 readable, and the next '
      'upgrade finishes it', () async {
    final temp = TemporaryDatabasePath();
    FoundationDatabase? db;
    try {
      final path = temp.allocate();
      db = await openHistoricalSchema(path, key, 11);
      final before = await contents(db, 11);
      await db.close();
      db = null;

      await expectLater(
        FoundationDatabase.openEncrypted(
          path: path,
          key: key,
          testMigrationHook: (migrator, from, to, step) async {
            if (step != 12) return;
            // Drift runs no transaction around a migration, so a step that
            // fails after creating the table leaves the table behind.
            await migrator.createTable(
              (migrator.database as FoundationDatabase).focusSessions,
            );
            throw StateError('injected v12 failure');
          },
        ),
        throwsA(
          isA<AppFailure>()
              .having(
                (failure) => failure.category,
                'category',
                AppFailureCategory.migration,
              )
              .having((failure) => failure.recoverable, 'recoverable', isTrue),
        ),
      );

      db = await FoundationDatabase.openEncrypted(
        path: path,
        key: key,
        schemaVersion: 11,
      );
      expectKept(before, await contents(db, 11));
      expect(await db.journalStatusFor(15), 'failed');
      expect(await indexColumns(db, 'focus_sessions_owner_day'), isEmpty);
      await db.close();

      db = await FoundationDatabase.openEncrypted(path: path, key: key);
      expect(await db.journalStatusFor(15), 'recovered');
      await expectFocusSchema(db);
      expectKept(before, await contents(db, 11));
    } finally {
      await db?.close();
      temp.dispose();
    }
  });
}
