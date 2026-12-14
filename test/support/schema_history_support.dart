/// Builds databases in the physical shape of an older schema version, for
/// the migration tests.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';

final _fixtures =
    (jsonDecode(
              File(
                'test/fixtures/prayer/migrations/schema_versions.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>)
        .map(
          (key, value) =>
              MapEntry(int.parse(key), value as Map<String, dynamic>),
        );

/// The tables of schema [version]. The fixture lists the Drift tables; the
/// annual timetables (v9+) are created by a custom statement.
Set<String> schemaTables(int version) => {
  ...(_fixtures[version]!['tables'] as List<dynamic>).cast<String>(),
  if (version >= 9) 'prayer_annual_timetables',
};

Future<Set<String>> tableNames(FoundationDatabase db) async => {
  for (final row
      in await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name NOT LIKE 'sqlite_%'",
          )
          .get())
    row.read<String>('name'),
};

/// One row for every table of [version] that holds user data.
Future<void> _seed(FoundationDatabase db, int version) async {
  const at = "'2026-11-15T10:00:00Z'";
  final rows = <String, (int, String)>{
    'foundation_preferences': (
      1,
      '("key", value, updated_at) VALUES (\'locale\', \'ar\', 1763200000)',
    ),
    'local_records': (
      1,
      '(record_id, account_id, payload, version_timestamp, sync_state, '
          "updated_at) VALUES ('probe', 'owner', 'payload', 1763200000, 0, "
          '1763200000)',
    ),
    'pending_changes': (
      1,
      '(operation_id, account_id, entity_type, entity_id, kind, state, '
          'serialized_change, created_at, version_timestamp) VALUES '
          "('old-op', 'owner', 'foundation_record', 'probe', 0, 0, "
          "'old-outbox', 1763200000, 1763200000)",
    ),
    'conflict_records': (
      1,
      '(conflict_id, account_id, entity_type, entity_id, active_source, '
          'active_timestamp, active_payload, retained_source, '
          'retained_timestamp, retained_payload, detected_at) VALUES '
          "('old-conflict', 'owner', 'foundation_record', 'probe', 0, "
          "1763200000, '{}', 1, 1763200000, '{}', 1763200000)",
    ),
    'task_records': (
      3,
      '(account_id, task_id, title, scheduled_date, category, quadrant, '
          "created_at, updated_at) VALUES ('owner', 'old-task', "
          "'legacy task', '2026-11-15', 'work', 'important_urgent', "
          '1763200000, 1763200000)',
    ),
    'xp_awards': (
      3,
      '(account_id, source, source_id, amount, awarded_at) VALUES '
          "('owner', 'task_done', 'old-task', 20, 1763200000)",
    ),
    'habit_records': (
      4,
      '(account_id, habit_id, name, schedule_revisions_json, created_at, '
          "updated_at) VALUES ('owner', 'old-habit', 'legacy habit', "
          "'[]', 1763200000, 1763200000)",
    ),
    'habit_day_records': (
      4,
      '(account_id, habit_id, local_date, completed_at, earned_while_due, '
          'recorded_utc_offset_minutes, updated_at) VALUES '
          "('owner', 'old-habit', '2026-11-15', 1763200000, 1, 120, "
          '1763200000)',
    ),
    'mind_map_records': (
      5,
      '(account_id, map_id, title, central_node_id, settings_json, '
          "revision_id, created_at, updated_at) VALUES ('owner', "
          "'old-map', 'legacy map', 'old-node', '{}', 'revision', "
          '1763200000, 1763200000)',
    ),
    'mind_map_parent_slots': (
      5,
      '(account_id, map_id, child_node_id, parent_node_id, '
          "appearance_json, revision_id, updated_at) VALUES ('owner', "
          "'old-map', 'old-child', 'old-node', '{}', 'revision', "
          '1763200000)',
    ),
    'prayer_reports': (
      8,
      '(account_id, local_date, prayer_name, report_id, status, '
          'recorded_zone_id, recorded_offset_minutes, created_at, '
          "updated_at) VALUES ('owner', '2026-11-15', 'fajr', "
          "'old-report', 'pending', 'Africa/Cairo', 120, $at, $at)",
    ),
    'prayer_annual_timetables': (
      9,
      '(account_id, context_key, calendar_year, days_json, fetched_at) '
          "VALUES ('owner', 'cairo', 2026, '[]', $at)",
    ),
    'adhkar_item_counts': (
      10,
      '(account_id, adhkar_day, item_id, record_id, catalog_version, '
          'list, count, created_at, updated_at) VALUES '
          "('owner', '2026-11-15', 'm1', 'rec-m1', 1, 'morning', 1, "
          '$at, $at)',
    ),
    'qiyam_nights': (
      10,
      '(account_id, night_date, record_id, performed, rakahs, witr, '
          'recorded_zone_id, recorded_offset_minutes, created_at, '
          "updated_at) VALUES ('owner', '2026-11-15', 'rec-night', 1, 8, "
          "1, 'Africa/Cairo', 120, $at, $at)",
    ),
    'my_adhkar_items': (
      11,
      '(account_id, item_id, text, created_at, updated_at) VALUES '
          "('owner', 'my-item', 'placeholder text', $at, $at)",
    ),
    'my_adhkar_groups': (
      11,
      '(account_id, group_id, name, created_at, updated_at) VALUES '
          "('owner', 'my-group', 'placeholder group', $at, $at)",
    ),
    'my_adhkar_item_groups': (
      11,
      '(account_id, item_id, group_id, added_at) VALUES '
          "('owner', 'my-item', 'my-group', $at)",
    ),
  };
  for (final MapEntry(key: table, value: (since, values)) in rows.entries) {
    if (version >= since) {
      await db.rawExecute('INSERT INTO $table $values');
    }
  }
}

/// Opens a new file at [path] in the physical shape of schema [version]
/// (a fresh create always has the latest tables) and seeds it.
Future<FoundationDatabase> openHistoricalSchema(
  String path,
  List<int> key,
  int version,
) async {
  final db = await FoundationDatabase.openEncrypted(
    path: path,
    key: key,
    schemaVersion: version,
  );
  try {
    final tables = schemaTables(version);
    for (final table in (await tableNames(db)).difference(tables)) {
      await db.rawExecute('DROP TABLE $table');
    }
    final fixture = _fixtures[version]!;
    if (tables.contains('task_records') && fixture['taskTransition'] == false) {
      await db.rawExecute(
        'ALTER TABLE task_records DROP COLUMN completion_changed_at',
      );
    }
    if (tables.contains('habit_day_records') &&
        fixture['habitCounter'] == false) {
      await db.rawExecute(
        'ALTER TABLE habit_day_records DROP COLUMN daily_count',
      );
    }
    if (version < 13 && tables.contains('mind_map_node_records')) {
      // Added in v13: the Task step an idea is linked to.
      await db.rawExecute(
        'ALTER TABLE mind_map_node_records DROP COLUMN step_id',
      );
    }
    if (version < 14 && tables.contains('task_records')) {
      // Added in v14: the task's own focus settings.
      for (final column in const [
        'focus_minutes',
        'focus_short_break_minutes',
        'focus_long_break_minutes',
        'focus_long_break_every',
      ]) {
        await db.rawExecute('ALTER TABLE task_records DROP COLUMN $column');
      }
    }
    if (version < 15 && tables.contains('task_records')) {
      // Added in v15: the project place, and a nullable day. Rebuild the
      // table with its v14 shape (scheduled_date NOT NULL).
      await db.rawExecute('DROP INDEX IF EXISTS task_records_account_project');
      for (final column in const ['project_id', 'branch_id', 'sort_key']) {
        await db.rawExecute('ALTER TABLE task_records DROP COLUMN $column');
      }
      final create = await db.rawScalar(
        "SELECT sql FROM sqlite_master WHERE name = 'task_records'",
      );
      final indexes = [
        for (final row
            in await db
                .customSelect(
                  "SELECT sql FROM sqlite_master WHERE type = 'index' "
                  "AND tbl_name = 'task_records' AND sql IS NOT NULL",
                )
                .get())
          row.read<String>('sql'),
      ];
      final notNull = (create! as String).replaceFirst(
        RegExp(r'"?scheduled_date"? TEXT NULL'),
        'scheduled_date TEXT NOT NULL',
      );
      expect(notNull, isNot(create), reason: 'scheduled_date was nullable');
      await db.rawExecute(
        'ALTER TABLE task_records RENAME TO task_records_v15',
      );
      for (final sql in indexes) {
        final name = RegExp(r'INDEX (\S+) ON').firstMatch(sql)!.group(1)!;
        await db.rawExecute('DROP INDEX $name');
      }
      await db.rawExecute(notNull);
      await db.rawExecute(
        'INSERT INTO task_records SELECT * FROM task_records_v15',
      );
      await db.rawExecute('DROP TABLE task_records_v15');
      for (final sql in indexes) {
        await db.rawExecute(sql);
      }
    }
    if (fixture['outboxBase'] == false) {
      await db.rawExecute(
        'ALTER TABLE pending_changes DROP COLUMN base_updated_at',
      );
    }
    if (fixture['taskXp'] == true) {
      await db.rawExecute(
        'ALTER TABLE task_records ADD COLUMN completion_xp INTEGER',
      );
    }
    expect(await tableNames(db), tables, reason: 'installed v$version tables');
    await _seed(db, version);
    return db;
  } catch (_) {
    // Otherwise the open file hides this error when it is deleted.
    await db.close();
    rethrow;
  }
}
