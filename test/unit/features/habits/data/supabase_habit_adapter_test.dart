import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/sync/entity_dispatch_router.dart';
import 'package:namma_project/features/habits/data/habit_payload_codec.dart';
import 'package:namma_project/features/habits/data/supabase_habit_reader.dart';
import 'package:namma_project/features/habits/data/supabase_habit_sync_adapter.dart';
import 'package:namma_project/features/habits/domain/habit.dart';
import 'package:namma_project/features/habits/domain/habit_day.dart';

import '../../../../support/habits_test_support.dart';

void main() {
  final at = DateTime.utc(2026, 10, 12, 9);
  final habit = Habit.create(
    id: kHabitsTestHabitId,
    accountId: kHabitsTestAccountA,
    name: 'Read',
    weekdays: {1},
    revisionId: kHabitsTestRevisionId,
    createdAt: at,
    effectiveLocalDate: '2026-10-12',
    utcOffsetMinutes: 120,
  );
  final day = HabitDay.completed(
    accountId: habit.accountId,
    habitId: habit.id,
    localDate: '2026-10-12',
    completedAt: at,
    earnedAgainstRevisionId: kHabitsTestRevisionId,
    recordedUtcOffsetMinutes: 120,
  );
  const codec = HabitPayloadCodec();

  test(
    'outbound Habit and day use receipt ID, retry and acknowledge only after commit',
    () async {
      final gateway = _Gateway(account: habit.accountId);
      final adapter = SupabaseHabitSyncAdapter(gateway: gateway);
      final habitChange = OutboundChange(
        operationId: 'op-habit',
        accountId: habit.accountId,
        entityType: kHabitEntityType,
        entityId: habit.id,
        kind: ChangeKind.create,
        payload: codec.encodeHabit(habit),
        versionTimestamp: at,
      );
      final dayChange = OutboundChange(
        operationId: 'op-day',
        accountId: day.accountId,
        entityType: kHabitDayEntityType,
        entityId: '${day.habitId}:${day.localDate}',
        kind: ChangeKind.create,
        payload: codec.encodeDay(day),
        versionTimestamp: at,
      );
      gateway.fail = true;
      expect(
        (await adapter.dispatchChange(habitChange)).failureOrNull,
        isNotNull,
      );
      gateway.fail = false;
      expect(
        (await adapter.dispatchChange(habitChange)).valueOrNull,
        isA<DispatchAcknowledged>(),
      );
      expect(
        (await adapter.dispatchChange(dayChange)).valueOrNull,
        isA<DispatchAcknowledged>(),
      );
      expect(gateway.operations, ['op-habit', 'op-habit', 'op-day']);
      gateway.wrongOwner = true;
      expect(
        (await adapter.dispatchChange(habitChange)).failureOrNull,
        isNotNull,
      );
      expect(
        (await adapter.dispatchChange(
          OutboundChange(
            operationId: 'bad',
            accountId: habit.accountId,
            entityType: 'unknown',
            entityId: habit.id,
            kind: ChangeKind.create,
            payload: codec.encodeHabit(habit),
            versionTimestamp: at,
          ),
        )).failureOrNull,
        isNotNull,
      );
    },
  );

  test('keyset cursors round-trip and reject filter injection', () {
    expect(
      habitDayCursorOf({'habit_id': 'h-1', 'local_date': '2026-10-12'}),
      'h-1|2026-10-12',
    );
    final parsed = parseHabitDayCursor('h-1|2026-10-12');
    expect(parsed.habitId, 'h-1');
    expect(parsed.localDate, '2026-10-12');
    expect(parseHabitCursor('h-1'), 'h-1');
    expect(() => parseHabitCursor('5,id.gt.0'), throwsFormatException);
    expect(
      () => parseHabitDayCursor('h-1),owner.neq.x|2026-10-12'),
      throwsFormatException,
    );
    expect(() => parseHabitDayCursor('3'), throwsFormatException);
  });

  test('reader completes final pages, tombstones and day identity', () async {
    final gateway = _Gateway(account: habit.accountId);
    final tombstone = Habit.create(
      id: kHabitsTestOtherHabitId,
      accountId: habit.accountId,
      name: 'Other',
      weekdays: {1},
      revisionId: 'other-revision',
      createdAt: at,
      effectiveLocalDate: '2026-10-12',
      utcOffsetMinutes: 120,
    ).delete(at.add(const Duration(minutes: 1)));
    gateway.habitRows = [_habitRow(habit), _habitRow(tombstone)];
    gateway.dayRows = [_dayRow(day)];
    final result = await SupabaseHabitReader(
      gateway: gateway,
      pageSize: 1,
    ).readAll(habit.accountId);
    expect(result.failureOrNull, isNull);
    expect(result.valueOrNull!.habits, hasLength(2));
    expect(result.valueOrNull!.habits.last.isDeleted, isTrue);
    expect(result.valueOrNull!.days.single.localDate, '2026-10-12');
    gateway.failDayPage = true;
    expect(
      (await SupabaseHabitReader(
        gateway: gateway,
        pageSize: 1,
      ).readAll(habit.accountId)).failureOrNull,
      isNotNull,
    );
    gateway.failDayPage = false;
    gateway.habitRows = [_habitRow(habit)..['owner'] = kHabitsTestAccountB];
    expect(
      (await SupabaseHabitReader(
        gateway: gateway,
      ).readAll(habit.accountId)).failureOrNull,
      isNotNull,
    );
  });

  test(
    'reader collapses repeated page rows but rejects changed copies',
    () async {
      final gateway = _Gateway(account: habit.accountId)
        ..habitRows = [_habitRow(habit), _habitRow(habit)]
        ..dayRows = [_dayRow(day), _dayRow(day)];
      final reader = SupabaseHabitReader(gateway: gateway, pageSize: 1);
      final snapshot = await reader.readAll(habit.accountId);
      expect(snapshot.failureOrNull, isNull);
      expect(snapshot.valueOrNull!.habits, hasLength(1));
      expect(snapshot.valueOrNull!.days, hasLength(1));

      final changed = habit.edit(
        name: 'Changed',
        weekdays: {1},
        reminderMinuteOfDay: null,
        revisionId: 'changed-revision',
        editedAt: at.add(const Duration(minutes: 1)),
        effectiveLocalDate: '2026-10-12',
        utcOffsetMinutes: 120,
      );
      gateway.habitRows = [_habitRow(habit), _habitRow(changed)];
      expect((await reader.readAll(habit.accountId)).failureOrNull, isNotNull);

      gateway.habitRows = [_habitRow(habit)];
      gateway.dayRows = [
        _dayRow(day),
        _dayRow(day.undo(at.add(const Duration(minutes: 1)), 120)),
      ];
      expect((await reader.readAll(habit.accountId)).failureOrNull, isNotNull);
    },
  );

  test(
    'reader keeps a parent snapshot consistent during concurrent writes',
    () async {
      final laterHabit = Habit.create(
        id: kHabitsTestOtherHabitId,
        accountId: habit.accountId,
        name: 'Later',
        weekdays: {1},
        revisionId: 'later-revision',
        createdAt: at,
        effectiveLocalDate: '2026-10-12',
        utcOffsetMinutes: 120,
      );
      final laterDay = HabitDay.completed(
        accountId: laterHabit.accountId,
        habitId: laterHabit.id,
        localDate: '2026-10-12',
        completedAt: at,
        earnedAgainstRevisionId: 'later-revision',
        recordedUtcOffsetMinutes: 120,
      );
      final gateway = _Gateway(account: habit.accountId)
        ..habitRows = [_habitRow(habit)]
        ..dayRows = [_dayRow(day)];
      gateway.afterFirstHabitPage = () {
        gateway.habitRows.add(_habitRow(laterHabit));
        gateway.dayRows.add(_dayRow(laterDay));
      };
      final reader = SupabaseHabitReader(gateway: gateway);
      final first = await reader.readAll(habit.accountId);
      expect(first.failureOrNull, isNull);
      expect(first.valueOrNull!.habits, hasLength(1));
      expect(first.valueOrNull!.days, hasLength(1));

      final second = await reader.readAll(habit.accountId);
      expect(second.failureOrNull, isNull);
      expect(second.valueOrNull!.habits, hasLength(2));
      expect(second.valueOrNull!.days, hasLength(2));
    },
  );
}

Map<String, dynamic> _habitRow(Habit habit) => {
  'owner': habit.accountId,
  'id': habit.id,
  'payload': jsonDecode(const HabitPayloadCodec().encodeHabit(habit)),
  'updated_at': habit.updatedAt.toIso8601String(),
  'deleted_at': habit.deletedAt?.toIso8601String(),
};
Map<String, dynamic> _dayRow(HabitDay day) => {
  'owner': day.accountId,
  'habit_id': day.habitId,
  'local_date': day.localDate,
  'payload': jsonDecode(const HabitPayloadCodec().encodeDay(day)),
  'updated_at': day.updatedAt.toIso8601String(),
};

final class _Gateway implements SupabaseHabitGateway {
  _Gateway({required this.account});
  final String account;
  @override
  String? get currentAccountId => account;
  final List<String> operations = [];
  bool fail = false;
  bool wrongOwner = false;
  bool failDayPage = false;
  void Function()? afterFirstHabitPage;
  List<Map<String, dynamic>> habitRows = [];
  List<Map<String, dynamic>> dayRows = [];
  @override
  Future<Map<String, dynamic>> applyChange({
    required String expectedAccountId,
    required String entityType,
    required String habitId,
    String? localDate,
    required Map<String, dynamic> payload,
    required String operationId,
    required String kind,
    required DateTime updatedAt,
    DateTime? baseUpdatedAt,
  }) async {
    operations.add(operationId);
    if (fail) throw StateError('offline');
    return {
      'owner': wrongOwner ? kHabitsTestAccountB : expectedAccountId,
      'id': habitId,
      'entity_type': entityType,
      'local_date': localDate,
      'payload': payload,
      'operation_id': operationId,
      'updated_at': updatedAt.toIso8601String(),
      'conflict_detected': false,
    };
  }

  @override
  Future<HabitRemotePage> fetchHabitPage({
    required String expectedAccountId,
    required int pageSize,
    String? cursor,
  }) async {
    final start = cursor == null ? 0 : int.parse(cursor);
    final rows = habitRows.skip(start).take(pageSize).toList();
    final nextCursor = start + rows.length < habitRows.length
        ? '${start + rows.length}'
        : null;
    final afterPage = afterFirstHabitPage;
    afterFirstHabitPage = null;
    afterPage?.call();
    return HabitRemotePage(rows: rows, nextCursor: nextCursor);
  }

  @override
  Future<HabitRemotePage> fetchDayPage({
    required String expectedAccountId,
    required int pageSize,
    String? cursor,
  }) async {
    if (failDayPage) throw StateError('page failed');
    final start = cursor == null ? 0 : int.parse(cursor);
    final rows = dayRows.skip(start).take(pageSize).toList();
    return HabitRemotePage(
      rows: rows,
      nextCursor: start + rows.length < dayRows.length
          ? '${start + rows.length}'
          : null,
    );
  }
}
