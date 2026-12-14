# Data model: Projects (011)

## Domain

### Project (`lib/features/projects/domain/project.dart`)

| Field | Rule |
|---|---|
| `accountId`, `id` | not blank; `id` is a UUID |
| `name` | trimmed, not blank |
| `description` | optional |
| `startDate` | optional local day |
| `deadline`, `deadlineUtcOffsetMinutes` | optional; same meaning as on a Task |
| `linkedMapId` | optional; see research R6 |
| `createdAt`, `updatedAt`, `deletedAt` | UTC; `deletedAt` equals `updatedAt` when set |

A deadline that is not after the start is rejected (FR-009).

### ProjectItem (`project_item.dart`)

| Field | Rule |
|---|---|
| `accountId`, `id`, `projectId` | not blank; `projectId` never changes |
| `kind` | `branch` or `note`; never changes |
| `parentBranchId` | optional; not itself |
| `title` | trimmed, not blank; for a note it is the text |
| `startDate`, `deadline`, offset | branch only; same rule as Project |
| `sortKey` | finite double |
| times | as Project |

### Task (changed)

- `placement: TaskPlacement?` with `projectId`, `branchId?`, `sortKey`.
- `checklistItems` is removed (FR-029a). The column and payload field stay, always empty.
- `scheduledDate` is nullable. `null` is valid only with a placement.
- An edit may change `branchId` and `sortKey`. It may not add or remove a placement or change its
  `projectId`. The one exception: a conversion that brings back a deleted task (research R8). A map converted again after its project was deleted brings back that same project, with its deleted items and tasks that the map still has.

### ProjectTree and ProjectProgress (pure, not stored)

Built from a project, its live items and its live tasks. Applies research R9 for missing parents and
cycles.

| State | Rule |
|---|---|
| branch finished | at least 1 task at any depth, all finished, and no branch under it is empty (FR-005) |
| project finished | at least 1 task, all direct tasks finished, all branches finished (FR-006) |
| progress | finished tasks / all tasks at any depth (FR-008) |
| empty branch | not finished; keeps every branch above it and the project unfinished |
| date hint | an item or task date after the project's deadline (FR-009); not an error |

## Transitions

- Tick or untick a task: the existing `TaskCompletionService`; the rest is worked out again.
- Delete a branch: one transaction deletes the branch, the branches and notes under it, and its
  tasks. Delete a project: the same for everything in it.
- Undo of a single task or note delete: a new version with `deletedAt = null` and every detail kept.
- Move: changes the parent and `sortKey`. A branch cannot go under itself or its descendants.

## Local schema v15

1. `projects`: the Project fields; key `(accountId, projectId)`; indexes on updated and deleted.
2. `project_items`: the ProjectItem fields; key `(accountId, itemId)`; indexes on
   `(accountId, projectId)` and updated.
3. `task_records`: adds `project_id`, `branch_id`, `sort_key` (nullable; `project_id` and `sort_key`
   are set together, `branch_id` only with them) and the index `(accountId, projectId)`.
   `scheduled_date` becomes nullable through `TableMigration`, keeping every row and index.

Migration tests: real v14 and earlier fixtures to v15, with tasks, stored steps, focus plans, pending
changes and map links intact; a failed step keeps the v14 data and journals the failure.

Device preferences (not synced): `tasks.side.v1` (`tasks` or `projects`) and `completion.sound.v1`
(`on` or `off`, default `on`). Which branches are open is not stored: a project opens with its first
unfinished branch open.

## Remote 0019

- `projects (owner, id, payload jsonb, updated_at, deleted_at)`, key `(owner, id)`.
- `project_items (owner, id, project_id, payload jsonb, updated_at, deleted_at)`, key `(owner, id)`,
  index `(owner, project_id)`.
- `project_operation_receipts`, as for tasks, with the entity type.
- RLS: a user reads only their own rows; no direct writes; receipts are not readable.
- Task rows: unchanged. The placement is three more payload fields, left out when there is none.

## Pair matching (research R6)

| Project side | Map side | Matched fields |
|---|---|---|
| project | map and its central idea | name ↔ central title; the map's library name follows when it was equal |
| branch | idea of kind `mainIdea` (new at the top level) or `branch` (new under a branch) | title, parent, deletion |
| task | idea of kind `task` | title, parent, deletion, finished ↔ `completed` |
| note | idea of kind `note` | title, parent, deletion |

Exceptions when a map becomes a project:
- A `task` idea with a task, branch or main idea under it becomes a branch.
- A finished `mainIdea` or `branch` with no such idea under it becomes a finished task.
- A note under a task idea goes next to that task in the project, since a task holds no notes. The
  map keeps it where it is, and the repair pass accepts that difference.

After conversion the item's own kind rules: only an idea whose counterpart is a task can be ticked.
Idea kinds never change after creation (the server rejects it), so no conversion changes them.
