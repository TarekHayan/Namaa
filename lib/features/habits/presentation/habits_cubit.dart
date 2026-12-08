import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/habits/application/habit_commands.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/application/habit_reconciliation.dart';
import 'package:namma_project/features/habits/application/habit_repository.dart';
import 'package:namma_project/features/habits/application/habit_sync_service.dart';
import 'package:namma_project/features/habits/domain/habit.dart';
import 'package:namma_project/features/habits/domain/habit_day.dart';
import 'package:namma_project/features/habits/presentation/habits_state.dart';

final class HabitsCubit extends Cubit<HabitsState> {
  HabitsCubit({
    required HabitRepository repository,
    required HabitCommands commands,
    required HabitCalendar localCalendar,
    HabitSyncService? syncService,
    HabitConflictReaderPort? conflictReader,
  }) : _repository = repository,
       _commands = commands,
       _localCalendar = localCalendar,
       _syncService = syncService,
       _conflictReader = conflictReader,
       super(const HabitsInitial());

  final HabitRepository _repository;
  final HabitCommands _commands;
  final HabitCalendar _localCalendar;
  final HabitSyncService? _syncService;
  final HabitConflictReaderPort? _conflictReader;
  StreamSubscription<List<Habit>>? _habitSubscription;
  StreamSubscription<List<HabitDay>>? _daySubscription;
  StreamSubscription<List<HabitConflictView>>? _conflictSubscription;
  StreamSubscription<HabitSyncSnapshot>? _syncSubscription;
  Timer? _dayTimer;
  List<Habit>? _habits;
  List<HabitDay>? _days;
  List<HabitConflictView> _conflicts = const [];
  HabitSyncSnapshot _syncSnapshot = const HabitSyncSnapshot(
    status: HabitSyncStatus.idle,
  );
  String? _accountId;

  /// Set by a failed source and cleared by the next [load]: the failure stays
  /// on screen instead of being replaced by a later emission of another source.
  bool _failed = false;

  /// Starts watching [accountId]'s habits. A second call for the account that
  /// is already loaded does nothing unless [force] is set (the retry after a
  /// failed load).
  Future<void> load(String accountId, {bool force = false}) async {
    if (!force && _accountId == accountId && _habitSubscription != null) {
      return;
    }
    await _habitSubscription?.cancel();
    await _daySubscription?.cancel();
    await _conflictSubscription?.cancel();
    await _syncSubscription?.cancel();
    _dayTimer?.cancel();
    _accountId = accountId;
    _failed = false;
    _habits = null;
    _days = null;
    _conflicts = const [];
    _syncSnapshot =
        _syncService?.snapshot ??
        const HabitSyncSnapshot(status: HabitSyncStatus.idle);
    emit(const HabitsLoading());
    _habitSubscription = _repository.watchHabits(accountId).listen((rows) {
      _habits = rows;
      _emitProjection();
    }, onError: _observedError);
    _daySubscription = _repository.watchDays(accountId).listen((rows) {
      _days = rows;
      _emitProjection();
    }, onError: _observedError);
    _conflictSubscription = _conflictReader?.watchConflicts(accountId).listen((
      rows,
    ) {
      _conflicts = rows;
      _emitProjection();
    }, onError: _observedError);
    _syncSubscription = _syncService?.snapshots.listen((snapshot) {
      _syncSnapshot = snapshot;
      _emitProjection();
    }, onError: _observedError);
    if (_syncService != null) {
      unawaited(_syncService.synchronizeOnHabitsEntry());
    }
    _scheduleDayChange();
  }

  Future<AppResult<Habit>> createHabit(CreateHabitInput input) =>
      _commands.createHabit(input, expectedAccountId: _accountId);

  Future<AppResult<Habit>> editHabit(EditHabitInput input) =>
      _commands.editHabit(input, expectedAccountId: _accountId);

  Future<AppResult<Habit>> deleteHabit(
    String habitId, {
    required bool confirmed,
  }) => _commands.deleteHabit(
    habitId,
    confirmed: confirmed,
    expectedAccountId: _accountId,
  );

  Future<AppResult<HabitDay>> completeToday(String habitId) =>
      _commands.completeHabitToday(habitId, expectedAccountId: _accountId);

  Future<AppResult<HabitDay>> adjustToday(String habitId, int delta) =>
      _commands.adjustHabitToday(
        habitId,
        delta: delta,
        expectedAccountId: _accountId,
      );

  Future<AppResult<HabitDay>> undoToday(String habitId) =>
      _commands.undoHabitToday(habitId, expectedAccountId: _accountId);

  void _observedError(Object error, StackTrace stackTrace) {
    if (isClosed) return;
    _failed = true;
    emit(
      HabitsFailure(
        AppFailure.recoverable(
          category: AppFailureCategory.persistence,
          messageKey: 'habits.error.load',
          occurredAt: DateTime.now().toUtc(),
        ),
      ),
    );
  }

  void _emitProjection() {
    if (isClosed ||
        _failed ||
        _accountId == null ||
        _habits == null ||
        _days == null) {
      return;
    }
    final localDate = _localCalendar().localDate;
    emit(
      HabitsReady(
        accountId: _accountId!,
        localDate: localDate,
        today: HabitQueries.today(
          accountId: _accountId!,
          localDate: localDate,
          habits: _habits!,
          days: _days!,
        ),
        syncSnapshot: _syncSnapshot,
        conflicts: List.unmodifiable(_conflicts),
      ),
    );
  }

  void resume() {
    _emitProjection();
    _scheduleDayChange();
  }

  void pause() {
    _dayTimer?.cancel();
    _dayTimer = null;
  }

  void _scheduleDayChange() {
    _dayTimer?.cancel();
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _dayTimer = Timer(next.difference(now), () {
      _emitProjection();
      if (!isClosed) _scheduleDayChange();
    });
  }

  @override
  Future<void> close() async {
    pause();
    await _habitSubscription?.cancel();
    await _daySubscription?.cancel();
    await _conflictSubscription?.cancel();
    await _syncSubscription?.cancel();
    await super.close();
  }
}
