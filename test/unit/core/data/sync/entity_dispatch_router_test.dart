import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/sync/entity_dispatch_router.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';

void main() {
  late _RecordingCloudSync foundationAdapter;
  late _RecordingCloudSync taskAdapter;
  late _RecordingCloudSync habitAdapter;
  late _RecordingCloudSync habitDayAdapter;
  late _RecordingCloudSync mapAdapter;
  late _RecordingCloudSync focusAdapter;
  late EntityDispatchRouter router;

  setUp(() {
    foundationAdapter = _RecordingCloudSync('foundation-ack');
    taskAdapter = _RecordingCloudSync('task-ack');
    habitAdapter = _RecordingCloudSync('habit-ack');
    habitDayAdapter = _RecordingCloudSync('day-ack');
    mapAdapter = _RecordingCloudSync('map-ack');
    focusAdapter = _RecordingCloudSync('focus-ack');
    router = EntityDispatchRouter(
      foundationAdapter: foundationAdapter,
      taskAdapter: taskAdapter,
      habitAdapter: habitAdapter,
      habitDayAdapter: habitDayAdapter,
      mapAdapter: mapAdapter,
      focusAdapter: focusAdapter,
    );
  });

  test(
    'foundation_record changes keep using the Foundation probe adapter',
    () async {
      final result = await router.dispatchChange(
        _change(entityType: kFoundationRecordEntityType),
      );

      expect(foundationAdapter.dispatched, hasLength(1));
      expect(taskAdapter.dispatched, isEmpty);
      expect(
        (result.valueOrNull as DispatchAcknowledged).acknowledgementId,
        'foundation-ack',
      );
    },
  );

  test('task changes are dispatched only to the Task adapter', () async {
    final result = await router.dispatchChange(
      _change(entityType: kTaskEntityType),
    );

    expect(foundationAdapter.dispatched, isEmpty);
    expect(taskAdapter.dispatched, hasLength(1));
    expect(
      (result.valueOrNull as DispatchAcknowledged).acknowledgementId,
      'task-ack',
    );
  });

  test('remote version lookup follows the same entity ownership map', () async {
    final result = await router.obtainRemoteVersion(
      entityType: kTaskEntityType,
      entityId: 'task-1',
    );

    expect(taskAdapter.lookups, [('task', 'task-1')]);
    expect(foundationAdapter.lookups, isEmpty);
    expect(result.failureOrNull, isNull);
  });

  test(
    'Habit and HabitDay retain stable IDs and reach separate routes',
    () async {
      final habit = _change(entityType: kHabitEntityType);
      final day = _change(entityType: kHabitDayEntityType);
      expect((await router.dispatchChange(habit)).failureOrNull, isNull);
      expect((await router.dispatchChange(day)).failureOrNull, isNull);
      expect(habitAdapter.dispatched.single.operationId, habit.operationId);
      expect(habitDayAdapter.dispatched.single.operationId, day.operationId);
      expect(taskAdapter.dispatched, isEmpty);
      await router.obtainRemoteVersion(
        entityType: kHabitDayEntityType,
        entityId: 'habit-1:2026-10-12',
      );
      expect(habitDayAdapter.lookups.single, (
        'habit_day',
        'habit-1:2026-10-12',
      ));
    },
  );

  test(
    'four Map records retain stable operation IDs and one Map route',
    () async {
      for (final type in [
        kMindMapEntityType,
        kMindMapNodeEntityType,
        kMindMapParentSlotEntityType,
        kMindMapSideLinkEntityType,
      ]) {
        final change = _change(entityType: type);
        final result = await router.dispatchChange(change);
        expect(result.valueOrNull, isA<DispatchAcknowledged>());
        expect(mapAdapter.dispatched.last.operationId, change.operationId);
        final lookup = await router.obtainRemoteVersion(
          entityType: type,
          entityId: change.entityId,
        );
        expect(lookup.failureOrNull, isNull);
      }
      expect(mapAdapter.dispatched, hasLength(4));
      expect(mapAdapter.lookups, hasLength(4));
      expect(taskAdapter.dispatched, isEmpty);
      expect(habitAdapter.dispatched, isEmpty);
    },
  );

  test(
    'unknown entity types fail recoverably without acknowledgement',
    () async {
      final result = await router.dispatchChange(
        _change(entityType: 'unknown_entity'),
      );

      expect(result.valueOrNull, isNull);
      expect(result.failureOrNull, isNotNull);
      expect(result.failureOrNull!.category, AppFailureCategory.cloud);
      expect(result.failureOrNull!.recoverable, isTrue);
      expect(foundationAdapter.dispatched, isEmpty);
      expect(taskAdapter.dispatched, isEmpty);
    },
  );

  test('focus_session routes to focusAdapter when registered', () async {
    final change = _change(entityType: kFocusSessionEntityType);
    final dispatch = await router.dispatchChange(change);

    expect(focusAdapter.dispatched, hasLength(1));
    expect(focusAdapter.dispatched.single.operationId, change.operationId);
    expect(taskAdapter.dispatched, isEmpty);
    expect(
      (dispatch.valueOrNull as DispatchAcknowledged).acknowledgementId,
      'focus-ack',
    );

    final lookup = await router.obtainRemoteVersion(
      entityType: kFocusSessionEntityType,
      entityId: 'session-1',
    );
    expect(lookup.failureOrNull, isNull);
    expect(focusAdapter.lookups, [('focus_session', 'session-1')]);
  });

  test(
    'focus_session fails recoverably when focusAdapter is not registered',
    () async {
      final unrouted = EntityDispatchRouter(
        foundationAdapter: foundationAdapter,
        taskAdapter: taskAdapter,
      );
      final dispatch = await unrouted.dispatchChange(
        _change(entityType: kFocusSessionEntityType),
      );
      expect(dispatch.failureOrNull?.recoverable, isTrue);
      final lookup = await unrouted.obtainRemoteVersion(
        entityType: kFocusSessionEntityType,
        entityId: 'session-1',
      );
      expect(lookup.failureOrNull?.recoverable, isTrue);
    },
  );
}

OutboundChange _change({required String entityType}) => OutboundChange(
  operationId: 'operation-1',
  accountId: 'account-1',
  entityType: entityType,
  entityId: 'entity-1',
  kind: ChangeKind.create,
  payload: '{"title":"Task"}',
  versionTimestamp: DateTime.utc(2026, 10, 8),
);

final class _RecordingCloudSync implements CloudSyncPort {
  _RecordingCloudSync(this.acknowledgementId);

  final String acknowledgementId;
  final List<OutboundChange> dispatched = [];
  final List<(String, String)> lookups = [];

  @override
  Future<AppResult<DispatchOutcome>> dispatchChange(
    OutboundChange change,
  ) async {
    dispatched.add(change);
    return AppResult.success(
      DispatchAcknowledged(acknowledgementId: acknowledgementId),
    );
  }

  @override
  Future<AppResult<RemoteVersion?>> obtainRemoteVersion({
    required String entityType,
    required String entityId,
  }) async {
    lookups.add((entityType, entityId));
    return AppResult.success(null);
  }
}
