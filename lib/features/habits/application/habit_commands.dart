import 'dart:math';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/habits/application/habit_repository.dart';
import 'package:namma_project/features/habits/domain/habit.dart';
import 'package:namma_project/features/habits/domain/habit_day.dart';

typedef HabitCalendar = ({String localDate, int utcOffsetMinutes}) Function();
typedef HabitInstant = DateTime Function();
typedef HabitId = String Function();

final class CreateHabitInput {
  const CreateHabitInput({
    required this.name,
    required this.weekdays,
    this.reminderMinuteOfDay,
    this.dailyTarget = 1,
  });
  final String name;
  final Set<int> weekdays;
  final int? reminderMinuteOfDay;
  final int dailyTarget;
}

final class EditHabitInput {
  const EditHabitInput({
    required this.habitId,
    required this.name,
    required this.weekdays,
    required this.reminderMinuteOfDay,
  });
  final String habitId;
  final String name;
  final Set<int> weekdays;
  final int? reminderMinuteOfDay;
}

/// Local-first commands. The session supplies the owner for every read/write.
final class HabitCommands {
  HabitCommands({
    required HabitRepository repository,
    required CloudSessionPort session,
    HabitInstant? nowUtc,
    HabitCalendar? localCalendar,
    HabitId? nextHabitId,
    HabitId? nextRevisionId,
    HabitId? nextOperationId,
  }) : _repository = repository,
       _session = session,
       _nowUtc = nowUtc ?? _systemUtc,
       _localCalendar = localCalendar ?? _systemCalendar,
       _nextHabitId = nextHabitId ?? _newUuid,
       _nextRevisionId = nextRevisionId ?? _newUuid,
       _nextOperationId = nextOperationId ?? _newUuid;

  final HabitRepository _repository;
  final CloudSessionPort _session;
  final HabitInstant _nowUtc;
  final HabitCalendar _localCalendar;
  final HabitId _nextHabitId;
  final HabitId _nextRevisionId;
  final HabitId _nextOperationId;

  Future<AppResult<Habit>> createHabit(
    CreateHabitInput input, {
    String? expectedAccountId,
  }) async {
    if (input.name.trim().isEmpty) {
      return AppResult.failure(
        _error(AppFailureCategory.validation, 'habits.validation.name'),
      );
    }
    if (input.weekdays.isEmpty ||
        input.weekdays.any((day) => day < 1 || day > 7)) {
      return AppResult.failure(
        _error(AppFailureCategory.validation, 'habits.validation.weekdays'),
      );
    }
    if (input.reminderMinuteOfDay != null &&
        (input.reminderMinuteOfDay! < 0 || input.reminderMinuteOfDay! > 1439)) {
      return AppResult.failure(
        _error(AppFailureCategory.validation, 'habits.validation.reminder'),
      );
    }
    if (input.dailyTarget < 1 || input.dailyTarget > 9999) {
      return AppResult.failure(
        _error(AppFailureCategory.validation, 'habits.validation.daily_target'),
      );
    }
    final account = await _account(expectedAccountId);
    if (account.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final now = _nowUtc();
    final calendar = _localCalendar();
    try {
      final habit = Habit.create(
        id: _nextHabitId(),
        accountId: account.valueOrNull!,
        name: input.name,
        weekdays: input.weekdays,
        revisionId: _nextRevisionId(),
        createdAt: now,
        effectiveLocalDate: calendar.localDate,
        utcOffsetMinutes: calendar.utcOffsetMinutes,
        reminderMinuteOfDay: input.reminderMinuteOfDay,
        dailyTarget: input.dailyTarget,
      );
      final checked = await _account(expectedAccountId);
      if (checked.valueOrNull != habit.accountId) {
        return AppResult.failure(
          _error(AppFailureCategory.authorization, 'habits.error.account'),
        );
      }
      final commit = await _repository.commitHabit(
        HabitWriteRequest(
          habit: habit,
          operationId: _nextOperationId(),
          kind: ChangeKind.create,
          queuedAt: now,
        ),
      );
      final failure = commit.failureOrNull;
      return failure == null
          ? AppResult.success(habit)
          : AppResult.failure(failure);
    } on ArgumentError {
      return AppResult.failure(
        _error(AppFailureCategory.validation, 'habits.validation.invalid'),
      );
    }
  }

  Future<AppResult<Habit>> editHabit(
    EditHabitInput input, {
    String? expectedAccountId,
  }) async {
    final validation = _validateFields(
      input.name,
      input.weekdays,
      input.reminderMinuteOfDay,
    );
    if (validation != null) return AppResult.failure(validation);
    final account = await _account(expectedAccountId);
    if (account.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final owner = account.valueOrNull!;
    return _repository.runInTransaction(() async {
      final existing = await _repository.readHabit(
        accountId: owner,
        habitId: input.habitId,
      );
      if (existing.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final current = existing.valueOrNull;
      if (current == null || current.isDeleted) {
        return AppResult.failure(
          _error(AppFailureCategory.notFound, 'habits.error.not_found'),
        );
      }
      try {
        final requested = _nowUtc();
        final calendar = _localCalendar();
        final updated = current.edit(
          name: input.name,
          weekdays: input.weekdays,
          reminderMinuteOfDay: input.reminderMinuteOfDay,
          revisionId: _nextRevisionId(),
          editedAt: requested,
          effectiveLocalDate: calendar.localDate,
          utcOffsetMinutes: calendar.utcOffsetMinutes,
        );
        final checked = await _account(expectedAccountId);
        if (checked.valueOrNull != owner) {
          return AppResult.failure(
            _error(AppFailureCategory.authorization, 'habits.error.account'),
          );
        }
        final commit = await _repository.commitHabit(
          HabitWriteRequest(
            habit: updated,
            operationId: _nextOperationId(),
            kind: ChangeKind.update,
            queuedAt: updated.updatedAt,
          ),
        );
        final failure = commit.failureOrNull;
        return failure == null
            ? AppResult.success(updated)
            : AppResult.failure(failure);
      } on ArgumentError {
        return AppResult.failure(
          _error(AppFailureCategory.validation, 'habits.validation.invalid'),
        );
      }
    });
  }

  Future<AppResult<Habit>> deleteHabit(
    String habitId, {
    required bool confirmed,
    String? expectedAccountId,
  }) async {
    if (!confirmed) {
      return AppResult.failure(
        _error(
          AppFailureCategory.validation,
          'habits.validation.confirm_delete',
        ),
      );
    }
    final account = await _account(expectedAccountId);
    if (account.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final owner = account.valueOrNull!;
    return _repository.runInTransaction(() async {
      final existing = await _repository.readHabit(
        accountId: owner,
        habitId: habitId,
      );
      if (existing.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final current = existing.valueOrNull;
      if (current == null || current.isDeleted) {
        return AppResult.failure(
          _error(AppFailureCategory.notFound, 'habits.error.not_found'),
        );
      }
      final deleted = current.delete(_nowUtc());
      final checked = await _account(expectedAccountId);
      if (checked.valueOrNull != owner) {
        return AppResult.failure(
          _error(AppFailureCategory.authorization, 'habits.error.account'),
        );
      }
      final commit = await _repository.commitHabit(
        HabitWriteRequest(
          habit: deleted,
          operationId: _nextOperationId(),
          kind: ChangeKind.delete,
          queuedAt: deleted.updatedAt,
        ),
      );
      final failure = commit.failureOrNull;
      return failure == null
          ? AppResult.success(deleted)
          : AppResult.failure(failure);
    });
  }

  AppFailure? _validateFields(
    String name,
    Set<int> weekdays,
    int? reminderMinuteOfDay,
  ) {
    if (name.trim().isEmpty) {
      return _error(AppFailureCategory.validation, 'habits.validation.name');
    }
    if (weekdays.isEmpty || weekdays.any((day) => day < 1 || day > 7)) {
      return _error(
        AppFailureCategory.validation,
        'habits.validation.weekdays',
      );
    }
    if (reminderMinuteOfDay != null &&
        (reminderMinuteOfDay < 0 || reminderMinuteOfDay > 1439)) {
      return _error(
        AppFailureCategory.validation,
        'habits.validation.reminder',
      );
    }
    return null;
  }

  Future<AppResult<HabitDay>> completeHabitToday(
    String habitId, {
    String? expectedAccountId,
    String? expectedLocalDate,
  }) => _writeToday(
    habitId,
    expectedAccountId: expectedAccountId,
    expectedLocalDate: expectedLocalDate,
    body: (context) async {
      final habit = context.habit;
      final calendar = context.calendar;
      final previous = context.previous;
      final stale = await _recheck(context, expectedAccountId);
      if (stale != null) return AppResult.failure(stale);
      if (previous != null && previous.isCompleted) {
        return AppResult.success(previous);
      }
      if (!habit.isDueOn(calendar.localDate)) {
        return AppResult.failure(
          _error(AppFailureCategory.validation, 'habits.validation.not_due'),
        );
      }
      final requested = _nowUtc();
      final now = previous != null && !requested.isAfter(previous.updatedAt)
          ? previous.updatedAt.add(const Duration(microseconds: 1))
          : requested;
      final day = HabitDay.completed(
        accountId: context.owner,
        habitId: habit.id,
        localDate: calendar.localDate,
        completedAt: now,
        earnedAgainstRevisionId: habit
            .revisionOn(calendar.localDate)!
            .revisionId,
        recordedUtcOffsetMinutes: calendar.utcOffsetMinutes,
        count: habit.dailyTarget,
      );
      return _commitDay(
        day,
        previous == null ? ChangeKind.create : ChangeKind.update,
        now,
      );
    },
  );

  /// Changes only today's count. Reaching the target earns today's completion.
  Future<AppResult<HabitDay>> adjustHabitToday(
    String habitId, {
    required int delta,
    String? expectedAccountId,
    String? expectedLocalDate,
  }) async {
    if (delta == 0 || delta < -9999 || delta > 9999) {
      return AppResult.failure(
        _error(AppFailureCategory.validation, 'habits.validation.daily_target'),
      );
    }
    return _writeToday(
      habitId,
      expectedAccountId: expectedAccountId,
      expectedLocalDate: expectedLocalDate,
      body: (context) async {
        final habit = context.habit;
        final calendar = context.calendar;
        final prior = context.previous;
        if (delta > 0 && !habit.isDueOn(calendar.localDate)) {
          return AppResult.failure(
            _error(AppFailureCategory.validation, 'habits.validation.not_due'),
          );
        }
        final target = habit.dailyTarget;
        final currentCount = prior?.count ?? 0;
        final nextCount = (currentCount + delta).clamp(0, target);
        if (nextCount == currentCount && prior != null) {
          return AppResult.success(prior);
        }
        if (nextCount == 0 && prior == null) {
          return AppResult.failure(
            _error(
              AppFailureCategory.validation,
              'habits.validation.not_completed',
            ),
          );
        }
        final stale = await _recheck(context, expectedAccountId);
        if (stale != null) return AppResult.failure(stale);
        final requested = _nowUtc();
        final now = prior != null && !requested.isAfter(prior.updatedAt)
            ? prior.updatedAt.add(const Duration(microseconds: 1))
            : requested;
        final base =
            prior ??
            HabitDay.restore(
              accountId: context.owner,
              habitId: habit.id,
              localDate: calendar.localDate,
              completedAt: null,
              count: 0,
              earnedWhileDue: false,
              earnedAgainstRevisionId: null,
              recordedUtcOffsetMinutes: calendar.utcOffsetMinutes,
              updatedAt: now,
            );
        final day = base.changeCount(
          count: nextCount,
          target: target,
          at: now,
          utcOffsetMinutes: calendar.utcOffsetMinutes,
          revisionId: habit.revisionOn(calendar.localDate)!.revisionId,
        );
        return _commitDay(
          day,
          prior == null ? ChangeKind.create : ChangeKind.update,
          now,
        );
      },
    );
  }

  Future<AppResult<HabitDay>> undoHabitToday(
    String habitId, {
    String? expectedAccountId,
    String? expectedLocalDate,
  }) => _writeToday(
    habitId,
    expectedAccountId: expectedAccountId,
    expectedLocalDate: expectedLocalDate,
    body: (context) async {
      final current = context.previous;
      if (current == null || current.count == 0) {
        return AppResult.failure(
          _error(
            AppFailureCategory.validation,
            'habits.validation.not_completed',
          ),
        );
      }
      final requested = _nowUtc();
      final now = requested.isAfter(current.updatedAt)
          ? requested
          : current.updatedAt.add(const Duration(microseconds: 1));
      final day = current.undo(now, context.calendar.utcOffsetMinutes);
      final stale = await _recheck(context, expectedAccountId);
      if (stale != null) return AppResult.failure(stale);
      return _commitDay(day, ChangeKind.update, now);
    },
  );

  /// The shared scaffold of the three "today" writes: the account check, the
  /// stale-day check, then in one transaction the habit read (it must exist and
  /// not be deleted) and today's day read, before [body] decides and commits.
  Future<AppResult<HabitDay>> _writeToday(
    String habitId, {
    required String? expectedAccountId,
    required String? expectedLocalDate,
    required Future<AppResult<HabitDay>> Function(_TodayWrite context) body,
  }) async {
    final account = await _account(expectedAccountId);
    if (account.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final owner = account.valueOrNull!;
    final calendar = _localCalendar();
    if (expectedLocalDate != null && expectedLocalDate != calendar.localDate) {
      return AppResult.failure(_staleDay());
    }
    return _repository.runInTransaction(() async {
      final habitResult = await _repository.readHabit(
        accountId: owner,
        habitId: habitId,
      );
      if (habitResult.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final habit = habitResult.valueOrNull;
      if (habit == null || habit.isDeleted) {
        return AppResult.failure(
          _error(AppFailureCategory.notFound, 'habits.error.not_found'),
        );
      }
      final previous = await _repository.readDay(
        accountId: owner,
        habitId: habitId,
        localDate: calendar.localDate,
      );
      if (previous.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      return body(
        _TodayWrite(
          owner: owner,
          calendar: calendar,
          habit: habit,
          previous: previous.valueOrNull,
        ),
      );
    });
  }

  /// A failure when the account or the local day changed while the write was
  /// being prepared; null when it is still safe to commit.
  Future<AppFailure?> _recheck(
    _TodayWrite context,
    String? expectedAccountId,
  ) async {
    final checked = await _account(expectedAccountId);
    if (checked.valueOrNull != context.owner) {
      return _error(AppFailureCategory.authorization, 'habits.error.account');
    }
    if (_localCalendar().localDate != context.calendar.localDate) {
      return _staleDay();
    }
    return null;
  }

  Future<AppResult<HabitDay>> _commitDay(
    HabitDay day,
    ChangeKind kind,
    DateTime queuedAt,
  ) async {
    final commit = await _repository.commitDay(
      HabitDayWriteRequest(
        day: day,
        operationId: _nextOperationId(),
        kind: kind,
        queuedAt: queuedAt,
      ),
    );
    final failure = commit.failureOrNull;
    return failure == null
        ? AppResult.success(day)
        : AppResult.failure(failure);
  }

  AppFailure _staleDay() =>
      _error(AppFailureCategory.validation, 'habits.validation.stale_day');

  Future<AppResult<String>> _account(String? expectedAccountId) async {
    final context = await _session.obtainSyncContext();
    final accountId = context.valueOrNull?.accountId;
    if (accountId == null ||
        accountId.isEmpty ||
        (expectedAccountId != null && accountId != expectedAccountId)) {
      return AppResult.failure(
        _error(AppFailureCategory.authorization, 'habits.error.account'),
      );
    }
    return AppResult.success(accountId);
  }

  AppFailure _error(AppFailureCategory category, String key) =>
      AppFailure.recoverable(
        category: category,
        messageKey: key,
        occurredAt: _nowUtc(),
      );

  static DateTime _systemUtc() => DateTime.now().toUtc();
  static ({String localDate, int utcOffsetMinutes}) _systemCalendar() {
    final now = DateTime.now();
    return (
      localDate: habitLocalDate(now),
      utcOffsetMinutes: now.timeZoneOffset.inMinutes,
    );
  }

  static String _newUuid() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

/// What a "today" write has read before it decides: the owner, the local
/// calendar it started on, the live habit and today's day record (if any).
final class _TodayWrite {
  const _TodayWrite({
    required this.owner,
    required this.calendar,
    required this.habit,
    required this.previous,
  });
  final String owner;
  final ({String localDate, int utcOffsetMinutes}) calendar;
  final Habit habit;
  final HabitDay? previous;
}
