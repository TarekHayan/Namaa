import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';

import '../../../../support/foundation_test_support.dart';
import '../../../../support/schema_history_support.dart';

/// 011 T006: schema v15 adds the projects and project_items tables, three
/// nullable place columns and an index to the tasks, and makes the task day
/// nullable through a table rebuild that keeps every row and index.
void main() {
  final key = List<int>.generate(32, (index) => index + 150);

  const placeColumns = ['project_id', 'branch_id', 'sort_key'];

  Future<List<Map<String, Object?>>> info(
    FoundationDatabase db,
    String table,
  ) async => [
    for (final row in await db.customSelect('PRAGMA table_info($table)').get())
      row.data,
  ];

  Future<Set<String>> indexNames(FoundationDatabase db, String table) async => {
    for (final row
        in await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'index' "
              "AND tbl_name = '$table' AND name NOT LIKE 'sqlite_%'",
            )
            .get())
      row.read<String>('name'),
  };

  const richTask =
      'INSERT INTO task_records (account_id, task_id, title, scheduled_date, '
      'category, quadrant, checklist_json, focus_minutes, '
      'focus_short_break_minutes, focus_long_break_minutes, '
      'focus_long_break_every, estimated_duration_minutes, created_at, '
      "updated_at) VALUES ('owner', 'rich-task', 'with steps and plan', "
      "'2026-11-16', 'work', 'urgent_important', "
      '\'[{"id":"s1","text":"step","completed":false,"order":0}]\', 25, 5, '
      '15, 4, 50, 1763200000, 1763200000)';

  const linkedIdea =
      'INSERT INTO mind_map_node_records (account_id, map_id, node_id, kind, '
      'title, x, y, status, priority, appearance_json, task_id, revision_id, '
      "created_at, updated_at) VALUES ('owner', 'old-map', 'idea', 'task', "
      "'Idea', 1.5, -2.0, 'notStarted', 'medium', '{}', 'rich-task', 'rev', "
      "'2026-11-15T10:00:00.000000Z', '2026-11-15T10:00:00.000000Z')";

  Future<void> expectV14DataKept(FoundationDatabase db) async {
    final tasks = {
      for (final row
          in await db.customSelect('SELECT * FROM task_records').get())
        row.read<String>('task_id'): row.data,
    };
    expect(tasks['old-task']!['title'], 'legacy task');
    expect(tasks['old-task']!['scheduled_date'], '2026-11-15');
    expect(tasks['old-task']!['project_id'], isNull);
    expect(tasks['old-task']!['branch_id'], isNull);
    expect(tasks['old-task']!['sort_key'], isNull);
    final rich = tasks['rich-task']!;
    expect(rich['checklist_json'], contains('"s1"'));
    expect(rich['focus_minutes'], 25);
    expect(rich['focus_long_break_every'], 4);
    expect(rich['estimated_duration_minutes'], 50);
    expect(
      await db.rawScalar('SELECT operation_id FROM pending_changes'),
      'old-op',
    );
    expect(
      await db.rawScalar('SELECT task_id FROM mind_map_node_records'),
      'rich-task',
    );
    expect(await db.rawScalar('SELECT source_id FROM xp_awards'), 'old-task');
  }

  test('the schema is v15 and v15 adds the two project tables', () {
    expect(kFoundationSchemaVersion, 15);
    expect(schemaTables(15), {
      ...schemaTables(14),
      'projects',
      'project_items',
    });
  });

  test('v14 upgrades to v15 and keeps every task, plan and link', () async {
    final temp = TemporaryDatabasePath();
    FoundationDatabase? db;
    try {
      final path = temp.allocate();
      db = await openHistoricalSchema(path, key, 14);
      expect(
        (await info(
          db,
          'task_records',
        )).firstWhere((c) => c['name'] == 'scheduled_date')['notnull'],
        1,
      );
      for (final column in placeColumns) {
        expect(
          (await info(db, 'task_records')).map((c) => c['name']),
          isNot(contains(column)),
        );
      }
      final before = await indexNames(db, 'task_records');
      await db.rawExecute(richTask);
      await db.rawExecute(linkedIdea);
      await db.close();

      final steps = <String>[];
      db = await FoundationDatabase.openEncrypted(
        path: path,
        key: key,
        testMigrationHook: (migrator, from, to, step) async =>
            steps.add('$from>$to@$step'),
      );
      expect(steps, ['14>15@15']);
      expect(db.schemaVersion, 15);
      expect(await db.journalStatusFor(15), 'completed');
      expect(await tableNames(db), schemaTables(15));
      expect(
        (await info(
          db,
          'task_records',
        )).firstWhere((c) => c['name'] == 'scheduled_date')['notnull'],
        0,
      );
      expect(await indexNames(db, 'task_records'), {
        ...before,
        'task_records_account_project',
      });
      await expectV14DataKept(db);

      // The day can now be null, and a place is stored.
      await db.rawExecute(
        "UPDATE task_records SET scheduled_date = NULL, project_id = 'p1', "
        "branch_id = 'b1', sort_key = 1.5 WHERE task_id = 'old-task'",
      );
      expect(await db.rawScalar('SELECT count(*) FROM projects'), 0);
      expect(await db.rawScalar('SELECT count(*) FROM project_items'), 0);
      await db.close();

      // A restart runs no migration and keeps the place.
      db = await FoundationDatabase.openEncrypted(
        path: path,
        key: key,
        testMigrationHook: (migrator, from, to, step) async =>
            fail('a restart ran migration step $step'),
      );
      expect(
        await db.rawScalar(
          "SELECT sort_key FROM task_records WHERE task_id = 'old-task'",
        ),
        1.5,
      );
    } finally {
      await db?.close();
      temp.dispose();
    }
  });

  for (var version = 4; version <= 13; version++) {
    test('v$version upgrades to v15 and keeps its tasks', () async {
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
          await db.rawScalar('SELECT project_id FROM task_records'),
          isNull,
        );
        expect(await tableNames(db), schemaTables(15));
      } finally {
        await db?.close();
        temp.dispose();
      }
    });
  }

  test(
    'a failed step keeps the v14 data and journals it, then a reopen recovers',
    () async {
      final temp = TemporaryDatabasePath();
      FoundationDatabase? db;
      try {
        final path = temp.allocate();
        db = await openHistoricalSchema(path, key, 14);
        await db.rawExecute(richTask);
        await db.rawExecute(linkedIdea);
        await db.close();

        await expectLater(
          FoundationDatabase.openEncrypted(
            path: path,
            key: key,
            testMigrationHook: (migrator, from, to, step) async {
              if (step == 15) throw Exception('injected migration failure');
            },
          ),
          throwsA(
            isA<AppFailure>()
                .having(
                  (f) => f.category,
                  'category',
                  AppFailureCategory.migration,
                )
                .having((f) => f.recoverable, 'recoverable', isTrue),
          ),
        );

        final old = await FoundationDatabase.openEncrypted(
          path: path,
          key: key,
          schemaVersion: 14,
        );
        expect(await tableNames(old), schemaTables(14));
        expect(await old.rawScalar('SELECT count(*) FROM task_records'), 2);
        expect(
          await old.rawScalar(
            'SELECT version FROM migration_journal '
            "WHERE status = 'failed' ORDER BY started_at DESC LIMIT 1",
          ),
          15,
        );
        await old.close();

        db = await FoundationDatabase.openEncrypted(path: path, key: key);
        expect(db.schemaVersion, 15);
        expect(await db.journalStatusFor(15), 'recovered');
        await expectV14DataKept(db);
      } finally {
        await db?.close();
        temp.dispose();
      }
    },
  );

  test(
    'a fresh v15 has the place columns, a nullable day and the tables',
    () async {
      final temp = TemporaryDatabasePath();
      final db = await FoundationDatabase.openEncrypted(
        path: temp.allocate(),
        key: key,
      );
      try {
        final columns = await info(db, 'task_records');
        for (final column in placeColumns) {
          expect(columns.map((c) => c['name']), contains(column));
        }
        expect(
          columns.firstWhere((c) => c['name'] == 'scheduled_date')['notnull'],
          0,
        );
        expect(
          await tableNames(db),
          containsAll(['projects', 'project_items']),
        );
        expect(await indexNames(db, 'project_items'), {
          'project_items_owner_project',
          'project_items_owner_updated',
        });
      } finally {
        await db.close();
        temp.dispose();
      }
    },
  );
}
