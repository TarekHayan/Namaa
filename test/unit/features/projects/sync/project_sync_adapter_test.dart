import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/projects/data/project_payload_codec.dart';
import 'package:namma_project/features/projects/data/supabase_project_reader.dart';
import 'package:namma_project/features/projects/data/supabase_project_sync_adapter.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';

const _owner = 'owner-a';
const _codec = ProjectPayloadCodec();
final _t0 = DateTime.utc(2026, 12, 1, 8);

Project _project({String id = 'p1', DateTime? updated, String name = 'P'}) =>
    Project.create(
      id: id,
      accountId: _owner,
      name: name,
      createdAt: _t0,
      updatedAt: updated,
    );

ProjectItem _item({String id = 'i1', DateTime? updated}) => ProjectItem.create(
  id: id,
  accountId: _owner,
  projectId: 'p1',
  kind: ProjectItemKind.branch,
  title: id,
  sortKey: 1000,
  createdAt: _t0,
  updatedAt: updated,
);

OutboundChange _change(
  Project project, {
  ChangeKind kind = ChangeKind.update,
  DateTime? base,
}) => OutboundChange(
  operationId: 'op-1',
  accountId: _owner,
  entityType: kProjectEntityType,
  entityId: project.id,
  kind: kind,
  payload: _codec.encodeProject(project),
  versionTimestamp: project.updatedAt,
  baseUpdatedAt: base,
);

final class _Gateway implements SupabaseProjectGateway {
  String? account = _owner;
  Map<String, dynamic> Function(Map<String, dynamic> args)? onApply;
  Map<String, List<Map<String, dynamic>>> rows = {};
  Object? failPageAt;
  final List<Map<String, dynamic>> applied = [];
  int pages = 0;

  @override
  String? get currentAccountId => account;

  @override
  Future<Map<String, dynamic>> applyChange({
    required String expectedOwnerId,
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
    required String operationId,
    required String kind,
    required DateTime updatedAt,
    DateTime? baseUpdatedAt,
  }) async {
    final args = {
      'entityType': entityType,
      'entityId': entityId,
      'payload': payload,
      'operationId': operationId,
      'kind': kind,
      'updatedAt': updatedAt,
      'base': baseUpdatedAt,
    };
    applied.add(args);
    return onApply!(args);
  }

  @override
  Future<ProjectRemotePage> fetchPage({
    required String expectedOwnerId,
    required String entityType,
    required int pageSize,
    String? cursor,
    String? onlyId,
  }) async {
    pages++;
    if (failPageAt == pages) throw StateError('page failed');
    var all = rows[entityType] ?? const [];
    if (onlyId != null) all = all.where((r) => r['id'] == onlyId).toList();
    final offset = cursor == null ? 0 : int.parse(cursor);
    final page = all.skip(offset).take(pageSize).toList();
    return ProjectRemotePage(
      rows: page,
      nextCursor: page.length == pageSize ? '${offset + page.length}' : null,
    );
  }
}

Map<String, dynamic> _receipt(
  OutboundChange change,
  Map<String, dynamic> args, {
  Map<String, dynamic>? result,
  DateTime? resultAt,
  bool conflict = false,
  Map<String, dynamic>? retained,
  DateTime? retainedAt,
}) {
  final payload = result ?? args['payload'] as Map<String, dynamic>;
  return {
    'id': change.entityId,
    'owner': _owner,
    'entity_type': change.entityType,
    'payload': payload,
    'operation_id': change.operationId,
    'updated_at': (resultAt ?? change.versionTimestamp).toIso8601String(),
    'deleted_at': null,
    'conflict_detected': conflict,
    'retained_payload': retained,
    'retained_updated_at': retainedAt?.toIso8601String(),
    'retained_deleted_at': null,
    'replayed': false,
  };
}

Map<String, dynamic> _row(Project p) => {
  'owner': p.accountId,
  'id': p.id,
  'payload': jsonDecode(_codec.encodeProject(p)),
  'updated_at': p.updatedAt.toIso8601String(),
  'deleted_at': p.deletedAt?.toIso8601String(),
};

Map<String, dynamic> _itemRow(ProjectItem i) => {
  'owner': i.accountId,
  'id': i.id,
  'project_id': i.projectId,
  'payload': jsonDecode(_codec.encodeItem(i)),
  'updated_at': i.updatedAt.toIso8601String(),
  'deleted_at': i.deletedAt?.toIso8601String(),
};

void main() {
  late _Gateway gateway;
  late SupabaseProjectSyncAdapter adapter;
  setUp(() {
    gateway = _Gateway();
    adapter = SupabaseProjectSyncAdapter(gateway: gateway);
  });

  group('dispatch', () {
    test('sends the base version as an argument and acknowledges', () async {
      final project = _project(updated: _t0.add(const Duration(hours: 1)));
      final change = _change(project, base: _t0);
      gateway.onApply = (args) => _receipt(change, args);
      final result = await adapter.dispatchChange(change);
      final outcome = result.valueOrNull;
      expect(outcome, isA<DispatchAcknowledged>());
      expect(gateway.applied.single['base'], _t0);
      expect(gateway.applied.single['kind'], 'update');
      expect(
        (gateway.applied.single['payload'] as Map).containsKey(
          '_syncBaseUpdatedAt',
        ),
        isFalse,
      );
    });

    test('a stored receipt (replay) is acknowledged the same way', () async {
      final change = _change(_project(), kind: ChangeKind.create);
      gateway.onApply = (args) => {..._receipt(change, args), 'replayed': true};
      expect(
        (await adapter.dispatchChange(change)).valueOrNull,
        isA<DispatchAcknowledged>(),
      );
    });

    test('a newer server version is returned as a conflict', () async {
      final mine = _project(updated: _t0.add(const Duration(hours: 1)));
      final theirs = _project(
        updated: _t0.add(const Duration(hours: 2)),
        name: 'Theirs',
      );
      final change = _change(mine, base: _t0);
      gateway.onApply = (args) => _receipt(
        change,
        args,
        result:
            jsonDecode(_codec.encodeProject(theirs)) as Map<String, dynamic>,
        resultAt: theirs.updatedAt,
        conflict: true,
        retained: args['payload'] as Map<String, dynamic>,
        retainedAt: mine.updatedAt,
      );
      final outcome = (await adapter.dispatchChange(change)).valueOrNull;
      expect(outcome, isA<DispatchVersionConflict>());
      final conflict = outcome! as DispatchVersionConflict;
      expect(conflict.remoteVersionTimestamp, theirs.updatedAt);
      expect(jsonDecode(conflict.remotePayload!)['name'], 'Theirs');
    });

    test('when our version wins the retained one is the competitor', () async {
      final mine = _project(updated: _t0.add(const Duration(hours: 3)));
      final theirs = _project(
        updated: _t0.add(const Duration(hours: 2)),
        name: 'Theirs',
      );
      final change = _change(mine, base: _t0);
      gateway.onApply = (args) => _receipt(
        change,
        args,
        conflict: true,
        retained:
            jsonDecode(_codec.encodeProject(theirs)) as Map<String, dynamic>,
        retainedAt: theirs.updatedAt,
      );
      final outcome = (await adapter.dispatchChange(change)).valueOrNull;
      expect(
        (outcome! as DispatchVersionConflict).remoteVersionTimestamp,
        theirs.updatedAt,
      );
    });

    test('a foreign receipt, a wrong identity or a bad row fail', () async {
      final change = _change(_project());
      gateway.onApply = (args) => {
        ..._receipt(change, args),
        'owner': 'someone-else',
      };
      expect((await adapter.dispatchChange(change)).failureOrNull, isNotNull);

      gateway.onApply = (args) => {..._receipt(change, args), 'id': 'other'};
      expect((await adapter.dispatchChange(change)).failureOrNull, isNotNull);

      gateway.onApply = (args) => {
        ..._receipt(change, args),
        'payload': {'ownerId': 'someone-else'},
      };
      expect((await adapter.dispatchChange(change)).failureOrNull, isNotNull);

      final wrongOwner = OutboundChange(
        operationId: 'op-1',
        accountId: 'owner-b',
        entityType: kProjectEntityType,
        entityId: 'p1',
        kind: ChangeKind.update,
        payload: _codec.encodeProject(_project()),
        versionTimestamp: _project().updatedAt,
      );
      final before = gateway.applied.length;
      expect(
        (await adapter.dispatchChange(wrongOwner)).failureOrNull,
        isNotNull,
      );
      expect(gateway.applied.length, before);
    });

    test('a delete must carry a deletedAt and the reverse', () async {
      final live = _project();
      final change = _change(live, kind: ChangeKind.delete);
      expect((await adapter.dispatchChange(change)).failureOrNull, isNotNull);
      expect(gateway.applied, isEmpty);
    });

    test('items go through the same RPC', () async {
      final item = _item();
      final change = OutboundChange(
        operationId: 'op-i',
        accountId: _owner,
        entityType: kProjectItemEntityType,
        entityId: item.id,
        kind: ChangeKind.create,
        payload: _codec.encodeItem(item),
        versionTimestamp: item.updatedAt,
      );
      gateway.onApply = (args) => _receipt(change, args);
      expect(
        (await adapter.dispatchChange(change)).valueOrNull,
        isA<DispatchAcknowledged>(),
      );
      expect(gateway.applied.single['entityType'], kProjectItemEntityType);
    });

    test('an unknown entity type fails', () async {
      final change = OutboundChange(
        operationId: 'x',
        accountId: _owner,
        entityType: 'task',
        entityId: 't',
        kind: ChangeKind.create,
        payload: '{}',
        versionTimestamp: _t0,
      );
      expect((await adapter.dispatchChange(change)).failureOrNull, isNotNull);
    });
  });

  group('obtainRemoteVersion', () {
    test('finds one record, or null', () async {
      final project = _project();
      gateway.rows = {
        kProjectEntityType: [_row(project)],
      };
      final found = await adapter.obtainRemoteVersion(
        entityType: kProjectEntityType,
        entityId: 'p1',
      );
      expect(found.valueOrNull!.versionTimestamp, project.updatedAt);
      final missing = await adapter.obtainRemoteVersion(
        entityType: kProjectEntityType,
        entityId: 'nope',
      );
      expect(missing.valueOrNull, isNull);
      expect(missing.failureOrNull, isNull);
    });

    test('a foreign row fails', () async {
      gateway.rows = {
        kProjectEntityType: [
          {..._row(_project()), 'owner': 'other'},
        ],
      };
      final result = await adapter.obtainRemoteVersion(
        entityType: kProjectEntityType,
        entityId: 'p1',
      );
      expect(result.failureOrNull, isNotNull);
    });
  });

  group('reader', () {
    test('reads every page of projects, then items', () async {
      gateway.rows = {
        kProjectEntityType: [
          for (var i = 0; i < 5; i++) _row(_project(id: 'p$i')),
        ],
        kProjectItemEntityType: [
          for (var i = 0; i < 3; i++) _itemRow(_item(id: 'i$i')),
        ],
      };
      final reader = SupabaseProjectReader(gateway: gateway, pageSize: 2);
      final snapshot = (await reader.readAll(_owner)).valueOrNull!;
      expect(snapshot.projects, hasLength(5));
      expect(snapshot.items, hasLength(3));
    });

    test('a failed page fails the whole read', () async {
      gateway.rows = {
        kProjectEntityType: [_row(_project())],
        kProjectItemEntityType: [_itemRow(_item())],
      };
      gateway.failPageAt = 2;
      final reader = SupabaseProjectReader(gateway: gateway);
      expect((await reader.readAll(_owner)).failureOrNull, isNotNull);
    });

    test('a foreign owner or a mismatched payload is rejected', () async {
      gateway.rows = {
        kProjectEntityType: [
          {..._row(_project()), 'owner': 'other'},
        ],
      };
      final reader = SupabaseProjectReader(gateway: gateway);
      expect((await reader.readAll(_owner)).failureOrNull, isNotNull);

      final foreignPayload = _row(_project());
      (foreignPayload['payload'] as Map)['ownerId'] = 'other';
      gateway.rows = {
        kProjectEntityType: [foreignPayload],
      };
      expect((await reader.readAll(_owner)).failureOrNull, isNotNull);

      gateway.rows = {
        kProjectItemEntityType: [
          {..._itemRow(_item()), 'project_id': 'different'},
        ],
      };
      expect((await reader.readAll(_owner)).failureOrNull, isNotNull);
    });
  });
}
