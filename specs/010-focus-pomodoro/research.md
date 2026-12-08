# Research: Focus (Pomodoro)

Design date: 2026-11-24. Sources:
- [spec.md](spec.md) (clarified 2026-11-24) and the Constitution v2.0.1;
- `namaa_plan.md` §12;
- the prototype's `PomodoroView.tsx` (timer, presets, nudges, chime, XP formula, history);
- the shipped code: the shared XP ledger (`lib/features/xp/`), the outbox and dispatch router (`lib/core/data/sync/`), the Qiyam unit of work and sync service (`lib/core/data/local/qiyam_unit_of_work.dart`, `lib/features/qiyam/`), migrations 0015–0017 and their pgTAP tests, the encrypted Drift database (`kFoundationSchemaVersion = 11`), the «إنجاز» overview ports (`lib/features/achieve_overview/`), the app frame (`lib/app/frame/`, `AppFullScreen`), the router (`kFocusRoute` on the «قريبًا» page) and the local preferences table (`LocalStorePort`, used by `LocalIntroStore`).

Each item records the decision, the rationale and the alternatives considered. The items that needed the product owner are collected at the end under **Owner decisions**, with the owner's answers (2026-11-24).

## R1. Feature ownership: one new `focus` feature

- **Decision.** Add `lib/features/focus/` with the usual `domain`, `application`, `data` and `presentation` layers. It owns the completed sessions, the timer rules, the XP amount rule and the device timer state. It reads open tasks through its own port, and the overview reads Focus through the overview's own port.
- **Rationale.** Constitution II: one owning domain per record type. The architecture tests already enforce feature isolation; a new `test/architecture/focus_boundaries_test.dart` extends them.
- **Alternatives.**
  - Put Focus inside `tasks/`. Rejected: a session exists without a task (spec), and Tasks would own a second record type with its own XP.
  - Put the timer in `lib/app/` because the frame shows it. Rejected: the frame only hosts a widget; the rules belong to the domain.

## R2. Wall-clock timer model

- **Decision.** The timer is a pure domain value, `FocusTimer`, with no `Timer` inside it:
  - a running timer stores its **planned end** as a UTC instant; the remaining time is `plannedEnd − now`, never counted from frames or ticks (FR-005);
  - a paused or idle timer stores its **remaining duration**;
  - every transition takes `now` as an argument, so tests drive it with a fake clock.

  The application service (`FocusTimerService`) keeps one `dart:async` `Timer` set to the planned end (not a per-second timer), plus a re-check when the app resumes (`AppLifecycleState.resumed`). Widgets that show a countdown tick once per second on their own, only while they are on screen (R13).
- **Clock changes.** UTC is not affected by time-zone travel, so travel never changes the remaining time. A manual change of the device clock while a session runs moves its planned end with it (the session ends earlier or later). It is still recorded once, with its planned length, on the local date at which it ended (Edge Cases). A monotonic clock was considered and rejected below.
- **Alternatives.**
  - A monotonic `Stopwatch`. Rejected: Android's `CLOCK_MONOTONIC` and iOS's `mach_absolute_time` stop while the device sleeps, so a phone that sleeps for 25 minutes would show the wrong time (SC-002 needs ±1 s). A monotonic clock also does not survive a process restart.
  - A per-second periodic timer that decrements a counter (the naive Pomodoro). Rejected by FR-005: it drifts and stops in the background.

## R3. Device timer state and restoring a running or paused timer

- **Decision.** The timer state is kept on the device only (FR-011), in the existing encrypted key/value table `foundation_preferences` through `LocalStorePort` (the store `LocalIntroStore` uses). No schema change is needed for it.
  - One key, `focus.timer.v1`, holds a small JSON value: the owner ID, the mode, the preset, the three lengths, the status, the planned end or the remaining time, the session ID of the focus run, and the linked task (ID and title snapshot). The full shape is in [data-model.md](data-model.md).
  - Two more keys hold device choices that are not tied to an account: `focus.chime_muted` (FR-007) and `focus.floating_timer` (FR-023, default off). A third, `focus.notifications.asked`, remembers that the permission prompt was shown once (R9).
  - The state is written on every user transition (start, pause, resume, reset, skip, nudge, mode, preset, task link) and on completion.
  - **Restore.** `FocusTimerService` restores the state when the owner is resolved at app start, not when the Focus page opens, so the floating timer and the overview card are right from the first frame, and a session that ended while the app was closed is recorded at once (R4).
  - **Owner guard.** A stored state whose owner is not the current owner is discarded without recording. Sign-out and an account switch clear it, cancel the notification and record nothing (Edge Cases).
  - An unreadable or malformed value is discarded (the timer starts idle on the 25/5 preset); it never blocks the app.
- **Rationale.** The value is account-scoped (it carries a task title), and the table is inside the encrypted database (Constitution IX). A device preference is the documented home for "not synced, kept on this device" choices.
- **Alternatives.**
  - A new Drift table for the timer. Rejected: one row of device state does not need a schema or a migration (Constitution VIII).
  - `shared_preferences`. Rejected: it is unencrypted and would add a package.
  - Syncing the running timer. Rejected by FR-011.

## R4. Recording a completed session exactly once

- **Decision.** Every focus run gets a random **session ID** (UUIDv4, through the existing `uuid` package) when it starts from idle. The ID survives pause and resume, and is dropped by reset, skip, a mode or preset change, sign-out and an account switch. Completion is one local transaction, `FocusCompletionCommit` (in `lib/core/data/local/focus_unit_of_work.dart`, the same shape as `DriftQiyamUnitOfWork`):
  1. insert the session row with `INSERT OR IGNORE` on `(account_id, session_id)`;
  2. only if the row was new: insert the provisional `focus_done` award (R5) and append one outbox operation (R6);
  3. write the next timer state (the short break, ready to start) to `focus.timer.v1` in the same transaction, since the preferences table is in the same database.

  A crash before the commit leaves the old running state, so the next start completes it again; a crash after the commit leaves the new state. A second run of the same completion (a duplicate timer callback, a resume racing the end timer) finds the row and does nothing. The server is idempotent on the same session ID (R6). Together these give SC-003.
- **Session that ended while the app was closed or backgrounded.** On restore or resume, a running focus whose planned end has passed is completed **at its planned end**: `completed_at = plannedEnd`, and the local date and UTC offset are those of the device's current time-zone rules at that instant. The next state is the short break, idle (FR-006: "ready to start"), so a long absence never chains several timers. A break that ended while away just moves to focus, idle.
- **The chime** plays only when the end is observed live, at most 5 seconds late, with sound on. A completion found later (after a restart or a long background) is recorded silently; the notification already alerted the user (R9).
- **Alternatives.**
  - Record the session on the server first. Rejected: Constitution III (local first, offline).
  - A deterministic session ID from the start instant. Rejected: two devices can start at the same instant, and a random ID needs no namespace.

## R5. XP amount and the 120 XP daily cap

- **Decision: the amount.** `focusSessionXp(minutes) = max(5, round(minutes × 15 / 25))`, from the prototype and FR-010. In integers, `round(3m/5) = (6m + 5) ~/ 10` (3m/5 never ends in .5, so the rounding mode does not matter). Values: 1–2 min → 5 (the minimum), 25 → 15, 50 → 30, 180 → 108. One function in the domain (`lib/features/focus/domain/focus_xp.dart`) and one SQL function (`focus_session_xp_v1`) share test vectors.
- **Decision: the cap.** Focus awards at most **120 XP per local day** (owner decision 2026-11-24). The local day of a session is its `local_date`, the device's civil date when it completed. For a session S on day D: `award(S) = min(focusSessionXp(S.minutes), max(0, 120 − sum of the focus awards already committed for D))`. A session that gets 0 is still recorded, with a `focus_done` award row of amount 0, so "the award was decided" is explicit and replays stay no-ops.
- **Which side enforces the cap: the server is the authority, the device applies the same rule provisionally.** This follows the pattern of every existing award (008 and 009): the device inserts a provisional award in the completion transaction, and the dispatcher replaces it once with the server's canonical award.
  - **On the device**, the cap is computed in the completion transaction from the device's ledger: its own sessions for D plus any sessions of D already pulled from other devices. Offline, the user sees the right amount immediately.
  - **On the server**, `apply_focus_session_v1` computes the amount itself (the client never sends an XP amount), under a per-owner, per-day advisory lock, from the awards already committed for D, and inserts the award once (`on conflict do nothing`). The first committed session of a day is served first.
  - **One device.** Its outbox is dispatched in creation order, so the server sees its sessions in the same order and computes the same amounts: provisional and canonical are equal.
  - **Several devices.** When two devices both earn Focus XP offline on the same day and together pass 120, the server serves the sessions in arrival order and gives the later ones less (possibly 0). Their devices then lower the provisional amount to the canonical one when they settle. Across all devices the day never exceeds 120 after sync, and every device shows the same per-session XP. This downward correction is the only case where a shown award changes; it is listed for owner confirmation (D3).
- **Rationale.** Constitution VI requires one XP authority; the server is already that authority for Tasks, Prayer, Adhkar and Qiyam. A device-only cap cannot hold across devices.
- **Alternatives.**
  - The client sends its computed amount and the server trusts it within the cap. Rejected: two devices offline could each claim 120.
  - Allocate the cap by completion time instead of arrival. Rejected: a late-arriving earlier session would force the server to change awards already committed, which breaks "awarded once".
  - A per-day counter table. Rejected: a second source of truth; the sum over the ledger is the truth and is cheap (≤ ~20 rows per day).

## R6. Sync shape: append-only, immutable sessions

- **Decision.** A completed session is created once on one device and never edited or deleted (FR-012). Sync follows the 008/009 RPC pattern, without the parts that only mutable records need:
  - **Entity type** `focus_session` in the outbox (`pending_changes`), kind `create` only, registered in `EntityDispatchRouter` as a new optional `focusAdapter`.
  - **Operation ID**: a UUIDv4 created in the completion transaction and stored with the outbox row, stable across retries. There is exactly one operation per session.
  - **RPC** `apply_focus_session_v1` (migration `0018_focus_sessions.sql`), with an operation receipt keyed by `(owner, operation_id)` and a fingerprint of the semantic fields: the same fingerprint replays the stored outcome; a reused operation ID with different content is rejected with no side effect, as in 0015–0017.
  - **Session identity.** An existing `(owner, session_id)` with identical content is convergence (the stored outcome is returned and a receipt written). The same session ID with **different** content cannot happen legitimately (one device creates it, nothing edits it), so it is rejected as an integrity error with no side effect.
  - **No conflict records.** Constitution IV's newest-wins-with-visible-conflict rule applies when "versions of the same synchronized record conflict". An immutable, single-writer record has exactly one version, so there is nothing to choose between and nothing to retain; the integrity rejection above guards the only way a second version could appear. So 0018 has no `focus_conflicts` table, no `base_updated_at` and no descriptor tie-break.
  - **Server validation**: `duration_minutes` in 1–180; `local_date` at most 2 days after the server's current UTC date (as 0015); `local_date` equal to the civil date of `completed_at + local_offset_minutes`; the offset in −1080…1080 (as 0015); the task ID and the task title present together or absent together; the title 1–2000 code points after trimming (a sanity bound for the server; Task titles have no limit, so the device snapshots at most 2000 code points); a non-blank operation ID ≤ 128 characters.
  - **Inbound**: the Focus sync service pulls `focus_sessions` and the `focus_done` awards in owner-scoped keyset pages, restarting the pass, as the Qiyam reader does. A pulled session is inserted with `INSERT OR IGNORE`; a pulled award replaces the local one (`applyRemoteSharedAward`).
- **Alternatives.**
  - Reuse the generic `foundation_record` probe path. Rejected: no typed validation, no XP authority.
  - A conflict table "for symmetry". Rejected: Constitution VIII (no speculative structure); nothing can fill it.

## R7. Local schema v12 and remote migration 0018

- **Decision.**
  - **Local**: the encrypted Drift schema goes from v11 to v12 with one additive table, `focus_sessions`, and its indexes. `xp_awards`, `pending_changes` and `foundation_preferences` are reused. The upgrade is tested from every historical schema (v1…v11) with real fixtures, plus a fresh v12 database, a restart after upgrade and the failure/recovery path, as `adhkar_qiyam_migration_test.dart` does.
  - **Remote**: `supabase/migrations/0018_focus_sessions.sql` adds `focus_sessions`, `focus_operation_receipts`, the functions `focus_session_xp_v1` and `apply_focus_session_v1`, RLS and grants. `xp_awards` is reused with the new source `focus_done`.
  - **Shared XP value.** `XpAward` (`lib/features/xp/domain/xp_award.dart`) gains `kFocusDoneAwardSource = 'focus_done'`, accepted by the constructor for amounts 0–108 and by `fromStored`. Without the `fromStored` change, `watchSharedAwards` would throw on the first Focus row and break the side-bar points and Today.
- **Alternatives.** Changing v11 in place. Rejected: v11 shipped with 009 (merged 2026-11-18) and is on the owner's devices.

## R8. Lengths, presets and the ±1 minute nudge

- **Decision.**
  - Presets: `p25_5` (25 / 5 / 15) and `p50_10` (50 / 10 / 20); default `p25_5` (FR-003).
  - **The nudge changes the current mode's length and its remaining time by the same minute** (AS2.2): +1 needs `remaining + 1 min ≤ 180 min` and `length + 1 ≤ 180`; −1 needs `remaining − 1 min ≥ 1 min` and `length − 1 ≥ 1`. When a nudge is not possible, its button is disabled; there is no partial clamp. A nudge makes the preset `custom`; the custom lengths are the three current lengths and are kept on the device. The time already elapsed is unchanged, so the progress ring stays true.
  - **The recorded length** is the focus length, in whole minutes, when the session completes. Pause time is not counted (the planned end moves on resume).
  - Choosing a preset or a mode while a timer is running or paused stops it like reset: nothing is recorded (prototype parity). Linking a task never touches the timer.
- **Rationale.** FR-009 asks for "its focus length in minutes", and AS2.2 makes a nudge a custom length. The prototype clamps the remaining time to 60 s and records the configured length regardless of nudges; changing both together keeps lengths whole and makes the recorded length match what the user ran. Listed for owner confirmation (D4).
- **Alternatives.**
  - Record the configured length and ignore nudges (the prototype). Rejected: a +10 minute session would be recorded and rewarded as 25.
  - Record the measured focused time. Rejected: a pause-aware measurement is more state for no stated need.

## R9. Completion notification (FR-021)

- **Decision: the package.** `flutter_local_notifications` (pinned at **22.3.3**, BSD-3-Clause, publisher dexterx.dev; 23.x needs Flutter 3.44+, see D1). The constitution already lists it as the technology direction. **It is not added by this plan: adding it needs the owner's approval (D1).** The exact version is pinned at adoption after checking that it resolves with the pinned `timezone: 0.11.2` (needed for `zonedSchedule`) and with Flutter 3.41.8; if not, the adoption task stops and reports.
- **Scheduling.**
  - When a focus or break timer starts, resumes or is nudged while running, the app (re)schedules one notification with a fixed ID (one timer per device) at the planned end. Pause, reset, skip, a mode or preset change, sign-out and an account switch cancel it (FR-021). A restore at app start reschedules it if the timer is still running, so a notification lost by a reboot or an OS update comes back.
  - Texts: title «انتهت جلسة التركيز» / "Focus session finished" or «انتهت الاستراحة» / "Break finished", in the app's language at scheduling time, through ARB strings passed in by composition. No body text, no actions. Tapping it opens the app on `kFocusRoute`.
  - The domain never knows about notifications (Constitution: "domain logic MUST remain independent of notification scheduling"): the application defines `FocusAlertPort`, and `lib/features/focus/data/local_notification_focus_alerts.dart` implements it.
  - **When the app is in the foreground at the end**, the chime is the alert: on iOS and macOS the notification is scheduled with foreground presentation off; on Android and Windows the app cancels (removes) the notification right after it records a live completion. A brief flash is possible there; the spec's goal (an alert while away) is unchanged.
- **Permissions.**
  - Asked once, the first time any timer starts on the device (`focus.notifications.asked`), never at app launch.
  - **Android 13+**: `POST_NOTIFICATIONS` at runtime (`requestNotificationsPermission`). **Exact timing**: SC-006 asks for ≤ 5 s; an inexact alarm can be delayed by minutes in Doze. Exact alarms need `SCHEDULE_EXACT_ALARM`, which on Android 14+ is off by default and is granted by the user in system settings (or `USE_EXACT_ALARM`, which Google Play reserves for alarm and timer apps). This is an owner decision (D2); without it the notification is scheduled inexactly and SC-006 is not met on Android.
  - **iOS / macOS**: `requestPermissions(alert: true, sound: true)` through the Darwin settings; the app delegate registers the notification-center delegate (plugin setup).
  - **Refused or unsupported**: the timer and recording work the same; nothing is retried or nagged.
- **Platform notes (all to be verified at adoption, per target):**

  | Target | Scheduling | Setup | What to verify |
  |---|---|---|---|
  | Android | `zonedSchedule` (exact if D2 allows, else inexact) | manifest: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, the plugin's receivers, the exact-alarm permission per D2; Gradle core-library desugaring, which the plugin requires | permission prompt on 13+; the notification while backgrounded and after the app is swiped away; reboot reschedule; cancel on pause |
  | iOS | `zonedSchedule` | `AppDelegate` notification-center delegate; no background mode is needed | prompt; notification while backgrounded and after the app is killed; no banner in the foreground |
  | macOS | `zonedSchedule` | none: the plugin sets itself as the notification-center delegate when it registers (22.3.3 source), so `AppDelegate` must not set one | prompt; notification while hidden |
  | Windows | `zonedSchedule` (scheduled toast) | app name, AUMID and GUID constants for the unpackaged app. Without MSIX, `cancel(id)` removes a scheduled toast but not one already shown; `cancelAll()` clears both, so `dismissShown()` uses it here (one notification per app; from the 3.1.1 source, checked on a device in Phase 7) | toast while minimized and after the app is closed; cancel on pause |
  | Linux | no scheduling in the plugin | none beyond the plugin | `show` from the in-process end timer while the app runs unfocused; nothing when closed (FR-021: "only where the platform supports") |

- **Alternatives.**
  - `awesome_notifications`. Rejected: heavier, not in the constitution's list.
  - `local_notifier` for desktop plus another package for mobile. Rejected: two packages for one need.
  - A foreground service that keeps the countdown alive on Android. Rejected: much more platform code and a persistent notification nobody asked for.

## R10. Chime sound (FR-007)

- **Decision.**
  - **Asset.** One short chime, `assets/sounds/focus_chime.wav` (about 1 s, mono). It is synthesized for the project from the prototype's own recipe (a sine at D5 587.33 Hz, then A5 880 Hz at 0.18 s, an exponential fade to silence by 0.9 s), so it has no third-party license. WAV plays on all five targets' native players.
  - **Player.** A bundled asset needs an audio plugin; Flutter's `SystemSound` only offers a click and an "alert" that is not the bundled chime and is ignored on some targets. **Recommended: `audioplayers` 6.7.1** (6.8.x needs Flutter 3.44+, see D1) (MIT, one plugin for Android, iOS, macOS, Windows and Linux). On Linux it builds against GStreamer, so the Linux CI job adds `libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev` to its `apt-get` line. The constitution names `just_audio` instead; it needs `just_audio_windows` and `just_audio_media_kit` (libmpv) for Windows and Linux. **The package choice needs the owner's approval (D1).**
  - The player uses a short, non-exclusive audio context (iOS `ambient`, Android notification/sonification usage without taking audio focus), so it never stops the user's music.
  - **Mute** is a device choice, `focus.chime_muted` (default off: sound on), toggled on the Focus page. When muted the player is never called.
  - The application sees only `FocusChimePort.play()`; `lib/features/focus/data/asset_focus_chime.dart` implements it. A player failure is ignored (the completion is already recorded).
- **Alternatives.**
  - The notification's sound for the foreground chime. Rejected: in the foreground the notification is suppressed (R9).
  - Synthesizing the tone at runtime. Rejected: no portable Flutter API for raw audio without a plugin either.

## R11. The floating timer in the app frame (FR-023)

- **Decision.**
  - `AppFrameServices` (in `lib/app/routing/app_router.dart`) gains an optional `WidgetBuilder? focusOverlay`, built by composition from `FocusFloatingTimer` (Focus presentation) bound to the shared `FocusTimerService`.
  - `AppFrame` places it in `_PageArea`'s `Stack`, at the bottom **end** corner of the page area (`PositionedDirectional`, `end` and `bottom` = `AppSpacing.s4` plus the safe-area inset). The page area excludes the bottom bar, the rail and the side bar, so the timer never covers the navigation. The world's main actions (`AppNewButton` and the like) are pinned at the top of their pages, so the bottom corner covers only scrollable content.
  - **Hidden** when the location is `kFocusRoute`, when any `AppFullScreen` is active (the frame's `_fullScreen` counter: the Adhkar reader and the map editor), when the option is off, and when the timer is idle. Shown when a focus or break timer is running or paused, on every other page of every world, Home included.
  - It shows the mode icon, the remaining time (it ticks once per second while visible) and a paused mark. Tapping it calls `go(kFocusRoute)`. It is a single compact pill (48 px tall minimum, the touch target), sized with the text scale and clamped like the navigation labels.
- **Alternatives.**
  - An `OverlayEntry` above the whole app. Rejected: it would float over the navigation and the sheets.
  - Showing it inside each page. Rejected: pages never draw frame elements (AGENTS.md §5).
  - Draggable placement. Not in the spec.

## R12. The overview Focus card (FR-022)

- **Decision.**
  - A new port in the overview, `OverviewFocusPort` (`lib/features/achieve_overview/application/overview_ports.dart`): `Stream<OverviewFocus> watchFocus(String ownerId)`. `OverviewFocus` carries today's completed sessions and minutes and an optional live timer (mode, status, planned end or remaining).
  - Its adapter, `lib/features/achieve_overview/data/focus_overview_adapter.dart`, reads Focus only through `focus/application` (`FocusHistoryQuery.watchDay` and `FocusTimerService.state`). The overview never stores a copy (FR-022). `test/architecture/achieve_overview_boundaries_test.dart` adds `focus` to the features its data adapters may read (application and domain only) and `focusSessions` to the storage names it forbids.
  - `OverviewScope` gains `focusOwnerId`. `OverviewCubit` subscribes like the other three sources and recomputes "today" at its existing midnight timer.
  - The card replaces the «قريبًا» pill: today's sessions and minutes; while a timer runs or is paused, its mode and remaining time; the whole card opens `kFocusRoute` with `go`.
  - The live countdown uses the shared countdown text (R13), not a per-second stream from the port.
- **Alternatives.** A per-second stream from the adapter. Rejected: needless Cubit emissions; the end instant is enough.

## R13. One countdown text, three places

- **Decision.** `lib/app/widgets/app_countdown_text.dart`: given an end instant (or a fixed remaining duration when paused), it shows `mm:ss` (or `h:mm:ss` from 60 minutes) with Latin digits (owner decision 2026-11-18) (`app_digits.dart`) and repaints once per second only while it is mounted and ticking. The Focus page, the floating timer and the overview card use it. Three real users justify one shared widget (AGENTS.md "Shared UI").
- **Accessibility (FR-020).**
  - The visible digits are excluded from semantics. The countdown's semantic value is "n minutes left" (or "less than a minute left"), updated only when the minute changes, and it is **not** a live region, so a screen reader reads it only when focused.
  - Announcements are made once, on state changes only: started, paused, resumed, mode changed and completed (`SemanticsService.announce`, localized).
  - Every control is a focusable button with a label (start/pause, reset, skip, ±1 minute, mute, modes, presets, task link, the floating-timer switch); Space and Enter activate the focused control (standard Material behavior). No global shortcuts are added.
- **Alternatives.** A live region on the countdown. Rejected: it would announce every second.

## R14. The task link (FR-013, FR-014)

- **Decision.**
  - `FocusTasksPort` (Focus application) with `watchOpenTasks(owner)`, returning `FocusTaskOption(id, title, scheduledDate, scheduledTime, doFirst)` for tasks that are not completed and not deleted, in the Tasks order, and `readTask(owner, taskId)`.
  - Its adapter, `lib/features/focus/data/tasks_focus_adapter.dart`, reads `TaskRepository.watchTasks` (Tasks application), as `TasksMapLinkAdapter` and `TasksOverviewAdapter` do. It exposes no write method, so Focus cannot complete or change a task (FR-014).
  - The link is stored in the device timer state as the task ID plus a title snapshot taken when it is linked. At completion the command reads the task's current title once; if the task is gone, it keeps the snapshot. The session stores both, and the history shows the stored title forever (AS3.3).
  - The link can change or be cleared at any time before completion (FR-013).
- **Alternatives.** A foreign key from sessions to tasks. Rejected: a task can be deleted; the session must keep its title (FR-014).

## R15. Replacing the «قريبًا» Focus tab

- **Decision.**
  - `app_frame_destinations.dart`: the Focus tab drops `soon: true`.
  - `app_router.dart`: the `kFocusRoute` tab uses the same authenticated `gate` as the other tabs, with a new `_GateKind.focus`, `AuthenticatedFocusBuilder`, and the keys `kFocusRouteLoadingKey` / `kFocusRouteSignedOutKey`.
  - `app_intro_content.dart`: the «إنجاز» welcome gains the Focus line (`introAchieveLineFocus`) and a Focus tab card (`introFocusLead`, `introFocusPoint1…3`), like every other built tab.
  - Removed as replaced code: `soonFocusTitle` and `soonFocusBody` in both ARB files, and the `soon` getter of `OverviewStrings` (its ARB key `dashboardComingSoon` stays; other pages use it).
  - **Removed (D5, owner decision 2026-11-24):** Home's Focus quick hub (`today_quick_hubs.dart`) and the Focus entry of the «سكينة» overview (`prayer_track_hub.dart`), which said «قريبًا» through `dashboardComingSoonFocusTitle`, are removed with their now-unused strings. Home's sample Focus surfaces (the timeline's sample Focus block, the Pomodoro sample in the reflection card and the Focus preview metric, with its route mapping) are removed too (owner, 2026-11-24).
- **Alternatives.** Keep the «قريبًا» page behind a flag. Rejected: replaced code is removed.

## R16. Debug preview and CI placement

- **Decision.**
  - **Preview.** A debug run without an account uses `lib/app/composition/focus_preview_adapters.dart`: the same commands and local persistence under a preview owner, with nothing uploaded, as 008 and 009 do.
  - **CI.** Three integration files: `integration_test/focus_flow_test.dart`, `focus_offline_sync_test.dart` and `focus_localized_route_test.dart`. They join the Android `tasks` suite, the iOS `tasks` group and the Windows, macOS and Linux file lists of `.github/workflows/foundation-ci.yml`; the workflow `paths` gain `specs/010-focus-pomodoro/**`. `focus_offline_sync_test.dart` gets the same local-Supabase handling as `prayer_offline_sync_test.dart` in the desktop step and in `run-ios-integration-group.sh`. Hosted runs use per-run unique session and operation IDs and random past days (AGENTS.md §8).
  - The tasks group is chosen because Focus belongs to «إنجاز» and links tasks; a new mobile group would add runner time and iOS flakiness for three files.
- **Alternatives.** A new `focus` group. Rejected for the same reason as 009's R12.

## Owner decisions (answered 2026-11-24)

- **D1. New packages: approved.** `flutter_local_notifications` for FR-021 and **`audioplayers`** for the chime (FR-007). The versions first approved (≈ 23.0.4 and 6.8.1) need Flutter 3.44+, but the project and CI pin 3.41.8. On 2026-11-29 the owner chose the compatible versions, **22.3.3** and **6.7.1**, and Flutter stays on 3.41.8. Each is verified on the affected targets before adoption.
- **D2. Exact alarms on Android: approved, then reversed (owner, 2026-12-08): no exact-alarm permission; the alert is always inexact.** Earlier text: Request `SCHEDULE_EXACT_ALARM`. On Android 14+ the app links once to the system setting, after the notification permission. If the user refuses, the notification falls back to inexact delivery. `USE_EXACT_ALARM` is not used.
- **D3. The cap across devices: confirmed.** When devices together pass 120 XP for one local day, the later-synced sessions' XP is lowered to the server's amount (possibly 0). The sessions stay recorded.
- **D4. Nudges: confirmed.** ±1 minute changes the current length and the remaining time together. It is disabled at the 1 and 180 minute limits. The recorded length and its XP include the nudges.
- **D5. «قريبًا» Focus entries outside «إنجاز»: remove them.** The Focus entry in Home's quick hubs (`today_quick_hubs.dart`) and the one in the «سكينة» overview (`prayer_track_hub.dart`) are removed when Focus ships, with their now-unused strings and keys. Focus is reached from «إنجاز» only.
