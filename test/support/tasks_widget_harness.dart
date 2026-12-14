/// A widget-test harness for the Tasks screen: an in-memory task repository,
/// award ledger and completion unit of work behind the real cubit, and a
/// `pump` that mounts the screen in the Achieve world with the app's themes.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/tasks_strings_adapter.dart';
import 'package:namma_project/app/routing/owner_entry_intent.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/core/application/navigation/owner_entry_intent.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_completion_unit_of_work.dart';
import 'package:namma_project/features/tasks/application/task_placement_names.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
import 'package:namma_project/features/tasks/presentation/tasks_cubit.dart';
import 'package:namma_project/features/tasks/presentation/tasks_screen.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

import 'tasks_sync_driver.dart';
import 'tasks_test_support.dart';

/// A task on the test clock's day (2026-10-08) unless [scheduledDate] says
/// otherwise.
Task testTask({
  required String id,
  String? title,
  String? description,
  DateTime? scheduledDate,
  bool noDate = false,
  TaskPlacement? placement,
  DateTime? scheduledTime,
  DateTime? targetDeadline,
  TaskCategory category = TaskCategory.work,
  EisenhowerQuadrant quadrant = EisenhowerQuadrant.urgentImportant,
  List<ChecklistItem> checklistItems = const <ChecklistItem>[],
  DateTime? completedAt,
  int? durationMinutes,
}) => Task.create(
  id: id,
  accountId: kTasksTestAccountA,
  title: title ?? id,
  description: description,
  scheduledDate: noDate ? null : scheduledDate ?? DateTime(2026, 10, 8),
  placement: placement,
  scheduledTime: scheduledTime,
  targetDeadline: targetDeadline,
  targetDeadlineUtcOffsetMinutes: targetDeadline == null ? null : 0,
  category: category,
  quadrant: quadrant,
  checklistItems: checklistItems,
  completedAt: completedAt,
  estimatedDurationMinutes: durationMinutes,
  createdAt: DateTime.utc(2026, 10),
  updatedAt: completedAt ?? DateTime.utc(2026, 10),
);

/// The cubit, its in-memory ports and a way to mount the screen.
final class TasksWidgetHarness {
  /// [driveSync] wires the cubit to a [TasksSyncDriver] so a test can push
  /// sync snapshots through [sync].
  TasksWidgetHarness({
    CloudSessionPort? session,
    bool driveSync = false,
    TaskPlacementNamesSource? projectNames,
  }) {
    if (driveSync) sync = TasksSyncDriver();
    this.session = session ?? const FixedSession(kTasksTestAccountA);
    repository = FakeTaskRepository();
    awardLedger = FakeAwardLedger();
    unitOfWork = FakeCompletionUnitOfWork(repository, awardLedger);
    final ids = TasksTestIds();
    cubit = TasksCubit(
      repository: repository,
      commands: TaskCommands(
        repository: repository,
        session: this.session,
        nowUtc: clock.utcNow,
        localDate: clock.localDate,
        nextTaskId: ids.nextTaskId,
        nextOperationId: ids.nextOperationId,
        nextChecklistItemId: ids.nextTaskId,
      ),
      completionService: TaskCompletionService(
        repository: repository,
        unitOfWork: unitOfWork,
        session: this.session,
        nowUtc: clock.utcNow,
        nextOperationId: ids.nextOperationId,
      ),
      awardLedger: awardLedger,
      localDate: clock.localDate,
      nowUtc: clock.utcNow,
      syncService: sync?.service,
      projectNames: projectNames,
    );
  }

  TasksSyncDriver? sync;

  final TasksTestClock clock = TasksTestClock();
  late final CloudSessionPort session;
  late final FakeTaskRepository repository;
  late final FakeAwardLedger awardLedger;
  late final FakeCompletionUnitOfWork unitOfWork;
  late final TasksCubit cubit;

  Future<void> dispose() async {
    if (!cubit.isClosed) await cubit.close();
    await sync?.dispose();
    await repository.close();
    await awardLedger.close();
  }

  /// Mounts the Tasks screen. [size] is the window, [locale] the language
  /// ('ar' is right to left), [textScale] the
  /// user's text size.
  Future<void> pump(
    WidgetTester tester, {
    String? accountId = kTasksTestAccountA,
    Size size = const Size(390, 844),
    Locale locale = const Locale('en'),
    double textScale = 1,
    OwnerEntryIntent? entryIntent,
    OpenProjectRequest? openProject,
    TasksView view = TasksView.list,
    CloudSessionPort? sessionOverride,
    TasksProjectsSide? projectsSide,
    TasksSideStore? sideStore,
    TasksSoundControl? sound,
    int Function(int minutes)? focusSessionsFor,
    TaskFocusPlan Function()? focusDefaults,
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: AppTheme.namaa,
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        home: AppWorldTheme(
          world: AppWorld.achieve,
          child: TasksScreen(
            cubit: cubit,
            accountId: accountId,
            stringsResolver: resolveTasksStrings,
            session: sessionOverride ?? session,
            entryIntent: entryIntent,
            openProject: openProject,
            view: view,
            projectsSide: projectsSide,
            sideStore: sideStore,
            sound: sound,
            focusSessionsFor: focusSessionsFor,
            focusDefaults: focusDefaults,
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
}

/// A session that is always signed in as [accountId].
final class FixedSession implements CloudSessionPort {
  const FixedSession(this.accountId);

  final String accountId;

  @override
  Future<AppResult<void>> initialize() async => AppResult<void>.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult<CloudSyncContext>.success(
        CloudSyncContext(accountId: accountId),
      );

  @override
  Stream<CloudSessionSnapshot> observeSession() =>
      Stream<CloudSessionSnapshot>.value(
        CloudSessionSnapshot(
          status: CloudSessionStatus.signedIn,
          accountId: accountId,
        ),
      );
}

/// A session whose account the test can switch.
final class MutableSession implements CloudSessionPort {
  MutableSession(this.accountId);

  String accountId;
  final _changes = StreamController<CloudSessionSnapshot>.broadcast(sync: true);

  void switchTo(String id) {
    accountId = id;
    _changes.add(
      CloudSessionSnapshot(status: CloudSessionStatus.signedIn, accountId: id),
    );
  }

  Future<void> close() => _changes.close();

  @override
  Future<AppResult<void>> initialize() async => AppResult<void>.success(null);

  @override
  Stream<CloudSessionSnapshot> observeSession() => _changes.stream;

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult<CloudSyncContext>.success(
        CloudSyncContext(accountId: accountId),
      );
}

AppFailure testFailure([String key = 'tasks.test.write_failed']) =>
    AppFailure.recoverable(
      category: AppFailureCategory.persistence,
      messageKey: key,
      occurredAt: DateTime.utc(2026, 10, 8),
    );

final class FakeTaskRepository implements TaskRepository {
  final StreamController<List<Task>> _controller =
      StreamController<List<Task>>.broadcast(sync: true);
  final StreamController<List<TaskConflictRecord>> _conflicts =
      StreamController<List<TaskConflictRecord>>.broadcast(sync: true);
  final Map<String, Task> _stored = <String, Task>{};
  int watchCount = 0;

  /// While set, the first list of tasks is held back until it completes, so a
  /// test can look at the loading state.
  Completer<void>? gate;

  /// Refuses a write when this returns true for it.
  bool Function(TaskWriteRequest request)? failWhen;

  /// Every write that reached the store, in order.
  final List<TaskWriteRequest> writes = <TaskWriteRequest>[];

  List<Task> get stored => _stored.values.toList(growable: false);
  List<Task> get tasks => stored.where((task) => !task.isDeleted).toList();
  Task task(String id) =>
      _projectTasks.where((held) => held.id == id).firstOrNull ??
      _stored['$kTasksTestAccountA/$id']!;

  void replace(List<Task> tasks) {
    _stored
      ..clear()
      ..addEntries(
        tasks.map((task) => MapEntry('${task.accountId}/${task.id}', task)),
      );
  }

  void emitConflicts(List<TaskConflictRecord> conflicts) =>
      _conflicts.add(conflicts);

  /// The project tasks the repository holds (011); they never mix with the
  /// standalone ones.
  List<Task> _projectTasks = const <Task>[];
  final StreamController<List<Task>> _projectController =
      StreamController<List<Task>>.broadcast(sync: true);

  void replaceProjectTasks(List<Task> tasks) {
    _projectTasks = tasks;
    _projectController.add(tasks);
  }

  Future<void> close() async {
    await _controller.close();
    await _conflicts.close();
    await _projectController.close();
  }

  void _emit(String accountId) => _controller.add(
    stored.where((task) => task.accountId == accountId).toList(),
  );

  @override
  Stream<List<TaskConflictRecord>> watchConflicts(String accountId) =>
      _conflicts.stream;

  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) => action();

  @override
  Future<AppResult<void>> applyInboundTask(Task task) async {
    _stored['${task.accountId}/${task.id}'] = task;
    _emit(task.accountId);
    return AppResult<void>.success(null);
  }

  @override
  Future<AppResult<void>> commitTask(TaskWriteRequest request) async {
    if (failWhen?.call(request) ?? false) {
      return AppResult<void>.failure(testFailure());
    }
    writes.add(request);
    final task = request.task;
    if (task.placement != null) {
      // A project task lives in its own list and stream.
      replaceProjectTasks([
        for (final held in _projectTasks)
          if (held.id != task.id) held,
        task,
      ]);
      return AppResult<void>.success(null);
    }
    _stored['${task.accountId}/${task.id}'] = task;
    _emit(task.accountId);
    return AppResult<void>.success(null);
  }

  @override
  Future<AppResult<bool>> hasPendingChange({
    required String accountId,
    required String taskId,
  }) async => AppResult<bool>.success(false);

  @override
  Future<AppResult<Task?>> readTask({
    required String accountId,
    required String taskId,
  }) async => AppResult<Task?>.success(
    _stored['$accountId/$taskId'] ??
        _projectTasks.where((task) => task.id == taskId).firstOrNull,
  );

  @override
  Stream<List<Task>> watchProjectTasks(String accountId) =>
      Stream<List<Task>>.multi((controller) {
        controller.add(_projectTasks);
        final subscription = _projectController.stream.listen(controller.add);
        controller.onCancel = subscription.cancel;
      });

  @override
  Stream<List<Task>> watchTasks(String accountId) {
    watchCount++;
    return Stream<List<Task>>.multi((controller) async {
      await gate?.future;
      controller.add(
        stored.where((task) => task.accountId == accountId).toList(),
      );
      final subscription = _controller.stream.listen(controller.add);
      controller.onCancel = subscription.cancel;
    });
  }
}

final class FakeCompletionUnitOfWork implements TaskCompletionUnitOfWork {
  FakeCompletionUnitOfWork(this.repository, this.awardLedger);

  final FakeTaskRepository repository;
  final FakeAwardLedger awardLedger;

  /// Refuses the next completion or reopening with this failure.
  AppFailure? failure;

  @override
  Future<AppResult<void>> commit(TaskCompletionCommit request) async {
    final refused = failure;
    if (refused != null) return AppResult<void>.failure(refused);
    final award = request.firstAward;
    if (award != null) {
      final awardResult = await awardLedger.insertOnce(award);
      if (awardResult.failureOrNull != null) {
        return AppResult<void>.failure(awardResult.failureOrNull!);
      }
    }
    return repository.commitTask(
      TaskWriteRequest(
        task: request.task,
        operationId: request.operationId,
        kind: ChangeKind.update,
        queuedAt: request.queuedAt,
      ),
    );
  }
}

final class FakeAwardLedger implements AwardLedgerPort {
  final Map<String, TaskCompletionAward> _stored =
      <String, TaskCompletionAward>{};
  final StreamController<List<TaskCompletionAward>> _controller =
      StreamController<List<TaskCompletionAward>>.broadcast(sync: true);

  List<TaskCompletionAward> get awards =>
      _stored.values.toList(growable: false);

  Future<void> close() => _controller.close();

  /// Records an award as if an earlier completion had earned it.
  void seed(TaskCompletionAward award) => _stored[award.uniqueKey] = award;

  void _emit(String accountId) => _controller.add(
    awards.where((award) => award.accountId == accountId).toList(),
  );

  @override
  Future<AppResult<AwardInsertOutcome>> insertOnce(
    TaskCompletionAward award,
  ) async {
    final previous = _stored.putIfAbsent(award.uniqueKey, () => award);
    _emit(award.accountId);
    return AppResult<AwardInsertOutcome>.success(
      identical(previous, award)
          ? AwardInsertOutcome.inserted
          : AwardInsertOutcome.alreadyExists,
    );
  }

  @override
  Future<AppResult<void>> applyRemoteAward(TaskCompletionAward award) async {
    _stored[award.uniqueKey] = award;
    _emit(award.accountId);
    return AppResult<void>.success(null);
  }

  @override
  Future<AppResult<TaskCompletionAward?>> readAward({
    required String accountId,
    required String source,
    required String sourceId,
  }) async => AppResult<TaskCompletionAward?>.success(
    _stored['$accountId/$source/$sourceId'],
  );

  @override
  Stream<List<TaskCompletionAward>> watchAwards(String accountId) =>
      Stream<List<TaskCompletionAward>>.multi((controller) {
        controller.add(
          awards
              .where((award) => award.accountId == accountId)
              .toList(growable: false),
        );
        final subscription = _controller.stream.listen(controller.add);
        controller.onCancel = subscription.cancel;
      });
}
