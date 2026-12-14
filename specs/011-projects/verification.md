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
