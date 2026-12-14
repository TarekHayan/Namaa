import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';

import '../../../../support/foundation_test_support.dart';
import '../../../../support/schema_history_support.dart';

/// 010 T144: schema v14 adds four nullable focus-plan columns to the tasks.
/// Every older schema keeps its rows, an existing task has no plan, and the
/// columns take a plan.
void main() {
  final key = List<int>.generate(32, (index) => index + 140);

  const planColumns = [
    'focus_minutes',
    'focus_short_break_minutes',
    'focus_long_break_minutes',
    'focus_long_break_every',
  ];

  Future<List<String>> taskColumns(FoundationDatabase db) async => [
    for (final row
        in await db.customSelect('PRAGMA table_info(task_records)').get())
      row.read<String>('name'),
  ];

  test('the schema is v14 and v14 adds only the four plan columns', () {
    expect(kFoundationSchemaVersion, 15);
    expect(schemaTables(14), schemaTables(13));
  });

  test('v13 upgrades to v14, keeps the tasks and adds null plans', () async {
    final temp = TemporaryDatabasePath();
    FoundationDatabase? db;
    try {
      final path = temp.allocate();
      db = await openHistoricalSchema(path, key, 13);
      for (final column in planColumns) {
        expect(await taskColumns(db), isNot(contains(column)));
      }
      await db.close();

      final steps = <String>[];
      db = await FoundationDatabase.openEncrypted(
        path: path,
        key: key,
        testMigrationHook: (migrator, from, to, step) async =>
            steps.add('$from>$to@$step'),
      );
      expect(steps, ['13>15@14', '13>15@15']);
      expect(db.schemaVersion, 15);
      expect(await db.journalStatusFor(15), 'completed');
      for (final column in planColumns) {
        expect(await taskColumns(db), contains(column));
      }
      final row =
          (await db.customSelect('SELECT * FROM task_records').getSingle())
              .data;
      expect(row['title'], 'legacy task');
      for (final column in planColumns) {
        expect(row[column], isNull);
      }

      await db.rawExecute(
        'UPDATE task_records SET focus_minutes = 25, '
        'focus_short_break_minutes = 5, focus_long_break_minutes = 15, '
        'focus_long_break_every = 4',
      );
      await db.close();

      // A restart runs no migration and keeps the plan.
      db = await FoundationDatabase.openEncrypted(
        path: path,
        key: key,
        testMigrationHook: (migrator, from, to, step) async =>
            fail('a restart ran migration step $step'),
      );
      expect(await db.rawScalar('SELECT focus_minutes FROM task_records'), 25);
      expect(
        await db.rawScalar('SELECT focus_long_break_every FROM task_records'),
        4,
      );
    } finally {
      await db?.close();
      temp.dispose();
    }
  });

  for (var version = 4; version <= 12; version++) {
    test('v$version upgrades to v14 and keeps its tasks', () async {
      final temp = TemporaryDatabasePath();
      FoundationDatabase? db;
      try {
        final path = temp.allocate();
        db = await openHistoricalSchema(path, key, version);
        await db.close();
        db = await FoundationDatabase.openEncrypted(path: path, key: key);
        expect(db.schemaVersion, 15);
        expect(
          await db.rawScalar('SELECT title FROM task_records'),
          'legacy task',
        );
        expect(
          await db.rawScalar('SELECT focus_minutes FROM task_records'),
          isNull,
        );
      } finally {
        await db?.close();
        temp.dispose();
      }
    });
  }

  test('a fresh v14 has the four plan columns', () async {
    final temp = TemporaryDatabasePath();
    final db = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: key,
    );
    try {
      for (final column in planColumns) {
        expect(await taskColumns(db), contains(column));
      }
    } finally {
      await db.close();
      temp.dispose();
    }
  });
}
