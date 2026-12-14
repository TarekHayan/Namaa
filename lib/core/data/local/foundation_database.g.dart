// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'foundation_database.dart';

// ignore_for_file: type=lint
class $FoundationPreferencesTable extends FoundationPreferences
    with TableInfo<$FoundationPreferencesTable, FoundationPreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FoundationPreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'foundation_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<FoundationPreference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  FoundationPreference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FoundationPreference(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $FoundationPreferencesTable createAlias(String alias) {
    return $FoundationPreferencesTable(attachedDatabase, alias);
  }
}

class FoundationPreference extends DataClass
    implements Insertable<FoundationPreference> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const FoundationPreference({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FoundationPreferencesCompanion toCompanion(bool nullToAbsent) {
    return FoundationPreferencesCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory FoundationPreference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FoundationPreference(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  FoundationPreference copyWith({
    String? key,
    String? value,
    DateTime? updatedAt,
  }) => FoundationPreference(
    key: key ?? this.key,
    value: value ?? this.value,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  FoundationPreference copyWithCompanion(FoundationPreferencesCompanion data) {
    return FoundationPreference(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FoundationPreference(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FoundationPreference &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class FoundationPreferencesCompanion
    extends UpdateCompanion<FoundationPreference> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FoundationPreferencesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FoundationPreferencesCompanion.insert({
    required String key,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<FoundationPreference> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FoundationPreferencesCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return FoundationPreferencesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FoundationPreferencesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalRecordsTable extends LocalRecords
    with TableInfo<$LocalRecordsTable, LocalRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  @override
  late final GeneratedColumn<String> recordId = GeneratedColumn<String>(
    'record_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionTimestampMeta = const VerificationMeta(
    'versionTimestamp',
  );
  @override
  late final GeneratedColumn<DateTime> versionTimestamp =
      GeneratedColumn<DateTime>(
        'version_timestamp',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  late final GeneratedColumnWithTypeConverter<FoundationSyncState, int>
  syncState = GeneratedColumn<int>(
    'sync_state',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  ).withConverter<FoundationSyncState>($LocalRecordsTable.$convertersyncState);
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    recordId,
    accountId,
    payload,
    versionTimestamp,
    syncState,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recordIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('version_timestamp')) {
      context.handle(
        _versionTimestampMeta,
        versionTimestamp.isAcceptableOrUnknown(
          data['version_timestamp']!,
          _versionTimestampMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_versionTimestampMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {recordId};
  @override
  LocalRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalRecord(
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      versionTimestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}version_timestamp'],
      )!,
      syncState: $LocalRecordsTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalRecordsTable createAlias(String alias) {
    return $LocalRecordsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<FoundationSyncState, int, int> $convertersyncState =
      const EnumIndexConverter<FoundationSyncState>(FoundationSyncState.values);
}

class LocalRecord extends DataClass implements Insertable<LocalRecord> {
  final String recordId;
  final String? accountId;
  final String payload;
  final DateTime versionTimestamp;
  final FoundationSyncState syncState;
  final DateTime updatedAt;
  const LocalRecord({
    required this.recordId,
    this.accountId,
    required this.payload,
    required this.versionTimestamp,
    required this.syncState,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['record_id'] = Variable<String>(recordId);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    map['payload'] = Variable<String>(payload);
    map['version_timestamp'] = Variable<DateTime>(versionTimestamp);
    {
      map['sync_state'] = Variable<int>(
        $LocalRecordsTable.$convertersyncState.toSql(syncState),
      );
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalRecordsCompanion toCompanion(bool nullToAbsent) {
    return LocalRecordsCompanion(
      recordId: Value(recordId),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      payload: Value(payload),
      versionTimestamp: Value(versionTimestamp),
      syncState: Value(syncState),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalRecord(
      recordId: serializer.fromJson<String>(json['recordId']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      payload: serializer.fromJson<String>(json['payload']),
      versionTimestamp: serializer.fromJson<DateTime>(json['versionTimestamp']),
      syncState: $LocalRecordsTable.$convertersyncState.fromJson(
        serializer.fromJson<int>(json['syncState']),
      ),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'recordId': serializer.toJson<String>(recordId),
      'accountId': serializer.toJson<String?>(accountId),
      'payload': serializer.toJson<String>(payload),
      'versionTimestamp': serializer.toJson<DateTime>(versionTimestamp),
      'syncState': serializer.toJson<int>(
        $LocalRecordsTable.$convertersyncState.toJson(syncState),
      ),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalRecord copyWith({
    String? recordId,
    Value<String?> accountId = const Value.absent(),
    String? payload,
    DateTime? versionTimestamp,
    FoundationSyncState? syncState,
    DateTime? updatedAt,
  }) => LocalRecord(
    recordId: recordId ?? this.recordId,
    accountId: accountId.present ? accountId.value : this.accountId,
    payload: payload ?? this.payload,
    versionTimestamp: versionTimestamp ?? this.versionTimestamp,
    syncState: syncState ?? this.syncState,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalRecord copyWithCompanion(LocalRecordsCompanion data) {
    return LocalRecord(
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      payload: data.payload.present ? data.payload.value : this.payload,
      versionTimestamp: data.versionTimestamp.present
          ? data.versionTimestamp.value
          : this.versionTimestamp,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalRecord(')
          ..write('recordId: $recordId, ')
          ..write('accountId: $accountId, ')
          ..write('payload: $payload, ')
          ..write('versionTimestamp: $versionTimestamp, ')
          ..write('syncState: $syncState, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    recordId,
    accountId,
    payload,
    versionTimestamp,
    syncState,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalRecord &&
          other.recordId == this.recordId &&
          other.accountId == this.accountId &&
          other.payload == this.payload &&
          other.versionTimestamp == this.versionTimestamp &&
          other.syncState == this.syncState &&
          other.updatedAt == this.updatedAt);
}

class LocalRecordsCompanion extends UpdateCompanion<LocalRecord> {
  final Value<String> recordId;
  final Value<String?> accountId;
  final Value<String> payload;
  final Value<DateTime> versionTimestamp;
  final Value<FoundationSyncState> syncState;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const LocalRecordsCompanion({
    this.recordId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.payload = const Value.absent(),
    this.versionTimestamp = const Value.absent(),
    this.syncState = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalRecordsCompanion.insert({
    required String recordId,
    this.accountId = const Value.absent(),
    required String payload,
    required DateTime versionTimestamp,
    required FoundationSyncState syncState,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : recordId = Value(recordId),
       payload = Value(payload),
       versionTimestamp = Value(versionTimestamp),
       syncState = Value(syncState),
       updatedAt = Value(updatedAt);
  static Insertable<LocalRecord> custom({
    Expression<String>? recordId,
    Expression<String>? accountId,
    Expression<String>? payload,
    Expression<DateTime>? versionTimestamp,
    Expression<int>? syncState,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (recordId != null) 'record_id': recordId,
      if (accountId != null) 'account_id': accountId,
      if (payload != null) 'payload': payload,
      if (versionTimestamp != null) 'version_timestamp': versionTimestamp,
      if (syncState != null) 'sync_state': syncState,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalRecordsCompanion copyWith({
    Value<String>? recordId,
    Value<String?>? accountId,
    Value<String>? payload,
    Value<DateTime>? versionTimestamp,
    Value<FoundationSyncState>? syncState,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalRecordsCompanion(
      recordId: recordId ?? this.recordId,
      accountId: accountId ?? this.accountId,
      payload: payload ?? this.payload,
      versionTimestamp: versionTimestamp ?? this.versionTimestamp,
      syncState: syncState ?? this.syncState,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (recordId.present) {
      map['record_id'] = Variable<String>(recordId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (versionTimestamp.present) {
      map['version_timestamp'] = Variable<DateTime>(versionTimestamp.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<int>(
        $LocalRecordsTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalRecordsCompanion(')
          ..write('recordId: $recordId, ')
          ..write('accountId: $accountId, ')
          ..write('payload: $payload, ')
          ..write('versionTimestamp: $versionTimestamp, ')
          ..write('syncState: $syncState, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingChangesTable extends PendingChanges
    with TableInfo<$PendingChangesTable, PendingChange> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingChangesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ChangeKind, int> kind =
      GeneratedColumn<int>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<ChangeKind>($PendingChangesTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<PendingChangeState, int> state =
      GeneratedColumn<int>(
        'state',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<PendingChangeState>($PendingChangesTable.$converterstate);
  static const VerificationMeta _attemptCountMeta = const VerificationMeta(
    'attemptCount',
  );
  @override
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
    'attempt_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastFailureSummaryMeta =
      const VerificationMeta('lastFailureSummary');
  @override
  late final GeneratedColumn<String> lastFailureSummary =
      GeneratedColumn<String>(
        'last_failure_summary',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _serializedChangeMeta = const VerificationMeta(
    'serializedChange',
  );
  @override
  late final GeneratedColumn<String> serializedChange = GeneratedColumn<String>(
    'serialized_change',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _acknowledgementIdMeta = const VerificationMeta(
    'acknowledgementId',
  );
  @override
  late final GeneratedColumn<String> acknowledgementId =
      GeneratedColumn<String>(
        'acknowledgement_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionTimestampMeta = const VerificationMeta(
    'versionTimestamp',
  );
  @override
  late final GeneratedColumn<DateTime> versionTimestamp =
      GeneratedColumn<DateTime>(
        'version_timestamp',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _baseUpdatedAtMeta = const VerificationMeta(
    'baseUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> baseUpdatedAt =
      GeneratedColumn<DateTime>(
        'base_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    operationId,
    accountId,
    entityType,
    entityId,
    kind,
    state,
    attemptCount,
    lastFailureSummary,
    serializedChange,
    acknowledgementId,
    createdAt,
    versionTimestamp,
    baseUpdatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_changes';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingChange> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
        _attemptCountMeta,
        attemptCount.isAcceptableOrUnknown(
          data['attempt_count']!,
          _attemptCountMeta,
        ),
      );
    }
    if (data.containsKey('last_failure_summary')) {
      context.handle(
        _lastFailureSummaryMeta,
        lastFailureSummary.isAcceptableOrUnknown(
          data['last_failure_summary']!,
          _lastFailureSummaryMeta,
        ),
      );
    }
    if (data.containsKey('serialized_change')) {
      context.handle(
        _serializedChangeMeta,
        serializedChange.isAcceptableOrUnknown(
          data['serialized_change']!,
          _serializedChangeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serializedChangeMeta);
    }
    if (data.containsKey('acknowledgement_id')) {
      context.handle(
        _acknowledgementIdMeta,
        acknowledgementId.isAcceptableOrUnknown(
          data['acknowledgement_id']!,
          _acknowledgementIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('version_timestamp')) {
      context.handle(
        _versionTimestampMeta,
        versionTimestamp.isAcceptableOrUnknown(
          data['version_timestamp']!,
          _versionTimestampMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_versionTimestampMeta);
    }
    if (data.containsKey('base_updated_at')) {
      context.handle(
        _baseUpdatedAtMeta,
        baseUpdatedAt.isAcceptableOrUnknown(
          data['base_updated_at']!,
          _baseUpdatedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {operationId};
  @override
  PendingChange map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingChange(
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      kind: $PendingChangesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}kind'],
        )!,
      ),
      state: $PendingChangesTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}state'],
        )!,
      ),
      attemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_count'],
      )!,
      lastFailureSummary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_failure_summary'],
      ),
      serializedChange: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}serialized_change'],
      )!,
      acknowledgementId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}acknowledgement_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      versionTimestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}version_timestamp'],
      )!,
      baseUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}base_updated_at'],
      ),
    );
  }

  @override
  $PendingChangesTable createAlias(String alias) {
    return $PendingChangesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ChangeKind, int, int> $converterkind =
      const EnumIndexConverter<ChangeKind>(ChangeKind.values);
  static JsonTypeConverter2<PendingChangeState, int, int> $converterstate =
      const EnumIndexConverter<PendingChangeState>(PendingChangeState.values);
}

class PendingChange extends DataClass implements Insertable<PendingChange> {
  final String operationId;
  final String accountId;
  final String entityType;
  final String entityId;
  final ChangeKind kind;
  final PendingChangeState state;
  final int attemptCount;
  final String? lastFailureSummary;
  final String serializedChange;
  final String? acknowledgementId;
  final DateTime createdAt;
  final DateTime versionTimestamp;

  /// Version observed immediately before the local mutation.
  final DateTime? baseUpdatedAt;
  const PendingChange({
    required this.operationId,
    required this.accountId,
    required this.entityType,
    required this.entityId,
    required this.kind,
    required this.state,
    required this.attemptCount,
    this.lastFailureSummary,
    required this.serializedChange,
    this.acknowledgementId,
    required this.createdAt,
    required this.versionTimestamp,
    this.baseUpdatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['operation_id'] = Variable<String>(operationId);
    map['account_id'] = Variable<String>(accountId);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    {
      map['kind'] = Variable<int>(
        $PendingChangesTable.$converterkind.toSql(kind),
      );
    }
    {
      map['state'] = Variable<int>(
        $PendingChangesTable.$converterstate.toSql(state),
      );
    }
    map['attempt_count'] = Variable<int>(attemptCount);
    if (!nullToAbsent || lastFailureSummary != null) {
      map['last_failure_summary'] = Variable<String>(lastFailureSummary);
    }
    map['serialized_change'] = Variable<String>(serializedChange);
    if (!nullToAbsent || acknowledgementId != null) {
      map['acknowledgement_id'] = Variable<String>(acknowledgementId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['version_timestamp'] = Variable<DateTime>(versionTimestamp);
    if (!nullToAbsent || baseUpdatedAt != null) {
      map['base_updated_at'] = Variable<DateTime>(baseUpdatedAt);
    }
    return map;
  }

  PendingChangesCompanion toCompanion(bool nullToAbsent) {
    return PendingChangesCompanion(
      operationId: Value(operationId),
      accountId: Value(accountId),
      entityType: Value(entityType),
      entityId: Value(entityId),
      kind: Value(kind),
      state: Value(state),
      attemptCount: Value(attemptCount),
      lastFailureSummary: lastFailureSummary == null && nullToAbsent
          ? const Value.absent()
          : Value(lastFailureSummary),
      serializedChange: Value(serializedChange),
      acknowledgementId: acknowledgementId == null && nullToAbsent
          ? const Value.absent()
          : Value(acknowledgementId),
      createdAt: Value(createdAt),
      versionTimestamp: Value(versionTimestamp),
      baseUpdatedAt: baseUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(baseUpdatedAt),
    );
  }

  factory PendingChange.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingChange(
      operationId: serializer.fromJson<String>(json['operationId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      kind: $PendingChangesTable.$converterkind.fromJson(
        serializer.fromJson<int>(json['kind']),
      ),
      state: $PendingChangesTable.$converterstate.fromJson(
        serializer.fromJson<int>(json['state']),
      ),
      attemptCount: serializer.fromJson<int>(json['attemptCount']),
      lastFailureSummary: serializer.fromJson<String?>(
        json['lastFailureSummary'],
      ),
      serializedChange: serializer.fromJson<String>(json['serializedChange']),
      acknowledgementId: serializer.fromJson<String?>(
        json['acknowledgementId'],
      ),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      versionTimestamp: serializer.fromJson<DateTime>(json['versionTimestamp']),
      baseUpdatedAt: serializer.fromJson<DateTime?>(json['baseUpdatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'operationId': serializer.toJson<String>(operationId),
      'accountId': serializer.toJson<String>(accountId),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'kind': serializer.toJson<int>(
        $PendingChangesTable.$converterkind.toJson(kind),
      ),
      'state': serializer.toJson<int>(
        $PendingChangesTable.$converterstate.toJson(state),
      ),
      'attemptCount': serializer.toJson<int>(attemptCount),
      'lastFailureSummary': serializer.toJson<String?>(lastFailureSummary),
      'serializedChange': serializer.toJson<String>(serializedChange),
      'acknowledgementId': serializer.toJson<String?>(acknowledgementId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'versionTimestamp': serializer.toJson<DateTime>(versionTimestamp),
      'baseUpdatedAt': serializer.toJson<DateTime?>(baseUpdatedAt),
    };
  }

  PendingChange copyWith({
    String? operationId,
    String? accountId,
    String? entityType,
    String? entityId,
    ChangeKind? kind,
    PendingChangeState? state,
    int? attemptCount,
    Value<String?> lastFailureSummary = const Value.absent(),
    String? serializedChange,
    Value<String?> acknowledgementId = const Value.absent(),
    DateTime? createdAt,
    DateTime? versionTimestamp,
    Value<DateTime?> baseUpdatedAt = const Value.absent(),
  }) => PendingChange(
    operationId: operationId ?? this.operationId,
    accountId: accountId ?? this.accountId,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    kind: kind ?? this.kind,
    state: state ?? this.state,
    attemptCount: attemptCount ?? this.attemptCount,
    lastFailureSummary: lastFailureSummary.present
        ? lastFailureSummary.value
        : this.lastFailureSummary,
    serializedChange: serializedChange ?? this.serializedChange,
    acknowledgementId: acknowledgementId.present
        ? acknowledgementId.value
        : this.acknowledgementId,
    createdAt: createdAt ?? this.createdAt,
    versionTimestamp: versionTimestamp ?? this.versionTimestamp,
    baseUpdatedAt: baseUpdatedAt.present
        ? baseUpdatedAt.value
        : this.baseUpdatedAt,
  );
  PendingChange copyWithCompanion(PendingChangesCompanion data) {
    return PendingChange(
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      kind: data.kind.present ? data.kind.value : this.kind,
      state: data.state.present ? data.state.value : this.state,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      lastFailureSummary: data.lastFailureSummary.present
          ? data.lastFailureSummary.value
          : this.lastFailureSummary,
      serializedChange: data.serializedChange.present
          ? data.serializedChange.value
          : this.serializedChange,
      acknowledgementId: data.acknowledgementId.present
          ? data.acknowledgementId.value
          : this.acknowledgementId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      versionTimestamp: data.versionTimestamp.present
          ? data.versionTimestamp.value
          : this.versionTimestamp,
      baseUpdatedAt: data.baseUpdatedAt.present
          ? data.baseUpdatedAt.value
          : this.baseUpdatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingChange(')
          ..write('operationId: $operationId, ')
          ..write('accountId: $accountId, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('kind: $kind, ')
          ..write('state: $state, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('lastFailureSummary: $lastFailureSummary, ')
          ..write('serializedChange: $serializedChange, ')
          ..write('acknowledgementId: $acknowledgementId, ')
          ..write('createdAt: $createdAt, ')
          ..write('versionTimestamp: $versionTimestamp, ')
          ..write('baseUpdatedAt: $baseUpdatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    operationId,
    accountId,
    entityType,
    entityId,
    kind,
    state,
    attemptCount,
    lastFailureSummary,
    serializedChange,
    acknowledgementId,
    createdAt,
    versionTimestamp,
    baseUpdatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingChange &&
          other.operationId == this.operationId &&
          other.accountId == this.accountId &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.kind == this.kind &&
          other.state == this.state &&
          other.attemptCount == this.attemptCount &&
          other.lastFailureSummary == this.lastFailureSummary &&
          other.serializedChange == this.serializedChange &&
          other.acknowledgementId == this.acknowledgementId &&
          other.createdAt == this.createdAt &&
          other.versionTimestamp == this.versionTimestamp &&
          other.baseUpdatedAt == this.baseUpdatedAt);
}

class PendingChangesCompanion extends UpdateCompanion<PendingChange> {
  final Value<String> operationId;
  final Value<String> accountId;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<ChangeKind> kind;
  final Value<PendingChangeState> state;
  final Value<int> attemptCount;
  final Value<String?> lastFailureSummary;
  final Value<String> serializedChange;
  final Value<String?> acknowledgementId;
  final Value<DateTime> createdAt;
  final Value<DateTime> versionTimestamp;
  final Value<DateTime?> baseUpdatedAt;
  final Value<int> rowid;
  const PendingChangesCompanion({
    this.operationId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.kind = const Value.absent(),
    this.state = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.lastFailureSummary = const Value.absent(),
    this.serializedChange = const Value.absent(),
    this.acknowledgementId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.versionTimestamp = const Value.absent(),
    this.baseUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingChangesCompanion.insert({
    required String operationId,
    required String accountId,
    required String entityType,
    required String entityId,
    required ChangeKind kind,
    required PendingChangeState state,
    this.attemptCount = const Value.absent(),
    this.lastFailureSummary = const Value.absent(),
    required String serializedChange,
    this.acknowledgementId = const Value.absent(),
    required DateTime createdAt,
    required DateTime versionTimestamp,
    this.baseUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : operationId = Value(operationId),
       accountId = Value(accountId),
       entityType = Value(entityType),
       entityId = Value(entityId),
       kind = Value(kind),
       state = Value(state),
       serializedChange = Value(serializedChange),
       createdAt = Value(createdAt),
       versionTimestamp = Value(versionTimestamp);
  static Insertable<PendingChange> custom({
    Expression<String>? operationId,
    Expression<String>? accountId,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<int>? kind,
    Expression<int>? state,
    Expression<int>? attemptCount,
    Expression<String>? lastFailureSummary,
    Expression<String>? serializedChange,
    Expression<String>? acknowledgementId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? versionTimestamp,
    Expression<DateTime>? baseUpdatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (operationId != null) 'operation_id': operationId,
      if (accountId != null) 'account_id': accountId,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (kind != null) 'kind': kind,
      if (state != null) 'state': state,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (lastFailureSummary != null)
        'last_failure_summary': lastFailureSummary,
      if (serializedChange != null) 'serialized_change': serializedChange,
      if (acknowledgementId != null) 'acknowledgement_id': acknowledgementId,
      if (createdAt != null) 'created_at': createdAt,
      if (versionTimestamp != null) 'version_timestamp': versionTimestamp,
      if (baseUpdatedAt != null) 'base_updated_at': baseUpdatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingChangesCompanion copyWith({
    Value<String>? operationId,
    Value<String>? accountId,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<ChangeKind>? kind,
    Value<PendingChangeState>? state,
    Value<int>? attemptCount,
    Value<String?>? lastFailureSummary,
    Value<String>? serializedChange,
    Value<String?>? acknowledgementId,
    Value<DateTime>? createdAt,
    Value<DateTime>? versionTimestamp,
    Value<DateTime?>? baseUpdatedAt,
    Value<int>? rowid,
  }) {
    return PendingChangesCompanion(
      operationId: operationId ?? this.operationId,
      accountId: accountId ?? this.accountId,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      kind: kind ?? this.kind,
      state: state ?? this.state,
      attemptCount: attemptCount ?? this.attemptCount,
      lastFailureSummary: lastFailureSummary ?? this.lastFailureSummary,
      serializedChange: serializedChange ?? this.serializedChange,
      acknowledgementId: acknowledgementId ?? this.acknowledgementId,
      createdAt: createdAt ?? this.createdAt,
      versionTimestamp: versionTimestamp ?? this.versionTimestamp,
      baseUpdatedAt: baseUpdatedAt ?? this.baseUpdatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<int>(
        $PendingChangesTable.$converterkind.toSql(kind.value),
      );
    }
    if (state.present) {
      map['state'] = Variable<int>(
        $PendingChangesTable.$converterstate.toSql(state.value),
      );
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
    }
    if (lastFailureSummary.present) {
      map['last_failure_summary'] = Variable<String>(lastFailureSummary.value);
    }
    if (serializedChange.present) {
      map['serialized_change'] = Variable<String>(serializedChange.value);
    }
    if (acknowledgementId.present) {
      map['acknowledgement_id'] = Variable<String>(acknowledgementId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (versionTimestamp.present) {
      map['version_timestamp'] = Variable<DateTime>(versionTimestamp.value);
    }
    if (baseUpdatedAt.present) {
      map['base_updated_at'] = Variable<DateTime>(baseUpdatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingChangesCompanion(')
          ..write('operationId: $operationId, ')
          ..write('accountId: $accountId, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('kind: $kind, ')
          ..write('state: $state, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('lastFailureSummary: $lastFailureSummary, ')
          ..write('serializedChange: $serializedChange, ')
          ..write('acknowledgementId: $acknowledgementId, ')
          ..write('createdAt: $createdAt, ')
          ..write('versionTimestamp: $versionTimestamp, ')
          ..write('baseUpdatedAt: $baseUpdatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConflictRecordsTable extends ConflictRecords
    with TableInfo<$ConflictRecordsTable, ConflictRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConflictRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _conflictIdMeta = const VerificationMeta(
    'conflictId',
  );
  @override
  late final GeneratedColumn<String> conflictId = GeneratedColumn<String>(
    'conflict_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<VersionSource, int> activeSource =
      GeneratedColumn<int>(
        'active_source',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<VersionSource>(
        $ConflictRecordsTable.$converteractiveSource,
      );
  static const VerificationMeta _activeTimestampMeta = const VerificationMeta(
    'activeTimestamp',
  );
  @override
  late final GeneratedColumn<DateTime> activeTimestamp =
      GeneratedColumn<DateTime>(
        'active_timestamp',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _activePayloadMeta = const VerificationMeta(
    'activePayload',
  );
  @override
  late final GeneratedColumn<String> activePayload = GeneratedColumn<String>(
    'active_payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<VersionSource, int>
  retainedSource =
      GeneratedColumn<int>(
        'retained_source',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<VersionSource>(
        $ConflictRecordsTable.$converterretainedSource,
      );
  static const VerificationMeta _retainedTimestampMeta = const VerificationMeta(
    'retainedTimestamp',
  );
  @override
  late final GeneratedColumn<DateTime> retainedTimestamp =
      GeneratedColumn<DateTime>(
        'retained_timestamp',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _retainedPayloadMeta = const VerificationMeta(
    'retainedPayload',
  );
  @override
  late final GeneratedColumn<String> retainedPayload = GeneratedColumn<String>(
    'retained_payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detectedAtMeta = const VerificationMeta(
    'detectedAt',
  );
  @override
  late final GeneratedColumn<DateTime> detectedAt = GeneratedColumn<DateTime>(
    'detected_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    conflictId,
    accountId,
    entityType,
    entityId,
    activeSource,
    activeTimestamp,
    activePayload,
    retainedSource,
    retainedTimestamp,
    retainedPayload,
    detectedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conflict_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConflictRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('conflict_id')) {
      context.handle(
        _conflictIdMeta,
        conflictId.isAcceptableOrUnknown(data['conflict_id']!, _conflictIdMeta),
      );
    } else if (isInserting) {
      context.missing(_conflictIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('active_timestamp')) {
      context.handle(
        _activeTimestampMeta,
        activeTimestamp.isAcceptableOrUnknown(
          data['active_timestamp']!,
          _activeTimestampMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_activeTimestampMeta);
    }
    if (data.containsKey('active_payload')) {
      context.handle(
        _activePayloadMeta,
        activePayload.isAcceptableOrUnknown(
          data['active_payload']!,
          _activePayloadMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_activePayloadMeta);
    }
    if (data.containsKey('retained_timestamp')) {
      context.handle(
        _retainedTimestampMeta,
        retainedTimestamp.isAcceptableOrUnknown(
          data['retained_timestamp']!,
          _retainedTimestampMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_retainedTimestampMeta);
    }
    if (data.containsKey('retained_payload')) {
      context.handle(
        _retainedPayloadMeta,
        retainedPayload.isAcceptableOrUnknown(
          data['retained_payload']!,
          _retainedPayloadMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_retainedPayloadMeta);
    }
    if (data.containsKey('detected_at')) {
      context.handle(
        _detectedAtMeta,
        detectedAt.isAcceptableOrUnknown(data['detected_at']!, _detectedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_detectedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {conflictId};
  @override
  ConflictRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConflictRecord(
      conflictId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conflict_id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      activeSource: $ConflictRecordsTable.$converteractiveSource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}active_source'],
        )!,
      ),
      activeTimestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}active_timestamp'],
      )!,
      activePayload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}active_payload'],
      )!,
      retainedSource: $ConflictRecordsTable.$converterretainedSource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}retained_source'],
        )!,
      ),
      retainedTimestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}retained_timestamp'],
      )!,
      retainedPayload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}retained_payload'],
      )!,
      detectedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}detected_at'],
      )!,
    );
  }

  @override
  $ConflictRecordsTable createAlias(String alias) {
    return $ConflictRecordsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<VersionSource, int, int> $converteractiveSource =
      const EnumIndexConverter<VersionSource>(VersionSource.values);
  static JsonTypeConverter2<VersionSource, int, int> $converterretainedSource =
      const EnumIndexConverter<VersionSource>(VersionSource.values);
}

class ConflictRecord extends DataClass implements Insertable<ConflictRecord> {
  final String conflictId;
  final String accountId;
  final String entityType;
  final String entityId;
  final VersionSource activeSource;
  final DateTime activeTimestamp;
  final String activePayload;
  final VersionSource retainedSource;
  final DateTime retainedTimestamp;
  final String retainedPayload;
  final DateTime detectedAt;
  const ConflictRecord({
    required this.conflictId,
    required this.accountId,
    required this.entityType,
    required this.entityId,
    required this.activeSource,
    required this.activeTimestamp,
    required this.activePayload,
    required this.retainedSource,
    required this.retainedTimestamp,
    required this.retainedPayload,
    required this.detectedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['conflict_id'] = Variable<String>(conflictId);
    map['account_id'] = Variable<String>(accountId);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    {
      map['active_source'] = Variable<int>(
        $ConflictRecordsTable.$converteractiveSource.toSql(activeSource),
      );
    }
    map['active_timestamp'] = Variable<DateTime>(activeTimestamp);
    map['active_payload'] = Variable<String>(activePayload);
    {
      map['retained_source'] = Variable<int>(
        $ConflictRecordsTable.$converterretainedSource.toSql(retainedSource),
      );
    }
    map['retained_timestamp'] = Variable<DateTime>(retainedTimestamp);
    map['retained_payload'] = Variable<String>(retainedPayload);
    map['detected_at'] = Variable<DateTime>(detectedAt);
    return map;
  }

  ConflictRecordsCompanion toCompanion(bool nullToAbsent) {
    return ConflictRecordsCompanion(
      conflictId: Value(conflictId),
      accountId: Value(accountId),
      entityType: Value(entityType),
      entityId: Value(entityId),
      activeSource: Value(activeSource),
      activeTimestamp: Value(activeTimestamp),
      activePayload: Value(activePayload),
      retainedSource: Value(retainedSource),
      retainedTimestamp: Value(retainedTimestamp),
      retainedPayload: Value(retainedPayload),
      detectedAt: Value(detectedAt),
    );
  }

  factory ConflictRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConflictRecord(
      conflictId: serializer.fromJson<String>(json['conflictId']),
      accountId: serializer.fromJson<String>(json['accountId']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      activeSource: $ConflictRecordsTable.$converteractiveSource.fromJson(
        serializer.fromJson<int>(json['activeSource']),
      ),
      activeTimestamp: serializer.fromJson<DateTime>(json['activeTimestamp']),
      activePayload: serializer.fromJson<String>(json['activePayload']),
      retainedSource: $ConflictRecordsTable.$converterretainedSource.fromJson(
        serializer.fromJson<int>(json['retainedSource']),
      ),
      retainedTimestamp: serializer.fromJson<DateTime>(
        json['retainedTimestamp'],
      ),
      retainedPayload: serializer.fromJson<String>(json['retainedPayload']),
      detectedAt: serializer.fromJson<DateTime>(json['detectedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'conflictId': serializer.toJson<String>(conflictId),
      'accountId': serializer.toJson<String>(accountId),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'activeSource': serializer.toJson<int>(
        $ConflictRecordsTable.$converteractiveSource.toJson(activeSource),
      ),
      'activeTimestamp': serializer.toJson<DateTime>(activeTimestamp),
      'activePayload': serializer.toJson<String>(activePayload),
      'retainedSource': serializer.toJson<int>(
        $ConflictRecordsTable.$converterretainedSource.toJson(retainedSource),
      ),
      'retainedTimestamp': serializer.toJson<DateTime>(retainedTimestamp),
      'retainedPayload': serializer.toJson<String>(retainedPayload),
      'detectedAt': serializer.toJson<DateTime>(detectedAt),
    };
  }

  ConflictRecord copyWith({
    String? conflictId,
    String? accountId,
    String? entityType,
    String? entityId,
    VersionSource? activeSource,
    DateTime? activeTimestamp,
    String? activePayload,
    VersionSource? retainedSource,
    DateTime? retainedTimestamp,
    String? retainedPayload,
    DateTime? detectedAt,
  }) => ConflictRecord(
    conflictId: conflictId ?? this.conflictId,
    accountId: accountId ?? this.accountId,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    activeSource: activeSource ?? this.activeSource,
    activeTimestamp: activeTimestamp ?? this.activeTimestamp,
    activePayload: activePayload ?? this.activePayload,
    retainedSource: retainedSource ?? this.retainedSource,
    retainedTimestamp: retainedTimestamp ?? this.retainedTimestamp,
    retainedPayload: retainedPayload ?? this.retainedPayload,
    detectedAt: detectedAt ?? this.detectedAt,
  );
  ConflictRecord copyWithCompanion(ConflictRecordsCompanion data) {
    return ConflictRecord(
      conflictId: data.conflictId.present
          ? data.conflictId.value
          : this.conflictId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      activeSource: data.activeSource.present
          ? data.activeSource.value
          : this.activeSource,
      activeTimestamp: data.activeTimestamp.present
          ? data.activeTimestamp.value
          : this.activeTimestamp,
      activePayload: data.activePayload.present
          ? data.activePayload.value
          : this.activePayload,
      retainedSource: data.retainedSource.present
          ? data.retainedSource.value
          : this.retainedSource,
      retainedTimestamp: data.retainedTimestamp.present
          ? data.retainedTimestamp.value
          : this.retainedTimestamp,
      retainedPayload: data.retainedPayload.present
          ? data.retainedPayload.value
          : this.retainedPayload,
      detectedAt: data.detectedAt.present
          ? data.detectedAt.value
          : this.detectedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConflictRecord(')
          ..write('conflictId: $conflictId, ')
          ..write('accountId: $accountId, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('activeSource: $activeSource, ')
          ..write('activeTimestamp: $activeTimestamp, ')
          ..write('activePayload: $activePayload, ')
          ..write('retainedSource: $retainedSource, ')
          ..write('retainedTimestamp: $retainedTimestamp, ')
          ..write('retainedPayload: $retainedPayload, ')
          ..write('detectedAt: $detectedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    conflictId,
    accountId,
    entityType,
    entityId,
    activeSource,
    activeTimestamp,
    activePayload,
    retainedSource,
    retainedTimestamp,
    retainedPayload,
    detectedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConflictRecord &&
          other.conflictId == this.conflictId &&
          other.accountId == this.accountId &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.activeSource == this.activeSource &&
          other.activeTimestamp == this.activeTimestamp &&
          other.activePayload == this.activePayload &&
          other.retainedSource == this.retainedSource &&
          other.retainedTimestamp == this.retainedTimestamp &&
          other.retainedPayload == this.retainedPayload &&
          other.detectedAt == this.detectedAt);
}

class ConflictRecordsCompanion extends UpdateCompanion<ConflictRecord> {
  final Value<String> conflictId;
  final Value<String> accountId;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<VersionSource> activeSource;
  final Value<DateTime> activeTimestamp;
  final Value<String> activePayload;
  final Value<VersionSource> retainedSource;
  final Value<DateTime> retainedTimestamp;
  final Value<String> retainedPayload;
  final Value<DateTime> detectedAt;
  final Value<int> rowid;
  const ConflictRecordsCompanion({
    this.conflictId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.activeSource = const Value.absent(),
    this.activeTimestamp = const Value.absent(),
    this.activePayload = const Value.absent(),
    this.retainedSource = const Value.absent(),
    this.retainedTimestamp = const Value.absent(),
    this.retainedPayload = const Value.absent(),
    this.detectedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConflictRecordsCompanion.insert({
    required String conflictId,
    required String accountId,
    required String entityType,
    required String entityId,
    required VersionSource activeSource,
    required DateTime activeTimestamp,
    required String activePayload,
    required VersionSource retainedSource,
    required DateTime retainedTimestamp,
    required String retainedPayload,
    required DateTime detectedAt,
    this.rowid = const Value.absent(),
  }) : conflictId = Value(conflictId),
       accountId = Value(accountId),
       entityType = Value(entityType),
       entityId = Value(entityId),
       activeSource = Value(activeSource),
       activeTimestamp = Value(activeTimestamp),
       activePayload = Value(activePayload),
       retainedSource = Value(retainedSource),
       retainedTimestamp = Value(retainedTimestamp),
       retainedPayload = Value(retainedPayload),
       detectedAt = Value(detectedAt);
  static Insertable<ConflictRecord> custom({
    Expression<String>? conflictId,
    Expression<String>? accountId,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<int>? activeSource,
    Expression<DateTime>? activeTimestamp,
    Expression<String>? activePayload,
    Expression<int>? retainedSource,
    Expression<DateTime>? retainedTimestamp,
    Expression<String>? retainedPayload,
    Expression<DateTime>? detectedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (conflictId != null) 'conflict_id': conflictId,
      if (accountId != null) 'account_id': accountId,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (activeSource != null) 'active_source': activeSource,
      if (activeTimestamp != null) 'active_timestamp': activeTimestamp,
      if (activePayload != null) 'active_payload': activePayload,
      if (retainedSource != null) 'retained_source': retainedSource,
      if (retainedTimestamp != null) 'retained_timestamp': retainedTimestamp,
      if (retainedPayload != null) 'retained_payload': retainedPayload,
      if (detectedAt != null) 'detected_at': detectedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConflictRecordsCompanion copyWith({
    Value<String>? conflictId,
    Value<String>? accountId,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<VersionSource>? activeSource,
    Value<DateTime>? activeTimestamp,
    Value<String>? activePayload,
    Value<VersionSource>? retainedSource,
    Value<DateTime>? retainedTimestamp,
    Value<String>? retainedPayload,
    Value<DateTime>? detectedAt,
    Value<int>? rowid,
  }) {
    return ConflictRecordsCompanion(
      conflictId: conflictId ?? this.conflictId,
      accountId: accountId ?? this.accountId,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      activeSource: activeSource ?? this.activeSource,
      activeTimestamp: activeTimestamp ?? this.activeTimestamp,
      activePayload: activePayload ?? this.activePayload,
      retainedSource: retainedSource ?? this.retainedSource,
      retainedTimestamp: retainedTimestamp ?? this.retainedTimestamp,
      retainedPayload: retainedPayload ?? this.retainedPayload,
      detectedAt: detectedAt ?? this.detectedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (conflictId.present) {
      map['conflict_id'] = Variable<String>(conflictId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (activeSource.present) {
      map['active_source'] = Variable<int>(
        $ConflictRecordsTable.$converteractiveSource.toSql(activeSource.value),
      );
    }
    if (activeTimestamp.present) {
      map['active_timestamp'] = Variable<DateTime>(activeTimestamp.value);
    }
    if (activePayload.present) {
      map['active_payload'] = Variable<String>(activePayload.value);
    }
    if (retainedSource.present) {
      map['retained_source'] = Variable<int>(
        $ConflictRecordsTable.$converterretainedSource.toSql(
          retainedSource.value,
        ),
      );
    }
    if (retainedTimestamp.present) {
      map['retained_timestamp'] = Variable<DateTime>(retainedTimestamp.value);
    }
    if (retainedPayload.present) {
      map['retained_payload'] = Variable<String>(retainedPayload.value);
    }
    if (detectedAt.present) {
      map['detected_at'] = Variable<DateTime>(detectedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConflictRecordsCompanion(')
          ..write('conflictId: $conflictId, ')
          ..write('accountId: $accountId, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('activeSource: $activeSource, ')
          ..write('activeTimestamp: $activeTimestamp, ')
          ..write('activePayload: $activePayload, ')
          ..write('retainedSource: $retainedSource, ')
          ..write('retainedTimestamp: $retainedTimestamp, ')
          ..write('retainedPayload: $retainedPayload, ')
          ..write('detectedAt: $detectedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MigrationJournalTable extends MigrationJournal
    with TableInfo<$MigrationJournalTable, MigrationJournalData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MigrationJournalTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recoveryDetailMeta = const VerificationMeta(
    'recoveryDetail',
  );
  @override
  late final GeneratedColumn<String> recoveryDetail = GeneratedColumn<String>(
    'recovery_detail',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    version,
    status,
    startedAt,
    endedAt,
    recoveryDetail,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'migration_journal';
  @override
  VerificationContext validateIntegrity(
    Insertable<MigrationJournalData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    }
    if (data.containsKey('recovery_detail')) {
      context.handle(
        _recoveryDetailMeta,
        recoveryDetail.isAcceptableOrUnknown(
          data['recovery_detail']!,
          _recoveryDetailMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MigrationJournalData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MigrationJournalData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      ),
      recoveryDetail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recovery_detail'],
      ),
    );
  }

  @override
  $MigrationJournalTable createAlias(String alias) {
    return $MigrationJournalTable(attachedDatabase, alias);
  }
}

class MigrationJournalData extends DataClass
    implements Insertable<MigrationJournalData> {
  final int id;
  final int version;
  final String status;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String? recoveryDetail;
  const MigrationJournalData({
    required this.id,
    required this.version,
    required this.status,
    required this.startedAt,
    this.endedAt,
    this.recoveryDetail,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['version'] = Variable<int>(version);
    map['status'] = Variable<String>(status);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    if (!nullToAbsent || recoveryDetail != null) {
      map['recovery_detail'] = Variable<String>(recoveryDetail);
    }
    return map;
  }

  MigrationJournalCompanion toCompanion(bool nullToAbsent) {
    return MigrationJournalCompanion(
      id: Value(id),
      version: Value(version),
      status: Value(status),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      recoveryDetail: recoveryDetail == null && nullToAbsent
          ? const Value.absent()
          : Value(recoveryDetail),
    );
  }

  factory MigrationJournalData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MigrationJournalData(
      id: serializer.fromJson<int>(json['id']),
      version: serializer.fromJson<int>(json['version']),
      status: serializer.fromJson<String>(json['status']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
      recoveryDetail: serializer.fromJson<String?>(json['recoveryDetail']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'version': serializer.toJson<int>(version),
      'status': serializer.toJson<String>(status),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
      'recoveryDetail': serializer.toJson<String?>(recoveryDetail),
    };
  }

  MigrationJournalData copyWith({
    int? id,
    int? version,
    String? status,
    DateTime? startedAt,
    Value<DateTime?> endedAt = const Value.absent(),
    Value<String?> recoveryDetail = const Value.absent(),
  }) => MigrationJournalData(
    id: id ?? this.id,
    version: version ?? this.version,
    status: status ?? this.status,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
    recoveryDetail: recoveryDetail.present
        ? recoveryDetail.value
        : this.recoveryDetail,
  );
  MigrationJournalData copyWithCompanion(MigrationJournalCompanion data) {
    return MigrationJournalData(
      id: data.id.present ? data.id.value : this.id,
      version: data.version.present ? data.version.value : this.version,
      status: data.status.present ? data.status.value : this.status,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      recoveryDetail: data.recoveryDetail.present
          ? data.recoveryDetail.value
          : this.recoveryDetail,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MigrationJournalData(')
          ..write('id: $id, ')
          ..write('version: $version, ')
          ..write('status: $status, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('recoveryDetail: $recoveryDetail')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, version, status, startedAt, endedAt, recoveryDetail);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MigrationJournalData &&
          other.id == this.id &&
          other.version == this.version &&
          other.status == this.status &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.recoveryDetail == this.recoveryDetail);
}

class MigrationJournalCompanion extends UpdateCompanion<MigrationJournalData> {
  final Value<int> id;
  final Value<int> version;
  final Value<String> status;
  final Value<DateTime> startedAt;
  final Value<DateTime?> endedAt;
  final Value<String?> recoveryDetail;
  const MigrationJournalCompanion({
    this.id = const Value.absent(),
    this.version = const Value.absent(),
    this.status = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.recoveryDetail = const Value.absent(),
  });
  MigrationJournalCompanion.insert({
    this.id = const Value.absent(),
    required int version,
    required String status,
    required DateTime startedAt,
    this.endedAt = const Value.absent(),
    this.recoveryDetail = const Value.absent(),
  }) : version = Value(version),
       status = Value(status),
       startedAt = Value(startedAt);
  static Insertable<MigrationJournalData> custom({
    Expression<int>? id,
    Expression<int>? version,
    Expression<String>? status,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<String>? recoveryDetail,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (version != null) 'version': version,
      if (status != null) 'status': status,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (recoveryDetail != null) 'recovery_detail': recoveryDetail,
    });
  }

  MigrationJournalCompanion copyWith({
    Value<int>? id,
    Value<int>? version,
    Value<String>? status,
    Value<DateTime>? startedAt,
    Value<DateTime?>? endedAt,
    Value<String?>? recoveryDetail,
  }) {
    return MigrationJournalCompanion(
      id: id ?? this.id,
      version: version ?? this.version,
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      recoveryDetail: recoveryDetail ?? this.recoveryDetail,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (recoveryDetail.present) {
      map['recovery_detail'] = Variable<String>(recoveryDetail.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MigrationJournalCompanion(')
          ..write('id: $id, ')
          ..write('version: $version, ')
          ..write('status: $status, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('recoveryDetail: $recoveryDetail')
          ..write(')'))
        .toString();
  }
}

class $FoundationAuditLogTable extends FoundationAuditLog
    with TableInfo<$FoundationAuditLogTable, FoundationAuditLogData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FoundationAuditLogTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, note, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'foundation_audit_log';
  @override
  VerificationContext validateIntegrity(
    Insertable<FoundationAuditLogData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    } else if (isInserting) {
      context.missing(_noteMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FoundationAuditLogData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FoundationAuditLogData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
    );
  }

  @override
  $FoundationAuditLogTable createAlias(String alias) {
    return $FoundationAuditLogTable(attachedDatabase, alias);
  }
}

class FoundationAuditLogData extends DataClass
    implements Insertable<FoundationAuditLogData> {
  final int id;
  final String note;
  final DateTime at;
  const FoundationAuditLogData({
    required this.id,
    required this.note,
    required this.at,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['note'] = Variable<String>(note);
    map['at'] = Variable<DateTime>(at);
    return map;
  }

  FoundationAuditLogCompanion toCompanion(bool nullToAbsent) {
    return FoundationAuditLogCompanion(
      id: Value(id),
      note: Value(note),
      at: Value(at),
    );
  }

  factory FoundationAuditLogData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FoundationAuditLogData(
      id: serializer.fromJson<int>(json['id']),
      note: serializer.fromJson<String>(json['note']),
      at: serializer.fromJson<DateTime>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'note': serializer.toJson<String>(note),
      'at': serializer.toJson<DateTime>(at),
    };
  }

  FoundationAuditLogData copyWith({int? id, String? note, DateTime? at}) =>
      FoundationAuditLogData(
        id: id ?? this.id,
        note: note ?? this.note,
        at: at ?? this.at,
      );
  FoundationAuditLogData copyWithCompanion(FoundationAuditLogCompanion data) {
    return FoundationAuditLogData(
      id: data.id.present ? data.id.value : this.id,
      note: data.note.present ? data.note.value : this.note,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FoundationAuditLogData(')
          ..write('id: $id, ')
          ..write('note: $note, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, note, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FoundationAuditLogData &&
          other.id == this.id &&
          other.note == this.note &&
          other.at == this.at);
}

class FoundationAuditLogCompanion
    extends UpdateCompanion<FoundationAuditLogData> {
  final Value<int> id;
  final Value<String> note;
  final Value<DateTime> at;
  const FoundationAuditLogCompanion({
    this.id = const Value.absent(),
    this.note = const Value.absent(),
    this.at = const Value.absent(),
  });
  FoundationAuditLogCompanion.insert({
    this.id = const Value.absent(),
    required String note,
    required DateTime at,
  }) : note = Value(note),
       at = Value(at);
  static Insertable<FoundationAuditLogData> custom({
    Expression<int>? id,
    Expression<String>? note,
    Expression<DateTime>? at,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (note != null) 'note': note,
      if (at != null) 'at': at,
    });
  }

  FoundationAuditLogCompanion copyWith({
    Value<int>? id,
    Value<String>? note,
    Value<DateTime>? at,
  }) {
    return FoundationAuditLogCompanion(
      id: id ?? this.id,
      note: note ?? this.note,
      at: at ?? this.at,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FoundationAuditLogCompanion(')
          ..write('id: $id, ')
          ..write('note: $note, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }
}

class $TaskRecordsTable extends TaskRecords
    with TableInfo<$TaskRecordsTable, TaskRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TaskRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scheduledDateMeta = const VerificationMeta(
    'scheduledDate',
  );
  @override
  late final GeneratedColumn<String> scheduledDate = GeneratedColumn<String>(
    'scheduled_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scheduledTimeMeta = const VerificationMeta(
    'scheduledTime',
  );
  @override
  late final GeneratedColumn<String> scheduledTime = GeneratedColumn<String>(
    'scheduled_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetDeadlineMeta = const VerificationMeta(
    'targetDeadline',
  );
  @override
  late final GeneratedColumn<DateTime> targetDeadline =
      GeneratedColumn<DateTime>(
        'target_deadline',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _targetDeadlineUtcOffsetMinutesMeta =
      const VerificationMeta('targetDeadlineUtcOffsetMinutes');
  @override
  late final GeneratedColumn<int> targetDeadlineUtcOffsetMinutes =
      GeneratedColumn<int>(
        'target_deadline_utc_offset_minutes',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quadrantMeta = const VerificationMeta(
    'quadrant',
  );
  @override
  late final GeneratedColumn<String> quadrant = GeneratedColumn<String>(
    'quadrant',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _estimatedDurationMinutesMeta =
      const VerificationMeta('estimatedDurationMinutes');
  @override
  late final GeneratedColumn<int> estimatedDurationMinutes =
      GeneratedColumn<int>(
        'estimated_duration_minutes',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _focusMinutesMeta = const VerificationMeta(
    'focusMinutes',
  );
  @override
  late final GeneratedColumn<int> focusMinutes = GeneratedColumn<int>(
    'focus_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _focusShortBreakMinutesMeta =
      const VerificationMeta('focusShortBreakMinutes');
  @override
  late final GeneratedColumn<int> focusShortBreakMinutes = GeneratedColumn<int>(
    'focus_short_break_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _focusLongBreakMinutesMeta =
      const VerificationMeta('focusLongBreakMinutes');
  @override
  late final GeneratedColumn<int> focusLongBreakMinutes = GeneratedColumn<int>(
    'focus_long_break_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _focusLongBreakEveryMeta =
      const VerificationMeta('focusLongBreakEvery');
  @override
  late final GeneratedColumn<int> focusLongBreakEvery = GeneratedColumn<int>(
    'focus_long_break_every',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _branchIdMeta = const VerificationMeta(
    'branchId',
  );
  @override
  late final GeneratedColumn<String> branchId = GeneratedColumn<String>(
    'branch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortKeyMeta = const VerificationMeta(
    'sortKey',
  );
  @override
  late final GeneratedColumn<double> sortKey = GeneratedColumn<double>(
    'sort_key',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _checklistJsonMeta = const VerificationMeta(
    'checklistJson',
  );
  @override
  late final GeneratedColumn<String> checklistJson = GeneratedColumn<String>(
    'checklist_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant<String>('[]'),
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completionChangedAtMeta =
      const VerificationMeta('completionChangedAt');
  @override
  late final GeneratedColumn<DateTime> completionChangedAt =
      GeneratedColumn<DateTime>(
        'completion_changed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    taskId,
    title,
    description,
    scheduledDate,
    scheduledTime,
    targetDeadline,
    targetDeadlineUtcOffsetMinutes,
    category,
    quadrant,
    estimatedDurationMinutes,
    focusMinutes,
    focusShortBreakMinutes,
    focusLongBreakMinutes,
    focusLongBreakEvery,
    projectId,
    branchId,
    sortKey,
    checklistJson,
    completedAt,
    completionChangedAt,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'task_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaskRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('scheduled_date')) {
      context.handle(
        _scheduledDateMeta,
        scheduledDate.isAcceptableOrUnknown(
          data['scheduled_date']!,
          _scheduledDateMeta,
        ),
      );
    }
    if (data.containsKey('scheduled_time')) {
      context.handle(
        _scheduledTimeMeta,
        scheduledTime.isAcceptableOrUnknown(
          data['scheduled_time']!,
          _scheduledTimeMeta,
        ),
      );
    }
    if (data.containsKey('target_deadline')) {
      context.handle(
        _targetDeadlineMeta,
        targetDeadline.isAcceptableOrUnknown(
          data['target_deadline']!,
          _targetDeadlineMeta,
        ),
      );
    }
    if (data.containsKey('target_deadline_utc_offset_minutes')) {
      context.handle(
        _targetDeadlineUtcOffsetMinutesMeta,
        targetDeadlineUtcOffsetMinutes.isAcceptableOrUnknown(
          data['target_deadline_utc_offset_minutes']!,
          _targetDeadlineUtcOffsetMinutesMeta,
        ),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('quadrant')) {
      context.handle(
        _quadrantMeta,
        quadrant.isAcceptableOrUnknown(data['quadrant']!, _quadrantMeta),
      );
    } else if (isInserting) {
      context.missing(_quadrantMeta);
    }
    if (data.containsKey('estimated_duration_minutes')) {
      context.handle(
        _estimatedDurationMinutesMeta,
        estimatedDurationMinutes.isAcceptableOrUnknown(
          data['estimated_duration_minutes']!,
          _estimatedDurationMinutesMeta,
        ),
      );
    }
    if (data.containsKey('focus_minutes')) {
      context.handle(
        _focusMinutesMeta,
        focusMinutes.isAcceptableOrUnknown(
          data['focus_minutes']!,
          _focusMinutesMeta,
        ),
      );
    }
    if (data.containsKey('focus_short_break_minutes')) {
      context.handle(
        _focusShortBreakMinutesMeta,
        focusShortBreakMinutes.isAcceptableOrUnknown(
          data['focus_short_break_minutes']!,
          _focusShortBreakMinutesMeta,
        ),
      );
    }
    if (data.containsKey('focus_long_break_minutes')) {
      context.handle(
        _focusLongBreakMinutesMeta,
        focusLongBreakMinutes.isAcceptableOrUnknown(
          data['focus_long_break_minutes']!,
          _focusLongBreakMinutesMeta,
        ),
      );
    }
    if (data.containsKey('focus_long_break_every')) {
      context.handle(
        _focusLongBreakEveryMeta,
        focusLongBreakEvery.isAcceptableOrUnknown(
          data['focus_long_break_every']!,
          _focusLongBreakEveryMeta,
        ),
      );
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    }
    if (data.containsKey('branch_id')) {
      context.handle(
        _branchIdMeta,
        branchId.isAcceptableOrUnknown(data['branch_id']!, _branchIdMeta),
      );
    }
    if (data.containsKey('sort_key')) {
      context.handle(
        _sortKeyMeta,
        sortKey.isAcceptableOrUnknown(data['sort_key']!, _sortKeyMeta),
      );
    }
    if (data.containsKey('checklist_json')) {
      context.handle(
        _checklistJsonMeta,
        checklistJson.isAcceptableOrUnknown(
          data['checklist_json']!,
          _checklistJsonMeta,
        ),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('completion_changed_at')) {
      context.handle(
        _completionChangedAtMeta,
        completionChangedAt.isAcceptableOrUnknown(
          data['completion_changed_at']!,
          _completionChangedAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, taskId};
  @override
  TaskRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskRecord(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      scheduledDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheduled_date'],
      ),
      scheduledTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheduled_time'],
      ),
      targetDeadline: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}target_deadline'],
      ),
      targetDeadlineUtcOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_deadline_utc_offset_minutes'],
      ),
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      quadrant: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quadrant'],
      )!,
      estimatedDurationMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}estimated_duration_minutes'],
      ),
      focusMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}focus_minutes'],
      ),
      focusShortBreakMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}focus_short_break_minutes'],
      ),
      focusLongBreakMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}focus_long_break_minutes'],
      ),
      focusLongBreakEvery: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}focus_long_break_every'],
      ),
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      ),
      branchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}branch_id'],
      ),
      sortKey: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sort_key'],
      ),
      checklistJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checklist_json'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      completionChangedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completion_changed_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $TaskRecordsTable createAlias(String alias) {
    return $TaskRecordsTable(attachedDatabase, alias);
  }
}

class TaskRecord extends DataClass implements Insertable<TaskRecord> {
  final String accountId;
  final String taskId;
  final String title;
  final String? description;

  /// Nullable since schema version 15: a project task may have no day (011).
  final String? scheduledDate;
  final String? scheduledTime;
  final DateTime? targetDeadline;
  final int? targetDeadlineUtcOffsetMinutes;
  final String category;
  final String quadrant;
  final int? estimatedDurationMinutes;

  /// Added in schema version 14: the task's own focus (Pomodoro) settings
  /// (010, 2026-12-13). All four are set together or all are null.
  final int? focusMinutes;
  final int? focusShortBreakMinutes;
  final int? focusLongBreakMinutes;
  final int? focusLongBreakEvery;

  /// Added in schema version 15: the task's place in a project (011).
  /// `project_id` and `sort_key` are set together; `branch_id` only with them.
  final String? projectId;
  final String? branchId;
  final double? sortKey;
  final String checklistJson;
  final DateTime? completedAt;

  /// Tasks owns this transition revision; map status projections only read it.
  final DateTime? completionChangedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const TaskRecord({
    required this.accountId,
    required this.taskId,
    required this.title,
    this.description,
    this.scheduledDate,
    this.scheduledTime,
    this.targetDeadline,
    this.targetDeadlineUtcOffsetMinutes,
    required this.category,
    required this.quadrant,
    this.estimatedDurationMinutes,
    this.focusMinutes,
    this.focusShortBreakMinutes,
    this.focusLongBreakMinutes,
    this.focusLongBreakEvery,
    this.projectId,
    this.branchId,
    this.sortKey,
    required this.checklistJson,
    this.completedAt,
    this.completionChangedAt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['task_id'] = Variable<String>(taskId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || scheduledDate != null) {
      map['scheduled_date'] = Variable<String>(scheduledDate);
    }
    if (!nullToAbsent || scheduledTime != null) {
      map['scheduled_time'] = Variable<String>(scheduledTime);
    }
    if (!nullToAbsent || targetDeadline != null) {
      map['target_deadline'] = Variable<DateTime>(targetDeadline);
    }
    if (!nullToAbsent || targetDeadlineUtcOffsetMinutes != null) {
      map['target_deadline_utc_offset_minutes'] = Variable<int>(
        targetDeadlineUtcOffsetMinutes,
      );
    }
    map['category'] = Variable<String>(category);
    map['quadrant'] = Variable<String>(quadrant);
    if (!nullToAbsent || estimatedDurationMinutes != null) {
      map['estimated_duration_minutes'] = Variable<int>(
        estimatedDurationMinutes,
      );
    }
    if (!nullToAbsent || focusMinutes != null) {
      map['focus_minutes'] = Variable<int>(focusMinutes);
    }
    if (!nullToAbsent || focusShortBreakMinutes != null) {
      map['focus_short_break_minutes'] = Variable<int>(focusShortBreakMinutes);
    }
    if (!nullToAbsent || focusLongBreakMinutes != null) {
      map['focus_long_break_minutes'] = Variable<int>(focusLongBreakMinutes);
    }
    if (!nullToAbsent || focusLongBreakEvery != null) {
      map['focus_long_break_every'] = Variable<int>(focusLongBreakEvery);
    }
    if (!nullToAbsent || projectId != null) {
      map['project_id'] = Variable<String>(projectId);
    }
    if (!nullToAbsent || branchId != null) {
      map['branch_id'] = Variable<String>(branchId);
    }
    if (!nullToAbsent || sortKey != null) {
      map['sort_key'] = Variable<double>(sortKey);
    }
    map['checklist_json'] = Variable<String>(checklistJson);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    if (!nullToAbsent || completionChangedAt != null) {
      map['completion_changed_at'] = Variable<DateTime>(completionChangedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  TaskRecordsCompanion toCompanion(bool nullToAbsent) {
    return TaskRecordsCompanion(
      accountId: Value(accountId),
      taskId: Value(taskId),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      scheduledDate: scheduledDate == null && nullToAbsent
          ? const Value.absent()
          : Value(scheduledDate),
      scheduledTime: scheduledTime == null && nullToAbsent
          ? const Value.absent()
          : Value(scheduledTime),
      targetDeadline: targetDeadline == null && nullToAbsent
          ? const Value.absent()
          : Value(targetDeadline),
      targetDeadlineUtcOffsetMinutes:
          targetDeadlineUtcOffsetMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(targetDeadlineUtcOffsetMinutes),
      category: Value(category),
      quadrant: Value(quadrant),
      estimatedDurationMinutes: estimatedDurationMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(estimatedDurationMinutes),
      focusMinutes: focusMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(focusMinutes),
      focusShortBreakMinutes: focusShortBreakMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(focusShortBreakMinutes),
      focusLongBreakMinutes: focusLongBreakMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(focusLongBreakMinutes),
      focusLongBreakEvery: focusLongBreakEvery == null && nullToAbsent
          ? const Value.absent()
          : Value(focusLongBreakEvery),
      projectId: projectId == null && nullToAbsent
          ? const Value.absent()
          : Value(projectId),
      branchId: branchId == null && nullToAbsent
          ? const Value.absent()
          : Value(branchId),
      sortKey: sortKey == null && nullToAbsent
          ? const Value.absent()
          : Value(sortKey),
      checklistJson: Value(checklistJson),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      completionChangedAt: completionChangedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completionChangedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory TaskRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TaskRecord(
      accountId: serializer.fromJson<String>(json['accountId']),
      taskId: serializer.fromJson<String>(json['taskId']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      scheduledDate: serializer.fromJson<String?>(json['scheduledDate']),
      scheduledTime: serializer.fromJson<String?>(json['scheduledTime']),
      targetDeadline: serializer.fromJson<DateTime?>(json['targetDeadline']),
      targetDeadlineUtcOffsetMinutes: serializer.fromJson<int?>(
        json['targetDeadlineUtcOffsetMinutes'],
      ),
      category: serializer.fromJson<String>(json['category']),
      quadrant: serializer.fromJson<String>(json['quadrant']),
      estimatedDurationMinutes: serializer.fromJson<int?>(
        json['estimatedDurationMinutes'],
      ),
      focusMinutes: serializer.fromJson<int?>(json['focusMinutes']),
      focusShortBreakMinutes: serializer.fromJson<int?>(
        json['focusShortBreakMinutes'],
      ),
      focusLongBreakMinutes: serializer.fromJson<int?>(
        json['focusLongBreakMinutes'],
      ),
      focusLongBreakEvery: serializer.fromJson<int?>(
        json['focusLongBreakEvery'],
      ),
      projectId: serializer.fromJson<String?>(json['projectId']),
      branchId: serializer.fromJson<String?>(json['branchId']),
      sortKey: serializer.fromJson<double?>(json['sortKey']),
      checklistJson: serializer.fromJson<String>(json['checklistJson']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      completionChangedAt: serializer.fromJson<DateTime?>(
        json['completionChangedAt'],
      ),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'taskId': serializer.toJson<String>(taskId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'scheduledDate': serializer.toJson<String?>(scheduledDate),
      'scheduledTime': serializer.toJson<String?>(scheduledTime),
      'targetDeadline': serializer.toJson<DateTime?>(targetDeadline),
      'targetDeadlineUtcOffsetMinutes': serializer.toJson<int?>(
        targetDeadlineUtcOffsetMinutes,
      ),
      'category': serializer.toJson<String>(category),
      'quadrant': serializer.toJson<String>(quadrant),
      'estimatedDurationMinutes': serializer.toJson<int?>(
        estimatedDurationMinutes,
      ),
      'focusMinutes': serializer.toJson<int?>(focusMinutes),
      'focusShortBreakMinutes': serializer.toJson<int?>(focusShortBreakMinutes),
      'focusLongBreakMinutes': serializer.toJson<int?>(focusLongBreakMinutes),
      'focusLongBreakEvery': serializer.toJson<int?>(focusLongBreakEvery),
      'projectId': serializer.toJson<String?>(projectId),
      'branchId': serializer.toJson<String?>(branchId),
      'sortKey': serializer.toJson<double?>(sortKey),
      'checklistJson': serializer.toJson<String>(checklistJson),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'completionChangedAt': serializer.toJson<DateTime?>(completionChangedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  TaskRecord copyWith({
    String? accountId,
    String? taskId,
    String? title,
    Value<String?> description = const Value.absent(),
    Value<String?> scheduledDate = const Value.absent(),
    Value<String?> scheduledTime = const Value.absent(),
    Value<DateTime?> targetDeadline = const Value.absent(),
    Value<int?> targetDeadlineUtcOffsetMinutes = const Value.absent(),
    String? category,
    String? quadrant,
    Value<int?> estimatedDurationMinutes = const Value.absent(),
    Value<int?> focusMinutes = const Value.absent(),
    Value<int?> focusShortBreakMinutes = const Value.absent(),
    Value<int?> focusLongBreakMinutes = const Value.absent(),
    Value<int?> focusLongBreakEvery = const Value.absent(),
    Value<String?> projectId = const Value.absent(),
    Value<String?> branchId = const Value.absent(),
    Value<double?> sortKey = const Value.absent(),
    String? checklistJson,
    Value<DateTime?> completedAt = const Value.absent(),
    Value<DateTime?> completionChangedAt = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => TaskRecord(
    accountId: accountId ?? this.accountId,
    taskId: taskId ?? this.taskId,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    scheduledDate: scheduledDate.present
        ? scheduledDate.value
        : this.scheduledDate,
    scheduledTime: scheduledTime.present
        ? scheduledTime.value
        : this.scheduledTime,
    targetDeadline: targetDeadline.present
        ? targetDeadline.value
        : this.targetDeadline,
    targetDeadlineUtcOffsetMinutes: targetDeadlineUtcOffsetMinutes.present
        ? targetDeadlineUtcOffsetMinutes.value
        : this.targetDeadlineUtcOffsetMinutes,
    category: category ?? this.category,
    quadrant: quadrant ?? this.quadrant,
    estimatedDurationMinutes: estimatedDurationMinutes.present
        ? estimatedDurationMinutes.value
        : this.estimatedDurationMinutes,
    focusMinutes: focusMinutes.present ? focusMinutes.value : this.focusMinutes,
    focusShortBreakMinutes: focusShortBreakMinutes.present
        ? focusShortBreakMinutes.value
        : this.focusShortBreakMinutes,
    focusLongBreakMinutes: focusLongBreakMinutes.present
        ? focusLongBreakMinutes.value
        : this.focusLongBreakMinutes,
    focusLongBreakEvery: focusLongBreakEvery.present
        ? focusLongBreakEvery.value
        : this.focusLongBreakEvery,
    projectId: projectId.present ? projectId.value : this.projectId,
    branchId: branchId.present ? branchId.value : this.branchId,
    sortKey: sortKey.present ? sortKey.value : this.sortKey,
    checklistJson: checklistJson ?? this.checklistJson,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    completionChangedAt: completionChangedAt.present
        ? completionChangedAt.value
        : this.completionChangedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  TaskRecord copyWithCompanion(TaskRecordsCompanion data) {
    return TaskRecord(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      scheduledDate: data.scheduledDate.present
          ? data.scheduledDate.value
          : this.scheduledDate,
      scheduledTime: data.scheduledTime.present
          ? data.scheduledTime.value
          : this.scheduledTime,
      targetDeadline: data.targetDeadline.present
          ? data.targetDeadline.value
          : this.targetDeadline,
      targetDeadlineUtcOffsetMinutes:
          data.targetDeadlineUtcOffsetMinutes.present
          ? data.targetDeadlineUtcOffsetMinutes.value
          : this.targetDeadlineUtcOffsetMinutes,
      category: data.category.present ? data.category.value : this.category,
      quadrant: data.quadrant.present ? data.quadrant.value : this.quadrant,
      estimatedDurationMinutes: data.estimatedDurationMinutes.present
          ? data.estimatedDurationMinutes.value
          : this.estimatedDurationMinutes,
      focusMinutes: data.focusMinutes.present
          ? data.focusMinutes.value
          : this.focusMinutes,
      focusShortBreakMinutes: data.focusShortBreakMinutes.present
          ? data.focusShortBreakMinutes.value
          : this.focusShortBreakMinutes,
      focusLongBreakMinutes: data.focusLongBreakMinutes.present
          ? data.focusLongBreakMinutes.value
          : this.focusLongBreakMinutes,
      focusLongBreakEvery: data.focusLongBreakEvery.present
          ? data.focusLongBreakEvery.value
          : this.focusLongBreakEvery,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      branchId: data.branchId.present ? data.branchId.value : this.branchId,
      sortKey: data.sortKey.present ? data.sortKey.value : this.sortKey,
      checklistJson: data.checklistJson.present
          ? data.checklistJson.value
          : this.checklistJson,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      completionChangedAt: data.completionChangedAt.present
          ? data.completionChangedAt.value
          : this.completionChangedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TaskRecord(')
          ..write('accountId: $accountId, ')
          ..write('taskId: $taskId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('scheduledDate: $scheduledDate, ')
          ..write('scheduledTime: $scheduledTime, ')
          ..write('targetDeadline: $targetDeadline, ')
          ..write(
            'targetDeadlineUtcOffsetMinutes: $targetDeadlineUtcOffsetMinutes, ',
          )
          ..write('category: $category, ')
          ..write('quadrant: $quadrant, ')
          ..write('estimatedDurationMinutes: $estimatedDurationMinutes, ')
          ..write('focusMinutes: $focusMinutes, ')
          ..write('focusShortBreakMinutes: $focusShortBreakMinutes, ')
          ..write('focusLongBreakMinutes: $focusLongBreakMinutes, ')
          ..write('focusLongBreakEvery: $focusLongBreakEvery, ')
          ..write('projectId: $projectId, ')
          ..write('branchId: $branchId, ')
          ..write('sortKey: $sortKey, ')
          ..write('checklistJson: $checklistJson, ')
          ..write('completedAt: $completedAt, ')
          ..write('completionChangedAt: $completionChangedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    accountId,
    taskId,
    title,
    description,
    scheduledDate,
    scheduledTime,
    targetDeadline,
    targetDeadlineUtcOffsetMinutes,
    category,
    quadrant,
    estimatedDurationMinutes,
    focusMinutes,
    focusShortBreakMinutes,
    focusLongBreakMinutes,
    focusLongBreakEvery,
    projectId,
    branchId,
    sortKey,
    checklistJson,
    completedAt,
    completionChangedAt,
    createdAt,
    updatedAt,
    deletedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TaskRecord &&
          other.accountId == this.accountId &&
          other.taskId == this.taskId &&
          other.title == this.title &&
          other.description == this.description &&
          other.scheduledDate == this.scheduledDate &&
          other.scheduledTime == this.scheduledTime &&
          other.targetDeadline == this.targetDeadline &&
          other.targetDeadlineUtcOffsetMinutes ==
              this.targetDeadlineUtcOffsetMinutes &&
          other.category == this.category &&
          other.quadrant == this.quadrant &&
          other.estimatedDurationMinutes == this.estimatedDurationMinutes &&
          other.focusMinutes == this.focusMinutes &&
          other.focusShortBreakMinutes == this.focusShortBreakMinutes &&
          other.focusLongBreakMinutes == this.focusLongBreakMinutes &&
          other.focusLongBreakEvery == this.focusLongBreakEvery &&
          other.projectId == this.projectId &&
          other.branchId == this.branchId &&
          other.sortKey == this.sortKey &&
          other.checklistJson == this.checklistJson &&
          other.completedAt == this.completedAt &&
          other.completionChangedAt == this.completionChangedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class TaskRecordsCompanion extends UpdateCompanion<TaskRecord> {
  final Value<String> accountId;
  final Value<String> taskId;
  final Value<String> title;
  final Value<String?> description;
  final Value<String?> scheduledDate;
  final Value<String?> scheduledTime;
  final Value<DateTime?> targetDeadline;
  final Value<int?> targetDeadlineUtcOffsetMinutes;
  final Value<String> category;
  final Value<String> quadrant;
  final Value<int?> estimatedDurationMinutes;
  final Value<int?> focusMinutes;
  final Value<int?> focusShortBreakMinutes;
  final Value<int?> focusLongBreakMinutes;
  final Value<int?> focusLongBreakEvery;
  final Value<String?> projectId;
  final Value<String?> branchId;
  final Value<double?> sortKey;
  final Value<String> checklistJson;
  final Value<DateTime?> completedAt;
  final Value<DateTime?> completionChangedAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const TaskRecordsCompanion({
    this.accountId = const Value.absent(),
    this.taskId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.scheduledDate = const Value.absent(),
    this.scheduledTime = const Value.absent(),
    this.targetDeadline = const Value.absent(),
    this.targetDeadlineUtcOffsetMinutes = const Value.absent(),
    this.category = const Value.absent(),
    this.quadrant = const Value.absent(),
    this.estimatedDurationMinutes = const Value.absent(),
    this.focusMinutes = const Value.absent(),
    this.focusShortBreakMinutes = const Value.absent(),
    this.focusLongBreakMinutes = const Value.absent(),
    this.focusLongBreakEvery = const Value.absent(),
    this.projectId = const Value.absent(),
    this.branchId = const Value.absent(),
    this.sortKey = const Value.absent(),
    this.checklistJson = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.completionChangedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TaskRecordsCompanion.insert({
    required String accountId,
    required String taskId,
    required String title,
    this.description = const Value.absent(),
    this.scheduledDate = const Value.absent(),
    this.scheduledTime = const Value.absent(),
    this.targetDeadline = const Value.absent(),
    this.targetDeadlineUtcOffsetMinutes = const Value.absent(),
    required String category,
    required String quadrant,
    this.estimatedDurationMinutes = const Value.absent(),
    this.focusMinutes = const Value.absent(),
    this.focusShortBreakMinutes = const Value.absent(),
    this.focusLongBreakMinutes = const Value.absent(),
    this.focusLongBreakEvery = const Value.absent(),
    this.projectId = const Value.absent(),
    this.branchId = const Value.absent(),
    this.sortKey = const Value.absent(),
    this.checklistJson = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.completionChangedAt = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       taskId = Value(taskId),
       title = Value(title),
       category = Value(category),
       quadrant = Value(quadrant),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<TaskRecord> custom({
    Expression<String>? accountId,
    Expression<String>? taskId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? scheduledDate,
    Expression<String>? scheduledTime,
    Expression<DateTime>? targetDeadline,
    Expression<int>? targetDeadlineUtcOffsetMinutes,
    Expression<String>? category,
    Expression<String>? quadrant,
    Expression<int>? estimatedDurationMinutes,
    Expression<int>? focusMinutes,
    Expression<int>? focusShortBreakMinutes,
    Expression<int>? focusLongBreakMinutes,
    Expression<int>? focusLongBreakEvery,
    Expression<String>? projectId,
    Expression<String>? branchId,
    Expression<double>? sortKey,
    Expression<String>? checklistJson,
    Expression<DateTime>? completedAt,
    Expression<DateTime>? completionChangedAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (taskId != null) 'task_id': taskId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (scheduledDate != null) 'scheduled_date': scheduledDate,
      if (scheduledTime != null) 'scheduled_time': scheduledTime,
      if (targetDeadline != null) 'target_deadline': targetDeadline,
      if (targetDeadlineUtcOffsetMinutes != null)
        'target_deadline_utc_offset_minutes': targetDeadlineUtcOffsetMinutes,
      if (category != null) 'category': category,
      if (quadrant != null) 'quadrant': quadrant,
      if (estimatedDurationMinutes != null)
        'estimated_duration_minutes': estimatedDurationMinutes,
      if (focusMinutes != null) 'focus_minutes': focusMinutes,
      if (focusShortBreakMinutes != null)
        'focus_short_break_minutes': focusShortBreakMinutes,
      if (focusLongBreakMinutes != null)
        'focus_long_break_minutes': focusLongBreakMinutes,
      if (focusLongBreakEvery != null)
        'focus_long_break_every': focusLongBreakEvery,
      if (projectId != null) 'project_id': projectId,
      if (branchId != null) 'branch_id': branchId,
      if (sortKey != null) 'sort_key': sortKey,
      if (checklistJson != null) 'checklist_json': checklistJson,
      if (completedAt != null) 'completed_at': completedAt,
      if (completionChangedAt != null)
        'completion_changed_at': completionChangedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TaskRecordsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? taskId,
    Value<String>? title,
    Value<String?>? description,
    Value<String?>? scheduledDate,
    Value<String?>? scheduledTime,
    Value<DateTime?>? targetDeadline,
    Value<int?>? targetDeadlineUtcOffsetMinutes,
    Value<String>? category,
    Value<String>? quadrant,
    Value<int?>? estimatedDurationMinutes,
    Value<int?>? focusMinutes,
    Value<int?>? focusShortBreakMinutes,
    Value<int?>? focusLongBreakMinutes,
    Value<int?>? focusLongBreakEvery,
    Value<String?>? projectId,
    Value<String?>? branchId,
    Value<double?>? sortKey,
    Value<String>? checklistJson,
    Value<DateTime?>? completedAt,
    Value<DateTime?>? completionChangedAt,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return TaskRecordsCompanion(
      accountId: accountId ?? this.accountId,
      taskId: taskId ?? this.taskId,
      title: title ?? this.title,
      description: description ?? this.description,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      targetDeadline: targetDeadline ?? this.targetDeadline,
      targetDeadlineUtcOffsetMinutes:
          targetDeadlineUtcOffsetMinutes ?? this.targetDeadlineUtcOffsetMinutes,
      category: category ?? this.category,
      quadrant: quadrant ?? this.quadrant,
      estimatedDurationMinutes:
          estimatedDurationMinutes ?? this.estimatedDurationMinutes,
      focusMinutes: focusMinutes ?? this.focusMinutes,
      focusShortBreakMinutes:
          focusShortBreakMinutes ?? this.focusShortBreakMinutes,
      focusLongBreakMinutes:
          focusLongBreakMinutes ?? this.focusLongBreakMinutes,
      focusLongBreakEvery: focusLongBreakEvery ?? this.focusLongBreakEvery,
      projectId: projectId ?? this.projectId,
      branchId: branchId ?? this.branchId,
      sortKey: sortKey ?? this.sortKey,
      checklistJson: checklistJson ?? this.checklistJson,
      completedAt: completedAt ?? this.completedAt,
      completionChangedAt: completionChangedAt ?? this.completionChangedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (scheduledDate.present) {
      map['scheduled_date'] = Variable<String>(scheduledDate.value);
    }
    if (scheduledTime.present) {
      map['scheduled_time'] = Variable<String>(scheduledTime.value);
    }
    if (targetDeadline.present) {
      map['target_deadline'] = Variable<DateTime>(targetDeadline.value);
    }
    if (targetDeadlineUtcOffsetMinutes.present) {
      map['target_deadline_utc_offset_minutes'] = Variable<int>(
        targetDeadlineUtcOffsetMinutes.value,
      );
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (quadrant.present) {
      map['quadrant'] = Variable<String>(quadrant.value);
    }
    if (estimatedDurationMinutes.present) {
      map['estimated_duration_minutes'] = Variable<int>(
        estimatedDurationMinutes.value,
      );
    }
    if (focusMinutes.present) {
      map['focus_minutes'] = Variable<int>(focusMinutes.value);
    }
    if (focusShortBreakMinutes.present) {
      map['focus_short_break_minutes'] = Variable<int>(
        focusShortBreakMinutes.value,
      );
    }
    if (focusLongBreakMinutes.present) {
      map['focus_long_break_minutes'] = Variable<int>(
        focusLongBreakMinutes.value,
      );
    }
    if (focusLongBreakEvery.present) {
      map['focus_long_break_every'] = Variable<int>(focusLongBreakEvery.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (branchId.present) {
      map['branch_id'] = Variable<String>(branchId.value);
    }
    if (sortKey.present) {
      map['sort_key'] = Variable<double>(sortKey.value);
    }
    if (checklistJson.present) {
      map['checklist_json'] = Variable<String>(checklistJson.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (completionChangedAt.present) {
      map['completion_changed_at'] = Variable<DateTime>(
        completionChangedAt.value,
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaskRecordsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('taskId: $taskId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('scheduledDate: $scheduledDate, ')
          ..write('scheduledTime: $scheduledTime, ')
          ..write('targetDeadline: $targetDeadline, ')
          ..write(
            'targetDeadlineUtcOffsetMinutes: $targetDeadlineUtcOffsetMinutes, ',
          )
          ..write('category: $category, ')
          ..write('quadrant: $quadrant, ')
          ..write('estimatedDurationMinutes: $estimatedDurationMinutes, ')
          ..write('focusMinutes: $focusMinutes, ')
          ..write('focusShortBreakMinutes: $focusShortBreakMinutes, ')
          ..write('focusLongBreakMinutes: $focusLongBreakMinutes, ')
          ..write('focusLongBreakEvery: $focusLongBreakEvery, ')
          ..write('projectId: $projectId, ')
          ..write('branchId: $branchId, ')
          ..write('sortKey: $sortKey, ')
          ..write('checklistJson: $checklistJson, ')
          ..write('completedAt: $completedAt, ')
          ..write('completionChangedAt: $completionChangedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $XpAwardsTable extends XpAwards with TableInfo<$XpAwardsTable, XpAward> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $XpAwardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  @override
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  @override
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _awardedAtMeta = const VerificationMeta(
    'awardedAt',
  );
  @override
  late final GeneratedColumn<DateTime> awardedAt = GeneratedColumn<DateTime>(
    'awarded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    source,
    sourceId,
    amount,
    awardedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'xp_awards';
  @override
  VerificationContext validateIntegrity(
    Insertable<XpAward> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('awarded_at')) {
      context.handle(
        _awardedAtMeta,
        awardedAt.isAcceptableOrUnknown(data['awarded_at']!, _awardedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_awardedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, source, sourceId};
  @override
  XpAward map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return XpAward(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      awardedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}awarded_at'],
      )!,
    );
  }

  @override
  $XpAwardsTable createAlias(String alias) {
    return $XpAwardsTable(attachedDatabase, alias);
  }
}

class XpAward extends DataClass implements Insertable<XpAward> {
  final String accountId;
  final String source;
  final String sourceId;
  final int amount;
  final DateTime awardedAt;
  const XpAward({
    required this.accountId,
    required this.source,
    required this.sourceId,
    required this.amount,
    required this.awardedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['source'] = Variable<String>(source);
    map['source_id'] = Variable<String>(sourceId);
    map['amount'] = Variable<int>(amount);
    map['awarded_at'] = Variable<DateTime>(awardedAt);
    return map;
  }

  XpAwardsCompanion toCompanion(bool nullToAbsent) {
    return XpAwardsCompanion(
      accountId: Value(accountId),
      source: Value(source),
      sourceId: Value(sourceId),
      amount: Value(amount),
      awardedAt: Value(awardedAt),
    );
  }

  factory XpAward.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return XpAward(
      accountId: serializer.fromJson<String>(json['accountId']),
      source: serializer.fromJson<String>(json['source']),
      sourceId: serializer.fromJson<String>(json['sourceId']),
      amount: serializer.fromJson<int>(json['amount']),
      awardedAt: serializer.fromJson<DateTime>(json['awardedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'source': serializer.toJson<String>(source),
      'sourceId': serializer.toJson<String>(sourceId),
      'amount': serializer.toJson<int>(amount),
      'awardedAt': serializer.toJson<DateTime>(awardedAt),
    };
  }

  XpAward copyWith({
    String? accountId,
    String? source,
    String? sourceId,
    int? amount,
    DateTime? awardedAt,
  }) => XpAward(
    accountId: accountId ?? this.accountId,
    source: source ?? this.source,
    sourceId: sourceId ?? this.sourceId,
    amount: amount ?? this.amount,
    awardedAt: awardedAt ?? this.awardedAt,
  );
  XpAward copyWithCompanion(XpAwardsCompanion data) {
    return XpAward(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      source: data.source.present ? data.source.value : this.source,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      amount: data.amount.present ? data.amount.value : this.amount,
      awardedAt: data.awardedAt.present ? data.awardedAt.value : this.awardedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('XpAward(')
          ..write('accountId: $accountId, ')
          ..write('source: $source, ')
          ..write('sourceId: $sourceId, ')
          ..write('amount: $amount, ')
          ..write('awardedAt: $awardedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(accountId, source, sourceId, amount, awardedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is XpAward &&
          other.accountId == this.accountId &&
          other.source == this.source &&
          other.sourceId == this.sourceId &&
          other.amount == this.amount &&
          other.awardedAt == this.awardedAt);
}

class XpAwardsCompanion extends UpdateCompanion<XpAward> {
  final Value<String> accountId;
  final Value<String> source;
  final Value<String> sourceId;
  final Value<int> amount;
  final Value<DateTime> awardedAt;
  final Value<int> rowid;
  const XpAwardsCompanion({
    this.accountId = const Value.absent(),
    this.source = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.amount = const Value.absent(),
    this.awardedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  XpAwardsCompanion.insert({
    required String accountId,
    required String source,
    required String sourceId,
    required int amount,
    required DateTime awardedAt,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       source = Value(source),
       sourceId = Value(sourceId),
       amount = Value(amount),
       awardedAt = Value(awardedAt);
  static Insertable<XpAward> custom({
    Expression<String>? accountId,
    Expression<String>? source,
    Expression<String>? sourceId,
    Expression<int>? amount,
    Expression<DateTime>? awardedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (source != null) 'source': source,
      if (sourceId != null) 'source_id': sourceId,
      if (amount != null) 'amount': amount,
      if (awardedAt != null) 'awarded_at': awardedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  XpAwardsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? source,
    Value<String>? sourceId,
    Value<int>? amount,
    Value<DateTime>? awardedAt,
    Value<int>? rowid,
  }) {
    return XpAwardsCompanion(
      accountId: accountId ?? this.accountId,
      source: source ?? this.source,
      sourceId: sourceId ?? this.sourceId,
      amount: amount ?? this.amount,
      awardedAt: awardedAt ?? this.awardedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (awardedAt.present) {
      map['awarded_at'] = Variable<DateTime>(awardedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('XpAwardsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('source: $source, ')
          ..write('sourceId: $sourceId, ')
          ..write('amount: $amount, ')
          ..write('awardedAt: $awardedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HabitRecordsTable extends HabitRecords
    with TableInfo<$HabitRecordsTable, HabitRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HabitRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _habitIdMeta = const VerificationMeta(
    'habitId',
  );
  @override
  late final GeneratedColumn<String> habitId = GeneratedColumn<String>(
    'habit_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduleRevisionsJsonMeta =
      const VerificationMeta('scheduleRevisionsJson');
  @override
  late final GeneratedColumn<String> scheduleRevisionsJson =
      GeneratedColumn<String>(
        'schedule_revisions_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _reminderMinuteOfDayMeta =
      const VerificationMeta('reminderMinuteOfDay');
  @override
  late final GeneratedColumn<int> reminderMinuteOfDay = GeneratedColumn<int>(
    'reminder_minute_of_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    habitId,
    name,
    scheduleRevisionsJson,
    reminderMinuteOfDay,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'habit_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<HabitRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('habit_id')) {
      context.handle(
        _habitIdMeta,
        habitId.isAcceptableOrUnknown(data['habit_id']!, _habitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_habitIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('schedule_revisions_json')) {
      context.handle(
        _scheduleRevisionsJsonMeta,
        scheduleRevisionsJson.isAcceptableOrUnknown(
          data['schedule_revisions_json']!,
          _scheduleRevisionsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduleRevisionsJsonMeta);
    }
    if (data.containsKey('reminder_minute_of_day')) {
      context.handle(
        _reminderMinuteOfDayMeta,
        reminderMinuteOfDay.isAcceptableOrUnknown(
          data['reminder_minute_of_day']!,
          _reminderMinuteOfDayMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, habitId};
  @override
  HabitRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HabitRecord(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      habitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}habit_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      scheduleRevisionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_revisions_json'],
      )!,
      reminderMinuteOfDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reminder_minute_of_day'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $HabitRecordsTable createAlias(String alias) {
    return $HabitRecordsTable(attachedDatabase, alias);
  }
}

class HabitRecord extends DataClass implements Insertable<HabitRecord> {
  final String accountId;
  final String habitId;
  final String name;
  final String scheduleRevisionsJson;
  final int? reminderMinuteOfDay;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const HabitRecord({
    required this.accountId,
    required this.habitId,
    required this.name,
    required this.scheduleRevisionsJson,
    this.reminderMinuteOfDay,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['habit_id'] = Variable<String>(habitId);
    map['name'] = Variable<String>(name);
    map['schedule_revisions_json'] = Variable<String>(scheduleRevisionsJson);
    if (!nullToAbsent || reminderMinuteOfDay != null) {
      map['reminder_minute_of_day'] = Variable<int>(reminderMinuteOfDay);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  HabitRecordsCompanion toCompanion(bool nullToAbsent) {
    return HabitRecordsCompanion(
      accountId: Value(accountId),
      habitId: Value(habitId),
      name: Value(name),
      scheduleRevisionsJson: Value(scheduleRevisionsJson),
      reminderMinuteOfDay: reminderMinuteOfDay == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderMinuteOfDay),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory HabitRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HabitRecord(
      accountId: serializer.fromJson<String>(json['accountId']),
      habitId: serializer.fromJson<String>(json['habitId']),
      name: serializer.fromJson<String>(json['name']),
      scheduleRevisionsJson: serializer.fromJson<String>(
        json['scheduleRevisionsJson'],
      ),
      reminderMinuteOfDay: serializer.fromJson<int?>(
        json['reminderMinuteOfDay'],
      ),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'habitId': serializer.toJson<String>(habitId),
      'name': serializer.toJson<String>(name),
      'scheduleRevisionsJson': serializer.toJson<String>(scheduleRevisionsJson),
      'reminderMinuteOfDay': serializer.toJson<int?>(reminderMinuteOfDay),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  HabitRecord copyWith({
    String? accountId,
    String? habitId,
    String? name,
    String? scheduleRevisionsJson,
    Value<int?> reminderMinuteOfDay = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => HabitRecord(
    accountId: accountId ?? this.accountId,
    habitId: habitId ?? this.habitId,
    name: name ?? this.name,
    scheduleRevisionsJson: scheduleRevisionsJson ?? this.scheduleRevisionsJson,
    reminderMinuteOfDay: reminderMinuteOfDay.present
        ? reminderMinuteOfDay.value
        : this.reminderMinuteOfDay,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  HabitRecord copyWithCompanion(HabitRecordsCompanion data) {
    return HabitRecord(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      habitId: data.habitId.present ? data.habitId.value : this.habitId,
      name: data.name.present ? data.name.value : this.name,
      scheduleRevisionsJson: data.scheduleRevisionsJson.present
          ? data.scheduleRevisionsJson.value
          : this.scheduleRevisionsJson,
      reminderMinuteOfDay: data.reminderMinuteOfDay.present
          ? data.reminderMinuteOfDay.value
          : this.reminderMinuteOfDay,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HabitRecord(')
          ..write('accountId: $accountId, ')
          ..write('habitId: $habitId, ')
          ..write('name: $name, ')
          ..write('scheduleRevisionsJson: $scheduleRevisionsJson, ')
          ..write('reminderMinuteOfDay: $reminderMinuteOfDay, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    habitId,
    name,
    scheduleRevisionsJson,
    reminderMinuteOfDay,
    createdAt,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HabitRecord &&
          other.accountId == this.accountId &&
          other.habitId == this.habitId &&
          other.name == this.name &&
          other.scheduleRevisionsJson == this.scheduleRevisionsJson &&
          other.reminderMinuteOfDay == this.reminderMinuteOfDay &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class HabitRecordsCompanion extends UpdateCompanion<HabitRecord> {
  final Value<String> accountId;
  final Value<String> habitId;
  final Value<String> name;
  final Value<String> scheduleRevisionsJson;
  final Value<int?> reminderMinuteOfDay;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const HabitRecordsCompanion({
    this.accountId = const Value.absent(),
    this.habitId = const Value.absent(),
    this.name = const Value.absent(),
    this.scheduleRevisionsJson = const Value.absent(),
    this.reminderMinuteOfDay = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HabitRecordsCompanion.insert({
    required String accountId,
    required String habitId,
    required String name,
    required String scheduleRevisionsJson,
    this.reminderMinuteOfDay = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       habitId = Value(habitId),
       name = Value(name),
       scheduleRevisionsJson = Value(scheduleRevisionsJson),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<HabitRecord> custom({
    Expression<String>? accountId,
    Expression<String>? habitId,
    Expression<String>? name,
    Expression<String>? scheduleRevisionsJson,
    Expression<int>? reminderMinuteOfDay,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (habitId != null) 'habit_id': habitId,
      if (name != null) 'name': name,
      if (scheduleRevisionsJson != null)
        'schedule_revisions_json': scheduleRevisionsJson,
      if (reminderMinuteOfDay != null)
        'reminder_minute_of_day': reminderMinuteOfDay,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HabitRecordsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? habitId,
    Value<String>? name,
    Value<String>? scheduleRevisionsJson,
    Value<int?>? reminderMinuteOfDay,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return HabitRecordsCompanion(
      accountId: accountId ?? this.accountId,
      habitId: habitId ?? this.habitId,
      name: name ?? this.name,
      scheduleRevisionsJson:
          scheduleRevisionsJson ?? this.scheduleRevisionsJson,
      reminderMinuteOfDay: reminderMinuteOfDay ?? this.reminderMinuteOfDay,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (habitId.present) {
      map['habit_id'] = Variable<String>(habitId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (scheduleRevisionsJson.present) {
      map['schedule_revisions_json'] = Variable<String>(
        scheduleRevisionsJson.value,
      );
    }
    if (reminderMinuteOfDay.present) {
      map['reminder_minute_of_day'] = Variable<int>(reminderMinuteOfDay.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HabitRecordsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('habitId: $habitId, ')
          ..write('name: $name, ')
          ..write('scheduleRevisionsJson: $scheduleRevisionsJson, ')
          ..write('reminderMinuteOfDay: $reminderMinuteOfDay, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HabitDayRecordsTable extends HabitDayRecords
    with TableInfo<$HabitDayRecordsTable, HabitDayRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HabitDayRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _habitIdMeta = const VerificationMeta(
    'habitId',
  );
  @override
  late final GeneratedColumn<String> habitId = GeneratedColumn<String>(
    'habit_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localDateMeta = const VerificationMeta(
    'localDate',
  );
  @override
  late final GeneratedColumn<String> localDate = GeneratedColumn<String>(
    'local_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dailyCountMeta = const VerificationMeta(
    'dailyCount',
  );
  @override
  late final GeneratedColumn<int> dailyCount = GeneratedColumn<int>(
    'daily_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _earnedWhileDueMeta = const VerificationMeta(
    'earnedWhileDue',
  );
  @override
  late final GeneratedColumn<bool> earnedWhileDue = GeneratedColumn<bool>(
    'earned_while_due',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("earned_while_due" IN (0, 1))',
    ),
  );
  static const VerificationMeta _earnedAgainstRevisionIdMeta =
      const VerificationMeta('earnedAgainstRevisionId');
  @override
  late final GeneratedColumn<String> earnedAgainstRevisionId =
      GeneratedColumn<String>(
        'earned_against_revision_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _recordedUtcOffsetMinutesMeta =
      const VerificationMeta('recordedUtcOffsetMinutes');
  @override
  late final GeneratedColumn<int> recordedUtcOffsetMinutes =
      GeneratedColumn<int>(
        'recorded_utc_offset_minutes',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    habitId,
    localDate,
    completedAt,
    dailyCount,
    earnedWhileDue,
    earnedAgainstRevisionId,
    recordedUtcOffsetMinutes,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'habit_day_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<HabitDayRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('habit_id')) {
      context.handle(
        _habitIdMeta,
        habitId.isAcceptableOrUnknown(data['habit_id']!, _habitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_habitIdMeta);
    }
    if (data.containsKey('local_date')) {
      context.handle(
        _localDateMeta,
        localDate.isAcceptableOrUnknown(data['local_date']!, _localDateMeta),
      );
    } else if (isInserting) {
      context.missing(_localDateMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('daily_count')) {
      context.handle(
        _dailyCountMeta,
        dailyCount.isAcceptableOrUnknown(data['daily_count']!, _dailyCountMeta),
      );
    }
    if (data.containsKey('earned_while_due')) {
      context.handle(
        _earnedWhileDueMeta,
        earnedWhileDue.isAcceptableOrUnknown(
          data['earned_while_due']!,
          _earnedWhileDueMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_earnedWhileDueMeta);
    }
    if (data.containsKey('earned_against_revision_id')) {
      context.handle(
        _earnedAgainstRevisionIdMeta,
        earnedAgainstRevisionId.isAcceptableOrUnknown(
          data['earned_against_revision_id']!,
          _earnedAgainstRevisionIdMeta,
        ),
      );
    }
    if (data.containsKey('recorded_utc_offset_minutes')) {
      context.handle(
        _recordedUtcOffsetMinutesMeta,
        recordedUtcOffsetMinutes.isAcceptableOrUnknown(
          data['recorded_utc_offset_minutes']!,
          _recordedUtcOffsetMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedUtcOffsetMinutesMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, habitId, localDate};
  @override
  HabitDayRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HabitDayRecord(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      habitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}habit_id'],
      )!,
      localDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_date'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      dailyCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_count'],
      )!,
      earnedWhileDue: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}earned_while_due'],
      )!,
      earnedAgainstRevisionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}earned_against_revision_id'],
      ),
      recordedUtcOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_utc_offset_minutes'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $HabitDayRecordsTable createAlias(String alias) {
    return $HabitDayRecordsTable(attachedDatabase, alias);
  }
}

class HabitDayRecord extends DataClass implements Insertable<HabitDayRecord> {
  final String accountId;
  final String habitId;
  final String localDate;
  final DateTime? completedAt;
  final int dailyCount;
  final bool earnedWhileDue;
  final String? earnedAgainstRevisionId;
  final int recordedUtcOffsetMinutes;
  final DateTime updatedAt;
  const HabitDayRecord({
    required this.accountId,
    required this.habitId,
    required this.localDate,
    this.completedAt,
    required this.dailyCount,
    required this.earnedWhileDue,
    this.earnedAgainstRevisionId,
    required this.recordedUtcOffsetMinutes,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['habit_id'] = Variable<String>(habitId);
    map['local_date'] = Variable<String>(localDate);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['daily_count'] = Variable<int>(dailyCount);
    map['earned_while_due'] = Variable<bool>(earnedWhileDue);
    if (!nullToAbsent || earnedAgainstRevisionId != null) {
      map['earned_against_revision_id'] = Variable<String>(
        earnedAgainstRevisionId,
      );
    }
    map['recorded_utc_offset_minutes'] = Variable<int>(
      recordedUtcOffsetMinutes,
    );
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  HabitDayRecordsCompanion toCompanion(bool nullToAbsent) {
    return HabitDayRecordsCompanion(
      accountId: Value(accountId),
      habitId: Value(habitId),
      localDate: Value(localDate),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      dailyCount: Value(dailyCount),
      earnedWhileDue: Value(earnedWhileDue),
      earnedAgainstRevisionId: earnedAgainstRevisionId == null && nullToAbsent
          ? const Value.absent()
          : Value(earnedAgainstRevisionId),
      recordedUtcOffsetMinutes: Value(recordedUtcOffsetMinutes),
      updatedAt: Value(updatedAt),
    );
  }

  factory HabitDayRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HabitDayRecord(
      accountId: serializer.fromJson<String>(json['accountId']),
      habitId: serializer.fromJson<String>(json['habitId']),
      localDate: serializer.fromJson<String>(json['localDate']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      dailyCount: serializer.fromJson<int>(json['dailyCount']),
      earnedWhileDue: serializer.fromJson<bool>(json['earnedWhileDue']),
      earnedAgainstRevisionId: serializer.fromJson<String?>(
        json['earnedAgainstRevisionId'],
      ),
      recordedUtcOffsetMinutes: serializer.fromJson<int>(
        json['recordedUtcOffsetMinutes'],
      ),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'habitId': serializer.toJson<String>(habitId),
      'localDate': serializer.toJson<String>(localDate),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'dailyCount': serializer.toJson<int>(dailyCount),
      'earnedWhileDue': serializer.toJson<bool>(earnedWhileDue),
      'earnedAgainstRevisionId': serializer.toJson<String?>(
        earnedAgainstRevisionId,
      ),
      'recordedUtcOffsetMinutes': serializer.toJson<int>(
        recordedUtcOffsetMinutes,
      ),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  HabitDayRecord copyWith({
    String? accountId,
    String? habitId,
    String? localDate,
    Value<DateTime?> completedAt = const Value.absent(),
    int? dailyCount,
    bool? earnedWhileDue,
    Value<String?> earnedAgainstRevisionId = const Value.absent(),
    int? recordedUtcOffsetMinutes,
    DateTime? updatedAt,
  }) => HabitDayRecord(
    accountId: accountId ?? this.accountId,
    habitId: habitId ?? this.habitId,
    localDate: localDate ?? this.localDate,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    dailyCount: dailyCount ?? this.dailyCount,
    earnedWhileDue: earnedWhileDue ?? this.earnedWhileDue,
    earnedAgainstRevisionId: earnedAgainstRevisionId.present
        ? earnedAgainstRevisionId.value
        : this.earnedAgainstRevisionId,
    recordedUtcOffsetMinutes:
        recordedUtcOffsetMinutes ?? this.recordedUtcOffsetMinutes,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  HabitDayRecord copyWithCompanion(HabitDayRecordsCompanion data) {
    return HabitDayRecord(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      habitId: data.habitId.present ? data.habitId.value : this.habitId,
      localDate: data.localDate.present ? data.localDate.value : this.localDate,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      dailyCount: data.dailyCount.present
          ? data.dailyCount.value
          : this.dailyCount,
      earnedWhileDue: data.earnedWhileDue.present
          ? data.earnedWhileDue.value
          : this.earnedWhileDue,
      earnedAgainstRevisionId: data.earnedAgainstRevisionId.present
          ? data.earnedAgainstRevisionId.value
          : this.earnedAgainstRevisionId,
      recordedUtcOffsetMinutes: data.recordedUtcOffsetMinutes.present
          ? data.recordedUtcOffsetMinutes.value
          : this.recordedUtcOffsetMinutes,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HabitDayRecord(')
          ..write('accountId: $accountId, ')
          ..write('habitId: $habitId, ')
          ..write('localDate: $localDate, ')
          ..write('completedAt: $completedAt, ')
          ..write('dailyCount: $dailyCount, ')
          ..write('earnedWhileDue: $earnedWhileDue, ')
          ..write('earnedAgainstRevisionId: $earnedAgainstRevisionId, ')
          ..write('recordedUtcOffsetMinutes: $recordedUtcOffsetMinutes, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    habitId,
    localDate,
    completedAt,
    dailyCount,
    earnedWhileDue,
    earnedAgainstRevisionId,
    recordedUtcOffsetMinutes,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HabitDayRecord &&
          other.accountId == this.accountId &&
          other.habitId == this.habitId &&
          other.localDate == this.localDate &&
          other.completedAt == this.completedAt &&
          other.dailyCount == this.dailyCount &&
          other.earnedWhileDue == this.earnedWhileDue &&
          other.earnedAgainstRevisionId == this.earnedAgainstRevisionId &&
          other.recordedUtcOffsetMinutes == this.recordedUtcOffsetMinutes &&
          other.updatedAt == this.updatedAt);
}

class HabitDayRecordsCompanion extends UpdateCompanion<HabitDayRecord> {
  final Value<String> accountId;
  final Value<String> habitId;
  final Value<String> localDate;
  final Value<DateTime?> completedAt;
  final Value<int> dailyCount;
  final Value<bool> earnedWhileDue;
  final Value<String?> earnedAgainstRevisionId;
  final Value<int> recordedUtcOffsetMinutes;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const HabitDayRecordsCompanion({
    this.accountId = const Value.absent(),
    this.habitId = const Value.absent(),
    this.localDate = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.dailyCount = const Value.absent(),
    this.earnedWhileDue = const Value.absent(),
    this.earnedAgainstRevisionId = const Value.absent(),
    this.recordedUtcOffsetMinutes = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HabitDayRecordsCompanion.insert({
    required String accountId,
    required String habitId,
    required String localDate,
    this.completedAt = const Value.absent(),
    this.dailyCount = const Value.absent(),
    required bool earnedWhileDue,
    this.earnedAgainstRevisionId = const Value.absent(),
    required int recordedUtcOffsetMinutes,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       habitId = Value(habitId),
       localDate = Value(localDate),
       earnedWhileDue = Value(earnedWhileDue),
       recordedUtcOffsetMinutes = Value(recordedUtcOffsetMinutes),
       updatedAt = Value(updatedAt);
  static Insertable<HabitDayRecord> custom({
    Expression<String>? accountId,
    Expression<String>? habitId,
    Expression<String>? localDate,
    Expression<DateTime>? completedAt,
    Expression<int>? dailyCount,
    Expression<bool>? earnedWhileDue,
    Expression<String>? earnedAgainstRevisionId,
    Expression<int>? recordedUtcOffsetMinutes,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (habitId != null) 'habit_id': habitId,
      if (localDate != null) 'local_date': localDate,
      if (completedAt != null) 'completed_at': completedAt,
      if (dailyCount != null) 'daily_count': dailyCount,
      if (earnedWhileDue != null) 'earned_while_due': earnedWhileDue,
      if (earnedAgainstRevisionId != null)
        'earned_against_revision_id': earnedAgainstRevisionId,
      if (recordedUtcOffsetMinutes != null)
        'recorded_utc_offset_minutes': recordedUtcOffsetMinutes,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HabitDayRecordsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? habitId,
    Value<String>? localDate,
    Value<DateTime?>? completedAt,
    Value<int>? dailyCount,
    Value<bool>? earnedWhileDue,
    Value<String?>? earnedAgainstRevisionId,
    Value<int>? recordedUtcOffsetMinutes,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return HabitDayRecordsCompanion(
      accountId: accountId ?? this.accountId,
      habitId: habitId ?? this.habitId,
      localDate: localDate ?? this.localDate,
      completedAt: completedAt ?? this.completedAt,
      dailyCount: dailyCount ?? this.dailyCount,
      earnedWhileDue: earnedWhileDue ?? this.earnedWhileDue,
      earnedAgainstRevisionId:
          earnedAgainstRevisionId ?? this.earnedAgainstRevisionId,
      recordedUtcOffsetMinutes:
          recordedUtcOffsetMinutes ?? this.recordedUtcOffsetMinutes,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (habitId.present) {
      map['habit_id'] = Variable<String>(habitId.value);
    }
    if (localDate.present) {
      map['local_date'] = Variable<String>(localDate.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (dailyCount.present) {
      map['daily_count'] = Variable<int>(dailyCount.value);
    }
    if (earnedWhileDue.present) {
      map['earned_while_due'] = Variable<bool>(earnedWhileDue.value);
    }
    if (earnedAgainstRevisionId.present) {
      map['earned_against_revision_id'] = Variable<String>(
        earnedAgainstRevisionId.value,
      );
    }
    if (recordedUtcOffsetMinutes.present) {
      map['recorded_utc_offset_minutes'] = Variable<int>(
        recordedUtcOffsetMinutes.value,
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HabitDayRecordsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('habitId: $habitId, ')
          ..write('localDate: $localDate, ')
          ..write('completedAt: $completedAt, ')
          ..write('dailyCount: $dailyCount, ')
          ..write('earnedWhileDue: $earnedWhileDue, ')
          ..write('earnedAgainstRevisionId: $earnedAgainstRevisionId, ')
          ..write('recordedUtcOffsetMinutes: $recordedUtcOffsetMinutes, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MindMapRecordsTable extends MindMapRecords
    with TableInfo<$MindMapRecordsTable, MindMapRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MindMapRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mapIdMeta = const VerificationMeta('mapId');
  @override
  late final GeneratedColumn<String> mapId = GeneratedColumn<String>(
    'map_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _centralNodeIdMeta = const VerificationMeta(
    'centralNodeId',
  );
  @override
  late final GeneratedColumn<String> centralNodeId = GeneratedColumn<String>(
    'central_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _settingsJsonMeta = const VerificationMeta(
    'settingsJson',
  );
  @override
  late final GeneratedColumn<String> settingsJson = GeneratedColumn<String>(
    'settings_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionIdMeta = const VerificationMeta(
    'revisionId',
  );
  @override
  late final GeneratedColumn<String> revisionId = GeneratedColumn<String>(
    'revision_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    mapId,
    title,
    description,
    centralNodeId,
    settingsJson,
    revisionId,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mind_map_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<MindMapRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('map_id')) {
      context.handle(
        _mapIdMeta,
        mapId.isAcceptableOrUnknown(data['map_id']!, _mapIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mapIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('central_node_id')) {
      context.handle(
        _centralNodeIdMeta,
        centralNodeId.isAcceptableOrUnknown(
          data['central_node_id']!,
          _centralNodeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_centralNodeIdMeta);
    }
    if (data.containsKey('settings_json')) {
      context.handle(
        _settingsJsonMeta,
        settingsJson.isAcceptableOrUnknown(
          data['settings_json']!,
          _settingsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_settingsJsonMeta);
    }
    if (data.containsKey('revision_id')) {
      context.handle(
        _revisionIdMeta,
        revisionId.isAcceptableOrUnknown(data['revision_id']!, _revisionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, mapId};
  @override
  MindMapRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MindMapRecord(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      mapId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}map_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      centralNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}central_node_id'],
      )!,
      settingsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}settings_json'],
      )!,
      revisionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}revision_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $MindMapRecordsTable createAlias(String alias) {
    return $MindMapRecordsTable(attachedDatabase, alias);
  }
}

class MindMapRecord extends DataClass implements Insertable<MindMapRecord> {
  final String accountId;
  final String mapId;
  final String title;
  final String? description;
  final String centralNodeId;
  final String settingsJson;
  final String revisionId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const MindMapRecord({
    required this.accountId,
    required this.mapId,
    required this.title,
    this.description,
    required this.centralNodeId,
    required this.settingsJson,
    required this.revisionId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['map_id'] = Variable<String>(mapId);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['central_node_id'] = Variable<String>(centralNodeId);
    map['settings_json'] = Variable<String>(settingsJson);
    map['revision_id'] = Variable<String>(revisionId);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  MindMapRecordsCompanion toCompanion(bool nullToAbsent) {
    return MindMapRecordsCompanion(
      accountId: Value(accountId),
      mapId: Value(mapId),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      centralNodeId: Value(centralNodeId),
      settingsJson: Value(settingsJson),
      revisionId: Value(revisionId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory MindMapRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MindMapRecord(
      accountId: serializer.fromJson<String>(json['accountId']),
      mapId: serializer.fromJson<String>(json['mapId']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      centralNodeId: serializer.fromJson<String>(json['centralNodeId']),
      settingsJson: serializer.fromJson<String>(json['settingsJson']),
      revisionId: serializer.fromJson<String>(json['revisionId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'mapId': serializer.toJson<String>(mapId),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'centralNodeId': serializer.toJson<String>(centralNodeId),
      'settingsJson': serializer.toJson<String>(settingsJson),
      'revisionId': serializer.toJson<String>(revisionId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  MindMapRecord copyWith({
    String? accountId,
    String? mapId,
    String? title,
    Value<String?> description = const Value.absent(),
    String? centralNodeId,
    String? settingsJson,
    String? revisionId,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => MindMapRecord(
    accountId: accountId ?? this.accountId,
    mapId: mapId ?? this.mapId,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    centralNodeId: centralNodeId ?? this.centralNodeId,
    settingsJson: settingsJson ?? this.settingsJson,
    revisionId: revisionId ?? this.revisionId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  MindMapRecord copyWithCompanion(MindMapRecordsCompanion data) {
    return MindMapRecord(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      mapId: data.mapId.present ? data.mapId.value : this.mapId,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      centralNodeId: data.centralNodeId.present
          ? data.centralNodeId.value
          : this.centralNodeId,
      settingsJson: data.settingsJson.present
          ? data.settingsJson.value
          : this.settingsJson,
      revisionId: data.revisionId.present
          ? data.revisionId.value
          : this.revisionId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MindMapRecord(')
          ..write('accountId: $accountId, ')
          ..write('mapId: $mapId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('centralNodeId: $centralNodeId, ')
          ..write('settingsJson: $settingsJson, ')
          ..write('revisionId: $revisionId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    mapId,
    title,
    description,
    centralNodeId,
    settingsJson,
    revisionId,
    createdAt,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MindMapRecord &&
          other.accountId == this.accountId &&
          other.mapId == this.mapId &&
          other.title == this.title &&
          other.description == this.description &&
          other.centralNodeId == this.centralNodeId &&
          other.settingsJson == this.settingsJson &&
          other.revisionId == this.revisionId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class MindMapRecordsCompanion extends UpdateCompanion<MindMapRecord> {
  final Value<String> accountId;
  final Value<String> mapId;
  final Value<String> title;
  final Value<String?> description;
  final Value<String> centralNodeId;
  final Value<String> settingsJson;
  final Value<String> revisionId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const MindMapRecordsCompanion({
    this.accountId = const Value.absent(),
    this.mapId = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.centralNodeId = const Value.absent(),
    this.settingsJson = const Value.absent(),
    this.revisionId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MindMapRecordsCompanion.insert({
    required String accountId,
    required String mapId,
    required String title,
    this.description = const Value.absent(),
    required String centralNodeId,
    required String settingsJson,
    required String revisionId,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       mapId = Value(mapId),
       title = Value(title),
       centralNodeId = Value(centralNodeId),
       settingsJson = Value(settingsJson),
       revisionId = Value(revisionId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<MindMapRecord> custom({
    Expression<String>? accountId,
    Expression<String>? mapId,
    Expression<String>? title,
    Expression<String>? description,
    Expression<String>? centralNodeId,
    Expression<String>? settingsJson,
    Expression<String>? revisionId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (mapId != null) 'map_id': mapId,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (centralNodeId != null) 'central_node_id': centralNodeId,
      if (settingsJson != null) 'settings_json': settingsJson,
      if (revisionId != null) 'revision_id': revisionId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MindMapRecordsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? mapId,
    Value<String>? title,
    Value<String?>? description,
    Value<String>? centralNodeId,
    Value<String>? settingsJson,
    Value<String>? revisionId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return MindMapRecordsCompanion(
      accountId: accountId ?? this.accountId,
      mapId: mapId ?? this.mapId,
      title: title ?? this.title,
      description: description ?? this.description,
      centralNodeId: centralNodeId ?? this.centralNodeId,
      settingsJson: settingsJson ?? this.settingsJson,
      revisionId: revisionId ?? this.revisionId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (mapId.present) {
      map['map_id'] = Variable<String>(mapId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (centralNodeId.present) {
      map['central_node_id'] = Variable<String>(centralNodeId.value);
    }
    if (settingsJson.present) {
      map['settings_json'] = Variable<String>(settingsJson.value);
    }
    if (revisionId.present) {
      map['revision_id'] = Variable<String>(revisionId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MindMapRecordsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('mapId: $mapId, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('centralNodeId: $centralNodeId, ')
          ..write('settingsJson: $settingsJson, ')
          ..write('revisionId: $revisionId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MindMapNodeRecordsTable extends MindMapNodeRecords
    with TableInfo<$MindMapNodeRecordsTable, MindMapNodeRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MindMapNodeRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mapIdMeta = const VerificationMeta('mapId');
  @override
  late final GeneratedColumn<String> mapId = GeneratedColumn<String>(
    'map_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nodeIdMeta = const VerificationMeta('nodeId');
  @override
  late final GeneratedColumn<String> nodeId = GeneratedColumn<String>(
    'node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _xMeta = const VerificationMeta('x');
  @override
  late final GeneratedColumn<double> x = GeneratedColumn<double>(
    'x',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yMeta = const VerificationMeta('y');
  @override
  late final GeneratedColumn<double> y = GeneratedColumn<double>(
    'y',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusChangedAtMeta = const VerificationMeta(
    'statusChangedAt',
  );
  @override
  late final GeneratedColumn<DateTime> statusChangedAt =
      GeneratedColumn<DateTime>(
        'status_changed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<String> priority = GeneratedColumn<String>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appearanceJsonMeta = const VerificationMeta(
    'appearanceJson',
  );
  @override
  late final GeneratedColumn<String> appearanceJson = GeneratedColumn<String>(
    'appearance_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stepIdMeta = const VerificationMeta('stepId');
  @override
  late final GeneratedColumn<String> stepId = GeneratedColumn<String>(
    'step_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revisionIdMeta = const VerificationMeta(
    'revisionId',
  );
  @override
  late final GeneratedColumn<String> revisionId = GeneratedColumn<String>(
    'revision_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    mapId,
    nodeId,
    kind,
    title,
    description,
    x,
    y,
    status,
    statusChangedAt,
    priority,
    appearanceJson,
    taskId,
    stepId,
    revisionId,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mind_map_node_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<MindMapNodeRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('map_id')) {
      context.handle(
        _mapIdMeta,
        mapId.isAcceptableOrUnknown(data['map_id']!, _mapIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mapIdMeta);
    }
    if (data.containsKey('node_id')) {
      context.handle(
        _nodeIdMeta,
        nodeId.isAcceptableOrUnknown(data['node_id']!, _nodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('x')) {
      context.handle(_xMeta, x.isAcceptableOrUnknown(data['x']!, _xMeta));
    } else if (isInserting) {
      context.missing(_xMeta);
    }
    if (data.containsKey('y')) {
      context.handle(_yMeta, y.isAcceptableOrUnknown(data['y']!, _yMeta));
    } else if (isInserting) {
      context.missing(_yMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('status_changed_at')) {
      context.handle(
        _statusChangedAtMeta,
        statusChangedAt.isAcceptableOrUnknown(
          data['status_changed_at']!,
          _statusChangedAtMeta,
        ),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    } else if (isInserting) {
      context.missing(_priorityMeta);
    }
    if (data.containsKey('appearance_json')) {
      context.handle(
        _appearanceJsonMeta,
        appearanceJson.isAcceptableOrUnknown(
          data['appearance_json']!,
          _appearanceJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_appearanceJsonMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    }
    if (data.containsKey('step_id')) {
      context.handle(
        _stepIdMeta,
        stepId.isAcceptableOrUnknown(data['step_id']!, _stepIdMeta),
      );
    }
    if (data.containsKey('revision_id')) {
      context.handle(
        _revisionIdMeta,
        revisionId.isAcceptableOrUnknown(data['revision_id']!, _revisionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, mapId, nodeId};
  @override
  MindMapNodeRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MindMapNodeRecord(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      mapId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}map_id'],
      )!,
      nodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      x: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}x'],
      )!,
      y: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}y'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      statusChangedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}status_changed_at'],
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}priority'],
      )!,
      appearanceJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}appearance_json'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      ),
      stepId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}step_id'],
      ),
      revisionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}revision_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $MindMapNodeRecordsTable createAlias(String alias) {
    return $MindMapNodeRecordsTable(attachedDatabase, alias);
  }
}

class MindMapNodeRecord extends DataClass
    implements Insertable<MindMapNodeRecord> {
  final String accountId;
  final String mapId;
  final String nodeId;
  final String kind;
  final String title;
  final String? description;
  final double x;
  final double y;
  final String status;
  final DateTime? statusChangedAt;
  final String priority;
  final String appearanceJson;
  final String? taskId;

  /// Added in schema version 13: the Task step this idea is linked to (010,
  /// «تحويل لخريطة ذهنية»). Null for an ordinary idea.
  final String? stepId;
  final String revisionId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const MindMapNodeRecord({
    required this.accountId,
    required this.mapId,
    required this.nodeId,
    required this.kind,
    required this.title,
    this.description,
    required this.x,
    required this.y,
    required this.status,
    this.statusChangedAt,
    required this.priority,
    required this.appearanceJson,
    this.taskId,
    this.stepId,
    required this.revisionId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['map_id'] = Variable<String>(mapId);
    map['node_id'] = Variable<String>(nodeId);
    map['kind'] = Variable<String>(kind);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['x'] = Variable<double>(x);
    map['y'] = Variable<double>(y);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || statusChangedAt != null) {
      map['status_changed_at'] = Variable<DateTime>(statusChangedAt);
    }
    map['priority'] = Variable<String>(priority);
    map['appearance_json'] = Variable<String>(appearanceJson);
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    if (!nullToAbsent || stepId != null) {
      map['step_id'] = Variable<String>(stepId);
    }
    map['revision_id'] = Variable<String>(revisionId);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  MindMapNodeRecordsCompanion toCompanion(bool nullToAbsent) {
    return MindMapNodeRecordsCompanion(
      accountId: Value(accountId),
      mapId: Value(mapId),
      nodeId: Value(nodeId),
      kind: Value(kind),
      title: Value(title),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      x: Value(x),
      y: Value(y),
      status: Value(status),
      statusChangedAt: statusChangedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(statusChangedAt),
      priority: Value(priority),
      appearanceJson: Value(appearanceJson),
      taskId: taskId == null && nullToAbsent
          ? const Value.absent()
          : Value(taskId),
      stepId: stepId == null && nullToAbsent
          ? const Value.absent()
          : Value(stepId),
      revisionId: Value(revisionId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory MindMapNodeRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MindMapNodeRecord(
      accountId: serializer.fromJson<String>(json['accountId']),
      mapId: serializer.fromJson<String>(json['mapId']),
      nodeId: serializer.fromJson<String>(json['nodeId']),
      kind: serializer.fromJson<String>(json['kind']),
      title: serializer.fromJson<String>(json['title']),
      description: serializer.fromJson<String?>(json['description']),
      x: serializer.fromJson<double>(json['x']),
      y: serializer.fromJson<double>(json['y']),
      status: serializer.fromJson<String>(json['status']),
      statusChangedAt: serializer.fromJson<DateTime?>(json['statusChangedAt']),
      priority: serializer.fromJson<String>(json['priority']),
      appearanceJson: serializer.fromJson<String>(json['appearanceJson']),
      taskId: serializer.fromJson<String?>(json['taskId']),
      stepId: serializer.fromJson<String?>(json['stepId']),
      revisionId: serializer.fromJson<String>(json['revisionId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'mapId': serializer.toJson<String>(mapId),
      'nodeId': serializer.toJson<String>(nodeId),
      'kind': serializer.toJson<String>(kind),
      'title': serializer.toJson<String>(title),
      'description': serializer.toJson<String?>(description),
      'x': serializer.toJson<double>(x),
      'y': serializer.toJson<double>(y),
      'status': serializer.toJson<String>(status),
      'statusChangedAt': serializer.toJson<DateTime?>(statusChangedAt),
      'priority': serializer.toJson<String>(priority),
      'appearanceJson': serializer.toJson<String>(appearanceJson),
      'taskId': serializer.toJson<String?>(taskId),
      'stepId': serializer.toJson<String?>(stepId),
      'revisionId': serializer.toJson<String>(revisionId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  MindMapNodeRecord copyWith({
    String? accountId,
    String? mapId,
    String? nodeId,
    String? kind,
    String? title,
    Value<String?> description = const Value.absent(),
    double? x,
    double? y,
    String? status,
    Value<DateTime?> statusChangedAt = const Value.absent(),
    String? priority,
    String? appearanceJson,
    Value<String?> taskId = const Value.absent(),
    Value<String?> stepId = const Value.absent(),
    String? revisionId,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => MindMapNodeRecord(
    accountId: accountId ?? this.accountId,
    mapId: mapId ?? this.mapId,
    nodeId: nodeId ?? this.nodeId,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    description: description.present ? description.value : this.description,
    x: x ?? this.x,
    y: y ?? this.y,
    status: status ?? this.status,
    statusChangedAt: statusChangedAt.present
        ? statusChangedAt.value
        : this.statusChangedAt,
    priority: priority ?? this.priority,
    appearanceJson: appearanceJson ?? this.appearanceJson,
    taskId: taskId.present ? taskId.value : this.taskId,
    stepId: stepId.present ? stepId.value : this.stepId,
    revisionId: revisionId ?? this.revisionId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  MindMapNodeRecord copyWithCompanion(MindMapNodeRecordsCompanion data) {
    return MindMapNodeRecord(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      mapId: data.mapId.present ? data.mapId.value : this.mapId,
      nodeId: data.nodeId.present ? data.nodeId.value : this.nodeId,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      description: data.description.present
          ? data.description.value
          : this.description,
      x: data.x.present ? data.x.value : this.x,
      y: data.y.present ? data.y.value : this.y,
      status: data.status.present ? data.status.value : this.status,
      statusChangedAt: data.statusChangedAt.present
          ? data.statusChangedAt.value
          : this.statusChangedAt,
      priority: data.priority.present ? data.priority.value : this.priority,
      appearanceJson: data.appearanceJson.present
          ? data.appearanceJson.value
          : this.appearanceJson,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      stepId: data.stepId.present ? data.stepId.value : this.stepId,
      revisionId: data.revisionId.present
          ? data.revisionId.value
          : this.revisionId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MindMapNodeRecord(')
          ..write('accountId: $accountId, ')
          ..write('mapId: $mapId, ')
          ..write('nodeId: $nodeId, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('status: $status, ')
          ..write('statusChangedAt: $statusChangedAt, ')
          ..write('priority: $priority, ')
          ..write('appearanceJson: $appearanceJson, ')
          ..write('taskId: $taskId, ')
          ..write('stepId: $stepId, ')
          ..write('revisionId: $revisionId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    mapId,
    nodeId,
    kind,
    title,
    description,
    x,
    y,
    status,
    statusChangedAt,
    priority,
    appearanceJson,
    taskId,
    stepId,
    revisionId,
    createdAt,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MindMapNodeRecord &&
          other.accountId == this.accountId &&
          other.mapId == this.mapId &&
          other.nodeId == this.nodeId &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.description == this.description &&
          other.x == this.x &&
          other.y == this.y &&
          other.status == this.status &&
          other.statusChangedAt == this.statusChangedAt &&
          other.priority == this.priority &&
          other.appearanceJson == this.appearanceJson &&
          other.taskId == this.taskId &&
          other.stepId == this.stepId &&
          other.revisionId == this.revisionId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class MindMapNodeRecordsCompanion extends UpdateCompanion<MindMapNodeRecord> {
  final Value<String> accountId;
  final Value<String> mapId;
  final Value<String> nodeId;
  final Value<String> kind;
  final Value<String> title;
  final Value<String?> description;
  final Value<double> x;
  final Value<double> y;
  final Value<String> status;
  final Value<DateTime?> statusChangedAt;
  final Value<String> priority;
  final Value<String> appearanceJson;
  final Value<String?> taskId;
  final Value<String?> stepId;
  final Value<String> revisionId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const MindMapNodeRecordsCompanion({
    this.accountId = const Value.absent(),
    this.mapId = const Value.absent(),
    this.nodeId = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.description = const Value.absent(),
    this.x = const Value.absent(),
    this.y = const Value.absent(),
    this.status = const Value.absent(),
    this.statusChangedAt = const Value.absent(),
    this.priority = const Value.absent(),
    this.appearanceJson = const Value.absent(),
    this.taskId = const Value.absent(),
    this.stepId = const Value.absent(),
    this.revisionId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MindMapNodeRecordsCompanion.insert({
    required String accountId,
    required String mapId,
    required String nodeId,
    required String kind,
    required String title,
    this.description = const Value.absent(),
    required double x,
    required double y,
    required String status,
    this.statusChangedAt = const Value.absent(),
    required String priority,
    required String appearanceJson,
    this.taskId = const Value.absent(),
    this.stepId = const Value.absent(),
    required String revisionId,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       mapId = Value(mapId),
       nodeId = Value(nodeId),
       kind = Value(kind),
       title = Value(title),
       x = Value(x),
       y = Value(y),
       status = Value(status),
       priority = Value(priority),
       appearanceJson = Value(appearanceJson),
       revisionId = Value(revisionId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<MindMapNodeRecord> custom({
    Expression<String>? accountId,
    Expression<String>? mapId,
    Expression<String>? nodeId,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<String>? description,
    Expression<double>? x,
    Expression<double>? y,
    Expression<String>? status,
    Expression<DateTime>? statusChangedAt,
    Expression<String>? priority,
    Expression<String>? appearanceJson,
    Expression<String>? taskId,
    Expression<String>? stepId,
    Expression<String>? revisionId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (mapId != null) 'map_id': mapId,
      if (nodeId != null) 'node_id': nodeId,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (x != null) 'x': x,
      if (y != null) 'y': y,
      if (status != null) 'status': status,
      if (statusChangedAt != null) 'status_changed_at': statusChangedAt,
      if (priority != null) 'priority': priority,
      if (appearanceJson != null) 'appearance_json': appearanceJson,
      if (taskId != null) 'task_id': taskId,
      if (stepId != null) 'step_id': stepId,
      if (revisionId != null) 'revision_id': revisionId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MindMapNodeRecordsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? mapId,
    Value<String>? nodeId,
    Value<String>? kind,
    Value<String>? title,
    Value<String?>? description,
    Value<double>? x,
    Value<double>? y,
    Value<String>? status,
    Value<DateTime?>? statusChangedAt,
    Value<String>? priority,
    Value<String>? appearanceJson,
    Value<String?>? taskId,
    Value<String?>? stepId,
    Value<String>? revisionId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return MindMapNodeRecordsCompanion(
      accountId: accountId ?? this.accountId,
      mapId: mapId ?? this.mapId,
      nodeId: nodeId ?? this.nodeId,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      description: description ?? this.description,
      x: x ?? this.x,
      y: y ?? this.y,
      status: status ?? this.status,
      statusChangedAt: statusChangedAt ?? this.statusChangedAt,
      priority: priority ?? this.priority,
      appearanceJson: appearanceJson ?? this.appearanceJson,
      taskId: taskId ?? this.taskId,
      stepId: stepId ?? this.stepId,
      revisionId: revisionId ?? this.revisionId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (mapId.present) {
      map['map_id'] = Variable<String>(mapId.value);
    }
    if (nodeId.present) {
      map['node_id'] = Variable<String>(nodeId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (x.present) {
      map['x'] = Variable<double>(x.value);
    }
    if (y.present) {
      map['y'] = Variable<double>(y.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (statusChangedAt.present) {
      map['status_changed_at'] = Variable<DateTime>(statusChangedAt.value);
    }
    if (priority.present) {
      map['priority'] = Variable<String>(priority.value);
    }
    if (appearanceJson.present) {
      map['appearance_json'] = Variable<String>(appearanceJson.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (stepId.present) {
      map['step_id'] = Variable<String>(stepId.value);
    }
    if (revisionId.present) {
      map['revision_id'] = Variable<String>(revisionId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MindMapNodeRecordsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('mapId: $mapId, ')
          ..write('nodeId: $nodeId, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('description: $description, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('status: $status, ')
          ..write('statusChangedAt: $statusChangedAt, ')
          ..write('priority: $priority, ')
          ..write('appearanceJson: $appearanceJson, ')
          ..write('taskId: $taskId, ')
          ..write('stepId: $stepId, ')
          ..write('revisionId: $revisionId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MindMapParentSlotsTable extends MindMapParentSlots
    with TableInfo<$MindMapParentSlotsTable, MindMapParentSlot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MindMapParentSlotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mapIdMeta = const VerificationMeta('mapId');
  @override
  late final GeneratedColumn<String> mapId = GeneratedColumn<String>(
    'map_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _childNodeIdMeta = const VerificationMeta(
    'childNodeId',
  );
  @override
  late final GeneratedColumn<String> childNodeId = GeneratedColumn<String>(
    'child_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentNodeIdMeta = const VerificationMeta(
    'parentNodeId',
  );
  @override
  late final GeneratedColumn<String> parentNodeId = GeneratedColumn<String>(
    'parent_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appearanceJsonMeta = const VerificationMeta(
    'appearanceJson',
  );
  @override
  late final GeneratedColumn<String> appearanceJson = GeneratedColumn<String>(
    'appearance_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionIdMeta = const VerificationMeta(
    'revisionId',
  );
  @override
  late final GeneratedColumn<String> revisionId = GeneratedColumn<String>(
    'revision_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    mapId,
    childNodeId,
    parentNodeId,
    appearanceJson,
    revisionId,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mind_map_parent_slots';
  @override
  VerificationContext validateIntegrity(
    Insertable<MindMapParentSlot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('map_id')) {
      context.handle(
        _mapIdMeta,
        mapId.isAcceptableOrUnknown(data['map_id']!, _mapIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mapIdMeta);
    }
    if (data.containsKey('child_node_id')) {
      context.handle(
        _childNodeIdMeta,
        childNodeId.isAcceptableOrUnknown(
          data['child_node_id']!,
          _childNodeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_childNodeIdMeta);
    }
    if (data.containsKey('parent_node_id')) {
      context.handle(
        _parentNodeIdMeta,
        parentNodeId.isAcceptableOrUnknown(
          data['parent_node_id']!,
          _parentNodeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_parentNodeIdMeta);
    }
    if (data.containsKey('appearance_json')) {
      context.handle(
        _appearanceJsonMeta,
        appearanceJson.isAcceptableOrUnknown(
          data['appearance_json']!,
          _appearanceJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_appearanceJsonMeta);
    }
    if (data.containsKey('revision_id')) {
      context.handle(
        _revisionIdMeta,
        revisionId.isAcceptableOrUnknown(data['revision_id']!, _revisionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, mapId, childNodeId};
  @override
  MindMapParentSlot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MindMapParentSlot(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      mapId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}map_id'],
      )!,
      childNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}child_node_id'],
      )!,
      parentNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_node_id'],
      )!,
      appearanceJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}appearance_json'],
      )!,
      revisionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}revision_id'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $MindMapParentSlotsTable createAlias(String alias) {
    return $MindMapParentSlotsTable(attachedDatabase, alias);
  }
}

class MindMapParentSlot extends DataClass
    implements Insertable<MindMapParentSlot> {
  final String accountId;
  final String mapId;
  final String childNodeId;
  final String parentNodeId;
  final String appearanceJson;
  final String revisionId;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const MindMapParentSlot({
    required this.accountId,
    required this.mapId,
    required this.childNodeId,
    required this.parentNodeId,
    required this.appearanceJson,
    required this.revisionId,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['map_id'] = Variable<String>(mapId);
    map['child_node_id'] = Variable<String>(childNodeId);
    map['parent_node_id'] = Variable<String>(parentNodeId);
    map['appearance_json'] = Variable<String>(appearanceJson);
    map['revision_id'] = Variable<String>(revisionId);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  MindMapParentSlotsCompanion toCompanion(bool nullToAbsent) {
    return MindMapParentSlotsCompanion(
      accountId: Value(accountId),
      mapId: Value(mapId),
      childNodeId: Value(childNodeId),
      parentNodeId: Value(parentNodeId),
      appearanceJson: Value(appearanceJson),
      revisionId: Value(revisionId),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory MindMapParentSlot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MindMapParentSlot(
      accountId: serializer.fromJson<String>(json['accountId']),
      mapId: serializer.fromJson<String>(json['mapId']),
      childNodeId: serializer.fromJson<String>(json['childNodeId']),
      parentNodeId: serializer.fromJson<String>(json['parentNodeId']),
      appearanceJson: serializer.fromJson<String>(json['appearanceJson']),
      revisionId: serializer.fromJson<String>(json['revisionId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'mapId': serializer.toJson<String>(mapId),
      'childNodeId': serializer.toJson<String>(childNodeId),
      'parentNodeId': serializer.toJson<String>(parentNodeId),
      'appearanceJson': serializer.toJson<String>(appearanceJson),
      'revisionId': serializer.toJson<String>(revisionId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  MindMapParentSlot copyWith({
    String? accountId,
    String? mapId,
    String? childNodeId,
    String? parentNodeId,
    String? appearanceJson,
    String? revisionId,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => MindMapParentSlot(
    accountId: accountId ?? this.accountId,
    mapId: mapId ?? this.mapId,
    childNodeId: childNodeId ?? this.childNodeId,
    parentNodeId: parentNodeId ?? this.parentNodeId,
    appearanceJson: appearanceJson ?? this.appearanceJson,
    revisionId: revisionId ?? this.revisionId,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  MindMapParentSlot copyWithCompanion(MindMapParentSlotsCompanion data) {
    return MindMapParentSlot(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      mapId: data.mapId.present ? data.mapId.value : this.mapId,
      childNodeId: data.childNodeId.present
          ? data.childNodeId.value
          : this.childNodeId,
      parentNodeId: data.parentNodeId.present
          ? data.parentNodeId.value
          : this.parentNodeId,
      appearanceJson: data.appearanceJson.present
          ? data.appearanceJson.value
          : this.appearanceJson,
      revisionId: data.revisionId.present
          ? data.revisionId.value
          : this.revisionId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MindMapParentSlot(')
          ..write('accountId: $accountId, ')
          ..write('mapId: $mapId, ')
          ..write('childNodeId: $childNodeId, ')
          ..write('parentNodeId: $parentNodeId, ')
          ..write('appearanceJson: $appearanceJson, ')
          ..write('revisionId: $revisionId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    mapId,
    childNodeId,
    parentNodeId,
    appearanceJson,
    revisionId,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MindMapParentSlot &&
          other.accountId == this.accountId &&
          other.mapId == this.mapId &&
          other.childNodeId == this.childNodeId &&
          other.parentNodeId == this.parentNodeId &&
          other.appearanceJson == this.appearanceJson &&
          other.revisionId == this.revisionId &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class MindMapParentSlotsCompanion extends UpdateCompanion<MindMapParentSlot> {
  final Value<String> accountId;
  final Value<String> mapId;
  final Value<String> childNodeId;
  final Value<String> parentNodeId;
  final Value<String> appearanceJson;
  final Value<String> revisionId;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const MindMapParentSlotsCompanion({
    this.accountId = const Value.absent(),
    this.mapId = const Value.absent(),
    this.childNodeId = const Value.absent(),
    this.parentNodeId = const Value.absent(),
    this.appearanceJson = const Value.absent(),
    this.revisionId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MindMapParentSlotsCompanion.insert({
    required String accountId,
    required String mapId,
    required String childNodeId,
    required String parentNodeId,
    required String appearanceJson,
    required String revisionId,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       mapId = Value(mapId),
       childNodeId = Value(childNodeId),
       parentNodeId = Value(parentNodeId),
       appearanceJson = Value(appearanceJson),
       revisionId = Value(revisionId),
       updatedAt = Value(updatedAt);
  static Insertable<MindMapParentSlot> custom({
    Expression<String>? accountId,
    Expression<String>? mapId,
    Expression<String>? childNodeId,
    Expression<String>? parentNodeId,
    Expression<String>? appearanceJson,
    Expression<String>? revisionId,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (mapId != null) 'map_id': mapId,
      if (childNodeId != null) 'child_node_id': childNodeId,
      if (parentNodeId != null) 'parent_node_id': parentNodeId,
      if (appearanceJson != null) 'appearance_json': appearanceJson,
      if (revisionId != null) 'revision_id': revisionId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MindMapParentSlotsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? mapId,
    Value<String>? childNodeId,
    Value<String>? parentNodeId,
    Value<String>? appearanceJson,
    Value<String>? revisionId,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return MindMapParentSlotsCompanion(
      accountId: accountId ?? this.accountId,
      mapId: mapId ?? this.mapId,
      childNodeId: childNodeId ?? this.childNodeId,
      parentNodeId: parentNodeId ?? this.parentNodeId,
      appearanceJson: appearanceJson ?? this.appearanceJson,
      revisionId: revisionId ?? this.revisionId,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (mapId.present) {
      map['map_id'] = Variable<String>(mapId.value);
    }
    if (childNodeId.present) {
      map['child_node_id'] = Variable<String>(childNodeId.value);
    }
    if (parentNodeId.present) {
      map['parent_node_id'] = Variable<String>(parentNodeId.value);
    }
    if (appearanceJson.present) {
      map['appearance_json'] = Variable<String>(appearanceJson.value);
    }
    if (revisionId.present) {
      map['revision_id'] = Variable<String>(revisionId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MindMapParentSlotsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('mapId: $mapId, ')
          ..write('childNodeId: $childNodeId, ')
          ..write('parentNodeId: $parentNodeId, ')
          ..write('appearanceJson: $appearanceJson, ')
          ..write('revisionId: $revisionId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MindMapSideLinksTable extends MindMapSideLinks
    with TableInfo<$MindMapSideLinksTable, MindMapSideLink> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MindMapSideLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mapIdMeta = const VerificationMeta('mapId');
  @override
  late final GeneratedColumn<String> mapId = GeneratedColumn<String>(
    'map_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firstNodeIdMeta = const VerificationMeta(
    'firstNodeId',
  );
  @override
  late final GeneratedColumn<String> firstNodeId = GeneratedColumn<String>(
    'first_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _secondNodeIdMeta = const VerificationMeta(
    'secondNodeId',
  );
  @override
  late final GeneratedColumn<String> secondNodeId = GeneratedColumn<String>(
    'second_node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appearanceJsonMeta = const VerificationMeta(
    'appearanceJson',
  );
  @override
  late final GeneratedColumn<String> appearanceJson = GeneratedColumn<String>(
    'appearance_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionIdMeta = const VerificationMeta(
    'revisionId',
  );
  @override
  late final GeneratedColumn<String> revisionId = GeneratedColumn<String>(
    'revision_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    mapId,
    firstNodeId,
    secondNodeId,
    appearanceJson,
    revisionId,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mind_map_side_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<MindMapSideLink> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('map_id')) {
      context.handle(
        _mapIdMeta,
        mapId.isAcceptableOrUnknown(data['map_id']!, _mapIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mapIdMeta);
    }
    if (data.containsKey('first_node_id')) {
      context.handle(
        _firstNodeIdMeta,
        firstNodeId.isAcceptableOrUnknown(
          data['first_node_id']!,
          _firstNodeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_firstNodeIdMeta);
    }
    if (data.containsKey('second_node_id')) {
      context.handle(
        _secondNodeIdMeta,
        secondNodeId.isAcceptableOrUnknown(
          data['second_node_id']!,
          _secondNodeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_secondNodeIdMeta);
    }
    if (data.containsKey('appearance_json')) {
      context.handle(
        _appearanceJsonMeta,
        appearanceJson.isAcceptableOrUnknown(
          data['appearance_json']!,
          _appearanceJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_appearanceJsonMeta);
    }
    if (data.containsKey('revision_id')) {
      context.handle(
        _revisionIdMeta,
        revisionId.isAcceptableOrUnknown(data['revision_id']!, _revisionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    accountId,
    mapId,
    firstNodeId,
    secondNodeId,
  };
  @override
  MindMapSideLink map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MindMapSideLink(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      mapId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}map_id'],
      )!,
      firstNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}first_node_id'],
      )!,
      secondNodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}second_node_id'],
      )!,
      appearanceJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}appearance_json'],
      )!,
      revisionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}revision_id'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $MindMapSideLinksTable createAlias(String alias) {
    return $MindMapSideLinksTable(attachedDatabase, alias);
  }
}

class MindMapSideLink extends DataClass implements Insertable<MindMapSideLink> {
  final String accountId;
  final String mapId;
  final String firstNodeId;
  final String secondNodeId;
  final String appearanceJson;
  final String revisionId;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const MindMapSideLink({
    required this.accountId,
    required this.mapId,
    required this.firstNodeId,
    required this.secondNodeId,
    required this.appearanceJson,
    required this.revisionId,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['map_id'] = Variable<String>(mapId);
    map['first_node_id'] = Variable<String>(firstNodeId);
    map['second_node_id'] = Variable<String>(secondNodeId);
    map['appearance_json'] = Variable<String>(appearanceJson);
    map['revision_id'] = Variable<String>(revisionId);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  MindMapSideLinksCompanion toCompanion(bool nullToAbsent) {
    return MindMapSideLinksCompanion(
      accountId: Value(accountId),
      mapId: Value(mapId),
      firstNodeId: Value(firstNodeId),
      secondNodeId: Value(secondNodeId),
      appearanceJson: Value(appearanceJson),
      revisionId: Value(revisionId),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory MindMapSideLink.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MindMapSideLink(
      accountId: serializer.fromJson<String>(json['accountId']),
      mapId: serializer.fromJson<String>(json['mapId']),
      firstNodeId: serializer.fromJson<String>(json['firstNodeId']),
      secondNodeId: serializer.fromJson<String>(json['secondNodeId']),
      appearanceJson: serializer.fromJson<String>(json['appearanceJson']),
      revisionId: serializer.fromJson<String>(json['revisionId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'mapId': serializer.toJson<String>(mapId),
      'firstNodeId': serializer.toJson<String>(firstNodeId),
      'secondNodeId': serializer.toJson<String>(secondNodeId),
      'appearanceJson': serializer.toJson<String>(appearanceJson),
      'revisionId': serializer.toJson<String>(revisionId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  MindMapSideLink copyWith({
    String? accountId,
    String? mapId,
    String? firstNodeId,
    String? secondNodeId,
    String? appearanceJson,
    String? revisionId,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => MindMapSideLink(
    accountId: accountId ?? this.accountId,
    mapId: mapId ?? this.mapId,
    firstNodeId: firstNodeId ?? this.firstNodeId,
    secondNodeId: secondNodeId ?? this.secondNodeId,
    appearanceJson: appearanceJson ?? this.appearanceJson,
    revisionId: revisionId ?? this.revisionId,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  MindMapSideLink copyWithCompanion(MindMapSideLinksCompanion data) {
    return MindMapSideLink(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      mapId: data.mapId.present ? data.mapId.value : this.mapId,
      firstNodeId: data.firstNodeId.present
          ? data.firstNodeId.value
          : this.firstNodeId,
      secondNodeId: data.secondNodeId.present
          ? data.secondNodeId.value
          : this.secondNodeId,
      appearanceJson: data.appearanceJson.present
          ? data.appearanceJson.value
          : this.appearanceJson,
      revisionId: data.revisionId.present
          ? data.revisionId.value
          : this.revisionId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MindMapSideLink(')
          ..write('accountId: $accountId, ')
          ..write('mapId: $mapId, ')
          ..write('firstNodeId: $firstNodeId, ')
          ..write('secondNodeId: $secondNodeId, ')
          ..write('appearanceJson: $appearanceJson, ')
          ..write('revisionId: $revisionId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    mapId,
    firstNodeId,
    secondNodeId,
    appearanceJson,
    revisionId,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MindMapSideLink &&
          other.accountId == this.accountId &&
          other.mapId == this.mapId &&
          other.firstNodeId == this.firstNodeId &&
          other.secondNodeId == this.secondNodeId &&
          other.appearanceJson == this.appearanceJson &&
          other.revisionId == this.revisionId &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class MindMapSideLinksCompanion extends UpdateCompanion<MindMapSideLink> {
  final Value<String> accountId;
  final Value<String> mapId;
  final Value<String> firstNodeId;
  final Value<String> secondNodeId;
  final Value<String> appearanceJson;
  final Value<String> revisionId;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const MindMapSideLinksCompanion({
    this.accountId = const Value.absent(),
    this.mapId = const Value.absent(),
    this.firstNodeId = const Value.absent(),
    this.secondNodeId = const Value.absent(),
    this.appearanceJson = const Value.absent(),
    this.revisionId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MindMapSideLinksCompanion.insert({
    required String accountId,
    required String mapId,
    required String firstNodeId,
    required String secondNodeId,
    required String appearanceJson,
    required String revisionId,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       mapId = Value(mapId),
       firstNodeId = Value(firstNodeId),
       secondNodeId = Value(secondNodeId),
       appearanceJson = Value(appearanceJson),
       revisionId = Value(revisionId),
       updatedAt = Value(updatedAt);
  static Insertable<MindMapSideLink> custom({
    Expression<String>? accountId,
    Expression<String>? mapId,
    Expression<String>? firstNodeId,
    Expression<String>? secondNodeId,
    Expression<String>? appearanceJson,
    Expression<String>? revisionId,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (mapId != null) 'map_id': mapId,
      if (firstNodeId != null) 'first_node_id': firstNodeId,
      if (secondNodeId != null) 'second_node_id': secondNodeId,
      if (appearanceJson != null) 'appearance_json': appearanceJson,
      if (revisionId != null) 'revision_id': revisionId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MindMapSideLinksCompanion copyWith({
    Value<String>? accountId,
    Value<String>? mapId,
    Value<String>? firstNodeId,
    Value<String>? secondNodeId,
    Value<String>? appearanceJson,
    Value<String>? revisionId,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return MindMapSideLinksCompanion(
      accountId: accountId ?? this.accountId,
      mapId: mapId ?? this.mapId,
      firstNodeId: firstNodeId ?? this.firstNodeId,
      secondNodeId: secondNodeId ?? this.secondNodeId,
      appearanceJson: appearanceJson ?? this.appearanceJson,
      revisionId: revisionId ?? this.revisionId,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (mapId.present) {
      map['map_id'] = Variable<String>(mapId.value);
    }
    if (firstNodeId.present) {
      map['first_node_id'] = Variable<String>(firstNodeId.value);
    }
    if (secondNodeId.present) {
      map['second_node_id'] = Variable<String>(secondNodeId.value);
    }
    if (appearanceJson.present) {
      map['appearance_json'] = Variable<String>(appearanceJson.value);
    }
    if (revisionId.present) {
      map['revision_id'] = Variable<String>(revisionId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MindMapSideLinksCompanion(')
          ..write('accountId: $accountId, ')
          ..write('mapId: $mapId, ')
          ..write('firstNodeId: $firstNodeId, ')
          ..write('secondNodeId: $secondNodeId, ')
          ..write('appearanceJson: $appearanceJson, ')
          ..write('revisionId: $revisionId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PrayerDevicePreferencesTable extends PrayerDevicePreferences
    with TableInfo<$PrayerDevicePreferencesTable, PrayerDevicePreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrayerDevicePreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerMeta = const VerificationMeta(
    'provider',
  );
  @override
  late final GeneratedColumn<String> provider = GeneratedColumn<String>(
    'provider',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerCityIdMeta = const VerificationMeta(
    'providerCityId',
  );
  @override
  late final GeneratedColumn<String> providerCityId = GeneratedColumn<String>(
    'provider_city_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cityNameMeta = const VerificationMeta(
    'cityName',
  );
  @override
  late final GeneratedColumn<String> cityName = GeneratedColumn<String>(
    'city_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countryCodeMeta = const VerificationMeta(
    'countryCode',
  );
  @override
  late final GeneratedColumn<String> countryCode = GeneratedColumn<String>(
    'country_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countryNameMeta = const VerificationMeta(
    'countryName',
  );
  @override
  late final GeneratedColumn<String> countryName = GeneratedColumn<String>(
    'country_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _adminNameMeta = const VerificationMeta(
    'adminName',
  );
  @override
  late final GeneratedColumn<String> adminName = GeneratedColumn<String>(
    'admin_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeZoneIdMeta = const VerificationMeta(
    'timeZoneId',
  );
  @override
  late final GeneratedColumn<String> timeZoneId = GeneratedColumn<String>(
    'time_zone_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _calculationMethodMeta = const VerificationMeta(
    'calculationMethod',
  );
  @override
  late final GeneratedColumn<String> calculationMethod =
      GeneratedColumn<String>(
        'calculation_method',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    provider,
    providerCityId,
    cityName,
    countryCode,
    countryName,
    adminName,
    latitude,
    longitude,
    timeZoneId,
    calculationMethod,
    revision,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'prayer_device_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<PrayerDevicePreference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('provider')) {
      context.handle(
        _providerMeta,
        provider.isAcceptableOrUnknown(data['provider']!, _providerMeta),
      );
    } else if (isInserting) {
      context.missing(_providerMeta);
    }
    if (data.containsKey('provider_city_id')) {
      context.handle(
        _providerCityIdMeta,
        providerCityId.isAcceptableOrUnknown(
          data['provider_city_id']!,
          _providerCityIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_providerCityIdMeta);
    }
    if (data.containsKey('city_name')) {
      context.handle(
        _cityNameMeta,
        cityName.isAcceptableOrUnknown(data['city_name']!, _cityNameMeta),
      );
    } else if (isInserting) {
      context.missing(_cityNameMeta);
    }
    if (data.containsKey('country_code')) {
      context.handle(
        _countryCodeMeta,
        countryCode.isAcceptableOrUnknown(
          data['country_code']!,
          _countryCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_countryCodeMeta);
    }
    if (data.containsKey('country_name')) {
      context.handle(
        _countryNameMeta,
        countryName.isAcceptableOrUnknown(
          data['country_name']!,
          _countryNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_countryNameMeta);
    }
    if (data.containsKey('admin_name')) {
      context.handle(
        _adminNameMeta,
        adminName.isAcceptableOrUnknown(data['admin_name']!, _adminNameMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_latitudeMeta);
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    } else if (isInserting) {
      context.missing(_longitudeMeta);
    }
    if (data.containsKey('time_zone_id')) {
      context.handle(
        _timeZoneIdMeta,
        timeZoneId.isAcceptableOrUnknown(
          data['time_zone_id']!,
          _timeZoneIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_timeZoneIdMeta);
    }
    if (data.containsKey('calculation_method')) {
      context.handle(
        _calculationMethodMeta,
        calculationMethod.isAcceptableOrUnknown(
          data['calculation_method']!,
          _calculationMethodMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_calculationMethodMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId};
  @override
  PrayerDevicePreference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PrayerDevicePreference(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      provider: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider'],
      )!,
      providerCityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_city_id'],
      )!,
      cityName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city_name'],
      )!,
      countryCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country_code'],
      )!,
      countryName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country_name'],
      )!,
      adminName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}admin_name'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      )!,
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      )!,
      timeZoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_zone_id'],
      )!,
      calculationMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}calculation_method'],
      )!,
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PrayerDevicePreferencesTable createAlias(String alias) {
    return $PrayerDevicePreferencesTable(attachedDatabase, alias);
  }
}

class PrayerDevicePreference extends DataClass
    implements Insertable<PrayerDevicePreference> {
  final String accountId;
  final String provider;
  final String providerCityId;
  final String cityName;
  final String countryCode;
  final String countryName;
  final String? adminName;
  final double latitude;
  final double longitude;
  final String timeZoneId;
  final String calculationMethod;
  final int revision;
  final String updatedAt;
  const PrayerDevicePreference({
    required this.accountId,
    required this.provider,
    required this.providerCityId,
    required this.cityName,
    required this.countryCode,
    required this.countryName,
    this.adminName,
    required this.latitude,
    required this.longitude,
    required this.timeZoneId,
    required this.calculationMethod,
    required this.revision,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['provider'] = Variable<String>(provider);
    map['provider_city_id'] = Variable<String>(providerCityId);
    map['city_name'] = Variable<String>(cityName);
    map['country_code'] = Variable<String>(countryCode);
    map['country_name'] = Variable<String>(countryName);
    if (!nullToAbsent || adminName != null) {
      map['admin_name'] = Variable<String>(adminName);
    }
    map['latitude'] = Variable<double>(latitude);
    map['longitude'] = Variable<double>(longitude);
    map['time_zone_id'] = Variable<String>(timeZoneId);
    map['calculation_method'] = Variable<String>(calculationMethod);
    map['revision'] = Variable<int>(revision);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  PrayerDevicePreferencesCompanion toCompanion(bool nullToAbsent) {
    return PrayerDevicePreferencesCompanion(
      accountId: Value(accountId),
      provider: Value(provider),
      providerCityId: Value(providerCityId),
      cityName: Value(cityName),
      countryCode: Value(countryCode),
      countryName: Value(countryName),
      adminName: adminName == null && nullToAbsent
          ? const Value.absent()
          : Value(adminName),
      latitude: Value(latitude),
      longitude: Value(longitude),
      timeZoneId: Value(timeZoneId),
      calculationMethod: Value(calculationMethod),
      revision: Value(revision),
      updatedAt: Value(updatedAt),
    );
  }

  factory PrayerDevicePreference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PrayerDevicePreference(
      accountId: serializer.fromJson<String>(json['accountId']),
      provider: serializer.fromJson<String>(json['provider']),
      providerCityId: serializer.fromJson<String>(json['providerCityId']),
      cityName: serializer.fromJson<String>(json['cityName']),
      countryCode: serializer.fromJson<String>(json['countryCode']),
      countryName: serializer.fromJson<String>(json['countryName']),
      adminName: serializer.fromJson<String?>(json['adminName']),
      latitude: serializer.fromJson<double>(json['latitude']),
      longitude: serializer.fromJson<double>(json['longitude']),
      timeZoneId: serializer.fromJson<String>(json['timeZoneId']),
      calculationMethod: serializer.fromJson<String>(json['calculationMethod']),
      revision: serializer.fromJson<int>(json['revision']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'provider': serializer.toJson<String>(provider),
      'providerCityId': serializer.toJson<String>(providerCityId),
      'cityName': serializer.toJson<String>(cityName),
      'countryCode': serializer.toJson<String>(countryCode),
      'countryName': serializer.toJson<String>(countryName),
      'adminName': serializer.toJson<String?>(adminName),
      'latitude': serializer.toJson<double>(latitude),
      'longitude': serializer.toJson<double>(longitude),
      'timeZoneId': serializer.toJson<String>(timeZoneId),
      'calculationMethod': serializer.toJson<String>(calculationMethod),
      'revision': serializer.toJson<int>(revision),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  PrayerDevicePreference copyWith({
    String? accountId,
    String? provider,
    String? providerCityId,
    String? cityName,
    String? countryCode,
    String? countryName,
    Value<String?> adminName = const Value.absent(),
    double? latitude,
    double? longitude,
    String? timeZoneId,
    String? calculationMethod,
    int? revision,
    String? updatedAt,
  }) => PrayerDevicePreference(
    accountId: accountId ?? this.accountId,
    provider: provider ?? this.provider,
    providerCityId: providerCityId ?? this.providerCityId,
    cityName: cityName ?? this.cityName,
    countryCode: countryCode ?? this.countryCode,
    countryName: countryName ?? this.countryName,
    adminName: adminName.present ? adminName.value : this.adminName,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    timeZoneId: timeZoneId ?? this.timeZoneId,
    calculationMethod: calculationMethod ?? this.calculationMethod,
    revision: revision ?? this.revision,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PrayerDevicePreference copyWithCompanion(
    PrayerDevicePreferencesCompanion data,
  ) {
    return PrayerDevicePreference(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      provider: data.provider.present ? data.provider.value : this.provider,
      providerCityId: data.providerCityId.present
          ? data.providerCityId.value
          : this.providerCityId,
      cityName: data.cityName.present ? data.cityName.value : this.cityName,
      countryCode: data.countryCode.present
          ? data.countryCode.value
          : this.countryCode,
      countryName: data.countryName.present
          ? data.countryName.value
          : this.countryName,
      adminName: data.adminName.present ? data.adminName.value : this.adminName,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      timeZoneId: data.timeZoneId.present
          ? data.timeZoneId.value
          : this.timeZoneId,
      calculationMethod: data.calculationMethod.present
          ? data.calculationMethod.value
          : this.calculationMethod,
      revision: data.revision.present ? data.revision.value : this.revision,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PrayerDevicePreference(')
          ..write('accountId: $accountId, ')
          ..write('provider: $provider, ')
          ..write('providerCityId: $providerCityId, ')
          ..write('cityName: $cityName, ')
          ..write('countryCode: $countryCode, ')
          ..write('countryName: $countryName, ')
          ..write('adminName: $adminName, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('timeZoneId: $timeZoneId, ')
          ..write('calculationMethod: $calculationMethod, ')
          ..write('revision: $revision, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    provider,
    providerCityId,
    cityName,
    countryCode,
    countryName,
    adminName,
    latitude,
    longitude,
    timeZoneId,
    calculationMethod,
    revision,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrayerDevicePreference &&
          other.accountId == this.accountId &&
          other.provider == this.provider &&
          other.providerCityId == this.providerCityId &&
          other.cityName == this.cityName &&
          other.countryCode == this.countryCode &&
          other.countryName == this.countryName &&
          other.adminName == this.adminName &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.timeZoneId == this.timeZoneId &&
          other.calculationMethod == this.calculationMethod &&
          other.revision == this.revision &&
          other.updatedAt == this.updatedAt);
}

class PrayerDevicePreferencesCompanion
    extends UpdateCompanion<PrayerDevicePreference> {
  final Value<String> accountId;
  final Value<String> provider;
  final Value<String> providerCityId;
  final Value<String> cityName;
  final Value<String> countryCode;
  final Value<String> countryName;
  final Value<String?> adminName;
  final Value<double> latitude;
  final Value<double> longitude;
  final Value<String> timeZoneId;
  final Value<String> calculationMethod;
  final Value<int> revision;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const PrayerDevicePreferencesCompanion({
    this.accountId = const Value.absent(),
    this.provider = const Value.absent(),
    this.providerCityId = const Value.absent(),
    this.cityName = const Value.absent(),
    this.countryCode = const Value.absent(),
    this.countryName = const Value.absent(),
    this.adminName = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.timeZoneId = const Value.absent(),
    this.calculationMethod = const Value.absent(),
    this.revision = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PrayerDevicePreferencesCompanion.insert({
    required String accountId,
    required String provider,
    required String providerCityId,
    required String cityName,
    required String countryCode,
    required String countryName,
    this.adminName = const Value.absent(),
    required double latitude,
    required double longitude,
    required String timeZoneId,
    required String calculationMethod,
    required int revision,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       provider = Value(provider),
       providerCityId = Value(providerCityId),
       cityName = Value(cityName),
       countryCode = Value(countryCode),
       countryName = Value(countryName),
       latitude = Value(latitude),
       longitude = Value(longitude),
       timeZoneId = Value(timeZoneId),
       calculationMethod = Value(calculationMethod),
       revision = Value(revision),
       updatedAt = Value(updatedAt);
  static Insertable<PrayerDevicePreference> custom({
    Expression<String>? accountId,
    Expression<String>? provider,
    Expression<String>? providerCityId,
    Expression<String>? cityName,
    Expression<String>? countryCode,
    Expression<String>? countryName,
    Expression<String>? adminName,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? timeZoneId,
    Expression<String>? calculationMethod,
    Expression<int>? revision,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (provider != null) 'provider': provider,
      if (providerCityId != null) 'provider_city_id': providerCityId,
      if (cityName != null) 'city_name': cityName,
      if (countryCode != null) 'country_code': countryCode,
      if (countryName != null) 'country_name': countryName,
      if (adminName != null) 'admin_name': adminName,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (timeZoneId != null) 'time_zone_id': timeZoneId,
      if (calculationMethod != null) 'calculation_method': calculationMethod,
      if (revision != null) 'revision': revision,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PrayerDevicePreferencesCompanion copyWith({
    Value<String>? accountId,
    Value<String>? provider,
    Value<String>? providerCityId,
    Value<String>? cityName,
    Value<String>? countryCode,
    Value<String>? countryName,
    Value<String?>? adminName,
    Value<double>? latitude,
    Value<double>? longitude,
    Value<String>? timeZoneId,
    Value<String>? calculationMethod,
    Value<int>? revision,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return PrayerDevicePreferencesCompanion(
      accountId: accountId ?? this.accountId,
      provider: provider ?? this.provider,
      providerCityId: providerCityId ?? this.providerCityId,
      cityName: cityName ?? this.cityName,
      countryCode: countryCode ?? this.countryCode,
      countryName: countryName ?? this.countryName,
      adminName: adminName ?? this.adminName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      timeZoneId: timeZoneId ?? this.timeZoneId,
      calculationMethod: calculationMethod ?? this.calculationMethod,
      revision: revision ?? this.revision,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (provider.present) {
      map['provider'] = Variable<String>(provider.value);
    }
    if (providerCityId.present) {
      map['provider_city_id'] = Variable<String>(providerCityId.value);
    }
    if (cityName.present) {
      map['city_name'] = Variable<String>(cityName.value);
    }
    if (countryCode.present) {
      map['country_code'] = Variable<String>(countryCode.value);
    }
    if (countryName.present) {
      map['country_name'] = Variable<String>(countryName.value);
    }
    if (adminName.present) {
      map['admin_name'] = Variable<String>(adminName.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (timeZoneId.present) {
      map['time_zone_id'] = Variable<String>(timeZoneId.value);
    }
    if (calculationMethod.present) {
      map['calculation_method'] = Variable<String>(calculationMethod.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PrayerDevicePreferencesCompanion(')
          ..write('accountId: $accountId, ')
          ..write('provider: $provider, ')
          ..write('providerCityId: $providerCityId, ')
          ..write('cityName: $cityName, ')
          ..write('countryCode: $countryCode, ')
          ..write('countryName: $countryName, ')
          ..write('adminName: $adminName, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('timeZoneId: $timeZoneId, ')
          ..write('calculationMethod: $calculationMethod, ')
          ..write('revision: $revision, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PrayerReportsTable extends PrayerReports
    with TableInfo<$PrayerReportsTable, PrayerReport> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrayerReportsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localDateMeta = const VerificationMeta(
    'localDate',
  );
  @override
  late final GeneratedColumn<String> localDate = GeneratedColumn<String>(
    'local_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prayerNameMeta = const VerificationMeta(
    'prayerName',
  );
  @override
  late final GeneratedColumn<String> prayerName = GeneratedColumn<String>(
    'prayer_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reportIdMeta = const VerificationMeta(
    'reportId',
  );
  @override
  late final GeneratedColumn<String> reportId = GeneratedColumn<String>(
    'report_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reportedCompletionAtMeta =
      const VerificationMeta('reportedCompletionAt');
  @override
  late final GeneratedColumn<String> reportedCompletionAt =
      GeneratedColumn<String>(
        'reported_completion_at',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _recordedZoneIdMeta = const VerificationMeta(
    'recordedZoneId',
  );
  @override
  late final GeneratedColumn<String> recordedZoneId = GeneratedColumn<String>(
    'recorded_zone_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedOffsetMinutesMeta =
      const VerificationMeta('recordedOffsetMinutes');
  @override
  late final GeneratedColumn<int> recordedOffsetMinutes = GeneratedColumn<int>(
    'recorded_offset_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastAcknowledgedUpdatedAtMeta =
      const VerificationMeta('lastAcknowledgedUpdatedAt');
  @override
  late final GeneratedColumn<String> lastAcknowledgedUpdatedAt =
      GeneratedColumn<String>(
        'last_acknowledged_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _canonicalRewardConfirmedAtMeta =
      const VerificationMeta('canonicalRewardConfirmedAt');
  @override
  late final GeneratedColumn<String> canonicalRewardConfirmedAt =
      GeneratedColumn<String>(
        'canonical_reward_confirmed_at',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    localDate,
    prayerName,
    reportId,
    status,
    reportedCompletionAt,
    recordedZoneId,
    recordedOffsetMinutes,
    createdAt,
    updatedAt,
    lastAcknowledgedUpdatedAt,
    canonicalRewardConfirmedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'prayer_reports';
  @override
  VerificationContext validateIntegrity(
    Insertable<PrayerReport> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('local_date')) {
      context.handle(
        _localDateMeta,
        localDate.isAcceptableOrUnknown(data['local_date']!, _localDateMeta),
      );
    } else if (isInserting) {
      context.missing(_localDateMeta);
    }
    if (data.containsKey('prayer_name')) {
      context.handle(
        _prayerNameMeta,
        prayerName.isAcceptableOrUnknown(data['prayer_name']!, _prayerNameMeta),
      );
    } else if (isInserting) {
      context.missing(_prayerNameMeta);
    }
    if (data.containsKey('report_id')) {
      context.handle(
        _reportIdMeta,
        reportId.isAcceptableOrUnknown(data['report_id']!, _reportIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reportIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('reported_completion_at')) {
      context.handle(
        _reportedCompletionAtMeta,
        reportedCompletionAt.isAcceptableOrUnknown(
          data['reported_completion_at']!,
          _reportedCompletionAtMeta,
        ),
      );
    }
    if (data.containsKey('recorded_zone_id')) {
      context.handle(
        _recordedZoneIdMeta,
        recordedZoneId.isAcceptableOrUnknown(
          data['recorded_zone_id']!,
          _recordedZoneIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedZoneIdMeta);
    }
    if (data.containsKey('recorded_offset_minutes')) {
      context.handle(
        _recordedOffsetMinutesMeta,
        recordedOffsetMinutes.isAcceptableOrUnknown(
          data['recorded_offset_minutes']!,
          _recordedOffsetMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedOffsetMinutesMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_acknowledged_updated_at')) {
      context.handle(
        _lastAcknowledgedUpdatedAtMeta,
        lastAcknowledgedUpdatedAt.isAcceptableOrUnknown(
          data['last_acknowledged_updated_at']!,
          _lastAcknowledgedUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('canonical_reward_confirmed_at')) {
      context.handle(
        _canonicalRewardConfirmedAtMeta,
        canonicalRewardConfirmedAt.isAcceptableOrUnknown(
          data['canonical_reward_confirmed_at']!,
          _canonicalRewardConfirmedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, localDate, prayerName};
  @override
  PrayerReport map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PrayerReport(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      localDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_date'],
      )!,
      prayerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prayer_name'],
      )!,
      reportId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}report_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      reportedCompletionAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reported_completion_at'],
      ),
      recordedZoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recorded_zone_id'],
      )!,
      recordedOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_offset_minutes'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      lastAcknowledgedUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_acknowledged_updated_at'],
      ),
      canonicalRewardConfirmedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}canonical_reward_confirmed_at'],
      ),
    );
  }

  @override
  $PrayerReportsTable createAlias(String alias) {
    return $PrayerReportsTable(attachedDatabase, alias);
  }
}

class PrayerReport extends DataClass implements Insertable<PrayerReport> {
  final String accountId;
  final String localDate;
  final String prayerName;
  final String reportId;
  final String status;
  final String? reportedCompletionAt;
  final String recordedZoneId;
  final int recordedOffsetMinutes;
  final String createdAt;
  final String updatedAt;
  final String? lastAcknowledgedUpdatedAt;
  final String? canonicalRewardConfirmedAt;
  const PrayerReport({
    required this.accountId,
    required this.localDate,
    required this.prayerName,
    required this.reportId,
    required this.status,
    this.reportedCompletionAt,
    required this.recordedZoneId,
    required this.recordedOffsetMinutes,
    required this.createdAt,
    required this.updatedAt,
    this.lastAcknowledgedUpdatedAt,
    this.canonicalRewardConfirmedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['local_date'] = Variable<String>(localDate);
    map['prayer_name'] = Variable<String>(prayerName);
    map['report_id'] = Variable<String>(reportId);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || reportedCompletionAt != null) {
      map['reported_completion_at'] = Variable<String>(reportedCompletionAt);
    }
    map['recorded_zone_id'] = Variable<String>(recordedZoneId);
    map['recorded_offset_minutes'] = Variable<int>(recordedOffsetMinutes);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    if (!nullToAbsent || lastAcknowledgedUpdatedAt != null) {
      map['last_acknowledged_updated_at'] = Variable<String>(
        lastAcknowledgedUpdatedAt,
      );
    }
    if (!nullToAbsent || canonicalRewardConfirmedAt != null) {
      map['canonical_reward_confirmed_at'] = Variable<String>(
        canonicalRewardConfirmedAt,
      );
    }
    return map;
  }

  PrayerReportsCompanion toCompanion(bool nullToAbsent) {
    return PrayerReportsCompanion(
      accountId: Value(accountId),
      localDate: Value(localDate),
      prayerName: Value(prayerName),
      reportId: Value(reportId),
      status: Value(status),
      reportedCompletionAt: reportedCompletionAt == null && nullToAbsent
          ? const Value.absent()
          : Value(reportedCompletionAt),
      recordedZoneId: Value(recordedZoneId),
      recordedOffsetMinutes: Value(recordedOffsetMinutes),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      lastAcknowledgedUpdatedAt:
          lastAcknowledgedUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAcknowledgedUpdatedAt),
      canonicalRewardConfirmedAt:
          canonicalRewardConfirmedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(canonicalRewardConfirmedAt),
    );
  }

  factory PrayerReport.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PrayerReport(
      accountId: serializer.fromJson<String>(json['accountId']),
      localDate: serializer.fromJson<String>(json['localDate']),
      prayerName: serializer.fromJson<String>(json['prayerName']),
      reportId: serializer.fromJson<String>(json['reportId']),
      status: serializer.fromJson<String>(json['status']),
      reportedCompletionAt: serializer.fromJson<String?>(
        json['reportedCompletionAt'],
      ),
      recordedZoneId: serializer.fromJson<String>(json['recordedZoneId']),
      recordedOffsetMinutes: serializer.fromJson<int>(
        json['recordedOffsetMinutes'],
      ),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
      lastAcknowledgedUpdatedAt: serializer.fromJson<String?>(
        json['lastAcknowledgedUpdatedAt'],
      ),
      canonicalRewardConfirmedAt: serializer.fromJson<String?>(
        json['canonicalRewardConfirmedAt'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'localDate': serializer.toJson<String>(localDate),
      'prayerName': serializer.toJson<String>(prayerName),
      'reportId': serializer.toJson<String>(reportId),
      'status': serializer.toJson<String>(status),
      'reportedCompletionAt': serializer.toJson<String?>(reportedCompletionAt),
      'recordedZoneId': serializer.toJson<String>(recordedZoneId),
      'recordedOffsetMinutes': serializer.toJson<int>(recordedOffsetMinutes),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
      'lastAcknowledgedUpdatedAt': serializer.toJson<String?>(
        lastAcknowledgedUpdatedAt,
      ),
      'canonicalRewardConfirmedAt': serializer.toJson<String?>(
        canonicalRewardConfirmedAt,
      ),
    };
  }

  PrayerReport copyWith({
    String? accountId,
    String? localDate,
    String? prayerName,
    String? reportId,
    String? status,
    Value<String?> reportedCompletionAt = const Value.absent(),
    String? recordedZoneId,
    int? recordedOffsetMinutes,
    String? createdAt,
    String? updatedAt,
    Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
    Value<String?> canonicalRewardConfirmedAt = const Value.absent(),
  }) => PrayerReport(
    accountId: accountId ?? this.accountId,
    localDate: localDate ?? this.localDate,
    prayerName: prayerName ?? this.prayerName,
    reportId: reportId ?? this.reportId,
    status: status ?? this.status,
    reportedCompletionAt: reportedCompletionAt.present
        ? reportedCompletionAt.value
        : this.reportedCompletionAt,
    recordedZoneId: recordedZoneId ?? this.recordedZoneId,
    recordedOffsetMinutes: recordedOffsetMinutes ?? this.recordedOffsetMinutes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt.present
        ? lastAcknowledgedUpdatedAt.value
        : this.lastAcknowledgedUpdatedAt,
    canonicalRewardConfirmedAt: canonicalRewardConfirmedAt.present
        ? canonicalRewardConfirmedAt.value
        : this.canonicalRewardConfirmedAt,
  );
  PrayerReport copyWithCompanion(PrayerReportsCompanion data) {
    return PrayerReport(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      localDate: data.localDate.present ? data.localDate.value : this.localDate,
      prayerName: data.prayerName.present
          ? data.prayerName.value
          : this.prayerName,
      reportId: data.reportId.present ? data.reportId.value : this.reportId,
      status: data.status.present ? data.status.value : this.status,
      reportedCompletionAt: data.reportedCompletionAt.present
          ? data.reportedCompletionAt.value
          : this.reportedCompletionAt,
      recordedZoneId: data.recordedZoneId.present
          ? data.recordedZoneId.value
          : this.recordedZoneId,
      recordedOffsetMinutes: data.recordedOffsetMinutes.present
          ? data.recordedOffsetMinutes.value
          : this.recordedOffsetMinutes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastAcknowledgedUpdatedAt: data.lastAcknowledgedUpdatedAt.present
          ? data.lastAcknowledgedUpdatedAt.value
          : this.lastAcknowledgedUpdatedAt,
      canonicalRewardConfirmedAt: data.canonicalRewardConfirmedAt.present
          ? data.canonicalRewardConfirmedAt.value
          : this.canonicalRewardConfirmedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PrayerReport(')
          ..write('accountId: $accountId, ')
          ..write('localDate: $localDate, ')
          ..write('prayerName: $prayerName, ')
          ..write('reportId: $reportId, ')
          ..write('status: $status, ')
          ..write('reportedCompletionAt: $reportedCompletionAt, ')
          ..write('recordedZoneId: $recordedZoneId, ')
          ..write('recordedOffsetMinutes: $recordedOffsetMinutes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAcknowledgedUpdatedAt: $lastAcknowledgedUpdatedAt, ')
          ..write('canonicalRewardConfirmedAt: $canonicalRewardConfirmedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    localDate,
    prayerName,
    reportId,
    status,
    reportedCompletionAt,
    recordedZoneId,
    recordedOffsetMinutes,
    createdAt,
    updatedAt,
    lastAcknowledgedUpdatedAt,
    canonicalRewardConfirmedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrayerReport &&
          other.accountId == this.accountId &&
          other.localDate == this.localDate &&
          other.prayerName == this.prayerName &&
          other.reportId == this.reportId &&
          other.status == this.status &&
          other.reportedCompletionAt == this.reportedCompletionAt &&
          other.recordedZoneId == this.recordedZoneId &&
          other.recordedOffsetMinutes == this.recordedOffsetMinutes &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.lastAcknowledgedUpdatedAt == this.lastAcknowledgedUpdatedAt &&
          other.canonicalRewardConfirmedAt == this.canonicalRewardConfirmedAt);
}

class PrayerReportsCompanion extends UpdateCompanion<PrayerReport> {
  final Value<String> accountId;
  final Value<String> localDate;
  final Value<String> prayerName;
  final Value<String> reportId;
  final Value<String> status;
  final Value<String?> reportedCompletionAt;
  final Value<String> recordedZoneId;
  final Value<int> recordedOffsetMinutes;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<String?> lastAcknowledgedUpdatedAt;
  final Value<String?> canonicalRewardConfirmedAt;
  final Value<int> rowid;
  const PrayerReportsCompanion({
    this.accountId = const Value.absent(),
    this.localDate = const Value.absent(),
    this.prayerName = const Value.absent(),
    this.reportId = const Value.absent(),
    this.status = const Value.absent(),
    this.reportedCompletionAt = const Value.absent(),
    this.recordedZoneId = const Value.absent(),
    this.recordedOffsetMinutes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastAcknowledgedUpdatedAt = const Value.absent(),
    this.canonicalRewardConfirmedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PrayerReportsCompanion.insert({
    required String accountId,
    required String localDate,
    required String prayerName,
    required String reportId,
    required String status,
    this.reportedCompletionAt = const Value.absent(),
    required String recordedZoneId,
    required int recordedOffsetMinutes,
    required String createdAt,
    required String updatedAt,
    this.lastAcknowledgedUpdatedAt = const Value.absent(),
    this.canonicalRewardConfirmedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       localDate = Value(localDate),
       prayerName = Value(prayerName),
       reportId = Value(reportId),
       status = Value(status),
       recordedZoneId = Value(recordedZoneId),
       recordedOffsetMinutes = Value(recordedOffsetMinutes),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<PrayerReport> custom({
    Expression<String>? accountId,
    Expression<String>? localDate,
    Expression<String>? prayerName,
    Expression<String>? reportId,
    Expression<String>? status,
    Expression<String>? reportedCompletionAt,
    Expression<String>? recordedZoneId,
    Expression<int>? recordedOffsetMinutes,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<String>? lastAcknowledgedUpdatedAt,
    Expression<String>? canonicalRewardConfirmedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (localDate != null) 'local_date': localDate,
      if (prayerName != null) 'prayer_name': prayerName,
      if (reportId != null) 'report_id': reportId,
      if (status != null) 'status': status,
      if (reportedCompletionAt != null)
        'reported_completion_at': reportedCompletionAt,
      if (recordedZoneId != null) 'recorded_zone_id': recordedZoneId,
      if (recordedOffsetMinutes != null)
        'recorded_offset_minutes': recordedOffsetMinutes,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastAcknowledgedUpdatedAt != null)
        'last_acknowledged_updated_at': lastAcknowledgedUpdatedAt,
      if (canonicalRewardConfirmedAt != null)
        'canonical_reward_confirmed_at': canonicalRewardConfirmedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PrayerReportsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? localDate,
    Value<String>? prayerName,
    Value<String>? reportId,
    Value<String>? status,
    Value<String?>? reportedCompletionAt,
    Value<String>? recordedZoneId,
    Value<int>? recordedOffsetMinutes,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<String?>? lastAcknowledgedUpdatedAt,
    Value<String?>? canonicalRewardConfirmedAt,
    Value<int>? rowid,
  }) {
    return PrayerReportsCompanion(
      accountId: accountId ?? this.accountId,
      localDate: localDate ?? this.localDate,
      prayerName: prayerName ?? this.prayerName,
      reportId: reportId ?? this.reportId,
      status: status ?? this.status,
      reportedCompletionAt: reportedCompletionAt ?? this.reportedCompletionAt,
      recordedZoneId: recordedZoneId ?? this.recordedZoneId,
      recordedOffsetMinutes:
          recordedOffsetMinutes ?? this.recordedOffsetMinutes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastAcknowledgedUpdatedAt:
          lastAcknowledgedUpdatedAt ?? this.lastAcknowledgedUpdatedAt,
      canonicalRewardConfirmedAt:
          canonicalRewardConfirmedAt ?? this.canonicalRewardConfirmedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (localDate.present) {
      map['local_date'] = Variable<String>(localDate.value);
    }
    if (prayerName.present) {
      map['prayer_name'] = Variable<String>(prayerName.value);
    }
    if (reportId.present) {
      map['report_id'] = Variable<String>(reportId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (reportedCompletionAt.present) {
      map['reported_completion_at'] = Variable<String>(
        reportedCompletionAt.value,
      );
    }
    if (recordedZoneId.present) {
      map['recorded_zone_id'] = Variable<String>(recordedZoneId.value);
    }
    if (recordedOffsetMinutes.present) {
      map['recorded_offset_minutes'] = Variable<int>(
        recordedOffsetMinutes.value,
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (lastAcknowledgedUpdatedAt.present) {
      map['last_acknowledged_updated_at'] = Variable<String>(
        lastAcknowledgedUpdatedAt.value,
      );
    }
    if (canonicalRewardConfirmedAt.present) {
      map['canonical_reward_confirmed_at'] = Variable<String>(
        canonicalRewardConfirmedAt.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PrayerReportsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('localDate: $localDate, ')
          ..write('prayerName: $prayerName, ')
          ..write('reportId: $reportId, ')
          ..write('status: $status, ')
          ..write('reportedCompletionAt: $reportedCompletionAt, ')
          ..write('recordedZoneId: $recordedZoneId, ')
          ..write('recordedOffsetMinutes: $recordedOffsetMinutes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAcknowledgedUpdatedAt: $lastAcknowledgedUpdatedAt, ')
          ..write('canonicalRewardConfirmedAt: $canonicalRewardConfirmedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AdhkarItemCountsTable extends AdhkarItemCounts
    with TableInfo<$AdhkarItemCountsTable, AdhkarItemCount> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AdhkarItemCountsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _adhkarDayMeta = const VerificationMeta(
    'adhkarDay',
  );
  @override
  late final GeneratedColumn<String> adhkarDay = GeneratedColumn<String>(
    'adhkar_day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  @override
  late final GeneratedColumn<String> recordId = GeneratedColumn<String>(
    'record_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _catalogVersionMeta = const VerificationMeta(
    'catalogVersion',
  );
  @override
  late final GeneratedColumn<int> catalogVersion = GeneratedColumn<int>(
    'catalog_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _listMeta = const VerificationMeta('list');
  @override
  late final GeneratedColumn<String> list = GeneratedColumn<String>(
    'list',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastAcknowledgedUpdatedAtMeta =
      const VerificationMeta('lastAcknowledgedUpdatedAt');
  @override
  late final GeneratedColumn<String> lastAcknowledgedUpdatedAt =
      GeneratedColumn<String>(
        'last_acknowledged_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    adhkarDay,
    itemId,
    recordId,
    catalogVersion,
    list,
    count,
    createdAt,
    updatedAt,
    lastAcknowledgedUpdatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'adhkar_item_counts';
  @override
  VerificationContext validateIntegrity(
    Insertable<AdhkarItemCount> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('adhkar_day')) {
      context.handle(
        _adhkarDayMeta,
        adhkarDay.isAcceptableOrUnknown(data['adhkar_day']!, _adhkarDayMeta),
      );
    } else if (isInserting) {
      context.missing(_adhkarDayMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recordIdMeta);
    }
    if (data.containsKey('catalog_version')) {
      context.handle(
        _catalogVersionMeta,
        catalogVersion.isAcceptableOrUnknown(
          data['catalog_version']!,
          _catalogVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_catalogVersionMeta);
    }
    if (data.containsKey('list')) {
      context.handle(
        _listMeta,
        list.isAcceptableOrUnknown(data['list']!, _listMeta),
      );
    } else if (isInserting) {
      context.missing(_listMeta);
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    } else if (isInserting) {
      context.missing(_countMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_acknowledged_updated_at')) {
      context.handle(
        _lastAcknowledgedUpdatedAtMeta,
        lastAcknowledgedUpdatedAt.isAcceptableOrUnknown(
          data['last_acknowledged_updated_at']!,
          _lastAcknowledgedUpdatedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, adhkarDay, itemId};
  @override
  AdhkarItemCount map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AdhkarItemCount(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      adhkarDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}adhkar_day'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_id'],
      )!,
      catalogVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}catalog_version'],
      )!,
      list: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}list'],
      )!,
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      lastAcknowledgedUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_acknowledged_updated_at'],
      ),
    );
  }

  @override
  $AdhkarItemCountsTable createAlias(String alias) {
    return $AdhkarItemCountsTable(attachedDatabase, alias);
  }
}

class AdhkarItemCount extends DataClass implements Insertable<AdhkarItemCount> {
  final String accountId;
  final String adhkarDay;
  final String itemId;
  final String recordId;
  final int catalogVersion;
  final String list;
  final int count;
  final String createdAt;
  final String updatedAt;
  final String? lastAcknowledgedUpdatedAt;
  const AdhkarItemCount({
    required this.accountId,
    required this.adhkarDay,
    required this.itemId,
    required this.recordId,
    required this.catalogVersion,
    required this.list,
    required this.count,
    required this.createdAt,
    required this.updatedAt,
    this.lastAcknowledgedUpdatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['adhkar_day'] = Variable<String>(adhkarDay);
    map['item_id'] = Variable<String>(itemId);
    map['record_id'] = Variable<String>(recordId);
    map['catalog_version'] = Variable<int>(catalogVersion);
    map['list'] = Variable<String>(list);
    map['count'] = Variable<int>(count);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    if (!nullToAbsent || lastAcknowledgedUpdatedAt != null) {
      map['last_acknowledged_updated_at'] = Variable<String>(
        lastAcknowledgedUpdatedAt,
      );
    }
    return map;
  }

  AdhkarItemCountsCompanion toCompanion(bool nullToAbsent) {
    return AdhkarItemCountsCompanion(
      accountId: Value(accountId),
      adhkarDay: Value(adhkarDay),
      itemId: Value(itemId),
      recordId: Value(recordId),
      catalogVersion: Value(catalogVersion),
      list: Value(list),
      count: Value(count),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      lastAcknowledgedUpdatedAt:
          lastAcknowledgedUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAcknowledgedUpdatedAt),
    );
  }

  factory AdhkarItemCount.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AdhkarItemCount(
      accountId: serializer.fromJson<String>(json['accountId']),
      adhkarDay: serializer.fromJson<String>(json['adhkarDay']),
      itemId: serializer.fromJson<String>(json['itemId']),
      recordId: serializer.fromJson<String>(json['recordId']),
      catalogVersion: serializer.fromJson<int>(json['catalogVersion']),
      list: serializer.fromJson<String>(json['list']),
      count: serializer.fromJson<int>(json['count']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
      lastAcknowledgedUpdatedAt: serializer.fromJson<String?>(
        json['lastAcknowledgedUpdatedAt'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'adhkarDay': serializer.toJson<String>(adhkarDay),
      'itemId': serializer.toJson<String>(itemId),
      'recordId': serializer.toJson<String>(recordId),
      'catalogVersion': serializer.toJson<int>(catalogVersion),
      'list': serializer.toJson<String>(list),
      'count': serializer.toJson<int>(count),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
      'lastAcknowledgedUpdatedAt': serializer.toJson<String?>(
        lastAcknowledgedUpdatedAt,
      ),
    };
  }

  AdhkarItemCount copyWith({
    String? accountId,
    String? adhkarDay,
    String? itemId,
    String? recordId,
    int? catalogVersion,
    String? list,
    int? count,
    String? createdAt,
    String? updatedAt,
    Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
  }) => AdhkarItemCount(
    accountId: accountId ?? this.accountId,
    adhkarDay: adhkarDay ?? this.adhkarDay,
    itemId: itemId ?? this.itemId,
    recordId: recordId ?? this.recordId,
    catalogVersion: catalogVersion ?? this.catalogVersion,
    list: list ?? this.list,
    count: count ?? this.count,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt.present
        ? lastAcknowledgedUpdatedAt.value
        : this.lastAcknowledgedUpdatedAt,
  );
  AdhkarItemCount copyWithCompanion(AdhkarItemCountsCompanion data) {
    return AdhkarItemCount(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      adhkarDay: data.adhkarDay.present ? data.adhkarDay.value : this.adhkarDay,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      catalogVersion: data.catalogVersion.present
          ? data.catalogVersion.value
          : this.catalogVersion,
      list: data.list.present ? data.list.value : this.list,
      count: data.count.present ? data.count.value : this.count,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastAcknowledgedUpdatedAt: data.lastAcknowledgedUpdatedAt.present
          ? data.lastAcknowledgedUpdatedAt.value
          : this.lastAcknowledgedUpdatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AdhkarItemCount(')
          ..write('accountId: $accountId, ')
          ..write('adhkarDay: $adhkarDay, ')
          ..write('itemId: $itemId, ')
          ..write('recordId: $recordId, ')
          ..write('catalogVersion: $catalogVersion, ')
          ..write('list: $list, ')
          ..write('count: $count, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAcknowledgedUpdatedAt: $lastAcknowledgedUpdatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    adhkarDay,
    itemId,
    recordId,
    catalogVersion,
    list,
    count,
    createdAt,
    updatedAt,
    lastAcknowledgedUpdatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AdhkarItemCount &&
          other.accountId == this.accountId &&
          other.adhkarDay == this.adhkarDay &&
          other.itemId == this.itemId &&
          other.recordId == this.recordId &&
          other.catalogVersion == this.catalogVersion &&
          other.list == this.list &&
          other.count == this.count &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.lastAcknowledgedUpdatedAt == this.lastAcknowledgedUpdatedAt);
}

class AdhkarItemCountsCompanion extends UpdateCompanion<AdhkarItemCount> {
  final Value<String> accountId;
  final Value<String> adhkarDay;
  final Value<String> itemId;
  final Value<String> recordId;
  final Value<int> catalogVersion;
  final Value<String> list;
  final Value<int> count;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<String?> lastAcknowledgedUpdatedAt;
  final Value<int> rowid;
  const AdhkarItemCountsCompanion({
    this.accountId = const Value.absent(),
    this.adhkarDay = const Value.absent(),
    this.itemId = const Value.absent(),
    this.recordId = const Value.absent(),
    this.catalogVersion = const Value.absent(),
    this.list = const Value.absent(),
    this.count = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastAcknowledgedUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AdhkarItemCountsCompanion.insert({
    required String accountId,
    required String adhkarDay,
    required String itemId,
    required String recordId,
    required int catalogVersion,
    required String list,
    required int count,
    required String createdAt,
    required String updatedAt,
    this.lastAcknowledgedUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       adhkarDay = Value(adhkarDay),
       itemId = Value(itemId),
       recordId = Value(recordId),
       catalogVersion = Value(catalogVersion),
       list = Value(list),
       count = Value(count),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<AdhkarItemCount> custom({
    Expression<String>? accountId,
    Expression<String>? adhkarDay,
    Expression<String>? itemId,
    Expression<String>? recordId,
    Expression<int>? catalogVersion,
    Expression<String>? list,
    Expression<int>? count,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<String>? lastAcknowledgedUpdatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (adhkarDay != null) 'adhkar_day': adhkarDay,
      if (itemId != null) 'item_id': itemId,
      if (recordId != null) 'record_id': recordId,
      if (catalogVersion != null) 'catalog_version': catalogVersion,
      if (list != null) 'list': list,
      if (count != null) 'count': count,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastAcknowledgedUpdatedAt != null)
        'last_acknowledged_updated_at': lastAcknowledgedUpdatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AdhkarItemCountsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? adhkarDay,
    Value<String>? itemId,
    Value<String>? recordId,
    Value<int>? catalogVersion,
    Value<String>? list,
    Value<int>? count,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<String?>? lastAcknowledgedUpdatedAt,
    Value<int>? rowid,
  }) {
    return AdhkarItemCountsCompanion(
      accountId: accountId ?? this.accountId,
      adhkarDay: adhkarDay ?? this.adhkarDay,
      itemId: itemId ?? this.itemId,
      recordId: recordId ?? this.recordId,
      catalogVersion: catalogVersion ?? this.catalogVersion,
      list: list ?? this.list,
      count: count ?? this.count,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastAcknowledgedUpdatedAt:
          lastAcknowledgedUpdatedAt ?? this.lastAcknowledgedUpdatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (adhkarDay.present) {
      map['adhkar_day'] = Variable<String>(adhkarDay.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<String>(recordId.value);
    }
    if (catalogVersion.present) {
      map['catalog_version'] = Variable<int>(catalogVersion.value);
    }
    if (list.present) {
      map['list'] = Variable<String>(list.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (lastAcknowledgedUpdatedAt.present) {
      map['last_acknowledged_updated_at'] = Variable<String>(
        lastAcknowledgedUpdatedAt.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AdhkarItemCountsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('adhkarDay: $adhkarDay, ')
          ..write('itemId: $itemId, ')
          ..write('recordId: $recordId, ')
          ..write('catalogVersion: $catalogVersion, ')
          ..write('list: $list, ')
          ..write('count: $count, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAcknowledgedUpdatedAt: $lastAcknowledgedUpdatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QiyamNightsTable extends QiyamNights
    with TableInfo<$QiyamNightsTable, QiyamNight> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QiyamNightsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nightDateMeta = const VerificationMeta(
    'nightDate',
  );
  @override
  late final GeneratedColumn<String> nightDate = GeneratedColumn<String>(
    'night_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  @override
  late final GeneratedColumn<String> recordId = GeneratedColumn<String>(
    'record_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _performedMeta = const VerificationMeta(
    'performed',
  );
  @override
  late final GeneratedColumn<bool> performed = GeneratedColumn<bool>(
    'performed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("performed" IN (0, 1))',
    ),
  );
  static const VerificationMeta _rakahsMeta = const VerificationMeta('rakahs');
  @override
  late final GeneratedColumn<int> rakahs = GeneratedColumn<int>(
    'rakahs',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _witrMeta = const VerificationMeta('witr');
  @override
  late final GeneratedColumn<bool> witr = GeneratedColumn<bool>(
    'witr',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("witr" IN (0, 1))',
    ),
  );
  static const VerificationMeta _startTimeMeta = const VerificationMeta(
    'startTime',
  );
  @override
  late final GeneratedColumn<String> startTime = GeneratedColumn<String>(
    'start_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endTimeMeta = const VerificationMeta(
    'endTime',
  );
  @override
  late final GeneratedColumn<String> endTime = GeneratedColumn<String>(
    'end_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recordedZoneIdMeta = const VerificationMeta(
    'recordedZoneId',
  );
  @override
  late final GeneratedColumn<String> recordedZoneId = GeneratedColumn<String>(
    'recorded_zone_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedOffsetMinutesMeta =
      const VerificationMeta('recordedOffsetMinutes');
  @override
  late final GeneratedColumn<int> recordedOffsetMinutes = GeneratedColumn<int>(
    'recorded_offset_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastAcknowledgedUpdatedAtMeta =
      const VerificationMeta('lastAcknowledgedUpdatedAt');
  @override
  late final GeneratedColumn<String> lastAcknowledgedUpdatedAt =
      GeneratedColumn<String>(
        'last_acknowledged_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    nightDate,
    recordId,
    performed,
    rakahs,
    witr,
    startTime,
    endTime,
    note,
    recordedZoneId,
    recordedOffsetMinutes,
    createdAt,
    updatedAt,
    lastAcknowledgedUpdatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'qiyam_nights';
  @override
  VerificationContext validateIntegrity(
    Insertable<QiyamNight> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('night_date')) {
      context.handle(
        _nightDateMeta,
        nightDate.isAcceptableOrUnknown(data['night_date']!, _nightDateMeta),
      );
    } else if (isInserting) {
      context.missing(_nightDateMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recordIdMeta);
    }
    if (data.containsKey('performed')) {
      context.handle(
        _performedMeta,
        performed.isAcceptableOrUnknown(data['performed']!, _performedMeta),
      );
    } else if (isInserting) {
      context.missing(_performedMeta);
    }
    if (data.containsKey('rakahs')) {
      context.handle(
        _rakahsMeta,
        rakahs.isAcceptableOrUnknown(data['rakahs']!, _rakahsMeta),
      );
    }
    if (data.containsKey('witr')) {
      context.handle(
        _witrMeta,
        witr.isAcceptableOrUnknown(data['witr']!, _witrMeta),
      );
    } else if (isInserting) {
      context.missing(_witrMeta);
    }
    if (data.containsKey('start_time')) {
      context.handle(
        _startTimeMeta,
        startTime.isAcceptableOrUnknown(data['start_time']!, _startTimeMeta),
      );
    }
    if (data.containsKey('end_time')) {
      context.handle(
        _endTimeMeta,
        endTime.isAcceptableOrUnknown(data['end_time']!, _endTimeMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('recorded_zone_id')) {
      context.handle(
        _recordedZoneIdMeta,
        recordedZoneId.isAcceptableOrUnknown(
          data['recorded_zone_id']!,
          _recordedZoneIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedZoneIdMeta);
    }
    if (data.containsKey('recorded_offset_minutes')) {
      context.handle(
        _recordedOffsetMinutesMeta,
        recordedOffsetMinutes.isAcceptableOrUnknown(
          data['recorded_offset_minutes']!,
          _recordedOffsetMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedOffsetMinutesMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_acknowledged_updated_at')) {
      context.handle(
        _lastAcknowledgedUpdatedAtMeta,
        lastAcknowledgedUpdatedAt.isAcceptableOrUnknown(
          data['last_acknowledged_updated_at']!,
          _lastAcknowledgedUpdatedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, nightDate};
  @override
  QiyamNight map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QiyamNight(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      nightDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}night_date'],
      )!,
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_id'],
      )!,
      performed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}performed'],
      )!,
      rakahs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rakahs'],
      ),
      witr: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}witr'],
      )!,
      startTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_time'],
      ),
      endTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_time'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      recordedZoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recorded_zone_id'],
      )!,
      recordedOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_offset_minutes'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      lastAcknowledgedUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_acknowledged_updated_at'],
      ),
    );
  }

  @override
  $QiyamNightsTable createAlias(String alias) {
    return $QiyamNightsTable(attachedDatabase, alias);
  }
}

class QiyamNight extends DataClass implements Insertable<QiyamNight> {
  final String accountId;
  final String nightDate;
  final String recordId;
  final bool performed;
  final int? rakahs;
  final bool witr;
  final String? startTime;
  final String? endTime;
  final String? note;
  final String recordedZoneId;
  final int recordedOffsetMinutes;
  final String createdAt;
  final String updatedAt;
  final String? lastAcknowledgedUpdatedAt;
  const QiyamNight({
    required this.accountId,
    required this.nightDate,
    required this.recordId,
    required this.performed,
    this.rakahs,
    required this.witr,
    this.startTime,
    this.endTime,
    this.note,
    required this.recordedZoneId,
    required this.recordedOffsetMinutes,
    required this.createdAt,
    required this.updatedAt,
    this.lastAcknowledgedUpdatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['night_date'] = Variable<String>(nightDate);
    map['record_id'] = Variable<String>(recordId);
    map['performed'] = Variable<bool>(performed);
    if (!nullToAbsent || rakahs != null) {
      map['rakahs'] = Variable<int>(rakahs);
    }
    map['witr'] = Variable<bool>(witr);
    if (!nullToAbsent || startTime != null) {
      map['start_time'] = Variable<String>(startTime);
    }
    if (!nullToAbsent || endTime != null) {
      map['end_time'] = Variable<String>(endTime);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['recorded_zone_id'] = Variable<String>(recordedZoneId);
    map['recorded_offset_minutes'] = Variable<int>(recordedOffsetMinutes);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    if (!nullToAbsent || lastAcknowledgedUpdatedAt != null) {
      map['last_acknowledged_updated_at'] = Variable<String>(
        lastAcknowledgedUpdatedAt,
      );
    }
    return map;
  }

  QiyamNightsCompanion toCompanion(bool nullToAbsent) {
    return QiyamNightsCompanion(
      accountId: Value(accountId),
      nightDate: Value(nightDate),
      recordId: Value(recordId),
      performed: Value(performed),
      rakahs: rakahs == null && nullToAbsent
          ? const Value.absent()
          : Value(rakahs),
      witr: Value(witr),
      startTime: startTime == null && nullToAbsent
          ? const Value.absent()
          : Value(startTime),
      endTime: endTime == null && nullToAbsent
          ? const Value.absent()
          : Value(endTime),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      recordedZoneId: Value(recordedZoneId),
      recordedOffsetMinutes: Value(recordedOffsetMinutes),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      lastAcknowledgedUpdatedAt:
          lastAcknowledgedUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAcknowledgedUpdatedAt),
    );
  }

  factory QiyamNight.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QiyamNight(
      accountId: serializer.fromJson<String>(json['accountId']),
      nightDate: serializer.fromJson<String>(json['nightDate']),
      recordId: serializer.fromJson<String>(json['recordId']),
      performed: serializer.fromJson<bool>(json['performed']),
      rakahs: serializer.fromJson<int?>(json['rakahs']),
      witr: serializer.fromJson<bool>(json['witr']),
      startTime: serializer.fromJson<String?>(json['startTime']),
      endTime: serializer.fromJson<String?>(json['endTime']),
      note: serializer.fromJson<String?>(json['note']),
      recordedZoneId: serializer.fromJson<String>(json['recordedZoneId']),
      recordedOffsetMinutes: serializer.fromJson<int>(
        json['recordedOffsetMinutes'],
      ),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
      lastAcknowledgedUpdatedAt: serializer.fromJson<String?>(
        json['lastAcknowledgedUpdatedAt'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'nightDate': serializer.toJson<String>(nightDate),
      'recordId': serializer.toJson<String>(recordId),
      'performed': serializer.toJson<bool>(performed),
      'rakahs': serializer.toJson<int?>(rakahs),
      'witr': serializer.toJson<bool>(witr),
      'startTime': serializer.toJson<String?>(startTime),
      'endTime': serializer.toJson<String?>(endTime),
      'note': serializer.toJson<String?>(note),
      'recordedZoneId': serializer.toJson<String>(recordedZoneId),
      'recordedOffsetMinutes': serializer.toJson<int>(recordedOffsetMinutes),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
      'lastAcknowledgedUpdatedAt': serializer.toJson<String?>(
        lastAcknowledgedUpdatedAt,
      ),
    };
  }

  QiyamNight copyWith({
    String? accountId,
    String? nightDate,
    String? recordId,
    bool? performed,
    Value<int?> rakahs = const Value.absent(),
    bool? witr,
    Value<String?> startTime = const Value.absent(),
    Value<String?> endTime = const Value.absent(),
    Value<String?> note = const Value.absent(),
    String? recordedZoneId,
    int? recordedOffsetMinutes,
    String? createdAt,
    String? updatedAt,
    Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
  }) => QiyamNight(
    accountId: accountId ?? this.accountId,
    nightDate: nightDate ?? this.nightDate,
    recordId: recordId ?? this.recordId,
    performed: performed ?? this.performed,
    rakahs: rakahs.present ? rakahs.value : this.rakahs,
    witr: witr ?? this.witr,
    startTime: startTime.present ? startTime.value : this.startTime,
    endTime: endTime.present ? endTime.value : this.endTime,
    note: note.present ? note.value : this.note,
    recordedZoneId: recordedZoneId ?? this.recordedZoneId,
    recordedOffsetMinutes: recordedOffsetMinutes ?? this.recordedOffsetMinutes,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt.present
        ? lastAcknowledgedUpdatedAt.value
        : this.lastAcknowledgedUpdatedAt,
  );
  QiyamNight copyWithCompanion(QiyamNightsCompanion data) {
    return QiyamNight(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      nightDate: data.nightDate.present ? data.nightDate.value : this.nightDate,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      performed: data.performed.present ? data.performed.value : this.performed,
      rakahs: data.rakahs.present ? data.rakahs.value : this.rakahs,
      witr: data.witr.present ? data.witr.value : this.witr,
      startTime: data.startTime.present ? data.startTime.value : this.startTime,
      endTime: data.endTime.present ? data.endTime.value : this.endTime,
      note: data.note.present ? data.note.value : this.note,
      recordedZoneId: data.recordedZoneId.present
          ? data.recordedZoneId.value
          : this.recordedZoneId,
      recordedOffsetMinutes: data.recordedOffsetMinutes.present
          ? data.recordedOffsetMinutes.value
          : this.recordedOffsetMinutes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastAcknowledgedUpdatedAt: data.lastAcknowledgedUpdatedAt.present
          ? data.lastAcknowledgedUpdatedAt.value
          : this.lastAcknowledgedUpdatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QiyamNight(')
          ..write('accountId: $accountId, ')
          ..write('nightDate: $nightDate, ')
          ..write('recordId: $recordId, ')
          ..write('performed: $performed, ')
          ..write('rakahs: $rakahs, ')
          ..write('witr: $witr, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('note: $note, ')
          ..write('recordedZoneId: $recordedZoneId, ')
          ..write('recordedOffsetMinutes: $recordedOffsetMinutes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAcknowledgedUpdatedAt: $lastAcknowledgedUpdatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    nightDate,
    recordId,
    performed,
    rakahs,
    witr,
    startTime,
    endTime,
    note,
    recordedZoneId,
    recordedOffsetMinutes,
    createdAt,
    updatedAt,
    lastAcknowledgedUpdatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QiyamNight &&
          other.accountId == this.accountId &&
          other.nightDate == this.nightDate &&
          other.recordId == this.recordId &&
          other.performed == this.performed &&
          other.rakahs == this.rakahs &&
          other.witr == this.witr &&
          other.startTime == this.startTime &&
          other.endTime == this.endTime &&
          other.note == this.note &&
          other.recordedZoneId == this.recordedZoneId &&
          other.recordedOffsetMinutes == this.recordedOffsetMinutes &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.lastAcknowledgedUpdatedAt == this.lastAcknowledgedUpdatedAt);
}

class QiyamNightsCompanion extends UpdateCompanion<QiyamNight> {
  final Value<String> accountId;
  final Value<String> nightDate;
  final Value<String> recordId;
  final Value<bool> performed;
  final Value<int?> rakahs;
  final Value<bool> witr;
  final Value<String?> startTime;
  final Value<String?> endTime;
  final Value<String?> note;
  final Value<String> recordedZoneId;
  final Value<int> recordedOffsetMinutes;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<String?> lastAcknowledgedUpdatedAt;
  final Value<int> rowid;
  const QiyamNightsCompanion({
    this.accountId = const Value.absent(),
    this.nightDate = const Value.absent(),
    this.recordId = const Value.absent(),
    this.performed = const Value.absent(),
    this.rakahs = const Value.absent(),
    this.witr = const Value.absent(),
    this.startTime = const Value.absent(),
    this.endTime = const Value.absent(),
    this.note = const Value.absent(),
    this.recordedZoneId = const Value.absent(),
    this.recordedOffsetMinutes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastAcknowledgedUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  QiyamNightsCompanion.insert({
    required String accountId,
    required String nightDate,
    required String recordId,
    required bool performed,
    this.rakahs = const Value.absent(),
    required bool witr,
    this.startTime = const Value.absent(),
    this.endTime = const Value.absent(),
    this.note = const Value.absent(),
    required String recordedZoneId,
    required int recordedOffsetMinutes,
    required String createdAt,
    required String updatedAt,
    this.lastAcknowledgedUpdatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       nightDate = Value(nightDate),
       recordId = Value(recordId),
       performed = Value(performed),
       witr = Value(witr),
       recordedZoneId = Value(recordedZoneId),
       recordedOffsetMinutes = Value(recordedOffsetMinutes),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<QiyamNight> custom({
    Expression<String>? accountId,
    Expression<String>? nightDate,
    Expression<String>? recordId,
    Expression<bool>? performed,
    Expression<int>? rakahs,
    Expression<bool>? witr,
    Expression<String>? startTime,
    Expression<String>? endTime,
    Expression<String>? note,
    Expression<String>? recordedZoneId,
    Expression<int>? recordedOffsetMinutes,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<String>? lastAcknowledgedUpdatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (nightDate != null) 'night_date': nightDate,
      if (recordId != null) 'record_id': recordId,
      if (performed != null) 'performed': performed,
      if (rakahs != null) 'rakahs': rakahs,
      if (witr != null) 'witr': witr,
      if (startTime != null) 'start_time': startTime,
      if (endTime != null) 'end_time': endTime,
      if (note != null) 'note': note,
      if (recordedZoneId != null) 'recorded_zone_id': recordedZoneId,
      if (recordedOffsetMinutes != null)
        'recorded_offset_minutes': recordedOffsetMinutes,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastAcknowledgedUpdatedAt != null)
        'last_acknowledged_updated_at': lastAcknowledgedUpdatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  QiyamNightsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? nightDate,
    Value<String>? recordId,
    Value<bool>? performed,
    Value<int?>? rakahs,
    Value<bool>? witr,
    Value<String?>? startTime,
    Value<String?>? endTime,
    Value<String?>? note,
    Value<String>? recordedZoneId,
    Value<int>? recordedOffsetMinutes,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<String?>? lastAcknowledgedUpdatedAt,
    Value<int>? rowid,
  }) {
    return QiyamNightsCompanion(
      accountId: accountId ?? this.accountId,
      nightDate: nightDate ?? this.nightDate,
      recordId: recordId ?? this.recordId,
      performed: performed ?? this.performed,
      rakahs: rakahs ?? this.rakahs,
      witr: witr ?? this.witr,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      note: note ?? this.note,
      recordedZoneId: recordedZoneId ?? this.recordedZoneId,
      recordedOffsetMinutes:
          recordedOffsetMinutes ?? this.recordedOffsetMinutes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastAcknowledgedUpdatedAt:
          lastAcknowledgedUpdatedAt ?? this.lastAcknowledgedUpdatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (nightDate.present) {
      map['night_date'] = Variable<String>(nightDate.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<String>(recordId.value);
    }
    if (performed.present) {
      map['performed'] = Variable<bool>(performed.value);
    }
    if (rakahs.present) {
      map['rakahs'] = Variable<int>(rakahs.value);
    }
    if (witr.present) {
      map['witr'] = Variable<bool>(witr.value);
    }
    if (startTime.present) {
      map['start_time'] = Variable<String>(startTime.value);
    }
    if (endTime.present) {
      map['end_time'] = Variable<String>(endTime.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (recordedZoneId.present) {
      map['recorded_zone_id'] = Variable<String>(recordedZoneId.value);
    }
    if (recordedOffsetMinutes.present) {
      map['recorded_offset_minutes'] = Variable<int>(
        recordedOffsetMinutes.value,
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (lastAcknowledgedUpdatedAt.present) {
      map['last_acknowledged_updated_at'] = Variable<String>(
        lastAcknowledgedUpdatedAt.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QiyamNightsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('nightDate: $nightDate, ')
          ..write('recordId: $recordId, ')
          ..write('performed: $performed, ')
          ..write('rakahs: $rakahs, ')
          ..write('witr: $witr, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('note: $note, ')
          ..write('recordedZoneId: $recordedZoneId, ')
          ..write('recordedOffsetMinutes: $recordedOffsetMinutes, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAcknowledgedUpdatedAt: $lastAcknowledgedUpdatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MyAdhkarItemsTable extends MyAdhkarItems
    with TableInfo<$MyAdhkarItemsTable, MyAdhkarItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MyAdhkarItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastAcknowledgedUpdatedAtMeta =
      const VerificationMeta('lastAcknowledgedUpdatedAt');
  @override
  late final GeneratedColumn<String> lastAcknowledgedUpdatedAt =
      GeneratedColumn<String>(
        'last_acknowledged_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    itemId,
    content,
    source,
    createdAt,
    updatedAt,
    lastAcknowledgedUpdatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'my_adhkar_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<MyAdhkarItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('text')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['text']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_acknowledged_updated_at')) {
      context.handle(
        _lastAcknowledgedUpdatedAtMeta,
        lastAcknowledgedUpdatedAt.isAcceptableOrUnknown(
          data['last_acknowledged_updated_at']!,
          _lastAcknowledgedUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, itemId};
  @override
  MyAdhkarItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MyAdhkarItem(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      lastAcknowledgedUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_acknowledged_updated_at'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $MyAdhkarItemsTable createAlias(String alias) {
    return $MyAdhkarItemsTable(attachedDatabase, alias);
  }
}

class MyAdhkarItem extends DataClass implements Insertable<MyAdhkarItem> {
  final String accountId;
  final String itemId;

  /// Named `text` in SQL (data-model.md); the Dart getter avoids drift's
  /// `Table.text` builder name.
  final String content;
  final String? source;
  final String createdAt;
  final String updatedAt;
  final String? lastAcknowledgedUpdatedAt;
  final String? deletedAt;
  const MyAdhkarItem({
    required this.accountId,
    required this.itemId,
    required this.content,
    this.source,
    required this.createdAt,
    required this.updatedAt,
    this.lastAcknowledgedUpdatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['item_id'] = Variable<String>(itemId);
    map['text'] = Variable<String>(content);
    if (!nullToAbsent || source != null) {
      map['source'] = Variable<String>(source);
    }
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    if (!nullToAbsent || lastAcknowledgedUpdatedAt != null) {
      map['last_acknowledged_updated_at'] = Variable<String>(
        lastAcknowledgedUpdatedAt,
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  MyAdhkarItemsCompanion toCompanion(bool nullToAbsent) {
    return MyAdhkarItemsCompanion(
      accountId: Value(accountId),
      itemId: Value(itemId),
      content: Value(content),
      source: source == null && nullToAbsent
          ? const Value.absent()
          : Value(source),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      lastAcknowledgedUpdatedAt:
          lastAcknowledgedUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAcknowledgedUpdatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory MyAdhkarItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MyAdhkarItem(
      accountId: serializer.fromJson<String>(json['accountId']),
      itemId: serializer.fromJson<String>(json['itemId']),
      content: serializer.fromJson<String>(json['content']),
      source: serializer.fromJson<String?>(json['source']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
      lastAcknowledgedUpdatedAt: serializer.fromJson<String?>(
        json['lastAcknowledgedUpdatedAt'],
      ),
      deletedAt: serializer.fromJson<String?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'itemId': serializer.toJson<String>(itemId),
      'content': serializer.toJson<String>(content),
      'source': serializer.toJson<String?>(source),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
      'lastAcknowledgedUpdatedAt': serializer.toJson<String?>(
        lastAcknowledgedUpdatedAt,
      ),
      'deletedAt': serializer.toJson<String?>(deletedAt),
    };
  }

  MyAdhkarItem copyWith({
    String? accountId,
    String? itemId,
    String? content,
    Value<String?> source = const Value.absent(),
    String? createdAt,
    String? updatedAt,
    Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
    Value<String?> deletedAt = const Value.absent(),
  }) => MyAdhkarItem(
    accountId: accountId ?? this.accountId,
    itemId: itemId ?? this.itemId,
    content: content ?? this.content,
    source: source.present ? source.value : this.source,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt.present
        ? lastAcknowledgedUpdatedAt.value
        : this.lastAcknowledgedUpdatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  MyAdhkarItem copyWithCompanion(MyAdhkarItemsCompanion data) {
    return MyAdhkarItem(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      content: data.content.present ? data.content.value : this.content,
      source: data.source.present ? data.source.value : this.source,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastAcknowledgedUpdatedAt: data.lastAcknowledgedUpdatedAt.present
          ? data.lastAcknowledgedUpdatedAt.value
          : this.lastAcknowledgedUpdatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MyAdhkarItem(')
          ..write('accountId: $accountId, ')
          ..write('itemId: $itemId, ')
          ..write('content: $content, ')
          ..write('source: $source, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAcknowledgedUpdatedAt: $lastAcknowledgedUpdatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    itemId,
    content,
    source,
    createdAt,
    updatedAt,
    lastAcknowledgedUpdatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MyAdhkarItem &&
          other.accountId == this.accountId &&
          other.itemId == this.itemId &&
          other.content == this.content &&
          other.source == this.source &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.lastAcknowledgedUpdatedAt == this.lastAcknowledgedUpdatedAt &&
          other.deletedAt == this.deletedAt);
}

class MyAdhkarItemsCompanion extends UpdateCompanion<MyAdhkarItem> {
  final Value<String> accountId;
  final Value<String> itemId;
  final Value<String> content;
  final Value<String?> source;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<String?> lastAcknowledgedUpdatedAt;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const MyAdhkarItemsCompanion({
    this.accountId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.content = const Value.absent(),
    this.source = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastAcknowledgedUpdatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MyAdhkarItemsCompanion.insert({
    required String accountId,
    required String itemId,
    required String content,
    this.source = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.lastAcknowledgedUpdatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       itemId = Value(itemId),
       content = Value(content),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<MyAdhkarItem> custom({
    Expression<String>? accountId,
    Expression<String>? itemId,
    Expression<String>? content,
    Expression<String>? source,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<String>? lastAcknowledgedUpdatedAt,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (itemId != null) 'item_id': itemId,
      if (content != null) 'text': content,
      if (source != null) 'source': source,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastAcknowledgedUpdatedAt != null)
        'last_acknowledged_updated_at': lastAcknowledgedUpdatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MyAdhkarItemsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? itemId,
    Value<String>? content,
    Value<String?>? source,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<String?>? lastAcknowledgedUpdatedAt,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return MyAdhkarItemsCompanion(
      accountId: accountId ?? this.accountId,
      itemId: itemId ?? this.itemId,
      content: content ?? this.content,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastAcknowledgedUpdatedAt:
          lastAcknowledgedUpdatedAt ?? this.lastAcknowledgedUpdatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (content.present) {
      map['text'] = Variable<String>(content.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (lastAcknowledgedUpdatedAt.present) {
      map['last_acknowledged_updated_at'] = Variable<String>(
        lastAcknowledgedUpdatedAt.value,
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MyAdhkarItemsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('itemId: $itemId, ')
          ..write('content: $content, ')
          ..write('source: $source, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAcknowledgedUpdatedAt: $lastAcknowledgedUpdatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MyAdhkarGroupsTable extends MyAdhkarGroups
    with TableInfo<$MyAdhkarGroupsTable, MyAdhkarGroupRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MyAdhkarGroupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastAcknowledgedUpdatedAtMeta =
      const VerificationMeta('lastAcknowledgedUpdatedAt');
  @override
  late final GeneratedColumn<String> lastAcknowledgedUpdatedAt =
      GeneratedColumn<String>(
        'last_acknowledged_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    groupId,
    name,
    createdAt,
    updatedAt,
    lastAcknowledgedUpdatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'my_adhkar_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<MyAdhkarGroupRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_acknowledged_updated_at')) {
      context.handle(
        _lastAcknowledgedUpdatedAtMeta,
        lastAcknowledgedUpdatedAt.isAcceptableOrUnknown(
          data['last_acknowledged_updated_at']!,
          _lastAcknowledgedUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, groupId};
  @override
  MyAdhkarGroupRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MyAdhkarGroupRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      lastAcknowledgedUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_acknowledged_updated_at'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $MyAdhkarGroupsTable createAlias(String alias) {
    return $MyAdhkarGroupsTable(attachedDatabase, alias);
  }
}

class MyAdhkarGroupRow extends DataClass
    implements Insertable<MyAdhkarGroupRow> {
  final String accountId;
  final String groupId;
  final String name;
  final String createdAt;
  final String updatedAt;
  final String? lastAcknowledgedUpdatedAt;
  final String? deletedAt;
  const MyAdhkarGroupRow({
    required this.accountId,
    required this.groupId,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.lastAcknowledgedUpdatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['group_id'] = Variable<String>(groupId);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    if (!nullToAbsent || lastAcknowledgedUpdatedAt != null) {
      map['last_acknowledged_updated_at'] = Variable<String>(
        lastAcknowledgedUpdatedAt,
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  MyAdhkarGroupsCompanion toCompanion(bool nullToAbsent) {
    return MyAdhkarGroupsCompanion(
      accountId: Value(accountId),
      groupId: Value(groupId),
      name: Value(name),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      lastAcknowledgedUpdatedAt:
          lastAcknowledgedUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAcknowledgedUpdatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory MyAdhkarGroupRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MyAdhkarGroupRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      groupId: serializer.fromJson<String>(json['groupId']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
      lastAcknowledgedUpdatedAt: serializer.fromJson<String?>(
        json['lastAcknowledgedUpdatedAt'],
      ),
      deletedAt: serializer.fromJson<String?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'groupId': serializer.toJson<String>(groupId),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
      'lastAcknowledgedUpdatedAt': serializer.toJson<String?>(
        lastAcknowledgedUpdatedAt,
      ),
      'deletedAt': serializer.toJson<String?>(deletedAt),
    };
  }

  MyAdhkarGroupRow copyWith({
    String? accountId,
    String? groupId,
    String? name,
    String? createdAt,
    String? updatedAt,
    Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
    Value<String?> deletedAt = const Value.absent(),
  }) => MyAdhkarGroupRow(
    accountId: accountId ?? this.accountId,
    groupId: groupId ?? this.groupId,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt.present
        ? lastAcknowledgedUpdatedAt.value
        : this.lastAcknowledgedUpdatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  MyAdhkarGroupRow copyWithCompanion(MyAdhkarGroupsCompanion data) {
    return MyAdhkarGroupRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastAcknowledgedUpdatedAt: data.lastAcknowledgedUpdatedAt.present
          ? data.lastAcknowledgedUpdatedAt.value
          : this.lastAcknowledgedUpdatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MyAdhkarGroupRow(')
          ..write('accountId: $accountId, ')
          ..write('groupId: $groupId, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAcknowledgedUpdatedAt: $lastAcknowledgedUpdatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    groupId,
    name,
    createdAt,
    updatedAt,
    lastAcknowledgedUpdatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MyAdhkarGroupRow &&
          other.accountId == this.accountId &&
          other.groupId == this.groupId &&
          other.name == this.name &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.lastAcknowledgedUpdatedAt == this.lastAcknowledgedUpdatedAt &&
          other.deletedAt == this.deletedAt);
}

class MyAdhkarGroupsCompanion extends UpdateCompanion<MyAdhkarGroupRow> {
  final Value<String> accountId;
  final Value<String> groupId;
  final Value<String> name;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<String?> lastAcknowledgedUpdatedAt;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const MyAdhkarGroupsCompanion({
    this.accountId = const Value.absent(),
    this.groupId = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastAcknowledgedUpdatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MyAdhkarGroupsCompanion.insert({
    required String accountId,
    required String groupId,
    required String name,
    required String createdAt,
    required String updatedAt,
    this.lastAcknowledgedUpdatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       groupId = Value(groupId),
       name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<MyAdhkarGroupRow> custom({
    Expression<String>? accountId,
    Expression<String>? groupId,
    Expression<String>? name,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<String>? lastAcknowledgedUpdatedAt,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (groupId != null) 'group_id': groupId,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastAcknowledgedUpdatedAt != null)
        'last_acknowledged_updated_at': lastAcknowledgedUpdatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MyAdhkarGroupsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? groupId,
    Value<String>? name,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<String?>? lastAcknowledgedUpdatedAt,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return MyAdhkarGroupsCompanion(
      accountId: accountId ?? this.accountId,
      groupId: groupId ?? this.groupId,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastAcknowledgedUpdatedAt:
          lastAcknowledgedUpdatedAt ?? this.lastAcknowledgedUpdatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (lastAcknowledgedUpdatedAt.present) {
      map['last_acknowledged_updated_at'] = Variable<String>(
        lastAcknowledgedUpdatedAt.value,
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MyAdhkarGroupsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('groupId: $groupId, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastAcknowledgedUpdatedAt: $lastAcknowledgedUpdatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MyAdhkarItemGroupsTable extends MyAdhkarItemGroups
    with TableInfo<$MyAdhkarItemGroupsTable, MyAdhkarItemGroup> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MyAdhkarItemGroupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<String> addedAt = GeneratedColumn<String>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [accountId, itemId, groupId, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'my_adhkar_item_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<MyAdhkarItemGroup> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, itemId, groupId};
  @override
  MyAdhkarItemGroup map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MyAdhkarItemGroup(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}added_at'],
      )!,
    );
  }

  @override
  $MyAdhkarItemGroupsTable createAlias(String alias) {
    return $MyAdhkarItemGroupsTable(attachedDatabase, alias);
  }
}

class MyAdhkarItemGroup extends DataClass
    implements Insertable<MyAdhkarItemGroup> {
  final String accountId;
  final String itemId;
  final String groupId;
  final String addedAt;
  const MyAdhkarItemGroup({
    required this.accountId,
    required this.itemId,
    required this.groupId,
    required this.addedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['item_id'] = Variable<String>(itemId);
    map['group_id'] = Variable<String>(groupId);
    map['added_at'] = Variable<String>(addedAt);
    return map;
  }

  MyAdhkarItemGroupsCompanion toCompanion(bool nullToAbsent) {
    return MyAdhkarItemGroupsCompanion(
      accountId: Value(accountId),
      itemId: Value(itemId),
      groupId: Value(groupId),
      addedAt: Value(addedAt),
    );
  }

  factory MyAdhkarItemGroup.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MyAdhkarItemGroup(
      accountId: serializer.fromJson<String>(json['accountId']),
      itemId: serializer.fromJson<String>(json['itemId']),
      groupId: serializer.fromJson<String>(json['groupId']),
      addedAt: serializer.fromJson<String>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'itemId': serializer.toJson<String>(itemId),
      'groupId': serializer.toJson<String>(groupId),
      'addedAt': serializer.toJson<String>(addedAt),
    };
  }

  MyAdhkarItemGroup copyWith({
    String? accountId,
    String? itemId,
    String? groupId,
    String? addedAt,
  }) => MyAdhkarItemGroup(
    accountId: accountId ?? this.accountId,
    itemId: itemId ?? this.itemId,
    groupId: groupId ?? this.groupId,
    addedAt: addedAt ?? this.addedAt,
  );
  MyAdhkarItemGroup copyWithCompanion(MyAdhkarItemGroupsCompanion data) {
    return MyAdhkarItemGroup(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MyAdhkarItemGroup(')
          ..write('accountId: $accountId, ')
          ..write('itemId: $itemId, ')
          ..write('groupId: $groupId, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(accountId, itemId, groupId, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MyAdhkarItemGroup &&
          other.accountId == this.accountId &&
          other.itemId == this.itemId &&
          other.groupId == this.groupId &&
          other.addedAt == this.addedAt);
}

class MyAdhkarItemGroupsCompanion extends UpdateCompanion<MyAdhkarItemGroup> {
  final Value<String> accountId;
  final Value<String> itemId;
  final Value<String> groupId;
  final Value<String> addedAt;
  final Value<int> rowid;
  const MyAdhkarItemGroupsCompanion({
    this.accountId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.groupId = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MyAdhkarItemGroupsCompanion.insert({
    required String accountId,
    required String itemId,
    required String groupId,
    required String addedAt,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       itemId = Value(itemId),
       groupId = Value(groupId),
       addedAt = Value(addedAt);
  static Insertable<MyAdhkarItemGroup> custom({
    Expression<String>? accountId,
    Expression<String>? itemId,
    Expression<String>? groupId,
    Expression<String>? addedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (itemId != null) 'item_id': itemId,
      if (groupId != null) 'group_id': groupId,
      if (addedAt != null) 'added_at': addedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MyAdhkarItemGroupsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? itemId,
    Value<String>? groupId,
    Value<String>? addedAt,
    Value<int>? rowid,
  }) {
    return MyAdhkarItemGroupsCompanion(
      accountId: accountId ?? this.accountId,
      itemId: itemId ?? this.itemId,
      groupId: groupId ?? this.groupId,
      addedAt: addedAt ?? this.addedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<String>(addedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MyAdhkarItemGroupsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('itemId: $itemId, ')
          ..write('groupId: $groupId, ')
          ..write('addedAt: $addedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FocusSessionsTable extends FocusSessions
    with TableInfo<$FocusSessionsTable, FocusSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FocusSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationMinutesMeta = const VerificationMeta(
    'durationMinutes',
  );
  @override
  late final GeneratedColumn<int> durationMinutes = GeneratedColumn<int>(
    'duration_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _taskTitleMeta = const VerificationMeta(
    'taskTitle',
  );
  @override
  late final GeneratedColumn<String> taskTitle = GeneratedColumn<String>(
    'task_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<String> completedAt = GeneratedColumn<String>(
    'completed_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localDateMeta = const VerificationMeta(
    'localDate',
  );
  @override
  late final GeneratedColumn<String> localDate = GeneratedColumn<String>(
    'local_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localOffsetMinutesMeta =
      const VerificationMeta('localOffsetMinutes');
  @override
  late final GeneratedColumn<int> localOffsetMinutes = GeneratedColumn<int>(
    'local_offset_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    sessionId,
    durationMinutes,
    taskId,
    taskTitle,
    completedAt,
    localDate,
    localOffsetMinutes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'focus_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<FocusSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('duration_minutes')) {
      context.handle(
        _durationMinutesMeta,
        durationMinutes.isAcceptableOrUnknown(
          data['duration_minutes']!,
          _durationMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_durationMinutesMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    }
    if (data.containsKey('task_title')) {
      context.handle(
        _taskTitleMeta,
        taskTitle.isAcceptableOrUnknown(data['task_title']!, _taskTitleMeta),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_completedAtMeta);
    }
    if (data.containsKey('local_date')) {
      context.handle(
        _localDateMeta,
        localDate.isAcceptableOrUnknown(data['local_date']!, _localDateMeta),
      );
    } else if (isInserting) {
      context.missing(_localDateMeta);
    }
    if (data.containsKey('local_offset_minutes')) {
      context.handle(
        _localOffsetMinutesMeta,
        localOffsetMinutes.isAcceptableOrUnknown(
          data['local_offset_minutes']!,
          _localOffsetMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localOffsetMinutesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, sessionId};
  @override
  FocusSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FocusSessionRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      durationMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_minutes'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      ),
      taskTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_title'],
      ),
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}completed_at'],
      )!,
      localDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_date'],
      )!,
      localOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_offset_minutes'],
      )!,
    );
  }

  @override
  $FocusSessionsTable createAlias(String alias) {
    return $FocusSessionsTable(attachedDatabase, alias);
  }
}

class FocusSessionRow extends DataClass implements Insertable<FocusSessionRow> {
  final String accountId;
  final String sessionId;
  final int durationMinutes;
  final String? taskId;
  final String? taskTitle;

  /// UTC ISO-8601 with microseconds, so text order is time order.
  final String completedAt;
  final String localDate;
  final int localOffsetMinutes;
  const FocusSessionRow({
    required this.accountId,
    required this.sessionId,
    required this.durationMinutes,
    this.taskId,
    this.taskTitle,
    required this.completedAt,
    required this.localDate,
    required this.localOffsetMinutes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['session_id'] = Variable<String>(sessionId);
    map['duration_minutes'] = Variable<int>(durationMinutes);
    if (!nullToAbsent || taskId != null) {
      map['task_id'] = Variable<String>(taskId);
    }
    if (!nullToAbsent || taskTitle != null) {
      map['task_title'] = Variable<String>(taskTitle);
    }
    map['completed_at'] = Variable<String>(completedAt);
    map['local_date'] = Variable<String>(localDate);
    map['local_offset_minutes'] = Variable<int>(localOffsetMinutes);
    return map;
  }

  FocusSessionsCompanion toCompanion(bool nullToAbsent) {
    return FocusSessionsCompanion(
      accountId: Value(accountId),
      sessionId: Value(sessionId),
      durationMinutes: Value(durationMinutes),
      taskId: taskId == null && nullToAbsent
          ? const Value.absent()
          : Value(taskId),
      taskTitle: taskTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(taskTitle),
      completedAt: Value(completedAt),
      localDate: Value(localDate),
      localOffsetMinutes: Value(localOffsetMinutes),
    );
  }

  factory FocusSessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FocusSessionRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      durationMinutes: serializer.fromJson<int>(json['durationMinutes']),
      taskId: serializer.fromJson<String?>(json['taskId']),
      taskTitle: serializer.fromJson<String?>(json['taskTitle']),
      completedAt: serializer.fromJson<String>(json['completedAt']),
      localDate: serializer.fromJson<String>(json['localDate']),
      localOffsetMinutes: serializer.fromJson<int>(json['localOffsetMinutes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'sessionId': serializer.toJson<String>(sessionId),
      'durationMinutes': serializer.toJson<int>(durationMinutes),
      'taskId': serializer.toJson<String?>(taskId),
      'taskTitle': serializer.toJson<String?>(taskTitle),
      'completedAt': serializer.toJson<String>(completedAt),
      'localDate': serializer.toJson<String>(localDate),
      'localOffsetMinutes': serializer.toJson<int>(localOffsetMinutes),
    };
  }

  FocusSessionRow copyWith({
    String? accountId,
    String? sessionId,
    int? durationMinutes,
    Value<String?> taskId = const Value.absent(),
    Value<String?> taskTitle = const Value.absent(),
    String? completedAt,
    String? localDate,
    int? localOffsetMinutes,
  }) => FocusSessionRow(
    accountId: accountId ?? this.accountId,
    sessionId: sessionId ?? this.sessionId,
    durationMinutes: durationMinutes ?? this.durationMinutes,
    taskId: taskId.present ? taskId.value : this.taskId,
    taskTitle: taskTitle.present ? taskTitle.value : this.taskTitle,
    completedAt: completedAt ?? this.completedAt,
    localDate: localDate ?? this.localDate,
    localOffsetMinutes: localOffsetMinutes ?? this.localOffsetMinutes,
  );
  FocusSessionRow copyWithCompanion(FocusSessionsCompanion data) {
    return FocusSessionRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      durationMinutes: data.durationMinutes.present
          ? data.durationMinutes.value
          : this.durationMinutes,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      taskTitle: data.taskTitle.present ? data.taskTitle.value : this.taskTitle,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      localDate: data.localDate.present ? data.localDate.value : this.localDate,
      localOffsetMinutes: data.localOffsetMinutes.present
          ? data.localOffsetMinutes.value
          : this.localOffsetMinutes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FocusSessionRow(')
          ..write('accountId: $accountId, ')
          ..write('sessionId: $sessionId, ')
          ..write('durationMinutes: $durationMinutes, ')
          ..write('taskId: $taskId, ')
          ..write('taskTitle: $taskTitle, ')
          ..write('completedAt: $completedAt, ')
          ..write('localDate: $localDate, ')
          ..write('localOffsetMinutes: $localOffsetMinutes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    sessionId,
    durationMinutes,
    taskId,
    taskTitle,
    completedAt,
    localDate,
    localOffsetMinutes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FocusSessionRow &&
          other.accountId == this.accountId &&
          other.sessionId == this.sessionId &&
          other.durationMinutes == this.durationMinutes &&
          other.taskId == this.taskId &&
          other.taskTitle == this.taskTitle &&
          other.completedAt == this.completedAt &&
          other.localDate == this.localDate &&
          other.localOffsetMinutes == this.localOffsetMinutes);
}

class FocusSessionsCompanion extends UpdateCompanion<FocusSessionRow> {
  final Value<String> accountId;
  final Value<String> sessionId;
  final Value<int> durationMinutes;
  final Value<String?> taskId;
  final Value<String?> taskTitle;
  final Value<String> completedAt;
  final Value<String> localDate;
  final Value<int> localOffsetMinutes;
  final Value<int> rowid;
  const FocusSessionsCompanion({
    this.accountId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.durationMinutes = const Value.absent(),
    this.taskId = const Value.absent(),
    this.taskTitle = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.localDate = const Value.absent(),
    this.localOffsetMinutes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FocusSessionsCompanion.insert({
    required String accountId,
    required String sessionId,
    required int durationMinutes,
    this.taskId = const Value.absent(),
    this.taskTitle = const Value.absent(),
    required String completedAt,
    required String localDate,
    required int localOffsetMinutes,
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       sessionId = Value(sessionId),
       durationMinutes = Value(durationMinutes),
       completedAt = Value(completedAt),
       localDate = Value(localDate),
       localOffsetMinutes = Value(localOffsetMinutes);
  static Insertable<FocusSessionRow> custom({
    Expression<String>? accountId,
    Expression<String>? sessionId,
    Expression<int>? durationMinutes,
    Expression<String>? taskId,
    Expression<String>? taskTitle,
    Expression<String>? completedAt,
    Expression<String>? localDate,
    Expression<int>? localOffsetMinutes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (sessionId != null) 'session_id': sessionId,
      if (durationMinutes != null) 'duration_minutes': durationMinutes,
      if (taskId != null) 'task_id': taskId,
      if (taskTitle != null) 'task_title': taskTitle,
      if (completedAt != null) 'completed_at': completedAt,
      if (localDate != null) 'local_date': localDate,
      if (localOffsetMinutes != null)
        'local_offset_minutes': localOffsetMinutes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FocusSessionsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? sessionId,
    Value<int>? durationMinutes,
    Value<String?>? taskId,
    Value<String?>? taskTitle,
    Value<String>? completedAt,
    Value<String>? localDate,
    Value<int>? localOffsetMinutes,
    Value<int>? rowid,
  }) {
    return FocusSessionsCompanion(
      accountId: accountId ?? this.accountId,
      sessionId: sessionId ?? this.sessionId,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      taskId: taskId ?? this.taskId,
      taskTitle: taskTitle ?? this.taskTitle,
      completedAt: completedAt ?? this.completedAt,
      localDate: localDate ?? this.localDate,
      localOffsetMinutes: localOffsetMinutes ?? this.localOffsetMinutes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (durationMinutes.present) {
      map['duration_minutes'] = Variable<int>(durationMinutes.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (taskTitle.present) {
      map['task_title'] = Variable<String>(taskTitle.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<String>(completedAt.value);
    }
    if (localDate.present) {
      map['local_date'] = Variable<String>(localDate.value);
    }
    if (localOffsetMinutes.present) {
      map['local_offset_minutes'] = Variable<int>(localOffsetMinutes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FocusSessionsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('sessionId: $sessionId, ')
          ..write('durationMinutes: $durationMinutes, ')
          ..write('taskId: $taskId, ')
          ..write('taskTitle: $taskTitle, ')
          ..write('completedAt: $completedAt, ')
          ..write('localDate: $localDate, ')
          ..write('localOffsetMinutes: $localOffsetMinutes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProjectsTable extends Projects
    with TableInfo<$ProjectsTable, ProjectRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProjectsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<String> startDate = GeneratedColumn<String>(
    'start_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deadlineMeta = const VerificationMeta(
    'deadline',
  );
  @override
  late final GeneratedColumn<DateTime> deadline = GeneratedColumn<DateTime>(
    'deadline',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deadlineUtcOffsetMinutesMeta =
      const VerificationMeta('deadlineUtcOffsetMinutes');
  @override
  late final GeneratedColumn<int> deadlineUtcOffsetMinutes =
      GeneratedColumn<int>(
        'deadline_utc_offset_minutes',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _linkedMapIdMeta = const VerificationMeta(
    'linkedMapId',
  );
  @override
  late final GeneratedColumn<String> linkedMapId = GeneratedColumn<String>(
    'linked_map_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    projectId,
    name,
    description,
    startDate,
    deadline,
    deadlineUtcOffsetMinutes,
    linkedMapId,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'projects';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProjectRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_projectIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    }
    if (data.containsKey('deadline')) {
      context.handle(
        _deadlineMeta,
        deadline.isAcceptableOrUnknown(data['deadline']!, _deadlineMeta),
      );
    }
    if (data.containsKey('deadline_utc_offset_minutes')) {
      context.handle(
        _deadlineUtcOffsetMinutesMeta,
        deadlineUtcOffsetMinutes.isAcceptableOrUnknown(
          data['deadline_utc_offset_minutes']!,
          _deadlineUtcOffsetMinutesMeta,
        ),
      );
    }
    if (data.containsKey('linked_map_id')) {
      context.handle(
        _linkedMapIdMeta,
        linkedMapId.isAcceptableOrUnknown(
          data['linked_map_id']!,
          _linkedMapIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, projectId};
  @override
  ProjectRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProjectRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_date'],
      ),
      deadline: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deadline'],
      ),
      deadlineUtcOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deadline_utc_offset_minutes'],
      ),
      linkedMapId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}linked_map_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $ProjectsTable createAlias(String alias) {
    return $ProjectsTable(attachedDatabase, alias);
  }
}

class ProjectRow extends DataClass implements Insertable<ProjectRow> {
  final String accountId;
  final String projectId;
  final String name;
  final String? description;

  /// A local day, `YYYY-MM-DD`.
  final String? startDate;
  final DateTime? deadline;
  final int? deadlineUtcOffsetMinutes;
  final String? linkedMapId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const ProjectRow({
    required this.accountId,
    required this.projectId,
    required this.name,
    this.description,
    this.startDate,
    this.deadline,
    this.deadlineUtcOffsetMinutes,
    this.linkedMapId,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['project_id'] = Variable<String>(projectId);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || startDate != null) {
      map['start_date'] = Variable<String>(startDate);
    }
    if (!nullToAbsent || deadline != null) {
      map['deadline'] = Variable<DateTime>(deadline);
    }
    if (!nullToAbsent || deadlineUtcOffsetMinutes != null) {
      map['deadline_utc_offset_minutes'] = Variable<int>(
        deadlineUtcOffsetMinutes,
      );
    }
    if (!nullToAbsent || linkedMapId != null) {
      map['linked_map_id'] = Variable<String>(linkedMapId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  ProjectsCompanion toCompanion(bool nullToAbsent) {
    return ProjectsCompanion(
      accountId: Value(accountId),
      projectId: Value(projectId),
      name: Value(name),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      startDate: startDate == null && nullToAbsent
          ? const Value.absent()
          : Value(startDate),
      deadline: deadline == null && nullToAbsent
          ? const Value.absent()
          : Value(deadline),
      deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(deadlineUtcOffsetMinutes),
      linkedMapId: linkedMapId == null && nullToAbsent
          ? const Value.absent()
          : Value(linkedMapId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory ProjectRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProjectRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      projectId: serializer.fromJson<String>(json['projectId']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String?>(json['description']),
      startDate: serializer.fromJson<String?>(json['startDate']),
      deadline: serializer.fromJson<DateTime?>(json['deadline']),
      deadlineUtcOffsetMinutes: serializer.fromJson<int?>(
        json['deadlineUtcOffsetMinutes'],
      ),
      linkedMapId: serializer.fromJson<String?>(json['linkedMapId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'projectId': serializer.toJson<String>(projectId),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String?>(description),
      'startDate': serializer.toJson<String?>(startDate),
      'deadline': serializer.toJson<DateTime?>(deadline),
      'deadlineUtcOffsetMinutes': serializer.toJson<int?>(
        deadlineUtcOffsetMinutes,
      ),
      'linkedMapId': serializer.toJson<String?>(linkedMapId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  ProjectRow copyWith({
    String? accountId,
    String? projectId,
    String? name,
    Value<String?> description = const Value.absent(),
    Value<String?> startDate = const Value.absent(),
    Value<DateTime?> deadline = const Value.absent(),
    Value<int?> deadlineUtcOffsetMinutes = const Value.absent(),
    Value<String?> linkedMapId = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => ProjectRow(
    accountId: accountId ?? this.accountId,
    projectId: projectId ?? this.projectId,
    name: name ?? this.name,
    description: description.present ? description.value : this.description,
    startDate: startDate.present ? startDate.value : this.startDate,
    deadline: deadline.present ? deadline.value : this.deadline,
    deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes.present
        ? deadlineUtcOffsetMinutes.value
        : this.deadlineUtcOffsetMinutes,
    linkedMapId: linkedMapId.present ? linkedMapId.value : this.linkedMapId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  ProjectRow copyWithCompanion(ProjectsCompanion data) {
    return ProjectRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      deadline: data.deadline.present ? data.deadline.value : this.deadline,
      deadlineUtcOffsetMinutes: data.deadlineUtcOffsetMinutes.present
          ? data.deadlineUtcOffsetMinutes.value
          : this.deadlineUtcOffsetMinutes,
      linkedMapId: data.linkedMapId.present
          ? data.linkedMapId.value
          : this.linkedMapId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProjectRow(')
          ..write('accountId: $accountId, ')
          ..write('projectId: $projectId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('startDate: $startDate, ')
          ..write('deadline: $deadline, ')
          ..write('deadlineUtcOffsetMinutes: $deadlineUtcOffsetMinutes, ')
          ..write('linkedMapId: $linkedMapId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    projectId,
    name,
    description,
    startDate,
    deadline,
    deadlineUtcOffsetMinutes,
    linkedMapId,
    createdAt,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProjectRow &&
          other.accountId == this.accountId &&
          other.projectId == this.projectId &&
          other.name == this.name &&
          other.description == this.description &&
          other.startDate == this.startDate &&
          other.deadline == this.deadline &&
          other.deadlineUtcOffsetMinutes == this.deadlineUtcOffsetMinutes &&
          other.linkedMapId == this.linkedMapId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class ProjectsCompanion extends UpdateCompanion<ProjectRow> {
  final Value<String> accountId;
  final Value<String> projectId;
  final Value<String> name;
  final Value<String?> description;
  final Value<String?> startDate;
  final Value<DateTime?> deadline;
  final Value<int?> deadlineUtcOffsetMinutes;
  final Value<String?> linkedMapId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const ProjectsCompanion({
    this.accountId = const Value.absent(),
    this.projectId = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.startDate = const Value.absent(),
    this.deadline = const Value.absent(),
    this.deadlineUtcOffsetMinutes = const Value.absent(),
    this.linkedMapId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProjectsCompanion.insert({
    required String accountId,
    required String projectId,
    required String name,
    this.description = const Value.absent(),
    this.startDate = const Value.absent(),
    this.deadline = const Value.absent(),
    this.deadlineUtcOffsetMinutes = const Value.absent(),
    this.linkedMapId = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       projectId = Value(projectId),
       name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ProjectRow> custom({
    Expression<String>? accountId,
    Expression<String>? projectId,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? startDate,
    Expression<DateTime>? deadline,
    Expression<int>? deadlineUtcOffsetMinutes,
    Expression<String>? linkedMapId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (projectId != null) 'project_id': projectId,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (startDate != null) 'start_date': startDate,
      if (deadline != null) 'deadline': deadline,
      if (deadlineUtcOffsetMinutes != null)
        'deadline_utc_offset_minutes': deadlineUtcOffsetMinutes,
      if (linkedMapId != null) 'linked_map_id': linkedMapId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProjectsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? projectId,
    Value<String>? name,
    Value<String?>? description,
    Value<String?>? startDate,
    Value<DateTime?>? deadline,
    Value<int?>? deadlineUtcOffsetMinutes,
    Value<String?>? linkedMapId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return ProjectsCompanion(
      accountId: accountId ?? this.accountId,
      projectId: projectId ?? this.projectId,
      name: name ?? this.name,
      description: description ?? this.description,
      startDate: startDate ?? this.startDate,
      deadline: deadline ?? this.deadline,
      deadlineUtcOffsetMinutes:
          deadlineUtcOffsetMinutes ?? this.deadlineUtcOffsetMinutes,
      linkedMapId: linkedMapId ?? this.linkedMapId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(startDate.value);
    }
    if (deadline.present) {
      map['deadline'] = Variable<DateTime>(deadline.value);
    }
    if (deadlineUtcOffsetMinutes.present) {
      map['deadline_utc_offset_minutes'] = Variable<int>(
        deadlineUtcOffsetMinutes.value,
      );
    }
    if (linkedMapId.present) {
      map['linked_map_id'] = Variable<String>(linkedMapId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProjectsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('projectId: $projectId, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('startDate: $startDate, ')
          ..write('deadline: $deadline, ')
          ..write('deadlineUtcOffsetMinutes: $deadlineUtcOffsetMinutes, ')
          ..write('linkedMapId: $linkedMapId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProjectItemsTable extends ProjectItems
    with TableInfo<$ProjectItemsTable, ProjectItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProjectItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentBranchIdMeta = const VerificationMeta(
    'parentBranchId',
  );
  @override
  late final GeneratedColumn<String> parentBranchId = GeneratedColumn<String>(
    'parent_branch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<String> startDate = GeneratedColumn<String>(
    'start_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deadlineMeta = const VerificationMeta(
    'deadline',
  );
  @override
  late final GeneratedColumn<DateTime> deadline = GeneratedColumn<DateTime>(
    'deadline',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deadlineUtcOffsetMinutesMeta =
      const VerificationMeta('deadlineUtcOffsetMinutes');
  @override
  late final GeneratedColumn<int> deadlineUtcOffsetMinutes =
      GeneratedColumn<int>(
        'deadline_utc_offset_minutes',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _sortKeyMeta = const VerificationMeta(
    'sortKey',
  );
  @override
  late final GeneratedColumn<double> sortKey = GeneratedColumn<double>(
    'sort_key',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    accountId,
    itemId,
    projectId,
    kind,
    parentBranchId,
    title,
    startDate,
    deadline,
    deadlineUtcOffsetMinutes,
    sortKey,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'project_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProjectItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_projectIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('parent_branch_id')) {
      context.handle(
        _parentBranchIdMeta,
        parentBranchId.isAcceptableOrUnknown(
          data['parent_branch_id']!,
          _parentBranchIdMeta,
        ),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    }
    if (data.containsKey('deadline')) {
      context.handle(
        _deadlineMeta,
        deadline.isAcceptableOrUnknown(data['deadline']!, _deadlineMeta),
      );
    }
    if (data.containsKey('deadline_utc_offset_minutes')) {
      context.handle(
        _deadlineUtcOffsetMinutesMeta,
        deadlineUtcOffsetMinutes.isAcceptableOrUnknown(
          data['deadline_utc_offset_minutes']!,
          _deadlineUtcOffsetMinutesMeta,
        ),
      );
    }
    if (data.containsKey('sort_key')) {
      context.handle(
        _sortKeyMeta,
        sortKey.isAcceptableOrUnknown(data['sort_key']!, _sortKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_sortKeyMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {accountId, itemId};
  @override
  ProjectItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProjectItemRow(
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      parentBranchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_branch_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_date'],
      ),
      deadline: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deadline'],
      ),
      deadlineUtcOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deadline_utc_offset_minutes'],
      ),
      sortKey: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sort_key'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $ProjectItemsTable createAlias(String alias) {
    return $ProjectItemsTable(attachedDatabase, alias);
  }
}

class ProjectItemRow extends DataClass implements Insertable<ProjectItemRow> {
  final String accountId;
  final String itemId;
  final String projectId;

  /// `branch` or `note`; never changes.
  final String kind;
  final String? parentBranchId;
  final String title;
  final String? startDate;
  final DateTime? deadline;
  final int? deadlineUtcOffsetMinutes;
  final double sortKey;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const ProjectItemRow({
    required this.accountId,
    required this.itemId,
    required this.projectId,
    required this.kind,
    this.parentBranchId,
    required this.title,
    this.startDate,
    this.deadline,
    this.deadlineUtcOffsetMinutes,
    required this.sortKey,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['account_id'] = Variable<String>(accountId);
    map['item_id'] = Variable<String>(itemId);
    map['project_id'] = Variable<String>(projectId);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || parentBranchId != null) {
      map['parent_branch_id'] = Variable<String>(parentBranchId);
    }
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || startDate != null) {
      map['start_date'] = Variable<String>(startDate);
    }
    if (!nullToAbsent || deadline != null) {
      map['deadline'] = Variable<DateTime>(deadline);
    }
    if (!nullToAbsent || deadlineUtcOffsetMinutes != null) {
      map['deadline_utc_offset_minutes'] = Variable<int>(
        deadlineUtcOffsetMinutes,
      );
    }
    map['sort_key'] = Variable<double>(sortKey);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  ProjectItemsCompanion toCompanion(bool nullToAbsent) {
    return ProjectItemsCompanion(
      accountId: Value(accountId),
      itemId: Value(itemId),
      projectId: Value(projectId),
      kind: Value(kind),
      parentBranchId: parentBranchId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentBranchId),
      title: Value(title),
      startDate: startDate == null && nullToAbsent
          ? const Value.absent()
          : Value(startDate),
      deadline: deadline == null && nullToAbsent
          ? const Value.absent()
          : Value(deadline),
      deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(deadlineUtcOffsetMinutes),
      sortKey: Value(sortKey),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory ProjectItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProjectItemRow(
      accountId: serializer.fromJson<String>(json['accountId']),
      itemId: serializer.fromJson<String>(json['itemId']),
      projectId: serializer.fromJson<String>(json['projectId']),
      kind: serializer.fromJson<String>(json['kind']),
      parentBranchId: serializer.fromJson<String?>(json['parentBranchId']),
      title: serializer.fromJson<String>(json['title']),
      startDate: serializer.fromJson<String?>(json['startDate']),
      deadline: serializer.fromJson<DateTime?>(json['deadline']),
      deadlineUtcOffsetMinutes: serializer.fromJson<int?>(
        json['deadlineUtcOffsetMinutes'],
      ),
      sortKey: serializer.fromJson<double>(json['sortKey']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'accountId': serializer.toJson<String>(accountId),
      'itemId': serializer.toJson<String>(itemId),
      'projectId': serializer.toJson<String>(projectId),
      'kind': serializer.toJson<String>(kind),
      'parentBranchId': serializer.toJson<String?>(parentBranchId),
      'title': serializer.toJson<String>(title),
      'startDate': serializer.toJson<String?>(startDate),
      'deadline': serializer.toJson<DateTime?>(deadline),
      'deadlineUtcOffsetMinutes': serializer.toJson<int?>(
        deadlineUtcOffsetMinutes,
      ),
      'sortKey': serializer.toJson<double>(sortKey),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  ProjectItemRow copyWith({
    String? accountId,
    String? itemId,
    String? projectId,
    String? kind,
    Value<String?> parentBranchId = const Value.absent(),
    String? title,
    Value<String?> startDate = const Value.absent(),
    Value<DateTime?> deadline = const Value.absent(),
    Value<int?> deadlineUtcOffsetMinutes = const Value.absent(),
    double? sortKey,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => ProjectItemRow(
    accountId: accountId ?? this.accountId,
    itemId: itemId ?? this.itemId,
    projectId: projectId ?? this.projectId,
    kind: kind ?? this.kind,
    parentBranchId: parentBranchId.present
        ? parentBranchId.value
        : this.parentBranchId,
    title: title ?? this.title,
    startDate: startDate.present ? startDate.value : this.startDate,
    deadline: deadline.present ? deadline.value : this.deadline,
    deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes.present
        ? deadlineUtcOffsetMinutes.value
        : this.deadlineUtcOffsetMinutes,
    sortKey: sortKey ?? this.sortKey,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  ProjectItemRow copyWithCompanion(ProjectItemsCompanion data) {
    return ProjectItemRow(
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      kind: data.kind.present ? data.kind.value : this.kind,
      parentBranchId: data.parentBranchId.present
          ? data.parentBranchId.value
          : this.parentBranchId,
      title: data.title.present ? data.title.value : this.title,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      deadline: data.deadline.present ? data.deadline.value : this.deadline,
      deadlineUtcOffsetMinutes: data.deadlineUtcOffsetMinutes.present
          ? data.deadlineUtcOffsetMinutes.value
          : this.deadlineUtcOffsetMinutes,
      sortKey: data.sortKey.present ? data.sortKey.value : this.sortKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProjectItemRow(')
          ..write('accountId: $accountId, ')
          ..write('itemId: $itemId, ')
          ..write('projectId: $projectId, ')
          ..write('kind: $kind, ')
          ..write('parentBranchId: $parentBranchId, ')
          ..write('title: $title, ')
          ..write('startDate: $startDate, ')
          ..write('deadline: $deadline, ')
          ..write('deadlineUtcOffsetMinutes: $deadlineUtcOffsetMinutes, ')
          ..write('sortKey: $sortKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    accountId,
    itemId,
    projectId,
    kind,
    parentBranchId,
    title,
    startDate,
    deadline,
    deadlineUtcOffsetMinutes,
    sortKey,
    createdAt,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProjectItemRow &&
          other.accountId == this.accountId &&
          other.itemId == this.itemId &&
          other.projectId == this.projectId &&
          other.kind == this.kind &&
          other.parentBranchId == this.parentBranchId &&
          other.title == this.title &&
          other.startDate == this.startDate &&
          other.deadline == this.deadline &&
          other.deadlineUtcOffsetMinutes == this.deadlineUtcOffsetMinutes &&
          other.sortKey == this.sortKey &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class ProjectItemsCompanion extends UpdateCompanion<ProjectItemRow> {
  final Value<String> accountId;
  final Value<String> itemId;
  final Value<String> projectId;
  final Value<String> kind;
  final Value<String?> parentBranchId;
  final Value<String> title;
  final Value<String?> startDate;
  final Value<DateTime?> deadline;
  final Value<int?> deadlineUtcOffsetMinutes;
  final Value<double> sortKey;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const ProjectItemsCompanion({
    this.accountId = const Value.absent(),
    this.itemId = const Value.absent(),
    this.projectId = const Value.absent(),
    this.kind = const Value.absent(),
    this.parentBranchId = const Value.absent(),
    this.title = const Value.absent(),
    this.startDate = const Value.absent(),
    this.deadline = const Value.absent(),
    this.deadlineUtcOffsetMinutes = const Value.absent(),
    this.sortKey = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProjectItemsCompanion.insert({
    required String accountId,
    required String itemId,
    required String projectId,
    required String kind,
    this.parentBranchId = const Value.absent(),
    required String title,
    this.startDate = const Value.absent(),
    this.deadline = const Value.absent(),
    this.deadlineUtcOffsetMinutes = const Value.absent(),
    required double sortKey,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : accountId = Value(accountId),
       itemId = Value(itemId),
       projectId = Value(projectId),
       kind = Value(kind),
       title = Value(title),
       sortKey = Value(sortKey),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ProjectItemRow> custom({
    Expression<String>? accountId,
    Expression<String>? itemId,
    Expression<String>? projectId,
    Expression<String>? kind,
    Expression<String>? parentBranchId,
    Expression<String>? title,
    Expression<String>? startDate,
    Expression<DateTime>? deadline,
    Expression<int>? deadlineUtcOffsetMinutes,
    Expression<double>? sortKey,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (accountId != null) 'account_id': accountId,
      if (itemId != null) 'item_id': itemId,
      if (projectId != null) 'project_id': projectId,
      if (kind != null) 'kind': kind,
      if (parentBranchId != null) 'parent_branch_id': parentBranchId,
      if (title != null) 'title': title,
      if (startDate != null) 'start_date': startDate,
      if (deadline != null) 'deadline': deadline,
      if (deadlineUtcOffsetMinutes != null)
        'deadline_utc_offset_minutes': deadlineUtcOffsetMinutes,
      if (sortKey != null) 'sort_key': sortKey,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProjectItemsCompanion copyWith({
    Value<String>? accountId,
    Value<String>? itemId,
    Value<String>? projectId,
    Value<String>? kind,
    Value<String?>? parentBranchId,
    Value<String>? title,
    Value<String?>? startDate,
    Value<DateTime?>? deadline,
    Value<int?>? deadlineUtcOffsetMinutes,
    Value<double>? sortKey,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return ProjectItemsCompanion(
      accountId: accountId ?? this.accountId,
      itemId: itemId ?? this.itemId,
      projectId: projectId ?? this.projectId,
      kind: kind ?? this.kind,
      parentBranchId: parentBranchId ?? this.parentBranchId,
      title: title ?? this.title,
      startDate: startDate ?? this.startDate,
      deadline: deadline ?? this.deadline,
      deadlineUtcOffsetMinutes:
          deadlineUtcOffsetMinutes ?? this.deadlineUtcOffsetMinutes,
      sortKey: sortKey ?? this.sortKey,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (parentBranchId.present) {
      map['parent_branch_id'] = Variable<String>(parentBranchId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(startDate.value);
    }
    if (deadline.present) {
      map['deadline'] = Variable<DateTime>(deadline.value);
    }
    if (deadlineUtcOffsetMinutes.present) {
      map['deadline_utc_offset_minutes'] = Variable<int>(
        deadlineUtcOffsetMinutes.value,
      );
    }
    if (sortKey.present) {
      map['sort_key'] = Variable<double>(sortKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProjectItemsCompanion(')
          ..write('accountId: $accountId, ')
          ..write('itemId: $itemId, ')
          ..write('projectId: $projectId, ')
          ..write('kind: $kind, ')
          ..write('parentBranchId: $parentBranchId, ')
          ..write('title: $title, ')
          ..write('startDate: $startDate, ')
          ..write('deadline: $deadline, ')
          ..write('deadlineUtcOffsetMinutes: $deadlineUtcOffsetMinutes, ')
          ..write('sortKey: $sortKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$FoundationDatabase extends GeneratedDatabase {
  _$FoundationDatabase(QueryExecutor e) : super(e);
  $FoundationDatabaseManager get managers => $FoundationDatabaseManager(this);
  late final $FoundationPreferencesTable foundationPreferences =
      $FoundationPreferencesTable(this);
  late final $LocalRecordsTable localRecords = $LocalRecordsTable(this);
  late final $PendingChangesTable pendingChanges = $PendingChangesTable(this);
  late final $ConflictRecordsTable conflictRecords = $ConflictRecordsTable(
    this,
  );
  late final $MigrationJournalTable migrationJournal = $MigrationJournalTable(
    this,
  );
  late final $FoundationAuditLogTable foundationAuditLog =
      $FoundationAuditLogTable(this);
  late final $TaskRecordsTable taskRecords = $TaskRecordsTable(this);
  late final $XpAwardsTable xpAwards = $XpAwardsTable(this);
  late final $HabitRecordsTable habitRecords = $HabitRecordsTable(this);
  late final $HabitDayRecordsTable habitDayRecords = $HabitDayRecordsTable(
    this,
  );
  late final $MindMapRecordsTable mindMapRecords = $MindMapRecordsTable(this);
  late final $MindMapNodeRecordsTable mindMapNodeRecords =
      $MindMapNodeRecordsTable(this);
  late final $MindMapParentSlotsTable mindMapParentSlots =
      $MindMapParentSlotsTable(this);
  late final $MindMapSideLinksTable mindMapSideLinks = $MindMapSideLinksTable(
    this,
  );
  late final $PrayerDevicePreferencesTable prayerDevicePreferences =
      $PrayerDevicePreferencesTable(this);
  late final $PrayerReportsTable prayerReports = $PrayerReportsTable(this);
  late final $AdhkarItemCountsTable adhkarItemCounts = $AdhkarItemCountsTable(
    this,
  );
  late final $QiyamNightsTable qiyamNights = $QiyamNightsTable(this);
  late final $MyAdhkarItemsTable myAdhkarItems = $MyAdhkarItemsTable(this);
  late final $MyAdhkarGroupsTable myAdhkarGroups = $MyAdhkarGroupsTable(this);
  late final $MyAdhkarItemGroupsTable myAdhkarItemGroups =
      $MyAdhkarItemGroupsTable(this);
  late final $FocusSessionsTable focusSessions = $FocusSessionsTable(this);
  late final $ProjectsTable projects = $ProjectsTable(this);
  late final $ProjectItemsTable projectItems = $ProjectItemsTable(this);
  late final Index taskRecordsAccountDate = Index(
    'task_records_account_date',
    'CREATE INDEX task_records_account_date ON task_records (account_id, scheduled_date)',
  );
  late final Index taskRecordsAccountCategory = Index(
    'task_records_account_category',
    'CREATE INDEX task_records_account_category ON task_records (account_id, category)',
  );
  late final Index taskRecordsAccountQuadrant = Index(
    'task_records_account_quadrant',
    'CREATE INDEX task_records_account_quadrant ON task_records (account_id, quadrant)',
  );
  late final Index taskRecordsAccountCompletion = Index(
    'task_records_account_completion',
    'CREATE INDEX task_records_account_completion ON task_records (account_id, completed_at)',
  );
  late final Index taskRecordsAccountUpdated = Index(
    'task_records_account_updated',
    'CREATE INDEX task_records_account_updated ON task_records (account_id, updated_at)',
  );
  late final Index taskRecordsAccountDeleted = Index(
    'task_records_account_deleted',
    'CREATE INDEX task_records_account_deleted ON task_records (account_id, deleted_at)',
  );
  late final Index taskRecordsAccountProject = Index(
    'task_records_account_project',
    'CREATE INDEX task_records_account_project ON task_records (account_id, project_id)',
  );
  late final Index habitRecordsAccountDeleted = Index(
    'habit_records_account_deleted',
    'CREATE INDEX habit_records_account_deleted ON habit_records (account_id, deleted_at)',
  );
  late final Index habitRecordsAccountUpdated = Index(
    'habit_records_account_updated',
    'CREATE INDEX habit_records_account_updated ON habit_records (account_id, updated_at)',
  );
  late final Index habitDayRecordsAccountHabitDate = Index(
    'habit_day_records_account_habit_date',
    'CREATE INDEX habit_day_records_account_habit_date ON habit_day_records (account_id, habit_id, local_date)',
  );
  late final Index habitDayRecordsAccountUpdated = Index(
    'habit_day_records_account_updated',
    'CREATE INDEX habit_day_records_account_updated ON habit_day_records (account_id, updated_at)',
  );
  late final Index mindMapRecordsOwnerDeleted = Index(
    'mind_map_records_owner_deleted',
    'CREATE INDEX mind_map_records_owner_deleted ON mind_map_records (account_id, deleted_at)',
  );
  late final Index mindMapRecordsOwnerUpdated = Index(
    'mind_map_records_owner_updated',
    'CREATE INDEX mind_map_records_owner_updated ON mind_map_records (account_id, updated_at)',
  );
  late final Index mindMapNodeRecordsOwnerMapDeleted = Index(
    'mind_map_node_records_owner_map_deleted',
    'CREATE INDEX mind_map_node_records_owner_map_deleted ON mind_map_node_records (account_id, map_id, deleted_at)',
  );
  late final Index mindMapNodeRecordsOwnerUpdated = Index(
    'mind_map_node_records_owner_updated',
    'CREATE INDEX mind_map_node_records_owner_updated ON mind_map_node_records (account_id, updated_at)',
  );
  late final Index mindMapNodeRecordsOwnerTask = Index(
    'mind_map_node_records_owner_task',
    'CREATE INDEX mind_map_node_records_owner_task ON mind_map_node_records (account_id, task_id)',
  );
  late final Index mindMapParentSlotsOwnerParent = Index(
    'mind_map_parent_slots_owner_parent',
    'CREATE INDEX mind_map_parent_slots_owner_parent ON mind_map_parent_slots (account_id, map_id, parent_node_id)',
  );
  late final Index mindMapParentSlotsOwnerUpdated = Index(
    'mind_map_parent_slots_owner_updated',
    'CREATE INDEX mind_map_parent_slots_owner_updated ON mind_map_parent_slots (account_id, updated_at)',
  );
  late final Index mindMapSideLinksOwnerFirst = Index(
    'mind_map_side_links_owner_first',
    'CREATE INDEX mind_map_side_links_owner_first ON mind_map_side_links (account_id, map_id, first_node_id)',
  );
  late final Index mindMapSideLinksOwnerSecond = Index(
    'mind_map_side_links_owner_second',
    'CREATE INDEX mind_map_side_links_owner_second ON mind_map_side_links (account_id, map_id, second_node_id)',
  );
  late final Index mindMapSideLinksOwnerUpdated = Index(
    'mind_map_side_links_owner_updated',
    'CREATE INDEX mind_map_side_links_owner_updated ON mind_map_side_links (account_id, updated_at)',
  );
  late final Index prayerReportsOwnerDay = Index(
    'prayer_reports_owner_day',
    'CREATE INDEX prayer_reports_owner_day ON prayer_reports (account_id, local_date)',
  );
  late final Index prayerReportsOwnerVersion = Index(
    'prayer_reports_owner_version',
    'CREATE INDEX prayer_reports_owner_version ON prayer_reports (account_id, updated_at, report_id)',
  );
  late final Index prayerReportsOwnerReport = Index(
    'prayer_reports_owner_report',
    'CREATE UNIQUE INDEX prayer_reports_owner_report ON prayer_reports (account_id, report_id)',
  );
  late final Index adhkarItemCountsOwnerDayList = Index(
    'adhkar_item_counts_owner_day_list',
    'CREATE INDEX adhkar_item_counts_owner_day_list ON adhkar_item_counts (account_id, adhkar_day, list)',
  );
  late final Index adhkarItemCountsOwnerVersion = Index(
    'adhkar_item_counts_owner_version',
    'CREATE INDEX adhkar_item_counts_owner_version ON adhkar_item_counts (account_id, updated_at, record_id)',
  );
  late final Index adhkarItemCountsOwnerRecord = Index(
    'adhkar_item_counts_owner_record',
    'CREATE UNIQUE INDEX adhkar_item_counts_owner_record ON adhkar_item_counts (account_id, record_id)',
  );
  late final Index qiyamNightsOwnerNight = Index(
    'qiyam_nights_owner_night',
    'CREATE INDEX qiyam_nights_owner_night ON qiyam_nights (account_id, night_date)',
  );
  late final Index qiyamNightsOwnerVersion = Index(
    'qiyam_nights_owner_version',
    'CREATE INDEX qiyam_nights_owner_version ON qiyam_nights (account_id, updated_at, record_id)',
  );
  late final Index qiyamNightsOwnerRecord = Index(
    'qiyam_nights_owner_record',
    'CREATE UNIQUE INDEX qiyam_nights_owner_record ON qiyam_nights (account_id, record_id)',
  );
  late final Index myAdhkarItemsOwnerTab = Index(
    'my_adhkar_items_owner_tab',
    'CREATE INDEX my_adhkar_items_owner_tab ON my_adhkar_items (account_id, deleted_at, created_at)',
  );
  late final Index myAdhkarItemsOwnerVersion = Index(
    'my_adhkar_items_owner_version',
    'CREATE INDEX my_adhkar_items_owner_version ON my_adhkar_items (account_id, updated_at, item_id)',
  );
  late final Index myAdhkarGroupsOwnerTab = Index(
    'my_adhkar_groups_owner_tab',
    'CREATE INDEX my_adhkar_groups_owner_tab ON my_adhkar_groups (account_id, deleted_at, created_at)',
  );
  late final Index myAdhkarGroupsOwnerVersion = Index(
    'my_adhkar_groups_owner_version',
    'CREATE INDEX my_adhkar_groups_owner_version ON my_adhkar_groups (account_id, updated_at, group_id)',
  );
  late final Index myAdhkarItemGroupsOwnerGroup = Index(
    'my_adhkar_item_groups_owner_group',
    'CREATE INDEX my_adhkar_item_groups_owner_group ON my_adhkar_item_groups (account_id, group_id, added_at)',
  );
  late final Index focusSessionsOwnerCompleted = Index(
    'focus_sessions_owner_completed',
    'CREATE INDEX focus_sessions_owner_completed ON focus_sessions (account_id, completed_at, session_id)',
  );
  late final Index focusSessionsOwnerDay = Index(
    'focus_sessions_owner_day',
    'CREATE INDEX focus_sessions_owner_day ON focus_sessions (account_id, local_date)',
  );
  late final Index projectsOwnerUpdated = Index(
    'projects_owner_updated',
    'CREATE INDEX projects_owner_updated ON projects (account_id, updated_at)',
  );
  late final Index projectsOwnerDeleted = Index(
    'projects_owner_deleted',
    'CREATE INDEX projects_owner_deleted ON projects (account_id, deleted_at)',
  );
  late final Index projectItemsOwnerProject = Index(
    'project_items_owner_project',
    'CREATE INDEX project_items_owner_project ON project_items (account_id, project_id)',
  );
  late final Index projectItemsOwnerUpdated = Index(
    'project_items_owner_updated',
    'CREATE INDEX project_items_owner_updated ON project_items (account_id, updated_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    foundationPreferences,
    localRecords,
    pendingChanges,
    conflictRecords,
    migrationJournal,
    foundationAuditLog,
    taskRecords,
    xpAwards,
    habitRecords,
    habitDayRecords,
    mindMapRecords,
    mindMapNodeRecords,
    mindMapParentSlots,
    mindMapSideLinks,
    prayerDevicePreferences,
    prayerReports,
    adhkarItemCounts,
    qiyamNights,
    myAdhkarItems,
    myAdhkarGroups,
    myAdhkarItemGroups,
    focusSessions,
    projects,
    projectItems,
    taskRecordsAccountDate,
    taskRecordsAccountCategory,
    taskRecordsAccountQuadrant,
    taskRecordsAccountCompletion,
    taskRecordsAccountUpdated,
    taskRecordsAccountDeleted,
    taskRecordsAccountProject,
    habitRecordsAccountDeleted,
    habitRecordsAccountUpdated,
    habitDayRecordsAccountHabitDate,
    habitDayRecordsAccountUpdated,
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
    prayerReportsOwnerDay,
    prayerReportsOwnerVersion,
    prayerReportsOwnerReport,
    adhkarItemCountsOwnerDayList,
    adhkarItemCountsOwnerVersion,
    adhkarItemCountsOwnerRecord,
    qiyamNightsOwnerNight,
    qiyamNightsOwnerVersion,
    qiyamNightsOwnerRecord,
    myAdhkarItemsOwnerTab,
    myAdhkarItemsOwnerVersion,
    myAdhkarGroupsOwnerTab,
    myAdhkarGroupsOwnerVersion,
    myAdhkarItemGroupsOwnerGroup,
    focusSessionsOwnerCompleted,
    focusSessionsOwnerDay,
    projectsOwnerUpdated,
    projectsOwnerDeleted,
    projectItemsOwnerProject,
    projectItemsOwnerUpdated,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$FoundationPreferencesTableCreateCompanionBuilder =
    FoundationPreferencesCompanion Function({
      required String key,
      required String value,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$FoundationPreferencesTableUpdateCompanionBuilder =
    FoundationPreferencesCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$FoundationPreferencesTableFilterComposer
    extends Composer<_$FoundationDatabase, $FoundationPreferencesTable> {
  $$FoundationPreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FoundationPreferencesTableOrderingComposer
    extends Composer<_$FoundationDatabase, $FoundationPreferencesTable> {
  $$FoundationPreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FoundationPreferencesTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $FoundationPreferencesTable> {
  $$FoundationPreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$FoundationPreferencesTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $FoundationPreferencesTable,
          FoundationPreference,
          $$FoundationPreferencesTableFilterComposer,
          $$FoundationPreferencesTableOrderingComposer,
          $$FoundationPreferencesTableAnnotationComposer,
          $$FoundationPreferencesTableCreateCompanionBuilder,
          $$FoundationPreferencesTableUpdateCompanionBuilder,
          (
            FoundationPreference,
            BaseReferences<
              _$FoundationDatabase,
              $FoundationPreferencesTable,
              FoundationPreference
            >,
          ),
          FoundationPreference,
          PrefetchHooks Function()
        > {
  $$FoundationPreferencesTableTableManager(
    _$FoundationDatabase db,
    $FoundationPreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FoundationPreferencesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$FoundationPreferencesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$FoundationPreferencesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FoundationPreferencesCompanion(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => FoundationPreferencesCompanion.insert(
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FoundationPreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $FoundationPreferencesTable,
      FoundationPreference,
      $$FoundationPreferencesTableFilterComposer,
      $$FoundationPreferencesTableOrderingComposer,
      $$FoundationPreferencesTableAnnotationComposer,
      $$FoundationPreferencesTableCreateCompanionBuilder,
      $$FoundationPreferencesTableUpdateCompanionBuilder,
      (
        FoundationPreference,
        BaseReferences<
          _$FoundationDatabase,
          $FoundationPreferencesTable,
          FoundationPreference
        >,
      ),
      FoundationPreference,
      PrefetchHooks Function()
    >;
typedef $$LocalRecordsTableCreateCompanionBuilder =
    LocalRecordsCompanion Function({
      required String recordId,
      Value<String?> accountId,
      required String payload,
      required DateTime versionTimestamp,
      required FoundationSyncState syncState,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$LocalRecordsTableUpdateCompanionBuilder =
    LocalRecordsCompanion Function({
      Value<String> recordId,
      Value<String?> accountId,
      Value<String> payload,
      Value<DateTime> versionTimestamp,
      Value<FoundationSyncState> syncState,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$LocalRecordsTableFilterComposer
    extends Composer<_$FoundationDatabase, $LocalRecordsTable> {
  $$LocalRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get versionTimestamp => $composableBuilder(
    column: $table.versionTimestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<FoundationSyncState, FoundationSyncState, int>
  get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalRecordsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $LocalRecordsTable> {
  $$LocalRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get versionTimestamp => $composableBuilder(
    column: $table.versionTimestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalRecordsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $LocalRecordsTable> {
  $$LocalRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get versionTimestamp => $composableBuilder(
    column: $table.versionTimestamp,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<FoundationSyncState, int> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalRecordsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $LocalRecordsTable,
          LocalRecord,
          $$LocalRecordsTableFilterComposer,
          $$LocalRecordsTableOrderingComposer,
          $$LocalRecordsTableAnnotationComposer,
          $$LocalRecordsTableCreateCompanionBuilder,
          $$LocalRecordsTableUpdateCompanionBuilder,
          (
            LocalRecord,
            BaseReferences<
              _$FoundationDatabase,
              $LocalRecordsTable,
              LocalRecord
            >,
          ),
          LocalRecord,
          PrefetchHooks Function()
        > {
  $$LocalRecordsTableTableManager(
    _$FoundationDatabase db,
    $LocalRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> recordId = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> versionTimestamp = const Value.absent(),
                Value<FoundationSyncState> syncState = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalRecordsCompanion(
                recordId: recordId,
                accountId: accountId,
                payload: payload,
                versionTimestamp: versionTimestamp,
                syncState: syncState,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String recordId,
                Value<String?> accountId = const Value.absent(),
                required String payload,
                required DateTime versionTimestamp,
                required FoundationSyncState syncState,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalRecordsCompanion.insert(
                recordId: recordId,
                accountId: accountId,
                payload: payload,
                versionTimestamp: versionTimestamp,
                syncState: syncState,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $LocalRecordsTable,
      LocalRecord,
      $$LocalRecordsTableFilterComposer,
      $$LocalRecordsTableOrderingComposer,
      $$LocalRecordsTableAnnotationComposer,
      $$LocalRecordsTableCreateCompanionBuilder,
      $$LocalRecordsTableUpdateCompanionBuilder,
      (
        LocalRecord,
        BaseReferences<_$FoundationDatabase, $LocalRecordsTable, LocalRecord>,
      ),
      LocalRecord,
      PrefetchHooks Function()
    >;
typedef $$PendingChangesTableCreateCompanionBuilder =
    PendingChangesCompanion Function({
      required String operationId,
      required String accountId,
      required String entityType,
      required String entityId,
      required ChangeKind kind,
      required PendingChangeState state,
      Value<int> attemptCount,
      Value<String?> lastFailureSummary,
      required String serializedChange,
      Value<String?> acknowledgementId,
      required DateTime createdAt,
      required DateTime versionTimestamp,
      Value<DateTime?> baseUpdatedAt,
      Value<int> rowid,
    });
typedef $$PendingChangesTableUpdateCompanionBuilder =
    PendingChangesCompanion Function({
      Value<String> operationId,
      Value<String> accountId,
      Value<String> entityType,
      Value<String> entityId,
      Value<ChangeKind> kind,
      Value<PendingChangeState> state,
      Value<int> attemptCount,
      Value<String?> lastFailureSummary,
      Value<String> serializedChange,
      Value<String?> acknowledgementId,
      Value<DateTime> createdAt,
      Value<DateTime> versionTimestamp,
      Value<DateTime?> baseUpdatedAt,
      Value<int> rowid,
    });

class $$PendingChangesTableFilterComposer
    extends Composer<_$FoundationDatabase, $PendingChangesTable> {
  $$PendingChangesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ChangeKind, ChangeKind, int> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<PendingChangeState, PendingChangeState, int>
  get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastFailureSummary => $composableBuilder(
    column: $table.lastFailureSummary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serializedChange => $composableBuilder(
    column: $table.serializedChange,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get acknowledgementId => $composableBuilder(
    column: $table.acknowledgementId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get versionTimestamp => $composableBuilder(
    column: $table.versionTimestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get baseUpdatedAt => $composableBuilder(
    column: $table.baseUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingChangesTableOrderingComposer
    extends Composer<_$FoundationDatabase, $PendingChangesTable> {
  $$PendingChangesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastFailureSummary => $composableBuilder(
    column: $table.lastFailureSummary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serializedChange => $composableBuilder(
    column: $table.serializedChange,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get acknowledgementId => $composableBuilder(
    column: $table.acknowledgementId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get versionTimestamp => $composableBuilder(
    column: $table.versionTimestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get baseUpdatedAt => $composableBuilder(
    column: $table.baseUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingChangesTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $PendingChangesTable> {
  $$PendingChangesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ChangeKind, int> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PendingChangeState, int> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastFailureSummary => $composableBuilder(
    column: $table.lastFailureSummary,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serializedChange => $composableBuilder(
    column: $table.serializedChange,
    builder: (column) => column,
  );

  GeneratedColumn<String> get acknowledgementId => $composableBuilder(
    column: $table.acknowledgementId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get versionTimestamp => $composableBuilder(
    column: $table.versionTimestamp,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get baseUpdatedAt => $composableBuilder(
    column: $table.baseUpdatedAt,
    builder: (column) => column,
  );
}

class $$PendingChangesTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $PendingChangesTable,
          PendingChange,
          $$PendingChangesTableFilterComposer,
          $$PendingChangesTableOrderingComposer,
          $$PendingChangesTableAnnotationComposer,
          $$PendingChangesTableCreateCompanionBuilder,
          $$PendingChangesTableUpdateCompanionBuilder,
          (
            PendingChange,
            BaseReferences<
              _$FoundationDatabase,
              $PendingChangesTable,
              PendingChange
            >,
          ),
          PendingChange,
          PrefetchHooks Function()
        > {
  $$PendingChangesTableTableManager(
    _$FoundationDatabase db,
    $PendingChangesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingChangesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingChangesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingChangesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> operationId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<ChangeKind> kind = const Value.absent(),
                Value<PendingChangeState> state = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<String?> lastFailureSummary = const Value.absent(),
                Value<String> serializedChange = const Value.absent(),
                Value<String?> acknowledgementId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> versionTimestamp = const Value.absent(),
                Value<DateTime?> baseUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingChangesCompanion(
                operationId: operationId,
                accountId: accountId,
                entityType: entityType,
                entityId: entityId,
                kind: kind,
                state: state,
                attemptCount: attemptCount,
                lastFailureSummary: lastFailureSummary,
                serializedChange: serializedChange,
                acknowledgementId: acknowledgementId,
                createdAt: createdAt,
                versionTimestamp: versionTimestamp,
                baseUpdatedAt: baseUpdatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String operationId,
                required String accountId,
                required String entityType,
                required String entityId,
                required ChangeKind kind,
                required PendingChangeState state,
                Value<int> attemptCount = const Value.absent(),
                Value<String?> lastFailureSummary = const Value.absent(),
                required String serializedChange,
                Value<String?> acknowledgementId = const Value.absent(),
                required DateTime createdAt,
                required DateTime versionTimestamp,
                Value<DateTime?> baseUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingChangesCompanion.insert(
                operationId: operationId,
                accountId: accountId,
                entityType: entityType,
                entityId: entityId,
                kind: kind,
                state: state,
                attemptCount: attemptCount,
                lastFailureSummary: lastFailureSummary,
                serializedChange: serializedChange,
                acknowledgementId: acknowledgementId,
                createdAt: createdAt,
                versionTimestamp: versionTimestamp,
                baseUpdatedAt: baseUpdatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingChangesTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $PendingChangesTable,
      PendingChange,
      $$PendingChangesTableFilterComposer,
      $$PendingChangesTableOrderingComposer,
      $$PendingChangesTableAnnotationComposer,
      $$PendingChangesTableCreateCompanionBuilder,
      $$PendingChangesTableUpdateCompanionBuilder,
      (
        PendingChange,
        BaseReferences<
          _$FoundationDatabase,
          $PendingChangesTable,
          PendingChange
        >,
      ),
      PendingChange,
      PrefetchHooks Function()
    >;
typedef $$ConflictRecordsTableCreateCompanionBuilder =
    ConflictRecordsCompanion Function({
      required String conflictId,
      required String accountId,
      required String entityType,
      required String entityId,
      required VersionSource activeSource,
      required DateTime activeTimestamp,
      required String activePayload,
      required VersionSource retainedSource,
      required DateTime retainedTimestamp,
      required String retainedPayload,
      required DateTime detectedAt,
      Value<int> rowid,
    });
typedef $$ConflictRecordsTableUpdateCompanionBuilder =
    ConflictRecordsCompanion Function({
      Value<String> conflictId,
      Value<String> accountId,
      Value<String> entityType,
      Value<String> entityId,
      Value<VersionSource> activeSource,
      Value<DateTime> activeTimestamp,
      Value<String> activePayload,
      Value<VersionSource> retainedSource,
      Value<DateTime> retainedTimestamp,
      Value<String> retainedPayload,
      Value<DateTime> detectedAt,
      Value<int> rowid,
    });

class $$ConflictRecordsTableFilterComposer
    extends Composer<_$FoundationDatabase, $ConflictRecordsTable> {
  $$ConflictRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get conflictId => $composableBuilder(
    column: $table.conflictId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<VersionSource, VersionSource, int>
  get activeSource => $composableBuilder(
    column: $table.activeSource,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get activeTimestamp => $composableBuilder(
    column: $table.activeTimestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activePayload => $composableBuilder(
    column: $table.activePayload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<VersionSource, VersionSource, int>
  get retainedSource => $composableBuilder(
    column: $table.retainedSource,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get retainedTimestamp => $composableBuilder(
    column: $table.retainedTimestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get retainedPayload => $composableBuilder(
    column: $table.retainedPayload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ConflictRecordsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $ConflictRecordsTable> {
  $$ConflictRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get conflictId => $composableBuilder(
    column: $table.conflictId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get activeSource => $composableBuilder(
    column: $table.activeSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get activeTimestamp => $composableBuilder(
    column: $table.activeTimestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activePayload => $composableBuilder(
    column: $table.activePayload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retainedSource => $composableBuilder(
    column: $table.retainedSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get retainedTimestamp => $composableBuilder(
    column: $table.retainedTimestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get retainedPayload => $composableBuilder(
    column: $table.retainedPayload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConflictRecordsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $ConflictRecordsTable> {
  $$ConflictRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get conflictId => $composableBuilder(
    column: $table.conflictId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<VersionSource, int> get activeSource =>
      $composableBuilder(
        column: $table.activeSource,
        builder: (column) => column,
      );

  GeneratedColumn<DateTime> get activeTimestamp => $composableBuilder(
    column: $table.activeTimestamp,
    builder: (column) => column,
  );

  GeneratedColumn<String> get activePayload => $composableBuilder(
    column: $table.activePayload,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<VersionSource, int> get retainedSource =>
      $composableBuilder(
        column: $table.retainedSource,
        builder: (column) => column,
      );

  GeneratedColumn<DateTime> get retainedTimestamp => $composableBuilder(
    column: $table.retainedTimestamp,
    builder: (column) => column,
  );

  GeneratedColumn<String> get retainedPayload => $composableBuilder(
    column: $table.retainedPayload,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get detectedAt => $composableBuilder(
    column: $table.detectedAt,
    builder: (column) => column,
  );
}

class $$ConflictRecordsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $ConflictRecordsTable,
          ConflictRecord,
          $$ConflictRecordsTableFilterComposer,
          $$ConflictRecordsTableOrderingComposer,
          $$ConflictRecordsTableAnnotationComposer,
          $$ConflictRecordsTableCreateCompanionBuilder,
          $$ConflictRecordsTableUpdateCompanionBuilder,
          (
            ConflictRecord,
            BaseReferences<
              _$FoundationDatabase,
              $ConflictRecordsTable,
              ConflictRecord
            >,
          ),
          ConflictRecord,
          PrefetchHooks Function()
        > {
  $$ConflictRecordsTableTableManager(
    _$FoundationDatabase db,
    $ConflictRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConflictRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConflictRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConflictRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> conflictId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<VersionSource> activeSource = const Value.absent(),
                Value<DateTime> activeTimestamp = const Value.absent(),
                Value<String> activePayload = const Value.absent(),
                Value<VersionSource> retainedSource = const Value.absent(),
                Value<DateTime> retainedTimestamp = const Value.absent(),
                Value<String> retainedPayload = const Value.absent(),
                Value<DateTime> detectedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConflictRecordsCompanion(
                conflictId: conflictId,
                accountId: accountId,
                entityType: entityType,
                entityId: entityId,
                activeSource: activeSource,
                activeTimestamp: activeTimestamp,
                activePayload: activePayload,
                retainedSource: retainedSource,
                retainedTimestamp: retainedTimestamp,
                retainedPayload: retainedPayload,
                detectedAt: detectedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String conflictId,
                required String accountId,
                required String entityType,
                required String entityId,
                required VersionSource activeSource,
                required DateTime activeTimestamp,
                required String activePayload,
                required VersionSource retainedSource,
                required DateTime retainedTimestamp,
                required String retainedPayload,
                required DateTime detectedAt,
                Value<int> rowid = const Value.absent(),
              }) => ConflictRecordsCompanion.insert(
                conflictId: conflictId,
                accountId: accountId,
                entityType: entityType,
                entityId: entityId,
                activeSource: activeSource,
                activeTimestamp: activeTimestamp,
                activePayload: activePayload,
                retainedSource: retainedSource,
                retainedTimestamp: retainedTimestamp,
                retainedPayload: retainedPayload,
                detectedAt: detectedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ConflictRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $ConflictRecordsTable,
      ConflictRecord,
      $$ConflictRecordsTableFilterComposer,
      $$ConflictRecordsTableOrderingComposer,
      $$ConflictRecordsTableAnnotationComposer,
      $$ConflictRecordsTableCreateCompanionBuilder,
      $$ConflictRecordsTableUpdateCompanionBuilder,
      (
        ConflictRecord,
        BaseReferences<
          _$FoundationDatabase,
          $ConflictRecordsTable,
          ConflictRecord
        >,
      ),
      ConflictRecord,
      PrefetchHooks Function()
    >;
typedef $$MigrationJournalTableCreateCompanionBuilder =
    MigrationJournalCompanion Function({
      Value<int> id,
      required int version,
      required String status,
      required DateTime startedAt,
      Value<DateTime?> endedAt,
      Value<String?> recoveryDetail,
    });
typedef $$MigrationJournalTableUpdateCompanionBuilder =
    MigrationJournalCompanion Function({
      Value<int> id,
      Value<int> version,
      Value<String> status,
      Value<DateTime> startedAt,
      Value<DateTime?> endedAt,
      Value<String?> recoveryDetail,
    });

class $$MigrationJournalTableFilterComposer
    extends Composer<_$FoundationDatabase, $MigrationJournalTable> {
  $$MigrationJournalTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recoveryDetail => $composableBuilder(
    column: $table.recoveryDetail,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MigrationJournalTableOrderingComposer
    extends Composer<_$FoundationDatabase, $MigrationJournalTable> {
  $$MigrationJournalTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recoveryDetail => $composableBuilder(
    column: $table.recoveryDetail,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MigrationJournalTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $MigrationJournalTable> {
  $$MigrationJournalTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<String> get recoveryDetail => $composableBuilder(
    column: $table.recoveryDetail,
    builder: (column) => column,
  );
}

class $$MigrationJournalTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $MigrationJournalTable,
          MigrationJournalData,
          $$MigrationJournalTableFilterComposer,
          $$MigrationJournalTableOrderingComposer,
          $$MigrationJournalTableAnnotationComposer,
          $$MigrationJournalTableCreateCompanionBuilder,
          $$MigrationJournalTableUpdateCompanionBuilder,
          (
            MigrationJournalData,
            BaseReferences<
              _$FoundationDatabase,
              $MigrationJournalTable,
              MigrationJournalData
            >,
          ),
          MigrationJournalData,
          PrefetchHooks Function()
        > {
  $$MigrationJournalTableTableManager(
    _$FoundationDatabase db,
    $MigrationJournalTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MigrationJournalTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MigrationJournalTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MigrationJournalTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
                Value<String?> recoveryDetail = const Value.absent(),
              }) => MigrationJournalCompanion(
                id: id,
                version: version,
                status: status,
                startedAt: startedAt,
                endedAt: endedAt,
                recoveryDetail: recoveryDetail,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int version,
                required String status,
                required DateTime startedAt,
                Value<DateTime?> endedAt = const Value.absent(),
                Value<String?> recoveryDetail = const Value.absent(),
              }) => MigrationJournalCompanion.insert(
                id: id,
                version: version,
                status: status,
                startedAt: startedAt,
                endedAt: endedAt,
                recoveryDetail: recoveryDetail,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MigrationJournalTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $MigrationJournalTable,
      MigrationJournalData,
      $$MigrationJournalTableFilterComposer,
      $$MigrationJournalTableOrderingComposer,
      $$MigrationJournalTableAnnotationComposer,
      $$MigrationJournalTableCreateCompanionBuilder,
      $$MigrationJournalTableUpdateCompanionBuilder,
      (
        MigrationJournalData,
        BaseReferences<
          _$FoundationDatabase,
          $MigrationJournalTable,
          MigrationJournalData
        >,
      ),
      MigrationJournalData,
      PrefetchHooks Function()
    >;
typedef $$FoundationAuditLogTableCreateCompanionBuilder =
    FoundationAuditLogCompanion Function({
      Value<int> id,
      required String note,
      required DateTime at,
    });
typedef $$FoundationAuditLogTableUpdateCompanionBuilder =
    FoundationAuditLogCompanion Function({
      Value<int> id,
      Value<String> note,
      Value<DateTime> at,
    });

class $$FoundationAuditLogTableFilterComposer
    extends Composer<_$FoundationDatabase, $FoundationAuditLogTable> {
  $$FoundationAuditLogTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FoundationAuditLogTableOrderingComposer
    extends Composer<_$FoundationDatabase, $FoundationAuditLogTable> {
  $$FoundationAuditLogTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FoundationAuditLogTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $FoundationAuditLogTable> {
  $$FoundationAuditLogTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$FoundationAuditLogTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $FoundationAuditLogTable,
          FoundationAuditLogData,
          $$FoundationAuditLogTableFilterComposer,
          $$FoundationAuditLogTableOrderingComposer,
          $$FoundationAuditLogTableAnnotationComposer,
          $$FoundationAuditLogTableCreateCompanionBuilder,
          $$FoundationAuditLogTableUpdateCompanionBuilder,
          (
            FoundationAuditLogData,
            BaseReferences<
              _$FoundationDatabase,
              $FoundationAuditLogTable,
              FoundationAuditLogData
            >,
          ),
          FoundationAuditLogData,
          PrefetchHooks Function()
        > {
  $$FoundationAuditLogTableTableManager(
    _$FoundationDatabase db,
    $FoundationAuditLogTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FoundationAuditLogTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FoundationAuditLogTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FoundationAuditLogTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
              }) => FoundationAuditLogCompanion(id: id, note: note, at: at),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String note,
                required DateTime at,
              }) => FoundationAuditLogCompanion.insert(
                id: id,
                note: note,
                at: at,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FoundationAuditLogTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $FoundationAuditLogTable,
      FoundationAuditLogData,
      $$FoundationAuditLogTableFilterComposer,
      $$FoundationAuditLogTableOrderingComposer,
      $$FoundationAuditLogTableAnnotationComposer,
      $$FoundationAuditLogTableCreateCompanionBuilder,
      $$FoundationAuditLogTableUpdateCompanionBuilder,
      (
        FoundationAuditLogData,
        BaseReferences<
          _$FoundationDatabase,
          $FoundationAuditLogTable,
          FoundationAuditLogData
        >,
      ),
      FoundationAuditLogData,
      PrefetchHooks Function()
    >;
typedef $$TaskRecordsTableCreateCompanionBuilder =
    TaskRecordsCompanion Function({
      required String accountId,
      required String taskId,
      required String title,
      Value<String?> description,
      Value<String?> scheduledDate,
      Value<String?> scheduledTime,
      Value<DateTime?> targetDeadline,
      Value<int?> targetDeadlineUtcOffsetMinutes,
      required String category,
      required String quadrant,
      Value<int?> estimatedDurationMinutes,
      Value<int?> focusMinutes,
      Value<int?> focusShortBreakMinutes,
      Value<int?> focusLongBreakMinutes,
      Value<int?> focusLongBreakEvery,
      Value<String?> projectId,
      Value<String?> branchId,
      Value<double?> sortKey,
      Value<String> checklistJson,
      Value<DateTime?> completedAt,
      Value<DateTime?> completionChangedAt,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$TaskRecordsTableUpdateCompanionBuilder =
    TaskRecordsCompanion Function({
      Value<String> accountId,
      Value<String> taskId,
      Value<String> title,
      Value<String?> description,
      Value<String?> scheduledDate,
      Value<String?> scheduledTime,
      Value<DateTime?> targetDeadline,
      Value<int?> targetDeadlineUtcOffsetMinutes,
      Value<String> category,
      Value<String> quadrant,
      Value<int?> estimatedDurationMinutes,
      Value<int?> focusMinutes,
      Value<int?> focusShortBreakMinutes,
      Value<int?> focusLongBreakMinutes,
      Value<int?> focusLongBreakEvery,
      Value<String?> projectId,
      Value<String?> branchId,
      Value<double?> sortKey,
      Value<String> checklistJson,
      Value<DateTime?> completedAt,
      Value<DateTime?> completionChangedAt,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$TaskRecordsTableFilterComposer
    extends Composer<_$FoundationDatabase, $TaskRecordsTable> {
  $$TaskRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduledTime => $composableBuilder(
    column: $table.scheduledTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get targetDeadline => $composableBuilder(
    column: $table.targetDeadline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetDeadlineUtcOffsetMinutes => $composableBuilder(
    column: $table.targetDeadlineUtcOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quadrant => $composableBuilder(
    column: $table.quadrant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get estimatedDurationMinutes => $composableBuilder(
    column: $table.estimatedDurationMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get focusMinutes => $composableBuilder(
    column: $table.focusMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get focusShortBreakMinutes => $composableBuilder(
    column: $table.focusShortBreakMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get focusLongBreakMinutes => $composableBuilder(
    column: $table.focusLongBreakMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get focusLongBreakEvery => $composableBuilder(
    column: $table.focusLongBreakEvery,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get branchId => $composableBuilder(
    column: $table.branchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sortKey => $composableBuilder(
    column: $table.sortKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checklistJson => $composableBuilder(
    column: $table.checklistJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completionChangedAt => $composableBuilder(
    column: $table.completionChangedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TaskRecordsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $TaskRecordsTable> {
  $$TaskRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduledTime => $composableBuilder(
    column: $table.scheduledTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get targetDeadline => $composableBuilder(
    column: $table.targetDeadline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetDeadlineUtcOffsetMinutes => $composableBuilder(
    column: $table.targetDeadlineUtcOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quadrant => $composableBuilder(
    column: $table.quadrant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get estimatedDurationMinutes => $composableBuilder(
    column: $table.estimatedDurationMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get focusMinutes => $composableBuilder(
    column: $table.focusMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get focusShortBreakMinutes => $composableBuilder(
    column: $table.focusShortBreakMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get focusLongBreakMinutes => $composableBuilder(
    column: $table.focusLongBreakMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get focusLongBreakEvery => $composableBuilder(
    column: $table.focusLongBreakEvery,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get branchId => $composableBuilder(
    column: $table.branchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sortKey => $composableBuilder(
    column: $table.sortKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checklistJson => $composableBuilder(
    column: $table.checklistJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completionChangedAt => $composableBuilder(
    column: $table.completionChangedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TaskRecordsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $TaskRecordsTable> {
  $$TaskRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scheduledTime => $composableBuilder(
    column: $table.scheduledTime,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get targetDeadline => $composableBuilder(
    column: $table.targetDeadline,
    builder: (column) => column,
  );

  GeneratedColumn<int> get targetDeadlineUtcOffsetMinutes => $composableBuilder(
    column: $table.targetDeadlineUtcOffsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get quadrant =>
      $composableBuilder(column: $table.quadrant, builder: (column) => column);

  GeneratedColumn<int> get estimatedDurationMinutes => $composableBuilder(
    column: $table.estimatedDurationMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get focusMinutes => $composableBuilder(
    column: $table.focusMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get focusShortBreakMinutes => $composableBuilder(
    column: $table.focusShortBreakMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get focusLongBreakMinutes => $composableBuilder(
    column: $table.focusLongBreakMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get focusLongBreakEvery => $composableBuilder(
    column: $table.focusLongBreakEvery,
    builder: (column) => column,
  );

  GeneratedColumn<String> get projectId =>
      $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get branchId =>
      $composableBuilder(column: $table.branchId, builder: (column) => column);

  GeneratedColumn<double> get sortKey =>
      $composableBuilder(column: $table.sortKey, builder: (column) => column);

  GeneratedColumn<String> get checklistJson => $composableBuilder(
    column: $table.checklistJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get completionChangedAt => $composableBuilder(
    column: $table.completionChangedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$TaskRecordsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $TaskRecordsTable,
          TaskRecord,
          $$TaskRecordsTableFilterComposer,
          $$TaskRecordsTableOrderingComposer,
          $$TaskRecordsTableAnnotationComposer,
          $$TaskRecordsTableCreateCompanionBuilder,
          $$TaskRecordsTableUpdateCompanionBuilder,
          (
            TaskRecord,
            BaseReferences<_$FoundationDatabase, $TaskRecordsTable, TaskRecord>,
          ),
          TaskRecord,
          PrefetchHooks Function()
        > {
  $$TaskRecordsTableTableManager(
    _$FoundationDatabase db,
    $TaskRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TaskRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TaskRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TaskRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> taskId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> scheduledDate = const Value.absent(),
                Value<String?> scheduledTime = const Value.absent(),
                Value<DateTime?> targetDeadline = const Value.absent(),
                Value<int?> targetDeadlineUtcOffsetMinutes =
                    const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> quadrant = const Value.absent(),
                Value<int?> estimatedDurationMinutes = const Value.absent(),
                Value<int?> focusMinutes = const Value.absent(),
                Value<int?> focusShortBreakMinutes = const Value.absent(),
                Value<int?> focusLongBreakMinutes = const Value.absent(),
                Value<int?> focusLongBreakEvery = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                Value<String?> branchId = const Value.absent(),
                Value<double?> sortKey = const Value.absent(),
                Value<String> checklistJson = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime?> completionChangedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TaskRecordsCompanion(
                accountId: accountId,
                taskId: taskId,
                title: title,
                description: description,
                scheduledDate: scheduledDate,
                scheduledTime: scheduledTime,
                targetDeadline: targetDeadline,
                targetDeadlineUtcOffsetMinutes: targetDeadlineUtcOffsetMinutes,
                category: category,
                quadrant: quadrant,
                estimatedDurationMinutes: estimatedDurationMinutes,
                focusMinutes: focusMinutes,
                focusShortBreakMinutes: focusShortBreakMinutes,
                focusLongBreakMinutes: focusLongBreakMinutes,
                focusLongBreakEvery: focusLongBreakEvery,
                projectId: projectId,
                branchId: branchId,
                sortKey: sortKey,
                checklistJson: checklistJson,
                completedAt: completedAt,
                completionChangedAt: completionChangedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String taskId,
                required String title,
                Value<String?> description = const Value.absent(),
                Value<String?> scheduledDate = const Value.absent(),
                Value<String?> scheduledTime = const Value.absent(),
                Value<DateTime?> targetDeadline = const Value.absent(),
                Value<int?> targetDeadlineUtcOffsetMinutes =
                    const Value.absent(),
                required String category,
                required String quadrant,
                Value<int?> estimatedDurationMinutes = const Value.absent(),
                Value<int?> focusMinutes = const Value.absent(),
                Value<int?> focusShortBreakMinutes = const Value.absent(),
                Value<int?> focusLongBreakMinutes = const Value.absent(),
                Value<int?> focusLongBreakEvery = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                Value<String?> branchId = const Value.absent(),
                Value<double?> sortKey = const Value.absent(),
                Value<String> checklistJson = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime?> completionChangedAt = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TaskRecordsCompanion.insert(
                accountId: accountId,
                taskId: taskId,
                title: title,
                description: description,
                scheduledDate: scheduledDate,
                scheduledTime: scheduledTime,
                targetDeadline: targetDeadline,
                targetDeadlineUtcOffsetMinutes: targetDeadlineUtcOffsetMinutes,
                category: category,
                quadrant: quadrant,
                estimatedDurationMinutes: estimatedDurationMinutes,
                focusMinutes: focusMinutes,
                focusShortBreakMinutes: focusShortBreakMinutes,
                focusLongBreakMinutes: focusLongBreakMinutes,
                focusLongBreakEvery: focusLongBreakEvery,
                projectId: projectId,
                branchId: branchId,
                sortKey: sortKey,
                checklistJson: checklistJson,
                completedAt: completedAt,
                completionChangedAt: completionChangedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TaskRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $TaskRecordsTable,
      TaskRecord,
      $$TaskRecordsTableFilterComposer,
      $$TaskRecordsTableOrderingComposer,
      $$TaskRecordsTableAnnotationComposer,
      $$TaskRecordsTableCreateCompanionBuilder,
      $$TaskRecordsTableUpdateCompanionBuilder,
      (
        TaskRecord,
        BaseReferences<_$FoundationDatabase, $TaskRecordsTable, TaskRecord>,
      ),
      TaskRecord,
      PrefetchHooks Function()
    >;
typedef $$XpAwardsTableCreateCompanionBuilder =
    XpAwardsCompanion Function({
      required String accountId,
      required String source,
      required String sourceId,
      required int amount,
      required DateTime awardedAt,
      Value<int> rowid,
    });
typedef $$XpAwardsTableUpdateCompanionBuilder =
    XpAwardsCompanion Function({
      Value<String> accountId,
      Value<String> source,
      Value<String> sourceId,
      Value<int> amount,
      Value<DateTime> awardedAt,
      Value<int> rowid,
    });

class $$XpAwardsTableFilterComposer
    extends Composer<_$FoundationDatabase, $XpAwardsTable> {
  $$XpAwardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get awardedAt => $composableBuilder(
    column: $table.awardedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$XpAwardsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $XpAwardsTable> {
  $$XpAwardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get awardedAt => $composableBuilder(
    column: $table.awardedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$XpAwardsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $XpAwardsTable> {
  $$XpAwardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<DateTime> get awardedAt =>
      $composableBuilder(column: $table.awardedAt, builder: (column) => column);
}

class $$XpAwardsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $XpAwardsTable,
          XpAward,
          $$XpAwardsTableFilterComposer,
          $$XpAwardsTableOrderingComposer,
          $$XpAwardsTableAnnotationComposer,
          $$XpAwardsTableCreateCompanionBuilder,
          $$XpAwardsTableUpdateCompanionBuilder,
          (
            XpAward,
            BaseReferences<_$FoundationDatabase, $XpAwardsTable, XpAward>,
          ),
          XpAward,
          PrefetchHooks Function()
        > {
  $$XpAwardsTableTableManager(_$FoundationDatabase db, $XpAwardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$XpAwardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$XpAwardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$XpAwardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> sourceId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<DateTime> awardedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => XpAwardsCompanion(
                accountId: accountId,
                source: source,
                sourceId: sourceId,
                amount: amount,
                awardedAt: awardedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String source,
                required String sourceId,
                required int amount,
                required DateTime awardedAt,
                Value<int> rowid = const Value.absent(),
              }) => XpAwardsCompanion.insert(
                accountId: accountId,
                source: source,
                sourceId: sourceId,
                amount: amount,
                awardedAt: awardedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$XpAwardsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $XpAwardsTable,
      XpAward,
      $$XpAwardsTableFilterComposer,
      $$XpAwardsTableOrderingComposer,
      $$XpAwardsTableAnnotationComposer,
      $$XpAwardsTableCreateCompanionBuilder,
      $$XpAwardsTableUpdateCompanionBuilder,
      (XpAward, BaseReferences<_$FoundationDatabase, $XpAwardsTable, XpAward>),
      XpAward,
      PrefetchHooks Function()
    >;
typedef $$HabitRecordsTableCreateCompanionBuilder =
    HabitRecordsCompanion Function({
      required String accountId,
      required String habitId,
      required String name,
      required String scheduleRevisionsJson,
      Value<int?> reminderMinuteOfDay,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$HabitRecordsTableUpdateCompanionBuilder =
    HabitRecordsCompanion Function({
      Value<String> accountId,
      Value<String> habitId,
      Value<String> name,
      Value<String> scheduleRevisionsJson,
      Value<int?> reminderMinuteOfDay,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$HabitRecordsTableFilterComposer
    extends Composer<_$FoundationDatabase, $HabitRecordsTable> {
  $$HabitRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get habitId => $composableBuilder(
    column: $table.habitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduleRevisionsJson => $composableBuilder(
    column: $table.scheduleRevisionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reminderMinuteOfDay => $composableBuilder(
    column: $table.reminderMinuteOfDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HabitRecordsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $HabitRecordsTable> {
  $$HabitRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get habitId => $composableBuilder(
    column: $table.habitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduleRevisionsJson => $composableBuilder(
    column: $table.scheduleRevisionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reminderMinuteOfDay => $composableBuilder(
    column: $table.reminderMinuteOfDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HabitRecordsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $HabitRecordsTable> {
  $$HabitRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get habitId =>
      $composableBuilder(column: $table.habitId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get scheduleRevisionsJson => $composableBuilder(
    column: $table.scheduleRevisionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reminderMinuteOfDay => $composableBuilder(
    column: $table.reminderMinuteOfDay,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$HabitRecordsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $HabitRecordsTable,
          HabitRecord,
          $$HabitRecordsTableFilterComposer,
          $$HabitRecordsTableOrderingComposer,
          $$HabitRecordsTableAnnotationComposer,
          $$HabitRecordsTableCreateCompanionBuilder,
          $$HabitRecordsTableUpdateCompanionBuilder,
          (
            HabitRecord,
            BaseReferences<
              _$FoundationDatabase,
              $HabitRecordsTable,
              HabitRecord
            >,
          ),
          HabitRecord,
          PrefetchHooks Function()
        > {
  $$HabitRecordsTableTableManager(
    _$FoundationDatabase db,
    $HabitRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HabitRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HabitRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HabitRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> habitId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> scheduleRevisionsJson = const Value.absent(),
                Value<int?> reminderMinuteOfDay = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HabitRecordsCompanion(
                accountId: accountId,
                habitId: habitId,
                name: name,
                scheduleRevisionsJson: scheduleRevisionsJson,
                reminderMinuteOfDay: reminderMinuteOfDay,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String habitId,
                required String name,
                required String scheduleRevisionsJson,
                Value<int?> reminderMinuteOfDay = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HabitRecordsCompanion.insert(
                accountId: accountId,
                habitId: habitId,
                name: name,
                scheduleRevisionsJson: scheduleRevisionsJson,
                reminderMinuteOfDay: reminderMinuteOfDay,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HabitRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $HabitRecordsTable,
      HabitRecord,
      $$HabitRecordsTableFilterComposer,
      $$HabitRecordsTableOrderingComposer,
      $$HabitRecordsTableAnnotationComposer,
      $$HabitRecordsTableCreateCompanionBuilder,
      $$HabitRecordsTableUpdateCompanionBuilder,
      (
        HabitRecord,
        BaseReferences<_$FoundationDatabase, $HabitRecordsTable, HabitRecord>,
      ),
      HabitRecord,
      PrefetchHooks Function()
    >;
typedef $$HabitDayRecordsTableCreateCompanionBuilder =
    HabitDayRecordsCompanion Function({
      required String accountId,
      required String habitId,
      required String localDate,
      Value<DateTime?> completedAt,
      Value<int> dailyCount,
      required bool earnedWhileDue,
      Value<String?> earnedAgainstRevisionId,
      required int recordedUtcOffsetMinutes,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$HabitDayRecordsTableUpdateCompanionBuilder =
    HabitDayRecordsCompanion Function({
      Value<String> accountId,
      Value<String> habitId,
      Value<String> localDate,
      Value<DateTime?> completedAt,
      Value<int> dailyCount,
      Value<bool> earnedWhileDue,
      Value<String?> earnedAgainstRevisionId,
      Value<int> recordedUtcOffsetMinutes,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$HabitDayRecordsTableFilterComposer
    extends Composer<_$FoundationDatabase, $HabitDayRecordsTable> {
  $$HabitDayRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get habitId => $composableBuilder(
    column: $table.habitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localDate => $composableBuilder(
    column: $table.localDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dailyCount => $composableBuilder(
    column: $table.dailyCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get earnedWhileDue => $composableBuilder(
    column: $table.earnedWhileDue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get earnedAgainstRevisionId => $composableBuilder(
    column: $table.earnedAgainstRevisionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedUtcOffsetMinutes => $composableBuilder(
    column: $table.recordedUtcOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HabitDayRecordsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $HabitDayRecordsTable> {
  $$HabitDayRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get habitId => $composableBuilder(
    column: $table.habitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localDate => $composableBuilder(
    column: $table.localDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dailyCount => $composableBuilder(
    column: $table.dailyCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get earnedWhileDue => $composableBuilder(
    column: $table.earnedWhileDue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get earnedAgainstRevisionId => $composableBuilder(
    column: $table.earnedAgainstRevisionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedUtcOffsetMinutes => $composableBuilder(
    column: $table.recordedUtcOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HabitDayRecordsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $HabitDayRecordsTable> {
  $$HabitDayRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get habitId =>
      $composableBuilder(column: $table.habitId, builder: (column) => column);

  GeneratedColumn<String> get localDate =>
      $composableBuilder(column: $table.localDate, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dailyCount => $composableBuilder(
    column: $table.dailyCount,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get earnedWhileDue => $composableBuilder(
    column: $table.earnedWhileDue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get earnedAgainstRevisionId => $composableBuilder(
    column: $table.earnedAgainstRevisionId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recordedUtcOffsetMinutes => $composableBuilder(
    column: $table.recordedUtcOffsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$HabitDayRecordsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $HabitDayRecordsTable,
          HabitDayRecord,
          $$HabitDayRecordsTableFilterComposer,
          $$HabitDayRecordsTableOrderingComposer,
          $$HabitDayRecordsTableAnnotationComposer,
          $$HabitDayRecordsTableCreateCompanionBuilder,
          $$HabitDayRecordsTableUpdateCompanionBuilder,
          (
            HabitDayRecord,
            BaseReferences<
              _$FoundationDatabase,
              $HabitDayRecordsTable,
              HabitDayRecord
            >,
          ),
          HabitDayRecord,
          PrefetchHooks Function()
        > {
  $$HabitDayRecordsTableTableManager(
    _$FoundationDatabase db,
    $HabitDayRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HabitDayRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HabitDayRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HabitDayRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> habitId = const Value.absent(),
                Value<String> localDate = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int> dailyCount = const Value.absent(),
                Value<bool> earnedWhileDue = const Value.absent(),
                Value<String?> earnedAgainstRevisionId = const Value.absent(),
                Value<int> recordedUtcOffsetMinutes = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HabitDayRecordsCompanion(
                accountId: accountId,
                habitId: habitId,
                localDate: localDate,
                completedAt: completedAt,
                dailyCount: dailyCount,
                earnedWhileDue: earnedWhileDue,
                earnedAgainstRevisionId: earnedAgainstRevisionId,
                recordedUtcOffsetMinutes: recordedUtcOffsetMinutes,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String habitId,
                required String localDate,
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int> dailyCount = const Value.absent(),
                required bool earnedWhileDue,
                Value<String?> earnedAgainstRevisionId = const Value.absent(),
                required int recordedUtcOffsetMinutes,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => HabitDayRecordsCompanion.insert(
                accountId: accountId,
                habitId: habitId,
                localDate: localDate,
                completedAt: completedAt,
                dailyCount: dailyCount,
                earnedWhileDue: earnedWhileDue,
                earnedAgainstRevisionId: earnedAgainstRevisionId,
                recordedUtcOffsetMinutes: recordedUtcOffsetMinutes,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HabitDayRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $HabitDayRecordsTable,
      HabitDayRecord,
      $$HabitDayRecordsTableFilterComposer,
      $$HabitDayRecordsTableOrderingComposer,
      $$HabitDayRecordsTableAnnotationComposer,
      $$HabitDayRecordsTableCreateCompanionBuilder,
      $$HabitDayRecordsTableUpdateCompanionBuilder,
      (
        HabitDayRecord,
        BaseReferences<
          _$FoundationDatabase,
          $HabitDayRecordsTable,
          HabitDayRecord
        >,
      ),
      HabitDayRecord,
      PrefetchHooks Function()
    >;
typedef $$MindMapRecordsTableCreateCompanionBuilder =
    MindMapRecordsCompanion Function({
      required String accountId,
      required String mapId,
      required String title,
      Value<String?> description,
      required String centralNodeId,
      required String settingsJson,
      required String revisionId,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$MindMapRecordsTableUpdateCompanionBuilder =
    MindMapRecordsCompanion Function({
      Value<String> accountId,
      Value<String> mapId,
      Value<String> title,
      Value<String?> description,
      Value<String> centralNodeId,
      Value<String> settingsJson,
      Value<String> revisionId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$MindMapRecordsTableFilterComposer
    extends Composer<_$FoundationDatabase, $MindMapRecordsTable> {
  $$MindMapRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mapId => $composableBuilder(
    column: $table.mapId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get centralNodeId => $composableBuilder(
    column: $table.centralNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get settingsJson => $composableBuilder(
    column: $table.settingsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get revisionId => $composableBuilder(
    column: $table.revisionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MindMapRecordsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $MindMapRecordsTable> {
  $$MindMapRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mapId => $composableBuilder(
    column: $table.mapId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get centralNodeId => $composableBuilder(
    column: $table.centralNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get settingsJson => $composableBuilder(
    column: $table.settingsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get revisionId => $composableBuilder(
    column: $table.revisionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MindMapRecordsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $MindMapRecordsTable> {
  $$MindMapRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get mapId =>
      $composableBuilder(column: $table.mapId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get centralNodeId => $composableBuilder(
    column: $table.centralNodeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get settingsJson => $composableBuilder(
    column: $table.settingsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get revisionId => $composableBuilder(
    column: $table.revisionId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$MindMapRecordsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $MindMapRecordsTable,
          MindMapRecord,
          $$MindMapRecordsTableFilterComposer,
          $$MindMapRecordsTableOrderingComposer,
          $$MindMapRecordsTableAnnotationComposer,
          $$MindMapRecordsTableCreateCompanionBuilder,
          $$MindMapRecordsTableUpdateCompanionBuilder,
          (
            MindMapRecord,
            BaseReferences<
              _$FoundationDatabase,
              $MindMapRecordsTable,
              MindMapRecord
            >,
          ),
          MindMapRecord,
          PrefetchHooks Function()
        > {
  $$MindMapRecordsTableTableManager(
    _$FoundationDatabase db,
    $MindMapRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MindMapRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MindMapRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MindMapRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> mapId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> centralNodeId = const Value.absent(),
                Value<String> settingsJson = const Value.absent(),
                Value<String> revisionId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MindMapRecordsCompanion(
                accountId: accountId,
                mapId: mapId,
                title: title,
                description: description,
                centralNodeId: centralNodeId,
                settingsJson: settingsJson,
                revisionId: revisionId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String mapId,
                required String title,
                Value<String?> description = const Value.absent(),
                required String centralNodeId,
                required String settingsJson,
                required String revisionId,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MindMapRecordsCompanion.insert(
                accountId: accountId,
                mapId: mapId,
                title: title,
                description: description,
                centralNodeId: centralNodeId,
                settingsJson: settingsJson,
                revisionId: revisionId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MindMapRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $MindMapRecordsTable,
      MindMapRecord,
      $$MindMapRecordsTableFilterComposer,
      $$MindMapRecordsTableOrderingComposer,
      $$MindMapRecordsTableAnnotationComposer,
      $$MindMapRecordsTableCreateCompanionBuilder,
      $$MindMapRecordsTableUpdateCompanionBuilder,
      (
        MindMapRecord,
        BaseReferences<
          _$FoundationDatabase,
          $MindMapRecordsTable,
          MindMapRecord
        >,
      ),
      MindMapRecord,
      PrefetchHooks Function()
    >;
typedef $$MindMapNodeRecordsTableCreateCompanionBuilder =
    MindMapNodeRecordsCompanion Function({
      required String accountId,
      required String mapId,
      required String nodeId,
      required String kind,
      required String title,
      Value<String?> description,
      required double x,
      required double y,
      required String status,
      Value<DateTime?> statusChangedAt,
      required String priority,
      required String appearanceJson,
      Value<String?> taskId,
      Value<String?> stepId,
      required String revisionId,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$MindMapNodeRecordsTableUpdateCompanionBuilder =
    MindMapNodeRecordsCompanion Function({
      Value<String> accountId,
      Value<String> mapId,
      Value<String> nodeId,
      Value<String> kind,
      Value<String> title,
      Value<String?> description,
      Value<double> x,
      Value<double> y,
      Value<String> status,
      Value<DateTime?> statusChangedAt,
      Value<String> priority,
      Value<String> appearanceJson,
      Value<String?> taskId,
      Value<String?> stepId,
      Value<String> revisionId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$MindMapNodeRecordsTableFilterComposer
    extends Composer<_$FoundationDatabase, $MindMapNodeRecordsTable> {
  $$MindMapNodeRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mapId => $composableBuilder(
    column: $table.mapId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get statusChangedAt => $composableBuilder(
    column: $table.statusChangedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appearanceJson => $composableBuilder(
    column: $table.appearanceJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stepId => $composableBuilder(
    column: $table.stepId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get revisionId => $composableBuilder(
    column: $table.revisionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MindMapNodeRecordsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $MindMapNodeRecordsTable> {
  $$MindMapNodeRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mapId => $composableBuilder(
    column: $table.mapId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nodeId => $composableBuilder(
    column: $table.nodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get statusChangedAt => $composableBuilder(
    column: $table.statusChangedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appearanceJson => $composableBuilder(
    column: $table.appearanceJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stepId => $composableBuilder(
    column: $table.stepId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get revisionId => $composableBuilder(
    column: $table.revisionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MindMapNodeRecordsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $MindMapNodeRecordsTable> {
  $$MindMapNodeRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get mapId =>
      $composableBuilder(column: $table.mapId, builder: (column) => column);

  GeneratedColumn<String> get nodeId =>
      $composableBuilder(column: $table.nodeId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<double> get x =>
      $composableBuilder(column: $table.x, builder: (column) => column);

  GeneratedColumn<double> get y =>
      $composableBuilder(column: $table.y, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get statusChangedAt => $composableBuilder(
    column: $table.statusChangedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<String> get appearanceJson => $composableBuilder(
    column: $table.appearanceJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get stepId =>
      $composableBuilder(column: $table.stepId, builder: (column) => column);

  GeneratedColumn<String> get revisionId => $composableBuilder(
    column: $table.revisionId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$MindMapNodeRecordsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $MindMapNodeRecordsTable,
          MindMapNodeRecord,
          $$MindMapNodeRecordsTableFilterComposer,
          $$MindMapNodeRecordsTableOrderingComposer,
          $$MindMapNodeRecordsTableAnnotationComposer,
          $$MindMapNodeRecordsTableCreateCompanionBuilder,
          $$MindMapNodeRecordsTableUpdateCompanionBuilder,
          (
            MindMapNodeRecord,
            BaseReferences<
              _$FoundationDatabase,
              $MindMapNodeRecordsTable,
              MindMapNodeRecord
            >,
          ),
          MindMapNodeRecord,
          PrefetchHooks Function()
        > {
  $$MindMapNodeRecordsTableTableManager(
    _$FoundationDatabase db,
    $MindMapNodeRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MindMapNodeRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MindMapNodeRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MindMapNodeRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> mapId = const Value.absent(),
                Value<String> nodeId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<double> x = const Value.absent(),
                Value<double> y = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> statusChangedAt = const Value.absent(),
                Value<String> priority = const Value.absent(),
                Value<String> appearanceJson = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                Value<String?> stepId = const Value.absent(),
                Value<String> revisionId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MindMapNodeRecordsCompanion(
                accountId: accountId,
                mapId: mapId,
                nodeId: nodeId,
                kind: kind,
                title: title,
                description: description,
                x: x,
                y: y,
                status: status,
                statusChangedAt: statusChangedAt,
                priority: priority,
                appearanceJson: appearanceJson,
                taskId: taskId,
                stepId: stepId,
                revisionId: revisionId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String mapId,
                required String nodeId,
                required String kind,
                required String title,
                Value<String?> description = const Value.absent(),
                required double x,
                required double y,
                required String status,
                Value<DateTime?> statusChangedAt = const Value.absent(),
                required String priority,
                required String appearanceJson,
                Value<String?> taskId = const Value.absent(),
                Value<String?> stepId = const Value.absent(),
                required String revisionId,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MindMapNodeRecordsCompanion.insert(
                accountId: accountId,
                mapId: mapId,
                nodeId: nodeId,
                kind: kind,
                title: title,
                description: description,
                x: x,
                y: y,
                status: status,
                statusChangedAt: statusChangedAt,
                priority: priority,
                appearanceJson: appearanceJson,
                taskId: taskId,
                stepId: stepId,
                revisionId: revisionId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MindMapNodeRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $MindMapNodeRecordsTable,
      MindMapNodeRecord,
      $$MindMapNodeRecordsTableFilterComposer,
      $$MindMapNodeRecordsTableOrderingComposer,
      $$MindMapNodeRecordsTableAnnotationComposer,
      $$MindMapNodeRecordsTableCreateCompanionBuilder,
      $$MindMapNodeRecordsTableUpdateCompanionBuilder,
      (
        MindMapNodeRecord,
        BaseReferences<
          _$FoundationDatabase,
          $MindMapNodeRecordsTable,
          MindMapNodeRecord
        >,
      ),
      MindMapNodeRecord,
      PrefetchHooks Function()
    >;
typedef $$MindMapParentSlotsTableCreateCompanionBuilder =
    MindMapParentSlotsCompanion Function({
      required String accountId,
      required String mapId,
      required String childNodeId,
      required String parentNodeId,
      required String appearanceJson,
      required String revisionId,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$MindMapParentSlotsTableUpdateCompanionBuilder =
    MindMapParentSlotsCompanion Function({
      Value<String> accountId,
      Value<String> mapId,
      Value<String> childNodeId,
      Value<String> parentNodeId,
      Value<String> appearanceJson,
      Value<String> revisionId,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$MindMapParentSlotsTableFilterComposer
    extends Composer<_$FoundationDatabase, $MindMapParentSlotsTable> {
  $$MindMapParentSlotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mapId => $composableBuilder(
    column: $table.mapId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get childNodeId => $composableBuilder(
    column: $table.childNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentNodeId => $composableBuilder(
    column: $table.parentNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appearanceJson => $composableBuilder(
    column: $table.appearanceJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get revisionId => $composableBuilder(
    column: $table.revisionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MindMapParentSlotsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $MindMapParentSlotsTable> {
  $$MindMapParentSlotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mapId => $composableBuilder(
    column: $table.mapId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get childNodeId => $composableBuilder(
    column: $table.childNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentNodeId => $composableBuilder(
    column: $table.parentNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appearanceJson => $composableBuilder(
    column: $table.appearanceJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get revisionId => $composableBuilder(
    column: $table.revisionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MindMapParentSlotsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $MindMapParentSlotsTable> {
  $$MindMapParentSlotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get mapId =>
      $composableBuilder(column: $table.mapId, builder: (column) => column);

  GeneratedColumn<String> get childNodeId => $composableBuilder(
    column: $table.childNodeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get parentNodeId => $composableBuilder(
    column: $table.parentNodeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get appearanceJson => $composableBuilder(
    column: $table.appearanceJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get revisionId => $composableBuilder(
    column: $table.revisionId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$MindMapParentSlotsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $MindMapParentSlotsTable,
          MindMapParentSlot,
          $$MindMapParentSlotsTableFilterComposer,
          $$MindMapParentSlotsTableOrderingComposer,
          $$MindMapParentSlotsTableAnnotationComposer,
          $$MindMapParentSlotsTableCreateCompanionBuilder,
          $$MindMapParentSlotsTableUpdateCompanionBuilder,
          (
            MindMapParentSlot,
            BaseReferences<
              _$FoundationDatabase,
              $MindMapParentSlotsTable,
              MindMapParentSlot
            >,
          ),
          MindMapParentSlot,
          PrefetchHooks Function()
        > {
  $$MindMapParentSlotsTableTableManager(
    _$FoundationDatabase db,
    $MindMapParentSlotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MindMapParentSlotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MindMapParentSlotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MindMapParentSlotsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> mapId = const Value.absent(),
                Value<String> childNodeId = const Value.absent(),
                Value<String> parentNodeId = const Value.absent(),
                Value<String> appearanceJson = const Value.absent(),
                Value<String> revisionId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MindMapParentSlotsCompanion(
                accountId: accountId,
                mapId: mapId,
                childNodeId: childNodeId,
                parentNodeId: parentNodeId,
                appearanceJson: appearanceJson,
                revisionId: revisionId,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String mapId,
                required String childNodeId,
                required String parentNodeId,
                required String appearanceJson,
                required String revisionId,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MindMapParentSlotsCompanion.insert(
                accountId: accountId,
                mapId: mapId,
                childNodeId: childNodeId,
                parentNodeId: parentNodeId,
                appearanceJson: appearanceJson,
                revisionId: revisionId,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MindMapParentSlotsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $MindMapParentSlotsTable,
      MindMapParentSlot,
      $$MindMapParentSlotsTableFilterComposer,
      $$MindMapParentSlotsTableOrderingComposer,
      $$MindMapParentSlotsTableAnnotationComposer,
      $$MindMapParentSlotsTableCreateCompanionBuilder,
      $$MindMapParentSlotsTableUpdateCompanionBuilder,
      (
        MindMapParentSlot,
        BaseReferences<
          _$FoundationDatabase,
          $MindMapParentSlotsTable,
          MindMapParentSlot
        >,
      ),
      MindMapParentSlot,
      PrefetchHooks Function()
    >;
typedef $$MindMapSideLinksTableCreateCompanionBuilder =
    MindMapSideLinksCompanion Function({
      required String accountId,
      required String mapId,
      required String firstNodeId,
      required String secondNodeId,
      required String appearanceJson,
      required String revisionId,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$MindMapSideLinksTableUpdateCompanionBuilder =
    MindMapSideLinksCompanion Function({
      Value<String> accountId,
      Value<String> mapId,
      Value<String> firstNodeId,
      Value<String> secondNodeId,
      Value<String> appearanceJson,
      Value<String> revisionId,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$MindMapSideLinksTableFilterComposer
    extends Composer<_$FoundationDatabase, $MindMapSideLinksTable> {
  $$MindMapSideLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mapId => $composableBuilder(
    column: $table.mapId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get firstNodeId => $composableBuilder(
    column: $table.firstNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get secondNodeId => $composableBuilder(
    column: $table.secondNodeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appearanceJson => $composableBuilder(
    column: $table.appearanceJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get revisionId => $composableBuilder(
    column: $table.revisionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MindMapSideLinksTableOrderingComposer
    extends Composer<_$FoundationDatabase, $MindMapSideLinksTable> {
  $$MindMapSideLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mapId => $composableBuilder(
    column: $table.mapId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get firstNodeId => $composableBuilder(
    column: $table.firstNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get secondNodeId => $composableBuilder(
    column: $table.secondNodeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appearanceJson => $composableBuilder(
    column: $table.appearanceJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get revisionId => $composableBuilder(
    column: $table.revisionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MindMapSideLinksTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $MindMapSideLinksTable> {
  $$MindMapSideLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get mapId =>
      $composableBuilder(column: $table.mapId, builder: (column) => column);

  GeneratedColumn<String> get firstNodeId => $composableBuilder(
    column: $table.firstNodeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get secondNodeId => $composableBuilder(
    column: $table.secondNodeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get appearanceJson => $composableBuilder(
    column: $table.appearanceJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get revisionId => $composableBuilder(
    column: $table.revisionId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$MindMapSideLinksTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $MindMapSideLinksTable,
          MindMapSideLink,
          $$MindMapSideLinksTableFilterComposer,
          $$MindMapSideLinksTableOrderingComposer,
          $$MindMapSideLinksTableAnnotationComposer,
          $$MindMapSideLinksTableCreateCompanionBuilder,
          $$MindMapSideLinksTableUpdateCompanionBuilder,
          (
            MindMapSideLink,
            BaseReferences<
              _$FoundationDatabase,
              $MindMapSideLinksTable,
              MindMapSideLink
            >,
          ),
          MindMapSideLink,
          PrefetchHooks Function()
        > {
  $$MindMapSideLinksTableTableManager(
    _$FoundationDatabase db,
    $MindMapSideLinksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MindMapSideLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MindMapSideLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MindMapSideLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> mapId = const Value.absent(),
                Value<String> firstNodeId = const Value.absent(),
                Value<String> secondNodeId = const Value.absent(),
                Value<String> appearanceJson = const Value.absent(),
                Value<String> revisionId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MindMapSideLinksCompanion(
                accountId: accountId,
                mapId: mapId,
                firstNodeId: firstNodeId,
                secondNodeId: secondNodeId,
                appearanceJson: appearanceJson,
                revisionId: revisionId,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String mapId,
                required String firstNodeId,
                required String secondNodeId,
                required String appearanceJson,
                required String revisionId,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MindMapSideLinksCompanion.insert(
                accountId: accountId,
                mapId: mapId,
                firstNodeId: firstNodeId,
                secondNodeId: secondNodeId,
                appearanceJson: appearanceJson,
                revisionId: revisionId,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MindMapSideLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $MindMapSideLinksTable,
      MindMapSideLink,
      $$MindMapSideLinksTableFilterComposer,
      $$MindMapSideLinksTableOrderingComposer,
      $$MindMapSideLinksTableAnnotationComposer,
      $$MindMapSideLinksTableCreateCompanionBuilder,
      $$MindMapSideLinksTableUpdateCompanionBuilder,
      (
        MindMapSideLink,
        BaseReferences<
          _$FoundationDatabase,
          $MindMapSideLinksTable,
          MindMapSideLink
        >,
      ),
      MindMapSideLink,
      PrefetchHooks Function()
    >;
typedef $$PrayerDevicePreferencesTableCreateCompanionBuilder =
    PrayerDevicePreferencesCompanion Function({
      required String accountId,
      required String provider,
      required String providerCityId,
      required String cityName,
      required String countryCode,
      required String countryName,
      Value<String?> adminName,
      required double latitude,
      required double longitude,
      required String timeZoneId,
      required String calculationMethod,
      required int revision,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$PrayerDevicePreferencesTableUpdateCompanionBuilder =
    PrayerDevicePreferencesCompanion Function({
      Value<String> accountId,
      Value<String> provider,
      Value<String> providerCityId,
      Value<String> cityName,
      Value<String> countryCode,
      Value<String> countryName,
      Value<String?> adminName,
      Value<double> latitude,
      Value<double> longitude,
      Value<String> timeZoneId,
      Value<String> calculationMethod,
      Value<int> revision,
      Value<String> updatedAt,
      Value<int> rowid,
    });

class $$PrayerDevicePreferencesTableFilterComposer
    extends Composer<_$FoundationDatabase, $PrayerDevicePreferencesTable> {
  $$PrayerDevicePreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get providerCityId => $composableBuilder(
    column: $table.providerCityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cityName => $composableBuilder(
    column: $table.cityName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get countryName => $composableBuilder(
    column: $table.countryName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get adminName => $composableBuilder(
    column: $table.adminName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timeZoneId => $composableBuilder(
    column: $table.timeZoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get calculationMethod => $composableBuilder(
    column: $table.calculationMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PrayerDevicePreferencesTableOrderingComposer
    extends Composer<_$FoundationDatabase, $PrayerDevicePreferencesTable> {
  $$PrayerDevicePreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get provider => $composableBuilder(
    column: $table.provider,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get providerCityId => $composableBuilder(
    column: $table.providerCityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cityName => $composableBuilder(
    column: $table.cityName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get countryName => $composableBuilder(
    column: $table.countryName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get adminName => $composableBuilder(
    column: $table.adminName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timeZoneId => $composableBuilder(
    column: $table.timeZoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get calculationMethod => $composableBuilder(
    column: $table.calculationMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PrayerDevicePreferencesTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $PrayerDevicePreferencesTable> {
  $$PrayerDevicePreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get provider =>
      $composableBuilder(column: $table.provider, builder: (column) => column);

  GeneratedColumn<String> get providerCityId => $composableBuilder(
    column: $table.providerCityId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cityName =>
      $composableBuilder(column: $table.cityName, builder: (column) => column);

  GeneratedColumn<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get countryName => $composableBuilder(
    column: $table.countryName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get adminName =>
      $composableBuilder(column: $table.adminName, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get timeZoneId => $composableBuilder(
    column: $table.timeZoneId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get calculationMethod => $composableBuilder(
    column: $table.calculationMethod,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PrayerDevicePreferencesTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $PrayerDevicePreferencesTable,
          PrayerDevicePreference,
          $$PrayerDevicePreferencesTableFilterComposer,
          $$PrayerDevicePreferencesTableOrderingComposer,
          $$PrayerDevicePreferencesTableAnnotationComposer,
          $$PrayerDevicePreferencesTableCreateCompanionBuilder,
          $$PrayerDevicePreferencesTableUpdateCompanionBuilder,
          (
            PrayerDevicePreference,
            BaseReferences<
              _$FoundationDatabase,
              $PrayerDevicePreferencesTable,
              PrayerDevicePreference
            >,
          ),
          PrayerDevicePreference,
          PrefetchHooks Function()
        > {
  $$PrayerDevicePreferencesTableTableManager(
    _$FoundationDatabase db,
    $PrayerDevicePreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PrayerDevicePreferencesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$PrayerDevicePreferencesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PrayerDevicePreferencesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> provider = const Value.absent(),
                Value<String> providerCityId = const Value.absent(),
                Value<String> cityName = const Value.absent(),
                Value<String> countryCode = const Value.absent(),
                Value<String> countryName = const Value.absent(),
                Value<String?> adminName = const Value.absent(),
                Value<double> latitude = const Value.absent(),
                Value<double> longitude = const Value.absent(),
                Value<String> timeZoneId = const Value.absent(),
                Value<String> calculationMethod = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PrayerDevicePreferencesCompanion(
                accountId: accountId,
                provider: provider,
                providerCityId: providerCityId,
                cityName: cityName,
                countryCode: countryCode,
                countryName: countryName,
                adminName: adminName,
                latitude: latitude,
                longitude: longitude,
                timeZoneId: timeZoneId,
                calculationMethod: calculationMethod,
                revision: revision,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String provider,
                required String providerCityId,
                required String cityName,
                required String countryCode,
                required String countryName,
                Value<String?> adminName = const Value.absent(),
                required double latitude,
                required double longitude,
                required String timeZoneId,
                required String calculationMethod,
                required int revision,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => PrayerDevicePreferencesCompanion.insert(
                accountId: accountId,
                provider: provider,
                providerCityId: providerCityId,
                cityName: cityName,
                countryCode: countryCode,
                countryName: countryName,
                adminName: adminName,
                latitude: latitude,
                longitude: longitude,
                timeZoneId: timeZoneId,
                calculationMethod: calculationMethod,
                revision: revision,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PrayerDevicePreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $PrayerDevicePreferencesTable,
      PrayerDevicePreference,
      $$PrayerDevicePreferencesTableFilterComposer,
      $$PrayerDevicePreferencesTableOrderingComposer,
      $$PrayerDevicePreferencesTableAnnotationComposer,
      $$PrayerDevicePreferencesTableCreateCompanionBuilder,
      $$PrayerDevicePreferencesTableUpdateCompanionBuilder,
      (
        PrayerDevicePreference,
        BaseReferences<
          _$FoundationDatabase,
          $PrayerDevicePreferencesTable,
          PrayerDevicePreference
        >,
      ),
      PrayerDevicePreference,
      PrefetchHooks Function()
    >;
typedef $$PrayerReportsTableCreateCompanionBuilder =
    PrayerReportsCompanion Function({
      required String accountId,
      required String localDate,
      required String prayerName,
      required String reportId,
      required String status,
      Value<String?> reportedCompletionAt,
      required String recordedZoneId,
      required int recordedOffsetMinutes,
      required String createdAt,
      required String updatedAt,
      Value<String?> lastAcknowledgedUpdatedAt,
      Value<String?> canonicalRewardConfirmedAt,
      Value<int> rowid,
    });
typedef $$PrayerReportsTableUpdateCompanionBuilder =
    PrayerReportsCompanion Function({
      Value<String> accountId,
      Value<String> localDate,
      Value<String> prayerName,
      Value<String> reportId,
      Value<String> status,
      Value<String?> reportedCompletionAt,
      Value<String> recordedZoneId,
      Value<int> recordedOffsetMinutes,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<String?> lastAcknowledgedUpdatedAt,
      Value<String?> canonicalRewardConfirmedAt,
      Value<int> rowid,
    });

class $$PrayerReportsTableFilterComposer
    extends Composer<_$FoundationDatabase, $PrayerReportsTable> {
  $$PrayerReportsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localDate => $composableBuilder(
    column: $table.localDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reportId => $composableBuilder(
    column: $table.reportId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reportedCompletionAt => $composableBuilder(
    column: $table.reportedCompletionAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordedZoneId => $composableBuilder(
    column: $table.recordedZoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedOffsetMinutes => $composableBuilder(
    column: $table.recordedOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get canonicalRewardConfirmedAt => $composableBuilder(
    column: $table.canonicalRewardConfirmedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PrayerReportsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $PrayerReportsTable> {
  $$PrayerReportsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localDate => $composableBuilder(
    column: $table.localDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reportId => $composableBuilder(
    column: $table.reportId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reportedCompletionAt => $composableBuilder(
    column: $table.reportedCompletionAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordedZoneId => $composableBuilder(
    column: $table.recordedZoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedOffsetMinutes => $composableBuilder(
    column: $table.recordedOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get canonicalRewardConfirmedAt => $composableBuilder(
    column: $table.canonicalRewardConfirmedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PrayerReportsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $PrayerReportsTable> {
  $$PrayerReportsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get localDate =>
      $composableBuilder(column: $table.localDate, builder: (column) => column);

  GeneratedColumn<String> get prayerName => $composableBuilder(
    column: $table.prayerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reportId =>
      $composableBuilder(column: $table.reportId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get reportedCompletionAt => $composableBuilder(
    column: $table.reportedCompletionAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recordedZoneId => $composableBuilder(
    column: $table.recordedZoneId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recordedOffsetMinutes => $composableBuilder(
    column: $table.recordedOffsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get canonicalRewardConfirmedAt => $composableBuilder(
    column: $table.canonicalRewardConfirmedAt,
    builder: (column) => column,
  );
}

class $$PrayerReportsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $PrayerReportsTable,
          PrayerReport,
          $$PrayerReportsTableFilterComposer,
          $$PrayerReportsTableOrderingComposer,
          $$PrayerReportsTableAnnotationComposer,
          $$PrayerReportsTableCreateCompanionBuilder,
          $$PrayerReportsTableUpdateCompanionBuilder,
          (
            PrayerReport,
            BaseReferences<
              _$FoundationDatabase,
              $PrayerReportsTable,
              PrayerReport
            >,
          ),
          PrayerReport,
          PrefetchHooks Function()
        > {
  $$PrayerReportsTableTableManager(
    _$FoundationDatabase db,
    $PrayerReportsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PrayerReportsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PrayerReportsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PrayerReportsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> localDate = const Value.absent(),
                Value<String> prayerName = const Value.absent(),
                Value<String> reportId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> reportedCompletionAt = const Value.absent(),
                Value<String> recordedZoneId = const Value.absent(),
                Value<int> recordedOffsetMinutes = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
                Value<String?> canonicalRewardConfirmedAt =
                    const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PrayerReportsCompanion(
                accountId: accountId,
                localDate: localDate,
                prayerName: prayerName,
                reportId: reportId,
                status: status,
                reportedCompletionAt: reportedCompletionAt,
                recordedZoneId: recordedZoneId,
                recordedOffsetMinutes: recordedOffsetMinutes,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt,
                canonicalRewardConfirmedAt: canonicalRewardConfirmedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String localDate,
                required String prayerName,
                required String reportId,
                required String status,
                Value<String?> reportedCompletionAt = const Value.absent(),
                required String recordedZoneId,
                required int recordedOffsetMinutes,
                required String createdAt,
                required String updatedAt,
                Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
                Value<String?> canonicalRewardConfirmedAt =
                    const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PrayerReportsCompanion.insert(
                accountId: accountId,
                localDate: localDate,
                prayerName: prayerName,
                reportId: reportId,
                status: status,
                reportedCompletionAt: reportedCompletionAt,
                recordedZoneId: recordedZoneId,
                recordedOffsetMinutes: recordedOffsetMinutes,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt,
                canonicalRewardConfirmedAt: canonicalRewardConfirmedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PrayerReportsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $PrayerReportsTable,
      PrayerReport,
      $$PrayerReportsTableFilterComposer,
      $$PrayerReportsTableOrderingComposer,
      $$PrayerReportsTableAnnotationComposer,
      $$PrayerReportsTableCreateCompanionBuilder,
      $$PrayerReportsTableUpdateCompanionBuilder,
      (
        PrayerReport,
        BaseReferences<_$FoundationDatabase, $PrayerReportsTable, PrayerReport>,
      ),
      PrayerReport,
      PrefetchHooks Function()
    >;
typedef $$AdhkarItemCountsTableCreateCompanionBuilder =
    AdhkarItemCountsCompanion Function({
      required String accountId,
      required String adhkarDay,
      required String itemId,
      required String recordId,
      required int catalogVersion,
      required String list,
      required int count,
      required String createdAt,
      required String updatedAt,
      Value<String?> lastAcknowledgedUpdatedAt,
      Value<int> rowid,
    });
typedef $$AdhkarItemCountsTableUpdateCompanionBuilder =
    AdhkarItemCountsCompanion Function({
      Value<String> accountId,
      Value<String> adhkarDay,
      Value<String> itemId,
      Value<String> recordId,
      Value<int> catalogVersion,
      Value<String> list,
      Value<int> count,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<String?> lastAcknowledgedUpdatedAt,
      Value<int> rowid,
    });

class $$AdhkarItemCountsTableFilterComposer
    extends Composer<_$FoundationDatabase, $AdhkarItemCountsTable> {
  $$AdhkarItemCountsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get adhkarDay => $composableBuilder(
    column: $table.adhkarDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get catalogVersion => $composableBuilder(
    column: $table.catalogVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get list => $composableBuilder(
    column: $table.list,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AdhkarItemCountsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $AdhkarItemCountsTable> {
  $$AdhkarItemCountsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get adhkarDay => $composableBuilder(
    column: $table.adhkarDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get catalogVersion => $composableBuilder(
    column: $table.catalogVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get list => $composableBuilder(
    column: $table.list,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AdhkarItemCountsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $AdhkarItemCountsTable> {
  $$AdhkarItemCountsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get adhkarDay =>
      $composableBuilder(column: $table.adhkarDay, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumn<int> get catalogVersion => $composableBuilder(
    column: $table.catalogVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get list =>
      $composableBuilder(column: $table.list, builder: (column) => column);

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => column,
  );
}

class $$AdhkarItemCountsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $AdhkarItemCountsTable,
          AdhkarItemCount,
          $$AdhkarItemCountsTableFilterComposer,
          $$AdhkarItemCountsTableOrderingComposer,
          $$AdhkarItemCountsTableAnnotationComposer,
          $$AdhkarItemCountsTableCreateCompanionBuilder,
          $$AdhkarItemCountsTableUpdateCompanionBuilder,
          (
            AdhkarItemCount,
            BaseReferences<
              _$FoundationDatabase,
              $AdhkarItemCountsTable,
              AdhkarItemCount
            >,
          ),
          AdhkarItemCount,
          PrefetchHooks Function()
        > {
  $$AdhkarItemCountsTableTableManager(
    _$FoundationDatabase db,
    $AdhkarItemCountsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AdhkarItemCountsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AdhkarItemCountsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AdhkarItemCountsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> adhkarDay = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String> recordId = const Value.absent(),
                Value<int> catalogVersion = const Value.absent(),
                Value<String> list = const Value.absent(),
                Value<int> count = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AdhkarItemCountsCompanion(
                accountId: accountId,
                adhkarDay: adhkarDay,
                itemId: itemId,
                recordId: recordId,
                catalogVersion: catalogVersion,
                list: list,
                count: count,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String adhkarDay,
                required String itemId,
                required String recordId,
                required int catalogVersion,
                required String list,
                required int count,
                required String createdAt,
                required String updatedAt,
                Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AdhkarItemCountsCompanion.insert(
                accountId: accountId,
                adhkarDay: adhkarDay,
                itemId: itemId,
                recordId: recordId,
                catalogVersion: catalogVersion,
                list: list,
                count: count,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AdhkarItemCountsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $AdhkarItemCountsTable,
      AdhkarItemCount,
      $$AdhkarItemCountsTableFilterComposer,
      $$AdhkarItemCountsTableOrderingComposer,
      $$AdhkarItemCountsTableAnnotationComposer,
      $$AdhkarItemCountsTableCreateCompanionBuilder,
      $$AdhkarItemCountsTableUpdateCompanionBuilder,
      (
        AdhkarItemCount,
        BaseReferences<
          _$FoundationDatabase,
          $AdhkarItemCountsTable,
          AdhkarItemCount
        >,
      ),
      AdhkarItemCount,
      PrefetchHooks Function()
    >;
typedef $$QiyamNightsTableCreateCompanionBuilder =
    QiyamNightsCompanion Function({
      required String accountId,
      required String nightDate,
      required String recordId,
      required bool performed,
      Value<int?> rakahs,
      required bool witr,
      Value<String?> startTime,
      Value<String?> endTime,
      Value<String?> note,
      required String recordedZoneId,
      required int recordedOffsetMinutes,
      required String createdAt,
      required String updatedAt,
      Value<String?> lastAcknowledgedUpdatedAt,
      Value<int> rowid,
    });
typedef $$QiyamNightsTableUpdateCompanionBuilder =
    QiyamNightsCompanion Function({
      Value<String> accountId,
      Value<String> nightDate,
      Value<String> recordId,
      Value<bool> performed,
      Value<int?> rakahs,
      Value<bool> witr,
      Value<String?> startTime,
      Value<String?> endTime,
      Value<String?> note,
      Value<String> recordedZoneId,
      Value<int> recordedOffsetMinutes,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<String?> lastAcknowledgedUpdatedAt,
      Value<int> rowid,
    });

class $$QiyamNightsTableFilterComposer
    extends Composer<_$FoundationDatabase, $QiyamNightsTable> {
  $$QiyamNightsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nightDate => $composableBuilder(
    column: $table.nightDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get performed => $composableBuilder(
    column: $table.performed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rakahs => $composableBuilder(
    column: $table.rakahs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get witr => $composableBuilder(
    column: $table.witr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endTime => $composableBuilder(
    column: $table.endTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordedZoneId => $composableBuilder(
    column: $table.recordedZoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedOffsetMinutes => $composableBuilder(
    column: $table.recordedOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QiyamNightsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $QiyamNightsTable> {
  $$QiyamNightsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nightDate => $composableBuilder(
    column: $table.nightDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get performed => $composableBuilder(
    column: $table.performed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rakahs => $composableBuilder(
    column: $table.rakahs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get witr => $composableBuilder(
    column: $table.witr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endTime => $composableBuilder(
    column: $table.endTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordedZoneId => $composableBuilder(
    column: $table.recordedZoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedOffsetMinutes => $composableBuilder(
    column: $table.recordedOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QiyamNightsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $QiyamNightsTable> {
  $$QiyamNightsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get nightDate =>
      $composableBuilder(column: $table.nightDate, builder: (column) => column);

  GeneratedColumn<String> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumn<bool> get performed =>
      $composableBuilder(column: $table.performed, builder: (column) => column);

  GeneratedColumn<int> get rakahs =>
      $composableBuilder(column: $table.rakahs, builder: (column) => column);

  GeneratedColumn<bool> get witr =>
      $composableBuilder(column: $table.witr, builder: (column) => column);

  GeneratedColumn<String> get startTime =>
      $composableBuilder(column: $table.startTime, builder: (column) => column);

  GeneratedColumn<String> get endTime =>
      $composableBuilder(column: $table.endTime, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get recordedZoneId => $composableBuilder(
    column: $table.recordedZoneId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recordedOffsetMinutes => $composableBuilder(
    column: $table.recordedOffsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => column,
  );
}

class $$QiyamNightsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $QiyamNightsTable,
          QiyamNight,
          $$QiyamNightsTableFilterComposer,
          $$QiyamNightsTableOrderingComposer,
          $$QiyamNightsTableAnnotationComposer,
          $$QiyamNightsTableCreateCompanionBuilder,
          $$QiyamNightsTableUpdateCompanionBuilder,
          (
            QiyamNight,
            BaseReferences<_$FoundationDatabase, $QiyamNightsTable, QiyamNight>,
          ),
          QiyamNight,
          PrefetchHooks Function()
        > {
  $$QiyamNightsTableTableManager(
    _$FoundationDatabase db,
    $QiyamNightsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QiyamNightsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QiyamNightsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QiyamNightsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> nightDate = const Value.absent(),
                Value<String> recordId = const Value.absent(),
                Value<bool> performed = const Value.absent(),
                Value<int?> rakahs = const Value.absent(),
                Value<bool> witr = const Value.absent(),
                Value<String?> startTime = const Value.absent(),
                Value<String?> endTime = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> recordedZoneId = const Value.absent(),
                Value<int> recordedOffsetMinutes = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QiyamNightsCompanion(
                accountId: accountId,
                nightDate: nightDate,
                recordId: recordId,
                performed: performed,
                rakahs: rakahs,
                witr: witr,
                startTime: startTime,
                endTime: endTime,
                note: note,
                recordedZoneId: recordedZoneId,
                recordedOffsetMinutes: recordedOffsetMinutes,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String nightDate,
                required String recordId,
                required bool performed,
                Value<int?> rakahs = const Value.absent(),
                required bool witr,
                Value<String?> startTime = const Value.absent(),
                Value<String?> endTime = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required String recordedZoneId,
                required int recordedOffsetMinutes,
                required String createdAt,
                required String updatedAt,
                Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QiyamNightsCompanion.insert(
                accountId: accountId,
                nightDate: nightDate,
                recordId: recordId,
                performed: performed,
                rakahs: rakahs,
                witr: witr,
                startTime: startTime,
                endTime: endTime,
                note: note,
                recordedZoneId: recordedZoneId,
                recordedOffsetMinutes: recordedOffsetMinutes,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QiyamNightsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $QiyamNightsTable,
      QiyamNight,
      $$QiyamNightsTableFilterComposer,
      $$QiyamNightsTableOrderingComposer,
      $$QiyamNightsTableAnnotationComposer,
      $$QiyamNightsTableCreateCompanionBuilder,
      $$QiyamNightsTableUpdateCompanionBuilder,
      (
        QiyamNight,
        BaseReferences<_$FoundationDatabase, $QiyamNightsTable, QiyamNight>,
      ),
      QiyamNight,
      PrefetchHooks Function()
    >;
typedef $$MyAdhkarItemsTableCreateCompanionBuilder =
    MyAdhkarItemsCompanion Function({
      required String accountId,
      required String itemId,
      required String content,
      Value<String?> source,
      required String createdAt,
      required String updatedAt,
      Value<String?> lastAcknowledgedUpdatedAt,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $$MyAdhkarItemsTableUpdateCompanionBuilder =
    MyAdhkarItemsCompanion Function({
      Value<String> accountId,
      Value<String> itemId,
      Value<String> content,
      Value<String?> source,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<String?> lastAcknowledgedUpdatedAt,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $$MyAdhkarItemsTableFilterComposer
    extends Composer<_$FoundationDatabase, $MyAdhkarItemsTable> {
  $$MyAdhkarItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MyAdhkarItemsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $MyAdhkarItemsTable> {
  $$MyAdhkarItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MyAdhkarItemsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $MyAdhkarItemsTable> {
  $$MyAdhkarItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$MyAdhkarItemsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $MyAdhkarItemsTable,
          MyAdhkarItem,
          $$MyAdhkarItemsTableFilterComposer,
          $$MyAdhkarItemsTableOrderingComposer,
          $$MyAdhkarItemsTableAnnotationComposer,
          $$MyAdhkarItemsTableCreateCompanionBuilder,
          $$MyAdhkarItemsTableUpdateCompanionBuilder,
          (
            MyAdhkarItem,
            BaseReferences<
              _$FoundationDatabase,
              $MyAdhkarItemsTable,
              MyAdhkarItem
            >,
          ),
          MyAdhkarItem,
          PrefetchHooks Function()
        > {
  $$MyAdhkarItemsTableTableManager(
    _$FoundationDatabase db,
    $MyAdhkarItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MyAdhkarItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MyAdhkarItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MyAdhkarItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String?> source = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MyAdhkarItemsCompanion(
                accountId: accountId,
                itemId: itemId,
                content: content,
                source: source,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String itemId,
                required String content,
                Value<String?> source = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MyAdhkarItemsCompanion.insert(
                accountId: accountId,
                itemId: itemId,
                content: content,
                source: source,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MyAdhkarItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $MyAdhkarItemsTable,
      MyAdhkarItem,
      $$MyAdhkarItemsTableFilterComposer,
      $$MyAdhkarItemsTableOrderingComposer,
      $$MyAdhkarItemsTableAnnotationComposer,
      $$MyAdhkarItemsTableCreateCompanionBuilder,
      $$MyAdhkarItemsTableUpdateCompanionBuilder,
      (
        MyAdhkarItem,
        BaseReferences<_$FoundationDatabase, $MyAdhkarItemsTable, MyAdhkarItem>,
      ),
      MyAdhkarItem,
      PrefetchHooks Function()
    >;
typedef $$MyAdhkarGroupsTableCreateCompanionBuilder =
    MyAdhkarGroupsCompanion Function({
      required String accountId,
      required String groupId,
      required String name,
      required String createdAt,
      required String updatedAt,
      Value<String?> lastAcknowledgedUpdatedAt,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $$MyAdhkarGroupsTableUpdateCompanionBuilder =
    MyAdhkarGroupsCompanion Function({
      Value<String> accountId,
      Value<String> groupId,
      Value<String> name,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<String?> lastAcknowledgedUpdatedAt,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $$MyAdhkarGroupsTableFilterComposer
    extends Composer<_$FoundationDatabase, $MyAdhkarGroupsTable> {
  $$MyAdhkarGroupsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MyAdhkarGroupsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $MyAdhkarGroupsTable> {
  $$MyAdhkarGroupsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MyAdhkarGroupsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $MyAdhkarGroupsTable> {
  $$MyAdhkarGroupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get lastAcknowledgedUpdatedAt => $composableBuilder(
    column: $table.lastAcknowledgedUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$MyAdhkarGroupsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $MyAdhkarGroupsTable,
          MyAdhkarGroupRow,
          $$MyAdhkarGroupsTableFilterComposer,
          $$MyAdhkarGroupsTableOrderingComposer,
          $$MyAdhkarGroupsTableAnnotationComposer,
          $$MyAdhkarGroupsTableCreateCompanionBuilder,
          $$MyAdhkarGroupsTableUpdateCompanionBuilder,
          (
            MyAdhkarGroupRow,
            BaseReferences<
              _$FoundationDatabase,
              $MyAdhkarGroupsTable,
              MyAdhkarGroupRow
            >,
          ),
          MyAdhkarGroupRow,
          PrefetchHooks Function()
        > {
  $$MyAdhkarGroupsTableTableManager(
    _$FoundationDatabase db,
    $MyAdhkarGroupsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MyAdhkarGroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MyAdhkarGroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MyAdhkarGroupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> groupId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MyAdhkarGroupsCompanion(
                accountId: accountId,
                groupId: groupId,
                name: name,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String groupId,
                required String name,
                required String createdAt,
                required String updatedAt,
                Value<String?> lastAcknowledgedUpdatedAt = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MyAdhkarGroupsCompanion.insert(
                accountId: accountId,
                groupId: groupId,
                name: name,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastAcknowledgedUpdatedAt: lastAcknowledgedUpdatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MyAdhkarGroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $MyAdhkarGroupsTable,
      MyAdhkarGroupRow,
      $$MyAdhkarGroupsTableFilterComposer,
      $$MyAdhkarGroupsTableOrderingComposer,
      $$MyAdhkarGroupsTableAnnotationComposer,
      $$MyAdhkarGroupsTableCreateCompanionBuilder,
      $$MyAdhkarGroupsTableUpdateCompanionBuilder,
      (
        MyAdhkarGroupRow,
        BaseReferences<
          _$FoundationDatabase,
          $MyAdhkarGroupsTable,
          MyAdhkarGroupRow
        >,
      ),
      MyAdhkarGroupRow,
      PrefetchHooks Function()
    >;
typedef $$MyAdhkarItemGroupsTableCreateCompanionBuilder =
    MyAdhkarItemGroupsCompanion Function({
      required String accountId,
      required String itemId,
      required String groupId,
      required String addedAt,
      Value<int> rowid,
    });
typedef $$MyAdhkarItemGroupsTableUpdateCompanionBuilder =
    MyAdhkarItemGroupsCompanion Function({
      Value<String> accountId,
      Value<String> itemId,
      Value<String> groupId,
      Value<String> addedAt,
      Value<int> rowid,
    });

class $$MyAdhkarItemGroupsTableFilterComposer
    extends Composer<_$FoundationDatabase, $MyAdhkarItemGroupsTable> {
  $$MyAdhkarItemGroupsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MyAdhkarItemGroupsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $MyAdhkarItemGroupsTable> {
  $$MyAdhkarItemGroupsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MyAdhkarItemGroupsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $MyAdhkarItemGroupsTable> {
  $$MyAdhkarItemGroupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get groupId =>
      $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<String> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);
}

class $$MyAdhkarItemGroupsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $MyAdhkarItemGroupsTable,
          MyAdhkarItemGroup,
          $$MyAdhkarItemGroupsTableFilterComposer,
          $$MyAdhkarItemGroupsTableOrderingComposer,
          $$MyAdhkarItemGroupsTableAnnotationComposer,
          $$MyAdhkarItemGroupsTableCreateCompanionBuilder,
          $$MyAdhkarItemGroupsTableUpdateCompanionBuilder,
          (
            MyAdhkarItemGroup,
            BaseReferences<
              _$FoundationDatabase,
              $MyAdhkarItemGroupsTable,
              MyAdhkarItemGroup
            >,
          ),
          MyAdhkarItemGroup,
          PrefetchHooks Function()
        > {
  $$MyAdhkarItemGroupsTableTableManager(
    _$FoundationDatabase db,
    $MyAdhkarItemGroupsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MyAdhkarItemGroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MyAdhkarItemGroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MyAdhkarItemGroupsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String> groupId = const Value.absent(),
                Value<String> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MyAdhkarItemGroupsCompanion(
                accountId: accountId,
                itemId: itemId,
                groupId: groupId,
                addedAt: addedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String itemId,
                required String groupId,
                required String addedAt,
                Value<int> rowid = const Value.absent(),
              }) => MyAdhkarItemGroupsCompanion.insert(
                accountId: accountId,
                itemId: itemId,
                groupId: groupId,
                addedAt: addedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MyAdhkarItemGroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $MyAdhkarItemGroupsTable,
      MyAdhkarItemGroup,
      $$MyAdhkarItemGroupsTableFilterComposer,
      $$MyAdhkarItemGroupsTableOrderingComposer,
      $$MyAdhkarItemGroupsTableAnnotationComposer,
      $$MyAdhkarItemGroupsTableCreateCompanionBuilder,
      $$MyAdhkarItemGroupsTableUpdateCompanionBuilder,
      (
        MyAdhkarItemGroup,
        BaseReferences<
          _$FoundationDatabase,
          $MyAdhkarItemGroupsTable,
          MyAdhkarItemGroup
        >,
      ),
      MyAdhkarItemGroup,
      PrefetchHooks Function()
    >;
typedef $$FocusSessionsTableCreateCompanionBuilder =
    FocusSessionsCompanion Function({
      required String accountId,
      required String sessionId,
      required int durationMinutes,
      Value<String?> taskId,
      Value<String?> taskTitle,
      required String completedAt,
      required String localDate,
      required int localOffsetMinutes,
      Value<int> rowid,
    });
typedef $$FocusSessionsTableUpdateCompanionBuilder =
    FocusSessionsCompanion Function({
      Value<String> accountId,
      Value<String> sessionId,
      Value<int> durationMinutes,
      Value<String?> taskId,
      Value<String?> taskTitle,
      Value<String> completedAt,
      Value<String> localDate,
      Value<int> localOffsetMinutes,
      Value<int> rowid,
    });

class $$FocusSessionsTableFilterComposer
    extends Composer<_$FoundationDatabase, $FocusSessionsTable> {
  $$FocusSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMinutes => $composableBuilder(
    column: $table.durationMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskTitle => $composableBuilder(
    column: $table.taskTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localDate => $composableBuilder(
    column: $table.localDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localOffsetMinutes => $composableBuilder(
    column: $table.localOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FocusSessionsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $FocusSessionsTable> {
  $$FocusSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMinutes => $composableBuilder(
    column: $table.durationMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskTitle => $composableBuilder(
    column: $table.taskTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localDate => $composableBuilder(
    column: $table.localDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localOffsetMinutes => $composableBuilder(
    column: $table.localOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FocusSessionsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $FocusSessionsTable> {
  $$FocusSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<int> get durationMinutes => $composableBuilder(
    column: $table.durationMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<String> get taskTitle =>
      $composableBuilder(column: $table.taskTitle, builder: (column) => column);

  GeneratedColumn<String> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localDate =>
      $composableBuilder(column: $table.localDate, builder: (column) => column);

  GeneratedColumn<int> get localOffsetMinutes => $composableBuilder(
    column: $table.localOffsetMinutes,
    builder: (column) => column,
  );
}

class $$FocusSessionsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $FocusSessionsTable,
          FocusSessionRow,
          $$FocusSessionsTableFilterComposer,
          $$FocusSessionsTableOrderingComposer,
          $$FocusSessionsTableAnnotationComposer,
          $$FocusSessionsTableCreateCompanionBuilder,
          $$FocusSessionsTableUpdateCompanionBuilder,
          (
            FocusSessionRow,
            BaseReferences<
              _$FoundationDatabase,
              $FocusSessionsTable,
              FocusSessionRow
            >,
          ),
          FocusSessionRow,
          PrefetchHooks Function()
        > {
  $$FocusSessionsTableTableManager(
    _$FoundationDatabase db,
    $FocusSessionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FocusSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FocusSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FocusSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<int> durationMinutes = const Value.absent(),
                Value<String?> taskId = const Value.absent(),
                Value<String?> taskTitle = const Value.absent(),
                Value<String> completedAt = const Value.absent(),
                Value<String> localDate = const Value.absent(),
                Value<int> localOffsetMinutes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FocusSessionsCompanion(
                accountId: accountId,
                sessionId: sessionId,
                durationMinutes: durationMinutes,
                taskId: taskId,
                taskTitle: taskTitle,
                completedAt: completedAt,
                localDate: localDate,
                localOffsetMinutes: localOffsetMinutes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String sessionId,
                required int durationMinutes,
                Value<String?> taskId = const Value.absent(),
                Value<String?> taskTitle = const Value.absent(),
                required String completedAt,
                required String localDate,
                required int localOffsetMinutes,
                Value<int> rowid = const Value.absent(),
              }) => FocusSessionsCompanion.insert(
                accountId: accountId,
                sessionId: sessionId,
                durationMinutes: durationMinutes,
                taskId: taskId,
                taskTitle: taskTitle,
                completedAt: completedAt,
                localDate: localDate,
                localOffsetMinutes: localOffsetMinutes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FocusSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $FocusSessionsTable,
      FocusSessionRow,
      $$FocusSessionsTableFilterComposer,
      $$FocusSessionsTableOrderingComposer,
      $$FocusSessionsTableAnnotationComposer,
      $$FocusSessionsTableCreateCompanionBuilder,
      $$FocusSessionsTableUpdateCompanionBuilder,
      (
        FocusSessionRow,
        BaseReferences<
          _$FoundationDatabase,
          $FocusSessionsTable,
          FocusSessionRow
        >,
      ),
      FocusSessionRow,
      PrefetchHooks Function()
    >;
typedef $$ProjectsTableCreateCompanionBuilder =
    ProjectsCompanion Function({
      required String accountId,
      required String projectId,
      required String name,
      Value<String?> description,
      Value<String?> startDate,
      Value<DateTime?> deadline,
      Value<int?> deadlineUtcOffsetMinutes,
      Value<String?> linkedMapId,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$ProjectsTableUpdateCompanionBuilder =
    ProjectsCompanion Function({
      Value<String> accountId,
      Value<String> projectId,
      Value<String> name,
      Value<String?> description,
      Value<String?> startDate,
      Value<DateTime?> deadline,
      Value<int?> deadlineUtcOffsetMinutes,
      Value<String?> linkedMapId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$ProjectsTableFilterComposer
    extends Composer<_$FoundationDatabase, $ProjectsTable> {
  $$ProjectsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deadlineUtcOffsetMinutes => $composableBuilder(
    column: $table.deadlineUtcOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get linkedMapId => $composableBuilder(
    column: $table.linkedMapId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProjectsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $ProjectsTable> {
  $$ProjectsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deadlineUtcOffsetMinutes => $composableBuilder(
    column: $table.deadlineUtcOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get linkedMapId => $composableBuilder(
    column: $table.linkedMapId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProjectsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $ProjectsTable> {
  $$ProjectsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get projectId =>
      $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<DateTime> get deadline =>
      $composableBuilder(column: $table.deadline, builder: (column) => column);

  GeneratedColumn<int> get deadlineUtcOffsetMinutes => $composableBuilder(
    column: $table.deadlineUtcOffsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get linkedMapId => $composableBuilder(
    column: $table.linkedMapId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$ProjectsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $ProjectsTable,
          ProjectRow,
          $$ProjectsTableFilterComposer,
          $$ProjectsTableOrderingComposer,
          $$ProjectsTableAnnotationComposer,
          $$ProjectsTableCreateCompanionBuilder,
          $$ProjectsTableUpdateCompanionBuilder,
          (
            ProjectRow,
            BaseReferences<_$FoundationDatabase, $ProjectsTable, ProjectRow>,
          ),
          ProjectRow,
          PrefetchHooks Function()
        > {
  $$ProjectsTableTableManager(_$FoundationDatabase db, $ProjectsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProjectsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProjectsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProjectsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> projectId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> startDate = const Value.absent(),
                Value<DateTime?> deadline = const Value.absent(),
                Value<int?> deadlineUtcOffsetMinutes = const Value.absent(),
                Value<String?> linkedMapId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProjectsCompanion(
                accountId: accountId,
                projectId: projectId,
                name: name,
                description: description,
                startDate: startDate,
                deadline: deadline,
                deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
                linkedMapId: linkedMapId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String projectId,
                required String name,
                Value<String?> description = const Value.absent(),
                Value<String?> startDate = const Value.absent(),
                Value<DateTime?> deadline = const Value.absent(),
                Value<int?> deadlineUtcOffsetMinutes = const Value.absent(),
                Value<String?> linkedMapId = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProjectsCompanion.insert(
                accountId: accountId,
                projectId: projectId,
                name: name,
                description: description,
                startDate: startDate,
                deadline: deadline,
                deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
                linkedMapId: linkedMapId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProjectsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $ProjectsTable,
      ProjectRow,
      $$ProjectsTableFilterComposer,
      $$ProjectsTableOrderingComposer,
      $$ProjectsTableAnnotationComposer,
      $$ProjectsTableCreateCompanionBuilder,
      $$ProjectsTableUpdateCompanionBuilder,
      (
        ProjectRow,
        BaseReferences<_$FoundationDatabase, $ProjectsTable, ProjectRow>,
      ),
      ProjectRow,
      PrefetchHooks Function()
    >;
typedef $$ProjectItemsTableCreateCompanionBuilder =
    ProjectItemsCompanion Function({
      required String accountId,
      required String itemId,
      required String projectId,
      required String kind,
      Value<String?> parentBranchId,
      required String title,
      Value<String?> startDate,
      Value<DateTime?> deadline,
      Value<int?> deadlineUtcOffsetMinutes,
      required double sortKey,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });
typedef $$ProjectItemsTableUpdateCompanionBuilder =
    ProjectItemsCompanion Function({
      Value<String> accountId,
      Value<String> itemId,
      Value<String> projectId,
      Value<String> kind,
      Value<String?> parentBranchId,
      Value<String> title,
      Value<String?> startDate,
      Value<DateTime?> deadline,
      Value<int?> deadlineUtcOffsetMinutes,
      Value<double> sortKey,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> rowid,
    });

class $$ProjectItemsTableFilterComposer
    extends Composer<_$FoundationDatabase, $ProjectItemsTable> {
  $$ProjectItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentBranchId => $composableBuilder(
    column: $table.parentBranchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deadlineUtcOffsetMinutes => $composableBuilder(
    column: $table.deadlineUtcOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get sortKey => $composableBuilder(
    column: $table.sortKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProjectItemsTableOrderingComposer
    extends Composer<_$FoundationDatabase, $ProjectItemsTable> {
  $$ProjectItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get accountId => $composableBuilder(
    column: $table.accountId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemId => $composableBuilder(
    column: $table.itemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentBranchId => $composableBuilder(
    column: $table.parentBranchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deadline => $composableBuilder(
    column: $table.deadline,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deadlineUtcOffsetMinutes => $composableBuilder(
    column: $table.deadlineUtcOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get sortKey => $composableBuilder(
    column: $table.sortKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProjectItemsTableAnnotationComposer
    extends Composer<_$FoundationDatabase, $ProjectItemsTable> {
  $$ProjectItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get accountId =>
      $composableBuilder(column: $table.accountId, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get projectId =>
      $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get parentBranchId => $composableBuilder(
    column: $table.parentBranchId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<DateTime> get deadline =>
      $composableBuilder(column: $table.deadline, builder: (column) => column);

  GeneratedColumn<int> get deadlineUtcOffsetMinutes => $composableBuilder(
    column: $table.deadlineUtcOffsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<double> get sortKey =>
      $composableBuilder(column: $table.sortKey, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$ProjectItemsTableTableManager
    extends
        RootTableManager<
          _$FoundationDatabase,
          $ProjectItemsTable,
          ProjectItemRow,
          $$ProjectItemsTableFilterComposer,
          $$ProjectItemsTableOrderingComposer,
          $$ProjectItemsTableAnnotationComposer,
          $$ProjectItemsTableCreateCompanionBuilder,
          $$ProjectItemsTableUpdateCompanionBuilder,
          (
            ProjectItemRow,
            BaseReferences<
              _$FoundationDatabase,
              $ProjectItemsTable,
              ProjectItemRow
            >,
          ),
          ProjectItemRow,
          PrefetchHooks Function()
        > {
  $$ProjectItemsTableTableManager(
    _$FoundationDatabase db,
    $ProjectItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProjectItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProjectItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProjectItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> accountId = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String> projectId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> parentBranchId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> startDate = const Value.absent(),
                Value<DateTime?> deadline = const Value.absent(),
                Value<int?> deadlineUtcOffsetMinutes = const Value.absent(),
                Value<double> sortKey = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProjectItemsCompanion(
                accountId: accountId,
                itemId: itemId,
                projectId: projectId,
                kind: kind,
                parentBranchId: parentBranchId,
                title: title,
                startDate: startDate,
                deadline: deadline,
                deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
                sortKey: sortKey,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String accountId,
                required String itemId,
                required String projectId,
                required String kind,
                Value<String?> parentBranchId = const Value.absent(),
                required String title,
                Value<String?> startDate = const Value.absent(),
                Value<DateTime?> deadline = const Value.absent(),
                Value<int?> deadlineUtcOffsetMinutes = const Value.absent(),
                required double sortKey,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProjectItemsCompanion.insert(
                accountId: accountId,
                itemId: itemId,
                projectId: projectId,
                kind: kind,
                parentBranchId: parentBranchId,
                title: title,
                startDate: startDate,
                deadline: deadline,
                deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
                sortKey: sortKey,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProjectItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$FoundationDatabase,
      $ProjectItemsTable,
      ProjectItemRow,
      $$ProjectItemsTableFilterComposer,
      $$ProjectItemsTableOrderingComposer,
      $$ProjectItemsTableAnnotationComposer,
      $$ProjectItemsTableCreateCompanionBuilder,
      $$ProjectItemsTableUpdateCompanionBuilder,
      (
        ProjectItemRow,
        BaseReferences<
          _$FoundationDatabase,
          $ProjectItemsTable,
          ProjectItemRow
        >,
      ),
      ProjectItemRow,
      PrefetchHooks Function()
    >;

class $FoundationDatabaseManager {
  final _$FoundationDatabase _db;
  $FoundationDatabaseManager(this._db);
  $$FoundationPreferencesTableTableManager get foundationPreferences =>
      $$FoundationPreferencesTableTableManager(_db, _db.foundationPreferences);
  $$LocalRecordsTableTableManager get localRecords =>
      $$LocalRecordsTableTableManager(_db, _db.localRecords);
  $$PendingChangesTableTableManager get pendingChanges =>
      $$PendingChangesTableTableManager(_db, _db.pendingChanges);
  $$ConflictRecordsTableTableManager get conflictRecords =>
      $$ConflictRecordsTableTableManager(_db, _db.conflictRecords);
  $$MigrationJournalTableTableManager get migrationJournal =>
      $$MigrationJournalTableTableManager(_db, _db.migrationJournal);
  $$FoundationAuditLogTableTableManager get foundationAuditLog =>
      $$FoundationAuditLogTableTableManager(_db, _db.foundationAuditLog);
  $$TaskRecordsTableTableManager get taskRecords =>
      $$TaskRecordsTableTableManager(_db, _db.taskRecords);
  $$XpAwardsTableTableManager get xpAwards =>
      $$XpAwardsTableTableManager(_db, _db.xpAwards);
  $$HabitRecordsTableTableManager get habitRecords =>
      $$HabitRecordsTableTableManager(_db, _db.habitRecords);
  $$HabitDayRecordsTableTableManager get habitDayRecords =>
      $$HabitDayRecordsTableTableManager(_db, _db.habitDayRecords);
  $$MindMapRecordsTableTableManager get mindMapRecords =>
      $$MindMapRecordsTableTableManager(_db, _db.mindMapRecords);
  $$MindMapNodeRecordsTableTableManager get mindMapNodeRecords =>
      $$MindMapNodeRecordsTableTableManager(_db, _db.mindMapNodeRecords);
  $$MindMapParentSlotsTableTableManager get mindMapParentSlots =>
      $$MindMapParentSlotsTableTableManager(_db, _db.mindMapParentSlots);
  $$MindMapSideLinksTableTableManager get mindMapSideLinks =>
      $$MindMapSideLinksTableTableManager(_db, _db.mindMapSideLinks);
  $$PrayerDevicePreferencesTableTableManager get prayerDevicePreferences =>
      $$PrayerDevicePreferencesTableTableManager(
        _db,
        _db.prayerDevicePreferences,
      );
  $$PrayerReportsTableTableManager get prayerReports =>
      $$PrayerReportsTableTableManager(_db, _db.prayerReports);
  $$AdhkarItemCountsTableTableManager get adhkarItemCounts =>
      $$AdhkarItemCountsTableTableManager(_db, _db.adhkarItemCounts);
  $$QiyamNightsTableTableManager get qiyamNights =>
      $$QiyamNightsTableTableManager(_db, _db.qiyamNights);
  $$MyAdhkarItemsTableTableManager get myAdhkarItems =>
      $$MyAdhkarItemsTableTableManager(_db, _db.myAdhkarItems);
  $$MyAdhkarGroupsTableTableManager get myAdhkarGroups =>
      $$MyAdhkarGroupsTableTableManager(_db, _db.myAdhkarGroups);
  $$MyAdhkarItemGroupsTableTableManager get myAdhkarItemGroups =>
      $$MyAdhkarItemGroupsTableTableManager(_db, _db.myAdhkarItemGroups);
  $$FocusSessionsTableTableManager get focusSessions =>
      $$FocusSessionsTableTableManager(_db, _db.focusSessions);
  $$ProjectsTableTableManager get projects =>
      $$ProjectsTableTableManager(_db, _db.projects);
  $$ProjectItemsTableTableManager get projectItems =>
      $$ProjectItemsTableTableManager(_db, _db.projectItems);
}
