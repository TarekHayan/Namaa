# Tasks: Projects («المشاريع») (011)

**Branch**: `namaa/011-projects`, cut from `namaa/ui-worlds-foundation` at e5e536e while the CI of PR #13 runs (owner, 2026-12-14).

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/](contracts/), [quickstart.md](quickstart.md).

**Tests**: included (constitution VIII). Write a test task first and see it fail.

**Organization**: 65 tasks in 8 phases. The app works at the end of every phase.

## Rules for the implementer

1. Work only on the tasks in your brief. Read the contract it names and the current files first.
2. `[P]` means the files can be worked on at the same time. It never allows two people on
   `foundation_database.dart`, the ARB files, `configure_dependencies.dart`, `app.dart`,
   `tasks_screen.dart`, migration 0019, generated code or the CI workflow.
3. Strings go in both ARB files, line by line. Colors only through `AppColors`. Shared `App*`
   widgets first. Old code is deleted when its replacement lands.
4. While the owner is still asking for UI edits: format and analyze only.
5. Tick a task only with evidence, recorded in `verification.md` at each checkpoint.
6. The owner's approval is needed to push, to merge, and to put 0019 on staging. Production is never
   touched. Agents do not report the owner's device checks.

---

## Phase 1: Setup

- [x] T001 Cut `namaa/011-projects` (see Branch); point `.specify/feature.json` to `specs/011-projects`; create `verification.md` with the base SHA and the baseline run.

## Phase 2: Foundation (nothing visible changes)

**Goal**: a Task can belong to a project and have no date; projects can be stored.

- [x] T002 [P] Tests in `test/unit/features/tasks/domain/task_placement_test.dart`: a standalone task needs a date; a placed task does not; a placement cannot be added, removed or moved to another project.
- [x] T003 `TaskPlacement` and nullable `scheduledDate` in `lib/features/tasks/domain/task.dart`, `task_rules.dart` and `task_review_queries.dart`; fix every reader the compiler finds with no change for standalone tasks. Depends: T002.
- [x] T004 [P] Tests for `TaskPayloadCodec`: old payloads decode; a payload without a placement is byte for byte as before; a placed, undated task round-trips.
- [x] T005 Placement and null date in `lib/features/tasks/data/task_payload_codec.dart`. Depends: T003, T004.
- [x] T006 Migration tests in `test/unit/core/data/local/projects_migration_test.dart`: v14 and earlier fixtures to v15 with tasks, stored steps, focus plans, pending changes and map links intact; a failed step keeps the old data.
- [x] T007 Schema v15 in `lib/core/data/local/foundation_database.dart` (data-model.md) and regenerate. Depends: T006.
- [x] T008 `DriftTaskRepository`: store placements; `watchTasks` standalone only; `watchProjectTasks`; tests that the matrix, «الكل», «المكتملة» and the overview never see a placed task. Depends: T005, T007.
- [x] T009 `DriftTaskCompletionUnitOfWork` takes its `TaskRepository` from outside; `TaskCompletionService` works on an undated task; existing completion tests stay green. Depends: T008.
- [x] T010 [P] Tests for `Project`, `ProjectItem`, `ProjectTree` and `ProjectProgress`: every row of the state table in data-model.md, missing parents, cycles, 500 items.
- [x] T011 The domain in `lib/features/projects/domain/`. Depends: T010.
- [x] T012 `ProjectRepository` and `ProjectWriteBatch` in `lib/features/projects/application/`, `ProjectPayloadCodec` and `DriftProjectRepository` in `data/`, with atomic commit and rollback tests. Depends: T007, T008, T011.
- [x] T013 `ProjectCommands` and `ProjectNamesPort` (contract) with tests for each command, owner change, branch delete count, restore, and moving a branch under itself. Depends: T012.
- [x] T014 [P] Boundary tests for `projects` and `project_map` in `test/architecture/`.

**Checkpoint**: full suite green; the app looks and behaves as before.

## Phase 3: Server and sync

- [x] T015 [P] The four pgTAP files named in contracts/projects-sync.md, failing.
- [x] T016 `supabase/migrations/0019_projects.sql`. Depends: T015. Done: `supabase test db` is green, including every older file.
- [x] T017 Insertion order as the second sort key of pending rows in `lib/core/data/local/drift_local_store.dart`, with a test for rows of the same instant.
- [x] T018 Gateway, `SupabaseProjectSyncAdapter`, reader and reconciler in `lib/features/projects/data/`, with conflict and wrong-owner tests. Depends: T012, T016.
- [x] T019 `ProjectSyncService`, the router entries and the cleanup of live records under a deleted project (research R9). Depends: T017, T018.
- [x] T020 Register everything in `configure_dependencies.dart` and the local-trial adapters. Depends: T013, T019.

**Checkpoint**: two local sessions exchange a project through local Supabase.

## Phase 4: User Story 1, a project as a list (P1)

**Goal**: the «المهام» tab has two sides, and a project can be made, opened, ticked and finished.

**Independent test**: quickstart 1 to 4 and 14, with no map.

- [x] T021 [P] [US1] Cubit tests: list, open page, tick, reopen, add, move, delete, undo, offline, owner change.
- [x] T022 [US1] `ProjectsCubit` and `ProjectPageCubit` in `lib/features/projects/presentation/`. Depends: T020, T021.
- [x] T023 [US1] Strings for both languages, with plurals.
- [x] T024 [US1] The two-part switch, the add button that follows it and the remembered side, in new files under `lib/features/tasks/presentation/widgets/`; the projects side is given by the composition root so Tasks does not import Projects. Depends: T022, T023.
- [x] T025 [US1] The approved look of the «مهام» side: rows with the meta line under the whole row and no steps, the day card, late tasks. Nothing else removed. Depends: T024.
- [x] T026 [US1] The projects list: cards, finished projects, loading, error and empty states. Depends: T022.
- [x] T027 [US1] The project page: header with one progress display, branches, tasks, notes, add in place, menus. Depends: T026.
- [x] T028 [US1] Project and branch sheets, and the task sheet with an optional date, the project's line and no steps. Depends: T027.
- [x] T029 [US1] Long-press moving with its menu way, delete confirmations with counts, undo toasts. Depends: T027.
- [x] T030 [US1] Opening and going back by device back and Esc, keeping the tab and its scroll, in the router and frame. Depends: T027.
- [x] T031 [US1] Motion from contracts/projects-ui.md: side switch, card to page and back, fold, rows, check, finishing chain, reduced motion. Depends: T025, T029, T030.
- [x] T032 [P] [US1] The three marimba files in `assets/sounds/` with the script that makes them.
- [x] T033 [US1] `CompletionSoundPort`, the asset adapter, `CompletionSoundService`, the preference and the switch in the tab's «⋮». Tests: the largest thing only; silent on reopen, undo and sync. Depends: T022, T032.
- [x] T034 [US1] Widget tests: both sides, the page, Arabic and English, 320, 390 and 1440 px, 200% text, semantics, reduced motion. Depends: T031, T033.
- [x] T035 [US1] Compare renders with the approved artboard and fix the differences. Depends: T034.
- [ ] T036 [US1] `integration_test/projects_flow_test.dart` on Windows. Depends: T034.

**Checkpoint**: the owner tries the two sides, the motion and the sounds before Phase 5.

## Phase 5: User Story 2, Today and Focus (P2)

**Independent test**: quickstart 5, 6, 7 and 11.

- [x] T037 [P] [US2] Tests: a project task dated today or late shows on Home and under «اليوم» with its names; an undated one does not; none shows elsewhere.
- [x] T038 [US2] `TodayTaskReference`, `TasksTodayAdapter` and the Home row. Depends: T037.
- [x] T039 [US2] The «اليوم» filter of `TasksCubit` and the name that opens the project. Depends: T037.
- [x] T040 [P] [US2] Tests for the Focus picker: groups, open tasks only, undated tasks, no project or branch to pick; a deleted linked task leaves the session running.
- [x] T041 [US2] `FocusTaskOption`, `TasksFocusAdapter`, the picker's groups, the focus setup and «المهمة خلصت؟» for project tasks. Depends: T040.
- [x] T042 [US2] The sound on Home, in Focus and on the matrix, through the same service. Depends: T038, T041.
- [x] T043 [US2] One award over 10 finish and reopen cycles from Home, the project and Focus. Depends: T042.

**Checkpoint**: Today, the project and Focus agree after every action.

## Phase 6: User Story 3, projects and maps (P2)

**Independent test**: quickstart 8, 9, 10 and 12.

- [x] T044 [P] [US3] Converter tests: 100 ideas, the three exceptions in data-model.md, loose ideas, order, finished tasks with and without an earlier award, a failure in the middle, the same map converted on two devices.
- [x] T045 [US3] `ProjectMapConverter` and `ProjectMapLinks` in `lib/features/project_map/`. Depends: T013, T044.
- [x] T046 [P] [US3] Mirror tests: tick, reopen, add, rename, move, delete and undo, from each side; a rollback leaves both sides as they were; dragging and colors write the map only.
- [x] T047 [US3] The three mirroring repositories, wired in the composition root. Depends: T009, T045, T046.
- [x] T048 [P] [US3] Repair tests: each kind of gap, seen once and seen twice, an action uploaded by halves, two devices repairing at once, a stale map undo refused.
- [x] T049 [US3] `LinkedPairReconciler` and the pass order of contracts/projects-sync.md. Depends: T019, T047, T048.
- [x] T050 [US3] `MapProjectPort` and the editor rules for a linked map: who can be ticked, who takes ideas, worked-out branch states, deleting a branch with its count. Free maps keep every existing test. Depends: T047.
- [x] T051 [US3] Map and project menus, the linked strip, «خريطة جديدة» from a project, and their strings. Depends: T050.
- [x] T052 [US3] Opening and converting go to the Mind Maps editor, and back returns to the project at its place. Depends: T030, T051.
- [ ] T053 [US3] `integration_test/projects_map_pair_test.dart` and `projects_offline_sync_test.dart`, with 10 offline trials on two local sessions. Depends: T049, T051.

**Checkpoint**: both sides match in every trial, and nothing is duplicated or silently lost.

## Phase 7: User Story 4, simple tasks (P3)

**Independent test**: quickstart 13.

- [x] T054 [P] [US4] `DetachTaskLinks` tests: ideas linked to open, finished, deleted and missing tasks and to steps; running twice; two devices; an idea takes its step's state before the steps go; a task loses its steps and nothing else.
- [x] T055 [US4] `DetachTaskLinks`, at start and after a complete pull. Depends: T049, T054.
- [x] T056 [US4] Remove the task link: `map_task_link_port.dart`, `map_task_link_commands.dart`, `map_from_task_commands.dart`, `tasks_map_link_adapter.dart`, their UI, strings and tests, `integration_test/mind_maps_task_link_test.dart` and its places in `.github/`. Depends: T051, T055.
- [x] T065 [US4] Remove `ChecklistItem`, its commands, strings, UI and tests; `checklistItems` is always written empty. Cover `integration_test/tasks_checklist_history_test.dart` (keep its history part) and its places in `.github/`. Depends: T055.
- [x] T057 [US4] Note in specs 005 and 010 which of their requirements FR-029 and FR-029a replace (003 included). Depends: T056, T065.

**Checkpoint**: no task offers a map or steps, and every old map and task is still there.

## Phase 8: Closing

- [ ] T058 Add the three device files to the Android, iOS, Windows, macOS and Linux lists of `foundation-ci.yml` and its scripts, and `specs/011-projects/**` to `paths`, with the CI script tests.
- [ ] T059 Read and build a project of 500 items within 100 ms; record the number.
- [ ] T060 Owner's trial on the iPhone and Windows (quickstart 1, 2, 14, look and motion). The owner reports it.
- [ ] T061 After the owner's last edit: format, analyze, the full suite, pgTAP and the Windows device files, recorded in `verification.md`.
- [ ] T062 With the owner's approval: push 0019 to staging, bring this branch into `namaa/ui-worlds-foundation` and push it, so PR #13 closes the whole «إنجاز» world with one CI run (owner, 2026-12-14).
- [ ] T063 Update `AGENTS.md` (feature table, schema 15, migration 0019, CI lists) and `docs/design/app_components.md` before the last CI run.
- [ ] T064 Record the green run and its SHA; merge only on the owner's word.

---

## Order

- Phases run in order. Phase 5 needs Phase 4, Phase 6 needs Phase 3 and Phase 4, Phase 7 needs Phase 6.
- Inside a phase, test tasks marked `[P]` can be written together.
- The first version worth trying is the end of Phase 4.

## Where each requirement is built

| Requirements | Tasks |
|---|---|
| FR-001 to FR-011 | T002, T003, T010 to T013, T027 to T029 |
| FR-012, 012a, 012b | T024, T025, T031 to T035, T042 |
| FR-013 to FR-016 | T026, T027, T029 |
| FR-017 to FR-019 | T008, T037 to T042 |
| FR-020 | T015, T043, T044 |
| FR-021 to FR-028 | T044 to T053 |
| FR-029 to FR-031 | T051, T054 to T057, T065 |
| FR-032, FR-033 | T006, T007, T015 to T020, T053 |
| FR-034 | T023, T034, T058, T060 |
| SC-001, SC-002 | T036, T060 |
| SC-003 to SC-008 | T053, T044, T043, T053, T015, T006 and T054 |
