# Implementation Plan: Projects («المشاريع»)

**Branch**: `namaa/011-projects`, cut from `namaa/ui-worlds-foundation` at e5e536e while the CI of PR #13 runs (owner, 2026-12-14). The «إنجاز» world closes once, after Projects: no CI run, push or merge before that (owner, 2026-12-14) | **Date**: 2026-12-13 | **Spec**: [spec.md](spec.md)

**Input**: the approved 011 specification and design; Constitution v2.0.1; the Tasks, Mind Maps, Today, Focus and XP code on `namaa/ui-worlds-foundation`.

## Summary

Add Projects to the «المهام» tab: a project of branches, tasks and notes, worked as a list, that can
become a mind map and stay linked with it.

- **A project task is a Task** with a place in a project (research R1). Completion, XP, focus
  setup, sessions and task sync are reused.
- **Projects** is a new feature that owns projects, branches and notes. Finished states and progress
  are worked out, never stored.
- **The link** is a small bridge that writes both sides in one local transaction, with shared ids
  (R6). Each side is complete without the other.
- **Maps and standalone tasks are separated**: old links are cleared once, keeping every idea's name
  and state (R11).
- **Steps leave tasks**: a task is one thing (FR-029a). Stored steps are deleted.
- **The Tasks page** gets the approved look, motion and finishing sounds for both sides.

This command produces design artifacts only.

## Technical Context

**Language/Version**: Dart ^3.11.5; Flutter 3.41.8.

**Primary Dependencies**: existing only (flutter_bloc, Drift, supabase_flutter, get_it, go_router, uuid, audioplayers, ARB/gen_l10n). No new package.

**Storage**: local schema v14→v15 (two new tables, three task columns, a nullable task date); Supabase migration `0019_projects.sql` (two tables, receipts, one RPC).

**Testing**: unit, widget, architecture, migration fixtures, pgTAP, and three device files.

**Target Platform**: Android, iOS, Windows, macOS and Linux.

**Project Type**: the existing Flutter app with its Supabase backend.

**Performance Goals**: a project of 500 items reads and builds its tree within 100 ms; a tick shows on every open page right after the local write.

**Constraints**: offline first; no double XP; no silent loss; free maps and standalone lists unchanged; production untouched.

**Scale/Scope**: tens of projects per user, up to a few hundred items each; maps of 100 ideas convert in one action.

## Constitution Check

| Principle | Before research | After design |
|---|---|---|
| I. Five targets | PASS | PASS: pure Dart rules; the same code everywhere. |
| II. Ownership | CHECK: two copies of a linked item | PASS: tasks stay in Tasks, branches and notes in Projects, ideas in Mind Maps. The pair keeps two complete copies because each must live alone (FR-021, FR-028). One explicit bridge joins them, and the project is the authority on shared facts (R7). |
| III. Local first | PASS | PASS: one transaction per action with its outbox rows; v15 keeps data and can recover. |
| IV. Safe sync | PASS | PASS: receipts, base versions, newest wins, retained versions, RLS, deterministic repairs. |
| V. Sacred and financial | N/A | N/A |
| VI. One authority | CHECK: project task XP | PASS: XP stays with the task completion (R1); progress has one function. |
| VII. Arabic and access | PASS | PASS: ARB, RTL, plurals, a menu way for every drag. |
| VIII. Simplicity | PASS | PASS: reuses Task instead of a second one; no new package; the task link code is removed. |
| IX. Protected data | PASS | PASS: the encrypted database; device preferences hold no content. |

No exception is needed. Owner gates: the merge of PR #13, the staging push of 0019, and the device
checks. None is claimed here.

## Phase 0 and Phase 1

- [research.md](research.md): R1 to R15.
- [data-model.md](data-model.md)
- [contracts/projects-application.md](contracts/projects-application.md)
- [contracts/projects-sync.md](contracts/projects-sync.md)
- [contracts/projects-ui.md](contracts/projects-ui.md)
- [quickstart.md](quickstart.md)

## Order of work

1. Task changes: placement, optional date, schema v15, standalone-only lists. Nothing visible changes.
2. Projects domain, storage and commands.
3. Server migration, pgTAP and sync.
4. The tab with two sides, the projects list and page, motion and sounds (User Story 1).
5. Today and Focus (User Story 2).
6. The pair: conversion, mirroring, repair, map screens (User Story 3).
7. Clearing old links and steps, and removing both from the code (User Story 4).
8. Checks, CI, the owner's trial, closing.

The app is usable after step 4 and after every later step. Step 7 comes after 6, so maps are never
without a way to become work.

## Risks

| Risk | Answer |
|---|---|
| The optional date touches 19 files, including Today | done first and alone, with the existing tests kept green |
| The two sides of a pair drift between devices | shared ids, one transaction, ordered reads, two-pass repair; tested with interrupted uploads |
| Map undo after a change made from the project | a test proves that a stale undo is refused, not applied |
| The Tasks page is already large (`tasks_screen.dart` 876 lines, `task_sheet.dart` 1397) | new widgets go in their own files; the sheet gets only the optional date and the project's line |

## Project Structure

```text
specs/011-projects/            spec, plan, research, data-model, contracts/, quickstart, tasks, verification
lib/features/projects/         domain, application, data, presentation
lib/features/project_map/      application, data            (the bridge)
lib/features/tasks/            placement, optional date, the two-sided page, sounds in use
lib/features/mind_maps/        project port, menus, linked strip; task link removed
lib/features/today/, focus/    project tasks in their adapters and rows
lib/core/data/local/           schema v15
lib/core/application/ports/    completion sound port
supabase/migrations/0019_projects.sql, supabase/tests/project*_test.sql
integration_test/projects_flow_test.dart, projects_map_pair_test.dart, projects_offline_sync_test.dart
```

## Complexity Tracking

No constitution violation to justify.
