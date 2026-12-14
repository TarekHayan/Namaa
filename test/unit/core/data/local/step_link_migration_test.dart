import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';

import '../../../../support/foundation_test_support.dart';
import '../../../../support/schema_history_support.dart';

/// 010 T139: schema v13 adds the nullable `step_id` to the mind map ideas
/// (an idea linked to a Task step). Every older schema keeps its rows, an
/// existing idea gets a null step, and the column takes a step id.
void main() {
  final key = List<int>.generate(32, (index) => index + 130);

  const insertNode =
      'INSERT INTO mind_map_node_records (account_id, map_id, node_id, kind, '
      'title, x, y, status, priority, appearance_json, task_id, revision_id, '
      "created_at, updated_at) VALUES ('owner', 'map', 'idea', 'mainIdea', "
      "'Old idea', 1.5, -2.0, 'notStarted', 'medium', '{}', 'task-1', 'rev', "
      "'2026-11-15T10:00:00.000000Z', '2026-11-15T10:00:00.000000Z')";

  Future<List<String>> nodeColumns(FoundationDatabase db) async => [
    for (final row
        in await db
            .customSelect('PRAGMA table_info(mind_map_node_records)')
            .get())
      row.read<String>('name'),
  ];

  test('the schema is v14 and v13 added only the step_id column', () {
    expect(kFoundationSchemaVersion, 15);
    expect(schemaTables(13), schemaTables(12));
  });

  test(
    'v12 upgrades to v13, keeps the ideas and adds a null step_id',
    () async {
      final temp = TemporaryDatabasePath();
      FoundationDatabase? db;
      try {
        final path = temp.allocate();
        db = await openHistoricalSchema(path, key, 12);
        expect(await nodeColumns(db), isNot(contains('step_id')));
        await db.rawExecute(insertNode);
        await db.close();

        final steps = <String>[];
        db = await FoundationDatabase.openEncrypted(
          path: path,
          key: key,
          testMigrationHook: (migrator, from, to, step) async =>
              steps.add('$from>$to@$step'),
        );
        expect(steps, ['12>15@13', '12>15@14', '12>15@15']);
        expect(db.schemaVersion, 15);
        expect(await db.journalStatusFor(15), 'completed');
        expect(await nodeColumns(db), contains('step_id'));
        final row =
            (await db
                    .customSelect('SELECT * FROM mind_map_node_records')
                    .getSingle())
                .data;
        expect(row['title'], 'Old idea');
        expect(row['task_id'], 'task-1');
        expect(row['x'], 1.5);
        expect(row['step_id'], isNull);

        await db.rawExecute(
          "UPDATE mind_map_node_records SET step_id = 'step-1', task_id = NULL",
        );
        await db.close();

        // A restart runs no migration and keeps the step link.
        db = await FoundationDatabase.openEncrypted(
          path: path,
          key: key,
          testMigrationHook: (migrator, from, to, step) async =>
              fail('a restart ran migration step $step'),
        );
        expect(
          await db.rawScalar('SELECT step_id FROM mind_map_node_records'),
          'step-1',
        );
      } finally {
        await db?.close();
        temp.dispose();
      }
    },
  );

  for (var version = 8; version <= 11; version++) {
    test('v$version upgrades to v13 and keeps its mind maps', () async {
      final temp = TemporaryDatabasePath();
      FoundationDatabase? db;
      try {
        final path = temp.allocate();
        db = await openHistoricalSchema(path, key, version);
        await db.rawExecute(insertNode);
        await db.close();
        db = await FoundationDatabase.openEncrypted(path: path, key: key);
        expect(db.schemaVersion, 15);
        expect(
          await db.rawScalar('SELECT title FROM mind_map_node_records'),
          'Old idea',
        );
        expect(
          await db.rawScalar('SELECT step_id FROM mind_map_node_records'),
          isNull,
        );
      } finally {
        await db?.close();
        temp.dispose();
      }
    });
  }

  test('a fresh v13 has the step_id column', () async {
    final temp = TemporaryDatabasePath();
    final db = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: key,
    );
    try {
      expect(await nodeColumns(db), contains('step_id'));
    } finally {
      await db.close();
      temp.dispose();
    }
  });
}
