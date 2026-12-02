# Implementation Plan: Focus (Pomodoro) in «إنجاز»

**Branch**: `namaa/ui-worlds-foundation` (owner decision 2026-11-24) | **Date**: 2026-11-24 | **Spec**: [spec.md](spec.md)

**Input**: the clarified 010 specification; Constitution v2.0.1; `namaa_plan.md` §12; the prototype's `PomodoroView.tsx`; and the shipped XP ledger, sync engine, Qiyam/Adhkar units of work, migrations 0015–0017, the encrypted Drift database (v11), the «إنجاز» overview, the app frame and the router.

## Summary

Build the «التركيز» tab of «إنجاز» as a new local-first domain, **Focus**: a Pomodoro timer with focus, short-break and long-break modes, the 25/5 and 50/10 presets and custom lengths, completed-session history and statistics, an optional link to an open task, and XP.

- **Timer.** A pure domain value computed from a UTC planned end, never from frames (FR-005). Its state lives on the device only, in the encrypted preferences table, and is restored at app start, so a session that ended while the app was closed is recorded once at its planned end.
- **Sessions.** Only a focus timer that reaches zero is recorded. Completion is one local transaction: the immutable session, a provisional `focus_done` award, one outbox operation and the next timer state. A session ID created at start makes every retry a no-op (SC-003).
- **XP.** `max(5, round(15 × minutes / 25))`, capped at 120 per local day. The server is the authority, as for every award: it computes the amount and the cap under a per-day lock; the device applies the same rule provisionally and settles to the server's amount.
- **Sync.** Append-only, single-writer records: a typed RPC `apply_focus_session_v1` in migration 0018 with operation receipts and identity checks. No base version, newest-wins or conflict table is needed for a record that has one version.
- **Around the page.** A shared countdown text, an optional floating timer in the app frame (hidden on Focus and full-screen pages), the overview's Focus card through its own port, and a local notification at the end of a timer.
- **Owner decisions D1–D5** (research.md, answered 2026-11-24) and the **approved Claude Design canvas** (2026-11-24, recorded with four adjustments in contracts/focus-ui.md).

This command produces design artifacts only.

## Technical Context

**Language/Version**: Dart ^3.11.5; Flutter 3.41.8, as pinned in CI (`FLUTTER_VERSION`).

**Primary Dependencies**: the existing flutter_bloc, Drift/sqlite3mc, supabase_flutter, get_it, go_router, intl, timezone 0.11.2, uuid 4.6.0 and ARB/gen_l10n. **Approved by the owner (D1, 2026-11-24; versions updated 2026-11-29 to stay on Flutter 3.41.8):** `flutter_local_notifications` (22.3.3, in the constitution's list) for FR-021, and `audioplayers` (6.7.1) for the bundled chime. The constitution's technology direction names `just_audio`; `audioplayers` is an owner-approved deviation (one plugin for all five targets), recorded here and in verification.md, with no constitution change. One new asset: `assets/sounds/focus_chime.wav`, synthesized for the project from the prototype's tone (no third-party license).

**Storage**: the encrypted Drift schema goes v11→v12 with one additive table, `focus_sessions`; `xp_awards`, `pending_changes` and `foundation_preferences` are reused (the device timer state and choices are preference keys, with no schema). Supabase migration `0018_focus_sessions.sql` adds `focus_sessions`, `focus_operation_receipts`, `focus_session_xp_v1`, `apply_focus_session_v1`, RLS and grants, and reuses `xp_awards` with the source `focus_done`.

**Testing**:
- **Unit:** the `FocusTimer` transitions with a fake clock; the XP and cap vectors (shared with SQL); the completion command and unit of work (exactly once, rollback); restore and owner guard; the alert and chime ports through fakes; the dispatcher settlement and inbound reader; real v1…v11→v12 migration fixtures.
- **SQL:** pgTAP for account isolation, operation integrity, immutable identity ("conflict") and XP/cap (`supabase/tests/focus_*_test.sql`).
- **Cubit and widget:** the Focus page, floating timer and overview card in AR/EN, 320–1440 px, 100–200% text.
- **Integration:** three device files in the existing `tasks` mobile groups and the desktop lists; the notification is checked per target by hand (SC-006).

**Target Platform**: Android, iOS, Windows, macOS and Linux. Scheduled notifications on Android, iOS, macOS and Windows; on Linux only while the app runs (the plugin does not schedule there).

**Project Type**: the existing Flutter mobile/desktop app with its Supabase backend.

**Performance Goals**:
- The countdown is accurate to ±1 s after 25 minutes in the background (SC-002): it is computed from the planned end on every frame it shows.
- No per-second state emission: one end timer per run, a re-check on resume, and countdown widgets that repaint once per second only while mounted.
- A completion seen live is recorded within 1 s of the end; one seen on resume or restore, immediately.
- History pages of 50 and the totals come from indexed reads and one aggregate query; ≤ 100 ms for 3,000 sessions.
- The notification shows within 5 s of the end with permission granted (SC-006; Android depends on D2).

**Constraints**:
- Local-first: every action works offline; the timer never waits for the network.
- The running timer is device-only and never synced (FR-011); completed sessions are read-only (FR-012).
- Lengths 1–180 minutes; XP per session 5–108; at most 120 Focus XP per local day; the server rejects dates more than two days ahead.
- Focus never changes a task (FR-014) and has no dependency on Prayer (out of scope).
- No session type, no prayer awareness, no general Notifications feature or settings, no sound picker, and no Home/Today changes except removing the «قريبًا» Focus entry (D5) (spec, Out of scope).
- Debug preview stays local-only.

**Scale/Scope**: one running timer per device; a few to ~20 sessions per owner per day; history unbounded, read in pages; sync pages bounded per pass.

## Constitution Check

*Gate result before research and after design. PASS means the design complies; it does not mean the implementation is verified.*

| Principle | Before research | After design |
|---|---|---|
| I. Five-target parity | PASS: one behavior on all targets. | PASS: pure-Dart timer and rules; integration on all five targets through existing groups. Notification delivery differs by platform (Linux: only while running), which is the constitution's stated exception. |
| II. Explicit ownership | PASS: a new owning domain. | PASS: `lib/features/focus/` owns sessions and timer rules; Tasks is read through `FocusTasksPort`; the overview reads Focus through `OverviewFocusPort`; the frame only hosts a widget; architecture tests extended. |
| III. Durable/local-first | PASS: encrypted store, offline. | PASS: additive v12 migration with fixtures and recovery; one completion transaction (session + award + outbox + timer state); restore at start. |
| IV. Safe synchronization | PASS: per-owner identity. | PASS: receipts per `(owner, operation_id)`, fingerprints, identity locks, RLS-only access, no direct client writes. Newest-wins/visible-conflict has nothing to act on for an immutable single-writer record; a second version is rejected as an integrity error (research R6). Logout only clears the device timer. |
| V. Sacred/financial invariants | N/A: no Quran or Finance change. | N/A. |
| VI. Central state/XP | PASS: Cubits and the shared ledger. | PASS: one server XP authority (`apply_focus_session_v1`) with the cap under a per-day lock; insert-only awards; the provisional amount is settled once; one in-process timer authority (`FocusTimerService`). |
| VII. Arabic/accessibility | PASS: ARB pipeline. | PASS: AR/EN strings, RTL, unmirrored digits, minute-granularity semantics with no per-second announcements, keyboard reachable, 320 px at 200%. |
| VIII. Evidence/simplicity | PASS: prototype parity scope. | PASS with owner gate: one table, no conflict table, no new timer framework; two new packages proposed with a present use and **not added until the owner approves (D1)**. |
| IX. Protected data | PASS: encrypted store. | PASS: sessions and the device timer state (with a task title) are in the encrypted database; no secret in the client; preview isolated. |
| Definition of Done | — | Planned: behavior specified; contracts explicit; invariants, offline and sync tested; migration and targets verified; RTL/accessibility checked; analyze and tests green; owner decisions D1–D5 answered and recorded in research.md, not hidden in code. |

No exception is required. The package approvals (D1, D2), the staging push of 0018 and the notification checks on devices are implementation and release gates that need the owner. They are not claimed here.

## Phase 0: Research

[research.md](research.md), R1–R16, covers:
- feature ownership;
- the wall-clock timer model;
- the device timer state and restore;
- exactly-once completion, including a session that ended while closed;
- the XP amount and the 120 XP daily cap (server authority, provisional device amount);
- the append-only sync shape and why there is no conflict table;
- schema v12 and migration 0018;
- lengths, presets and the nudge;
- the completion notification (package, permissions, per-target scheduling and checks);
- the chime;
- the floating timer in the frame;
- the overview card port;
- the shared countdown text and its accessibility;
- the task link;
- replacing the «قريبًا» tab;
- preview and CI placement;
- **Owner decisions D1–D5** (answered 2026-11-24: packages `flutter_local_notifications` and `audioplayers` approved, Android exact alarms, the cap lowers later-synced XP, nudges count in the length, and the «قريبًا» Focus entries on Home and «سكينة» are removed).

## Phase 1: Design and Contracts

- [data-model.md](data-model.md): identities, domain values, device keys, the local v12 table and completion transaction, remote 0018, transitions and migration integrity.
- [contracts/focus-application.md](contracts/focus-application.md): the ports, `FocusTimerService`, `CompleteFocusSession`, the sync service, the Cubits and the overview port.
- [contracts/focus-sync.md](contracts/focus-sync.md): the outbox payload, the RPC, locks, the cap, errors, settlement, the inbound reader and the pgTAP proofs.
- [contracts/focus-ui.md](contracts/focus-ui.md): the route, the Focus page states, the floating timer, the overview card, the notification texts, keys and ARB strings.
- [quickstart.md](quickstart.md): the validation commands and scenarios mapped to SC-001…006.

### Implementation sequencing (input for tasks.md)

0. Owner gate: the approved Claude Design canvas (D1–D5 answered 2026-11-24). Steps 1–4 do not depend on it.
1. Domain, test-first: `FocusTimer`, `FocusLengths`, `FocusSession`, `focus_xp.dart`; `XpAward` accepts `focus_done`.
2. Data: the v12 table, migration and fixtures; `DriftFocusSessionRepository`; `DriftFocusUnitOfWork`; `PreferenceFocusTimerStore`; `TasksFocusAdapter`.
3. Cloud: migration 0018 and the four pgTAP files; the gateway, dispatcher, reader and `FocusSyncService`; the dispatch-router registration.
4. Application: `FocusTimerService` (owner scope, restore, end timer) and `CompleteFocusSession`.
5. Platform (after D1/D2): `LocalNotificationFocusAlerts` with the per-target setup; `AssetFocusChime` and the asset.
6. Presentation (from the approved canvas): `AppCountdownText`, `FocusCubit` and `FocusScreen`, `FocusFloatingTimer` in the frame, the overview card and port; the ARB strings; the route, destinations and intro; removal of the «قريبًا» page strings.
7. Integration: composition and preview adapters; the integration files in CI; the SC evidence; the owner's device checks; the full gate on the final head; AGENTS.md updated (feature table, schema v12, migration 0018) in the same PR.

### Verification mapping

| Requirements | Proof |
|---|---|
| FR-001, FR-019 | Route and destination widget tests; `focus_localized_route_test.dart`; the widget matrix (AR/EN, widths, text scale). |
| FR-002…006 | `FocusTimer` transition tests with a fake clock; Cubit tests; `focus_flow_test.dart`. |
| FR-005, SC-002 | Planned-end arithmetic tests across simulated sleep; scenario 12 on a device. |
| FR-007 | Chime only for live, unmuted completions (fake port); mute persisted. |
| FR-008, FR-009, FR-012 | Completion command and unit-of-work tests; no update/delete path (repository API and RLS grants). |
| FR-010, SC-003 | XP and cap vectors in Dart and pgTAP; 100 repeated completions and replays; concurrent same-day pgTAP. |
| FR-011, SC-004 | Offline/restart tests; `focus_offline_sync_test.dart`; the two-device scenarios. |
| FR-013, FR-014 | `TasksFocusAdapter` tests (open tasks only, no writes); the title snapshot kept after task deletion. |
| FR-017, FR-018 | Repository page and aggregate tests; history and empty-state widget tests. |
| FR-020 | Semantics tests (minute granularity, no live region, one announcement per state change); scenario 21. |
| FR-021, SC-006 | Alert-port tests for schedule/reschedule/cancel; per-target notification evidence (quickstart). |
| FR-022 | Overview adapter and card tests; architecture test. |
| FR-023 | Frame widget tests: visible on other pages, hidden on Focus, in `AppFullScreen` and when off or idle; never over the navigation. |
| SC-001 | Widget/integration test: overview → tab → Start in two taps. |
| SC-005 | The widget matrix at 390, 1440 and 320 px with 200% text, AR and EN. |

## Project Structure

### Documentation (this feature)

```text
specs/010-focus-pomodoro/
├── spec.md
├── plan.md                 # this file
├── research.md
├── data-model.md
├── quickstart.md
├── checklists/requirements.md
├── contracts/
│   ├── focus-application.md
│   ├── focus-sync.md
│   └── focus-ui.md
└── tasks.md                # Phase 2 ($speckit-tasks), not created here
```

### Source code (planned)

```text
lib/features/focus/
├── domain/
│   ├── focus_mode.dart, focus_lengths.dart, focus_timer.dart     # timer value and transitions
│   ├── focus_session.dart, focus_task_link.dart
│   └── focus_xp.dart                                             # amount + daily cap
├── application/
│   ├── focus_clock_port.dart, focus_identity_port.dart
│   ├── focus_timer_state_port.dart, focus_session_repository.dart
│   ├── focus_completion_commit_port.dart, focus_tasks_port.dart
│   ├── focus_alert_port.dart, focus_chime_port.dart
│   ├── focus_timer_service.dart, complete_focus_session.dart
│   ├── focus_inbound_sync_port.dart, focus_sync_service.dart
├── data/
│   ├── drift_focus_session_repository.dart
│   ├── preference_focus_timer_store.dart
│   ├── tasks_focus_adapter.dart
│   ├── supabase_focus_gateway.dart, supabase_focus_sync_adapter.dart
│   ├── supabase_focus_reader.dart, focus_inbound_synchronizer.dart, focus_remote_models.dart
│   ├── local_notification_focus_alerts.dart                      # after D1
│   ├── asset_focus_chime.dart                                    # after D1
│   └── system_focus_clock.dart, uuid_focus_identity.dart
└── presentation/
    ├── focus_cubit.dart, focus_state.dart, focus_strings.dart, focus_screen.dart
    ├── focus_floating_timer.dart
    └── widgets/ (timer card, controls, presets, task picker, stats, history row)
lib/features/xp/domain/xp_award.dart                 # + kFocusDoneAwardSource (0–108), fromStored
lib/features/achieve_overview/
├── application/overview_ports.dart                  # + OverviewFocusPort
├── domain/overview_models.dart                      # + OverviewFocus
├── data/focus_overview_adapter.dart                 # new
└── presentation/                                    # OverviewScope.focusOwnerId, cubit, live card; soon getter removed
lib/core/data/local/
├── foundation_database.dart                         # kFoundationSchemaVersion = 12, FocusSessions + indexes (+ .g.dart)
└── focus_unit_of_work.dart                          # the completion transaction
lib/core/data/sync/entity_dispatch_router.dart       # kFocusSessionEntityType, focusAdapter
lib/app/
├── widgets/app_countdown_text.dart                  # shared countdown (page, overlay, card)
├── frame/app_frame.dart                             # focus overlay slot in _PageArea, hide rules
├── frame/app_frame_destinations.dart                # Focus tab: soon removed
├── frame/app_intro_content.dart                     # Focus line and tab card
├── routing/app_router.dart                          # gate for kFocusRoute; AppFrameServices.focusOverlay
├── composition/configure_dependencies.dart          # Focus registrations, notification init
├── composition/focus_preview_adapters.dart          # debug preview owner
├── l10n/app_ar.arb, app_en.arb                      # focus* keys; soonFocus* removed
├── l10n/focus_strings_adapter.dart, overview_strings_adapter.dart
└── app.dart                                         # wires the overlay and the service
assets/sounds/focus_chime.wav                        # after D1
pubspec.yaml                                         # packages after D1; the sound asset
android/app/build.gradle.kts, android/app/src/main/AndroidManifest.xml   # after D1/D2: desugaring, permissions, receivers
ios/Runner/AppDelegate.swift                         # after D1: notification delegate (macOS needs none, R9)
supabase/migrations/0018_focus_sessions.sql
supabase/tests/focus_account_isolation_test.sql
supabase/tests/focus_operation_integrity_test.sql
supabase/tests/focus_conflict_integrity_test.sql
supabase/tests/focus_xp_integrity_test.sql
test/unit/features/focus/                            # domain, application, data
test/unit/features/xp/                               # focus_done acceptance
test/unit/core/data/local/focus_migration_test.dart
test/unit/core/data/sync/entity_dispatch_router_test.dart   # + focus_session
test/widget/features/focus/                          # page, floating timer
test/widget/features/achieve_overview/               # live Focus card
test/widget/app/                                     # frame overlay rules, route gate
test/architecture/focus_boundaries_test.dart
test/architecture/achieve_overview_boundaries_test.dart     # + focus
integration_test/focus_flow_test.dart
integration_test/focus_offline_sync_test.dart
integration_test/focus_localized_route_test.dart
.github/workflows/foundation-ci.yml                  # paths + specs/010-focus-pomodoro/**; desktop lists; Linux apt packages if D1 needs them
.github/scripts/run-android-integration.sh           # tasks suite + focus files
.github/scripts/run-ios-integration-group.sh         # tasks group + focus-* suites; the suite-name pattern and the local-Supabase case for focus-offline-sync
.github/scripts/tests/                               # the group/suite tests updated to match
AGENTS.md                                            # feature table, schema v12, migration 0018 (closing PR)
```

**Structure Decision**: extend the feature-first app with one new feature folder, `lib/features/focus/`. Shared changes are bounded:
- one XP source in `XpAward`;
- one local migration (v12) and one remote migration (0018);
- one dispatcher registration;
- one overview port and adapter;
- one frame slot and one shared countdown widget;
- the route, destination and intro entries.

No new sync protocol, no conflict table, no Notifications feature, no Home/Today change beyond removing the «قريبًا» Focus entry (D5).

## Complexity Tracking

No constitutional violations. Two dependencies are proposed, each with a present use (FR-021, FR-007), and they are added only after the owner approves them (D1). Leaving out the conflict table is a simplification justified in research R6, not an exception: the newest-wins rule has nothing to choose between for an immutable, single-writer record.
