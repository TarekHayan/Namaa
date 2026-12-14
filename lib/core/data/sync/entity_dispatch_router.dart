/// Entity-owned synchronization dispatch without turning the Foundation probe
/// adapter into a generic product-domain transport.
library;

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';

const String kFoundationRecordEntityType = 'foundation_record';
const String kTaskEntityType = 'task';
const String kHabitEntityType = 'habit';
const String kHabitDayEntityType = 'habit_day';
const String kMindMapEntityType = 'mind_map';
const String kMindMapNodeEntityType = 'mind_map_node';
const String kMindMapParentSlotEntityType = 'mind_map_parent_slot';
const String kMindMapSideLinkEntityType = 'mind_map_side_link';
const String kPrayerReportEntityType = 'prayer_report';
const String kAdhkarItemEntityType = 'adhkar_item';
const String kQiyamNightEntityType = 'qiyam_night';
const String kMyAdhkarGroupEntityType = 'my_adhkar_group';
const String kMyAdhkarItemEntityType = 'my_adhkar_item';
const String kFocusSessionEntityType = 'focus_session';
const String kProjectEntityType = 'project';
const String kProjectItemEntityType = 'project_item';
const String _unsupportedEntityMessageKey = 'foundation.cloud.recoverable';

/// Routes each durable outbox entity to the adapter that owns its remote
/// representation.
///
/// Unknown entity types fail recoverably. They are never acknowledged, so a
/// future registered adapter can safely retry the same durable operation.
final class EntityDispatchRouter implements CloudSyncPort {
  EntityDispatchRouter({
    required CloudSyncPort foundationAdapter,
    required CloudSyncPort taskAdapter,
    CloudSyncPort? habitAdapter,
    CloudSyncPort? habitDayAdapter,
    CloudSyncPort? mapAdapter,
    CloudSyncPort? prayerAdapter,
    CloudSyncPort? adhkarAdapter,
    CloudSyncPort? qiyamAdapter,
    CloudSyncPort? myAdhkarAdapter,
    CloudSyncPort? focusAdapter,
    CloudSyncPort? projectAdapter,
  }) : _adapters = {
         kFoundationRecordEntityType: foundationAdapter,
         kTaskEntityType: taskAdapter,
         kHabitEntityType: ?habitAdapter,
         kHabitDayEntityType: ?habitDayAdapter,
         kMindMapEntityType: ?mapAdapter,
         kMindMapNodeEntityType: ?mapAdapter,
         kMindMapParentSlotEntityType: ?mapAdapter,
         kMindMapSideLinkEntityType: ?mapAdapter,
         kPrayerReportEntityType: ?prayerAdapter,
         kAdhkarItemEntityType: ?adhkarAdapter,
         kQiyamNightEntityType: ?qiyamAdapter,
         kMyAdhkarGroupEntityType: ?myAdhkarAdapter,
         kMyAdhkarItemEntityType: ?myAdhkarAdapter,
         kFocusSessionEntityType: ?focusAdapter,
         kProjectEntityType: ?projectAdapter,
         kProjectItemEntityType: ?projectAdapter,
       };

  final Map<String, CloudSyncPort> _adapters;

  @override
  Future<AppResult<DispatchOutcome>> dispatchChange(
    OutboundChange change,
  ) async {
    final adapter = _adapters[change.entityType];
    if (adapter == null) {
      return AppResult.failure(_unsupportedEntityFailure());
    }
    return adapter.dispatchChange(change);
  }

  @override
  Future<AppResult<RemoteVersion?>> obtainRemoteVersion({
    required String entityType,
    required String entityId,
  }) async {
    final adapter = _adapters[entityType];
    if (adapter == null) {
      return AppResult.failure(_unsupportedEntityFailure());
    }
    return adapter.obtainRemoteVersion(
      entityType: entityType,
      entityId: entityId,
    );
  }

  AppFailure _unsupportedEntityFailure() => AppFailure.recoverable(
    category: AppFailureCategory.cloud,
    messageKey: _unsupportedEntityMessageKey,
    occurredAt: DateTime.now().toUtc(),
    technicalCause: 'no synchronization adapter registered for entity type',
  );
}
