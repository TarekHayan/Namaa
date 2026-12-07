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

The hosted Focus offline-sync entry runs in CI on the PR; its result and run
URL are recorded with T091. T089 stays open until then.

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

## Success criteria

### SC-001 — Pending

### SC-002 — Pending

### SC-003 — Pending

### SC-004 — Pending

### SC-005 — Pending

### SC-006 — Pending
