import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import '../../../../support/foundation_test_support.dart';

final _testKey = List<int>.generate(32, (i) => 0x20 + i);

void main() {
  late TemporaryDatabasePath tempPath;
  setUp(() => tempPath = TemporaryDatabasePath());
  tearDown(() => tempPath.dispose());

  test(
    'pending rows of the same instant come back in insertion order',
    () async {
      final db = await FoundationDatabase.openEncrypted(
        path: tempPath.allocate(),
        key: _testKey,
      );
      final store = DriftLocalStore(db);
      final at = DateTime.utc(2026, 12, 14, 9);
      // Operation IDs that sort differently from the insertion order.
      const ids = ['op-z', 'op-m', 'op-a', 'op-q'];
      for (final id in ids) {
        final result = await store.commitLocalChange(
          LocalRecordChange(
            recordId: 'rec-$id',
            accountId: 'account-1',
            payload: id,
            versionTimestamp: at,
          ),
          PendingChangeRequest(
            operationId: id,
            accountId: 'account-1',
            entityType: 'foundation_record',
            entityId: 'rec-$id',
            kind: ChangeKind.create,
            serializedChange: id,
            createdAt: at,
            versionTimestamp: at,
          ),
        );
        expect(result.failureOrNull, isNull);
      }
      final pending = await store.readPendingChanges('account-1');
      expect(pending.valueOrNull!.map((e) => e.operationId), ids);
      await db.close();
    },
  );
}
