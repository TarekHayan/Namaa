# Research: Projects (011)

Date: 2026-12-13. Read against the code on `namaa/ui-worlds-foundation` (schema 14, migration 0018).
Nothing here is built yet.

## R1. A project task is a Task with a place in a project

- **Decision**: reuse the Task aggregate. A Task gains an optional `placement` (`projectId`,
  `branchId?`, `sortKey`). With a placement it is a project task; without one it is standalone. A
  task never changes from one kind to the other.
- **Why**: completion, the one-time 20 XP (`task_done` + task id, on the device and in
  `apply_task_change`), focus plan, Focus sessions, the outbox, conflicts and the task
  sheet already work per task id. `apply_task_change` stores the payload as it is, so the task RPC
  needs no server change.
- **Rejected**: a second "project task" record. It would need its own XP source, completion
  transaction, focus setup, sheet, RPC and sync, and two XP authorities for one kind of work
  (constitution VI and VIII).

## R2. A project task may have no date

- **Decision**: `Task.scheduledDate` becomes nullable; the domain rejects `null` for a standalone
  task. `task_records.scheduled_date` becomes nullable through a Drift `TableMigration`.
- **Why**: FR-004. Today a date is required in the domain, the codec and the table.
- **Cost**: 19 files read `scheduledDate`; the compiler finds them. An undated task is overdue only
  by its deadline, and is not in Today.

## R3. Existing lists stay standalone by default

- **Decision**: `TaskRepository.watchTasks` returns standalone tasks only. `watchProjectTasks` is
  new, and each place that wants them asks for it.
- **Why**: the matrix, «الكل», «المكتملة» and «نظرة عامة» must not change. A forgotten caller then
  shows too little rather than leaking project tasks into the matrix.

## R4. Projects owns projects, branches and notes

- **Decision**: a new feature `lib/features/projects/` with two records: `Project` and
  `ProjectItem` (kind `branch` or `note`, never changes). Progress is a pure function over the items
  and the placed tasks (FR-005 to FR-008) and is never stored.
- **Why**: one owner per record, and a derived state cannot disagree with its tasks.

## R5. Order

- **Decision**: a `double sortKey` per item and per placed task. A move writes the midpoint of its
  neighbours; siblings are renumbered only when the gap is under 1e-6. Ties: `createdAt`, then id.
- **Why**: one move is one record, so two devices reordering different rows do not conflict.

## R6. The pair: same ids, two complete copies, one transaction

- **Decision**: the counterparts share ids. A branch, note or task has the id of its idea. The
  project matches the map's central idea by role. `Project.linkedMapId` is the only stored link, and
  it counts only while both sides are live.
- Every write to one side of a pair writes the other side in the **same Drift transaction**, each
  with its own outbox row and the same `updatedAt`. This lives in a small bridge,
  `lib/features/project_map/`, as decorators around the task, project and map repositories. The map
  editor, its undo and the project page need no knowledge of it.
- **Why**: FR-025 works offline; FR-021 and FR-028 need each side complete by itself; and shared ids
  need no mapping table. A task that becomes an idea and comes back keeps its id, so it cannot earn
  XP twice (FR-020).
- **Rejected**: one shared store (either side would need the other to exist); a background job that
  copies changes later (visible disagreement, SC-003).

## R7. Which side is right when they disagree

- **Decision**: after a complete pull, the project side is right about existence, name, parent and
  finished state; the map is right about everything FR-026 gives it. A repair pass fixes the map
  from the project. An idea with no project record at all (not even a deleted one) is added to the
  project instead of being removed.
- The pull reads projects, then maps, then items and tasks, so a record that arrives during the pull
  does not look like a gap. A conversion queues its tasks and items before the project row.
- The sync engine goes on after a failed row, so a half-uploaded action can still be seen. A gap is
  repaired only when two complete passes in a row see it (contracts/projects-sync.md).
- Repairs are deterministic (`revisionId` = UUIDv5 of the old one, `updatedAt` + 1 µs), so two
  devices write the same repair and no false conflict appears.

## R8. Ids of a conversion

- **Decision**: map to project: when a deleted project with `linkedMapId == mapId` is stored, that
  same project comes back as a newer version (newest deletion first, then the smaller id). Its
  deleted items and tasks come back under it; what the map no longer has stays deleted. Name,
  titles, parents, order and finished state come from the map, and XP is never awarded twice.
  Otherwise `projectId = uuidv5('project', mapId, n)`, with `n` starting at 0 and skipping ids that
  have any stored record. Project to map: `mapId = uuidv5('map', projectId, n)` and its central
  idea `uuidv5('central', mapId)`; a deleted map is skipped. Records under a project keep their
  shared ids.
- **Limit**: an item never changes its project or its kind (the server refuses it), so a stored
  item that cannot come back under its own id (another project, or a different kind) makes the
  conversion fail with `project_map.error.conversion_conflict` and write nothing. A task may move,
  and a branch that becomes a task (or the reverse) is a new record next to the deleted one.
- **Why**: two devices converting the same map offline make the same project, so they meet as one
  record. If two projects still end up with one map, the older `createdAt` (then the smaller id)
  keeps the link and the other becomes an ordinary project.

## R9. Structure after offline edits

- A task or item whose branch is deleted or missing shows at the top level of its project.
- Two offline moves can put two branches under each other. The branch with the smallest id in the
  cycle is shown at the top level; the next move of either writes a valid parent.
- A live task or item under a deleted project is deleted too, and its live version is kept as a
  visible conflict record. Nothing disappears silently.

## R10. Deleting an idea that has ideas under it

- Today the map deletes only that idea and leaves its children loose on the canvas.
- **Decision**: on a linked map, deleting a branch asks first with the count of tasks and deletes
  what is under it, as the project does. Free maps keep their behavior (FR-027). A loose idea on a
  linked map sits at the project's top level.

## R11. Old links between maps and tasks

- **Decision**: one `DetachTaskLinks` pass after a complete pull of tasks and maps. Each live idea
  with a `taskId` or `stepId` keeps its own name, gets its last shown state written into it, and
  loses the link, through the ordinary map write. It is deterministic as in R7 and has nothing to do
  on the next run. The columns and payload fields stay for older payloads.
- **Steps** (FR-029a): in the same transaction, after the ideas have taken the state of their steps,
  each task that still has steps is written once with an empty list through the ordinary task write,
  also deterministic. The server copy is cleared by the same sync. `checklistItems: []` stays in the
  payload because older builds require the field. The owner chose deletion on 2026-12-13.
- The pass runs at start on the local data, before any task can be edited, and again after each
  complete pull.
- **Why not a schema migration**: rows changed there would not reach the server.

## R12. Server

- **Decision**: migration `0019_projects.sql`: `projects`, `project_items`, one receipts table and
  `apply_project_change_v1`, in the shape of the versioned task RPC (receipt, owner lock, newest
  wins, retained version returned). An item does not require its project row, because items are
  queued first (R7). No XP in this migration.
- `apply_task_change` and the map RPC are untouched.

## R13. Sounds

- **Decision**: a `CompletionSoundPort` in `lib/core/application/ports/` and one asset adapter on
  the same `audioplayers` pattern as the Focus chime (mixes with other audio). Three bundled files
  generated from the approved marimba recipe. One service decides which of the three plays: project,
  else branch, else task. Callers are user actions only; sync, undo and reopen never call it.
- The on/off choice is a device preference, on by default. No new package.

## R14. Motion

- Reuse `AppMotion`. The card-to-page growth is one overlay flight measured from the card and the
  page header, so the tab keeps its scroll position. There is no list-to-map flight: a project's map
  opens in the Mind Maps editor with that editor's own motion (owner, 2026-12-13). It is skipped under reduced motion (a 100 ms fade).

## R15. What stays separate

- «نظرة عامة» keeps showing standalone tasks only (its redesign is out of scope).
- Reordering in a project does not move ideas on the map, and moving an idea does not reorder the
  project. Order is copied when converting.
- Descriptions are copied when converting and are separate after that.
- No new package, no change to production, and no new permission.
