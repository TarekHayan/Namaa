/// Encrypted Drift database for Foundation-owned data.
///
/// The database is the local source of truth; it is opened with a key
/// obtained from the Credential Vault (never from preferences, tables, logs,
/// or failure records). SQLite3MultipleCiphers encryption is bundled through
/// the `sqlite3` build hooks (`source: sqlite3mc`) and enabled with the
/// SQLCipher-compatible `PRAGMA key`.
///
/// Migration guarantees (contracts/local-persistence.md): migrations run
/// automatically before account data is served; a failed migration retains
/// prior data and writes a non-secret Migration Journal outcome; a later
/// clean upgrade marks the failed attempt recovered.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/values/foundation_sync_state.dart';
import 'package:namma_project/core/domain/values/version_source.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

part 'foundation_database.g.dart';

/// Current schema version of the Foundation database.
const int kFoundationSchemaVersion = 15;

/// Vault key under which the database key material is protected.
const String kDatabaseKeyVaultName = 'foundation.db.key';

/// Message keys for database outcomes (Arabic and English resources exist).
const String kDatabaseUnreadableMessageKey = 'foundation.database.unreadable';
const String kMigrationRecoverableMessageKey =
    'foundation.migration.recoverable';

// ---------------------------------------------------------------------------
// Tables
// ---------------------------------------------------------------------------

/// Foundation application preferences (the locale); non-secret only.
class FoundationPreferences extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Foundation verification records; payloads are encrypted at rest.
class LocalRecords extends Table {
  TextColumn get recordId => text()();
  TextColumn get accountId => text().nullable()();
  TextColumn get payload => text()();
  DateTimeColumn get versionTimestamp => dateTime()();
  IntColumn get syncState => intEnum<FoundationSyncState>()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {recordId};
}

/// The durable outbox of pending synchronization operations.
class PendingChanges extends Table {
  TextColumn get operationId => text()();
  TextColumn get accountId => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  IntColumn get kind => intEnum<ChangeKind>()();
  IntColumn get state => intEnum<PendingChangeState>()();
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  TextColumn get lastFailureSummary => text().nullable()();
  TextColumn get serializedChange => text()();
  TextColumn get acknowledgementId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get versionTimestamp => dateTime()();

  /// Version observed immediately before the local mutation.
  DateTimeColumn get baseUpdatedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {operationId};
}

/// Retained conflict records; the non-winning version stays visible.
class ConflictRecords extends Table {
  TextColumn get conflictId => text()();
  TextColumn get accountId => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  IntColumn get activeSource => intEnum<VersionSource>()();
  DateTimeColumn get activeTimestamp => dateTime()();
  TextColumn get activePayload => text()();
  IntColumn get retainedSource => intEnum<VersionSource>()();
  DateTimeColumn get retainedTimestamp => dateTime()();
  TextColumn get retainedPayload => text()();
  DateTimeColumn get detectedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {conflictId};
}

/// The automatic migration journal (non-secret outcomes only).
class MigrationJournal extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get version => integer()();
  TextColumn get status => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  TextColumn get recoveryDetail => text().nullable()();
}

/// Added in schema version 2; proves a data-preserving upgrade path.
class FoundationAuditLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get note => text()();
  DateTimeColumn get at => dateTime()();
}

/// Account-scoped canonical Task aggregates added in schema version 3.
///
/// Checklist items stay embedded in [checklistJson], while the fields needed
/// by list, matrix, history, overdue, and synchronization queries remain
/// ordinary columns. Dates and local wall-clock times are stored separately
/// so no device silently changes their calendar meaning.
@TableIndex(
  name: 'task_records_account_date',
  columns: {#accountId, #scheduledDate},
)
@TableIndex(
  name: 'task_records_account_category',
  columns: {#accountId, #category},
)
@TableIndex(
  name: 'task_records_account_quadrant',
  columns: {#accountId, #quadrant},
)
@TableIndex(
  name: 'task_records_account_completion',
  columns: {#accountId, #completedAt},
)
@TableIndex(
  name: 'task_records_account_updated',
  columns: {#accountId, #updatedAt},
)
@TableIndex(
  name: 'task_records_account_deleted',
  columns: {#accountId, #deletedAt},
)
@TableIndex(
  name: 'task_records_account_project',
  columns: {#accountId, #projectId},
)
class TaskRecords extends Table {
  TextColumn get accountId => text()();
  TextColumn get taskId => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();

  /// Nullable since schema version 15: a project task may have no day (011).
  TextColumn get scheduledDate => text().nullable()();
  TextColumn get scheduledTime => text().nullable()();
  DateTimeColumn get targetDeadline => dateTime().nullable()();
  IntColumn get targetDeadlineUtcOffsetMinutes => integer().nullable()();
  TextColumn get category => text()();
  TextColumn get quadrant => text()();
  IntColumn get estimatedDurationMinutes => integer().nullable()();

  /// Added in schema version 14: the task's own focus (Pomodoro) settings
  /// (010, 2026-12-13). All four are set together or all are null.
  IntColumn get focusMinutes => integer().nullable()();
  IntColumn get focusShortBreakMinutes => integer().nullable()();
  IntColumn get focusLongBreakMinutes => integer().nullable()();
  IntColumn get focusLongBreakEvery => integer().nullable()();

  /// Added in schema version 15: the task's place in a project (011).
  /// `project_id` and `sort_key` are set together; `branch_id` only with them.
  TextColumn get projectId => text().nullable()();
  TextColumn get branchId => text().nullable()();
  RealColumn get sortKey => real().nullable()();
  TextColumn get checklistJson =>
      text().withDefault(const Constant<String>('[]'))();
  DateTimeColumn get completedAt => dateTime().nullable()();

  /// Tasks owns this transition revision; map status projections only read it.
  DateTimeColumn get completionChangedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, taskId};
}

/// Immutable shared XP ledger rows introduced with the Task schema.
///
/// The composite key is the integrity boundary: a source entity can award XP
/// at most once for one account. Later phases add the first-insert behavior;
/// this table deliberately exposes no mutable XP balance.
class XpAwards extends Table {
  TextColumn get accountId => text()();
  TextColumn get source => text()();
  TextColumn get sourceId => text()();
  IntColumn get amount => integer()();
  DateTimeColumn get awardedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {accountId, source, sourceId};
}

/// Account-scoped Habit metadata and schedule history, introduced in v4.
///
/// A tombstone remains so queued operations and child days retain identity.
@TableIndex(
  name: 'habit_records_account_deleted',
  columns: {#accountId, #deletedAt},
)
@TableIndex(
  name: 'habit_records_account_updated',
  columns: {#accountId, #updatedAt},
)
class HabitRecords extends Table {
  TextColumn get accountId => text()();
  TextColumn get habitId => text()();
  TextColumn get name => text()();
  TextColumn get scheduleRevisionsJson => text()();
  IntColumn get reminderMinuteOfDay => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, habitId};
}

/// Independently versioned action for one immutable local calendar date.
@TableIndex(
  name: 'habit_day_records_account_habit_date',
  columns: {#accountId, #habitId, #localDate},
)
@TableIndex(
  name: 'habit_day_records_account_updated',
  columns: {#accountId, #updatedAt},
)
class HabitDayRecords extends Table {
  TextColumn get accountId => text()();
  TextColumn get habitId => text()();
  TextColumn get localDate => text()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  IntColumn get dailyCount => integer().withDefault(const Constant(0))();
  BoolColumn get earnedWhileDue => boolean()();
  TextColumn get earnedAgainstRevisionId => text().nullable()();
  IntColumn get recordedUtcOffsetMinutes => integer()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {accountId, habitId, localDate};
}

/// Independently synchronized map metadata. All graph keys include the owner.
@TableIndex(
  name: 'mind_map_records_owner_deleted',
  columns: {#accountId, #deletedAt},
)
@TableIndex(
  name: 'mind_map_records_owner_updated',
  columns: {#accountId, #updatedAt},
)
class MindMapRecords extends Table {
  TextColumn get accountId => text()();
  TextColumn get mapId => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get centralNodeId => text()();
  TextColumn get settingsJson => text()();
  TextColumn get revisionId => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, mapId};
}

/// Node content has its own revision so edits to distinct nodes can merge.
@TableIndex(
  name: 'mind_map_node_records_owner_map_deleted',
  columns: {#accountId, #mapId, #deletedAt},
)
@TableIndex(
  name: 'mind_map_node_records_owner_updated',
  columns: {#accountId, #updatedAt},
)
@TableIndex(
  name: 'mind_map_node_records_owner_task',
  columns: {#accountId, #taskId},
)
class MindMapNodeRecords extends Table {
  TextColumn get accountId => text()();
  TextColumn get mapId => text()();
  TextColumn get nodeId => text()();
  TextColumn get kind => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  RealColumn get x => real()();
  RealColumn get y => real()();
  TextColumn get status => text()();
  DateTimeColumn get statusChangedAt => dateTime().nullable()();
  TextColumn get priority => text()();
  TextColumn get appearanceJson => text()();
  TextColumn get taskId => text().nullable()();

  /// Added in schema version 13: the Task step this idea is linked to (010,
  /// «تحويل لخريطة ذهنية»). Null for an ordinary idea.
  TextColumn get stepId => text().nullable()();
  TextColumn get revisionId => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, mapId, nodeId};
}

/// One stable parent slot per child. Detaching tombstones this row.
@TableIndex(
  name: 'mind_map_parent_slots_owner_parent',
  columns: {#accountId, #mapId, #parentNodeId},
)
@TableIndex(
  name: 'mind_map_parent_slots_owner_updated',
  columns: {#accountId, #updatedAt},
)
class MindMapParentSlots extends Table {
  TextColumn get accountId => text()();
  TextColumn get mapId => text()();
  TextColumn get childNodeId => text()();
  TextColumn get parentNodeId => text()();
  TextColumn get appearanceJson => text()();
  TextColumn get revisionId => text()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, mapId, childNodeId};
}

/// Visual links use sorted endpoint IDs, independent of parent slots.
@TableIndex(
  name: 'mind_map_side_links_owner_first',
  columns: {#accountId, #mapId, #firstNodeId},
)
@TableIndex(
  name: 'mind_map_side_links_owner_second',
  columns: {#accountId, #mapId, #secondNodeId},
)
@TableIndex(
  name: 'mind_map_side_links_owner_updated',
  columns: {#accountId, #updatedAt},
)
class MindMapSideLinks extends Table {
  TextColumn get accountId => text()();
  TextColumn get mapId => text()();
  TextColumn get firstNodeId => text()();
  TextColumn get secondNodeId => text()();
  TextColumn get appearanceJson => text()();
  TextColumn get revisionId => text()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, mapId, firstNodeId, secondNodeId};
}

/// One encrypted, installation-local city/method choice per owner.
class PrayerDevicePreferences extends Table {
  TextColumn get accountId => text()();
  TextColumn get provider => text()();
  TextColumn get providerCityId => text()();
  TextColumn get cityName => text()();
  TextColumn get countryCode => text()();
  TextColumn get countryName => text()();
  TextColumn get adminName => text().nullable()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get timeZoneId => text()();
  TextColumn get calculationMethod => text()();
  IntColumn get revision => integer()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {accountId};
}

@TableIndex(name: 'prayer_reports_owner_day', columns: {#accountId, #localDate})
@TableIndex(
  name: 'prayer_reports_owner_version',
  columns: {#accountId, #updatedAt, #reportId},
)
@TableIndex(
  name: 'prayer_reports_owner_report',
  columns: {#accountId, #reportId},
  unique: true,
)
class PrayerReports extends Table {
  TextColumn get accountId => text()();
  TextColumn get localDate => text()();
  TextColumn get prayerName => text()();
  TextColumn get reportId => text()();
  TextColumn get status => text()();
  TextColumn get reportedCompletionAt => text().nullable()();
  TextColumn get recordedZoneId => text()();
  IntColumn get recordedOffsetMinutes => integer()();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();
  TextColumn get lastAcknowledgedUpdatedAt => text().nullable()();
  TextColumn get canonicalRewardConfirmedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, localDate, prayerName};
}

/// Added in schema version 10: one count row per (owner, Adhkar day, item).
/// A missing row means count 0; a reset to 0 is a persisted row. The count
/// bounds (0 <= count <= the catalog target) are enforced by the increment
/// command against the catalog version recorded on the row.
@TableIndex(
  name: 'adhkar_item_counts_owner_day_list',
  columns: {#accountId, #adhkarDay, #list},
)
@TableIndex(
  name: 'adhkar_item_counts_owner_version',
  columns: {#accountId, #updatedAt, #recordId},
)
@TableIndex(
  name: 'adhkar_item_counts_owner_record',
  columns: {#accountId, #recordId},
  unique: true,
)
class AdhkarItemCounts extends Table {
  TextColumn get accountId => text()();
  TextColumn get adhkarDay => text()();
  TextColumn get itemId => text()();
  TextColumn get recordId => text()();
  IntColumn get catalogVersion => integer()();
  TextColumn get list => text()();
  IntColumn get count => integer()();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();
  TextColumn get lastAcknowledgedUpdatedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, adhkarDay, itemId};
}

/// Added in schema version 10: one record per (owner, night). "No row" means
/// not recorded; `performed = false` is the explicit "No". The detail rules
/// (rakahs in {2, 4, 8, 11} exactly when performed, HH:mm times, note <= 500
/// characters, details cleared for "No") are enforced by the save command
/// and mirrored by migration 0016's check constraints.
@TableIndex(name: 'qiyam_nights_owner_night', columns: {#accountId, #nightDate})
@TableIndex(
  name: 'qiyam_nights_owner_version',
  columns: {#accountId, #updatedAt, #recordId},
)
@TableIndex(
  name: 'qiyam_nights_owner_record',
  columns: {#accountId, #recordId},
  unique: true,
)
class QiyamNights extends Table {
  TextColumn get accountId => text()();
  TextColumn get nightDate => text()();
  TextColumn get recordId => text()();
  BoolColumn get performed => boolean()();
  IntColumn get rakahs => integer().nullable()();
  BoolColumn get witr => boolean()();
  TextColumn get startTime => text().nullable()();
  TextColumn get endTime => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get recordedZoneId => text()();
  IntColumn get recordedOffsetMinutes => integer()();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();
  TextColumn get lastAcknowledgedUpdatedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, nightDate};
}

/// Added in schema version 11 (reshaped in place on 2026-11-16 — v11 was
/// never released): the user's own Adhkar entries (My Adhkar, FR-023). Each
/// entry is the text (1–2000 code points after trimming) and an optional
/// source (<= 500 code points, plain text, never opened). The field rules
/// are enforced by the commands and mirrored by migration 0017's check
/// constraints. The tombstone [deletedAt] is set once on delete and never
/// cleared: deletion is final (FR-025, FR-027).
@TableIndex(
  name: 'my_adhkar_items_owner_tab',
  columns: {#accountId, #deletedAt, #createdAt},
)
@TableIndex(
  name: 'my_adhkar_items_owner_version',
  columns: {#accountId, #updatedAt, #itemId},
)
class MyAdhkarItems extends Table {
  TextColumn get accountId => text()();
  TextColumn get itemId => text()();

  /// Named `text` in SQL (data-model.md); the Dart getter avoids drift's
  /// `Table.text` builder name.
  TextColumn get content => text().named('text')();
  TextColumn get source => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();
  TextColumn get lastAcknowledgedUpdatedAt => text().nullable()();
  TextColumn get deletedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, itemId};
}

/// Added in schema version 11 (reshaped 2026-11-16): the named groups of
/// the personal collection (FR-028). The name is 1–60 code points after
/// trimming and need not be unique. The tombstone is final. The generated
/// row class is named `MyAdhkarGroupRow` so it never collides with the
/// domain's `MyAdhkarGroup`.
@DataClassName('MyAdhkarGroupRow')
@TableIndex(
  name: 'my_adhkar_groups_owner_tab',
  columns: {#accountId, #deletedAt, #createdAt},
)
@TableIndex(
  name: 'my_adhkar_groups_owner_version',
  columns: {#accountId, #updatedAt, #groupId},
)
class MyAdhkarGroups extends Table {
  TextColumn get accountId => text()();
  TextColumn get groupId => text()();
  TextColumn get name => text()();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();
  TextColumn get lastAcknowledgedUpdatedAt => text().nullable()();
  TextColumn get deletedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, groupId};
}

/// Added in schema version 11 (reshaped 2026-11-16): the membership join.
/// An entry belongs to at least one live group and may belong to several;
/// [addedAt] is the entry's order inside that group and is kept when the
/// entry is saved again with the same group. The membership set is part of
/// the entry's version and is written in the same transaction as the entry.
@TableIndex(
  name: 'my_adhkar_item_groups_owner_group',
  columns: {#accountId, #groupId, #addedAt},
)
class MyAdhkarItemGroups extends Table {
  TextColumn get accountId => text()();
  TextColumn get itemId => text()();
  TextColumn get groupId => text()();
  TextColumn get addedAt => text()();

  @override
  Set<Column> get primaryKey => {accountId, itemId, groupId};
}

/// Added in schema version 12: the completed focus sessions (010). A row is
/// immutable: it is only ever inserted (or ignored), never updated or deleted,
/// so it has no sync columns; the outbox row tracks its acknowledgement. The
/// field rules are enforced by the domain's `FocusSession` and mirrored by
/// migration 0018's check constraints. The generated row class is named
/// `FocusSessionRow` so it never collides with that domain class.
@DataClassName('FocusSessionRow')
@TableIndex(
  name: 'focus_sessions_owner_completed',
  columns: {#accountId, #completedAt, #sessionId},
)
@TableIndex(name: 'focus_sessions_owner_day', columns: {#accountId, #localDate})
class FocusSessions extends Table {
  TextColumn get accountId => text()();
  TextColumn get sessionId => text()();
  IntColumn get durationMinutes => integer()();
  TextColumn get taskId => text().nullable()();
  TextColumn get taskTitle => text().nullable()();

  /// UTC ISO-8601 with microseconds, so text order is time order.
  TextColumn get completedAt => text()();
  TextColumn get localDate => text()();
  IntColumn get localOffsetMinutes => integer()();

  @override
  Set<Column> get primaryKey => {accountId, sessionId};
}

/// Added in schema version 15: projects (011). The generated row class is
/// named `ProjectRow` so it never collides with the domain `Project`.
@DataClassName('ProjectRow')
@TableIndex(name: 'projects_owner_updated', columns: {#accountId, #updatedAt})
@TableIndex(name: 'projects_owner_deleted', columns: {#accountId, #deletedAt})
class Projects extends Table {
  TextColumn get accountId => text()();
  TextColumn get projectId => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();

  /// A local day, `YYYY-MM-DD`.
  TextColumn get startDate => text().nullable()();
  DateTimeColumn get deadline => dateTime().nullable()();
  IntColumn get deadlineUtcOffsetMinutes => integer().nullable()();
  TextColumn get linkedMapId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, projectId};
}

/// Added in schema version 15: the branches and notes of a project (011).
@DataClassName('ProjectItemRow')
@TableIndex(
  name: 'project_items_owner_project',
  columns: {#accountId, #projectId},
)
@TableIndex(
  name: 'project_items_owner_updated',
  columns: {#accountId, #updatedAt},
)
class ProjectItems extends Table {
  TextColumn get accountId => text()();
  TextColumn get itemId => text()();
  TextColumn get projectId => text()();

  /// `branch` or `note`; never changes.
  TextColumn get kind => text()();
  TextColumn get parentBranchId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get startDate => text().nullable()();
  DateTimeColumn get deadline => dateTime().nullable()();
  IntColumn get deadlineUtcOffsetMinutes => integer().nullable()();
  RealColumn get sortKey => real()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {accountId, itemId};
}

@DriftDatabase(
  tables: [
    FoundationPreferences,
    LocalRecords,
    PendingChanges,
    ConflictRecords,
    MigrationJournal,
    FoundationAuditLog,
    TaskRecords,
    XpAwards,
    HabitRecords,
    HabitDayRecords,
    MindMapRecords,
    MindMapNodeRecords,
    MindMapParentSlots,
    MindMapSideLinks,
    PrayerDevicePreferences,
    PrayerReports,
    AdhkarItemCounts,
    QiyamNights,
    MyAdhkarItems,
    MyAdhkarGroups,
    MyAdhkarItemGroups,
    FocusSessions,
    Projects,
    ProjectItems,
  ],
)
class FoundationDatabase extends _$FoundationDatabase {
  FoundationDatabase._(
    super.e, {
    required this.resolvedPath,
    required int targetSchemaVersion,
    this.testMigrationHook,
  }) : _targetSchemaVersion = targetSchemaVersion;

  final String resolvedPath;
  final int _targetSchemaVersion;

  /// Test-only injection point, fired exactly once per executed upgrade
  /// step; [step] identifies the schema version whose step is running
  /// (Phase 2 review finding 8).
  final Future<void> Function(Migrator migrator, int from, int to, int step)?
  testMigrationHook;

  int? _migrationAttemptedFor;

  @override
  int get schemaVersion => _targetSchemaVersion;

  /// Opens the encrypted database at [path] with [key].
  ///
  /// Throws a recoverable [AppFailure] on an unreadable file (for example a
  /// wrong key) or on a migration failure; prior data is never reset.
  static Future<FoundationDatabase> openEncrypted({
    required String path,
    required List<int> key,
    int schemaVersion = kFoundationSchemaVersion,
    Future<void> Function(Migrator migrator, int from, int to, int step)?
    testMigrationHook,
    QueryInterceptor? interceptor,
  }) async {
    final keyPragma = _keyPragma(key);
    var executor = NativeDatabase.createInBackground(
      File(path),
      setup: (raw) => raw.execute(keyPragma),
    );
    // Test-only injection point (Phase 5 review finding 3): counts or
    // traces executed statements without touching the encryption setup.
    if (interceptor != null) {
      executor = executor.interceptWith(interceptor);
    }
    final db = FoundationDatabase._(
      executor,
      resolvedPath: path,
      targetSchemaVersion: schemaVersion,
      testMigrationHook: testMigrationHook,
    );
    try {
      // Forces the connection open, runs migrations, and validates the key.
      await db.customSelect('SELECT count(*) FROM sqlite_master').getSingle();
    } catch (_) {
      final attempted = db._migrationAttemptedFor;
      if (attempted != null) {
        await _recordFailedMigration(path, key, attempted);
      }
      await db.close();
      throw attempted == null
          ? AppFailure.recoverable(
              category: AppFailureCategory.persistence,
              messageKey: kDatabaseUnreadableMessageKey,
              occurredAt: DateTime.now().toUtc(),
            )
          : AppFailure.recoverable(
              category: AppFailureCategory.migration,
              messageKey: kMigrationRecoverableMessageKey,
              occurredAt: DateTime.now().toUtc(),
              technicalCause:
                  'prior data retained; recovery visible in journal',
            );
    }
    return db;
  }

  /// Builds the SQLCipher-compatible raw-key pragma for sqlite3mc.
  static String _keyPragma(List<int> key) {
    final hex = key.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return "PRAGMA key = \"x'$hex'\"";
  }

  /// Writes a `failed` journal row through a raw connection, because a
  /// database that failed to open cannot be used for it. Nothing is rolled
  /// back: the steps that finished stay, and the next open runs them again
  /// (see [migration]). Failure to write the row is swallowed (the open error
  /// is the primary outcome).
  static Future<void> _recordFailedMigration(
    String path,
    List<int> key,
    int version,
  ) async {
    sqlite3.Database? raw;
    try {
      raw = sqlite3.sqlite3.open(path);
      raw.execute(_keyPragma(key));
      final startedAt = DateTime.now().toUtc().toIso8601String();
      raw.execute(
        'INSERT INTO migration_journal (version, status, started_at, '
        "recovery_detail) VALUES ($version, 'failed', '$startedAt', "
        "'migration failed; prior data retained')",
      );
    } catch (_) {
      // Best effort only; the open failure is reported regardless.
    } finally {
      raw?.close();
    }
  }

  /// Drift runs no transaction around [MigrationStrategy.onCreate] or
  /// [MigrationStrategy.onUpgrade], and it writes `user_version` only after
  /// they finish. When one stops halfway, the next open runs it again from
  /// the same version. So every statement here must be safe to run again: use
  /// [_createIndexIfMissing] and [_addColumnIfMissing], and never let a
  /// backfill replace a real value. interrupted_migration_test.dart checks
  /// that a stop before any write is recovered.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      // Not createAll: it fails on an index that already exists.
      for (final entity in allSchemaEntities) {
        if (entity is Index) {
          await _createIndexIfMissing(migrator, entity);
        } else {
          await migrator.create(entity);
        }
      }
      if (schemaVersion >= 9) await _createPrayerAnnualTimetables();
      // A fresh create is recorded as a completed journal entry.
      await _recordJournalStep(schemaVersion);
    },
    onUpgrade: (migrator, from, to) async {
      _migrationAttemptedFor = to;
      await _recordJournalStart(to);
      if (to >= 2 && from < 2) {
        await testMigrationHook?.call(migrator, from, to, 2);
        await migrator.createTable(foundationAuditLog);
      }
      if (to >= 3 && from < 3) {
        await testMigrationHook?.call(migrator, from, to, 3);
        await migrator.createTable(taskRecords);
        await migrator.createTable(xpAwards);
        for (final index in <Index>[
          taskRecordsAccountDate,
          taskRecordsAccountCategory,
          taskRecordsAccountQuadrant,
          taskRecordsAccountCompletion,
          taskRecordsAccountUpdated,
          taskRecordsAccountDeleted,
        ]) {
          await _createIndexIfMissing(migrator, index);
        }
      }
      if (to >= 4 && from < 4) {
        await testMigrationHook?.call(migrator, from, to, 4);
        await migrator.createTable(habitRecords);
        await migrator.createTable(habitDayRecords);
        for (final index in <Index>[
          habitRecordsAccountDeleted,
          habitRecordsAccountUpdated,
          habitDayRecordsAccountHabitDate,
          habitDayRecordsAccountUpdated,
        ]) {
          await _createIndexIfMissing(migrator, index);
        }
      }
      if (to >= 5 && from < 5) {
        await testMigrationHook?.call(migrator, from, to, 5);
        // A v1/v2 upgrade creates TaskRecords from the latest table shape.
        if (from >= 3) {
          await _addColumnIfMissing(
            migrator,
            taskRecords,
            taskRecords.completionChangedAt,
          );
        }
        await customUpdate(
          'UPDATE task_records SET completion_changed_at = '
          'COALESCE(completed_at, created_at) '
          'WHERE completion_changed_at IS NULL',
        );
        await migrator.createTable(mindMapRecords);
        await migrator.createTable(mindMapNodeRecords);
        await migrator.createTable(mindMapParentSlots);
        await migrator.createTable(mindMapSideLinks);
        for (final index in <Index>[
          mindMapRecordsOwnerDeleted,
          mindMapRecordsOwnerUpdated,
          mindMapNodeRecordsOwnerMapDeleted,
          mindMapNodeRecordsOwnerUpdated,
          mindMapNodeRecordsOwnerTask,
          mindMapParentSlotsOwnerParent,
          mindMapParentSlotsOwnerUpdated,
          mindMapSideLinksOwnerFirst,
          mindMapSideLinksOwnerSecond,
          mindMapSideLinksOwnerUpdated,
        ]) {
          await _createIndexIfMissing(migrator, index);
        }
      }
      if (to >= 6 && from < 6) {
        await testMigrationHook?.call(migrator, from, to, 6);
        if (from >= 4) {
          await _addColumnIfMissing(
            migrator,
            habitDayRecords,
            habitDayRecords.dailyCount,
          );
          await customUpdate(
            'UPDATE habit_day_records SET daily_count = 1 '
            'WHERE completed_at IS NOT NULL AND daily_count = 0',
          );
        }
      }
      if (to >= 7 && from < 7) {
        await testMigrationHook?.call(migrator, from, to, 7);
        // Installed v1-v6 databases all have pending_changes. Test fixtures
        // created with the latest declaration may already have this column.
        await _addColumnIfMissing(
          migrator,
          pendingChanges,
          pendingChanges.baseUpdatedAt,
        );
      }
      if (to >= 8 && from < 8) {
        await testMigrationHook?.call(migrator, from, to, 8);
        await migrator.createTable(prayerDevicePreferences);
        await migrator.createTable(prayerReports);
        for (final index in <Index>[
          prayerReportsOwnerDay,
          prayerReportsOwnerVersion,
          prayerReportsOwnerReport,
        ]) {
          await _createIndexIfMissing(migrator, index);
        }
        final columns = await customSelect(
          'PRAGMA table_info(task_records)',
        ).get();
        if (columns.any((row) => row.read<String>('name') == 'completion_xp')) {
          await customStatement(
            'ALTER TABLE task_records DROP COLUMN completion_xp',
          );
        }
      }
      if (to >= 9 && from < 9) {
        await testMigrationHook?.call(migrator, from, to, 9);
        await _createPrayerAnnualTimetables();
      }
      if (to >= 10 && from < 10) {
        await testMigrationHook?.call(migrator, from, to, 10);
        await migrator.createTable(adhkarItemCounts);
        await migrator.createTable(qiyamNights);
        for (final index in <Index>[
          adhkarItemCountsOwnerDayList,
          adhkarItemCountsOwnerVersion,
          adhkarItemCountsOwnerRecord,
          qiyamNightsOwnerNight,
          qiyamNightsOwnerVersion,
          qiyamNightsOwnerRecord,
        ]) {
          await _createIndexIfMissing(migrator, index);
        }
      }
      if (to >= 11 && from < 11) {
        await testMigrationHook?.call(migrator, from, to, 11);
        // v11 was reshaped in place before release (no shipped v11 carried
        // the first draft), so this step creates the final tables only; a
        // stray first-draft my_adhkar_counts table cannot exist.
        await migrator.createTable(myAdhkarItems);
        await migrator.createTable(myAdhkarGroups);
        await migrator.createTable(myAdhkarItemGroups);
        for (final index in <Index>[
          myAdhkarItemsOwnerTab,
          myAdhkarItemsOwnerVersion,
          myAdhkarGroupsOwnerTab,
          myAdhkarGroupsOwnerVersion,
          myAdhkarItemGroupsOwnerGroup,
        ]) {
          await _createIndexIfMissing(migrator, index);
        }
      }
      if (to >= 12 && from < 12) {
        await testMigrationHook?.call(migrator, from, to, 12);
        await migrator.createTable(focusSessions);
        for (final index in <Index>[
          focusSessionsOwnerCompleted,
          focusSessionsOwnerDay,
        ]) {
          await _createIndexIfMissing(migrator, index);
        }
      }
      if (to >= 13 && from < 13) {
        await testMigrationHook?.call(migrator, from, to, 13);
        await _addColumnIfMissing(
          migrator,
          mindMapNodeRecords,
          mindMapNodeRecords.stepId,
        );
      }
      if (to >= 14 && from < 14) {
        await testMigrationHook?.call(migrator, from, to, 14);
        for (final column in <GeneratedColumn>[
          taskRecords.focusMinutes,
          taskRecords.focusShortBreakMinutes,
          taskRecords.focusLongBreakMinutes,
          taskRecords.focusLongBreakEvery,
        ]) {
          await _addColumnIfMissing(migrator, taskRecords, column);
        }
      }
      if (to >= 15 && from < 15) {
        await testMigrationHook?.call(migrator, from, to, 15);
        await migrator.createTable(projects);
        await migrator.createTable(projectItems);
        for (final column in <GeneratedColumn>[
          taskRecords.projectId,
          taskRecords.branchId,
          taskRecords.sortKey,
        ]) {
          await _addColumnIfMissing(migrator, taskRecords, column);
        }
        // scheduled_date loses NOT NULL: rebuild the table with every row.
        // A rerun after a stop finds it nullable and skips the rebuild.
        if (await _isNotNull(taskRecords, taskRecords.scheduledDate)) {
          await migrator.alterTable(TableMigration(taskRecords));
        }
        for (final index in <Index>[
          taskRecordsAccountDate,
          taskRecordsAccountCategory,
          taskRecordsAccountQuadrant,
          taskRecordsAccountCompletion,
          taskRecordsAccountUpdated,
          taskRecordsAccountDeleted,
          taskRecordsAccountProject,
          projectsOwnerUpdated,
          projectsOwnerDeleted,
          projectItemsOwnerProject,
          projectItemsOwnerUpdated,
        ]) {
          await _createIndexIfMissing(migrator, index);
        }
      }
      await _recordJournalComplete(to);
    },
    beforeOpen: (details) async {
      // A prior failed attempt at this version is now recovered.
      await customUpdate(
        'UPDATE migration_journal SET status = ?, recovery_detail = ? '
        'WHERE version = ? AND status = ?',
        variables: [
          const Variable('recovered'),
          const Variable('subsequent open succeeded'),
          Variable.withInt(schemaVersion),
          const Variable('failed'),
        ],
      );
    },
  );

  Future<void> _createPrayerAnnualTimetables() => customStatement('''
    CREATE TABLE IF NOT EXISTS prayer_annual_timetables (
      account_id TEXT NOT NULL,
      context_key TEXT NOT NULL,
      calendar_year INTEGER NOT NULL,
      days_json TEXT NOT NULL,
      fetched_at TEXT NOT NULL,
      PRIMARY KEY (account_id, context_key, calendar_year)
    )
  ''');

  Future<void> _addColumnIfMissing(
    Migrator migrator,
    TableInfo<Table, dynamic> table,
    GeneratedColumn column,
  ) async {
    final columns = await customSelect(
      'PRAGMA table_info(${table.actualTableName})',
    ).get();
    if (!columns.any((row) => row.read<String>('name') == column.name)) {
      await migrator.addColumn(table, column);
    }
  }

  Future<bool> _isNotNull(
    TableInfo<Table, dynamic> table,
    GeneratedColumn column,
  ) async {
    final columns = await customSelect(
      'PRAGMA table_info(${table.actualTableName})',
    ).get();
    return columns.any(
      (row) =>
          row.read<String>('name') == column.name &&
          row.read<int>('notnull') == 1,
    );
  }

  Future<void> _createIndexIfMissing(Migrator migrator, Index index) async {
    final existing = await customSelect(
      'SELECT 1 FROM sqlite_master WHERE type = ? AND name = ? LIMIT 1',
      variables: [
        const Variable('index'),
        Variable.withString(index.entityName),
      ],
    ).getSingleOrNull();
    if (existing == null) {
      await migrator.createIndex(index);
    }
  }

  Future<void> _recordJournalStart(int version) {
    final startedAt = DateTime.now().toUtc();
    return into(migrationJournal).insert(
      MigrationJournalCompanion.insert(
        version: version,
        status: 'started',
        startedAt: startedAt,
      ),
    );
  }

  Future<void> _recordJournalComplete(int version) {
    final endedAt = DateTime.now().toUtc();
    return customUpdate(
      'UPDATE migration_journal SET status = ?, ended_at = ? '
      'WHERE version = ? AND status = ?',
      variables: [
        const Variable('completed'),
        Variable.withDateTime(endedAt),
        Variable.withInt(version),
        const Variable('started'),
      ],
    );
  }

  /// A fresh create is recorded as a completed journal entry.
  Future<void> _recordJournalStep(int version) {
    final startedAt = DateTime.now().toUtc();
    return into(migrationJournal).insert(
      MigrationJournalCompanion.insert(
        version: version,
        status: 'completed',
        startedAt: startedAt,
        endedAt: Value(startedAt),
      ),
    );
  }

  // -- Test/verification helpers -------------------------------------------

  /// Runs a raw statement outside the typed API (verification helpers).
  Future<void> rawExecute(String statement) => customStatement(statement);

  /// Reads a single scalar value (verification helper).
  Future<Object?> rawScalar(String statement) async =>
      (await customSelect(statement).getSingle()).data.values.first;

  /// Journal status recorded for [version].
  ///
  /// A `recovered` row wins: it proves a prior failed attempt at this
  /// version was followed by a clean open. Otherwise the most recent row
  /// wins.
  Future<String?> journalStatusFor(int version) async {
    final row = await customSelect(
      'SELECT status FROM migration_journal WHERE version = ? '
      "ORDER BY (status = 'recovered') DESC, started_at DESC, id DESC "
      'LIMIT 1',
      variables: [Variable.withInt(version)],
    ).getSingleOrNull();
    return row?.data['status'] as String?;
  }

  /// Count of local records with [recordId].
  Future<int> localRecordCount(String recordId) async {
    final row = await customSelect(
      'SELECT count(*) AS c FROM local_records WHERE record_id = ?',
      variables: [Variable.withString(recordId)],
    ).getSingle();
    return row.data['c'] as int;
  }
}

/// Resolves or creates the database key through the Credential Vault.
///
/// The key is generated once from a secure random source, stored only in
/// OS-protected storage, and never logged or persisted elsewhere.
Future<List<int>> resolveDatabaseKey(CredentialVaultPort vault) async {
  final stored = await vault.readSecret(kDatabaseKeyVaultName);
  final existing = stored.valueOrNull;
  if (existing != null && existing.isNotEmpty) {
    return _hexToBytes(existing);
  }
  if (stored.failureOrNull != null) {
    // Key access failure must not produce an unencrypted replacement
    // database (local-persistence contract, rule 3).
    throw stored.failureOrNull!;
  }
  final key = List<int>.generate(32, (i) => Random.secure().nextInt(256));
  final written = await vault.writeSecret(
    kDatabaseKeyVaultName,
    _bytesToHex(key),
  );
  final writeFailure = written.failureOrNull;
  if (writeFailure != null) {
    throw writeFailure;
  }
  return key;
}

String _bytesToHex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

List<int> _hexToBytes(String hex) {
  final normalized = hex.trim();
  final result = <int>[];
  for (var i = 0; i + 1 < normalized.length; i += 2) {
    result.add(int.parse(normalized.substring(i, i + 2), radix: 16));
  }
  return result;
}
