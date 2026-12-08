# Focus application contract

References: [data-model](../data-model.md), [research](../research.md). All names are planned. Ports live in `lib/features/focus/application/`; their adapters in `lib/features/focus/data/` (or `lib/core/data/local/` for the unit of work, as for Qiyam).

## Ports

### `FocusClockPort`

```text
DateTime nowUtc()
int localOffsetMinutesAt(DateTime utc)   // the device's offset at that instant
String localDateAt(DateTime utc)         // 'YYYY-MM-DD' in the device's zone
```

The single source of time for every transition and command. Tests use a fake.

### `FocusIdentityPort`

`String newSessionId()` and `String newOperationId()`: UUIDv4 through the existing `uuid` package.

### `FocusTimerStatePort` (device state)

```text
Future<AppResult<FocusTimerSnapshot?>> read()  // null when absent or invalid; a failed read is a failure
Future<AppResult<void>> save(FocusTimerSnapshot snapshot)
Future<AppResult<void>> clear()
Future<bool> readChimeMuted();  Future<void> saveChimeMuted(bool)
Future<bool> readFloatingTimer(); Future<void> saveFloatingTimer(bool)
Future<bool> readNotificationsAsked(); Future<void> markNotificationsAsked()
```

Implemented by `PreferenceFocusTimerStore` over `LocalStorePort` (keys in the data model). A failed write keeps the choice for this run only and is not shown as an error, as `LocalIntroStore` does. A failed read of the timer state is not "no timer": the service does not become ready, so a new start can never replace a stored run. The page shows its error state, and "try again" reads again.

### `FocusSessionRepository`

```text
Stream<List<FocusHistoryEntry>> watchHistory(owner, {int limit = 50})   // newest first
Future<AppResult<List<FocusHistoryEntry>>> historyPage(owner, {required FocusHistoryCursor before, int limit = 50})
Stream<FocusTotals> watchTotals(owner)
Stream<FocusDay> watchDay(owner, String localDate)
Future<AppResult<FocusHistoryEntry?>> read(owner, sessionId)   // the session and its award amount
```

Read-only for the UI. Implemented by `DriftFocusSessionRepository` (indexed reads, one aggregate query for the totals).

### `FocusCompletionCommitPort`

```text
Future<AppResult<FocusCompletionOutcome>> commit(FocusCompletionRequest request)
  request: session (FocusSession), operationId, nextTimer (FocusTimerSnapshot)
  outcome: recorded(xp) | alreadyRecorded(xp)
```

Implemented by `DriftFocusUnitOfWork` (`lib/core/data/local/focus_unit_of_work.dart`): the one-transaction completion in the data model (session, capped provisional award, outbox, next timer state). It is the only writer of sessions apart from the inbound reader.

### `FocusTasksPort`

```text
Stream<List<FocusTaskOption>> watchOpenTasks(owner)   // not completed, not deleted, Tasks order
Future<AppResult<FocusTaskOption?>> readTask(owner, taskId)   // null when deleted or missing
```

`FocusTaskOption`: `id`, `title`, `scheduledDate` (the local day), `scheduledTime` (or null) and `doFirst` (the «افعل أولاً» quadrant). The extra fields feed the picker's meta line (owner decision 2026-12-02, see focus-ui.md).

Implemented by `TasksFocusAdapter` over `TaskRepository` (Tasks application). It has no write method (FR-014). In a debug preview run, `FocusPreviewTasks` (composition) reads the Tasks preview owner's tasks for the Focus preview owner.

### `FocusAlertPort` (device notification, FR-021)

```text
Future<FocusAlertPermission> requestPermissionOnce()   // granted | denied | unsupported
Future<void> scheduleEnd({required DateTime endsAtUtc, required FocusMode mode, required String title})
Future<void> cancel()
Future<void> dismissShown()   // removes a notification that was already shown
bool get schedulesWhenClosed  // false on Linux
```

Implemented by `LocalNotificationFocusAlerts` (`flutter_local_notifications`, pending owner approval D1). One fixed notification ID. The first-start permission request is awaited inside the service's command queue (the OS shows it as a modal dialog). Under `flutter test` (`FLUTTER_TEST` set) and in the test environment, composition uses a no-op notifications client, so no test touches the platform plugin. Every method swallows platform errors (the timer never fails because of a notification). The title comes from `FocusStrings` at scheduling time.

### `FocusDisplayPort` (full-screen timer, FR-025)

```text
Future<void> enterFullscreen()   // keep the screen awake; window full screen (desktop) or immersive bars (phone)
Future<void> exitFullscreen()    // restore everything enterFullscreen changed
```

Application code, no Flutter import. Both calls are idempotent and never throw. Implemented in `lib/features/focus/data/system_focus_display.dart` by `SystemFocusDisplay` over a seam, `FocusDisplayClient` (`setWakelock`, `isWindowFullscreen`, `setWindowFullscreen`, `setImmersive`), whose real implementation `PluginFocusDisplayClient` uses `wakelock_plus`, `window_manager` (desktop only; `main.dart` calls `windowManager.ensureInitialized()` on Windows, macOS and Linux before `runApp`) and `SystemChrome.setEnabledSystemUIMode` (`immersiveSticky` in, `edgeToEdge` out). It keeps the wake lock on everywhere, the window full screen only on desktop (a window that was already full screen stays so), the system bars only on a phone, and changes no orientation (the app locks none). Each step is isolated, so one that fails never blocks the others, and calls are serialized so a quick enter then exit never interleaves. `NoopFocusDisplay` does nothing. Composition (`configure_dependencies.dart`) registers the no-op under `FoundationEnvironment.test` or `FLUTTER_TEST`, otherwise the real one; a test can pass `focusDisplayOverride`.

### `FocusChimePort`

`Future<void> play()`: implemented by `AssetFocusChime` (the audio package, pending D1). Failures are ignored.

## Domain transitions (`FocusTimer`, pure)

```text
FocusTimer.initial()                                   // focus, p25_5, idle 25:00
start(now, sessionId?) / pause(now) / resume(now)
reset() / skip() / selectMode(mode) / selectPreset(preset)
setCustomLengths(lengths)   // FR-024: preset custom, stops to idle at the full length of the current mode, keeps the task link; unchanged when already custom with equal lengths and idle
nudge(delta: +1|-1, now) -> FocusTimer?                // null when not allowed
linkTask(FocusTaskLink?)
completeAt(plannedEnd) -> (FocusTimer next, FocusCompletion? focusCompletion)
```

- Each returns a new value; invalid transitions (pause when idle, resume when running) return the same value.
- `completeAt` returns a `FocusCompletion` (session ID, length, task link, completed instant) only for a focus run.

## `FocusTimerService` (application, one per app)

The single in-process authority for the running timer. It is created by composition at start-up and shared by the Focus page, the floating timer and the overview adapter.

```text
Stream<FocusTimerView> get state        // emits on transitions only, never per second
FocusTimerView get current
Future<void> start() / pause() / resume() / reset() / skip()
Future<void> nudge(int deltaMinutes)
Future<void> selectMode(FocusMode) / selectPreset(FocusPreset)
Future<void> setCustomLengths(FocusLengths)   // FR-024, a control like selectPreset
Future<void> linkTask(FocusTaskOption?)
Future<void> setChimeMuted(bool) / setFloatingTimer(bool)
Future<void> setAppForeground(bool foreground)  // default true; set by the app lifecycle listener; completes when the end alert is adjusted
Stream<FocusEvent> get events           // completed(xp, mode), modeChanged(mode, minutes), permissionDenied, saveFailed
```

`FocusTimerView`: the `FocusTimer` value, the owner, `chimeMuted`, `floatingTimer`, `lengths` and `canNudgeUp(now)` / `canNudgeDown(now)`. The nudge checks take the current instant: for a running timer the remaining time changes as time passes, and the view is emitted on transitions only, so the page asks again on each countdown tick.

- **Task link** (`linkTask`). It never changes the timer. Linking the task that is already linked (same ID and title) saves and emits nothing. On a running timer that is already due it completes the run first, as the controls do, then links on the next state. The page disables the field at 00:00 and after a failed save.
- **Controls** (`reset`, `skip`, `selectMode`, `selectPreset`, `setCustomLengths`, `nudge`). A control that changes nothing (the same value, or a refused nudge) saves and emits nothing. A control on a running timer that is already due is not applied: the run is completed first, as `pause()` does, because a focus that reached zero is always recorded (FR-008). The page disables these controls at 00:00 and after a failed save, as the canvas does. A nudge while running re-arms the end timer; the others cancel it. Only an applied `selectMode` or `skip` that changes the mode sends `modeChanged`, which the page announces («تم اختيار الاستراحة القصيرة، 5 دقائق»); completions, restores and the other controls never send it.

At a live completion, in the foreground (resumed) only the chime plays: a shown notification is dismissed. In the background (inactive, hidden, paused or closed) only the device notification plays, with no chime (FR-021). So `setAppForeground(false)` is called on inactive and on hide, and `true` on resume, before `recheck()`. The end alert follows the same rule so the two sounds never overlap: it is scheduled only while the app is in the background (when `setAppForeground(false)` finds a running timer whose planned end is in the future, and at start, resume, restore and recheck while already in the background), and a pending alert is cancelled when `setAppForeground(true)` is called. Start, resume, restore and recheck in the foreground schedule nothing. Pause, reset, skip, sign-out and account switch still cancel it. On desktop the app awaits `setAppForeground(false)` in `AppLifecycleListener.onExitRequested`, so closing the window in the foreground still schedules the alert before the process exits. The Darwin details keep alert, banner, list and badge presentation off and set `presentSound: true`, so the background notification carries the default sound.

Behavior:
- **Owner scope.** It observes `CloudSessionPort.observeSession()` (or the preview owner). On an owner change it cancels the alert, clears the stored state, drops any running session without recording, and restores the new owner's stored state (normally none). Results from an earlier owner generation are discarded, as in the Qiyam Cubit.
- **Session status.** Only `signedOut` or a different account ID is an owner change. `unknown` and a stream error change nothing and clear nothing: Supabase can report `unknown` while the app starts.
- **Restore.** Read the stored state when the owner is resolved. On every `AppLifecycleState.resumed`, check the timer in memory again without reading: after a failed save, the stored copy is older. (If the first read failed, resume reads again.) In both cases: if a focus run is due, call `CompleteFocusSession` at its planned end; if a break is due, move to focus, idle; if still running, arm the end timer and, while in the background, reschedule the alert.
- **One at a time.** Owner changes, restores, user actions and the end timer run in one queue, so a save can never land after a completion and bring an old state back.
- **Silent completions.** A completion found by a restore or a resume check, or more than 5 s after the planned end, is recorded without the chime and without a `completed` event.
- **End timer.** One `Timer` toward `plannedEndUtc`, never armed for more than 10 s at a time: a timer measures elapsed time, so after the device sleeps or its clock moves forward it could otherwise wait long after the planned end while the page shows 00:00. When it fires it re-reads the clock and completes only when due, or arms again. It never emits by itself.
- **Every transition** saves the snapshot through `FocusTimerStatePort` and then emits. Start also calls `requestPermissionOnce()` the first time on the device.
- **Chime.** After a live completion (at most 5 s after the planned end), when not muted and while the app is in the foreground (resumed), `FocusChimePort.play()`.

## Commands

### `CompleteFocusSession(owner, timer, completedAt)`

1. Check the owner is current and the run is a due focus run with a session ID.
2. Resolve the task title: `FocusTasksPort.readTask`; keep the snapshot when the task is gone or the read fails (a Tasks read never blocks recording).
3. Build the `FocusSession` (length = the focus length; `localDate` and `localOffsetMinutes` from `FocusClockPort` at `completedAt`).
4. `FocusCompletionCommitPort.commit` with the next timer state (short break, idle).
5. Return `recorded(xp)` or `alreadyRecorded(xp)`, or a typed failure (`staleOwner`, `persistence`). On failure the timer state is not advanced, so the next restore retries.

### Device choices

`SetChimeMuted(bool)` and `SetFloatingTimer(bool)` save device keys and emit. They never touch account data.

## Sync service

`FocusSyncService` (`lib/features/focus/application/focus_sync_service.dart`), the same shape as `QiyamSyncService`: on sign-in and on reconnect it runs the shared outbound engine and then `FocusInboundSyncPort.receive(accountId, isCurrentScope)`, which returns `FocusInboundSummary(importedSessions, importedAwards, integrityWarnings)`. A failure is isolated to Focus. The Focus route scope builds and starts it when the page opens (as the Qiyam route does); from then on it also runs on sign-in and on reconnect.

## Cubits and lifecycle

- **`FocusCubit(owner)`** (the Focus page): combines `FocusTimerService.state`, `FocusSessionRepository.watchTotals` and `watchHistory`, and `FocusTasksPort.watchOpenTasks`. It forwards user actions to the service, loads the next history page on scroll, and turns service events into one-shot UI events (completion with XP, permission denied). Closing the page never stops the timer.
- **Full screen.** `FocusCubit` takes an optional `FocusDisplayPort` and exposes `enterFullscreen()` and `exitFullscreen()` (no-ops without a port); `close()` also calls `exitFullscreen()`, so leaving the page by any route gives the window back. The full-screen layer's visibility is `FocusScreen` state, not Cubit state, because it is a view of the same timer.
- **`FocusFloatingTimerCubit`** (the frame overlay): exposes `visible`, the mode, the status and the planned end or remaining, from `FocusTimerService.state` only.
- **Overview**: `OverviewCubit` reads `OverviewFocusPort` (see [focus-ui.md](focus-ui.md)); it never imports Focus presentation or data.

## Overview port (owned by the overview)

```text
abstract interface class OverviewFocusPort {
  Stream<OverviewFocus> watchFocus(String ownerId, {required String localDate});
}
OverviewFocus: todaySessions, todayMinutes, live (OverviewFocusTimer?: mode, running|paused, plannedEndUtc?, remaining?)
```

Implemented by `FocusOverviewAdapter` (`lib/features/achieve_overview/data/`) through `FocusSessionRepository.watchDay` and `FocusTimerService.state`.

Phase 7: `watchFocus` takes the local date (`yyyy-MM-dd`) from the overview, which already owns the day boundary for tasks and habits; the cubit resubscribes at local midnight. If the stream fails, the cubit falls back to `OverviewFocus.empty`.

## Preview and owner boundaries

- **Debug preview owner.** The same commands and service with local persistence and awards; the outbox is never dispatched, as in 008 and 009.
- **Changing the account** discards the running timer (nothing recorded) and closes the page Cubit; no session or total of the previous owner is shown.
