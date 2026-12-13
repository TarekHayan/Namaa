import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/tasks/data/supabase_task_reader.dart';
import 'package:namma_project/features/tasks/data/supabase_task_sync_adapter.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../support/tasks_test_support.dart';

void main() {
  final now = DateTime.utc(2026, 10, 8, 9);
  const codec = TaskPayloadCodec();

  OutboundChange change({
    String operationId = kTasksTestOperationId,
    ChangeKind kind = ChangeKind.update,
    String? payload,
    DateTime? versionTimestamp,
    DateTime? baseUpdatedAt,
  }) => OutboundChange(
    operationId: operationId,
    accountId: kTasksTestAccountA,
    entityType: 'task',
    entityId: kTasksTestTaskId,
    kind: kind,
    payload: payload ?? codec.encode(_task(updatedAt: versionTimestamp ?? now)),
    versionTimestamp: versionTimestamp ?? now,
    baseUpdatedAt: baseUpdatedAt,
  );

  group('Task outbound RPC adapter', () {
    test('real gateway rejects a stale account before making an RPC', () async {
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-anon-key',
      );
      addTearDown(client.dispose);
      final gateway = SupabaseTaskGatewayImpl(client);

      await expectLater(
        gateway.applyTaskChange(
          expectedAccountId: kTasksTestAccountA,
          id: kTasksTestTaskId,
          payload: <String, dynamic>{'title': 'Not uploaded'},
          operationId: kTasksTestOperationId,
          kind: 'update',
          updatedAt: now,
        ),
        throwsStateError,
      );
    });

    test(
      'maps operation, kind, payload and UTC timestamp without owner input',
      () async {
        final gateway = _FakeTaskGateway()
          ..applyResponse = _acknowledgedRow(now: now);
        final adapter = SupabaseTaskSyncAdapter(gateway: gateway);

        final result = await adapter.dispatchChange(
          change(kind: ChangeKind.delete),
        );

        expect(result.valueOrNull, isA<DispatchAcknowledged>());
        expect(gateway.applied, hasLength(1));
        expect(gateway.applied.single.expectedAccountId, kTasksTestAccountA);
        expect(gateway.applied.single.id, kTasksTestTaskId);
        expect(gateway.applied.single.operationId, kTasksTestOperationId);
        expect(gateway.applied.single.kind, 'delete');
        expect(gateway.applied.single.updatedAt, now);
        expect(gateway.applied.single.updatedAt.isUtc, isTrue);
        expect(gateway.applied.single.payload, isA<Map<String, dynamic>>());
        expect(
          gateway.applied.single.sentOwnerField,
          isFalse,
          reason: 'apply_task_change derives ownership from auth.uid()',
        );
      },
    );

    test(
      'maps a durable acknowledgement and replay to one acknowledgement',
      () async {
        final gateway = _FakeTaskGateway()
          ..applyResponse = _acknowledgedRow(now: now, replayed: true);
        final adapter = SupabaseTaskSyncAdapter(gateway: gateway);

        final result = await adapter.dispatchChange(change());

        expect(
          result.valueOrNull,
          isA<DispatchAcknowledged>()
              .having(
                (outcome) => outcome.acknowledgementId,
                'acknowledgementId',
                kTasksTestOperationId,
              )
              .having(
                (outcome) => outcome.remoteVersionTimestamp,
                'remoteVersionTimestamp',
                now,
              ),
        );
      },
    );

    test(
      'sends completion and reopening as stable Task operations only',
      () async {
        final gateway = _FakeTaskGateway();
        final adapter = SupabaseTaskSyncAdapter(gateway: gateway);
        final completedAt = now.add(const Duration(minutes: 1));
        final reopenedAt = now.add(const Duration(minutes: 2));
        final completed = _task(updatedAt: now).complete(completedAt);
        final reopened = completed.reopen(reopenedAt);

        gateway.applyResponse = _acknowledgedRow(
          now: completedAt,
          operationId: 'complete-operation',
        );
        final completion = await adapter.dispatchChange(
          change(
            operationId: 'complete-operation',
            payload: codec.encode(completed),
            versionTimestamp: completedAt,
          ),
        );
        gateway.applyResponse = _acknowledgedRow(
          now: reopenedAt,
          operationId: 'reopen-operation',
        );
        final reopening = await adapter.dispatchChange(
          change(
            operationId: 'reopen-operation',
            payload: codec.encode(reopened),
            versionTimestamp: reopenedAt,
          ),
        );

        expect(completion.valueOrNull, isA<DispatchAcknowledged>());
        expect(reopening.valueOrNull, isA<DispatchAcknowledged>());
        expect(gateway.applied, hasLength(2));
        expect(gateway.applied.first.operationId, 'complete-operation');
        expect(
          gateway.applied.first.payload['completedAt'],
          completedAt.toIso8601String(),
        );
        expect(gateway.applied.first.payload['completionXp'], 20);
        expect(gateway.applied.last.operationId, 'reopen-operation');
        expect(gateway.applied.last.payload['completedAt'], isNull);
        expect(gateway.applied.last.payload['completionXp'], 20);
      },
    );

    test(
      'forwards the observed base version without changing Task fields',
      () async {
        final gateway = _FakeTaskGateway();
        final adapter = SupabaseTaskSyncAdapter(gateway: gateway);
        final base = now.subtract(const Duration(minutes: 1));
        await adapter.dispatchChange(change(baseUpdatedAt: base));

        expect(gateway.applied.single.baseUpdatedAt, base);
        expect(
          gateway.applied.single.payload,
          isNot(contains('_syncBaseUpdatedAt')),
        );
        expect(
          gateway.applied.single.payload['title'],
          _task(updatedAt: now).title,
        );
      },
    );

    test('maps retained remote evidence to a version conflict', () async {
      final retainedAt = now.subtract(const Duration(minutes: 5));
      final gateway = _FakeTaskGateway()
        ..applyResponse = <String, dynamic>{
          ..._acknowledgedRow(now: now),
          'conflict_detected': true,
          'retained_payload': <String, dynamic>{'title': 'Remote loser'},
          'retained_updated_at': retainedAt.toIso8601String(),
          'retained_deleted_at': null,
        };
      final adapter = SupabaseTaskSyncAdapter(gateway: gateway);

      final result = await adapter.dispatchChange(change());

      expect(
        result.valueOrNull,
        isA<DispatchVersionConflict>()
            .having(
              (outcome) => outcome.remoteVersionTimestamp,
              'remoteVersionTimestamp',
              retainedAt,
            )
            .having(
              (outcome) => outcome.remotePayload,
              'remotePayload',
              contains('Remote loser'),
            ),
      );
    });

    test(
      'rejects non-Task entity dispatch without calling the gateway',
      () async {
        final gateway = _FakeTaskGateway();
        final adapter = SupabaseTaskSyncAdapter(gateway: gateway);
        final wrongEntity = OutboundChange(
          operationId: 'wrong-type-op',
          accountId: kTasksTestAccountA,
          entityType: 'foundation_record',
          entityId: kTasksTestTaskId,
          kind: ChangeKind.update,
          payload: '{}',
          versionTimestamp: now,
        );

        final result = await adapter.dispatchChange(wrongEntity);

        expect(result.failureOrNull, isNotNull);
        expect(gateway.applied, isEmpty);
      },
    );
  });

  group('remote version lookup', () {
    test('asks the gateway for the one id, never paging', () async {
      final task = _task();
      final gateway = _FakeTaskGateway()..rowById = _remoteRow(task);
      final adapter = SupabaseTaskSyncAdapter(gateway: gateway);

      final result = await adapter.obtainRemoteVersion(
        entityType: 'task',
        entityId: task.id,
      );

      expect(gateway.requestedIds, <String>[task.id]);
      expect(gateway.requestedCursors, isEmpty);
      expect(result.valueOrNull?.versionTimestamp, task.updatedAt);
    });

    test('an id the server does not have is a null version', () async {
      final gateway = _FakeTaskGateway();
      final adapter = SupabaseTaskSyncAdapter(gateway: gateway);

      final result = await adapter.obtainRemoteVersion(
        entityType: 'task',
        entityId: kTasksTestTaskId,
      );

      expect(result.failureOrNull, isNull);
      expect(result.valueOrNull, isNull);
    });
  });

  group('account-scoped paginated Task reader', () {
    test('skips an undecodable row and keeps the rest', () async {
      final good = _task();
      final bad = <String, dynamic>{
        'id': 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
        'owner': kTasksTestAccountA,
        'payload': <String, dynamic>{'title': 42},
        'updated_at': 'not-a-date',
        'deleted_at': null,
      };
      final gateway = _FakeTaskGateway()
        ..pages['<first>'] = TaskRemotePage(
          rows: <Map<String, dynamic>>[bad, _remoteRow(good)],
        );
      final reader = SupabaseTaskReader(gateway: gateway, codec: codec);

      final result = await reader.readAllTasks(kTasksTestAccountA);

      expect(result.failureOrNull, isNull);
      expect(result.valueOrNull!.map((task) => task.id), <String>[good.id]);
    });

    test(
      'fetches every page, including tombstones, before completing',
      () async {
        final active = _task();
        final deletedAt = now.add(const Duration(minutes: 1));
        final tombstone = _task(
          id: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
          updatedAt: deletedAt,
        ).markDeleted(deletedAt);
        final gateway = _FakeTaskGateway()
          ..pages['<first>'] = TaskRemotePage(
            rows: <Map<String, dynamic>>[_remoteRow(active)],
            nextCursor: 'page-2',
          )
          ..pages['page-2'] = TaskRemotePage(
            rows: <Map<String, dynamic>>[_remoteRow(tombstone)],
          );
        final reader = SupabaseTaskReader(gateway: gateway, codec: codec);

        final result = await reader.readAllTasks(kTasksTestAccountA);

        expect(gateway.requestedCursors, <String?>[null, 'page-2']);
        expect(result.valueOrNull, hasLength(2));
        expect(
          result.valueOrNull!
              .singleWhere((task) => task.id == tombstone.id)
              .isDeleted,
          isTrue,
        );
      },
    );

    test(
      'fails safely if a remote page contains another account owner',
      () async {
        final gateway = _FakeTaskGateway()
          ..pages['<first>'] = TaskRemotePage(
            rows: <Map<String, dynamic>>[
              _remoteRow(_task(), owner: kTasksTestAccountB),
            ],
          );
        final reader = SupabaseTaskReader(gateway: gateway, codec: codec);

        final result = await reader.readAllTasks(kTasksTestAccountA);

        expect(result.failureOrNull, isNotNull);
        expect(result.valueOrNull, isNull);
      },
    );
  });

  group(
    'real gateway keyset paging (regression: order() defaults to desc)',
    () {
      late _FakePostgrestServer server;
      late SupabaseClient client;
      late SupabaseTaskGatewayImpl gateway;

      setUp(() async {
        server = await _FakePostgrestServer.start(
          List<String>.generate(
            250,
            (i) => 'id-${i.toString().padLeft(3, '0')}',
          ),
        );
        client = SupabaseClient(server.url, 'test-anon-key');
        gateway = SupabaseTaskGatewayImpl(client);
      });

      tearDown(() async {
        await client.dispose();
        await server.close();
      });

      test(
        'fetchTaskPage orders by id ascending, with and without cursor',
        () async {
          await gateway.fetchTaskPage(pageSize: 100);
          await gateway.fetchTaskPage(pageSize: 100, cursor: 'id-099');

          expect(server.requests, hasLength(2));
          expect(
            server.requests[0].queryParameters['order'],
            startsWith('id.asc'),
          );
          expect(server.requests[0].queryParameters.containsKey('id'), isFalse);
          expect(
            server.requests[1].queryParameters['order'],
            startsWith('id.asc'),
          );
          expect(server.requests[1].queryParameters['id'], 'gt.id-099');
        },
      );

      test(
        'fetchTaskById filters on the id column and returns that row',
        () async {
          final row = await gateway.fetchTaskById('id-007');
          final missing = await gateway.fetchTaskById('absent');

          expect(row?['id'], 'id-007');
          expect(missing, isNull);
          expect(server.requests.first.queryParameters['id'], 'eq.id-007');
        },
      );

      test('fetchTaskAwardPage orders by source_id ascending', () async {
        await gateway.fetchTaskAwardPage(pageSize: 100);
        await gateway.fetchTaskAwardPage(pageSize: 100, cursor: 'id-099');

        expect(server.requests, hasLength(2));
        expect(
          server.requests[0].queryParameters['order'],
          startsWith('source_id.asc'),
        );
        expect(
          server.requests[1].queryParameters['order'],
          startsWith('source_id.asc'),
        );
        expect(server.requests[1].queryParameters['source_id'], 'gt.id-099');
      });

      test(
        'paging 250 rows with pageSize 100 returns each id exactly once',
        () async {
          final seen = <String>[];
          String? cursor;
          do {
            final page = await gateway.fetchTaskPage(
              pageSize: 100,
              cursor: cursor,
            );
            seen.addAll(page.rows.map((row) => row['id'] as String));
            cursor = page.nextCursor;
          } while (cursor != null);

          expect(seen, hasLength(250));
          expect(seen.toSet(), hasLength(250));
        },
      );

      test('paging awards returns each source_id exactly once', () async {
        final seen = <String>[];
        String? cursor;
        do {
          final page = await gateway.fetchTaskAwardPage(
            pageSize: 100,
            cursor: cursor,
          );
          seen.addAll(page.rows.map((row) => row['source_id'] as String));
          cursor = page.nextCursor;
        } while (cursor != null);

        expect(seen, hasLength(250));
        expect(seen.toSet(), hasLength(250));
      });
    },
  );

  group('account-scoped paginated Task award reader', () {
    test(
      'fetches every award page and deduplicates by immutable key',
      () async {
        final first = _remoteAwardRow();
        final second = _remoteAwardRow(
          sourceId: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
          amount: 35,
        );
        final gateway = _FakeTaskGateway()
          ..awardPages['<first>'] = TaskAwardRemotePage(
            rows: <Map<String, dynamic>>[first],
            nextCursor: 'page-2',
          )
          ..awardPages['page-2'] = TaskAwardRemotePage(
            rows: <Map<String, dynamic>>[first, second],
          );
        final reader = SupabaseTaskReader(gateway: gateway, codec: codec);

        final result = await reader.readAllTaskAwards(kTasksTestAccountA);

        expect(gateway.requestedAwardCursors, <String?>[null, 'page-2']);
        expect(result.failureOrNull, isNull);
        expect(result.valueOrNull, hasLength(2));
        expect(
          result.valueOrNull!.map((award) => award.amount),
          containsAll(<int>[20, 35]),
        );
      },
    );

    test('fails safely if an award belongs to another account', () async {
      final gateway = _FakeTaskGateway()
        ..awardPages['<first>'] = TaskAwardRemotePage(
          rows: <Map<String, dynamic>>[
            _remoteAwardRow(owner: kTasksTestAccountB),
          ],
        );
      final reader = SupabaseTaskReader(gateway: gateway, codec: codec);

      final result = await reader.readAllTaskAwards(kTasksTestAccountA);

      expect(result.failureOrNull, isNotNull);
      expect(result.valueOrNull, isNull);
    });
  });
}

Task _task({String id = kTasksTestTaskId, DateTime? updatedAt}) => Task.create(
  id: id,
  accountId: kTasksTestAccountA,
  title: 'Remote task',
  scheduledDate: DateTime(2026, 10, 8),
  createdAt: updatedAt ?? DateTime.utc(2026, 10, 8, 9),
);

Map<String, dynamic> _acknowledgedRow({
  required DateTime now,
  bool replayed = false,
  String operationId = kTasksTestOperationId,
}) => <String, dynamic>{
  'id': kTasksTestTaskId,
  'owner': kTasksTestAccountA,
  'payload': <String, dynamic>{'title': 'Remote task'},
  'operation_id': operationId,
  'updated_at': now.toIso8601String(),
  'deleted_at': null,
  'conflict_detected': false,
  'retained_payload': null,
  'retained_updated_at': null,
  'retained_deleted_at': null,
  'replayed': replayed,
};

Map<String, dynamic> _remoteRow(Task task, {String? owner}) =>
    <String, dynamic>{
      'id': task.id,
      'owner': owner ?? task.accountId,
      'payload': jsonDecode(const TaskPayloadCodec().encode(task)),
      'updated_at': task.updatedAt.toIso8601String(),
      'deleted_at': task.deletedAt?.toIso8601String(),
    };

Map<String, dynamic> _remoteAwardRow({
  String owner = kTasksTestAccountA,
  String sourceId = kTasksTestTaskId,
  int amount = 20,
}) => <String, dynamic>{
  'owner': owner,
  'source': kTaskDoneAwardSource,
  'source_id': sourceId,
  'amount': amount,
  'awarded_at': DateTime.utc(2026, 10, 8, 10).toIso8601String(),
};

final class _AppliedCall {
  const _AppliedCall({
    required this.expectedAccountId,
    required this.id,
    required this.operationId,
    required this.kind,
    required this.payload,
    required this.updatedAt,
    required this.sentOwnerField,
    this.baseUpdatedAt,
  });

  final String expectedAccountId;
  final String id;
  final String operationId;
  final String kind;
  final Map<String, dynamic> payload;
  final DateTime updatedAt;
  final bool sentOwnerField;
  final DateTime? baseUpdatedAt;
}

final class _FakeTaskGateway implements SupabaseTaskGateway {
  Map<String, dynamic> applyResponse = <String, dynamic>{};
  final List<_AppliedCall> applied = <_AppliedCall>[];
  final Map<String, TaskRemotePage> pages = <String, TaskRemotePage>{};
  final Map<String, TaskAwardRemotePage> awardPages =
      <String, TaskAwardRemotePage>{};
  final List<String?> requestedCursors = <String?>[];
  final List<String?> requestedAwardCursors = <String?>[];

  @override
  Future<Map<String, dynamic>> applyTaskChange({
    required String expectedAccountId,
    required String id,
    required Map<String, dynamic> payload,
    required String operationId,
    required String kind,
    required DateTime updatedAt,
    DateTime? baseUpdatedAt,
  }) async {
    applied.add(
      _AppliedCall(
        expectedAccountId: expectedAccountId,
        id: id,
        operationId: operationId,
        kind: kind,
        payload: payload,
        updatedAt: updatedAt,
        baseUpdatedAt: baseUpdatedAt,
        sentOwnerField: false,
      ),
    );
    return applyResponse;
  }

  final List<String> requestedIds = <String>[];
  Map<String, dynamic>? rowById;

  @override
  Future<Map<String, dynamic>?> fetchTaskById(String id) async {
    requestedIds.add(id);
    return rowById;
  }

  @override
  Future<TaskRemotePage> fetchTaskPage({
    required int pageSize,
    String? cursor,
  }) async {
    requestedCursors.add(cursor);
    return pages[cursor ?? '<first>'] ?? const TaskRemotePage(rows: []);
  }

  @override
  Future<TaskAwardRemotePage> fetchTaskAwardPage({
    required int pageSize,
    String? cursor,
  }) async {
    requestedAwardCursors.add(cursor);
    return awardPages[cursor ?? '<first>'] ??
        const TaskAwardRemotePage(rows: []);
  }
}

/// Minimal PostgREST stand-in on loopback: honours `<col>=gt.<v>`,
/// `order=<col>.asc|desc` and `limit` over a fixed sorted id list.
final class _FakePostgrestServer {
  _FakePostgrestServer._(this._server, this._ids) {
    _server.listen(_handle);
  }

  static Future<_FakePostgrestServer> start(List<String> ids) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    return _FakePostgrestServer._(server, ids);
  }

  final HttpServer _server;
  final List<String> _ids;
  final List<Uri> requests = <Uri>[];

  String get url => 'http://127.0.0.1:${_server.port}';

  Future<void> close() => _server.close(force: true);

  Future<void> _handle(HttpRequest request) async {
    final uri = request.uri;
    requests.add(uri);
    final query = uri.queryParameters;
    final isAwards = uri.path.endsWith('/xp_awards');
    final column = isAwards ? 'source_id' : 'id';
    final order = query['order'] ?? '$column.asc';
    var ids = List<String>.of(_ids);
    final eq = query[column];
    if (eq != null && eq.startsWith('eq.')) {
      ids = ids.where((id) => id == eq.substring(3)).toList();
    }
    final gt = query[column];
    if (gt != null && gt.startsWith('gt.')) {
      final bound = gt.substring(3);
      ids = ids.where((id) => id.compareTo(bound) > 0).toList();
    }
    if (order.contains('.desc')) {
      ids = ids.reversed.toList();
    }
    final limit = int.tryParse(query['limit'] ?? '');
    if (limit != null && ids.length > limit) {
      ids = ids.sublist(0, limit);
    }
    final rows = <Map<String, dynamic>>[
      for (final id in ids)
        isAwards
            ? <String, dynamic>{
                'owner': kTasksTestAccountA,
                'source': 'task_done',
                'source_id': id,
                'amount': 20,
                'awarded_at': '2026-10-08T10:00:00Z',
              }
            : <String, dynamic>{'id': id},
    ];
    request.response
      ..statusCode = 200
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(rows));
    await request.response.close();
  }
}
