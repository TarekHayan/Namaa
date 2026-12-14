# Feature Specification: Projects («المشاريع»)

**Feature Branch**: `namaa/011-projects` (to be cut from `develop` after PR #13 is merged)

**Created**: 2026-12-13

**Status**: Approved by the product owner on 2026-12-13, with the Claude Design prototype `TasksApp` (round 2). Not started

**Input**: Product owner, 2026-12-13: a Task does one simple thing, so linking it with a mind map does not fit. Add Projects: a name, sub-tasks (branches) under it, and tasks with a check under each. A project can be made alone as a plain list, and a mind map can be made alone; either can be turned into the other. On the phone the owner wants to tick the list instead of opening the whole map. Ordinary tasks are no longer linked to mind maps.

## Words used

| Term | Arabic | Meaning |
|---|---|---|
| Task | مهمة | One simple, standalone piece of work (spec 003) |
| Project | مشروع | A large goal made of branches and project tasks |
| Branch | مهمة فرعية | A part of a project. It has no check; its tasks finish it |
| Project task | تاسك in conversation; the label is settled in the design | A piece of work with a check, inside a project |
| Note | ملاحظة | A text reminder inside a project. It is not work |

## Clarifications

### Session 2026-12-13

Answered by the owner:

- Q: What is the difference between a task and a project? → A: A task is one simple thing that is quick to add and finish. A project is a large goal with a deadline and many parts.
- Q: How is a project laid out? → A: Like a plain task list: the project name, its sub-tasks, each opening with an arrow to show its tasks and their checks.
- Q: How does a branch finish? → A: It has no check. It is finished by its tasks.
- Q: How does a project finish? → A: When all its sub-tasks and all its direct tasks are finished.
- Q: Does every map belong to a project? → A: No. Each can be made alone, and each can be turned into the other.
- Q: Do a project and a map stay linked after turning one into the other? → A: Yes. Checks, additions, deletions and new names show on both.
- Q: Where do project tasks show? → A: In the project, and in «اليوم» with the project name when due today. Dated ones also show in the other lists and the matrix (owner, 2026-12-14).
- Q: What can Focus run on? → A: A standalone task or one project task, never a whole project.
- Q: Are standalone tasks still linked to mind maps? → A: No.
- Q: Where do projects live? → A: In the same «المهام» tab, which keeps its name and gets two sides: «مهام» and «مشاريع». There is no seventh tab.
- Q: What does the design cover? → A: Both sides together, look and motion, so the Tasks section can be closed.
- Q: Does finishing a task make a sound? → A: Yes, an exciting one; the marimba family from the prototype.
- Q: Do project tasks show on the «مهام» side? → A: Yes, when they have a date: by their day in the lists and by priority in the matrix, with the project's name (owner, 2026-12-14; before: only under «اليوم»).
- Q: How does a project open? → A: Its card grows into the page, and shrinks back to its place.
- Q: Is the add area of the project page right? → A: No, too crowded; it changes in the second design round.
- Q: May a task have steps inside it? → A: No. A task is one thing. Anything with parts is a project. This goes for standalone and project tasks.
- Q: What happens to steps already written in old tasks? → A: They are deleted.
- Q: Where does a project's map open? → A: In the Mind Maps section's own editor. There is no small map inside the project; the one in the prototype is dropped.

Proposed to the owner and accepted with the approved design:

- A map's main idea is treated as a branch.
- A branch inside a branch keeps its place in the project.
- Notes stay text only and do not count in progress.
- Old maps that were linked to tasks keep all their ideas; only the link goes.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Run a project as a plain list (Priority: P1)

The user creates «أعمل أبلكيشن», adds the sub-tasks «التصميم» and «البرمجة», and adds tasks under each. From the phone they open a sub-task with its arrow and tick its tasks. Sub-tasks and the project finish by themselves.

**Why this priority**: This is the feature. It is useful with no map at all.

**Independent Test**: Create a project with two branches and one direct task, tick everything, and check the state at each step and after a restart.

**Acceptance Scenarios**:

1. **Given** no projects, **When** the user saves a project with only a name, **Then** it appears in the list with no progress yet and an invitation to add to it.
2. **Given** a branch with two open tasks, **When** the user ticks both, **Then** the branch shows as finished with no action on the branch itself.
3. **Given** a branch, **When** the user looks for a way to tick it, **Then** there is none; tapping it opens or closes it.
4. **Given** every branch is finished and one direct task is open, **When** the user ticks that task, **Then** the project shows as finished.
5. **Given** a finished project, **When** the user reopens a task or adds a new one, **Then** its branch and the project return to unfinished.
6. **Given** a project with open work, **When** the device is offline, **Then** every action still works and is kept after a restart.

---

### User Story 2 - Work on project tasks from Today and Focus (Priority: P2)

A project task due today shows in «اليوم» with its project's name, and can be ticked there. In Focus, the user picks one project task and runs sessions on it.

**Why this priority**: It brings project work into the daily routine, but needs User Story 1 first.

**Independent Test**: Give one project task today's date, tick it from Today, then run a focus session on another and check its count in the project.

**Acceptance Scenarios**:

1. **Given** a project task dated today, **When** Today opens, **Then** the task shows with its project's name there and under the «اليوم» filter of the «مهام» side. Under «الكل» and in the matrix it shows by its day with the project's name.
2. **Given** that task, **When** it is ticked in Today, **Then** it is finished in the project and its branch is recalculated.
3. **Given** the Focus task picker, **When** it opens, **Then** open project tasks are listed under their project's name and no project or branch can be picked.
4. **Given** a project task linked in Focus, **When** a session completes, **Then** the session counts for that task under the same rules as a standalone task.

---

### User Story 3 - Turn a project into a map, or a map into a project (Priority: P2)

The user plans in a map at the desk, turns it into a project, and ticks the list from the phone. Or they start with a list and turn it into a map.

**Why this priority**: It is why the owner asked for Projects to replace the task link. Projects already help without it.

**Independent Test**: Convert a map and a project, change each side, and compare the two after every change.

**Acceptance Scenarios**:

1. **Given** a map with a central idea, branches and tasks, **When** it is turned into a project, **Then** the project has the same name, structure, order and finished tasks, and the map is unchanged to look at.
2. **Given** a project, **When** it is turned into a map, **Then** a new arranged map opens with the project as the central idea and its branches, tasks and notes around it.
3. **Given** a linked pair, **When** a task is ticked in the project, **Then** its idea is finished in the map, and the reverse.
4. **Given** a linked pair, **When** an item is added, renamed, moved to another parent or deleted on one side, **Then** the other side shows the same change.
5. **Given** a map already linked to a project, **When** its menu opens, **Then** it offers opening the project rather than making a second one.
6. **Given** a conversion that fails, **When** it stops, **Then** a message shows and nothing was created or changed.

---

### User Story 4 - Keep tasks simple (Priority: P3)

Standalone tasks no longer offer anything about mind maps.

**Why this priority**: It removes the confusion that started this feature, but only once Projects can take over.

**Independent Test**: Open a task, its menu and the new-map choice, and an old map that was linked to tasks.

**Acceptance Scenarios**:

1. **Given** a task, **When** its sheet or menu opens, **Then** there is no option to turn it into a map and no steps.
2. **Given** «خريطة جديدة», **When** it is chosen, **Then** it offers starting empty or from an existing project, not from a task.
3. **Given** an old map with ideas linked to tasks, **When** it opens after the update, **Then** every idea is there with its name and last state, and neither side changes the other any more.

### Edge Cases

- A branch with no tasks is not finished, and neither is a project with nothing in it. An empty branch keeps its project unfinished.
- A project holding only notes has no progress and is not finished.
- Deleting a branch from the project's list deletes what is under it, and the confirmation says how many tasks go. On a map (linked or not) the confirmation asks: delete it with everything under it, or alone. On a linked map what stays moves up to the deleted idea's place, in the project too (owner, 2026-12-15).
- Deleting a project leaves its linked map as a free map. Deleting the map leaves the project. The confirmation says so.
- In every map a task takes one note and nothing else, and a note goes only under a task (owner, 2026-12-15). Older maps may still have ideas under a task or a note under a branch; they stay as they are. On conversion of a task with ideas under it, that idea becomes a branch, because its work is under it.
- In a map, a branch or main idea with nothing under it may already be marked finished. On conversion it becomes a finished task, so its state is not lost.
- A linked map cannot add ideas under a task or a note.
- An idea is done or not done, ticked with its circle; there is no "in progress" and no state in the edit card (owner, 2026-12-15). One stored as "in progress" before shows as not done.
- Two devices changing the same project offline follow the existing rule: the newest version wins and the other stays visible as a conflict record.
- Two devices turning the same map into a project while offline must end with one linked project, and the other kept as an ordinary unlinked project, with nothing lost.
- A project task being focused on is deleted: the session continues without a link, as it does for a deleted task.

## Requirements *(mandatory)*

### Functional Requirements

**The project**

- **FR-001**: Users MUST be able to create, edit, review and delete projects. A project MUST have a nonblank name and MAY have a description, a start and a deadline.
- **FR-002**: A project MUST be able to hold branches, tasks and notes directly, and a branch MUST be able to hold tasks, notes and further branches.
- **FR-003**: A branch MUST have a nonblank name and MAY have a start and a deadline. It MUST NOT have a check or any other way to finish it by hand.
- **FR-004**: A project task MUST have a nonblank title and a check, and MAY have the same details a standalone task has: description, date, time, deadline, estimated duration and focus setup. Unlike a standalone task it MAY have no date.
- **FR-005**: A branch MUST be finished exactly when it has at least one task at any depth, every task under it is finished and no branch under it is empty.
- **FR-006**: A project MUST be finished exactly when it has at least one task, all its direct tasks are finished and all its branches are finished.
- **FR-007**: Finished states and progress MUST always be worked out from the tasks, at once after any change, and MUST NOT be set separately.
- **FR-008**: Progress MUST be finished tasks out of all tasks at any depth. Branches and notes MUST NOT count.
- **FR-009**: Every deadline MUST be after its own item's start. A date inside a project that falls after the project's deadline MUST be allowed with a visible hint.
- **FR-010**: Users MUST be able to reorder items and move a task or branch to another place in the same project. A branch MUST NOT be moved under itself.
- **FR-011**: A note MUST hold text only, and MUST NOT have a check, dates or anything under it. In a project the user writes a note on a task only, not on a branch or the project: the task row shows a note icon, and tapping it shows the note (owner, 2026-12-14). It is the task's description. Notes that came from a mind map's branches stay as rows and can be edited, moved and deleted.

**The list view**

- **FR-012**: The «المهام» tab MUST hold two sides, «مهام» (standalone tasks) and «مشاريع» (projects), switched with one tap. It MUST reopen on the side used last on that device. Adding MUST follow the open side: a task on «مهام», a project on «مشاريع». The matrix stays a separate tab.
- **FR-012a**: The look and motion of both sides MUST follow one Claude Design the owner approved. The two sides MUST be easy to tell apart, every motion MUST have a reduced-motion version, and the redesign MUST NOT remove anything the Tasks page does today except the map link (FR-029) and steps (FR-029a).
- **FR-012b**: Finishing a standalone or project task MUST play a short sound with the check. Finishing a branch or a project MUST play its own fuller sound instead, never two at once. Reopening, undo and changes arriving from another device MUST be silent. The sounds MUST follow the approved design, MUST NOT stop other audio, MUST respect the phone's silent mode, and MUST be possible to turn off, with the choice kept on the device. They are on by default.
- **FR-013**: The projects list MUST show each project's name, progress and deadline when set, and MUST keep finished projects reviewable.
- **FR-014**: A project MUST open as a list whose branches open and close with an arrow, and each closed branch MUST still show its progress.
- **FR-015**: Adding a task to a branch MUST need only a title.
- **FR-016**: Deleting a project or a non-empty branch MUST ask first and say how many tasks will go. When the project has a live map, the question MUST offer deleting the project only or the project and its map (owner, 2026-12-15).

**Today, Focus and XP**

- **FR-017**: A project task MUST show in Today under the same date rules as a standalone task, with its project's name: on the Home «اليوم» and under the «اليوم» filter of the «مهام» side. A dated project task MUST also show under «الكل» and «المكتملة» by its day, and in the matrix by its priority, always marked with its project's name; an undated one shows only in its project (owner, 2026-12-14).
- **FR-018**: The Focus picker MUST offer open project tasks under their project's name and MUST NOT offer projects or branches.
- **FR-019**: Focus counts, the focus setup and the «المهمة خلصت؟» question MUST work for a project task as they do for a standalone task.
- **FR-020**: Finishing a project task MUST award the configured task XP once in its lifetime, whichever place it was ticked from. Reopening, converting and syncing MUST NOT award it again. Finishing a branch or project MUST NOT award XP of its own.

**Projects and maps**

- **FR-021**: A project and a map MUST each be fully usable without the other.
- **FR-022**: A project MUST offer turning it into a map, and a map MUST offer turning it into a project. Each MUST be all or nothing.
- **FR-023**: The two sides MUST match as follows: project and central idea; branch and main idea or branch; project task and task idea; project note and note. The edge cases above give the two exceptions.
- **FR-024**: A project MUST be linked to at most one map and a map to at most one project. A linked side MUST offer opening the other one. A project's map MUST open in the Mind Maps editor, and no map is drawn inside a project.
- **FR-025**: On a linked pair, finishing, reopening, adding, renaming, moving to another parent and deleting an item MUST show on both sides, offline too.
- **FR-026**: Dates, durations and focus setup MUST stay with the project. Positions, colors, line style, and side links MUST stay with the map. A project task's idea MUST show its matrix priority, start date, time, end date, duration and description from the project: the priority is set there at once, the rest opens the task's own sheet. Ideas have no low/medium/high priority. On a map with no project, a task's dates MUST offer turning the map into a project (owner, 2026-12-15).
- **FR-027**: On a linked map a branch's finished state MUST follow FR-005 and MUST NOT be set by hand. Free maps MUST keep their current behavior.
- **FR-028**: Deleting one whole side MUST leave the other side complete and unlinked. On a linked pair the question MUST offer deleting this side only or both sides (owner, 2026-12-15).

**Standalone tasks**

- **FR-029**: Standalone tasks MUST NOT offer turning into a map, a map MUST NOT be started from a task, and an idea MUST NOT be linked to a standalone task or its steps. This replaces FR-050 to FR-052 of spec 010 and the task link of spec 005.
- **FR-029a**: A task, standalone or in a project, MUST NOT have steps, anywhere in the app. Steps already stored MUST be deleted; the task itself and everything else in it MUST stay. This replaces FR-008 of spec 003 and its other checklist requirements.
- **FR-030**: The new-map choice MUST offer an empty map or an existing project that has no map.
- **FR-031**: Old maps linked to tasks MUST keep every idea with its name and last known state, and every task MUST stay as it was. No link MUST be turned into a project automatically.

**Data and language**

- **FR-032**: Project changes MUST be saved on the device first, work offline, survive a restart and reach the account's other devices without duplicates, following the existing conflict rule.
- **FR-033**: Project data MUST be protected on the device and reachable only by its own account.
- **FR-034**: All text MUST be available in Arabic and English, correct in both directions, on phone and desktop widths, on all five platforms.

### Key Entities

- **Project**: a large goal with a name, optional description, start and deadline. Its finished state is worked out.
- **Branch**: a named part of one project, directly under it or under another branch, with an order and optional dates. Its finished state is worked out.
- **Project task**: one piece of work in a project or branch, with a check, an order and the optional details of FR-004.
- **Project note**: text that belongs to a project or branch.
- **Project–map link**: pairs one project with one map, and each of their items with its counterpart.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: From the projects list, the user can tick a task inside a branch in 3 taps or fewer.
- **SC-002**: A project with 2 branches and 4 tasks can be written down in under 1 minute, using titles only.
- **SC-003**: In every tested mix of finished and open items, the branch, the project, Today and the linked map agree.
- **SC-004**: Converting a map of 100 ideas keeps 100% of its names, order, structure, notes and finished states.
- **SC-005**: In 10 cycles of finishing and reopening across the project, Today and the map, one project task earns exactly one award.
- **SC-006**: In 10 offline and reconnect trials with edits on both sides of a linked pair, there are no duplicates and no silently lost change.
- **SC-007**: Another account can read or change zero project items.
- **SC-008**: Every existing map and task is still there, with its name and state, after the update.

## Assumptions

- This spec starts being built only after PR #13 (spec 010) is merged and the owner approves the design.
- The same device and account rules as Tasks and Mind Maps apply, so no new sign-in work is needed.
- Storing projects per account needs a server change. Applying it to staging or production needs the owner's approval at that time.
- Project tasks use the same XP amount as standalone tasks. An extra reward for a whole project was not asked for.
- Out of scope: sharing projects with other people, templates, repeating projects, timelines and charts, turning a standalone task into a project, and redesigning the «نظرة عامة» page.
