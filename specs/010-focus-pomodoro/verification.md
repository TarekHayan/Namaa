# 010 Focus (Pomodoro) — implementation evidence

This file records 010 evidence only. Evidence from earlier features stays in
their own `specs/NNN-*/verification.md` files and is never copied here.

## Baseline (T001, 2026-11-29, before any Phase 1 change)

- Branch: `namaa/ui-worlds-foundation`, head
  `4c2e36a065df309689f40b40b725fe9e9456bbd5`. The working tree had only the
  untracked `specs/010-focus-pomodoro/` folder and three generated registrant
  files that differed in line endings only.
- Flutter 3.41.8; Dart 3.11.5; Windows x64 host (owner's machine).
- Local schema is **11** (`kFoundationSchemaVersion = 11` in
  `lib/core/data/local/foundation_database.dart:30`).
- Supabase migrations: 0001–0017, ending in `0017_my_adhkar.sql`. Phase 1 runs
  no database operation.
- Owner decisions D1–D5: [research.md](research.md#owner-decisions-answered-2026-11-24).
- Approved canvas (2026-11-24, with four adjustments in
  [contracts/focus-ui.md](contracts/focus-ui.md)):
  https://claude.ai/artifact/Bh9u6Ubk4DPduJcj18kdVV
- `checklists/requirements.md`: 16 of 16 items checked (read-only).
- No ignore-file change is needed; the new asset path is not ignored.

| Command | Result |
|---|---|
| `flutter analyze` | exit 0, "No issues found!" |
| `flutter test --reporter expanded` | exit 0, 1979 passed, 1 skipped |

## Phase 1: Setup (2026-11-29)

### T002 — packages

The versions first approved, `flutter_local_notifications` 23.0.4 and
`audioplayers` 6.8.1, did not resolve. `flutter pub add <package>:<version>
--dry-run` in copies of the pubspec outside the repository failed:
- 23.0.x needs Dart 3.12 and Flutter 3.44; the project has Dart 3.11.5;
- 6.8.x needs Flutter 3.44; the project has 3.41.8.

T002 stopped there. **Owner decision (2026-11-29): use the newest versions
that support Flutter 3.41.8, and keep Flutter on 3.41.8.** Neither version is
retracted on pub.dev.

| Package | Version | License | Publisher |
|---|---|---|---|
| `flutter_local_notifications` | 22.3.3 | BSD-3-Clause | dexterx.dev |
| `audioplayers` | 6.7.1 | MIT | blue-fire.xyz |

- `python .github/scripts/pub-get-with-retry.py`: exit 0 with
  `timezone: 0.11.2` unchanged.
- `pubspec.lock` gained 13 entries: these two packages, their platform
  packages, and `synchronized` 3.4.0+1 (MIT). No existing entry changed.
- The Linux, macOS and Windows registrants were regenerated. Their content
  changes only add these plugins. They are not committed yet: commits wait for
  the owner.

### T003 — chime

`assets/sounds/focus_chime.wav`: mono, 16-bit, 44,100 Hz, 1.000 s.
SHA-256 `9ec7a050918cb69461827ccacf0d03e65db773ff2333a4f945964569a6b78f22`.

- **Recipe** (from `prototype/src/views/PomodoroView.tsx`, `playChime`): one
  sine oscillator at D5 587.33 Hz, then A5 880 Hz from 0.18 s. Its gain falls
  exponentially from 0.25 to 0.001 at 0.9 s, and it is silent after that.
- **Checks:** generated twice with the same SHA-256. Counting zero crossings
  gives about 583 Hz before 0.18 s and 881 Hz after it. The peak is 8169 of
  32767, and every sample after 0.9 s is 0. Nobody has listened to it yet.
- It has no third-party content, and no generator script is in the repository.
  Command (Python 3.11.0, standard library only): `python gen.py
  focus_chime.wav`, where `gen.py` is:

```python
import math, struct, sys, wave
R = 44100; DUR = 1.0; STEP = 0.18; END = 0.9; G0 = 0.25; G1 = 0.001
n = int(R * DUR); phase = 0.0; out = bytearray()
for i in range(n):
    t = i / R
    g = G0 * (G1 / G0) ** (t / END) if t < END else 0.0
    out += struct.pack('<h', int(round(32767 * g * math.sin(phase))))
    phase += 2 * math.pi * (587.33 if t < STEP else 880.0) / R
with wave.open(sys.argv[1], 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(bytes(out))
```

### T004 — Android

The setup follows the 22.3.3 README.

- **Manifest diff**, exactly:
  - permissions: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` and
    `SCHEDULE_EXACT_ALARM` (not `USE_EXACT_ALARM`);
  - receivers, both `exported="false"`: `ScheduledNotificationReceiver`, and
    `ScheduledNotificationBootReceiver` with the four boot and replace actions.
- **Update (owner, 2026-12-08):** `SCHEDULE_EXACT_ALARM` was removed from the
  manifest and the exact-alarm flow from the code; the end alert is always
  scheduled inexactly. The exact-alarm rows and SC-006 notes below record
  earlier measurements only.
- The plugin's own manifest also merges `VIBRATE`.
- **Gradle:** `isCoreLibraryDesugaringEnabled = true` and
  `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")`.
- The README samples also set `multiDexEnabled`. It is not set here, because
  multidex is native from API 21.

### T005 — Darwin

- **iOS:** one line (with a comment) in `ios/Runner/AppDelegate.swift` sets the
  notification-center delegate. `setPluginRegistrantCallback` is not used: it
  serves notification actions, and Focus has none.
- **macOS:** no change. The 22.3.3 plugin sets itself as the
  notification-center delegate when it registers, and neither its README nor
  its example changes the macOS `AppDelegate`. Setting another delegate could
  replace the plugin's. This differs from the original T005 text, which now
  says so.
- No background mode or entitlement was added.
- **Build proof:** pending, from the hosted iOS and macOS jobs (T091).

### T006 — Linux and Windows

- **Linux:** the Linux job's `apt-get install` line now has
  `libgstreamer1.0-dev` and `libgstreamer-plugins-base1.0-dev`. Build proof:
  pending, from the hosted Linux job (T091).
- **Windows:** `audioplayers_windows` downloads `nuget.exe` during the build
  when it is not installed. The plugin pins the download's SHA-256.
- **Windows build fix:** the first build failed. Visual Studio 2026 (MSVC
  14.51) rejects `<experimental/coroutine>` (error C2338, STL1011), and
  `audioplayers_windows` 4.3.1 was the only target that failed.
  `windows/CMakeLists.txt` now defines
  `_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS`, the macro the error
  message names, for `audioplayers_windows_plugin` only.
  `flutter_local_notifications_windows` already defines it for itself.
- **Finding for Phase 7** (read in the `flutter_local_notifications_windows`
  3.1.1 source, not run yet): without MSIX, `cancel(id)` removes a scheduled
  toast but not one already shown. `cancelAll()` clears both. See research R9.

### Checkpoint 1

All runs are on the Windows x64 host, on 2026-11-29, after the Phase 1 changes
and before any Phase 2 code.

| Command | Result |
|---|---|
| `flutter build windows --debug` | first run exit 1 (STL1011, above); after the fix exit 0, `namma_project.exe` built |
| `flutter build apk --debug` | `Built build\app\outputs\flutter-apk\app-debug.apk` (423.4 s) |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | exit 0, 744 files, 0 changed |
| `flutter analyze` | exit 0, "No issues found!" |
| `flutter test --reporter expanded` | 1979 passed, 1 skipped, "All tests passed!" (same as the baseline) |
| `python -m unittest discover -s .github/scripts/tests -p "test_*.py"` | exit 0, 67 tests, OK (see below) |

- The APK build and the full test run were started by a script whose session
  ended before they finished. They kept running, so their results come from
  their complete logs, not from a captured exit code.
- **CI script tests:** one earlier run had 2 failures out of 67, both in
  `IosGroupRunnerTest`: `test_prayer_group_runs_all_its_entries_in_order` and
  `test_suite_filter_runs_only_the_named_file`. Each saw another suite's calls.
  A second copy of the same tests was probably still running, but this was not
  proven. Run alone, all 67 passed, both on this working tree and on a clean
  copy of `4c2e36a`.
- iOS, macOS and Linux builds: pending (T091).

## Phase 2: Foundational (2026-11-29)

Every test file was added before its code. Runs are on the Windows x64 host;
the SQL runs use the **local** Supabase stack only (Docker 29.7.2, Supabase CLI
2.119.0). The CLI is linked to staging, so every database command that can
change or test a database was run on the local one, and the reset and the
final runs pass `--local` explicitly. Nothing was pushed to staging, and
production was not touched.

### Failing first

| Tests | Result before the code |
|---|---|
| T007, T009, T018 (`test/unit/features/focus`) | all 4 files failed to compile: the Focus files did not exist |
| T011 (`xp_award_sources_test.dart`, `xp_today_adapter_test.dart`) | both failed to compile: `kFocusDoneAwardSource` was undefined. The second also used a getter that does not exist (`isSuccess`), a mistake in the test that was fixed |
| T015, T016 (4 pgTAP files, database at 0017) | all 4 failed: `apply_focus_session_v1` did not exist |
| T013 (`focus_migration_test.dart`) | all 15 failed, but see below |

**T013 was not a clean failing-first run.** The 13 tests that start from an
older schema failed for a wrong reason: the seeded `local_records` row missed
`updated_at`, and a file-deletion error hid it. After both were fixed and v12
was added, removing `createTable(focusSessions)` for one run made all eleven
v1…v11 upgrade tests and the single-step test fail. The file was then restored
with the same SHA-256.

### Results

- **T007–T012, T018:** `flutter test test/unit/features/focus
  test/unit/features/xp test/unit/features/today/data`: 94 passed.
  - In Dart the presets are named `p25x5` and `p50x10` (lower camel case). The
    stored codes are the contract's `p25_5` and `p50_10`.
- **T013–T014:** `dart run build_runner build --delete-conflicting-outputs`
  exit 0. `foundation_database.g.dart` was the only generated file that
  changed, with additions only. `flutter test test/unit/core/data/local`:
  76 passed.
  - `schema_versions.json` gained v8, v9, v11 and v12, so the new test reads
    every schema from it.
  - The Adhkar/Qiyam, Prayer and habit-counter migration tests now expect
    version 12, and the first two also drop `focus_sessions` when they build an
    older schema. The Adhkar/Qiyam step list gained step 12. No assertion was
    removed.
- **T015–T017:** `supabase db reset --local` exit 0 (0001…0018 and the seed).
  Before the reset, the local database held only 14 `example.test` test
  accounts. `supabase test db --local`: exit 0, 31 files, 519 tests, PASS. The
  four Focus files have 101 of them (23, 37, 14 and 27).
  - The first run after 0018 failed in two files because of how they called
    `results_eq`: pgTAP treats a query without spaces as the name of a prepared
    statement. One space was added to each query; the expected values did not
    change.
  - Beyond the contract, the RPC also rejects an infinite `completed_at`
    (`22023`, "Focus session outside its day").
- **The concurrency test.** `focus_xp_integrity_test.sql` opens two `dblink`
  connections to the test database, with the local default password.
  - The first session takes the last 15 XP and stays uncommitted. The second
    waits for the day lock and then gets 0, so the total is 120.
  - To check the test, the day lock was removed from the local function for
    one run: 3 assertions failed and the total was 135. The original function
    was restored (its definition is identical), and the file passed again.
  - The test commits one user, and deletes it and its rows at the end. None
    was left after any run where this was checked.

### Finding: local migrations do not run in a transaction

Drift 2.34.4 (the locked version; first written here as 2.35.2 by mistake)
does not wrap `onUpgrade` in a transaction, although a comment in
`foundation_database.dart` (`_recordFailedMigration`) said the transaction
rolled back. This is older than 010. The first version of the v12 failure test
expected a full rollback, which neither T013 nor the persistence contract
requires, and it failed.
- **v12 is safe to retry:** the table is created with `IF NOT EXISTS`, and each
  index only when it is missing. The test now fails the step after the table is
  created and before its indexes. The v11 rows stay readable, the journal says
  `failed`, and the next upgrade finishes the step and is marked `recovered`.
- **The older steps** were not checked in Phase 2. They were checked and
  fixed afterwards: see "Interrupted create and upgrade" below.

### Checkpoint 2

On 2026-11-29, on the final Phase 2 tree. No code, test or SQL file changed
after these runs started.

| Command | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test integration_test` | exit 0, 758 files, 0 changed |
| `flutter analyze` | exit 0, "No issues found!" |
| `flutter test --reporter expanded` | exit 0, 2043 passed, 1 skipped (baseline: 1979 passed, 1 skipped) |
| `supabase test db --local` | 31 files, 519 tests, "Result: PASS" |

Not run in Phase 2: the app builds (last built in Phase 1) and the device
integration tests.

## Interrupted create and upgrade (2026-11-29, owner-approved fix)

This problem is older than 010 and was found by its Phase 2 tests. The owner
asked for an investigation first, then approved this fix.

### Cause

Drift 2.34.4 runs `onCreate` and `onUpgrade` without a transaction and writes
`user_version` after both, so a stop makes the next open run them again. Two
kinds of statement then failed: `CREATE INDEX` in `createAll()` (33 indexes,
none with `IF NOT EXISTS`), and the `addColumn` calls in v5 and v6, which did
not check for the column. Five Drift files, including the code that opens and
migrates a database, are identical in 2.34.4 and 2.35.2.

### Investigation

A throwaway test, since deleted, used temporary databases on Windows. It
stopped before every write and before the `user_version` write. At each point
it tried two cases: the file after an error, and a copy of the file as a kill
at that moment would leave it. It then opened the file normally. Both cases
gave the same results, and a second open after an error did not help. The fix
column is a throwaway prototype with the same changes, except that v7 kept its
own column check.

| Start | Stop points | Could not open afterwards | With the fix |
|---|---|---|---|
| First launch | 62 | 39 | 0 |
| v1, v2 | 119 | 0 | 0 |
| v3 | 53 | 45 | 0 |
| v4 | 49 | 47 | 0 |
| v5 | 33 | 31 | 0 |
| v6 to v11 | 130 | 0 | 0 |
| **Total** | **446** | **162** | **0** |

- Every other point finished with the same tables, columns, index names and
  rows as an uninterrupted run (the journal's rows are not compared).
- The old code failed three times to open each of 8 files it had left stuck
  (first launch, v3, v4 and v5, at the first and last bad points). The
  prototype opened all 8, and they matched an uninterrupted run.
- On first launch, the risky part took 246 to 573 ms in five runs on this
  machine. It was not measured on a phone.
- A v12 file opened by a v3, v4 or v5 build could not be opened by v12 again.
  Going to v6 or v11 and back worked. With the prototype, all five worked.

### Fix (`lib/core/data/local/foundation_database.dart`)

- `onCreate` creates each index only when it is missing.
- v5, v6 and v7 add a column only when it is missing, through
  `_addColumnIfMissing`. v7 already had its own check, which this replaces.
- The v6 backfill changes only rows whose `daily_count` is 0, so running it
  again never replaces a real count.
- The wrong comment is corrected, and a comment on `migration` says that every
  statement must be safe to run again.
- No table, column, index or version number changed.

The checks compare names only, not the definition of a column or an index.

### Tests

- **New:** `interrupted_migration_test.dart` has 14 tests. For a first launch
  and each upgrade from v1 to v11, it copies the file before every write and
  opens every copy; each must match an uninterrupted run. Two more tests cover
  a create that fails with an error, and the v6 backfill. It took 2 min 10 s
  on its own.
- **Failing first:** on the old code, 6 of the 14 failed. The first bad writes
  were 24 (first launch), 9 (v3), 3 (v4) and 3 (v5), as in the investigation.
  The backfill test failed only because the file did not open. With the fix
  but without `AND daily_count = 0`, it failed for the right reason (expected
  5, got 1). The file was then restored with the same SHA-256.
- The helpers that build older schemas moved from `focus_migration_test.dart`
  to `test/support/schema_history_support.dart`. Its 15 tests passed before
  the fix was applied.

| Command | Result |
|---|---|
| `flutter test test/unit/core/data/local/interrupted_migration_test.dart` | before the fix exit 1 (6 of 14 failed); after it exit 0, 14 passed |
| `flutter test test/unit/core/data/local` | exit 0, 90 passed |
| `flutter test integration_test/foundation_migration_test.dart -d windows` | exit 0, 1 passed |

Final checks on the tree with the fix (the second full run, see below):

| Command | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test integration_test` | exit 0, 760 files, 0 changed |
| `flutter analyze` | exit 0, "No issues found!" |
| `flutter test --reporter expanded` | exit 0, 2057 passed, 1 skipped |

**The first full run failed**, with two separate problems:
- **`flutter analyze`:** one `strict_raw_type` warning on the new
  `_addColumnIfMissing` (`TableInfo` without type arguments). Fixed. It is a
  type annotation only. The tests in the previous table ran before this
  change. The unit tests ran again in the second full run; the Windows
  integration test did not.
- **`flutter test`:** 2056 passed, 1 skipped, 1 failed:
  `prayer_context_service_test.dart`, "cached year wins; after coverage ends
  offline local fallback is labelled". It does not use the database, and no
  Prayer file changed. It uses real time: a 10 ms tick and 30 ms waits. Alone
  it passed 5 of 5 runs. With 16 busy processes on 8 cores, 1 of 10 runs
  failed: the same test, and "one owner stream recalculates the selected city
  day at midnight". So this test can fail on a busy machine without this fix's
  code or tests. The new interrupted-migration test may add to the load. The
  Prayer test was not changed, and no retry was added.

**Not covered:** a real process kill or power loss, any other platform, and
the owner's own app database, which was not touched. The "try again" button
on the failed-start screen returns the stored failure without opening the
database again. It is not changed, so even a database that can recover needs
an app restart.

## Phase 3: User Story 1, run a session and earn XP (2026-12-02)

T019 to T042 are done. The owner asked for them to be implemented by the
Antigravity CLI (`agy` 1.5.21, Gemini 4 Hydrogen High) with its own
`/speckit-implement` skill, in six batches. The reviewer read every diff,
sent the problems found back to it, and ran every check below itself.

### How agy ran

- Auto mode is not available on this machine (Windows 10: the terminal
  sandbox needs Windows 11 24H2), so headless runs refuse every command by
  default. The owner chose a short list of commands, given for each run only
  (`agy --mode accept-edits --settings <file>`), never saved, and never
  `--dangerously-skip-permissions`.
- Allowed: `flutter test` on paths under `test/` or `integration_test/` (and
  `-d windows`), `flutter analyze`, `dart format` on `lib/`, `test/` or
  `integration_test/`, `git status`, `git diff`, `git rev-parse --git-dir`,
  and the Spec Kit prerequisites script. Every rule matches a whole line, so
  `;`, `&&`, pipes and redirects are refused.
- Denied to its file tools: reading `.secrets/`, and writing `.git`,
  `.github`, `.specify`, `.agents`, `.claude`, `supabase/`, the platform
  folders, `assets/`, `pubspec.*`, `.gitignore`, `AGENTS.md`, `CLAUDE.md`,
  `foundation_database.dart` and its `.g.dart`, and this file.
- Checked first in a throwaway folder: an allowed command ran, a chained
  command was refused, and writing `supabase/` and reading a dummy
  `.secrets/` file were refused. The saved `agy` settings did not change.
- Two commands were refused during the work: the first run's first command
  (before this setup), and a final `rg` search. Neither changed anything.
  `flutter gen-l10n` was not allowed, so the reviewer ran it.

### Decisions made during review (contracts updated)

- `FocusSessionRepository.read` returns the session with its award amount
  (`FocusHistoryEntry`), as T025 asks; the contract said the session only.
- A failed read of the timer state is a failure, not "no timer": the page
  shows the load error and «حاول مرة أخرى», and a start cannot replace a
  stored run.
- Only `signedOut` or another account changes the owner; `unknown` clears
  nothing. A resume checks the timer in memory (after a failed save the
  stored copy is older). One queue runs owner changes, restores, actions and
  the end timer. A clear requested by a sign-out always runs. An action
  belongs to the owner of the moment it was made.
- Completions found by a restore or a resume, or more than 5 s late, are
  silent: no chime and no toast.
- The end timer is armed for at most 10 s at a time, so a sleep or a clock
  jump cannot leave the page at 00:00.
- A failed save is part of the service's view, so a page opened later shows
  it, and its button records the session again.

Problems the review found and had fixed, each with a test that failed first:
a run lost after a pause with less than 1 ms left; a muted choice overwritten
by a slower read; a discarded run restored after a quick sign-out and
sign-in; an action applied to the next account; a timer stuck when the clock
moved back at the end; spoken minutes that disagreed with the shown time; a
stale mode name for screen readers; a retry that did not retry the save.

### Checks (run by the reviewer, 2026-12-02, Windows 10, Flutter 3.41.8)

| Command | Result |
|---|---|
| `flutter gen-l10n` | exit 0; the three generated files gain the Focus keys and lose `soonFocusTitle` and `soonFocusBody` (464 lines added, 26 removed) |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | exit 0, 795 files, 0 changed |
| `flutter analyze` | exit 0, "No issues found!" |
| `flutter test --reporter expanded` | exit 0, 2165 passed, 1 skipped (7 min 57 s) |
| `flutter test integration_test/focus_flow_test.dart -d windows` | exit 0, 1 passed |
| `flutter test integration_test/focus_localized_route_test.dart -d windows` | exit 0, 7 passed |
| `flutter test integration_test/tasks_localized_route_test.dart -d windows` | exit 0, 1 passed |
| `flutter test integration_test/habits_localized_route_test.dart -d windows` | exit 0, 1 passed |
| `flutter test integration_test/mind_maps_localized_route_test.dart -d windows` | exit 0, 2 passed |
| `flutter test integration_test/prayer_localized_route_test.dart -d windows` | exit 0, 4 passed |
| `flutter test integration_test/adhkar_qiyam_localized_route_test.dart -d windows` | exit 1, 2 passed, 4 failed (see below) |

- **Adhkar and Qiyam route test:** the four phone variants time out in step 6
  (the Serenity entry reopens «قيام الليل», `present: [qiyam_header]`). The
  same four fail in the same way on a clean checkout of `4c2e36a`, which has
  none of 010, so this failure is older than Focus. It is not fixed here.
- **Keyboard on a wide window:** `agy` wrapped the side bar and the page in
  separate `FocusTraversalGroup`s in `lib/app/frame/app_frame.dart`. Without
  it, Tab from Home cannot reach «إنجاز» in the side bar (the "en keyboard
  desktop" variant of `focus_localized_route_test.dart` failed, 6 passed, 1
  failed). This changes Tab order in every world. The owner approved
  keeping it on 2026-12-02. The other route tests above passed with it.
- **Look:** the reviewer rendered the card to images (a throwaway test,
  deleted) in Arabic and English: idle, running, paused, a long break and a
  failed save, at 390 px, at 320 px with 200% text and at 1024 px. It matches
  the approved canvas, with nothing clipped.
- A Windows build writes the generated localizations unformatted; run
  `flutter gen-l10n` after it, before committing.

### Checkpoint US1

Quickstart scenarios 1 (2 taps), 2, 3, 12, 13, 14 and 19 pass on Windows
(the two Focus integration tests). Scenario 4 is covered locally (100 calls
record once, in `complete_focus_session_test.dart`); its sync half belongs
to US4. Not done here: a manual debug run with no account (T040's preview is
covered by `configure_dependencies_test.dart`), the owner's own checks, the
chime on a device, other platforms, and adding the two Focus integration
tests to the CI lists.

## Phase 4: User Story 2, lengths, breaks and controls (2026-12-02)

T043 to T051 are done. As in Phase 3, the owner asked for them to be
implemented by the Antigravity CLI (`agy` 1.5.21) with its own
`/speckit-implement` skill, with the same session-only command list and
file rules (Phase 3, "How agy ran"). It ran in three batches: T043 to T046,
T047 and T048, then T049 to T051. The reviewer read every diff and ran
`flutter gen-l10n` after the ARB change. One run stopped before any edit when a
helper agent of `agy` tried a command outside the list; it was run again
without helper agents. No other command was refused.

### Decisions

- **Countdown from 60 minutes:** `h:mm:ss` (`1:15:30`, `3:00:00`), not the
  canvas's `180:00`. The owner chose it on 2026-12-02 (contracts/focus-ui.md).
- **Controls at 00:00 and after a failed save** (reviewer, from the canvas and
  FR-008): −1, +1, reset, skip, the modes and the presets are disabled, and the
  service never applies a control to a run that is already due: it records
  the run first, as pause does. A finished focus is never discarded.
- **Nudge checks take the current instant** (`canNudgeUp(now)`,
  `canNudgeDown(now)`): a running timer's remaining time changes without a new
  state, so the page asks again on each countdown tick (−1 turns off as the
  time passes 2:00).
- **«مخصص»** is selected only by a nudge. When it is not selected it is shown
  disabled, because choosing another preset drops the custom lengths and
  there is nothing to go back to.
- **The mode-changed announcement** («تم اختيار الاستراحة القصيرة، 5 دقائق») is
  a service event (`FocusEvent.modeChanged`), sent only when the user's
  `selectMode` or `skip` changed the mode. The first version tracked this in
  the Cubit with about 60 lines of bookkeeping; the reviewer had it replaced.
- **Copy:** the approved copy board wins over the contract table where they
  differ («تخطّي», "Subtract one minute", "Add one minute", the
  mode-changed sentence). New keys from the canvas: `focusModeGroupLabel`,
  `focusMinuteShort`, `focusPresetLabel`, `focusSettingsLabel`.
- **Shared widgets** gained optional parameters whose defaults keep today's
  look, each with a test and a line in docs/design/app_components.md:
  `AppSegmentedControl` (disabled, vertical, radio-group label),
  `AppChoiceChip` (check mark, radio group, text direction, disabled colors),
  `AppSurfaceIconButton` (a text face, a border color) and `AppButtonTuning`
  (`fontSize`). New icons `AppIcons.reset` and `AppIcons.skip` (mirrored in
  RTL).
- The page stays one column; the two desktop columns come with the history
  (US4).

### Review fixes

- The reset / skip / sound row wrapped at 390 px; the canvas keeps it on one
  line. The buttons now use the canvas measures (14 px side padding, 14 px
  label), with a test at 390 px in Arabic and English.
- The mode labels used 16 px bold, so «استراحة قصيرة» and «استراحة طويلة» broke
  into two lines at 390 px; the canvas uses 14 px (700 selected, 600
  otherwise). The preset chips had a filled background; the canvas leaves
  unselected chips transparent with the stronger border. Both now follow the
  canvas through optional `compact` and `outlined` options on the shared
  widgets (other screens unchanged), with a test that each Arabic mode label
  fits on one line at 390 px. After this fix the reviewer ran again:
  `focus_localized_route_test.dart` and `focus_flow_test.dart` on Windows
  (exit 0, 7 and 2 passed), the Focus unit and architecture tests (exit 0,
  177 passed) and `dart format` (798 files, 0 changed); `agy` ran the widget
  tests under `test/widget/features/focus` and `test/widget/app` (354 passed)
  and `flutter analyze` (no issues).

### Checks (run by the reviewer, 2026-12-02, Windows 10, Flutter 3.41.8)

| Command | Result |
|---|---|
| `flutter gen-l10n` | exit 0; the three generated files gain the 12 new keys |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | exit 0, 798 files, 0 changed |
| `flutter analyze` | exit 0, "No issues found!" |
| `flutter test --reporter expanded` | exit 0, 2198 passed, 1 skipped (14 min 41 s) |
| `flutter test integration_test/focus_flow_test.dart -d windows` | exit 0, 2 passed (US1 and US2) |
| `flutter test integration_test/focus_localized_route_test.dart -d windows` | exit 0, 7 passed |
| `flutter test integration_test/tasks_localized_route_test.dart -d windows` | exit 0, 1 passed |
| `flutter test integration_test/habits_localized_route_test.dart -d windows` | exit 0, 1 passed |

- **Not run here:** the Mind Maps, Prayer and Adhkar/Qiyam route tests on
  Windows. The owner stopped the run on 2026-12-02 and asked for the full
  check once, at the end of the feature (Phase 8). They use the changed shared
  widgets, so they are part of that final check.
- **Look:** the reviewer rendered the card and the presets to images (a
  throwaway test, deleted) in Arabic and English: idle, running, paused, a
  long break, a failed save and a 180-minute custom timer, at 390 px, at 320 px
  with 200% text and at 1024 px. They match the canvas, with nothing clipped;
  `3:00:00` fits the ring at 320 px with 200% text.

### Checkpoint US2

Quickstart scenarios 5, 6 and 7 pass on Windows (`focus_flow_test.dart`, US2
flow): 50/10 then +1 at 40:00 gives 41:00, length 51 and «مخصص», and the
completion records one session of 51 minutes with 31 XP in the database; −1 at
1:30 and +1 at 180 change nothing; reset, skip and a finished break add no
session and no award row.

## Phase 5: User Story 3, link a session to a task (2026-12-02)

T052 to T058 are done. As in Phases 3 and 4, the owner asked for them to be
implemented by the Antigravity CLI (`agy` 1.5.21) with its own
`/speckit-implement` skill, under the same session-only command list and file
rules, now with helper agents forbidden. It ran in three batches: T052 to
T055, T056 and T057, then T058. No command was refused. The reviewer read every
diff, added the eight new ARB keys line by line and ran `flutter gen-l10n`
between the batches.

### Decisions

- **Picker rows show a meta line** under the title, as the canvas does (owner
  decision, 2026-12-02): the time for a task scheduled today with a time,
  «اليوم» today without one, «غدًا» tomorrow, the Tasks day format otherwise,
  plus « · افعل أولاً» for that quadrant. `FocusTaskOption` therefore carries
  `scheduledDate`, `scheduledTime` and `doFirst` besides `id` and `title`
  (contracts/focus-application.md, contracts/focus-ui.md, research.md R14).
- **Title at completion** (reviewer): the current title when the task exists
  (completed or not), the stored snapshot when it is gone **or the read
  fails**: a Tasks read never blocks recording a session.
- **Linking on a due run** (reviewer): the run is recorded first with its old
  link, as the Phase 4 controls do; the new link applies to the next state. The
  field is disabled at 00:00 and after a failed save, like the other controls.
- **Copy:** the approved copy board wins over the contract table: the field
  label is «المهمة المرتبطة» / "Linked task". New keys from the canvas:
  `focusNoOpenTasksHint`, `focusTaskPickerTitle`, `focusClose`,
  `focusTaskToday`, `focusTaskTomorrow`; the quadrant name reuses `quadrantDo`.
- **Debug preview:** `FocusPreviewTasks` lets the Focus preview owner list the
  Tasks preview owner's tasks, because the two previews use separate owners.
- **Layout:** the presets and the task field share the canvas's «إعدادات
  الجلسة» card (`FocusPresets(embedded: true)`).
- **Shared widgets** (each with tests and a line in docs/design/app_components.md):
  `AppSheetFrame` gains an optional footer, body padding and a content-sized
  mode; `showAppAdaptiveSheet` gains the dialog width; new `AppRadioRow` (the
  picker row) and `AppSelectField` (the task field). Today's callers render as
  before.
- **Known difference:** the desktop dialog is centered in the window, like
  every other dialog in the app, not over the page area beside the side bar as
  the canvas draws it.

### Review fixes

- The picker row's screen-reader text joined the title and the meta with an
  Arabic comma in both languages; it now uses a line break.

### Checks (run by the reviewer, 2026-12-02, Windows 10, Flutter 3.41.8)

| Command | Result |
|---|---|
| `flutter gen-l10n` | exit 0; the three generated files gain the 8 new keys |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | exit 0, 809 files, 0 changed |
| `flutter analyze` | exit 0, "No issues found!" |
| `flutter test test/unit/features/focus test/widget/features/focus test/widget/app test/architecture test/unit/core/data/local/focus_unit_of_work_test.dart test/unit/app/composition/configure_dependencies_test.dart` | exit 0, 595 passed |
| `flutter test integration_test/focus_flow_test.dart -d windows` | exit 0, 3 passed (US1, US2 and US3) |
| `flutter test integration_test/focus_localized_route_test.dart -d windows` | exit 0, 7 passed |

- **Not run here:** the full `flutter test` and the other worlds' Windows route
  tests. As the owner asked on 2026-12-02, they run once at the end of the
  feature (Phase 8); the changed shared sheet widgets are part of that check.
- **Look:** the reviewer rendered the page and the picker to images (a
  throwaway test, deleted) in Arabic and English at 390 px, at 320 px with 200%
  text and at 1024 px: the field with and without a task, the running timer
  with a long linked title, the picker with five tasks and the empty picker.
  They match the canvas: one ellipsized line under the timer and in the field,
  wrapped titles in the picker, nothing clipped.

### Checkpoint US3

Quickstart scenarios 8 and 9 pass on Windows (`focus_flow_test.dart`, US3
flow, real Drift database and real Tasks commands): a linked session records
the task ID and title, an unlinked one records none, and the task is unchanged
with no award besides the Focus ones; a rename during the run is recorded; a
task completed and deleted during the run keeps its snapshot title, and
`watchOpenTasks` never lists a completed or deleted task.

## Phase 6: User Story 4, history, statistics and sync (2026-12-03)

T059 to T069 are done. As in Phases 3 to 5, the owner asked for them to be
implemented by the Antigravity CLI (`agy` 1.5.21) with its own
`/speckit-implement` skill, under the same session-only command list and file
rules, with helper agents forbidden. It ran in five batches: T059 to T061,
T062 to T064, T065 and T066, T067 and T068, then T069. No command was refused.
The reviewer read every diff, added the fifteen new ARB keys line by line and
ran `flutter gen-l10n` before the page batch. For T069 alone, the command list
also allowed the one `flutter test integration_test/focus_offline_sync_test.dart
-d windows` command with the local stack's publishable demo key (not recorded
here); the reviewer started Docker Desktop and the local Supabase stack, which
already had migration 0018.

### Decisions

- **Copy:** the approved copy board wins over the contract table (owner rule):
  «الإجمالي», «جلسة», «دقيقة تركيز», «نقطة تركيز», the empty sentence
  «ستظهر هنا جلسات التركيز التي تكملها.», «أمس», «جارٍ تحميل المزيد» and the
  history error card «تعذّر تحميل جلساتك» from the canvas. A row without a task
  shows «بدون مهمة» in the muted color, as the canvas draws it. «+15 نقطة» keeps
  "+15" left-to-right with an isolate, as the canvas does. contracts/focus-ui.md
  is updated.
- **Row time** (reviewer): the day and time come from the stored `local_date`
  and `local_offset_minutes`, never the device's zone: «اليوم · 17:50»,
  «أمس · 21:40», «17 نوفمبر · 18:10», and «17 نوفمبر 2025 · 18:10» for another
  year (the canvas shows no other year).
- **History states:** a skeleton until the first history and totals arrive
  (no empty-state flash); a failure of either stream shows the canvas error
  card with its own retry, and the timer keeps working. The statistics are
  hidden while loading or failed, because the totals are unknown then (the
  canvas draws sample numbers above the error card).
- **Paging:** the Cubit keeps the live first page (50) and adds older keyset
  pages on scroll; the list is the union by session ID, newest live emission
  first, so a new session never opens a gap.
- **Layout:** one column below 1024 px; from 1024 px two columns, the timer and
  settings in a 460 px start column, within the 1040 px width of the other
  «إنجاز» overview pages.
- **Shared widget:** `AppEmptyState` gains `padding`, `spacing` and
  `bodyMaxWidth`, and its illustration scales down in a narrow box; today's
  callers render as before (docs/design/app_components.md, a new test).
- **Sync:** settlement (`finalizeReceipt`) lives on `DriftFocusSessionRepository`
  like the Qiyam one; `FocusInboundSummary` also counts integrity warnings
  (contracts/focus-application.md updated); `SupabaseFocusReader` fails a pass
  that exceeds its page bound instead of applying a partial snapshot.

### Review fixes

- `DriftFocusSessionRepository` built a default `DriftAwardLedger` itself,
  importing the XP feature's data layer; the shared award ledger is now a
  required dependency passed by the composition root and the tests.
- `FocusRemoteModels.applyParamsFromPayload` was used only by tests; it is
  removed and the tests check the path the adapter uses (`session` then
  `applyParams`).
- `FocusSyncService` was registered but never started, so no inbound Focus sync
  would ever run. The Focus route scope in `lib/app/app.dart` now starts it when
  the page opens, as the Prayer and Qiyam routes do for theirs; it then also
  runs on sign-in and on reconnect.

### Checks (run by the reviewer, 2026-12-03, Windows 10, Flutter 3.41.8)

| Command | Result |
|---|---|
| `flutter gen-l10n` | exit 0; the three generated files gain the 15 new keys |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | exit 0, 825 files, 0 changed |
| `flutter analyze` | exit 0, "No issues found!" |
| `flutter test test/unit/features/focus test/widget/features/focus test/widget/app test/architecture test/unit/core/data/sync test/unit/core/data/local/focus_unit_of_work_test.dart test/unit/app/composition` | exit 0, 714 passed |
| History timing (inside `drift_focus_session_repository_test.dart`, 3,000 sessions of one owner plus another owner's) | a history page 8 ms, the totals 8 ms (limit 100 ms) |
| `flutter test integration_test/focus_offline_sync_test.dart -d windows --dart-define=NAMAA_LOCAL_SUPABASE_PUBLISHABLE_KEY=<local stack key>`, twice in a row without a reset | exit 0 both times, 1 test passed, 13 s each |
| `flutter test integration_test/focus_flow_test.dart -d windows` | exit 0, 3 passed |
| `flutter test integration_test/focus_localized_route_test.dart -d windows` | exit 0, 7 passed |

- **Not run here:** the full `flutter test` and the other worlds' Windows route
  tests (owner rule of 2026-12-02: once at the end of the feature, Phase 8);
  `supabase test db` (no SQL changed in this phase).
- **Hosted runs:** staging does not have migration 0018 yet, so the hosted
  path of `focus_offline_sync_test.dart` cannot pass there until the owner
  approves pushing it (Phase 8 CI tasks).
- **Look:** the reviewer rendered the page (a throwaway test, deleted) in
  Arabic and English at 390 px, at 320 px with 200% text and at 1024 px: the
  statistics, the history with eight canvas rows, the empty state, the error
  card and «جارٍ تحميل المزيد». They match the canvas, apart from the hidden
  statistics on error noted above.

### Checkpoint US4

- Scenario 10: the empty state with its start button and the list newest first
  with totals equal to the count, the minutes and the XP
  (`focus_screen_test.dart`, `focus_cubit_test.dart`,
  `drift_focus_session_repository_test.dart`).
- Scenario 11: the daily cap and the next day's restart are proven by the
  domain XP tests, the unit of work's cap test and the pgTAP XP vectors of
  Phase 2; a capped session is still listed with «+0 نقطة» (widget tests).
- Scenarios 15 and 16, plus scenario 4 (100 replays), a lost acknowledgement
  with a restart and owner B's isolation, pass on Windows against the local
  stack (`focus_offline_sync_test.dart`): device B shows A's two offline
  sessions after one sync; with 90 XP earned offline on each device on one
  day, both stores show the same 12 sessions, the server's per-session amounts
  (B's later ones 0) and 120 for the day.

## Phase 7: User Story 1 extended, the running session outside the Focus page (2026-12-03)

T070, T071 and T073 to T077 are done; T072 is implemented and its tests pass,
but it stays open until someone sees the Windows toast on screen (below). As
in Phases 3 to 6, the owner asked for the phase to be implemented by the
Antigravity CLI (`agy` 1.5.21) with its own `/speckit-implement` skill, under
the same session-only command list and file rules, with helper agents
forbidden. It ran in five batches: T070 and T071, T072, T073 and T074, T075
and T076, then T077. The T072 run first stopped on a refused read of the
notification plugin's sources in the pub cache; it was rerun with read-only
access to those five package folders only. The T077 run hit agy's quota part
way through; the reviewer finished it. The reviewer added the new ARB keys
line by line and ran `flutter gen-l10n` before the batches that use them.

### Decisions (contracts updated)

- **Floating timer placement:** instead of each page adding bottom padding,
  `_PageArea` reserves a strip at the bottom of the page area while the pill
  shows (the pill's height plus a 16 px inset below 600 px, 24 px from
  600 px), and the pill sits in that strip at the end corner. No page's last
  item can sit under it, and no page had to change.
- **Pill semantics:** the copy board wins (owner rule): «تركيز · 12:34
  متبقية. افتح التركيز», and «… متوقف مؤقتًا، … » when paused, with `mm:ss`
  instead of the minute sentence of the earlier contract.
- **Overview card copy:** the Arabic dual takes the plural form, «2 جلسات ·
  50 دقيقة اليوم», as quickstart scenario 18 writes it. `overviewFocus` is
  «التركيز». The overview's `soon` string is removed.
- **Overview port:** `watchFocus(ownerId, localDate:)`. The overview already
  owns the day boundary for tasks and habits, so it passes the local date and
  resubscribes at midnight. A failing Focus stream shows the «no sessions
  today» line, not an error.
- **New account:** an account with no tasks, habits or maps sees the
  «خطوتك الأولى» overview, which has no Focus card (as on the canvas). The
  integration tests for the card therefore create one task first.
- **Notifications under tests:** composition uses a no-op notifications
  client when the environment is `test` or `FLUTTER_TEST` is set, so no
  unit, widget or integration test touches the platform plugin; the adapter
  itself is tested through its plugin seam.
- **Permission request:** the first-start request is awaited inside the
  service's command queue, because the OS shows it as a modal dialog.
- **Alert titles:** the titles follow the app language; at start-up they are
  seeded from the saved language before a running timer is restored, so a
  restored alert is never in the wrong language.
- **Known risk (not changed):** the Android channel name is the English
  "Focus timer", and the small icon is the colored launcher icon; Android may
  show it as a plain shape. Device checks are the owner's (T088).

### Review fixes

- After T071 a restored timer scheduled its alert with the English title,
  because the locale was only set once the first frame built. Fixed in the
  T072 batch by seeding the titles from the saved language.
- The integration scenarios for the overview card (scenario 18 and the
  two-tap variants of the route test) timed out on an empty account, which
  shows the first-step overview without cards. They now create a task first
  through `TaskCommands`.
- The Windows integration runs scheduled real toasts: `FLUTTER_TEST` is not
  set inside the app process of `flutter test integration_test -d windows`,
  so composition used the real notifications client, and a focus started by
  a test showed «انتهت جلسة التركيز» on the owner's desktop 25 minutes later,
  after the test had ended. The four integration tests that build the full
  composition (`focus_flow`, `focus_localized_route`,
  `adhkar_qiyam_localized_route`, `habits_offline_sync`) now pass
  `focusNotificationsClientOverride: const NoopFocusNotificationsClient()`.
  After both Focus runs below, Windows holds 0 scheduled toasts for
  `com.example.nammaProject` and no new one arrived.

### Checks (run by the reviewer, 2026-12-03, Windows 10, Flutter 3.41.8)

| Command | Result |
|---|---|
| `flutter gen-l10n` | exit 0; the generated files gain the new keys |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | exit 0, 836 files, 0 changed |
| `flutter analyze` | exit 0, "No issues found!" |
| `flutter test test/unit/features/focus test/unit/features/achieve_overview test/unit/app test/widget/features/focus test/widget/features/achieve_overview test/widget/app test/architecture` | exit 0, 810 passed |
| `flutter test integration_test/focus_flow_test.dart -d windows` | exit 0, 5 passed (with scenarios 17 and 18) |
| `flutter test integration_test/focus_localized_route_test.dart -d windows` | exit 0, 11 passed (with the overview card → Focus → Start variants) |

- **Not run here:** the full `flutter test` and the other worlds' Windows route
  tests (owner rule of 2026-12-02: once at the end of the feature, Phase 8);
  `supabase test db` (no SQL changed in this phase).
- **Windows toast (T072):** a throwaway integration test (deleted) scheduled
  the end alert through `LocalNotificationFocusAlerts` on Windows. The
  Windows notification database records a toast for the app's AUMID
  `com.example.nammaProject` at 2026-12-03 20:46:54, the scheduled time. The
  banner itself was not seen: the test window covered the screen corner in
  the captures, and the reviewer could not open the notification center.
  T072 stays open until the toast is seen once on screen.
  - **Owner, 2026-12-07 (Windows desktop):** the Focus end toast shows on
    screen when the app is in the background. T072 closed on this report.
    The owner also reported that in the background the in-app chime and the
    Windows toast sound play together; fixed so the chime plays only while
    the app is in the foreground (resumed).
- **Look:** the reviewer rendered (throwaway tests, deleted) the pill in RTL
  and LTR at 390 and 1440 px, the Focus page's switch row at 390 px and at
  320 px with 200% text, and the overview card (none, today, two sessions,
  running, paused) in Arabic and English at 358 px and at 320 px with 200%
  text. They match the canvas.

### Checkpoint 7

- Scenario 17 (`focus_flow_test.dart`, Windows): the pill shows on Tasks,
  Prayer, the Adhkar page and Home, inside the page area and never over the
  bars; it hides in the Adhkar reader, the map editor and on Focus; tapping it
  opens Focus; turning the switch off hides it.
- Scenario 18 (`focus_flow_test.dart`, Windows): «لا جلسات تركيز اليوم», then
  «2 جلسات · 50 دقيقة اليوم» after two sessions, then the mode and the live
  time above the totals; tapping the card opens Focus. The route test also
  starts a focus from the card in two taps, in Arabic and English.
- Scenario 23: a refused or unsupported permission changes nothing else and
  shows no in-app message (`focus_timer_service_test.dart`,
  `focus_cubit_test.dart`). Not tried with a real refusal on a device.
- Scenario 24: pause, reset, skip, a mode or preset change, sign-out and an
  owner switch each cancel the scheduled alert, and the adapter's `cancel`
  removes the one fixed ID and disarms the Linux timer
  (`focus_timer_service_test.dart`, `local_notification_focus_alerts_test.dart`).
  Not watched on a device.
- Scenario 22 is recorded per target in T087 and T088.

## Phase 8: polish, verification and handoff (2026-12-06 to 2026-12-07)

agy's quota is exhausted, so under the owner's model-roles rule of 2026-12-06
the reviewer (Opus) planned and reviewed, `implementer` subagents
(Sonnet) wrote T078, T079 and T080 to T081 in parallel, and the reviewer ran
every check below.

### T078: Focus removed from Home (D5)

- Removed: the Focus hub (today_quick_hubs.dart), the Focus entry of the track
  hub (prayer_track_hub.dart, with `_open` and `_subtitle` re-indexed so
  Adhkar and Qiyam keep their actions and live subtitles; Quran stays
  «قريبًا»), the timeline's sample Focus block, the Pomodoro sample in
  `TodayFocusReflectionCard`, the hero's sample Focus tile, the Focus preview
  metric and `focusMinutes`, `DashboardMetricUnit.minutes`,
  `DashboardPreviewFeature.focus` and its route mapping in lib/app/app.dart.
- ARB keys removed from both files: `dashboardFocus`, `dashboardFocusDetail`,
  `dashboardFocusPomodoroTitle`, `dashboardFocusPomodoroDuration`,
  `dashboardFocusStart`, `dashboardComingSoonFocusTitle`.
- Tests updated: dashboard_navigation, adhkar_entry_points,
  qiyam_entry_points, adhkar_qiyam_live_values, dashboard_prototype_contract
  and prayer_track_hub.
- Left for the owner: `dashboardFocusSectionTitle` («جلسات التركيز والأوراد
  الروحية») still heads the Home routine card, which now shows Adhkar and
  Qiyam only; and the sample prayer timeline picks «ركعات» or "rakahs" by
  testing `dashboardFocusCompletedToday`, which never contains «ركعات», so
  Arabic shows "rakahs" (a bug from before 010).
- **Owner decision (2026-12-07):** 010 changes only Focus; other sections are
  not edited. Both items above stay as they are.

### T079: architecture

test/architecture/focus_boundaries_test.dart checks the four rules of T079,
with a negative-control test that feeds the checker a synthetic violation of
each rule (every banned package in domain and application, Tasks data and
presentation, Focus data and presentation from another feature, Prayer by
package and relative import) and asserts it is flagged, plus the allowed cases.
No real violation in lib/.

### T080 and T081: CI registration

The three Focus files joined the Android `tasks` suite and the iOS `tasks`
group (`focus-flow`, `focus-offline-sync`, `focus-localized-route`; `focus-*`
in the suite pattern; `focus-offline-sync` gets the Prayer sync's
non-production staging treatment and 600 s allowance), the Linux, Windows and
macOS lists of foundation-ci.yml (the hosted Focus sync on non-production
staging, as Prayer's), and `specs/010-focus-pomodoro/**` the PR paths. The
tests in test_mobile_runners.py and test_ios_groups_and_pub_get.py cover each
entry once per platform, the hosted treatment, and that the production ref is
absent. The `tasks` group's existing counts moved from 4 to 7 files.

### T082: local gate (reviewer, Windows 10, Flutter 3.41.8)

| Command | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test integration_test` | exit 0, 837 files, 0 changed |
| `flutter analyze` | exit 0, "No issues found!" |
| `flutter test` (2026-12-06 21:58 to 22:12 UTC) | exit 0, 2383 passed, 1 skipped |
| `python -m unittest discover -s .github/scripts/tests -p "test_*.py"` | exit 0, "Ran 71 tests", OK |
| `supabase start -x mailpit && supabase test db` | first run: 518 of 519 passed; `my_adhkar_conflict_integrity_test.sql` test 21 counts every `xp_awards` row and found 119 left by earlier local sync runs. After `supabase db reset --local`: exit 0, 31 files, 519 tests, PASS |
| `flutter test integration_test/focus_offline_sync_test.dart -d windows` (local stack key) | exit 0, 1 passed |
| `flutter test integration_test/focus_flow_test.dart -d windows` | exit 0, 5 passed |
| `flutter test integration_test/focus_localized_route_test.dart -d windows` | exit 0, 11 passed (2026-12-06 23:30 UTC) |

- **Fixed at its cause:** both UI integration files expected the running
  countdown to read 25:00 or 24:5x right after Start. On a busy machine the
  first, cold test took 39 s and the check failed with the timer correctly
  running. The check now accepts 20:00 to 25:00, so it still proves a running
  25-minute timer with LTR digits.
- **Two runs stalled:** twice the route test stopped printing at a keyboard
  desktop variant (every wait in the test is bounded, so no frame was being
  produced) while the owner was using the machine; the reviewer stopped the
  test app it had launched and reran. The clean run above passed all 11.
- The full `flutter test` and the Python tests ran before the countdown edit;
  that edit touches only the two integration files, which were rerun.

### T083: dependencies and manifests (against 4c2e36a, before 010)

- Packages: only `flutter_local_notifications` 22.3.3 (BSD-3-Clause) and
  `audioplayers` 6.7.1 (MIT), pinned (D1). The constitution's technology list
  names `just_audio`; the owner chose `audioplayers`.
- Android permissions: only `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` and
  `SCHEDULE_EXACT_ALARM`; no `USE_EXACT_ALARM`. The plugin's two receivers are
  `exported="false"`.
- Assets: only `assets/sounds/focus_chime.wav`.
- Secrets: `client_secret_scan_test.dart` passes inside `flutter test`.

### T089: migration 0018 on staging (2026-12-06)

The owner approved pushing 0018 to staging in this conversation. The linked
project is `namaa_satging` (`qfjwybbmqhpxxikubhuh`); the production project
(`Namaa Project`) was not touched. Staging had auto-paused; the owner restored
it from the dashboard, and the reviewer waited for `ACTIVE_HEALTHY`.

1. **Before.** `supabase migration list --linked`: 0001 to 0017 applied
   remotely; 0018 local only.
2. **Dry run.** `supabase db push --linked --dry-run` listed only
   `0018_focus_sessions.sql`, with no seeds and no roles.
3. **Push** (2026-12-06 23:47 UTC). `supabase db push --linked` applied
   `0018_focus_sessions.sql`.
4. **After.** `supabase migration list --linked` shows 0018 both locally and
   remotely.

Nothing new was pushed after 2026-12-06. The hosted Focus offline-sync entry
ran in CI on PR #13: run
https://github.com/TarekHayan/Namaa/actions/runs/48075811428 at SHA
`268a9156f9885aacf331f5f7dc5664a04728ce0e` (2026-12-08), green on Windows,
macOS and Linux (`focus_offline_sync` against staging) and in the Android and
iOS `tasks` groups. T089 is ticked.

### T085 and T087 (agent Android part), device checks (2026-12-07)

Environment: Android emulator AVD `Pixel_6` (`sdk_gphone64_x86_64`), Android
14 (API 34), fingerprint
`google/sdk_gphone64_x86_64/emu64xa:14/UE1A.230829.050/12077443:userdebug/dev-keys`,
English locale. Build: HEAD `61a41d3`, debug APK
`build/app/outputs/flutter-apk/app-debug.apk` (local trial, no account), app id
`com.example.namma_project`. Commands: `adb install -r`, `adb shell pm
grant/revoke ... POST_NOTIFICATIONS`, `adb shell appops set ...
SCHEDULE_EXACT_ALARM allow|deny`, `adb shell input tap/swipe/keyevent`,
`adb shell dumpsys notification --noredact`, `adb shell dumpsys alarm`,
`adb logcat -v epoch`. All times are the device clock (`adb shell date
+%s.%N`), no faked clock. "Planned end" is bracketed: start tap lies between
the `date` before and after the tap, so planned end is a 0.2 s range; the
scheduled alarm (`origWhen`) is the planned end truncated to a whole second.
Focus length was set to 1 minute through the custom sheet (T099) for T087.

#### T087 scenario 22 (permission granted), notification post time (`when` in dumpsys)

| Exact-alarm permission | App process | Start tap bracket | Post time | Post minus planned end |
|---|---|---|---|---|
| allowed | alive in background (HOME) | 1796645317.283-317.500 | 377.019 | -0.26 to -0.48 s (alarm `origWhen` is the whole second 377.000) |
| allowed | alive in background (HOME), first run | 1796645164.568-164.789 | enqueue seen in logcat at 224.274 | -0.30 to -0.52 s |
| allowed | killed in background (`am kill`) | 1796646093.063-093.295 | 153.899 (alarm `origWhen` 153.000) | +0.60 to +0.84 s; notification stayed |
| denied (inexact) | killed in background (`am kill`) | 1796645681.522-681.742 | 786.157 (alarm `origWhen` 741.000, `window=+44s259ms`) | +44.4 to +44.6 s; notification stayed |
| denied (inexact) | alive in background (HOME) | 1796645472.044-472.346 | none observed in 73 s after the end | no notification, pending alarm gone |

Finding to review (not fixed, no code changed): when the app process is still
alive in the background (HOME or screen locked), the in-process end handler
(`FocusTimerService._complete`, `isLive` within 5 s of the end) calls
`_dismissShownAlert()` which cancels notification id 1001.
- Exact permission: the OS posts the notification at the end, and it is
  cancelled about 0.7 s later (logcat `No vibration for canceled notification`
  at 377.738 against post 377.019); `dumpsys notification` shows none from then
  on. The user sees it only as a brief heads-up.
- Inexact permission: the cancel removes the still pending inexact alarm, so
  no notification appears at all.
- Same result with the screen locked (`KEYCODE_POWER`) in the 3-minute run
  below: the notification was posted at 7390.27 and was absent from dumpsys
  at 7430 before any interaction.
- The notification persists only when the process is dead (`am kill`), which
  is the case the alarm is for. SC-006 as worded ("shows within 5 s of the
  end") is met only in that case; the inexact path is 44 s late.
- Also: the alarm time is truncated to a whole second, so with the process
  alive the post can come up to 1 s before the planned end.

#### T087 scenario 23 (POST_NOTIFICATIONS revoked)

`pm revoke ... POST_NOTIFICATIONS` (dumpsys: `granted=false`), 1-minute focus
started 1796646206.75-206.97, app sent to HOME. At 1796646287 the timer had
completed and moved to the short break, the session was in the history
(`Today 14:24`, 1 min, +5 points), no in-app error was shown, notifications
for the app: 0. Observed pass.

#### T087 scenario 24 (permission granted again)

Pending alarm checked in `dumpsys alarm` and notifications after waiting past
the planned end:
- Pause 5 s after start (start 1796646334.30): the alarm was cancelled at
  pause (`Reason=alarm_cancelled`), still paused at 1796646419.7 (25 s past
  the planned end), notifications 0.
- Reset while running (start 1796646446.07): pending alarm 1 to 0, idle timer,
  check at 1796646530.6, notifications 0, no pending alarm.
- Skip while running (start 1796646538.71): pending alarm 1 to 0, moved to the
  short break, check at 1796646619.1, notifications 0, no pending alarm; the
  session count stayed unchanged (no record from pause, reset or skip).
Observed pass.

#### T087 status

Android part done as above (scenarios 22, 23 and 24 with `dumpsys
notification --noredact`, with and without the exact-alarm permission). The
hosted part: the macOS and Linux integration jobs of the green run
https://github.com/TarekHayan/Namaa/actions/runs/48075811428 (SHA `268a915`,
2026-12-08) passed, so the macOS build with the notification plugin and the
Focus suites ran without error; display on macOS is not claimed, and the Linux
in-process-only behaviour is by design (no Linux display was observed here).
Nothing is claimed for iPhone or Windows display (T088). T087 is ticked for
the agent part. The observed delay is recorded above: with the exact-alarm
permission the post is within 1 s of the planned end, without it about 44 s
late (inexact alarm), so SC-006 holds only with the permission; see
SC-006 below.

#### T085 (SC-002), planned-end arithmetic and scenario 12

- Unit tests (T019): `flutter test
  test/unit/features/focus/domain/focus_timer_test.dart` ended with `00:00 +32:
  All tests passed!` (32 tests, among them start sets `plannedEndUtc`, pause
  and resume shift `plannedEndUtc`, `remainingAt`/`progressAt`/`isDue` across a
  25-minute sleep, and a time-zone change does not change remaining time).
- Full 25-minute run: NOT completed. A 25/5 focus was started at
  1796646662.18-662.38 (alarm `origWhen` 14:56:02, planned end 1796648162.0)
  and the screen was locked with `KEYCODE_POWER`. By the product owner's
  instruction the wait was cut short at about 7 minutes. After waking the
  device the timer showed 00:16 and the history recorded the session as
  "8 min" at 14:39, with the alarm moved to 14:39:02: 17 minutes had been
  taken off the length. The cause was not found; it happened after my own
  `input swipe` gestures on the Focus page at wake (no `-1 min` tap was
  issued on purpose), so it may be a test artifact or a real nudge fault.
  It was not reproduced. This run is not evidence for SC-002.
- Substitute, shortened lock run (not the 25-minute scenario): custom focus 3
  minutes, started 1796647210.39-210.60 (alarm `origWhen` 14:43:10 =
  1796647390.000), screen locked with `KEYCODE_POWER`, no input until
  1796647430. After waking, the history showed the session once
  ("3 min", `Today 14:43`, +5 points), no second record, and the timer had
  moved to the break. The record time is shown to the minute only, so the
  difference from the planned end is not measurable below 1 minute from the
  history; the notification post (7390.27) shows the end was handled at the
  planned end while locked.
- T085 stays unticked (the 25-minute scenario was not observed).

#### Re-check after the dismiss fix (2026-12-07)

Build: HEAD `61a41d3` plus the uncommitted dismiss fix, debug APK installed on
`Pixel_6` (Android 14), exact-alarm appop `allow`, POST_NOTIFICATIONS granted,
custom focus 1 minute.

- **22a (exact alarm allowed, HOME), observed:** notification posted with
  `when=1796648696265`, which is 0.37 to 0.99 s before the bracketed planned
  end (1796648696.64 to 697.25). It was still present at +10 s and +59 s, and
  no cancel was logged. Pass (the 0.4 to 1 s early post comes from the alarm
  time being truncated to a whole second, as noted above).
- **Earlier interrupted attempt (invalid, discarded):** another app on the
  emulator (`com.onair.partners.stg`) woke the emulator and took the foreground
  during a run. That run was discarded and nothing from it is recorded.
- **Foreground at the start of this second pass:** `com.onair.partners.stg`
  was on top. With the owner's approval our app was brought over it once
  (`adb shell monkey -p com.example.namma_project -c
  android.intent.category.LAUNCHER 1`). No input was sent to the OnAir app.
  Every tap was preceded by a foreground check (`topResumedActivity` was
  `com.example.namma_project`). Setting the exact-alarm appop to `deny` killed
  our process and the OnAir app took the foreground again, so our app was
  launched once more with the same monkey command (same approval, no input
  to OnAir). `allow` did not kill it.
- **22b (exact alarm allowed, screen locked with KEYCODE_POWER), observed:**
  1 minute focus started by a tap bracketed by device time 1796651714.60 and
  1796651715.42 (so planned end 1796651774.60 to 775.42); screen locked at
  1796651718 (`mWakefulness=Dozing`, then `Asleep`). At 1796651801 the
  notification `focus_timer_end` (id 1001, title "Focus session finished") was
  posted with `when=1796651775098`, inside the planned-end bracket (delta 0 to
  +0.5 s), and still present at 1796651807. `logcat -d | grep -i cancel` showed
  no cancel for our notification. Pass.
- **22c (exact alarm denied, HOME), observed:** `appops set
  com.example.namma_project SCHEDULE_EXACT_ALARM deny`, 1 minute focus started
  at device time 1796651900.81 to 901.22 (planned end 1796651960.81 to
  961.22), HOME pressed at 1796651903. Notification `when=1796651966621`
  (`mCreationTimeMs=1796651966633`), that is +5.4 to +5.8 s after the planned
  end (inexact alarm). It was still present at 1796652387 (about 7 minutes
  after the end) and no cancel was logged for it. My polling script's grep
  window missed the `when=` line, so the exact time between the end and
  1796652376 was not sampled; the post time above is the notification's own
  `when` and creation time. Pass. The appop was set back to `allow` afterwards
  (`appops get` shows `allow`).
- **22d (app in the foreground at the end), observed:** with the old
  notification still listed when the app was opened (1 record), a new 1
  minute focus was started at 1796652416.51 to 416.87 (planned end
  1796652476.51 to 476.87), app kept in front (checked at each poll). Polled
  every 10 s from 1796652427 to 1796652502: 0 notification records of our
  app at every poll, including 25 s after the end, and the screen showed
  Short break 10:00. No notification was shown at the end. Pass. (The earlier
  record disappeared by the first poll, 10 s after the new start; I did not
  sample the exact moment it was removed.)
- **T085 (25 minute run): INVALID, not recorded as a pass.** 25/5 preset
  selected (screenshot showed 25:00), focus started by a tap bracketed by
  1796652519.14 and 519.51 (planned end 1796654019.14 to 019.51), screen
  locked with KEYCODE_POWER at 1796652523 (`mWakefulness=Asleep`), then no
  input was sent. Before waking, `dumpsys power` at 1796654112 showed
  `mWakefulness=Awake` with `mLastWakeTime` 1433418 ms earlier, that is about
  1796652679, and logcat shows `Waking up ... reason=WAKE_REASON_WAKE_KEY,
  details=android.policy:KEY` at 16:11:19, about 156 s after the lock. I did
  not send that key. Per the safety rule the run is invalid, because the
  screen was on and the app was in front at the planned end. The state seen
  afterwards (not evidence for SC-002): our app in front, Short break 05:00,
  no notification of our app. T085 stays unticked; re-run with nothing else
  touching the emulator.
- **T085 second attempt (later the same day): INVALID again, not a pass.**
  25/5 preset, Focus mode showed 25:00; start tap bracketed by device times
  1796654341.083 and 341.165 (planned end about 1796655841.1). Locked with
  KEYCODE_POWER (logcat: `Going to sleep due to power_button` at 16:39:03),
  then no input from me. Logcat (cleared just before the lock) shows
  `Waking up ... reason=WAKE_REASON_WAKE_KEY, details=android.policy:KEY`,
  uid=1000, at 16:39:56, about 53 s after the lock and long before the planned
  end; I did not send that key. `mWakefulness=Awake` afterwards, so the screen
  was on at the planned end. The pre-wake checks were also late: they ran at
  device time 1796655934 (about 93 s after the planned end), and a second
  look at 1796659681 showed the screen still awake. State seen afterwards (not
  evidence for SC-002): our app in front, Short break 05:00, Start button. The
  history entry and the focus notification `when` were not checked, because
  the run was already invalid. T085 stays unticked. The same unexplained
  key wake occurred in both attempts after a lock, so the cause needs
  investigating before another attempt (for example whether the emulator's
  host-side or a coordinator tool sends a key).
- **T085 third attempt, dedicated headless emulator (2026-12-07): run was
  clean and passed (history read afterwards, see below). T085 ticked.**
  - Device: new AVD `Namaa_T085` (`system-images;android-34;google_apis;x86_64`,
    pixel_6), started with `emulator -avd Namaa_T085 -no-window -no-audio
    -no-boot-anim -no-snapshot -port 5560`, addressed only as
    `emulator-5560`. `Pixel_6` / emulator-5554 untouched. Debug APK installed
    with `adb -s emulator-5560 install -r`, `pm grant ... POST_NOTIFICATIONS`,
    `appops set ... SCHEDULE_EXACT_ALARM allow`.
  - 25/5 preset selected, `Focus · 25 minutes left`. `logcat -c`, then the
    Start tap bracketed by device times 1796660114.636 and 1796660115.521
    (after the tap the screen showed `Focus · 24 minutes left`). Locked with
    `KEYCODE_POWER` at 1796660131.830 (`mWakefulness=Dozing`, then `Asleep`).
    Planned end = tap + 1500 s, so 1796661614.6 to 1796661615.5.
  - No input sent after the lock until the wake. Checks (`logcat -d | grep -iE
    "WAKE_REASON|wakeUp"` and `dumpsys power | grep mWakefulness=`) at device
    times 1796660348, 588, 829, 1070, 1310, 1551 and 1699: `mWakefulness=Asleep`
    at every one, and no WAKE_REASON or wakeUp line in logcat at 1796661702
    (0 lines). No interference observed.
  - `dumpsys notification --noredact` at device time 1796661702 (about 87 s
    after the planned end, screen still Asleep): one record of our app,
    id=1001, channel `focus_timer_end`, title "Focus session finished",
    `when=1796661615040` ms. Against the planned-end window
    (1796661614.6 to 615.5 s) the delta is 0 s within the 0.885 s tap
    bracket (the exact start instant inside the bracket was not observed).
  - Woke with `KEYCODE_WAKEUP` then `KEYCODE_MENU` at 1796661705.7 to 707.7:
    `mWakefulness=Awake`, our app in front, timer `Short break · 5 minutes
    left` (05:00, Start button, 25/5 still selected).
  - History: the list is below the fold on the phone layout and swipe was
    not allowed, so after the wake I changed the display only
    (`wm density 200` and `wm size 1600x2560`, no input to the timer) to get
    the wide layout, waited 4 s and ran `uiautomator dump`. It showed "All
    time" stats `1 sessions`, `25 focus minutes`, `15 Focus points`, and
    under "Completed sessions" exactly one entry: `25 min, No task, Today ·
    18:40, +15 points`. Device clock for the planned end: `date -d
    @1796661615` gave 18:40:15, so the entry matches the planned end at the
    minute precision the UI shows (seconds not shown). No duplicate: one
    entry and a count of 1. Display restored with `wm size reset` and `wm
    density reset` (`wm size` then reported Physical size 1080x2400).
    Emulator stopped with `adb -s emulator-5560 emu kill`; AVD kept.
  - Result: T085 observed in full with no interference and passed.

## T084 and T086 evidence (2026-12-07)

Recorded by an agent on Windows 10, Flutter 3.41.8. Only what was observed or
already recorded above is claimed. No hosted run exists yet.

### Run now (2026-12-07)

| Command | Result |
|---|---|
| `flutter test test/unit/features/focus/application/complete_focus_session_test.dart test/widget/features/focus test/widget/features/achieve_overview` | exit 0, "All tests passed!" (tail: `+107`; the count shown is the last progress line of the Focus widget group) |

The integration suites (Windows) were not rerun in this pass. Their results
below are the ones recorded in "T099 checks" above (2026-12-07).

### SC-001: two taps (T042, T077)

- `integration_test/focus_localized_route_test.dart`: «إنجاز» then the
  «التركيز» tab then Start gives a running 25:00 countdown, 5 variants (AR
  phone, AR phone with keyboard, EN phone, AR wide, EN wide with keyboard);
  overview card then Focus then Start, 4 variants; signed-out gate AR and EN.
  Recorded run: 11 passed, `-d windows`, 2026-12-07 (T099 checks).
- `integration_test/focus_flow_test.dart` (quickstart 17 and 18): 6 passed,
  `-d windows`, 2026-12-07 (T099 checks).
- Not observed here: Android or iOS runs of these suites (they run in CI on
  the PR, T091).

### SC-005: widget matrix (observed now, `flutter test`, 0 exceptions)

| Surface | Test (file) | Covered | Not covered |
|---|---|---|---|
| Focus screen, all states incl. long break | `no overflow in AR & EN at 320, 390, 1024, 1440 (100% & 200%) ...` (focus_screen_test.dart) | AR and EN, 320/390/1024/1440, 100% and 200% | none |
| Focus screen, 180-minute `3:00:00` | `... fits at 320 px with 200% text in AR & EN ...` | AR, EN, 320 at 200% | none |
| History and statistics | `AR & EN at 320 px wide with 200% text have no overflow ...`; `uses one column at 390 px and two columns at 1024 px` | AR, EN, 320 at 200%, 390, 1024; 1440 via `SC-005: AR & EN at 1440 px show stats and history beside the timer with no overflow` (focus_screen_test.dart) | none |
| Task picker | `320 px wide at 200% text in AR & EN ...`; sheet at 390, dialog at 1024 | AR, EN, 320 at 200%, 390, 1024; 1440 via `SC-005: 1440 px in AR & EN opens a 480 px dialog with no overflow` (focus_task_picker_test.dart) | none |
| Custom lengths sheet | sizes 1440x900 (1.0), 320x640 and 320x568 (2.0), AR and EN | 390 (844 high), 1440, 320 at 200%, AR and EN (the existing loop in focus_custom_lengths_sheet_test.dart already ran 390x844; the earlier report missed it) | none |
| Floating timer | `clamps text scale ... without overflow at 320 px 200%`; default size 390x844 | 320 at 200% (AR, EN), 390; 1440 AR and EN via `SC-005: renders at 1440 px in AR and EN with no overflow and LTR digits` (focus_floating_timer_test.dart) | none |
| Overview card | `no overflow at 320 / 768 px with 200% text (ar, en)`; one test at 1280x900 | 320 at 200%, 768, 1280; 390 and 1440 AR and EN via `SC-005: Focus card renders without overflow at <390|1440> px (ar|en)` (overview_screen_test.dart) | none |
| `mm:ss` not mirrored | LTR direction asserted on the running digits in focus_localized_route_test.dart (line 231, AR) and in focus_floating_timer_test.dart (line 305); sheet fields LTR | yes | none found |

Gaps closed 2026-12-07 with widget tests only (no `lib/` change): floating
timer 1440, overview card 390 and 1440, history 1440, task picker 1440. The
custom sheet at 390 px was already covered. Observed run, 2026-12-07:
`dart format --output=none --set-exit-if-changed lib test integration_test`
clean, `flutter analyze` no issues, `flutter test test/widget/features/focus
test/widget/features/achieve_overview` -> All tests passed (+104). Every
SC-005 cell is now backed by a named test; SC-005 is evidenced.

### SC-003: 100 repeats (T027, T069, T015, T016)

- T027: `test/unit/features/focus/application/complete_focus_session_test.dart`,
  `100 repeated and concurrent calls record once and keep first op ID`.
  Passed in the run above.
- T069 (scenario 4, 100 outbox replays of one session, plus a lost
  acknowledgement with a restart and owner B's isolation):
  `integration_test/focus_offline_sync_test.dart` against the local stack,
  exit 0, Windows, recorded 2026-12-03 (Phase 6 checks) and again 2026-12-06
  (T082 local gate). Not rerun now.
- T015 and T016 (pgTAP replay, conflict and XP proofs): `supabase test db
  --local`, 31 files, 519 tests, PASS, recorded 2026-12-03 (Phase 2) and
  2026-12-06 (T082, after `supabase db reset --local`). The four Focus files
  hold 101 of the 519 tests. Not rerun now: Docker Desktop was not running
  (`supabase status` could not reach the Docker API), so no new pgTAP run was
  made. Nothing touched staging or production.

### SC-004: offline sessions on the other device (T069)

- `focus_offline_sync_test.dart` on the local stack: device B shows A's two
  offline sessions after one sync, no duplicates; with 90 XP earned offline on
  each device on one day, both stores show the same 12 sessions and 120 XP for
  the day (recorded 2026-12-03, rerun 2026-12-06: exit 0, 1 passed). Run twice
  in a row without a reset on 2026-12-03: both passed.

### Hosted part

Observed 2026-12-08 on PR #13: run
https://github.com/TarekHayan/Namaa/actions/runs/48075811428 at code head SHA
`268a9156f9885aacf331f5f7dc5664a04728ce0e`, all 18 checks green, including
"Supabase database and RLS" (pgTAP, T015/T016) and "Foundation and feature
five-target gate". `focus_offline_sync` runs against staging on Windows, macOS
and Linux, and `focus_flow`, `focus_offline_sync` and
`focus_localized_route` run in the Android and iOS `tasks` groups (see T091
below). All pieces named by T086 (T027 and T069 100-repeat, T015/T016 pgTAP,
local offline sync, hosted run) are now recorded, so T086 is ticked.

## Phase 7b: custom lengths (FR-024, 2026-12-07)

The owner asked for the lengths to be set directly, not only by ±1 minute,
and added it to 010 before closing. The spec (FR-024, a 2026-12-07
clarification, acceptance scenario 2a, an edge case), quickstart scenario 25,
both contracts and tasks T093 to T099 were updated first.

- **T093, design:** the owner ran the reviewer's prompt in Claude Design and
  approved boards `FocusCustom` and `FocusCustomSheet` on the Focus canvas.
  The designer's two open assumptions were adopted (the range error shows at
  once for 0 or above 180, and for an empty field on blur; «مخصص» stays
  selected after Save even when the values equal a preset).
- **T094 and T095** (implementer): `FocusTimer.setCustomLengths` and
  `FocusTimerService.setCustomLengths`, a control like `selectPreset`. The
  tests cover idle, running and paused, the task link, skip, mode change and
  completions with custom lengths, the end timer and alert cancelled, no save
  for an unchanged value, and a restore keeping the lengths. Custom lengths
  already persisted with the timer state; the data layer did not change.
- **T096 and T097** (implementer): the sheet
  (focus_custom_lengths_sheet.dart) on the task picker's shell, the Cubit
  action, «مخصص» enabled whenever the presets are, and ten ARB keys added line
  by line (`focusCustom*`).
- **Review fixes:** at 320 px with 200% text the stop note overflowed the
  fixed footer; it moved into the scrolling body above the buttons, as on the
  board, and the tests run at 320×640 and 320×568. The disabled Save used the
  shared button's disabled look (dark on dark); it now uses the board's fill
  and label (`surfaceTertiary`, `textSecondary`) through a Focus-local widget,
  without touching the shared button.
- **Look:** the reviewer compared renders with the boards (AR idle, error and
  running at 390 px, EN at 390 px, the 1440 px dialog, 320 px with 200% text at
  the top and bottom). They match after the two fixes. The × keeps the task
  picker's label «إغلاق».
- **T098:** scenario 25 in focus_flow_test.dart: Cancel changes nothing, Save
  is disabled for 0 and 181, 90 / 15 / 30 saved gives `1:30:00` (the shared
  countdown shows h:mm:ss from an hour up), then 15:00 and 30:00 for the
  breaks.

### T099 checks (reviewer, 2026-12-07, Windows 10, Flutter 3.41.8)

| Command | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test integration_test` | exit 0, 839 files, 0 changed |
| `flutter analyze` | exit 0, "No issues found!" |
| `flutter test test/unit/features/focus test/widget/features/focus test/unit/app test/widget/app test/architecture test/unit/features/achieve_overview test/widget/features/achieve_overview` | exit 0, 840 passed |
| `flutter test integration_test/focus_flow_test.dart -d windows` | exit 0, 6 passed (with scenario 25) |
| `flutter test integration_test/focus_localized_route_test.dart -d windows` | exit 0, 11 passed |

The full `flutter test` runs again on the PR gate (T091).

## Phase 7c: full-screen timer (FR-025, 2026-12-07)

The owner asked for a full-screen timer and approved the Claude Design boards
`FocusFullscreenEntry` and `FocusFullscreen` (copy rows `focusFullscreen*`). The
spec (FR-025, a 2026-12-07 clarification with the owner's four answers,
acceptance scenario 1.5), quickstart scenarios 26 and 27, both contracts and
tasks T100 to T109 were updated first. The boards are copied into
docs/explainers/claude-design/focus-design/ (not tracked).

- **T101 and T102:** `FocusDisplayPort` (application), `SystemFocusDisplay` over
  the `FocusDisplayClient` seam, `PluginFocusDisplayClient`, `NoopFocusDisplay`
  (data), registered in `configure_dependencies.dart` (no-op under test, a
  `focusDisplayOverride` seam) and `windowManager.ensureInitialized()` on
  desktop in `main.dart`. The adapter swallows every platform error and
  serializes enter and exit.
- **T103:** the architecture test also rejects `wakelock_plus` and
  `window_manager` in Focus domain and application.
- **T104 and T105:** the entry button, `FocusFullscreenPage` and the layer in
  `FocusScreen` (reader pattern: `AppFullScreen`, page kept mounted underneath,
  `BackButtonListener`). `FocusCubit` carries the display calls and also exits
  on close.
- **Decisions and differences from the boards:**
  - The entry button sits at the end corner of the ring's row, not in the chips'
    row: at 390 px the chips would wrap «استراحة قصيرة» onto two lines (the
    existing one-line test failed with the button in the chips' row), and a
    48 px button at the ring row's corner is clear of the circle at 168 px.
    The boards for the card itself (`FocusBody` with the new button) are not in
    the local copy, so the owner should compare the placement.
  - `{time}` in `focusFullscreenSemantics` is the whole minutes («25 دقيقة»),
    so the label changes once a minute like the page's; the board's example
    reads minutes and seconds.
  - Flutter 3.41 has no `SemanticsRole.timer`; the countdown uses `status`.
  - The layer is a `Scaffold` so the completion toast (a snack bar) shows over
    it.
  - The display adapter is a no-op only under test (`FoundationEnvironment.test`
    or `FLUTTER_TEST`); the debug preview run uses the real one, so the owner
    can try it with `flutter run`.
  - No orientation code: the app locks no orientation anywhere (`SystemChrome`
    was unused; Android has no `screenOrientation`; iOS lists portrait and both
    landscapes), so the page already follows rotation. Immersive bars on the
    phone are restored with `edgeToEdge`.
  - The Esc hint is a top-centre pill; the board's exact spot was not in the
    local copy.
- **T106:** scenario 26 in focus_flow_test.dart on a recording display: enter,
  start, pause and resume from the full-screen control, Esc exits with the
  display called once each way and the timer still running.

### Phase 7c fixes after the owner's Windows trial (2026-12-07)

- **Tooltip stays on screen.** The owner hovered the «ملء الشاشة» button, clicked
  it, and the tooltip stayed over the full-screen page. The button now calls
  `Tooltip.dismissAllToolTips()` before opening. Widget test "its tooltip is
  gone once full screen opens" (mouse hover shows it, tap, settle, the text is
  gone). The test also passes without the fix in the test environment, so it
  guards the behaviour but does not reproduce the Windows fault; that was not
  observed on a real window here.
- **Maximized window keeps its title bar.** The owner entered full screen from a
  maximized window and the title bar stayed (window_manager 0.5.2 Windows
  `SetFullScreen` calls `SetAsFrameless()` only for a window that is not
  maximized). `FocusDisplayClient` gained `isWindowMaximized`,
  `unmaximizeWindow` and `maximizeWindow`; on desktop enter a maximized window
  is unmaximized first and then set full screen; on exit it leaves full screen
  and is maximized again. A window that was not maximized gets no maximize
  call. Two unit tests were added in system_focus_display_test.dart. Not
  observed on a real window here; the owner should check on Windows.
- **Tooltip still over the full-screen page (second fix).** The page kept under
  the full-screen layer sits in `Offstage`, but a tooltip lives in the root
  overlay, so `Offstage` does not hide it. `dismissAllToolTips()` only starts the
  fade-out (`AnimationController.reverse`), and the same frame turns the
  offstage page's `TickerMode` off, which can freeze that fade-out half way.
  This is the likely cause, not observed on a real window. `focus_screen.dart` now
  wraps the page kept underneath in `TooltipVisibility(visible: !_fullscreen)`,
  `ExcludeSemantics` and (already there) `ExcludeFocus`, so no tooltip of the page
  below can show while the layer is up. The press-time `dismissAllToolTips()`
  stays. The entry button does not show its tooltip on focus (Flutter's tooltip
  only shows on hover, long press or when asked). Widget tests in
  focus_fullscreen_test.dart: "no «ملء الشاشة» tooltip anywhere after a keyboard
  or mouse activation, even after 2 s" and "a hovered tooltip that is still
  fading when the click lands does not stay over the full-screen layer" (hover,
  click with a frame between down and up, window resize, 2 s). Negative check:
  both tests also pass with the `TooltipVisibility` change reverted and even with
  the press-time dismiss removed, so the test environment cannot reproduce the
  fault; they guard the behaviour only. The owner should check on Windows.
- **The countdown jittered.** Thmanyah Sans has no `tnum` feature (checked with
  fontTools on all five weights: GSUB has no `tnum`, and no feature maps the
  digits) and its digits differ in width (Bold: "0" 696, "1" 417 units), so the
  string recentred each second. The new `FocusCountdownText`
  (`widgets/focus_countdown_text.dart`) draws each digit centred in a cell as wide
  as the widest digit (measured with `TextPainter` for the style and the text
  scale) and the colon in its own cell, always LTR, one semantics node with the
  same label. It is used by the Focus page ring, the floating timer pill and the
  full-screen ring; `AppCountdownText` in `lib/app/widgets` is untouched. Tests in
  focus_countdown_text_test.dart (real Bold font loaded): the width and height
  are equal for 11:11, 10:41, 00:24, 00:00 and 25:00, and the colon and the box
  stay in the same place. Existing Focus tests now find the countdown through
  `findCountdown('25:00')` in test/support/focus_test_support.dart.

### T107: dependencies and manifests (against pubspec.lock after `flutter pub add`)

- Packages, pinned (the newest versions allowed by the SDK and the existing
  constraints; newer ones need a newer resolution): `wakelock_plus` 1.7.0
  (BSD-3-Clause, with `wakelock_plus_platform_interface` 1.6.0, BSD-3-Clause) and
  `window_manager` 0.5.2 (MIT, with `screen_retriever` and its `_linux`,
  `_macos`, `_platform_interface` and `_windows` packages, 0.2.2, MIT).
- Platform files: only the generated plugin registrants changed (Linux,
  macOS, Windows). No new Android permission (the `wakelock_plus` manifest is
  empty and it uses `FLAG_KEEP_SCREEN_ON`), no iOS plist key, no macOS
  entitlement and no change under android/, ios/, macos/Runner or the
  runners. Not built here: the Android, iOS, macOS and Linux builds are proven
  by the PR gate (T091).
- T083 above is unchanged.

### T108 checks (2026-12-07, Windows 10, Flutter 3.41.8)

| Command | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test integration_test` | exit 0, 845 files, 0 changed |
| `flutter analyze` | exit 0, "No issues found!" |
| `flutter test test/unit/features/focus test/widget/features/focus test/architecture test/widget/app test/unit/app` | 820 passed, 1 failed: `configure_dependencies_test.dart` "initializes Focus alerts once at startup and seeds saved Arabic locale before timer restore" (`scheduledTitles` stays empty after 50 ms). It fails the same way on a clean checkout of HEAD c7d9e23 (checked in a temporary worktree, since removed), so it is not caused by 7c; it is reported to the owner and not fixed here. |
| `flutter test test/unit/features/focus/data/system_focus_display_test.dart` | 8 passed |
| `flutter test test/widget/features/focus/focus_fullscreen_test.dart` | 20 passed (the 390×844, 844×390, 1440×900 and 320 px at 200% matrix in Arabic and English: no exception, LTR countdown) |
| `flutter test integration_test/focus_flow_test.dart -d windows` | exit 0, 7 passed (with scenario 26, on a recording display) |

Not observed: the real window going full screen on Windows, the real wake lock,
the immersive bars and rotation on a phone, and the Android, iOS, macOS and
Linux builds with the two plugins. They are the owner's checks (T109,
quickstart scenarios 26 and 27) and the PR gate (T091). The full `flutter test`
runs again on the PR gate.

### Outside 010: navigation rail overflow in phone landscape (2026-12-08)

The owner saw a RenderFlex overflow stripe at the bottom of the navigation
rail on the Pixel 6 emulator in landscape, after leaving full screen. A
temporary widget test (deleted afterwards) showed full screen is not the
cause:
- `AppNavRail` (`lib/app/widgets/app_navigation.dart`) needs at least 384 px
  of height inside its `SafeArea`, and it can neither scroll nor shrink;
- at 915×412 with a 24 px top and 24 px bottom inset it overflows by 20 px
  without full screen ever opening;
- the overflow grows at 392 px (by 40) and 380 px (by 52).

The rail belongs to the app frame, not to Focus. It was first reported and
left out of 010 (owner rule: feature scope only).

Later the same day the owner asked for it to be fixed in this branch. Now:
- `AppNavRail` scrolls when the space is short. It uses `LayoutBuilder`,
  `SingleChildScrollView`, a `minHeight` box and `IntrinsicHeight`.
- At normal heights the layout is unchanged: the trailing «المزيد» slot stays
  at the bottom.

Evidence (2026-12-08, Windows 10, Flutter 3.41.8):

| Command | Result |
|---|---|
| `flutter test test/widget/app/frame/app_nav_rail_landscape_test.dart` | 10 passed |
| the same test with the old plain `Column` | 8 failed with the RenderFlex overflow |
| `flutter test test/widget/app test/unit/app test/architecture` | 474 passed |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | clean |
| `flutter analyze` | clean |

The new test covers 915 px wide at 412, 392 and 380 px high with 24 px
insets, and at 340 px with none, in Arabic and English. It also checks a
1000×800 layout, where «المزيد» stays at the bottom.

Owner recheck (2026-12-08, Pixel 6 emulator, landscape): the owner reports
that it all works.

### Windows integration after `FocusCountdownText` (2026-12-08)

The first run failed. The two suites still looked for the whole countdown in
one `Text`, but it is now drawn one glyph per cell:
- `focus_flow_test`: 1 test failed, scenario 25.
- `focus_localized_route_test`: 9 tests failed.

Only test code changed:
- `countdownText()` in `focus_flow_test` now reads `FocusCountdownText.text`.
- `focus_localized_route_test` uses `findCountdown` and `FocusCountdownText.text`.
- The direction check reads a glyph `Text` inside the countdown, and still
  expects LTR.

| Command | Result |
|---|---|
| `flutter test integration_test/focus_flow_test.dart -d windows` | exit 0, 7 passed |
| `flutter test integration_test/focus_localized_route_test.dart -d windows` | exit 0, 11 passed |
| `dart format --output=none --set-exit-if-changed integration_test` and `flutter analyze integration_test` | clean |

### Owner device reports (2026-12-08)

These are partial reports. T088 and T109 stay open.
- **Windows, close while running (scenario 22, T088 part):** the owner set
  a 1-minute focus, started it and closed the app with X. The Windows
  notification appeared on time while the app was closed. After reopening,
  the session was in «الجلسات المكتملة» (23:30).
- **Android emulator, full screen (T109 part):** the owner reports that
  full screen works, including exiting it in landscape (after the rail fix).
- **iPhone (T088 part):** deferred. The owner has no iPhone available now.
  The chime, the music check and the iOS notification sound are still
  unchecked.

## Success criteria

Each criterion links to the section that holds its evidence. Human checks
stay open and are not claimed.

### SC-001: two taps

Evidenced: "T084 and T086 evidence" > "SC-001: two taps" (T042, T077; Windows
2026-12-07) and the Android and iOS `tasks` groups of the green run in
"T091: final gate" below.

### SC-002: 25 minutes in the background

Evidenced on Android: "T085 (SC-002), planned-end arithmetic and scenario 12",
third attempt (headless emulator, 25/5, locked, history read after). The first
two attempts were invalid and are not counted. iPhone: open, owner's check
(T088, deferred).

### SC-003: 100 repeats

Evidenced: "T084 and T086 evidence" > "SC-003: 100 repeats" (T027, T069, T015,
T016 local) and the hosted run in "Hosted part" and "T091: final gate".

### SC-004: offline sessions on the other device

Evidenced: "T084 and T086 evidence" > "SC-004" (local stack, 2026-12-03 and
2026-12-06) and the hosted `focus_offline_sync` run (T089, T091).

### SC-005: RTL, LTR and 320 px at 200% text

Evidenced: "T084 and T086 evidence" > "SC-005: widget matrix" (every cell
backed by a named test). The owner's visual check against the canvas is part
of T088 (open).

### SC-006: notification within 5 s

Partly evidenced. Android emulator: "T087 scenario 22/23/24" and "Re-check
after the dismiss fix": within 1 s of the planned end with the exact-alarm
permission; about 44 s late without it (inexact alarm), so the 5 s bound holds
only with the permission. Windows: the owner saw the notification on time while
the app was closed ("Owner device reports (2026-12-08)"). iOS: open (T088,
deferred, no iPhone). macOS and Linux: hosted jobs green, display not claimed.

## Outside 010: Task sync paging order (2026-12-08, owner-approved fix)

- **Symptom:** `integration_test/today_sync_test.dart` "staging owner changes converge…" failed intermittently on PR #13 (Android, Windows, Linux, macOS, and a Windows re-run).
- **Cause:** a pre-existing bug in `lib/features/tasks/data/supabase_task_sync_adapter.dart`. postgrest-dart `order()` defaults to `ascending: false`, while keyset paging moves the cursor with `.gt(...)`. Once an account has more than one page (100) of tasks or task XP awards, reads duplicate some rows and drop others. The shared staging account had 199 tasks.
- **Fix:** `order('id', ascending: true)` and `order('source_id', ascending: true)`. The owner approved fixing it in this PR.
- **Regression tests:** `test/unit/features/tasks/data/supabase_task_adapter_test.dart`, group "real gateway keyset paging". It covers ascending order with and without a cursor, and 250 rows over pages of 100 returning each id exactly once, for tasks and awards. All 4 new tests fail when the fix is reverted. `flutter test test/unit/features/tasks` passed 113 on Windows, 2026-12-08. The hosted `today_sync` result will be recorded with the final gate run.

## Outside 010: My Adhkar staging group limit (2026-12-08, owner-approved cleanup)

- **Symptom:** `integration_test/adhkar_qiyam_offline_sync_test.dart` (My Adhkar groups) failed at line 1035 on Windows and macOS, with a cloud failure `my_adhkar.sync.failed`.
- **Cause:** every run left live groups on the shared staging accounts, and the server allows 100 live groups per owner (`limit_reached`, `0017_my_adhkar.sql`).
- **Fix (test only):**
  - The test now soft-deletes stale live groups (older than 6 h) through `apply_my_adhkar_group_change_v1` before it starts.
  - Teardown soft-deletes the groups the run created.
  - The owner approved the staging cleanup.
- **Evidence:**
  - Windows, local, staging, `--plain-name "My Adhkar groups"`: passed.
  - The run soft-deleted 91 stale groups for owner A and 41 for owner B.
  - Production was not touched.

## T091: final gate (2026-12-08)

- PR: https://github.com/TarekHayan/Namaa/pull/13
- Run: https://github.com/TarekHayan/Namaa/actions/runs/48075811428
- Code head SHA: `268a9156f9885aacf331f5f7dc5664a04728ce0e` (observed
  2026-12-08 with `gh run view ... --json jobs`).
- Result: all 18 checks passed, including "Foundation and feature five-target
  gate": quality and shared tests; Supabase database and RLS; Android groups
  foundation, tasks, habits-today, mind-maps, prayer; iOS simulator groups
  foundation, tasks, habits, mind-maps, today, prayer, adhkar-qiyam; Windows;
  macOS; Linux. The iOS and macOS builds that prove T005 are green.
- Focus suites: `focus_flow`, `focus_offline_sync` and
  `focus_localized_route` run in the Android and iOS `tasks` groups;
  `focus_offline_sync` also runs on Windows, macOS and Linux against staging.
- Fixes made on this PR before this gate: the task paging order and the My
  Adhkar staging cleanup (the two "Outside 010" sections), plus test-only
  changes: `focus_offline_sync` totals are run-scoped (94220f2) and the habits
  route test waits for the first frame (f94b4ac).
- This gate is on code head `268a915`. Commits after it are docs-only.
  **Pending:** the gate re-run on the docs head. Its URL and result will be
  recorded here only once observed; nothing is claimed for it now.

## T092 closure audit (2026-12-08)

Audit of `tasks.md` against FR-001 to FR-025 and SC-001 to SC-006. Note:
spec.md has no FR-015 or FR-016 (a numbering gap, not missing work). Tasks are
mapped by phase because most tasks do not carry an FR tag.

| Requirement | Tasks | Evidence | Gap |
|---|---|---|---|
| FR-001 tab opens Focus | Phase 3 route (T04x), T078 | Phase 3 checks, SC-001 integration | none |
| FR-002 to FR-004 modes, presets, controls | Phase 3, Phase 4 (US2) | Phase 3 and 4 checks | none |
| FR-005 accurate in background | Phase 3 timer, T019, T085 | T085 third attempt (Android) | iPhone open (T088) |
| FR-006 mode switching | Phase 3, Phase 4 | Phase 4 checks | none |
| FR-007 chime, mute | Phase 3 service, T003 | Phase 3 checks | chime on iPhone and music not stopped: owner (T088) |
| FR-008 to FR-010 recording, XP once | Phase 2, Phase 3 (T027) | SC-003 section, pgTAP | none |
| FR-011, FR-012 offline-first sync, read-only | Phase 2, Phase 6 (T069) | SC-004, hosted run | none |
| FR-013, FR-014 task link | Phase 5 (US3) | Phase 5 checks | none |
| FR-017, FR-018 history, totals | Phase 6 | Phase 6 checks, SC-005 matrix | none |
| FR-019 AR/EN, widths | all UI phases | SC-005 matrix | owner visual check (T088) |
| FR-020 accessibility | Phase 3 semantics | Phase 3 widget tests | screen reader on a running timer (scenario 21): owner (T088) |
| FR-021 end notification | Phase 7 | T087, owner Windows report | iPhone open (T088); Android without exact-alarm permission is about 44 s late |
| FR-022 overview card | Phase 7 | Phase 7 checks, SC-005 | none |
| FR-023 floating timer | Phase 7 | Phase 7 checks | owner check over other worlds (T088) |
| FR-024 custom lengths | Phase 7b (T099) | T099 checks | none |
| FR-025 full screen | Phase 7c (T100 to T108) | T108 checks, owner Android emulator report | T109 owner check on Windows and phone (partly reported) |
| SC-001 | T042, T077, T084 | SC-001 | none |
| SC-002 | T019, T085 | SC-002 | iPhone (T088) |
| SC-003 | T015, T016, T027, T069, T086 | SC-003 | none |
| SC-004 | T069, T086 | SC-004 | none |
| SC-005 | T084 | SC-005 | owner visual check (T088) |
| SC-006 | T087, T088 | SC-006 | iPhone (T088); inexact-alarm delay |

Other findings:
- `tasks.md` T092 named FR-001 to FR-023; it is updated to FR-025.
- T090: AGENTS.md already had every item; only the 010 row state changed.
  T090 asked for the docs to land before the final gate run; the gate was
  observed first, so a docs-head re-run is pending (see T091).
- Android without the exact-alarm permission posts about 44 s after the end
  (an OS inexact alarm). This is recorded, not fixed.

Closure recommendation: all agent-owned tasks are done and the code head is
green. Open items, all the owner's: T088 (iPhone and Windows checks; Windows
scenario 22 was reported, the rest and the iPhone are deferred, no iPhone
available) and T109 (full-screen check on Windows and phone; the Android
emulator was reported). Merge is possible once the owner accepts those two as
deferred, as with specs 008 and 009, and the docs-head gate re-run is green.
Merging needs the owner's go.

## Owner decision: Android alert delay without exact alarms (2026-12-08)

The owner accepts that the Focus end notification can post about 44 s late on Android when the user has not granted exact alarms. The app adds no exact-alarm prompt, no `USE_EXACT_ALARM` and no foreground service, because a Google Play policy review could block release. This is an accepted limitation, not an open gap.

## Docs-head gate (2026-12-08)

`Android integration (mind-maps)` failed on docs head `e4826e0`. In `integration_test/mind_maps_viewport_test.dart` line 264, the canvas was not found right after reopening the encrypted database. The same test passed at `268a915` with unchanged code. The test now polls up to 10 s for the canvas. The gate result on the new head will be recorded once observed.

## T111: Mind Maps storage check (Phase 7d, 2026-12-08)

- Read: `map_payload_codec.dart`, migrations 0010 and 0013. The server only requires `settings` and `appearance` to be JSON objects, so extra keys are accepted: no Drift schema bump (`kFoundationSchemaVersion` stays 12), no migration, no pgTAP.
- Payloads before: `settings` has no `lineStyle`; node `appearance` has `shape` (name, never null) and no `shapeFollowsLevel`.
- Payloads after: `settings.lineStyle` (`curved`, `straight` or `elbow`); node `appearance.shapeFollowsLevel` (bool) next to `shape`. A follower writes `shape: roundedRectangle` and `shapeFollowsLevel: true`, so older readers stay valid. `MapNodeShape.square` is appended last.
- Decode: no `lineStyle` or an unknown value gives `curved` (today's look); no `shapeFollowsLevel` gives follows-level for `roundedRectangle` and the saved shape otherwise; an unknown shape name gives follows-level.
- Domain pieces (nullable `MapNodeAppearance.shape`, `MapLineStyle`, `MindMapSettings.lineStyle`) were added with T111 so its tests compile; T115 and T117 still own the level look, graph command, settings command and repository work.
- Command: `flutter test test/unit/features/mind_maps test/architecture` on Windows, 117 tests passed; `flutter analyze` no issues.

## T114-T119: level look, shape and line-style commands, editor wiring (Phase 7d, 2026-12-08)

- Added `domain/map_level_look.dart` (`MapLevelLook`: level from the parent slots, central 0, a parentless non-central node counts as level 1, cycles are guarded; the level sizes and shapes live only there), `MapGraphCommands.setNodeShape` / `resetNodeShape`, `MapSettingsCommands.setLineStyle` (and `applyLayout` now keeps the line style), and `MapEditorCubit.setNodeShape` / `resetNodeShape` / `setLineStyle` (recorded in the editor history; no UI yet, that is T124).
- New tests: `domain/map_level_look_test.dart`, `application/map_shape_and_line_style_test.dart`, `widget/.../map_editor_shape_style_test.dart` (undo and redo of each in one session; repository reload for persistence; one queued change per edit; per-map line style).
- Not done here: the presentation fallbacks `shape ?? roundedRectangle` stay, marked `TODO(T124)`, because the canvas has no level yet. History is editor-local, so it is empty after a restart; only persistence after restart is tested.
- Command: `flutter test test/unit/features/mind_maps test/widget/features/mind_maps test/architecture` on Windows, 234 tests passed; `flutter analyze` no issues; `dart format lib test` run.

### T112-T113 Mind Maps arrangement spacing (2026-12-08)

- `MapLayoutEngine.place` now follows the approved spacing rules for tree, horizontal, vertical and radial (computed left-to-right and mirrored for Arabic; the gaps scale with the map spacing / 120). Node sizes come from an injectable `MapNodeSizeOf` (default `MapNodeSizing.estimate` in the new pure `domain/map_node_sizing.dart`, built on `MapLevelLook`); the editor still passes no measured size, so T115/T119 should inject the canvas measurement.
- Tests: `map_layout_test.dart` reference map (6 main ideas, 3-8 children, deeper ideas, 1 detached) for the four layouts in LTR and RTL: no overlap (margin 8), no parent line through an idea (tree and horizontal modelled as elbows through the row/column gap, vertical as its column line, radial straight), spacing numbers, parent centering, side balance, indentation, radial sectors, detached placement.
- Command: `flutter test test/unit/features/mind_maps test/widget/features/mind_maps test/architecture` on Windows, all passed; `flutter analyze` no issues; `dart format lib test` run.

## T120-T124: Mind Maps strings, line styles, level looks, shape picker (Phase 7d, 2026-12-08)

- T120: nine ARB keys (`mindMapShapeLevelDefault`, `...Sub`, `mindMapShapeSquare`, `mindMapSizeFollowsLevel`, `mindMapLineShape`, `...Curved`, `...Straight`, `...Elbow`, `mindMapLineShapeHint`) added line by line to both ARB files and to the strings adapter; `flutter gen-l10n` ran.
- T121/T122: `map_edge_painter_test.dart` (36 tests: straight and elbow for tree, horizontal, vertical and radial, LTR and RTL, no line crosses another idea, right-angle turns, siblings share a trunk, curved path, RTL mirroring, color/width/pattern unchanged by the style, side links unchanged). Routing lives in the new `canvas/map_edge_routes.dart` (`MapEdgeRouter`), the painter only strokes.
- T123/T124: `map_level_look_test.dart` (level looks by the board, 48 px pill touch area, square radius 6, reset, shape picker order and default, line-shape choice and its hint, every shape holds its title in AR and EN at 390, 1440 and 320 px at 200% text, Task-linked ideas in every shape). Also added: siblings ordered by `createdAt` then id (layout), canvas measurement injected as `sizeOf` into `applyLayout` and `saveSettings`.
- Token move: visual numbers (weights, fills, borders, paddings, icon sizes, round-shape rules) are `AppMapLevelLooks` in `lib/app/theme/app_map_tokens.dart`; the domain `MapLevelLook` keeps only the layout sizes (box limits, title size and line limit).
- Differences from the boards: the idea sheet shows the size hint only while the idea follows its level (the size picker stays); the appearance sheet applies the line shape at once (the board says so) and the rest still waits for «حفظ»; the status mark in a circle or square keeps an 18 px tap area; the central idea still uses the theme accent (`colors.primary`) rather than the board's literal color. Not compared pixel by pixel with the boards (no device render in this pass).
- Commands (Windows): `dart format --output=none --set-exit-if-changed lib test integration_test` clean; `flutter analyze` no issues; `flutter test test/unit/features/mind_maps test/widget/features/mind_maps test/widget/app test/architecture` 714 passed. Integration files not run here (T125/T126).

## T125: Mind Maps integration tests (Phase 7d, 2026-12-09)

- Added `integration_test/mind_maps_editor_test.dart` > "layouts, kind and level looks, line style and central look work in the editor and survive a restart" (editor on a 1440x900 window: central circle, main idea sharp rectangle, branch pill, task rounded rectangle with a solid border, note rounded rectangle with a dashed border, sizes by level, the central idea drawn in its chosen color; the four layouts chosen from the arrange menu give four different position sets and follow their own direction; line style curved by default, elbow chosen in the settings sheet; after closing and reopening the encrypted database the line style, layout, positions and central color are kept and the editor draws every idea) and `integration_test/mind_maps_offline_sync_test.dart` > "line style, layout and the central look made offline sync to a second device and survive a restart" (local fake cloud, no staging).
- Commands (Windows, `-d windows`, real runs on 2026-12-09):
  - `flutter test integration_test/mind_maps_editor_test.dart -d windows`: 2 tests, All tests passed.
  - `flutter test integration_test/mind_maps_offline_sync_test.dart -d windows`: 2 tests, All tests passed.
  - `mind_maps_library_test.dart` (1), `mind_maps_localized_route_test.dart` (2), `mind_maps_task_link_test.dart` (1), `mind_maps_viewport_test.dart`: All tests passed (untouched, rerun only).
  - `mind_maps_staging_sync_test.dart` and `mind_maps_two_device_staging_test.dart` (untouched): failed at once with "Isolated staging credentials required" because no staging `--dart-define` values were given in this run; not run against staging, no pass recorded.
  - `flutter analyze integration_test`: No issues found.
  - `dart format --output=none --set-exit-if-changed lib test integration_test`: exit 0 (it reformatted three generated l10n files that git does not track as changes).

## Achieve world closure review and local gate (T126, 2026-12-09)

- Owner request (2026-12-09): close the «إنجاز» world (Tasks, Habits, Mind Maps, Focus, the overview) before the next section; review logic and code, spacing, all tests; push only with the owner's approval.
- Review: four read-only reviews (one per feature). Fixed in commits 09cea29 (habits and overview), 58c606b (mind maps), bd91230 (focus: exact-alarm permission removed per the owner decision of 2026-12-08, save failures surfaced, permission dialog outside the timer queue, sync at app start, midnight rollover), e1e71d5 and 2df3ae2 (tasks: one-transaction save with steps, lookup by id, bad rows skipped, Urgent filter per FR-005, no default duration, owner 2026-12-09), 4d6f207 (shared `AppProgressRing` kept its size; the habit counter ring overflowed its card), 9254b26 (a timing-sensitive prayer unit test waits for the day change; owner approved).
- Spacing: Achieve pages rendered headless in Arabic at 390x844 and 1280x800 (overview, tasks list and matrix, task sheet, habits list and sheet, maps library, editor with a selection, idea sheet, Focus idle and running). One real defect found and fixed (the counter ring); no other spacing defect seen. Temporary capture test deleted.
- Commands (Windows, real runs on 2026-12-09):
  - `dart format --output=none --set-exit-if-changed lib test integration_test`: 0 changed. `flutter analyze`: No issues found.
  - `flutter test` (whole suite, before 2df3ae2/4d6f207/9254b26): 2639 passed, 1 failed (`prayer_context_service_test.dart` timing; fixed in 9254b26, file passes 8/8). After the later commits: `flutter test test/widget/features/tasks test/unit/features/tasks` 238 passed; `flutter test test/widget/features/habits test/widget/features/achieve_overview test/widget/app` 531 passed.
  - Windows integration (`flutter test integration_test/<file> -d windows`): tasks_checklist_history, tasks_completion_sync, tasks_localized_route, tasks_offline_sync, habits_edit_delete, habits_localized_route, habits_offline_sync, habits_streak_history, focus_flow (7, rerun alone after a load-time clash with a parallel run), focus_localized_route (11), today_dashboard (15), today_performance: All tests passed. Mind Maps files: see T125.
  - Not run locally (need staging credentials, run by the PR gate T091): focus_offline_sync, today_sync, mind_maps_staging_sync, mind_maps_two_device_staging.

## Local gate before the final PR 13 push (2026-12-13 and 2026-12-14)

- Outdated tests updated for the owner's decisions of 2026-12-13: the automatic focus setup on link (FR-064), «المهمة خلصت؟» after every session of a task with no duration (FR-063), and notes with no line, no status and no share in the progress.
- Defect found and fixed: with a note selected on the map canvas, Tab was swallowed and the keyboard could not leave the canvas. Tab now moves the focus on. Covered in `map_editor_screen_test.dart`.
- Commands (Windows):
  - `dart format --output=none --set-exit-if-changed lib test integration_test`: 0 changed. `flutter analyze`: No issues found.
  - `flutter test` (whole suite, at 3df6d57, before the Tab fix): 2916 passed, 1 skipped, 0 failed. After the Tab fix: `flutter test test/widget/features/mind_maps test/unit/features/mind_maps test/architecture` all passed.
  - `python -m unittest discover -s .github/scripts/tests -p "test_*.py"`: 71 tests, OK.
  - Windows integration, the 27 files that need no staging account: 25 passed on the first run; `mind_maps_editor_test.dart` and `mind_maps_localized_route_test.dart` failed, and passed after the updates and the Tab fix.
  - Not run locally: the files that need staging credentials and `supabase test db` (Docker not running). Both run in the PR gate (T091).
