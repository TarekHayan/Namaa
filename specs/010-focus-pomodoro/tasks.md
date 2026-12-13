---

description: "Task list for 010 Focus (Pomodoro) in «إنجاز»"
---

# Tasks: Focus (Pomodoro) in «إنجاز» (010)

**Branch**: `namaa/ui-worlds-foundation` (owner decision 2026-11-24: Focus is built on top of the UI-worlds work so the whole «إنجاز» world closes together). Do not cut a separate `namaa/010-*` branch unless the owner asks.

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md) (owner decisions D1–D5 answered 2026-11-24), [data-model.md](data-model.md), [contracts/](contracts/) (focus-application, focus-sync, focus-ui with the approved Claude Design canvas and its four adjustments) and [quickstart.md](quickstart.md).

**Tests**: Included. The constitution (VIII) and the plan's verification mapping require unit, widget, migration, SQL (pgTAP), architecture and device evidence. Every test task is written first and must fail before its implementation task.

**Organization**: 130 tasks in 8 phases plus Phase 7b (FR-024, custom lengths) and Phase 7c (FR-025, the full-screen timer), both added 2026-12-07, and Phase 7d (FR-026–FR-044, Mind Maps structure and look), added 2026-12-08. Each task names its exact paths, the tasks it depends on, and a completion condition you can check. Phase 7 extends User Story 1 with the parts of a running session that live outside the Focus page (FR-021 notification, FR-022 overview card, FR-023 floating timer); it is kept apart so the MVP stays small.

## Instructions for the implementing model

1. **Scope.** Work only on the phase or tasks the product owner asked for. Before editing, read the task's contract and the current target files.
2. **Read first.** Once per session, read `AGENTS.md`, `.specify/memory/constitution.md`, the spec and the plan. The contracts define behavior; this file defines order.
3. **Order.** Start a task only after its **Depends** tasks and the previous phase's checkpoint are done.
   - `[P]` means the listed files can be worked on independently once the prerequisites are done.
   - `[P]` never permits overlapping work on `foundation_database.dart`, migration 0018, the ARB files, `configure_dependencies.dart`, `app.dart`, `app_router.dart`, `app_frame.dart`, generated code, the CI workflow or `verification.md`.
4. **Tests first.** For a test task, write the named cases before the implementation and confirm they fail. Never weaken an assertion to get to green.
5. **Layers.** Domain and application code import no Flutter, Drift, Supabase, uuid, `flutter_local_notifications` or `audioplayers`. The domain never knows about notifications or sound (constitution: "domain logic MUST remain independent of notification scheduling").
   - Use `AppResult`/`AppFailure`, Cubits, the encrypted DB, the outbox and `EntityDispatchRouter`, the shared XP ledger (`SharedAwardLedgerPort`), `LocalStorePort` and the shared widgets in `lib/app/widgets/`.
   - Mirror the 009 Qiyam patterns (`qiyam_unit_of_work.dart`, `QiyamSyncService`, `SupabaseQiyamSyncAdapter`, the Qiyam reader). Do not copy Qiyam's business rules (no base version, no newest-wins, no conflict table for Focus).
6. **UI.** Build from the approved canvas (contracts/focus-ui.md) with `AppColors.of(context)` tokens and the shared `App*` widgets. Never branch on `Brightness`; ignore the canvas's light-theme variants.
7. **Strings.** Every user-facing string goes in `lib/app/l10n/app_ar.arb` and `app_en.arb`. Edit them line by line; never re-serialize them with a JSON tool. Arabic plurals use ICU `plural` with every Arabic form. Digits are Latin in both languages (`lib/app/theme/app_digits.dart`).
8. **Marking done.** Mark a task `[x]` only when its **Done** condition is true and its focused test passes. Record commands and results in `specs/010-focus-pomodoro/verification.md` at each checkpoint. Never record a pass you did not observe.
9. **Approval needed for:**
   - pushing migration 0018 to staging (`namaa_satging`);
   - committing, pushing or merging.

   Production (`rngnesbyoomuywfvncoe`) is never touched. Agents never type passwords. The owner's device checks are the owner's to report; agents never mark them.

## Fixed implementation facts

| Topic | Required decision |
|---|---|
| Timer | `FocusTimer` is a pure value. A running timer stores its planned end as a UTC instant; remaining = `plannedEndUtc − now`, floored at 0, never counted from frames (FR-005). Idle and paused store the remaining duration. `FocusTimerService` keeps one `Timer` to the planned end plus a re-check on `AppLifecycleState.resumed`; it emits on transitions only, never per second. |
| Lengths | Presets `p25_5` = 25 / 5 / 15 and `p50_10` = 50 / 10 / 20 (the spec; the canvas's 30 is overridden, focus-ui adjustment 1). Default `p25_5`. Each length is "1–180" whole minutes. |
| Nudge (D4) | ±1 minute changes the current mode's length and its remaining time together (planned end ±1 min when running). +1 needs `remaining + 1 min ≤ 180 min` and `length + 1 ≤ 180`; −1 needs `remaining − 1 min ≥ 1 min` and `length − 1 ≥ 1`. Otherwise the button is disabled (no partial clamp). A nudge makes the preset `custom`. The recorded length and its XP include the nudges. |
| Stop-like-reset | Reset, skip, choosing a mode and choosing a preset while running or paused stop the timer, drop the session ID, cancel the notification and record nothing. Skip: focus → short break idle; break → focus idle. |
| Recording | Only a focus timer that reaches zero is recorded (FR-008). Session ID = UUIDv4 created when a focus run starts from idle; operation ID = UUIDv4 created in the completion transaction. `completed_at` = the planned end. `local_date` and `local_offset_minutes` are the device's at that instant. Next state: short break, idle. A focus run found due on restore or resume is recorded silently at its planned end; a due break just moves to focus, idle. |
| Completion transaction | One Drift transaction (`DriftFocusUnitOfWork`): owner re-check; `INSERT OR IGNORE` the session; only if new: the capped provisional `focus_done` award and one `pending_changes` row (`focus_session`, `create`, `versionTimestamp = completedAt`, `baseUpdatedAt = null`); then the next timer state written to the `foundation_preferences` row `focus.timer.v1` in the same transaction. Result `recorded(xp)` or `alreadyRecorded(xp)`. |
| XP | `focusSessionXp(m) = max(5, (6 × m + 5) ~/ 10)`: 1 → 5, 2 → 5, 25 → 15, 50 → 30, 180 → 108. `kFocusDailyXpCap = 120` per local day; `cappedFocusXp(m, used) = min(focusSessionXp(m), max(0, 120 − used))`. A capped session still gets a `focus_done` row with amount 0. The server (`apply_focus_session_v1`) is the authority; the device amount is provisional and is replaced once by the canonical amount, which may be lower across devices (D3). `XpAward` accepts `focus_done` with an amount of 0–108. |
| Device state | `foundation_preferences` keys: `focus.timer.v1` (JSON v1 with `owner`, data-model.md), `focus.chime_muted` (default `false`), `focus.floating_timer` (default `false`), `focus.notifications.asked`. Never synced. A value with another owner, an unknown `v` or a field outside its rule is discarded (idle 25/5). An empty string clears a key. |
| Sync | Entity type `focus_session`, kind `create` only. RPC `apply_focus_session_v1` (migration `0018_focus_sessions.sql`) with receipts per `(owner, operation_id)` and an md5 fingerprint; locks in the order operation → session → day. Same session ID with identical content converges; different content is rejected (`22023`). No conflict table, no base version. The server rejects a `local_date` more than 2 days after its UTC date. Any RPC error is a recoverable `focus.sync.failed`; the operation is never acknowledged. |
| Notification (D1, D2) | `flutter_local_notifications`, pinned. One fixed notification ID. Titles «انتهت جلسة التركيز» / "Focus session finished" and «انتهت الاستراحة» / "Break finished"; no body, no actions; a tap opens `kFocusRoute`. Permission asked the first time a timer starts on the device. (Superseded, owner 2026-12-08: no exact alarm, always inexact.) Android: `POST_NOTIFICATIONS` on 13+, then `SCHEDULE_EXACT_ALARM` with one link to the system setting on 14+; inexact if refused; never `USE_EXACT_ALARM`. Linux: an in-process `show` only while the app runs. In the foreground the chime is the alert (Darwin: sound only, no other foreground presentation, and the alert is scheduled only in the background; Android and Windows: `dismissShown()` after a live completion). |
| Chime (D1) | `audioplayers`, pinned. One asset `assets/sounds/focus_chime.wav` synthesized from the prototype's recipe (D5 587.33 Hz, A5 880 Hz at 0.18 s, exponential fade to silence by 0.9 s). Non-exclusive audio context. Played only for a live completion (at most 5 s after the planned end) and only when not muted. Failures are ignored. |
| UI | Approved canvas https://claude.ai/artifact/Bh9u6Ubk4DPduJcj18kdVV (focus-ui.md) with its four adjustments: 50/10 long break 20; load-error text «تعذّر تحميل جلساتك. حاول مرة أخرى.» / "Could not load your sessions. Try again."; page bottom padding equal to the floating pill plus its margin while the pill shows; no light-theme variants. Route `/focus` (`kFocusRoute`) is the «التركيز» tab of «إنجاز». Tabs switch with `go`; no back arrow; device back closes the task picker first, then goes Home. |
| Out of scope | Session type, prayer awareness, a general Notifications feature or settings, a sound picker, per-day or per-week charts, and any Home/Today change beyond removing the «قريبًا» Focus entries (D5). |
| Schema | Local schema v11 → v12 (one additive table `focus_sessions`). Remote migration 0018 on top of 0017. |

## Format

`- [ ] Tnnn [P?] [USn?] Action with exact path`, followed by **Depends** and **Done**.

---

## Phase 1: Setup

**Goal**: The baseline is recorded, the two approved packages and the chime asset are adopted, and every target still builds, with no behavior change.

**Checkpoint**: `flutter pub get` resolves, `flutter analyze` and `flutter test` are unchanged from the baseline, and the platform setup builds on Windows locally (the other targets are proven by the hosted gate in T091).

- [x] T001 Create specs/010-focus-pomodoro/verification.md with the baseline: branch `namaa/ui-worlds-foundation` and its head SHA, Flutter 3.41.8 / Dart 3.11.5, local schema v11 (`kFoundationSchemaVersion = 11`), migrations 0001–0017, the owner decisions D1–D5 (research.md) and the approved canvas link (focus-ui.md), and empty SC-001…SC-006 sections.
  - **Depends**: None.
  - **Done**: Every SC is marked pending; 009 evidence is not copied; the baseline `flutter analyze` and `flutter test` results are recorded with the date.
- [x] T002 [P] Add `flutter_local_notifications` and `audioplayers` to pubspec.yaml with exact pinned versions (22.3.3 and 6.7.1, research D1 as updated on 2026-11-29), and commit the regenerated plugin registrants (linux/flutter/generated_plugin_registrant.cc and generated_plugins.cmake, macos/Flutter/GeneratedPluginRegistrant.swift, windows/flutter/generated_plugin_registrant.cc and generated_plugins.cmake).
  - **Depends**: T001.
  - **Done**:
    - `python .github/scripts/pub-get-with-retry.py` resolves with the pinned `timezone: 0.11.2` and Flutter 3.41.8. If either package does not resolve, stop and report to the owner instead of changing other pins.
    - The versions, licenses (BSD-3-Clause, MIT) and publishers are recorded in verification.md.
    - No other package is added or changed.
- [x] T003 [P] Add assets/sounds/focus_chime.wav (about 1 s, mono) synthesized from the prototype's recipe in the fixed facts, and register `assets/sounds/` in pubspec.yaml.
  - **Depends**: T001.
  - **Done**: The recipe, the exact generating command, the sample rate, the duration and the SHA-256 are recorded in verification.md; the file has no third-party content; no generator script is added to the repo unless the owner asks.
- [x] T004 Android setup for the notification plugin in android/app/src/main/AndroidManifest.xml and android/app/build.gradle.kts: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM` (D2; not `USE_EXACT_ALARM`), the plugin's `ScheduledNotificationReceiver` and `ScheduledNotificationBootReceiver`, and core-library desugaring (`isCoreLibraryDesugaringEnabled = true` plus the `coreLibraryDesugaring` dependency the plugin documents).
  - **Depends**: T002.
  - **Done**: `flutter build apk --debug` succeeds locally; the manifest diff contains exactly these permissions and receivers, recorded in verification.md.
- [x] T005 [P] Darwin setup: register the notification-center delegate in ios/Runner/AppDelegate.swift as the plugin documents. macos/Runner/AppDelegate.swift is unchanged: the plugin registers its own delegate there (research R9). Add no background mode and no entitlement.
  - **Depends**: T002.
  - **Done**: The diff is limited to the delegate registration; the build proof comes from the hosted iOS and macOS jobs (T091) and is recorded there.
- [x] T006 [P] Linux and Windows build setup: add `libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev` to the Linux `apt-get install` line in .github/workflows/foundation-ci.yml (research R10), and confirm the Windows build with both plugins.
  - **Depends**: T002.
  - **Done**: `flutter build windows --debug` succeeds locally; the Linux job's apt line contains the two packages; the CI script tests (`python -m unittest discover -s .github/scripts/tests -p "test_*.py"`) still pass.

**Checkpoint 1**: Record the commands and results in verification.md.

---

## Phase 2: Foundational (blocks every story)

**Goal**: The Focus domain values, the XP rule and source, local schema v12, migration 0018 with its pgTAP proofs, and the clock and identity ports.

**Checkpoint**: `flutter test` and `supabase test db` are green on the local stack, and the v12 migration passes every historical fixture.

### Domain values

- [x] T007 [P] Write tests in test/unit/features/focus/domain/focus_values_test.dart.
  - **Depends**: T001.
  - **Done**: They fail before T008 and cover:
    - `FocusMode` codes `focus`, `short_break`, `long_break` (parse and store, unknown rejected);
    - `FocusPreset` `p25_5` = 25 / 5 / 15, `p50_10` = 50 / 10 / 20, `custom`; default `p25_5`;
    - `FocusLengths`: each length "1–180" whole minutes; 0 and 181 rejected;
    - `FocusTaskLink`: `taskId` non-blank; `titleSnapshot` "trimmed, non-blank, at most 2000 code points" (a supplementary-plane character counts as one; a longer title is cut to 2000 code points when the snapshot is taken);
    - `FocusSession`: `durationMinutes` "1–180"; `taskId` and `taskTitle` "both present or both absent", the title "1–2000 code points after trimming"; `completedAtUtc` must be UTC; `localOffsetMinutes` "−1080…1080"; `localDate` is a strict `YYYY-MM-DD` "equal to the civil date of `completedAtUtc + localOffsetMinutes`".
- [x] T008 Implement lib/features/focus/domain/focus_mode.dart, focus_lengths.dart (`FocusLengths`, `FocusPreset`), focus_task_link.dart and focus_session.dart.
  - **Depends**: T007.
  - **Done**: T007 passes; the files import only Dart and other Focus domain files.
- [x] T009 [P] Write test/fixtures/focus/xp_vectors.json and tests in test/unit/features/focus/domain/focus_xp_test.dart.
  - **Depends**: T001.
  - **Done**: They fail before T010 and cover:
    - the amount vectors 1 → 5, 2 → 5, 25 → 15, 50 → 30, 51 → 31, 180 → 108 (read from the fixture);
    - the cap: eight 25-minute sessions on one day give 120 in total, the ninth gives 0; a 50-minute session after 100 XP gives 20; `used` above 120 still gives 0;
    - `kFocusDailyXpCap == 120`.
- [x] T010 Implement lib/features/focus/domain/focus_xp.dart (`kFocusDailyXpCap`, `focusSessionXp`, `cappedFocusXp`).
  - **Depends**: T009.
  - **Done**: T009 passes, in integer arithmetic only.
- [x] T011 [P] Extend test/unit/features/xp/xp_award_sources_test.dart and test/unit/features/today/data/xp_today_adapter_test.dart.
  - **Depends**: T001.
  - **Done**: They fail before T012 and cover:
    - `focus_done` accepted by the constructor for amounts 0–108, rejected for −1 and 109;
    - `XpAward.fromStored` accepts `focus_done` (without it `watchSharedAwards` throws on the first Focus row and breaks the side-bar points and Today);
    - `task_done` 20, `prayer_done` 10/5, `adhkar_set_done` 15 and `qiyam_done` 30 unchanged;
    - the Today XP total and the side-bar points include `focus_done` awards, a 0 award adds nothing, and nothing is counted twice.
- [x] T012 Update lib/features/xp/domain/xp_award.dart with `kFocusDoneAwardSource = 'focus_done'` in the constructor (0–108) and in `fromStored`.
  - **Depends**: T011.
  - **Done**: T011 passes, and every existing XP test passes unchanged.

### Local schema v12

- [x] T013 Write test/unit/core/data/local/focus_migration_test.dart and update test/fixtures/prayer/migrations/schema_versions.json to include v12.
  - **Depends**: T001.
  - **Done**: They fail before T014 and cover:
    - every historical v1…v11 path upgrades to v12;
    - all existing Task, Habit, Map, Prayer, Adhkar, Qiyam and My Adhkar rows, the XP ledger, the outbox, conflicts and preferences survive;
    - a fresh v12 database has `focus_sessions` with its two indexes;
    - an injected failure in the v12 step leaves v11 readable through the journal and recovery path;
    - a restart after the upgrade works.
- [x] T014 Add the `FocusSessions` table to lib/core/data/local/foundation_database.dart, set `kFoundationSchemaVersion = 12`, add the additive v11→v12 step, and regenerate foundation_database.g.dart (`dart run build_runner build --delete-conflicting-outputs`).
  - **Depends**: T013.
  - **Done**:
    - Columns as data-model.md: `account_id` TEXT and `session_id` TEXT (composite primary key), `duration_minutes` INTEGER ("1–180"), `task_id` TEXT NULL and `task_title` TEXT NULL ("with `task_id`; ≤ 2000 code points"), `completed_at` TEXT ("UTC ISO-8601, microseconds"), `local_date` TEXT (`YYYY-MM-DD`), `local_offset_minutes` INTEGER ("−1080…1080"); no sync columns.
    - Indexes `focus_sessions_owner_completed` on `(account_id, completed_at, session_id)` and `focus_sessions_owner_day` on `(account_id, local_date)`.
    - T013 passes, and every existing migration test passes.

### Remote migration 0018

- [x] T015 [P] Write supabase/tests/focus_account_isolation_test.sql and supabase/tests/focus_operation_integrity_test.sql.
  - **Depends**: T001.
  - **Done**: They fail before 0018 exists and cover every proof listed for these two files in contracts/focus-sync.md:
    - anonymous callers cannot execute the RPC or read either table; user B cannot read A's sessions, receipts or Focus awards, nor write a session for A; no client role can insert, update or delete `focus_sessions` directly;
    - malformed input rejected with no rows written (duration 0 and 181; task ID without title and the reverse; blank or over-2000 title; date more than 2 days ahead; `local_date` not matching `completed_at` and the offset; offset outside ±1080; blank or over-128 operation ID);
    - an exact replay returns the stored outcome with `replayed = true`; a reused operation ID with different content is rejected with no side effect; a lost acknowledgement converges to one session and one award.
- [x] T016 [P] Write supabase/tests/focus_conflict_integrity_test.sql and supabase/tests/focus_xp_integrity_test.sql.
  - **Depends**: T009.
  - **Done**: They fail before 0018 exists and cover:
    - the same session ID under a new operation ID with identical content converges; with different content (length, title or date) it is rejected and the stored row and award are unchanged; two devices' sessions on the same day both exist, with no duplicate and no conflict row anywhere;
    - the amount vectors of test/fixtures/focus/xp_vectors.json (copied into SQL, with a comment naming the fixture);
    - eight 25-minute sessions give 120, the ninth 0 and is still stored, the next day starts from 0; a 50-minute session after 100 XP gives 20;
    - two sessions of the same day applied concurrently never exceed 120;
    - replays never insert a second award or change an amount; awards are never updated or deleted;
    - Task, Prayer, Adhkar and Qiyam awards are unchanged and not counted in the Focus cap.
- [x] T017 Create supabase/migrations/0018_focus_sessions.sql: `public.focus_sessions` (checks and RLS per data-model.md), `public.focus_operation_receipts`, `focus_session_xp_v1(p_minutes)` (immutable, `greatest(5, (6 * p_minutes + 5) / 10)`), `apply_focus_session_v1(...)` (`security definer`, `set search_path = ''`, the transaction steps 1–8 of contracts/focus-sync.md), grants and revokes.
  - **Depends**: T015, T016.
  - **Done**:
    - `supabase db reset` applies 0001…0018 on the local stack and `supabase test db` is green, including every earlier test file.
    - There are no direct client writes, no anonymous execution and no grant on the receipts table; `xp_awards` is reused unchanged.
    - Nothing is pushed to staging (that is T089, with the owner's approval); production is never touched.

### Clock and identity

- [x] T018 [P] Add lib/features/focus/application/focus_clock_port.dart and focus_identity_port.dart, with lib/features/focus/data/system_focus_clock.dart and uuid_focus_identity.dart, and tests in test/unit/features/focus/data/system_focus_clock_test.dart and uuid_focus_identity_test.dart.
  - **Depends**: T001.
  - **Done**: `nowUtc()` is UTC; `localDateAt` returns a strict `YYYY-MM-DD` and `localOffsetMinutesAt` the device offset at that instant; `newSessionId()` and `newOperationId()` return distinct UUIDv4 values; the ports import no implementation package.

**Checkpoint 2**: `flutter test` and `supabase test db` are green. Record the commands and results in verification.md.

---

## Phase 3: User Story 1 — Run a focus session and earn XP (P1, MVP)

**Goal**: From the «التركيز» tab, start a 25/5 focus, see the live countdown and ring, pause and resume, and on completion record one session with its XP exactly once, play the chime (unless muted) and move to a short break — offline, across restarts and with the app closed.

**Independent test**: Open the tab, start a 25-minute focus, let it finish with an injected clock, and verify one completed session with +15 XP and the timer on a 5:00 short break, idle; restart and replay: still one session and one award (quickstart scenarios 1–4, 12–14, 19).

### Timer and device state

- [x] T019 [P] [US1] Write tests in test/unit/features/focus/domain/focus_timer_test.dart (core transitions, fake clock).
  - **Depends**: T008.
  - **Done**: They fail before T020 and cover:
    - `FocusTimer.initial()` is focus, `p25_5`, idle, 25:00;
    - `start(now, sessionId)` from idle sets `plannedEndUtc = now + remaining` and, for focus, the session ID; the session ID survives pause and resume;
    - `pause(now)` stores `remaining = plannedEnd − now`; `resume(now)` sets a new planned end from it (a 3-minute pause moves the end by 3 minutes);
    - `remainingAt`, `progressAt` and `isDue` across a simulated 25-minute sleep (accurate to the millisecond, SC-002 arithmetic), floored at 0;
    - a time-zone change does not change the remaining time; a manual clock jump moves the end with it;
    - `completeAt(plannedEnd)` for focus returns a short break, idle, plus a `FocusCompletion` (session ID, length, task link, completed instant); for a break returns focus, idle, and no completion;
    - invalid transitions (pause when idle, resume when running) return the same value.
- [x] T020 [US1] Implement lib/features/focus/domain/focus_timer.dart (`FocusTimer`, `FocusTimerStatus`, `FocusCompletion`) for the transitions in T019.
  - **Depends**: T019.
  - **Done**: T019 passes; no `dart:async` `Timer` and no Flutter import in the domain.
- [x] T021 [P] [US1] Write tests in test/unit/features/focus/data/preference_focus_timer_store_test.dart.
  - **Depends**: T020.
  - **Done**: They fail before T022 and cover:
    - the `focus.timer.v1` JSON shape of data-model.md round-trips (`planned_end_utc` only when running, `remaining_ms` only when idle or paused, `session_id` only for a running or paused focus run, `task` nullable);
    - a value with an unknown `v`, a field outside its rule or malformed JSON reads as `null` (idle 25/5) and never throws; the owner is returned so the service can discard another owner's state;
    - `clear()` saves an empty string; `focus.chime_muted` and `focus.floating_timer` default to `false`; `focus.notifications.asked` is absent until marked;
    - a failed write keeps the choice for this run only and is not surfaced as an error (as `LocalIntroStore`).
- [x] T022 [US1] Implement lib/features/focus/application/focus_timer_state_port.dart (`FocusTimerStatePort`, `FocusTimerSnapshot`) and lib/features/focus/data/preference_focus_timer_store.dart over `LocalStorePort`.
  - **Depends**: T021.
  - **Done**: T021 passes; no schema change.

### Completion, exactly once

- [x] T023 [P] [US1] Write tests in test/unit/core/data/local/focus_unit_of_work_test.dart.
  - **Depends**: T010, T012, T014, T022.
  - **Done**: They fail before T024 and cover, in one transaction:
    - a new session inserts the row, the provisional `focus_done` award (`source_id` = session ID, `awardedAt = completedAt`, amount from `cappedFocusXp` with `used` = the owner's Focus awards of the same `local_date`, including sessions pulled from other devices), one outbox row (`focus_session`, `create`, the operation ID, `versionTimestamp = completedAt`, `baseUpdatedAt = null`, the exact payload keys of contracts/focus-sync.md with no owner and no XP), and the next timer state in `foundation_preferences`;
    - a capped session writes an award row with amount 0;
    - a second commit of the same session returns `alreadyRecorded(xp)` and writes no award and no outbox row;
    - an injected failure at each step rolls back everything, including the timer state;
    - a request for another owner is rejected.
- [x] T024 [US1] Implement lib/features/focus/application/focus_completion_commit_port.dart (`FocusCompletionCommitPort`, `FocusCompletionRequest`, `FocusCompletionOutcome`) and lib/core/data/local/focus_unit_of_work.dart (`DriftFocusUnitOfWork`), with `kFocusSessionEntityType = 'focus_session'` declared in lib/core/data/sync/entity_dispatch_router.dart.
  - **Depends**: T023.
  - **Done**: T023 passes; the unit of work is the only writer of sessions besides the inbound reader (T068), and both use `INSERT OR IGNORE`.
- [x] T025 [P] [US1] Write tests in test/unit/features/focus/data/drift_focus_session_repository_test.dart for `read(owner, sessionId)`.
  - **Depends**: T024.
  - **Done**: They fail before T026 and cover a recorded session read back with its award amount (0 when no award row exists yet), owner isolation and an unknown ID returning `null`.
- [x] T026 [US1] Implement lib/features/focus/application/focus_session_repository.dart (`FocusSessionRepository` with `read`; the history, totals and day reads are added in T060 and T076) and lib/features/focus/data/drift_focus_session_repository.dart.
  - **Depends**: T025.
  - **Done**: T025 passes; the repository has no update or delete method (FR-012).
- [x] T027 [P] [US1] Write tests in test/unit/features/focus/application/complete_focus_session_test.dart.
  - **Depends**: T018, T020, T024.
  - **Done**: They fail before T028 and cover:
    - only a due focus run with a session ID of the current owner is completed; otherwise `staleOwner` or no-op;
    - the session's length is the focus length, `completedAt` the planned end, `localDate` and `localOffsetMinutes` from `FocusClockPort` at that instant (a session ending just after local midnight belongs to the new day);
    - the next state is a short break, idle;
    - 100 repeated calls for the same run give one session, one award and one outbox row (SC-003, local part);
    - a persistence failure returns `persistence` and leaves the timer state unadvanced, so the next restore retries.
- [x] T028 [US1] Implement lib/features/focus/application/complete_focus_session.dart (`CompleteFocusSession`).
  - **Depends**: T027.
  - **Done**: T027 passes. In this story the task link is taken from the timer state as is; T055 adds the title refresh.

### Timer service and chime

- [x] T029 [P] [US1] Write tests in test/unit/features/focus/application/focus_timer_service_test.dart with a fake clock, fake state store, fake completion command and fake `FocusChimePort`.
  - **Depends**: T022, T028.
  - **Done**: They fail before T030 and cover:
    - **owner scope**: an owner change (or sign-out) discards the running state without recording and clears the stored state; results from an earlier owner generation are dropped;
    - **restore** at owner resolution and on every resume: running → end timer armed; due focus → completed at its planned end with no chime; due break → focus, idle; paused unchanged; a stored state of another owner discarded;
    - **end timer**: one `Timer` to the planned end; when it fires early it re-arms, when late it completes once; a duplicate fire or a resume racing the end records once;
    - every transition saves the snapshot and then emits; there is no per-second emission;
    - the chime plays once for a live completion at most 5 s after the planned end, never when muted, never for a completion found on restore; `setChimeMuted` persists `focus.chime_muted`;
    - `events` emits `completed(xp, mode)` and `saveFailed`.
- [x] T030 [US1] Implement lib/features/focus/application/focus_chime_port.dart and lib/features/focus/application/focus_timer_service.dart (`FocusTimerService`, `FocusTimerView`, `FocusEvent`) with `start`, `pause`, `resume` and `setChimeMuted`.
  - **Depends**: T029.
  - **Done**: T029 passes; the service has no Flutter import (the lifecycle signal comes in through a method the composition calls).
- [x] T031 [P] [US1] Implement lib/features/focus/data/asset_focus_chime.dart (`AssetFocusChime` over `audioplayers`, playing `assets/sounds/focus_chime.wav` with a short non-exclusive context: iOS `ambient`, Android sonification usage without audio focus), with tests in test/unit/features/focus/data/asset_focus_chime_test.dart through a thin player seam.
  - **Depends**: T002, T003, T030.
  - **Done**: The tests show the asset path, the audio context and that a player error is swallowed; the user's music is not stopped (checked by the owner in T088).

### Shared countdown

- [x] T032 [P] [US1] Write tests in test/widget/app/widgets/app_countdown_text_test.dart.
  - **Depends**: T001.
  - **Done**: They fail before T033 and cover:
    - `mm:ss` below 60 minutes and `h:mm:ss` from 60 minutes, from an end instant or a fixed paused duration;
    - Latin digits in AR and EN, and the text stays left-to-right inside RTL (never mirrored);
    - it repaints once per second only while mounted and ticking, and stops when disposed or paused;
    - the visible digits are excluded from semantics; the semantic value is "n minutes left" / «متبقٍ n دقيقة» or "less than a minute left", changes only when the minute changes, and is not a live region.
- [x] T033 [US1] Implement lib/app/widgets/app_countdown_text.dart (`AppCountdownText`) and add it to docs/design/app_components.md.
  - **Depends**: T032.
  - **Done**: T032 passes; colors and type come from the theme tokens.

### Focus page (timer card)

- [x] T034 [P] [US1] Write tests in test/unit/features/focus/presentation/focus_cubit_test.dart (core).
  - **Depends**: T030.
  - **Done**: They fail before T035 and cover: the state follows `FocusTimerService.state`; start, pause and resume are forwarded; a completion becomes one one-shot UI event with its XP (and the capped variant when the award is 0); a break end becomes «انتهت الاستراحة»; closing the Cubit never stops the timer; an owner change closes it; loading, error (with retry) and ready states.
- [x] T035 [US1] Implement lib/features/focus/presentation/focus_cubit.dart and focus_state.dart.
  - **Depends**: T034.
  - **Done**: T034 passes.
- [x] T036 [US1] Add the US1 strings to lib/app/l10n/app_ar.arb and app_en.arb (line by line), and create lib/features/focus/presentation/focus_strings.dart and lib/app/l10n/focus_strings_adapter.dart.
  - **Depends**: T035.
  - **Done**: The keys of contracts/focus-ui.md, with the wording of the canvas's `FocusCopy` board where it differs: `focusModeFocus`, `focusModeShortBreak`, `focusModeLongBreak`, `focusStart`, `focusPause`, `focusResume`, `focusChimeOn`, `focusChimeOff`, `focusCompleted`, `focusCompletedCapped`, `focusSemanticsRemaining` (ICU plural), `focusSemanticsUnderMinute`, `focusAnnounceStarted`, `focusAnnouncePaused`, `focusAnnounceResumed`, the load-error text «تعذّر تحميل جلساتك. حاول مرة أخرى.» / "Could not load your sessions. Try again." (adjustment 2), and the intro keys `introAchieveLineFocus`, `introFocusLead`, `introFocusPoint1`…`introFocusPoint3`. `flutter gen-l10n` succeeds.
- [x] T037 [P] [US1] Write widget tests in test/widget/features/focus/focus_screen_test.dart (timer card).
  - **Depends**: T036.
  - **Done**: They fail before T038 and cover:
    - the timer card per the canvas (`FocusBody`, `FocusComps`): mode name, decorative progress ring, `AppCountdownText` under `kFocusCountdownKey`, the primary start / pause / resume button (`kFocusStartPauseKey`), the paused mark, the chime toggle (`kFocusChimeToggleKey`);
    - the completion feedback «اكتملت جلسة التركيز · +15 نقطة» and the capped variant;
    - loading skeleton, error with retry, ready;
    - one announcement per state change (started, paused, resumed, completed) and none per second (FR-020);
    - keyboard: every control focusable in reading order, Space and Enter activate it;
    - AR and EN at 320, 390, 1024 and 1440 px, at 100% and 200% text, with no overflow (SC-005).
- [x] T038 [US1] Implement lib/features/focus/presentation/focus_screen.dart (`kFocusScreenKey`) and lib/features/focus/presentation/widgets/focus_timer_card.dart from the approved canvas, using the shared `App*` widgets (`AppProgressRing`, `AppButton`, `AppToast`, `AppStatusView`, `AppListSkeleton`) and `AppColors.of(context)` only.
  - **Depends**: T033, T037.
  - **Done**: T037 passes; no new generic widget is added outside `lib/app/widgets/`; one column on phone and the readable-width cap of the other «إنجاز» pages.

### Route, intro and composition

- [x] T039 [US1] Replace the «قريبًا» Focus page: in lib/app/routing/app_router.dart add `_GateKind.focus`, `AuthenticatedFocusBuilder` and the keys `kFocusRouteLoadingKey` and `kFocusRouteSignedOutKey`, and put `kFocusRoute` behind the same authenticated `gate` as the other tabs; drop `soon: true` from the Focus tab in lib/app/frame/app_frame_destinations.dart; add the Focus line and the Focus tab card to lib/app/frame/app_intro_content.dart; remove `soonFocusTitle` and `soonFocusBody` from both ARB files. Write test/widget/app/focus_route_test.dart and update test/widget/app/frame/app_intro_test.dart.
  - **Depends**: T036, T038.
  - **Done**: The tests pass and show: the tab opens with `go` and shows no «قريبًا» label; the loading and signed-out gates; no back arrow; device back goes Home; the welcome lists Focus with its line; the Focus tab card shows once and respects «لا تعرض هذا مرة أخرى»; nothing references `soonFocusTitle` or `soonFocusBody`; the generic `soon` page helper stays for Quran and «ميزان».
- [x] T040 [US1] Register Focus in lib/app/composition/configure_dependencies.dart (clock, identity, state store, unit of work, repository, `CompleteFocusSession`, `AssetFocusChime`, one `FocusTimerService` created at start-up), add lib/app/composition/focus_preview_adapters.dart (preview owner, local persistence and awards, the outbox never dispatched), and wire lib/app/app.dart (owner scope from `CloudSessionPort.observeSession()` or the preview owner; `AppLifecycleState.resumed` calls the service's re-check; the route builder creates `FocusCubit`).
  - **Depends**: T031, T039.
  - **Done**: The existing DI, router and `device_preview_smoke_test.dart` tests pass; a debug run with no account completes a session locally with no upload; the restore runs before the first frame that shows Focus.
- [x] T041 [US1] Write integration_test/focus_flow_test.dart (US1 part) through the real service with an injected clock.
  - **Depends**: T040.
  - **Done**: It passes on Windows locally (`flutter test integration_test/focus_flow_test.dart -d windows`) and covers quickstart scenarios 2, 3, 12 (simulated background), 13 (closed app, recorded once at the planned end, no chime), 14 (sign-out discards, nothing recorded) and 19 (mute kept after restart).
- [x] T042 [US1] Write integration_test/focus_localized_route_test.dart: from «إنجاز», the «التركيز» tab then Start gives a running 25:00 countdown in 2 taps (SC-001); AR and EN; RTL and LTR; `mm:ss` not mirrored; the signed-out gate.
  - **Depends**: T040.
  - **Done**: It passes on Windows locally.

**Checkpoint US1**: Quickstart scenarios 1–4, 12–14 and 19 pass on Windows; record the results in verification.md. This is the MVP.

---

## Phase 4: User Story 2 — Choose lengths, breaks and controls (P1)

**Goal**: Mode selection, the 25/5 and 50/10 presets and custom lengths, ±1 minute, reset and skip, as in the prototype and D4.

**Independent test**: Choose each preset and mode, nudge ±1, reset and skip, and verify the displayed time and mode after each action (quickstart scenarios 5–7).

- [x] T043 [P] [US2] Extend test/unit/features/focus/domain/focus_timer_test.dart with the control transitions.
  - **Depends**: T020.
  - **Done**: They fail before T044 and cover:
    - `selectPreset`: 25/5 → 25 / 5 / 15, 50/10 → 50 / 10 / 20; choosing a preset or a mode while running or paused stops like reset (idle, full length, session ID dropped);
    - `nudge(+1|-1, now)` per D4: changes length and remaining together, moves the planned end when running, changes only the length when idle, sets `custom`; returns `null` at the limits (−1 at 1:30 remaining, +1 at a length of 180);
    - `reset()` returns to the full length of the current mode; `skip()` moves focus → short break idle and break → focus idle, dropping the session ID;
    - a +1 on a running focus at 40:00 of a 50 gives 41:00 and length 51, and its completion carries 51 minutes (31 XP via `focusSessionXp`).
- [x] T044 [US2] Implement `selectMode`, `selectPreset`, `nudge`, `reset` and `skip` in lib/features/focus/domain/focus_timer.dart, with `canNudge(+1 / −1)`.
  - **Depends**: T043.
  - **Done**: T043 and T019 pass.
- [x] T045 [P] [US2] Extend test/unit/features/focus/application/focus_timer_service_test.dart with the controls.
  - **Depends**: T030, T044.
  - **Done**: They fail before T046 and cover: each control saves the snapshot (custom lengths kept on the device) and emits once; `canNudgeUp` and `canNudgeDown` in `FocusTimerView`; a nudge while running re-arms the end timer; reset, skip, mode and preset never record; a break completion records nothing and earns nothing (US2 AS5).
- [x] T046 [US2] Implement `nudge`, `reset`, `skip`, `selectMode` and `selectPreset` in lib/features/focus/application/focus_timer_service.dart.
  - **Depends**: T045.
  - **Done**: T045 passes.
- [x] T047 [US2] Extend test/unit/features/focus/presentation/focus_cubit_test.dart first, then lib/features/focus/presentation/focus_cubit.dart and focus_state.dart, with the controls and the "mode changed" announcement.
  - **Depends**: T035, T046.
  - **Done**: The new cases fail first, then pass.
- [x] T048 [US2] Add the US2 strings to both ARB files (line by line) and focus_strings_adapter.dart: `focusReset`, `focusSkip`, `focusMinusMinute`, `focusPlusMinute`, `focusPreset25`, `focusPreset50`, `focusPresetCustom`, `focusAnnounceModeChanged`.
  - **Depends**: T047.
  - **Done**: `flutter gen-l10n` succeeds; the wording follows the canvas `FocusCopy` board.
- [x] T049 [P] [US2] Extend test/widget/features/focus/focus_screen_test.dart with the controls.
  - **Depends**: T048.
  - **Done**: They fail before T050 and cover: the segmented mode selector (`kFocusModeSelectorKey`, `kFocusModeFocusKey`, `kFocusModeShortBreakKey`, `kFocusModeLongBreakKey`); the preset chips (`kFocusPreset25Key`, `kFocusPreset50Key`, `kFocusPresetCustomKey` selected after a nudge); ±1 (`kFocusMinusMinuteKey`, `kFocusPlusMinuteKey`) disabled at their limits; reset (`kFocusResetKey`) disabled when idle; skip (`kFocusSkipKey`); every control labelled for screen readers and reachable by keyboard; AR/EN at 320 px and 200% text with no overflow.
- [x] T050 [US2] Implement lib/features/focus/presentation/widgets/focus_mode_selector.dart, focus_controls.dart and focus_presets.dart from the canvas, using `AppSegmentedControl`, `AppChoiceChip` and `AppSurfaceIconButton`.
  - **Depends**: T049.
  - **Done**: T049 and T037 pass.
- [x] T051 [US2] Extend integration_test/focus_flow_test.dart with quickstart scenarios 5, 6 and 7.
  - **Depends**: T050, T041.
  - **Done**: It passes on Windows locally.

**Checkpoint US2**: Quickstart scenarios 5–7 pass; record the results.

---

## Phase 5: User Story 3 — Link a session to a task (P2)

**Goal**: Before or during a focus run, link one open task or none; the title shows under the timer and is kept with the completed session, without ever changing the task.

**Independent test**: Link an open task, complete a session, and verify the recorded session carries the title; complete one with no task; delete the task and the title is kept (quickstart scenarios 8–9; the history row is shown in US4).

- [x] T052 [P] [US3] Write tests in test/unit/features/focus/data/tasks_focus_adapter_test.dart.
  - **Depends**: T008.
  - **Done**: They fail before T053 and cover: `watchOpenTasks(owner)` lists only tasks that are not completed and not deleted, in the Tasks order; `readTask` returns `null` for a deleted or missing task; owner isolation; the adapter reads `TaskRepository.watchTasks` only (Tasks application) and exposes no write method.
- [x] T053 [US3] Implement lib/features/focus/application/focus_tasks_port.dart (`FocusTasksPort`, `FocusTaskOption`) and lib/features/focus/data/tasks_focus_adapter.dart (`TasksFocusAdapter`), and register it in configure_dependencies.dart.
  - **Depends**: T052.
  - **Done**: T052 passes.
- [x] T054 [P] [US3] Extend focus_timer_test.dart, focus_timer_service_test.dart and complete_focus_session_test.dart with the link.
  - **Depends**: T028, T046, T053.
  - **Done**: They fail before T055 and cover: `linkTask` never touches the timer; the link is kept across modes until changed and is saved in the snapshot (title snapshot ≤ 2000 code points); it can change or be cleared any time before completion; at completion the command reads the task's current title once and keeps the snapshot when the task is gone; the task is never written and no `task_done` award is created (FR-014).
- [x] T055 [US3] Implement `linkTask` in focus_timer.dart and focus_timer_service.dart, and the title refresh through `FocusTasksPort.readTask` in complete_focus_session.dart.
  - **Depends**: T054.
  - **Done**: T054 passes.
- [x] T056 [P] [US3] Write widget tests in test/widget/features/focus/focus_task_picker_test.dart and extend focus_cubit_test.dart.
  - **Depends**: T055.
  - **Done**: They fail before T057 and cover: the task field (`kFocusTaskFieldKey`) shows the linked title or «بدون مهمة»; the picker (`kFocusTaskPickerKey`) is a bottom sheet on phone and a dialog on desktop, lists «بدون مهمة» (`kFocusNoTaskOptionKey`) and the open tasks only, and shows «لا مهام مفتوحة» when there are none; Escape and device back close the picker first; the linked title under the timer is one line, ellipsized, with direction from the text; changing the link never changes the timer; AR/EN, 320 px at 200%.
- [x] T057 [US3] Add `focusTaskLabel`, `focusNoTask` and `focusNoOpenTasks` to both ARB files (line by line) and the adapter, extend `FocusCubit` with `watchOpenTasks`, and implement lib/features/focus/presentation/widgets/focus_task_field.dart and focus_task_picker.dart with the shared sheet components (`AppSheets`, `AppSheetFrame`).
  - **Depends**: T056.
  - **Done**: T056 passes.
- [x] T058 [US3] Extend integration_test/focus_flow_test.dart with quickstart scenarios 8 and 9 (the recorded session read through the repository).
  - **Depends**: T057, T051.
  - **Done**: It passes on Windows locally; the task's row and the XP ledger show no change from Focus.

**Checkpoint US3**: Quickstart scenarios 8–9 pass; record the results.

---

## Phase 6: User Story 4 — See the history and statistics, synced across devices (P2)

**Goal**: The completed sessions newest first with their XP, the three totals, the empty state, and account sync without duplicates.

**Independent test**: Complete several sessions (some offline), verify the list and the three totals; on a second store of the same owner, verify the same history after one sync (quickstart scenarios 10, 11, 15, 16).

### History and statistics

- [x] T059 [P] [US4] Extend test/unit/features/focus/data/drift_focus_session_repository_test.dart with the history and the totals.
  - **Depends**: T026.
  - **Done**: They fail before T060 and cover: `watchHistory(owner, limit: 50)` newest first by `completed_at` then `session_id`; `historyPage(before: cursor)` keyset pages with no gap and no duplicate; each entry carries its award amount through a left join (0 when no award row); `watchTotals` = count, sum of `duration_minutes` and sum of the owner's `focus_done` awards in one aggregate query; owner isolation; history page and totals in ≤ 100 ms for 3,000 sessions (measured on Windows and recorded).
- [x] T060 [US4] Add `watchHistory`, `historyPage` and `watchTotals` (`FocusHistoryEntry`, `FocusHistoryCursor`, `FocusTotals`) to focus_session_repository.dart and drift_focus_session_repository.dart.
  - **Depends**: T059.
  - **Done**: T059 passes.
- [x] T061 [US4] Extend focus_cubit_test.dart first, then `FocusCubit`, with the totals, the history (next page on scroll) and the empty-state start action.
  - **Depends**: T060, T047.
  - **Done**: The new cases fail first, then pass.
- [x] T062 [US4] Add the US4 strings to both ARB files (line by line) and the adapter: `focusStatsSessions`, `focusStatsMinutes`, `focusStatsXp`, `focusHistoryTitle`, `focusMinutes` (ICU plural), `focusXpAwarded`, `focusEmptyTitle`, `focusEmptyStart`.
  - **Depends**: T061.
  - **Done**: `flutter gen-l10n` succeeds; the wording follows the canvas.
- [x] T063 [P] [US4] Extend test/widget/features/focus/focus_screen_test.dart with statistics, history and the empty state.
  - **Depends**: T062.
  - **Done**: They fail before T064 and cover: the three totals (`kFocusStatsKey`) in Latin digits; history rows (`kFocusHistoryListKey`) with «25 دقيقة», the stored task title or nothing, the local completion date and time (from the stored `local_date` and `local_offset_minutes`), and «+15 نقطة» or «+0 نقطة»; newest first; more rows on scroll; no edit or delete action; the empty state (`kFocusEmptyStateKey`) whose «ابدأ جلسة تركيز» (`kFocusEmptyStartKey`) starts focus; two columns at ≥ 1024 px; AR/EN at 320 px and 200% text.
- [x] T064 [US4] Implement lib/features/focus/presentation/widgets/focus_stats.dart and focus_history_row.dart, and the history list and empty state in focus_screen.dart, with `AppEmptyState` and the canvas layout.
  - **Depends**: T063.
  - **Done**: T063, T049 and T056 pass.

### Sync

- [x] T065 [P] [US4] Write tests in test/unit/features/focus/data/supabase_focus_sync_adapter_test.dart.
  - **Depends**: T017, T024.
  - **Done**: They fail before T066 and cover:
    - the outbox payload mapped onto `apply_focus_session_v1` arguments (no owner, no XP);
    - the response mapping, including `replayed` and an amount of 0;
    - settlement in one local transaction before `DispatchAcknowledged`: the provisional award replaced once by `canonical_award` (a lower amount replaces a higher one, D3) and the session `INSERT OR IGNORE`d;
    - a failure of the local step leaves the operation pending;
    - any RPC error (network, timeout, 5xx, `42501`, `22023`) is a recoverable `focus.sync.failed` and is never acknowledged;
    - `obtainRemoteVersion(focus_session, id)` returns the row with `versionTimestamp = completed_at`.
- [x] T066 [US4] Implement lib/features/focus/data/focus_remote_models.dart, supabase_focus_gateway.dart and supabase_focus_sync_adapter.dart, add the optional `focusAdapter` to lib/core/data/sync/entity_dispatch_router.dart, register it through composition, and extend test/unit/core/data/sync/entity_dispatch_router_test.dart.
  - **Depends**: T065.
  - **Done**: T065 passes; the existing router cases are unchanged; the outbox keeps its chronological order.
- [x] T067 [P] [US4] Write tests in test/unit/features/focus/data/focus_inbound_synchronizer_test.dart and test/unit/features/focus/application/focus_sync_service_test.dart.
  - **Depends**: T066.
  - **Done**: They fail before T068 and cover: owner-scoped keyset pages of `focus_sessions` by `session_id` and of `focus_done` awards by `source_id`, bounded per pass, restarting the pass from the start of the range; a failed page retried without advancing; duplicate pages; a session that arrives before its award; a local row with the same ID and different content left unchanged and counted as an integrity warning; `isCurrentScope` respected; the service runs outbound then inbound on sign-in and reconnect, and a Focus failure does not stop other features' sync.
- [x] T068 [US4] Implement lib/features/focus/application/focus_inbound_sync_port.dart, focus_sync_service.dart (`FocusSyncService`, `FocusInboundSummary`), lib/features/focus/data/supabase_focus_reader.dart and focus_inbound_synchronizer.dart, and wire them into the existing synchronization runner through configure_dependencies.dart.
  - **Depends**: T067.
  - **Done**: T067 passes; debug preview never dispatches or pulls.
- [x] T069 [US4] Write integration_test/focus_offline_sync_test.dart: two encrypted stores of one owner against the local Supabase stack (staging when hosted), run-tagged session and operation IDs, random past days.
  - **Depends**: T068, T064.
  - **Done**: It passes on Windows against the local stack, run twice without a reset, and covers quickstart scenarios 4 (100 replays: one session, XP once), 15 (A offline completes 2, B shows the same 2 after one sync), 16 (A and B each earn 90 offline on one day: both show a day total of 120 and the same per-session XP after sync), a lost acknowledgement with restart, and owner B isolated.

**Checkpoint US4**: Quickstart scenarios 10, 11, 15 and 16 pass; record the results.

---

## Phase 7: User Story 1 (extended) — The running session outside the Focus page (FR-021, FR-022, FR-023)

**Goal**: The device notification at the end of a timer, the optional floating timer over other pages, and the live Focus card on the «إنجاز» overview.

**Independent test**: Start a 1-minute focus and background the app: the notification shows; turn the floating timer on and visit other worlds: it shows, hides on Focus and full-screen pages, and never covers navigation or a page's last item; the overview card shows today's totals and the live time (quickstart scenarios 17, 18, 22–24).

### Completion notification (FR-021)

- [x] T070 [P] [US1] Extend test/unit/features/focus/application/focus_timer_service_test.dart with a fake `FocusAlertPort`.
  - **Depends**: T046.
  - **Done**: They fail before T071 and cover: `requestPermissionOnce()` called on the first start on the device only (`focus.notifications.asked`); `scheduleEnd` with the mode's localized title at start, resume, a nudge while running and a restore that finds a running timer; `cancel` on pause, reset, skip, mode or preset change, sign-out and owner switch; `dismissShown` after a live completion; denied or unsupported permission changes nothing else and shows no in-app message.
- [x] T071 [US1] Implement lib/features/focus/application/focus_alert_port.dart (`FocusAlertPort`, `FocusAlertPermission`) and the alert calls in focus_timer_service.dart; add `focusNotifyFocusEnded` and `focusNotifyBreakEnded` to both ARB files (line by line) and the strings adapter.
  - **Depends**: T070.
  - **Done**: T070 passes; the domain has no notification import.
- [x] T072 [US1] Implement lib/features/focus/data/local_notification_focus_alerts.dart (`LocalNotificationFocusAlerts`) with tests in test/unit/features/focus/data/local_notification_focus_alerts_test.dart through a plugin seam, and wire its initialization and the tap handling in configure_dependencies.dart and lib/app/app.dart.
  - **Depends**: T004, T005, T071.
  - **Done**:
    - One fixed ID; `zonedSchedule` at the planned end in `tz.UTC` (no extra time-zone package); exact on Android when the exact-alarm permission is granted, inexact otherwise (D2);
    - `requestPermissionOnce`: Android 13+ `POST_NOTIFICATIONS`, then on Android 14+ one link to the exact-alarm setting; Darwin `alert` and `sound`; the result `granted`, `denied` or `unsupported`;
    - Darwin scheduled with foreground presentation off except sound (`presentSound: true`, so the background notification carries the default sound; the end alert is scheduled only while the app is in the background, so it never overlaps the chime); Windows initialized with the app name, AUMID and GUID constants for the unpackaged app;
    - Linux: `schedulesWhenClosed == false`, and `scheduleEnd` arms an in-process timer that calls `show` at the end; `cancel` disarms it;
    - every method swallows platform errors; a tap (live or at launch) opens `kFocusRoute` with `go`;
    - the tests pass, and the Windows toast is seen once locally (recorded in verification.md).

### Floating timer (FR-023)

- [x] T073 [P] [US1] Write tests in test/unit/features/focus/presentation/focus_floating_timer_cubit_test.dart, test/widget/features/focus/focus_floating_timer_test.dart and test/widget/app/frame/app_frame_focus_overlay_test.dart.
  - **Depends**: T046, T033.
  - **Done**: They fail before T074 and cover:
    - visible only when `focus.floating_timer` is on and a focus or break timer is running or paused; hidden on `kFocusRoute`, while any `AppFullScreen` is active (the Adhkar reader, the map editor), when off and when idle;
    - placed at the bottom end corner of the page area, never over the bottom bar, rail, side bar, world header or tabs, at 390, 800 and 1440 px, in RTL and LTR;
    - while it shows, pages get bottom padding equal to the pill plus its margin, so the last item of a long list scrolls clear of it (adjustment 3); the padding is gone when it hides;
    - the mode icon, `AppCountdownText`, the paused mark; at least 48 px tall; clamped text scale; one button with «مؤقت التركيز، متبقٍ 12 دقيقة، افتح التركيز» at minute granularity, not a live region;
    - a tap calls `go(kFocusRoute)`;
    - the Focus page switch (`kFocusFloatingSwitchKey`, «عرض المؤقت فوق الصفحات», default off) saves the choice and survives a restart.
- [x] T074 [US1] Implement lib/features/focus/presentation/focus_floating_timer.dart (`FocusFloatingTimer`, `FocusFloatingTimerCubit`, `kFocusFloatingTimerKey`), add `WidgetBuilder? focusOverlay` to `AppFrameServices` in lib/app/routing/app_router.dart, place it in `_PageArea`'s stack with the hide rules and the bottom padding in lib/app/frame/app_frame.dart, wire it in lib/app/app.dart, add the switch to focus_screen.dart, and add `focusFloatingTimer` and `focusFloatingSemantics` to both ARB files (line by line).
  - **Depends**: T073.
  - **Done**: T073 passes, and test/widget/app/frame/app_frame_test.dart and the router tests pass unchanged.

### Overview Focus card (FR-022)

- [x] T075 [P] [US1] Write tests: extend drift_focus_session_repository_test.dart with `watchDay(owner, localDate)`; add test/unit/features/achieve_overview/focus_overview_adapter_test.dart; extend test/unit/features/achieve_overview/overview_cubit_test.dart, test/widget/features/achieve_overview/overview_screen_test.dart and test/architecture/achieve_overview_boundaries_test.dart.
  - **Depends**: T060, T046.
  - **Done**: They fail before T076 and cover:
    - `watchDay` = today's sessions and minutes for the given local date, owner-scoped;
    - the adapter reads only `FocusSessionRepository.watchDay` and `FocusTimerService.state` and stores nothing;
    - `OverviewScope.focusOwnerId`; the Cubit subscribes like the other sources, recomputes "today" at its midnight timer, and a failed Focus source does not block the other cards;
    - the card (`kOverviewFocusCardKey`): «لا جلسات تركيز اليوم»; «3 جلسات · 75 دقيقة اليوم» (Latin digits, Arabic plural forms); with a running or paused timer, the mode and the live remaining time above today's totals, with the paused mark; no «قريبًا»; a tap opens `kFocusRoute` with `go`;
    - the architecture rule allows the overview's data adapters to read `focus` application and domain only, forbids `focusSessions` storage names, and has a negative control.
- [x] T076 [US1] Implement `watchDay` (`FocusDay`) in the Focus repository; `OverviewFocusPort` in lib/features/achieve_overview/application/overview_ports.dart; `OverviewFocus` and `OverviewFocusTimer` in lib/features/achieve_overview/domain/overview_models.dart; lib/features/achieve_overview/data/focus_overview_adapter.dart; `OverviewScope.focusOwnerId`, the Cubit and the live `OverviewFocusCard` (with `AppCountdownText`) in lib/features/achieve_overview/presentation/; the strings `overviewFocusNone`, `overviewFocusToday` and `overviewFocusLive` (ICU plural) in both ARB files (line by line) and lib/app/l10n/overview_strings_adapter.dart; remove the `soon` getter from overview_strings.dart and the adapter (the `dashboardComingSoon` key stays); register the adapter in configure_dependencies.dart.
  - **Depends**: T075.
  - **Done**: T075 passes and the existing overview tests pass.
- [x] T077 [US1] Extend integration_test/focus_flow_test.dart with quickstart scenarios 17 and 18, and integration_test/focus_localized_route_test.dart with overview card → Focus → Start in 2 taps.
  - **Depends**: T072, T074, T076.
  - **Done**: Both pass on Windows locally.

**Checkpoint 7**: Quickstart scenarios 17, 18, 23 and 24 pass on Windows (22 is recorded per target in T087 and T088); record the results.

---

## Phase 7b: Custom lengths (FR-024, owner 2026-12-07)

**Goal**: Tapping «مخصص» opens a sheet to set the focus, short-break and long-break lengths directly (1–180 minutes each). Added to 010 by the owner before closing.

- [x] T093 Write the Claude Design prompt for the custom-lengths sheet (docs/explainers/, not tracked); the owner runs it and approves a board; record the board name in contracts/focus-ui.md.
  - **Depends**: nothing.
  - **Done**: The approved board is named in the contract; the copy board's strings are added to the contract's string table. No widget is built before this.
- [x] T094 [P] [US2] Extend test/unit/features/focus/domain/focus_timer_test.dart with `setCustomLengths`.
  - **Depends**: nothing.
  - **Done**: They fail before T095 and cover: preset becomes custom with the given lengths; running and paused stop to idle at the new full length of the current mode, dropping the session ID and keeping the task link; idle with equal custom lengths returns the same value; every mode uses its new length after skip and after a completion.
- [x] T095 [US2] Implement `FocusTimer.setCustomLengths` (domain) and `FocusTimerService.setCustomLengths` (a control like `selectPreset`: saves, emits, cancels the end timer and the alert, refused while due like the other controls), with service tests in focus_timer_service_test.dart and a restore test that the custom lengths survive a restart.
  - **Depends**: T094.
  - **Done**: T094 and the new service tests pass; the domain has no new import.
- [x] T096 [P] [US2] Write test/widget/features/focus/focus_custom_lengths_sheet_test.dart and extend focus_cubit_test.dart and focus_screen_test.dart.
  - **Depends**: T093, T095.
  - **Done**: They fail before T097 and cover: «مخصص» enabled whenever the presets are and opens the sheet filled with the current lengths; typing and −/+ within 1–180; empty, 0 and 181 show the error and disable Save; the stop note only while running or paused; Save calls the Cubit once and closes; Cancel and the scrim change nothing; AR and EN at 390 and 1440 px and at 320 px with 200% text, digits LTR, nothing clipped; keyboard and screen-reader labels.
- [x] T097 [US2] Implement lib/features/focus/presentation/widgets/focus_custom_lengths_sheet.dart from the approved board with the shared `App*` widgets, the Cubit action, and the new ARB strings in both files (line by line).
  - **Depends**: T096.
  - **Done**: T096 passes; renders match the approved board (owner rule); no new generic widget outside lib/app/widgets/.
- [x] T098 [US2] Extend integration_test/focus_flow_test.dart with quickstart scenario 25.
  - **Depends**: T097.
  - **Done**: Passes on Windows locally.
- [x] T099 Rerun the parts of the local gate the change touches (format, analyze, the Focus unit, widget and architecture folders, and the two Focus UI integration files on Windows) and record them in verification.md.
  - **Depends**: T098.
  - **Done**: All green; the full `flutter test` and the PR gate (T091) cover the rest.

---

## Phase 7c: Full-screen timer (FR-025, owner 2026-12-07)

**Goal**: A «ملء الشاشة» button on the timer card opens a full-screen timer with the Focus ring, two controls, a screen kept awake and, on desktop, the window itself full screen with Esc to leave. Added to 010 by the owner before closing; the boards `FocusFullscreenEntry` and `FocusFullscreen` are approved.

- [x] T100 Record the approved boards: copy `FocusFullscreenEntry`, `FocusFullscreen` and the `focusFullscreen*` rows of `FocusCopy` into docs/explainers/claude-design/focus-design/ (not tracked) and name them in contracts/focus-ui.md with the keys, strings and assumptions.
  - **Depends**: nothing.
  - **Done**: The contract's "Full-screen timer" section names both boards; the four strings are in its table; the owner's two assumptions («استئناف» kept; 00:00 shown as the stopped break) and the ignored light boards are noted.
- [x] T101 [P] Write test/unit/features/focus/data/system_focus_display_test.dart through the `FocusDisplayClient` seam.
  - **Depends**: nothing.
  - **Done**: They fail before T102 and cover: desktop enter (wake lock, window full screen) and exit (window back, wake lock off); a window that was already full screen stays so; mobile enter and exit through the immersive bars with the window untouched; another platform only keeps the screen awake; enter and exit are idempotent and exit without enter does nothing; a failing step never throws and never blocks the others; a quick enter then exit never interleaves; the no-op does nothing.
- [x] T102 Add `wakelock_plus` and `window_manager` (owner-approved, pinned), the `FocusDisplayPort` (application), `SystemFocusDisplay`, `PluginFocusDisplayClient` and `NoopFocusDisplay` (data), the registration in `configure_dependencies.dart` (no-op under test, `focusDisplayOverride` seam) and `windowManager.ensureInitialized()` on desktop in `main.dart`.
  - **Depends**: T101.
  - **Done**: T101 passes; `pub get` resolves; Focus domain and application import neither package; no test or CI run takes a real window full screen.
- [x] T103 [P] Extend test/architecture/focus_boundaries_test.dart so Focus domain and application may not import `wakelock_plus` or `window_manager`, with negative controls.
  - **Depends**: nothing.
  - **Done**: The scanner rejects both imports in both layers; the architecture folder passes.
- [x] T104 [P] Write test/widget/features/focus/focus_fullscreen_test.dart.
  - **Depends**: T100.
  - **Done**: They fail before T105 and cover: the entry button's position per direction, size, tooltip and name, and that it is enabled and changes nothing in every state; the page at 390×844, 844×390, 1440×900 and 320 px with 200% text, in Arabic and English, running with a task, paused with none, the short break and 1:15:00, with no overflow and an LTR countdown; the controls fading after 5 s and returning on a pointer move, a key or a tap, with the ring and countdown staying, and with no transition under reduced motion; Esc and device back exiting; the primary control starting, pausing and resuming; completion staying in full screen on «ابدأ» with the toast; the Esc hint on desktop only and fading; the frame navigation hidden through `AppFullScreen`; the display port called on enter and exit; the status semantics and label; focus on the primary control on entry and on the entry button on exit.
- [x] T105 [US1] Implement the full-screen timer: `FocusCubit.enterFullscreen/exitFullscreen` (and on close), the four strings in `FocusStrings`, its adapter and both ARB files (line by line), `AppIcons.fullscreen` and `exitFullscreen`, `FocusFullscreenEntryButton` in the timer card, `FocusFullscreenPage`, and the layer in `FocusScreen` (offstage page, `AppFullScreen`, `BackButtonListener`, focus restored to the entry button); update the Tab-order test in focus_screen_test.dart for the new button.
  - **Depends**: T102, T104.
  - **Done**: T104 passes and the existing Focus widget tests pass; no new generic widget outside lib/app/widgets/; renders follow the approved boards (owner rule), with any difference recorded in verification.md.
- [x] T106 Extend integration_test/focus_flow_test.dart with quickstart scenario 26 on a recording display.
  - **Depends**: T105.
  - **Done**: Passes on Windows locally; the real window is not taken full screen.
- [x] T107 Dependency and manifest audit for the two packages.
  - **Depends**: T102.
  - **Done**: Recorded in verification.md: `wakelock_plus` and `window_manager` at their pinned versions with their licenses, their transitive packages, and any new Android permission, iOS or macOS entitlement or plist key (none expected); T083 is not rewritten.
- [x] T108 Rerun the parts of the local gate the change touches (format, analyze, the Focus unit, widget and architecture folders, `test/widget/app`, and `focus_flow_test.dart` on Windows) and record them in verification.md.
  - **Depends**: T106, T107.
  - **Done**: All green; the full `flutter test` and the PR gate (T091) cover the rest.
- [ ] T109 The product owner checks the full-screen timer on Windows and on the phone (quickstart scenarios 26 and 27): the real window going full screen and back, the wake lock, the immersive bars and the rotation. The look against the approved boards.
  - **Depends**: T108.
  - **Done**: The owner's reported results are recorded in verification.md. Nothing is claimed without them; agents never mark this task.

---

## Phase 7d: Mind Maps structure and look (FR-026–FR-044, 2026-12-08)

**Goal**: The automatic Mind Maps layouts branch by hierarchy, each level has its own size and shape (a node can override its shape or return to "level default"), and each map chooses curved, straight or elbow lines. Added to 010 by the owner on 2026-12-08, built in PR #13 after the owner approves the Claude Design boards. Code lives in `lib/features/mind_maps/`; this phase touches no Focus file.

**Storage finding (read from the code, confirmed by T111)**: the map's settings are stored as `settingsJson` in `MindMapRecords` and each node's appearance inside the node's JSON payload (`map_payload_codec.dart`); the server keeps them as `jsonb` and its checks only require `settings` and `appearance` to be objects. So a line style and a nullable node shape are new JSON keys, not columns: no Drift schema change (`kFoundationSchemaVersion` stays 12), no Supabase migration (the latest stays 0018) and no pgTAP file are expected.

- [x] T110 Write the Claude Design prompt for the Mind Maps look (docs/explainers/, not tracked); the owner runs it and approves the boards for: the level looks for level 0, level 1 and level 2+ (shape and size); the node shape picker with its «حسب المستوى» (level default) option; the map settings' line-style choice with curved, straight and elbow; and a layouts reference (tree, horizontal, vertical, radial) with the detached-node placement. Record the board names, keys, strings and assumptions in contracts/focus-ui.md in a new "Mind Maps structure and look" section, as T093 and T100 did.
  - **Depends**: nothing.
  - **Owner**: the approval of the boards is the owner's; agents never mark it.
  - **Done**: The approved boards are named in the contract with the new strings in its table. No widget is built before this (FR-044).
  - **Result (2026-12-08)**: boards approved by the owner in conversation 2026-12-08 (observed in chat); the boards, level looks, shapes, line shapes, spacing rules, strings and assumptions are in contracts/focus-ui.md, section "Mind Maps structure and look (Phase 7d)".
- [x] T111 [P] [US6] [US7] Storage check, with tests. Read `map_payload_codec.dart`, `drift_map_repository.dart`, `supabase_map_sync_adapter.dart` and the mind-maps validation in migrations 0010 and 0013, and extend test/unit/features/mind_maps/data/map_payload_codec_test.dart with the two new JSON keys (the map's line style, the node's nullable shape) and with old payloads without them.
  - **Depends**: nothing.
  - **Done**: Recorded in verification.md: payload shapes before and after, and that no schema bump, migration or pgTAP is needed (or, if the server rejects the new keys, the exact reason; then stop and ask the owner before adding migration 0019). The tests fail before T115 and T117 and cover: an old map payload decodes to the default line style; an old node payload decodes; an unknown line style or shape value decodes to the default instead of throwing; a new payload round-trips.
- [x] T112 [P] [US5] Extend test/unit/features/mind_maps/domain/map_layout_test.dart with the reference map (1 main idea, 6 first-level branches with 3–8 children each, one detached node) and the layout rules.
  - **Depends**: nothing.
  - **Done**: They fail before T113 and cover, for tree, horizontal, vertical and radial: zero overlaps by the real node sizes (SC-007); every child with its own parent's subtree; subtree-size spacing (a branch with many children gets more room); the detached node apart from the tree and not hidden; the tree's rows, with each parent centered over its children; the horizontal layout balanced to both sides; the radial sectors; a map with only the main idea; very wide levels; Arabic mirroring (`rtl: true`) of the horizontal and tree layouts; side links never affecting placement; freeform keeping the saved positions; deterministic sibling order.
- [x] T113 [US5] Fix `MapLayoutEngine.place` in lib/features/mind_maps/domain/map_layout.dart (FR-026–FR-033).
  - **Depends**: T112.
  - **Done**: T112 passes and the existing layout, placement and drop tests pass; the domain has no new import; node sizes the engine uses come from a pure domain function that T115 shares with the painter.
- [x] T114 [P] [US6] Write test/unit/features/mind_maps/domain/map_level_look_test.dart and extend mind_map_model_test.dart and map_graph_commands_test.dart.
  - **Depends**: nothing.
  - **Done**: They fail before T115 and cover: the level derived from the hierarchy (main idea 0, its children 1, deeper 2+); the three level looks distinct, decreasing in size, with levels below the third using the third's look and a readable minimum; a node following its level takes the new look after it is moved under another parent; a chosen shape is kept after the move; the other nodes of the level are unaffected; reset to level default; existing-node mapping (a node at the old default `roundedRectangle` follows its level, any other saved shape counts as chosen); Task-linked nodes keep their link in every shape.
- [x] T115 [US6] Implement the Level Look and the shape mode: a pure `MapLevelLook` in the domain, a nullable shape in `MapNodeAppearance` (null means "follows level"), the codec read and write (old default shape read as null; no payload rewrite), and the graph command to choose or reset a shape (FR-034–FR-037, FR-041).
  - **Depends**: T111, T113, T114.
  - **Done**: T114 and T111's tests pass; existing maps open unchanged; the domain and application have no new import; a shape change is one atomic local batch queued through the existing Mind Maps outbox (FR-040).
- [x] T116 [P] [US7] Extend test/unit/features/mind_maps/application/map_settings_test.dart and drift_map_repository_test.dart with the line style.
  - **Depends**: nothing.
  - **Done**: They fail before T117 and cover: saving each of curved, straight and elbow through `MapSettingsCommands.saveSettings`; the setting stored with the map and not with other maps; the default for an existing map; survival after a repository reload (offline restart); a queued sync operation per change; a newer remote version winning a conflict while the losing one stays visible (existing reconciliation).
- [x] T117 [US7] Implement the map line style (`MapLineStyle`: curved, straight, elbow) in `MindMapSettings`, the codec, `MapSettingsCommands` and the repository (FR-038, FR-040).
  - **Depends**: T111, T116.
  - **Done**: T116 and T111's tests pass; no change to `foundation_database.dart`, the generated files or `supabase/` (otherwise T111's decision is revisited first).
- [x] T118 [P] [US6] [US7] Extend test/unit/features/mind_maps/application/map_editor_history_test.dart and the editor Cubit tests with shape change, reset to level default and line-style change.
  - **Depends**: T115, T117.
  - **Done**: They fail before T119 and cover undo and redo of each, in one editing session and after an offline restart (SC-011).
- [x] T119 [US6] [US7] Wire the shape, reset and line-style edits into `MapEditorCubit` and the editor history (FR-042).
  - **Depends**: T118.
  - **Done**: T118 passes and the existing editor history tests pass.
- [x] T120 Add the new strings (shape names, «حسب المستوى», the line-style choice and its three options, their screen-reader names) to `mind_maps_strings.dart` and both ARB files, line by line (FR-043).
  - **Depends**: T110.
  - **Done**: Both files have every key; no JSON tool rewrote them; `flutter gen-l10n` succeeds.
- [x] T121 [P] [US7] Write test/widget/features/mind_maps/map_edge_painter_test.dart (or extend the existing painter tests).
  - **Depends**: T117.
  - **Done**: They fail before T122 and cover: curved, straight and elbow paths for a parent-child pair in LTR and RTL; the elbow's horizontal and vertical segments with a right-angle turn; side links still drawn and distinguishable under each style; line color, width and pattern unchanged by the style; no line crossing its own parent or child node.
- [x] T122 [US7] Implement the painter for curved, straight and elbow lines in lib/features/mind_maps/presentation/canvas/map_edge_painter.dart.
  - **Depends**: T121.
  - **Done**: T121 passes and the existing canvas tests pass.
- [x] T123 [P] [US5] [US6] [US7] Write or extend the Mind Maps widget tests (test/widget/features/mind_maps/map_editor_screen_test.dart, map_idea_sheet_test.dart and a new map_level_look_test.dart).
  - **Depends**: T110, T115, T117, T120.
  - **Done**: They fail before T124 and cover: the three level looks distinct on the canvas; the shape picker with «حسب المستوى» selected by default, choosing a shape and resetting; the line-style choice in the map settings with its three options; titles fitting inside every shape, long titles wrapping or growing; Task-linked nodes in every shape; Arabic and English at 390 and 1440 px and at 320 px with 200% text, nothing clipped, RTL and LTR; keyboard and screen-reader labels.
- [x] T124 [US5] [US6] [US7] Implement the node looks, the shape picker and the line-style setting from the approved boards: `map_node_view.dart`, `map_node_metrics.dart`, `map_scene.dart`, `map_appearance_sheet.dart`, `map_appearance_pickers.dart` and `map_idea_sheet.dart`, with the shared `App*` widgets and `AppColors` tokens (FR-034–FR-036, FR-038, FR-044).
  - **Depends**: T113, T115, T119, T120, T122, T123.
  - **Done**: T123 passes and the existing Mind Maps widget tests pass; renders match the approved boards (owner rule), with any difference recorded in verification.md; no new generic widget outside lib/app/widgets/; the old shape strings and widgets this replaces are removed.
- [x] T128 [US5] [US6] Shape by kind, remove the per-node shape picker (owner, 2026-12-09): the shape follows the node kind (central circle, main idea sharp rectangle, branch pill, task rounded rectangle, note rounded rectangle with a dashed border) while size, title size, fill and border still follow the level; remove the shape and size pickers, `setNodeShape`, `resetNodeShape` and their strings and tests; keep the stored `shape` and `shapeFollowsLevel` values in the codec untouched (FR-035–FR-037, FR-042–FR-044).
  - **Depends**: T124.
  - **Done**: The Mind Maps unit, widget and architecture tests pass, including a test that the five kinds draw distinguishable shapes and that size still changes by level; format and analyze are clean; no code or string of the removed pickers remains.
- [x] T129 [US5] [US6] Remove the selection overflow menu; delete from the edit sheet (owner, 2026-12-09): the «⋮» menu («إضافة أخ», «حذف العقدة») is gone from the phone bar and the wide toolbar; the idea sheet keeps its delete, and the keyboard Enter and Delete shortcuts keep working (Delete asks inside the bar).
- [x] T130 [US5] [US6] Central idea shows its color and icon; six distinct idea colors (owner, 2026-12-09): the palette is blue, purple, red, orange, yellow, green; every older saved value still draws as one of them.
  - **Depends**: T128.
  - **Done**: The Mind Maps widget tests assert no «⋮» on the bar or toolbar and that Delete asks and deletes; the unused keys and the «إضافة أخ» string are removed.
- [x] T125 [US5] [US6] [US7] Extend the existing Mind Maps integration files with no new CI registration: integration_test/mind_maps_editor_test.dart (the four layouts chosen from the arrange menu and placing the map by their own rule; the shape by kind with size by level, a note's dashed border, the central idea showing its chosen color; the line style chosen in the settings sheet; layout, positions, line style and central color after an offline restart) and integration_test/mind_maps_offline_sync_test.dart (line style, layout and the central color made offline, kept across a restart, then synced to a second device through the local fake cloud). The Arabic and English route file mind_maps_localized_route_test.dart is only rerun.
  - **Depends**: T128.
  - **Done**: They pass on Windows locally; the three files are already in the CI lists. No test here talks to staging.
- [x] T126 Rerun the parts of the local gate the change touches (format, analyze, the Mind Maps unit and widget folders, the architecture folder, and the Mind Maps integration files on Windows) and record them in verification.md.
  - **Depends**: T125.
  - **Done**: All green; the full `flutter test` and the PR gate (T091) cover the rest.
- [x] T131 [US6] Note as a sticky note (owner, 2026-12-11): a note is a small square-ish card with one folded end-top corner and no dashed border (task stays a rounded rectangle with its status circle); `MapNodeStyle.dashed`, `noteDashLength` and `noteDashGap` are removed; sizes and fold from the map tokens (FR-035).
  - **Done**: Widget tests cover the sticky outline (fold at top-right in English, top-left in Arabic), the task unchanged, and every kind holding its title in Arabic and English at 390 and 1440 px and 200% text.
- [x] T132 [US6] No icons on ideas (owner, 2026-12-11): remove the icon from every idea including the central one, the icon picker from the idea sheet and the preview, and their strings and code; keep the stored `icon` field unchanged in the domain and codec (FR-045).
  - **Done**: A widget test finds no icon on any kind; the saved icon survives an edit; the icon ARB keys and `map_icons.dart` are gone.
- [x] T133 [US6] Default color by kind (owner, 2026-12-11): central theme accent, main idea blue, branch purple, task green, note yellow when no color was chosen; a picked color wins; the idea sheet marks the default; stored colors are never rewritten (FR-046).
  - **Done**: Widget tests cover each kind's default, the user override, the kind change with no chosen color and the marked default swatch.
- [x] T134 [US5] Auto-arrange switch (owner, 2026-12-11): a per-map «ترتيب تلقائي» switch in the arrange menu, on by default, stored as `autoArrange` in the map settings JSON next to `lineStyle` (the server only requires the settings to be an object, so no migration); add, delete and a new parent arrange the map again in the same undoable edit (FR-047).
  - **Done**: Unit tests cover the codec round trip with a missing key meaning on, add/delete/new parent arranging, off and freeform keeping positions, and undo restoring positions; the integration editor test switches it off and sees it after a restart.
- [x] T135 [US5] Auto-arrange keeps the layout (owner, 2026-12-11): while on, a dragged idea glides back to its place when released (320 ms `AppMotion.mapMove`, standard curve; reduced motion: jump) with no position write and no undo entry; arrow-key nudges do nothing; dropping on another idea still re-parents then arranges; turning it on arranges the map at once in the same edit as saving the flag (one undo reverts both); off keeps drags as before (FR-047).
  - **Done**: Widget tests cover the snap-back (no revision change, no undo entry), ignored nudges, re-parent by drop and a kept drag with it off; unit tests cover turning on arranging with one undo and turning off keeping positions; the integration editor test still passes.
- [x] T136 [US6] Note is a square (owner, 2026-12-11): same corner radius and border width as a task, no folded corner, yellow default kept, own square size in `MapLevelLook`; delete `map_sticky_border.dart` and the `noteFold`, `noteFoldShare`, `noteFillShare` and `noteRadius` tokens (FR-035).
  - **Done**: Widget tests cover the note's decoration (task's radius and border, a plain box, no fold, no dashes) and the title fitting at 390/1440 px, Arabic and English, 200% text.
- [x] T137 [US6] Map appearance sheet without a new-idea color (owner, 2026-12-11): remove «لون العقد الجديدة» from the sheet and its strings; a new idea gets no chosen color; the stored map-level color stays in the codec unchanged but is not used for drawing (FR-046, FR-048).
  - **Done**: Widget tests show the sheet has no color section and saves the stored default unchanged; unit tests show a new idea has no chosen color and the codec round-trips the stored value.
- [x] T138 [US6] Line style by kind, fixed thickness (owner, 2026-12-11): remove «مظهر الروابط الجديدة», the thickness choice and the line preview from the sheet, with their strings and the `lineWidths` token; a line's style comes from the child idea's kind (main idea and branch solid, task dashed, note dotted) and every line is 2.5 thick (`AppMapSizes.lineWidth`); stored per-link pattern and width stay and are ignored for drawing; the per-map line shape stays (FR-049).
  - **Done**: Painter tests cover solid, dashed and dotted by child kind, the fixed width, and stored link patterns and widths being ignored; widget tests show no link-look or thickness sections.
- [x] T139 [US6] Step link storage (owner, 2026-12-11): `MindMapNode.stepId`, the nullable `step_id` column with schema v13 and an automatic migration that keeps every row, the codec reading and writing `stepId` (a missing key reads as none), and the AGENTS.md schema number (FR-052). The server stores the node payload as jsonb unchanged (migrations 0010 and 0013 validate only the known keys), so no Supabase change.
  - **Done**: A migration test upgrades v12 (and v8 to v11) keeping every row with a null `step_id`, then restarts without a migration; the older migration tests expect v13; the codec round-trips `stepId` and reads a payload without it; the Drift repository keeps it after a restart and in a duplicated map.
- [x] T140 [US6] Turn a task into a map (owner, 2026-12-11): `MapFromTaskCommands`; «تحويل لخريطة ذهنية» in the task row menu and the task sheet (wired by the app, Tasks does not import Mind Maps); «خريطة جديدة» asks from scratch or from a task, with a searchable task list; the new map opens in the editor (FR-050, FR-051).
  - **Done**: A unit test shows the central idea linked to the task and one linked branch per step in step order, arranged, with a failure and an empty-steps case; widget tests cover the menu action, the task sheet action, the choice sheet with its task picker and opening the editor.
- [x] T141 [US6] Steps and branches stay in sync (owner, 2026-12-11): the editor reads steps through the Tasks port, completing or renaming either side changes the other, a deleted step turns its idea into an ordinary one and a deleted idea leaves the step (FR-052).
  - **Done**: Cubit tests cover step tick to branch completed and back, branch completion ticking the step, both rename directions, step deleted, branch deleted and nothing unlinked while the Task is unknown; an integration test converts a task with steps, ticks a step in the map and sees it ticked in Tasks (Windows).
- [x] T142 [US3] Session counter on Focus (owner, 2026-12-13): `focusSessionsNeeded` and `FocusTaskProgress`, the estimate in `FocusTaskOption`, `watchTaskSessionCounts` on the sessions repository, «جلسة X من N» in the task picker and on the timer card, «اكتملت الجلسات N من N» when all are done (FR-053, FR-054).
  - **Done**: Unit tests cover N with rounding up, X, the done state and no estimate; a repository test counts linked sessions per task and owner; a widget test shows the counter in the picker and on the timer card in English and Arabic and advances it when linked sessions are completed.
- [x] T143 [US3] Session hint in the task sheet (owner, 2026-12-13): «≈ N جلسات تركيز» under the estimated duration with Arabic plural forms, the focus length passed by the app to the Tasks screen (FR-053).
  - **Done**: A widget test shows the line live while typing, in English and in the Arabic forms for 1, 2, 3, 10 and 11, and hides it without a duration or without the app wiring.
- [x] T144 [US3] Task focus plan: data (owner, 2026-12-13): `TaskFocusPlan` and its rules in the Tasks domain (needs a duration, focus length at most the duration, lowering clamps, clearing removes), `focusPlan` on `Task`, the create and edit commands, four nullable columns with schema v14 and an automatic migration that keeps every row, and the AGENTS.md schema line (FR-055).
  - **Done**: Unit tests cover the rules, the commands (create, edit, clamp, clear) and a v4..v13 to v14 migration that keeps every task and starts with no plan; the older migration tests expect v14.
- [x] T145 [US3] Task focus plan: sync (owner, 2026-12-13): the task codec writes an optional `focusPlan` object (a missing key reads as none), the Drift repository stores and reads the four columns. No server migration is needed: the tasks RPC stores the payload unchanged.
  - **Done**: Codec round-trip, an old payload without the key, a malformed plan, and the repository persisting and clearing the plan are tested.
- [x] T146 [US3] Task focus plan: schedule on Focus (owner, 2026-12-13): `FocusTaskPlan` in `FocusTaskOption` through the Tasks adapter, the pure `FocusTaskSchedule` helper, and `FocusState.progressFor` using the plan's focus length (FR-053, FR-054, FR-055).
  - **Done**: Schedule tests (120/25/4 gives 5 sessions with a last of 20, a long break after the 4th and none after the last; 60/60 gives one session and no break; 90 minutes with 50 focused gives 25 next and then 15) and an adapter test that the plan reaches Focus.
- [x] T147 [US3] Focused minutes per task (owner, 2026-12-13): `watchTaskFocusedMinutes` on the sessions repository (read only, no schema change) and `FocusState.taskFocusedMinutes` with `scheduleFor`.
  - **Done**: A repository test sums completed session minutes per linked task and owner, live; breaks are never stored.
- [x] T148 [US3] Task sheet: «إعداد التركيز» (owner, 2026-12-13): a switch under «المدة التقديرية», disabled with «حدّد المدة الأول» while there is no duration; on, four `AppNumberStepper` rows laid out as the Focus lengths sheet (the shared `AppStepperRow`): focus time (at most the duration), short break, long break, a long break after every 2..8 sessions, starting from the user's current Focus lengths passed by the app (`focusDefaults`) and 4. Lowering the duration below the focus time sets it to the duration with «اتظبط وقت التركيز على مدة المهمة»; clearing the duration turns the section off; the «≈ N جلسات تركيز» hint uses the plan's focus length; saved through `CreateTaskInput` and `EditTaskInput` (FR-056).
  - **Done**: Widget tests (English and Arabic) cover the disabled switch and its note, the four defaults, the focus stepper maximum, the clamp and its note, clearing the duration, the hint, a saved plan on create and edit, turning it off, and no section without the app wiring.
- [x] T149 [US3] Focus page: the linked task's setup (owner, 2026-12-13): a task with a plan lends the idle timer its lengths (focus = the next session, only the remainder for the last; the plan's breaks) and shows «جلسة X من N» with the plan summary and «تعديل الإعداد»; a task with a duration and no plan shows «ظبّط إعداد التركيز للمهمة»; both open the custom-lengths sheet UI pointed at the task (four steppers) and save through the new `FocusTaskActionsPort` (checked by the Tasks rules); a task without a duration works as before. The custom lengths of a linked task never pass its duration (FR-056).
  - **Done**: Widget tests cover linking, the remainder, editing and setting a plan from Focus, the focus maximum in both sheets, a refused save, a task without a duration and the hidden buttons without the port; an adapter test covers the plan save (valid, over the duration, no duration, another account) and the completion.
- [x] T150 [US3] After a planned session (owner, 2026-12-13): the next mode is prepared (short break, or long after every N-th session; the next focus session is sized to what is left) and waits for Start; after the last session no break is prepared, the user's own lengths come back and «المهمة خلصت؟» asks: «أيوه، خلصت» completes the task through the Tasks completion path, «لسه» keeps it open and Focus works with the global lengths (FR-056).
  - **Done**: Widget tests cover short then long break, the sized last session, «أيوه», «لسه» and extra time after it without asking again; an integration scenario (Windows) runs a two-session planned task to its completion.
- [ ] T127 The product owner checks the Mind Maps rework on Windows and on the iPhone: the four layouts on a real map (SC-007), the level looks identified at a glance (SC-008), the shape by kind (task and note told apart at a glance), the three line styles and their sync to a second device (SC-009), an existing map opening unchanged (SC-010), and the look against the approved boards.
  - **Depends**: T126.
  - **Done**: The owner's reported results are recorded in verification.md. Nothing is claimed without them; agents never mark this task.

---

## Phase 8: Polish, verification and handoff

**Note (2026-12-08)**: Phase 7d was added after T091 and T092 were first done, so both are reopened. Run them again on the final head after Phase 7d; their earlier evidence stays in verification.md.

- [x] T078 [P] Remove the «قريبًا» Focus entries outside «إنجاز» (D5): the Focus hub in lib/features/today/presentation/widgets/today_quick_hubs.dart and the Focus entry in lib/features/today/presentation/widgets/prayer_track_hub.dart (re-index `_open` and `_subtitle`, so Adhkar and Qiyam keep their actions and live subtitles); also remove Home's sample Focus surfaces (owner decision 2026-11-24): the timeline's sample Focus block (lib/features/today/presentation/widgets/today_timeline_section.dart), the Pomodoro sample in `TodayFocusReflectionCard`, the Focus preview metric in dashboard_preview_data.dart, and `DashboardPreviewFeature.focus` with its route mapping in lib/app/app.dart; remove `dashboardComingSoonFocusTitle` and every other string these used from both ARB files once nothing uses them; update test/widget/features/today/dashboard_navigation_test.dart, adhkar_entry_points_test.dart, qiyam_entry_points_test.dart, adhkar_qiyam_live_values_test.dart and test/widget/features/prayer/prayer_track_hub_test.dart.
  - **Depends**: T039.
  - **Done**: The updated tests pass; Quran stays «قريبًا»; nothing references `dashboardComingSoonFocusTitle` or `DashboardPreviewFeature.focus`; Home has no sample Focus data and no Focus entry, so Focus is reached from «إنجاز» only (D5).
- [x] T079 [P] Add test/architecture/focus_boundaries_test.dart.
  - **Depends**: T068, T076.
  - **Done**: With negative controls: Focus domain and application import no Flutter, Drift, Supabase, uuid, `flutter_local_notifications` or `audioplayers`; Focus reads Tasks only through `TasksFocusAdapter` and Tasks application, and never imports Tasks data or presentation; no other feature imports Focus data or presentation (the overview uses its own port; `lib/app/` may compose); no Focus file imports Prayer; `client_secret_scan_test.dart` still passes.
- [x] T080 [P] Add the three integration files to the `tasks` suite in .github/scripts/run-android-integration.sh and to the `tasks` group in .github/scripts/run-ios-integration-group.sh as suites `focus-flow`, `focus-offline-sync` and `focus-localized-route`; add `focus-*` to the suite-name pattern; give `focus-offline-sync` the same local-Supabase and hosted-staging treatment as `prayer-offline-sync`.
  - **Depends**: T069, T077.
  - **Done**: .github/scripts/tests/test_mobile_runners.py is extended (every Focus entry registered once on Android and iOS; the hosted Focus sync treatment) and `python -m unittest discover -s .github/scripts/tests -p "test_*.py"` passes.
- [x] T081 Add the three files to the Linux, Windows (with the local-Supabase case for `focus_offline_sync_test.dart`) and macOS lists in .github/workflows/foundation-ci.yml, and add `'specs/010-focus-pomodoro/**'` to the `pull_request` paths.
  - **Depends**: T080, T006.
  - **Done**: .github/scripts/tests/test_ios_groups_and_pub_get.py is extended (the Focus files in every desktop gate; the hosted Focus sync on non-production staging; the five-target gate still depends on every job) and passes.
- [x] T082 Run the local gate and record the exact commands and results in verification.md: `dart format --output=none --set-exit-if-changed lib test integration_test`, `flutter analyze`, `flutter test`, `supabase start -x mailpit && supabase test db`, `python -m unittest discover -s .github/scripts/tests -p "test_*.py"`, and the three integration files with `-d windows` (kill any stuck `namma_project.exe` first).
  - **Depends**: T078, T079, T081.
  - **Done**: All green. Any failure is fixed at its specific cause.
- [x] T083 [P] Dependency and manifest audit.
  - **Depends**: T082.
  - **Done**: Recorded in verification.md: the only new packages are `flutter_local_notifications` and `audioplayers` at their pinned versions with their licenses (D1, noting that the constitution's technology list names `just_audio` and the owner chose `audioplayers`); the only new Android permissions are `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` and `SCHEDULE_EXACT_ALARM` (no `USE_EXACT_ALARM`); the only new asset is `assets/sounds/focus_chime.wav`; no secret in the client.

### Success-criteria evidence

- [x] T084 SC-001 and SC-005: record in verification.md the two-tap proof (T042, T077) and the widget matrix (every Focus screen, the floating timer and the overview card in AR and EN at 390 and 1440 px, and at 320 px with 200% text, nothing clipped, `mm:ss` not mirrored).
  - **Depends**: T082.
  - **Done**: Each SC links to the named tests and the observed run.
- [x] T085 SC-002: record the planned-end arithmetic tests (T019) and run quickstart scenario 12 on an Android emulator (agent): start a 25-minute focus, lock the screen or background the app for 25 minutes, return.
  - **Depends**: T082.
  - **Done**: The emulator image, Android version, build and the observed difference from the planned end are recorded, with no estimates. The iPhone result is the owner's (T088).
- [x] T086 SC-003 and SC-004: record the 100-repeat tests (T027, T069), the pgTAP replay proofs (T015, T016) and the offline-sync results on the local stack and, after T089, on hosted CI with the run URL.
  - **Depends**: T082.
  - **Done**: Each result names its command, target, date and run URL; the hosted part stays pending until T089.
- [x] T087 SC-006 (agent part): on an Android emulator with permission granted, run quickstart scenarios 22–24 and record the notification with `adb shell dumpsys notification --noredact` (post time against the planned end), with and without the exact-alarm permission; record that the hosted macOS job schedules without error (display not claimed) and that Linux shows the in-process notification only while the app runs.
  - **Depends**: T082.
  - **Done**: The observed delay is recorded; nothing is claimed for iPhone or Windows display (T088).
- [ ] T088 The product owner checks Focus on the iPhone and on Windows: the built Focus page, floating timer and overview card match the approved canvas; a full focus and break cycle by touch and by keyboard; the chime (and that it does not stop music); the notification while away within 5 s (SC-006, scenarios 22–24); the floating timer over other worlds; VoiceOver or Narrator on a running timer for 2 minutes (scenario 21).
  - **Depends**: T082.
  - **Done**: The owner's reported results are recorded in verification.md for SC-002 (iPhone), SC-005 and SC-006. Nothing is claimed without them; agents never mark this task.

### Staging, closing docs and the gate

- [x] T089 With the owner's explicit approval in the conversation, push migration 0018 to the staging project `namaa_satging` (ref `qfjwybbmqhpxxikubhuh`; never production), then run the hosted Focus offline-sync entry through CI.
  - **Depends**: T081, T082.
  - **Done**: The staging migration (command, date) and the hosted result with its run URL are recorded in verification.md.
- [x] T090 Update AGENTS.md: a row for 010 Focus (Pomodoro) in the feature table, `kFoundationSchemaVersion = 12`, the latest migration `0018_focus_sessions.sql`, Pomodoro removed from "Not built yet", the Focus tab no longer "coming soon", the Focus integration files in the CI notes, and §4's owner test devices (iPhone and Windows, plus the Android phone CPH2481 when it is available; owner, 2026-11-24); finalize verification.md and the task states.
  - **Depends**: T084, T085, T086, T087, T089, T099, T108, T126.
  - **Done**: Every SC-001…SC-006 links to its evidence; any unrun item (including T088 if the owner has not reported) stays unchecked. This is done before the final gate run, so the closing docs do not restart CI.
- [ ] T091 (reopened 2026-12-08: Phase 7d added 2026-12-08, rerun on the final head) Run the full PR-to-develop gate ("Foundation and feature five-target gate") on the final head, and record the run URL and SHA in verification.md.
  - **Depends**: T090, T126.
  - **Done**: Every job is green, including the iOS and macOS builds that prove T005. Same-head reruns are made only for infrastructure failures, after reading the logs.
- [ ] T092 (reopened 2026-12-08: Phase 7d added 2026-12-08, rerun on the final head) Audit tasks.md against FR-001…FR-044 and SC-001…SC-011, and report the closure recommendation to the owner.
  - **Depends**: T091.
  - **Done**: The report names any remaining blocker. Merging into `develop` (merge commit) happens only on the owner's go.

---

## Dependencies and execution order

```text
Phase 1 Setup (T001–T006)
  └─> Phase 2 Foundational (T007–T018): domain values, XP rule and source, v12, 0018 + pgTAP, clock/identity
        └─> US1 (T019–T042)  MVP: timer, completion, XP, chime, Focus page, route
              ├─> US2 (T043–T051)  controls; extends the US1 timer and page
              │     └─> US3 (T052–T058)  task link; needs the US2 service methods (T046)
              ├─> US4 (T059–T069)  history, totals and sync; needs T026, T047 and T017
              └─> Phase 7 (T070–T077)  notification, floating timer, overview card; needs T046 and T060
                    └─> Phase 7d (T110–T141)  Mind Maps structure and look; independent of Focus code
                          └─> Phase 8 (T078–T092)  D5 removals, architecture, CI, evidence, staging, gate
```

- US1 needs only Phases 1–2. US2 extends US1's timer, service and page, so it follows US1.
- US3 needs the service from US2 (T046) and Tasks; its history row is shown by US4 (T063).
- US4's history and statistics need US1's repository (T026) and the Cubit (T047); its sync needs 0018 (T017).
- Phase 7 needs the service with all transitions (T046), the countdown (T033) and, for the overview card, the repository (T060).
- Phase 7d touches only `lib/features/mind_maps/`, its tests and the ARB files, so it needs none of the Focus tasks. Inside it: the design (T110) comes first and the owner approves it before any widget (T123–T124); T111 decides storage before T115 and T117; the layout (T112–T113) and the level look (T114–T115) share the node-size function, so T115 follows T113; the editor wiring (T119) follows both T115 and T117; the strings (T120) and the painter (T121–T122) come before the screens (T124).
- T091 and T092 were reopened on 2026-12-08: the final gate and the audit run once, on the final head after T126, and the owner's check T127 may run in parallel with them.
- T089 (staging push) needs the owner's approval; the hosted Focus sync and therefore the final gate (T091) cannot pass before it.

## Parallel opportunities

- **Phase 1:** T002 and T003 run in parallel after T001; then T004, T005 and T006.
- **Phase 2:** T007, T009, T011, T013, T015 and T018 run in parallel (separate files); T016 after T009; T017 waits for T015 and T016; T014 after T013.
- **US1:** T019, T032 and (after T022) T023 run in parallel; T021 after T020; T025 and T027 after T024; T029 after T028; T031 and T034 after T030; T037 after T036.
- **US2:** T043 alongside US1's page tasks; then T045; T049 after T048.
- **US3:** T052 runs as soon as Phase 2 is done; T054 after T046 and T053; T056 after T055.
- **US4:** T059 and T065 run in parallel; then T067 after T066; T063 after T062.
- **Phase 7:** T070, T073 and T075 run in parallel (separate test files); their implementations T071/T072, T074 and T076 are sequential because they share the ARB files, `app.dart` and `configure_dependencies.dart`.
- **Phase 8:** T078, T079 and T080 run in parallel; T083–T087 after T082.
- **Phase 7d:** T110, T111, T112, T114 and T116 start together (separate test files); T118, T121 and T123 are written in parallel once their implementations exist; T113, T115, T117, T119 and T122 are sequential where they share `map_layout.dart`, `mind_map.dart`, the codec and the Cubit; T120 (ARB files) and T124 (screens) never run alongside other ARB or `foundation_database.dart` work.

### Parallel example: User Story 1

```text
After Phase 2:
  T019 focus_timer_test.dart          (domain)
  T032 app_countdown_text_test.dart   (shared widget)
After T022:
  T023 focus_unit_of_work_test.dart   (data)
After T030:
  T031 asset_focus_chime.dart         (platform adapter)
  T034 focus_cubit_test.dart          (presentation)
```

## Implementation strategy

1. **MVP:** Phases 1–2 plus US1 (T001–T042). That gives a working, offline Focus tab: a 25/5 focus with pause and resume, exactly-once recording with capped XP, the chime, restore after restart or a closed app, and the route replacing «قريبًا». It can be demonstrated on its own.
2. **Add US2** (controls) to reach the owner's P1 scope: presets, custom lengths, ±1, reset and skip.
3. **Add US3** (task link) and **US4** (history, statistics and sync).
4. **Add Phase 7**: the notification, the floating timer and the overview card.
5. **Close:** Phase 8. The staging push (T089) and the merge each need the owner's explicit go; the owner's device checks (T088) are reported by the owner.

## Counts

- **Setup:** 6 tasks (T001–T006).
- **Foundational:** 12 (T007–T018).
- **US1:** 24 (T019–T042), plus 8 in Phase 7 (T070–T077): 32 in total.
- **US2:** 9 (T043–T051).
- **US3:** 7 (T052–T058).
- **US4:** 11 (T059–T069).
- **Polish, verification and handoff:** 15 (T078–T092), of which T088 is the owner's and T089 needs the owner's approval.
- **Custom lengths (Phase 7b):** 7 (T093–T099).
- **Full-screen timer (Phase 7c):** 10 (T100–T109), of which T109 is the owner's.
- **Session counter and task focus plan (owner, 2026-12-13):** 9 (T142–T150).
- **Mind Maps structure and look (Phase 7d):** 32 (T110–T141), of which the board approval in T110 and the check T127 are the owner's. T091 and T092 are reopened (2026-12-08) and rerun after T126.

The total is 142 tasks.
