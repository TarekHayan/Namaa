# Verification: Projects (011)

## T001: branch and baseline (2026-12-14)

- Branch `namaa/011-projects` cut from `namaa/ui-worlds-foundation` at `e5e536e`, before PR #13 is merged, by the owner's decision.
- Baseline: the local gate of PR #13 in `specs/010-focus-pomodoro/verification.md` (2916 passed at 3df6d57; the map and architecture tests again after the last fix). The hosted run of `e5e536e` was still queued.

## Phase 2, Phase 3 code and the first screens (2026-12-14, Windows)

- T002 to T009: `flutter test` by folder: `test/unit/core` 181 passed; `tasks`, `today`, `focus`, `achieve_overview` and `xp` unit tests 603 passed; Mind Maps unit, Tasks and Today widget, and architecture 450 passed. The whole suite was not run at this point.
- T010 to T014, T017 to T019: `flutter test test/unit/features/projects test/unit/core test/architecture` 420 passed. The 500-item tree read took 38 to 50 ms.
- T015, T016: `supabase test db` on the local stack: 590 tests, every Projects file green. `my_adhkar_conflict_integrity_test.sql` test 21 failed on 17 old `focus_done` rows left in the local database by an earlier run; to be repeated on a clean local database before closing.
- T021 to T023, T026, T027, T032: `flutter test test/unit/features/projects test/widget/features/projects test/architecture` 264 passed. Arabic renders at 390 and 1280 px looked at against the approved design.
- The owner heard the three sounds and approved them (2026-12-14).
- Not done yet: two sessions exchanging a project through local Supabase (Phase 3 checkpoint).

## Phase 4 screens and Phase 5 (2026-12-14, Windows)

- T020, T024, T025, T028 to T031, T033 to T035: unit, widget and architecture tests of Tasks, Projects and the app: 1109 passed and 1 failed; the failing new test was fixed and its group passed again (642). Arabic renders at 390 and 1280 px were looked at.
- `flutter build windows --debug` passes from a short path (`N:\011`, a `subst` of the worktree folder); from the long worktree path it fails on the Windows path limit. The app started on the owner's PC and upgraded the real local database to schema 15 without an error. The owner's trial is open (T060).
- T037 to T043: unit and architecture 929 passed. Widget 805 passed and 1 failed (a shared test fake); fixed, and that file passed again with the new rows test (29). `flutter analyze`: no issues.

## Phase 6 core: the project and map pair (2026-12-15, Windows)

- T044 to T049: 32 new tests (mirroring 17, converter 9, reconciler 6) pass on a real encrypted database. Features, app, architecture and Mind Maps widget tests: 1877 run, 2 failed (composition assertions that named the undecorated types), fixed and their file passed again (14). `test/unit/core`: 181 passed on a rerun; an earlier run had 2 failures in `interrupted_migration_test.dart` that did not repeat.
- Known gap when this was recorded: converting a map again after its project was deleted is refused; fixed next.

## Phase 6 screens (2026-12-15, Windows)

- The known gap above is closed: converting a map again brings the deleted project back (7 tests).
- T050, and T051/T052 except «خريطة جديدة» from a project: Projects, Mind Maps, Tasks, the pair, the app and architecture: 1555 passed, 0 failed. `flutter analyze`: no issues. Renders had no text font, so the look is still to be checked in the running app.

## Phase 7 and the last Phase 6 screen (2026-12-15, Windows)

- T051/T052 complete («خريطة جديدة» from a project, one progress on both sides) and T054 to T057, T065. Unit and architecture: 1851 passed, 2 failed, 1 skipped; widget: 1008 passed, 1 failed. The three failures were tests of the removed link or the old intro text; fixed and their files passed. CI script tests: 71 passed. `dart analyze`: no issues.
