# Contract: application layer

Every command checks the active account before and after reading, returns `AppResult`, and writes
locally with its outbox rows in one transaction.

## Projects

```text
ProjectRepository
  watchProjects(owner) -> Stream<List<Project>>            live only
  watchTree(owner, projectId) -> Stream<ProjectTree?>
  watchTrees(owner) -> Stream<List<ProjectTree>>           the list page
  read / commit(ProjectWriteBatch) / runInTransaction      batch = projects + items + tasks

ProjectCommands
  create(name, description?, startDate?, deadline?)  edit(...)  delete(projectId)
  addBranch(projectId, parentBranchId?, title)  editBranch(...)  deleteBranch(branchId)
  addNote(...)  editNote(...)  deleteNote(noteId)
  addTask(projectId, branchId?, title, details?)  deleteTask(taskId)
  move(itemOrTaskId, newParentBranchId?, beforeId?)
  restore(deletedRecords)                                  undo of one task or note
  countTasksUnder(projectOrBranchId)                       for the confirmation
```

Task records in a batch are written through `TaskRepository`, never by Projects' own storage code.
Editing a project task's details and focus setup, and ticking it, go through the existing
`TaskCommands` and `TaskCompletionService`.

## Tasks (changed)

- `watchTasks` = standalone only. New: `watchProjectTasks(owner)`.
- `DriftTaskCompletionUnitOfWork` takes its `TaskRepository` from outside instead of making its own,
  so the pair decorator sees completions.

## Readers of project tasks

- `TodayTaskReference` and `FocusTaskOption` gain `projectName?` and `branchName?`;
  `FocusTaskOption.scheduledDate` becomes nullable.
- `TasksTodayAdapter` and the «اليوم» filter of `TasksCubit` add project tasks with a date, under
  the same today and overdue rules. `TasksFocusAdapter` adds every open project task, dated or not.
  Names come from `ProjectNamesPort` (Projects' application layer).
- The Focus picker shows standalone tasks first, then project tasks grouped by project.

## The pair (`lib/features/project_map/`)

```text
ProjectMapConverter
  projectFromMap(mapId) -> projectId        one transaction, or nothing
  mapFromProject(projectId, rtl) -> mapId   placed by MapLayoutEngine, default colors
  Both return the existing counterpart when there is a live one.

ProjectMapLinks
  watchLinks(owner) -> Stream<Map<projectId, mapId>>      live pairs only

MirroringTaskRepository / MirroringProjectRepository / MirroringMapRepository
  Decorate commit; write the other side through the inner repositories; never call each other.

LinkedPairReconciler.run(owner)   after a complete pull (research R7)
DetachTaskLinks.run(owner)        at start and after a complete pull; clears old steps (research R11)
```

Mirror rules:
- An idea ticked on the map completes the task through `TaskCompletionUnitOfWork`, so the XP, the
  outbox rows and the idea are one transaction.
- Dragging, coloring, side links and "in progress" write the map only.
- Deleting a whole project first writes its branches' finished states into the ideas, then deletes
  the project side; the map stays. Deleting a map writes nothing on the project side.

`MapProjectPort` (in Mind Maps' application layer) tells the editor, for a linked map: the project
id and name, which ideas can be ticked, which can take ideas under them, and which branches are
finished. A free map gets `null` and behaves as it does now.

Removed once `DetachTaskLinks` is in: `MapTaskLinkPort`, `MapTaskLinkCommands`,
`MapFromTaskCommands`, `TasksMapLinkAdapter`, their UI and their strings. Also removed: `ChecklistItem`, the checklist
commands, and the steps in the task row and sheet.

## Sound

`CompletionSoundService.onUserFinished(taskId)` is called by presentation after a successful tick by
the user on any page. It plays one of `task`, `branch`, `project`: the largest thing that this tick
finished. It does nothing when the choice is off.

## Architecture rules (tests extended)

- `projects` imports no other feature except the domain and application layers of `tasks`.
- `project_map` may import the domain and application layers of `tasks`, `projects` and `mind_maps`.
- `tasks`, `mind_maps`, `today` and `focus` never import `project_map`; they use their own ports.
