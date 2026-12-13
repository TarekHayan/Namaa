# Feature Specification: Focus (Pomodoro) in «إنجاز»

**Feature Branch**: `namaa/ui-worlds-foundation` (owner decision 2026-11-24: Focus is built on top of the UI-worlds work so the whole «إنجاز» world closes together)

**Created**: 2026-11-24

**Status**: Draft

**Input**: User description: "Focus (Pomodoro) for the «إنجاز» (Achieve) world — spec 010. The «التركيز» tab in Achieve currently opens a "coming soon" page; this feature builds it. From namaa_plan.md section 12: Pomodoro is a focus feature that provides focus sessions, break sessions, a history of completed sessions, focus statistics, an optional association with a Task (a session can exist without a Task), and XP integration. It follows the project constitution (local-first, per-account sync, idempotent XP, Arabic RTL first). Screens are designed in Claude Design before implementation; no features beyond the plan."

**Behavioral reference**: the local prototype's Focus page (`prototype/src/views/PomodoroView.tsx`), which the constitution names as the behavioral source of truth, read together with `namaa_plan.md` section 12.

**Phase 7d also reworks Mind Maps (owner, 2026-12-08)**: the automatic layouts branch correctly, each level has its own size and shape, and each map chooses its connector line style (FR-026–FR-044, User Stories 5–7). It is built in this feature's PR #13, after the owner approves its Claude Design boards.

## Clarifications

### Session 2026-12-13

- Q: Does a task's estimate stay in minutes, and how does it meet Focus sessions? → A: The estimate stays in minutes. It is split into focus sessions: N = ceil(minutes / the user's current focus length). The task sheet shows «≈ N جلسات تركيز» under the duration, and Focus shows «جلسة X من N» next to the task in the picker and on the timer card, where X = the completed focus sessions linked to that task + 1; when all are done it shows «اكتملت الجلسات N من N» and the timer still works. A task with no estimate shows no counter. Sessions, XP and sync are unchanged; no schema or server change (owner, 2026-12-13; FR-053, FR-054).
- Q: Can a task carry its own focus (Pomodoro) settings? → A: Yes, optionally and all together: focus minutes, short break minutes, long break minutes, and «a long break after every N focus sessions» (N chosen 2..8, default 4). A plan needs an estimated duration, and its focus length may not exceed it (equal is one session with no break). Lowering the duration below the focus length lowers the focus length to the duration (the task sheet says so); clearing the duration removes the plan. The sessions of a plan are its focus length each, the last one only what is left, so the total never passes the duration; a long break follows every N-th session, a short break the others, and none follows the last. "Focused so far" is the sum of the task's completed focus sessions; breaks never count. When a plan is turned on it starts from the user's current Focus lengths and 4. A task without a plan keeps FR-053 and FR-054. Stored as four nullable local columns from schema v14 and as one optional `focusPlan` object in the task's sync payload (a missing key means none; the server stores the task payload unchanged, so no server change) (owner, 2026-12-13; FR-055).
- Q: What is a note in a mind map? → A: Idea kinds: a branch is a sub-task under a bigger task, a task is the actual work (it has a check), and a note is a reminder (a password, an email to remember), not work: it has no check or status. A note is not a tree idea: it is drawn as a small yellow card stuck beside its parent idea, with no line and no status mark; several notes of one parent stack beside it, and they move with it (drag, auto-arrange, layouts); arrangements leave room for them and never give them a slot. A note is not dragged by itself, a tap opens its sheet (text, no status). A note cannot have ideas under it: «add» is hidden for it and the domain rejects a child or a move under it; an old note that already has ideas keeps showing them as before. Notes are left out of every progress count (the map, the library card, the «إنجاز» overview card); a stored status is kept and ignored. No schema or server change (owner, 2026-12-13; FR-057).
- Q: How do a map and a task turn into each other and stay in line? → A: A task made into a map puts each checklist step under the central idea as a task idea (not a branch). A map made into a task: «حوّلها لمهمة» sits at the top of the map editor (it is replaced by a «مرتبطة بمهمة» mark once the map has a task). It creates one task: the central idea is the title; a branch or main idea becomes a group (a sub-task that holds steps, notes and other groups), a task idea becomes a step to tick (a task idea that has ideas under it becomes a group), and a note becomes a note on the step, group or task it was beside. An idea that is already linked to a task is left out and its ideas go up one level. After that the two stay linked both ways: ticking, renaming, adding and deleting a step or idea on one side shows on the other, and dragging an idea under another group moves its step. A group is done when its steps are (derived, never ticked by hand, never stored); notes never count; the task's «2/5» counter counts steps only. A step has no steps of its own, so an idea added under a step sits beside it in the task. The task sheet cannot create groups or notes; it shows them (groups open and close, notes are marks) and still ticks, edits and removes steps; removing a step removes the notes on it. In the task list a group shows a chevron, its name and «3 مهام» (a check when done); tapping opens it with a short height animation, nested groups indent, and a note shows as a «ملاحظة» mark that opens its text. Stored in the task's sync payload: each checklist item may carry `kind` (`step` default, `group`, `note`) and `parentId`, a missing key means an old flat step, and the map's settings carry `stepsLinked`; no schema or server change (owner, 2026-12-13; FR-058 to FR-061).
- Q: Does a task show its focus history, and when is «المهمة خلصت؟» asked for a task with no duration? → A: Every completed focus session linked to a task counts for it, whether or not the task has a duration or a focus plan and wherever the setup was made. The Tasks list row shows a small chip «3 جلسات · 75 د» when the task has at least one session (nothing for none), and the task sheet shows a read-only Focus line: the sessions, the focused minutes and «آخر جلسة: …» with the day and time of the last one. The numbers come from the Focus history (read only, no schema change) and reach Tasks only through a watcher the app passes to the Tasks screen. A linked task with no estimated duration asks «المهمة خلصت؟» after every completed focus session (same dialog, «أيوه، خلصت» / «لسه»); a task with a duration keeps asking only when the duration is reached (owner, 2026-12-13; FR-062, FR-063).
- Q: What happens when a task with a duration and no focus plan is linked in Focus? → A: It gets a focus plan automatically, as if «إعداد التركيز» were switched on: the user's current Focus lengths (focus clamped to the duration), breaks from them, a long break every 4. It is saved once on link through the existing Tasks write; if saving fails the timer keeps the user's lengths. The «ظبّط إعداد التركيز للمهمة» button is removed (owner, 2026-12-13).

### Session 2026-12-11

- Q: How does a note look next to a task? → A: (Replaced later the same day, see the note question below.) A note is a sticky note: a smaller square-ish card with one folded corner and no dashed border. A task stays a rounded rectangle with its status circle (owner, 2026-12-11; FR-035).
- Q: Do ideas show icons? → A: No. No idea shows an icon, the central one included, and the icon choice is gone from the idea sheet and its preview. The stored `icon` value is kept and synced unchanged (owner, 2026-12-11; FR-045).
- Q: Which color does an idea get when none was chosen? → A: The default of its kind: central the theme accent, main idea blue, branch purple, task green, note yellow. A picked color always wins; the idea sheet marks the default while none is chosen; stored colors are never rewritten (owner, 2026-12-11; FR-046).
- Q: Does the map arrange itself? → A: A per-map «ترتيب تلقائي» switch in the arrange menu, on by default (also for maps with no stored value). While on, adding or deleting an idea or changing its parent arranges the map again in its current layout at once, with the existing move motion; a drag or arrow-key nudge does not stick: the idea glides back to its place in the layout when released (nothing saved, no undo entry), while dropping it on another idea still changes its parent and then arranges; turning the switch on arranges the map at once in the same edit as saving the flag (one undo reverts both), turning it off changes nothing else; undo of the change restores the earlier positions. It is saved in the map settings JSON, so no migration (owner, 2026-12-11; FR-047).
- Q: Is the note still a sticky note? → A: No. A note is a square with the same rounded corners and the same border width as a task, only square: no folded corner. It keeps its yellow default color and its own small square size (the title fits in Arabic and English at 390 and 1440 px and at 200% text) (owner, 2026-12-11; FR-035).
- Q: Does the map appearance sheet still choose the color of new ideas? → A: No. «لون العقد الجديدة» is removed: an idea's color is changed only from the idea sheet, and a new idea gets no chosen color, so it draws the default of its kind. The map-level color value stays in the stored settings and the codec unchanged (no sync change) but nothing uses it for drawing (owner, 2026-12-11; FR-046, FR-048).
- Q: Does the map appearance sheet still choose the look and thickness of new links? → A: No. «مظهر الروابط الجديدة» (solid, dashed, dotted), the thickness choice and the line preview are removed. A line's style comes from the kind of the idea it leads to (the child): main idea and branch solid, task dashed, note dotted. Every line is 2.5 thick. The per-link pattern, width and color fields stay stored and synced unchanged but the pattern and width are ignored for drawing. The per-map line shape (curved, straight, elbow) stays as it is (owner, 2026-12-11; FR-049).
- Q: How does a task become a mind map, and how does a new map start? → A: «تحويل لخريطة ذهنية» is an action in a task row's «⋮» menu and in the task sheet. It makes a new map named after the task: the central idea is the task title, linked to the task (so it shows the task's status), and each checklist step becomes a branch from it, in step order, titled with the step text and linked to that step; auto-arrange lays it out and the new map opens in the Mind Maps editor. «خريطة جديدة» asks «من الصفر» or «من مهمة موجودة»; from a task it lists the open tasks with a search field and gives the same result. A linked step and its branch follow each other both ways: ticking the step completes the branch and completing the branch ticks the step; renaming either renames the other; deleting the step leaves its branch as an ordinary idea, deleting the branch leaves the step (owner, 2026-12-11; FR-050 to FR-052).

### Session 2026-12-08

- Q: Should the shape follow the level or the kind? → A: The kind; size stays by level; no per-node shape choice (owner, 2026-12-09). This replaces the 2026-12-08 answer below on shape.
- Q: How is a node's shape decided? → A: (Replaced 2026-12-09, see above.) Both. Every level gets its own shape automatically, and the user can override the shape of any single node (FR-035, FR-036).
- Q: Which connector line styles are offered? → A: Curved, straight, and elbow (right-angle, org-chart style), chosen per map in the map's settings (FR-038).
- Q: When is it built? → A: In 010 as Phase 7d, in PR #13, after the owner approves the Claude Design boards. It is not a separate feature 011.

### Session 2026-12-07

- Q: How does the user set a length other than 25/5, 50/10 or a ±1-minute nudge? → A: Tapping «مخصص» opens a sheet to set the three lengths directly, 1–180 minutes each (FR-024). Added to 010 before closing, by the owner.
- Q: Which controls does the full-screen timer offer, how does it behave on desktop, and what does it do to the screen? → A: Two controls only, pause or resume and exit (no reset, skip or mute); on desktop the app window itself goes full screen and Esc exits; the screen stays awake while it is open; on the phone it follows the device's rotation (FR-025). Added to 010 before closing, by the owner.

### Session 2026-11-24

- Q: How much Focus XP can be earned per local day? → A: 120 XP (about 8 sessions of 25 minutes).
- Q: What does the «إنجاز» overview's Focus card show? → A: Today's focus (sessions and minutes), the time left of a running session, and a way to open the Focus tab.
- Q: Keep the prototype's session type (work / study / personal)? → A: No. The optional task link carries that meaning, so there is no session type.
- Q: Is a running session visible when the user is in another world? → A: The user chooses on the Focus page whether a small floating timer shows over the other pages while a session runs.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Run a focus session and earn XP (Priority: P1)

From the «التركيز» tab in «إنجاز», the user starts a focus session with a preset length. A countdown shows the time left and the progress. The user can pause and resume it. When the time runs out, the session is recorded as completed, the user hears a short chime (unless muted), earns XP once, and the timer moves to a short break.

**Why this priority**: The focus timer is the feature. Without it nothing else in Focus has meaning.

**Independent Test**: Open the tab, start a 25-minute focus session, let it finish (or simulate the clock), and verify one completed session is recorded with its XP and the timer is now on a short break.

**Acceptance Scenarios**:

1. **Given** the Focus tab is open with no session running, **When** the user starts focus with the 25/5 preset, **Then** a 25:00 countdown starts and the progress ring advances as time passes.
2. **Given** a focus session is running, **When** the user pauses, **Then** the countdown stops and resumes from the same time when the user continues.
3. **Given** a focus session reaches 00:00, **When** it completes, **Then** one completed focus session is recorded with its length, and XP is awarded exactly once for it. The chime plays if sound is on, and the timer switches to a short break ready to start.
4. **Given** a focus session was completed, **When** the app is restarted or the session's sync is retried, **Then** the session appears once and its XP is not awarded again.
5. **Given** a running or paused timer on the Focus page, **When** the user taps «ملء الشاشة» on the timer card, **Then** the timer fills the screen with the same ring, countdown, mode and linked task; the primary control pauses and resumes it; and Esc, the exit button or device back returns to the Focus page with the timer unchanged and the window, the screen lock and the system bars restored (FR-025).

---

### User Story 2 - Choose lengths, breaks and controls (Priority: P1)

The user can switch between focus, short break and long break. They can pick the 25/5 or 50/10 preset or a custom length, nudge the remaining time by one minute, reset the current timer, skip to the next mode and mute the chime.

**Why this priority**: The prototype treats these as part of the core timer. A timer with one fixed length does not match the reference behavior.

**Independent Test**: Choose each preset and mode, adjust by ±1 minute, reset and skip, and verify the displayed time and mode after each action.

**Acceptance Scenarios**:

1. **Given** the 25/5 preset, **Then** focus is 25 minutes, the short break 5 and the long break 15. **Given** the 50/10 preset, **Then** focus is 50, the short break 10 and the long break 20.
2. **Given** any mode, **When** the user taps +1 or −1 minute, **Then** the remaining time changes by one minute and stays between 1 and 180 minutes, and the preset becomes custom.
2a. **Given** the Focus page, **When** the user taps «مخصص», enters focus 90, short break 15 and long break 30 and saves, **Then** the preset is custom, the timer stops at the full length of the current mode with the new lengths, and the next focus, short break and long break use 90, 15 and 30 minutes (FR-024).
3. **Given** a running or paused timer, **When** the user resets, **Then** the timer stops at the full length of the current mode and nothing is recorded.
4. **Given** a focus timer, **When** the user skips, **Then** the timer stops, moves to a short break and records nothing. Skipping a break moves to focus.
5. **Given** a break completes, **Then** the timer moves to focus, and no session or XP is recorded for the break.

---

### User Story 3 - Link a session to a task (Priority: P2)

Before or during a focus session, the user can link it to one of their open tasks, or leave it unlinked. The linked task's title shows under the timer and is kept with the completed session.

**Why this priority**: It ties Focus to Tasks as the plan requires, but a session works fully without it.

**Independent Test**: Link an open task, complete a session, and verify the history entry shows the task title. Then complete one without a task.

**Acceptance Scenarios**:

1. **Given** the user has open tasks, **When** they open the task picker, **Then** only open (not completed) tasks are listed, plus "no task".
2. **Given** a session linked to a task completes, **Then** the history entry shows the task's title.
3. **Given** a linked task is later deleted or completed, **Then** the recorded session keeps the title it had and stays in the history.
4. Linking a task never completes the task, never changes it and never awards the task's XP.

---

### User Story 4 - See the history and the statistics (Priority: P2)

Below the timer, the user sees their completed focus sessions, newest first, each with its length, linked task and time. Above the history they see their focus statistics: the number of completed sessions, the total focus minutes and the XP earned from Focus. With no sessions, an empty state invites them to start one.

**Why this priority**: The plan lists history and statistics. They make the effort visible, but the timer is useful without them.

**Independent Test**: Complete several sessions (some offline), and verify the list and the three totals. Sign in on a second device and verify the same history after sync.

**Acceptance Scenarios**:

1. **Given** no completed sessions, **Then** the empty state shows with a start action.
2. **Given** completed sessions, **Then** the list shows them newest first, and the totals equal the count, the sum of focus minutes and the sum of their XP.
3. **Given** sessions completed offline, **When** the device reconnects, **Then** they sync to the account and appear on the user's other devices without duplicates.

---

### User Story 5 - Layouts that branch like a real mind map (Priority: P1) (Mind Maps, owner 2026-12-08)

As a user, I apply a layout to my map and see a clear hierarchy:
- the main idea;
- its first-level branches spreading out from it;
- each branch's children grouped under or beside that branch.

Nothing overlaps, and no line crosses a node.

**Why this priority**: The owner reports that the tree and the other layouts do not branch correctly today. A mind map that doesn't show its hierarchy fails its main purpose.

**Independent Test**:
1. Build a map with one main idea, four first-level branches and two or three children under each.
2. Apply each automatic layout: radial, tree, horizontal and vertical.
3. Check that each one shows the hierarchy, with no overlap and every child placed with its own parent. Check this in Arabic and English, at phone and desktop widths.

**Acceptance Scenarios**:

1. **Given** a map with a main idea and several levels of branches, **When** the user applies the tree layout, **Then**:
   - the main idea is at the top;
   - each level sits on its own row below the level above it;
   - each parent is centered over its own children;
   - no two nodes overlap.
2. **Given** the same map, **When** the user applies the horizontal layout, **Then** the main idea is in the middle and the first-level branches spread out to both sides. Each branch's children continue outward on that branch's side, grouped together and not overlapping other branches.
3. **Given** the same map, **When** the user applies the vertical layout, **Then** the main idea is at one end and levels follow one another along the vertical axis, with each subtree kept together.
4. **Given** the same map, **When** the user applies the radial layout, **Then** the first-level branches are spread around the main idea. Each branch's descendants stay within that branch's sector, further out with each level.
5. **Given** branches with very different numbers of children, **When** any automatic layout is applied, **Then** space is shared by subtree size: a branch with many children gets more room, and siblings never overlap.
6. **Given** nodes that have no parent (detached or independent nodes), **When** an automatic layout is applied, **Then**:
   - those nodes are placed apart from the main tree;
   - they don't overlap it;
   - they are not hidden.
7. **Given** a map in freeform layout, **When** the user moves nodes by hand, **Then** their positions are kept as today. Only the automatic layouts change.

---

### User Story 6 - Size and shape show what is big and what is small (Priority: P1) (Mind Maps, owner 2026-12-08)

As a user, I look at a map and see at a glance which node is the main idea, which nodes are main branches, and which are smaller points under them:
- the main idea is the biggest and most prominent;
- each lower level is smaller;
- each level has its own shape.

**Why this priority**: Today, nodes added at any level look the same. The owner wants to feel the difference between a big goal, a task and a sub-branch.

**Independent Test**:
1. Create a new map.
2. Add first-level branches and children under them, without choosing any shape or size.
3. Check that each of the first three levels has a visibly different shape and size, and that the main idea is the largest.

**Acceptance Scenarios**:

1. **Given** a new map, **When** the user adds nodes at different levels without choosing a shape or size, **Then**:
   - the main idea, the first-level branches and deeper nodes each get their level's shape;
   - each level has a distinct size, decreasing from the main idea downward.
2. **Given** a node that follows its level's look, **When** the user moves it under a different parent so that its level changes, **Then** it takes the shape and size of its new level.
3. **Given** a node, **When** the user picks a specific shape for it, **Then**:
   - that node keeps the chosen shape whatever its level;
   - other nodes on the same level keep their level's shape.
4. **Given** a node with a chosen shape, **When** the user resets it to "level default", **Then** it follows its level's shape again.
5. **Given** any level, **When** the user compares its nodes with another level's nodes in Arabic and English at phone and desktop widths, **Then** the shapes can be told apart and the titles still fit inside them.

---

### User Story 7 - Choose how the lines look (Priority: P2) (Mind Maps, owner 2026-12-08)

As a user, I open my map's settings and choose whether the lines between nodes are curved, straight or elbow (right-angle). The whole map redraws in that style, and my choice is remembered for this map on all my devices.

**Why this priority**: It changes the look of the whole map and is asked for directly, but the map is usable without it.

**Independent Test**:
1. Open a map with several levels.
2. Switch the line style to each of the three options.
3. Check that every parent-child line redraws in that style.
4. Reopen the map, and open it on a second device after sync, and check that the choice is kept.

**Acceptance Scenarios**:

1. **Given** a map, **When** the user selects curved, straight or elbow in the map's settings, **Then** every parent-child line in that map redraws in that style, and lines in other maps don't change.
2. **Given** the elbow style, **When** any automatic layout is shown, **Then** lines run in horizontal and vertical segments with a right-angle turn, from parent to child.
3. **Given** a manually added side link between unrelated nodes, **When** the line style changes, **Then** the side link is still drawn and still looks different from a parent-child line.
4. **Given** a line style chosen offline, **When** the device reconnects, **Then** the user's other devices show the same style after one sync.

---

### Edge Cases

- **The app is backgrounded, closed or the device sleeps during a running session.** Time keeps counting by the clock, not by the app's frames. When the user returns, the remaining time is correct. A session whose end passed while away is recorded as completed at its end time, once. The user gets a device notification when it ends (FR-021).
- **The device clock changes during a session** (manual change or time zone travel). The session still runs its length once. A completed session is recorded on the local date when it ended.
- **The user moves to another tab or world while a session runs.** The session keeps running. Coming back to Focus shows the live time. If the floating timer is on, it shows on the other pages (FR-023).
- **Two devices run sessions at the same time.** Each device's completed sessions are recorded separately, and the history merges both without duplicates.
- **Account switch or sign-out during a session.** The running session stops without recording. Recorded sessions stay in their own account.
- **A completion is processed twice** (a crash right after completion, or a sync retry). There is still one session and one XP award.
- **Extreme lengths.** Custom lengths are limited to 1–180 minutes. In the custom-lengths sheet an empty value, 0 or a value above 180 shows an error under the field and Save stays disabled (FR-024).
- **The daily XP cap is reached.** Further sessions that day are still recorded, with 0 XP. The cap resets on the next local day.
- **Notification permission refused or not supported.** The timer and recording work the same; there is just no alert while the app is away.
- **Arabic and English, phone and desktop.** Digits and the countdown read correctly in RTL and LTR at every width.
- **Mind Maps (Phase 7d):**
  - **A map with only the main idea:** every layout shows it centered, at the root size and shape.
  - **Deep levels:** levels deeper than the ones with their own shape use the deepest level's shape and size. They never get smaller than a readable minimum size.
  - **Long titles:** they wrap or shrink within each shape's limits and are never cut mid-word without an ellipsis. A circle with a long title grows to keep the text readable.
  - **Very wide trees:** many siblings on one level stay readable, and fit-to-content still shows the whole map.
  - **Arabic RTL:**
    - the horizontal and tree layouts mirror correctly;
    - the main idea's position follows the reading direction where the layout has a direction;
    - elbow lines turn in the right direction.
  - **Existing maps made before Phase 7d:** they open without losing any node, link, color, icon, status or Task link. A node whose shape the user explicitly chose keeps it.
  - **Undo and redo:** they cover a shape change, a reset to level default and a line-style change, like other map edits.
  - **Linked Tasks:** nodes linked to a Task keep their link and completion display in every shape.

## Requirements *(mandatory)*

### Functional Requirements

**Timer**
- **FR-001**: The «التركيز» tab in «إنجاز» MUST open the Focus page instead of the "coming soon" page.
- **FR-002**: Users MUST be able to run a countdown in one of three modes: focus, short break and long break.
- **FR-003**: The system MUST offer two presets, 25/5 (long break 15) and 50/10 (long break 20), plus custom lengths. The default is 25/5.
- **FR-004**: Users MUST be able to start, pause, resume, reset and skip. They MUST also be able to add or remove one minute; the remaining time is limited to 1–180 minutes.
- **FR-005**: The countdown MUST stay accurate when the app is backgrounded, the screen sleeps or the user moves to another tab or world. It is computed from the start time, not from elapsed frames.
- **FR-006**: When focus completes, the timer MUST switch to a short break ready to start. When a break completes, it MUST switch to focus. The long break is chosen by the user.
- **FR-007**: A short chime MUST play when a timer completes, unless the user muted it on the Focus page. The mute choice is kept on the device. The chime plays only while the app is in the foreground; in the background the device notification (FR-021) is the only sound (owner decision, 2026-12-07).

**Sessions, XP and sync**
- **FR-008**: Only a focus timer that reaches zero MUST be recorded as a completed session. Breaks, resets, skips, abandoned and partial sessions are not recorded and earn nothing.
- **FR-009**: A completed session MUST record:
  - its focus length in minutes;
  - the optional linked task with its title at that time;
  - the local date and time it completed;
  - the XP it earned.
- **FR-010**: Each completed focus session MUST award XP through the shared XP authority exactly once, however many times its completion or sync is retried.
  - **The amount** scales with the session's length, as in the prototype: 15 XP per 25 minutes, rounded, with a minimum of 5. So 25 minutes gives 15 XP, and 50 minutes gives 30 XP.
  - **A daily cap** applies (owner decision 2026-11-24): Focus awards at most 120 XP per local day. A session that would pass the cap earns only what is left, possibly 0. It is still recorded as completed.
- **FR-011**: Completed sessions MUST be saved on the device first, work fully offline, and sync to the user's account across devices without duplicates. A running timer's state stays on the device and is not synced.
- **FR-012**: Completed sessions are read-only. Users cannot edit or delete them, as in the prototype.

**Task link**
- **FR-013**: Users MUST be able to link a session to one open task or to none, and change the link before the session completes. Only open tasks are offered.
- **FR-014**: Linking MUST NOT change the task or affect its completion or XP. A recorded session keeps the task's title even if the task later changes or is deleted.

**History and statistics**
- **FR-017**: The page MUST list completed focus sessions newest first, with an empty state that offers to start a session.
- **FR-018**: The page MUST show three totals over all completed sessions: the number of sessions, the total focus minutes and the XP earned from Focus.

**Quality**
- **FR-019**: All text MUST be in Arabic (RTL, first) and English, and the page MUST work at phone and desktop widths, in the app's theme and world frame.
- **FR-020**: Timer controls MUST be usable with screen readers and the keyboard. The remaining time MUST be announced in a way that does not flood the reader every second.

**Completion alert**
- **FR-021**: When a focus or break timer ends while the app is in the background or closed, the device MUST show a local notification («انتهت جلسة التركيز» / «انتهت الاستراحة»), at the planned end time.
  - It is scheduled only while the app is in the background (inactive, hidden or paused) and cancelled when the app comes to the foreground, so a timer end makes one sound: the in-app chime in the foreground, the notification with its sound in the background. It is also cancelled on pause, reset, skip, sign-out or account switch.
  - It applies only where the platform supports local notifications. The app asks for notification permission the first time a timer starts. If permission is refused, there is no notification and the timer still works.
  - This is limited to Focus. It does not build the general Notifications feature or its settings.

**Overview card**
- **FR-022**: The «إنجاز» overview's Focus card MUST stop showing «قريبًا».
  - It shows today's completed focus sessions and minutes.
  - While a session runs or is paused, it shows that session's remaining time and mode.
  - It opens the Focus tab.
  - It reads Focus data through the overview's own port and never stores its own copy.

**Floating timer**
- **FR-023**: The Focus page MUST offer an «عرض المؤقت فوق الصفحات» option (default off). The choice is kept on the device.
  - When it is on and a focus or break timer is running or paused, a small floating timer shows over every page of every world. It shows the remaining time and the mode, and tapping it opens the Focus tab.
  - It hides on the Focus page itself and on full-screen pages (the adhkar reader, the map editor).
  - It never covers the navigation or a page's main action.
  - When the option is off, a running session is visible only on the Focus page and the overview card (FR-022).
- **FR-024**: The user MUST be able to set the three lengths directly (owner, 2026-12-07).
  - Tapping «مخصص» opens a sheet with the focus, short-break and long-break lengths in whole minutes, each 1–180, filled with the current lengths. Each can be typed or changed with −/+ buttons.
  - Save applies them as the custom preset and, like choosing a preset, stops a running or paused timer at the full length of the current mode, recording nothing. While a timer runs or is paused, the sheet says so before Save. Cancel changes nothing.
  - The custom lengths are kept on the device with the timer state, like the presets. The ±1-minute nudges (FR-004) stay as they are.
- **FR-025**: The Focus page MUST offer a full-screen timer (owner, 2026-12-07; boards `FocusFullscreenEntry` and `FocusFullscreen`).
  - **Entry.** A 48×48 icon button («ملء الشاشة», tooltip and screen-reader name) sits at the end corner of the timer card's ring row (left in Arabic, right in English), on the page buttons' surface and border, with radius 12. It is enabled in every state and never changes the timer. Keyboard order: after the mode chips, before the ring; its focus ring is the page buttons'.
  - **Page.** It hides the app frame's navigation and the floating timer (as the Adhkar reader does) and uses the «إنجاز» world's atmosphere as its background. The countdown (`mm:ss`, `h:mm:ss` from an hour, always left-to-right with Latin digits) sits in the same progress ring as the Focus page, scaled to fill it and to shrink for hours and for 200% text, with the mode name under the digits. The linked task's title shows on one line, ellipsized, only when a task is linked.
  - **Controls.** Only two: the primary control («إيقاف مؤقت» / «استئناف», «ابدأ» when idle) and «خروج من ملء الشاشة». There is no reset, skip or mute. The controls fade after 5 seconds without input and return on any pointer move, tap or key; the ring and the countdown never fade. With reduced motion they switch with no transition.
  - **Desktop.** The app window itself goes full screen on entry and leaves it on exit. Esc exits. The hint «اضغط Esc للخروج» shows on entry and then fades; it never shows on a phone.
  - **Screen.** The screen stays awake while the page is open. On a phone the page follows the device's rotation; the app locks the orientation nowhere, so nothing is changed or restored for it, and the system bars are hidden while open (immersive).
  - **Completion.** At 00:00 the page does what the Focus page does (the mode switches to the break, stopped, with the same completion feedback); the user stays in full screen and the primary control reads «ابدأ».
  - **Accessibility.** The countdown is one status node named «{mode}، {time} متبقية», updated each minute like the page's. Focus lands on the primary control on entry and returns to the entry button on exit.
  - **Exit.** Every way out (the button, Esc, device back, leaving the page) restores the window, the wake lock and the system bars.

**Mind Maps (Phase 7d, owner 2026-12-08)**
- **FR-026**: Each automatic layout (radial, tree, horizontal, vertical) MUST place nodes by their parent-child hierarchy (owner, 2026-12-08):
  - every child is grouped with its own parent;
  - every subtree is kept together;
  - siblings are ordered consistently;
  - no two nodes overlap.
- **FR-027**: Automatic layouts MUST share space by subtree size, so a branch with more descendants gets more room than a branch with fewer.
- **FR-028**: Nodes with no parent MUST be placed apart from the main hierarchy, without overlapping it, in every automatic layout.
- **FR-029**: The tree layout MUST:
  - place the main idea at the top;
  - put each level on its own row;
  - center each parent over its children.
- **FR-030**: The horizontal layout MUST place the main idea in the middle and spread first-level branches to both sides, balanced by size, with descendants continuing outward on their branch's side.
- **FR-031**: The vertical layout MUST lay levels out along the vertical axis from the main idea, with each subtree kept together.
- **FR-032**: The radial layout MUST give each first-level branch its own angular sector around the main idea, sized by subtree, with its descendants staying inside that sector.
- **FR-033**: Visual side links and freeform positions MUST keep their current behavior: side links never affect automatic placement, and freeform keeps the user's own positions.
- **FR-034**: Each node's displayed size MUST follow its level:
  - the main idea is the largest;
  - first-level branches are smaller;
  - deeper nodes are smaller still, down to a readable minimum.
- **FR-035**: Each node kind MUST have its own fixed shape, distinguishable at a glance: central idea a circle, main idea a sharp rectangle, branch a pill, task a rounded rectangle, and note a square (a small square with a task's rounded corners and border width, no fold and no dashed border, yellow by default; owner, 2026-12-11). The shape comes from the kind only (owner, 2026-12-09).
- **FR-036**: There MUST be no per-node shape picker. Shape values stored by earlier versions are kept in the data but are not shown or used for drawing.
- **FR-037**: A node MUST update its size, title size, fill strength and border width when it moves to a different level (the first three levels have their own look, deeper levels use the third). Its shape MUST stay the one of its kind.
- **FR-038**: Each map MUST have a connector line style setting with three options: curved, straight and elbow. It MUST apply to all of that map's parent-child lines, and it MUST NOT affect other maps.
- **FR-039**: Visual side links MUST remain visible and distinguishable from parent-child lines under every line style.
- **FR-040**: The line style, per-map line style MUST be saved locally first, work offline, sync to the user's other devices, and keep only the account owner's data. This follows the existing Mind Maps sync rules: a conflict keeps the newest version, the losing one stays visible, and a repeated operation applies once.
- **FR-041**: Existing maps MUST open and sync without losing nodes, connections, statuses, Task links, colors or icons. Shape values stored in the data MUST be kept (not shown or used for drawing).
- **FR-042**: Line-style changes MUST be included in the editor's undo and redo.
- **FR-043**: All new labels (the line style options) MUST be available in Arabic and English. Layouts and elbow lines MUST render correctly in RTL and LTR.
- **FR-044**: The new node looks and line-style setting MUST follow the approved Claude Design boards, use the app's shared design tokens and components, and be approved by the owner before they are built.
- **FR-045**: No idea on the canvas or in the idea sheet's preview MUST show an icon, and the idea sheet MUST NOT offer an icon choice. The saved `icon` value is read and written unchanged (owner, 2026-12-11).
- **FR-046**: An idea with no chosen color MUST draw the default color of its kind (central: theme accent; main idea: blue; branch: purple; task: green; note: yellow). A chosen color wins. The idea sheet's color picker MUST mark the default while none is chosen. Saved colors are never rewritten (owner, 2026-12-11). A new idea MUST get no chosen color; the map-level color value is kept in the stored settings but is not used (FR-048).
- **FR-047**: Each map MUST have an «ترتيب تلقائي» switch in the arrange menu, on by default and for maps with no saved value. While on, adding or deleting an idea or changing its parent MUST arrange the map again in its current layout with the 320 ms move motion, as part of the same undoable change. While on, a dragged idea MUST glide back to its place in the layout when released with the same motion (reduced motion: it jumps), without saving a position or an undo entry; arrow-key nudges MUST do nothing; dropping on another idea MUST still re-parent and then arrange. Turning it on MUST arrange the map at once, in the same edit as saving the flag. While off, drags and nudges behave as before. It is saved in the map settings and syncs like them (owner, 2026-12-11).
- **FR-048**: The map appearance sheet MUST NOT offer a color for new ideas. An idea's color MUST be changed only from the idea sheet. The map's stored default color value MUST be read and written unchanged by the codec, and nothing MUST draw it (owner, 2026-12-11).
- **FR-049**: The map appearance sheet MUST NOT offer the look or thickness of new links, nor a line preview. The style of a parent line MUST follow the kind of the idea it leads to: main idea and branch solid, task dashed; a note has no line (FR-057). Every parent line MUST be 2.5 thick (a design token). The per-link pattern and width stored in the data MUST be kept unchanged and ignored for drawing; the per-map line shape (FR-038) stays (owner, 2026-12-11).
- **FR-050**: A task MUST offer «تحويل لخريطة ذهنية» in its row's «⋮» menu and in its sheet. It MUST create one new map in a single local write: named after the task; the central idea the task title, linked to the task; one idea per checklist step, in step order, titled with the step text and linked to that step (a task idea, replaced from branch on 2026-12-13, FR-058); arranged in the map's layout (auto-arrange on); then open the map in the Mind Maps editor. A failure MUST show a message and create nothing. Tasks MUST NOT import Mind Maps: the app wires the action (owner, 2026-12-11).
- **FR-051**: «خريطة جديدة» MUST first ask «من الصفر» (today's flow) or «من مهمة موجودة» (a searchable list of the user's open tasks, then FR-050's result). A build with no Tasks port goes straight to the map sheet (owner, 2026-12-11).
- **FR-052**: An idea MAY be linked to one Task step (`stepId`, stored in a nullable local column from schema v13 and in the node's sync payload, where a missing key means none; the server stores the node payload unchanged, so no server change). The idea's status and title follow the step: ticking the step completes the idea; completing or reopening the idea ticks or unticks the step (the Task itself is not completed); renaming the step renames the idea and renaming the idea renames the step; a step deleted from its Task deletes the idea (only while the map's own Task is known, so an unsynced Task never deletes anything) and deleting the idea deletes the step (replaced from 2026-12-13, FR-060). Linking an idea to a Task, or unlinking it, drops a step link (owner, 2026-12-11).
- **FR-053**: A task's estimated duration (minutes) MUST be split into focus sessions of the user's current focus length, rounded up (N = ceil(estimate / focus length)). The Focus length comes from the Focus timer's current lengths (the default when none is saved) and reaches Tasks only through a callback the app passes to the Tasks screen; Tasks MUST NOT import Focus (owner, 2026-12-13).
- **FR-054**: When a linked task has an estimate, the Focus task picker and the timer card MUST show «جلسة X من N» (X = completed focus sessions linked to the task + 1), and «اكتملت الجلسات N من N» when all N are done; the timer MUST keep working. Every completed focus session linked to the task counts, read from the sessions already stored. A task with no estimate MUST show no counter. Session running, XP and sync MUST NOT change (owner, 2026-12-13).
- **FR-055**: A task MAY carry its own focus plan `{focusMinutes, shortBreakMinutes, longBreakMinutes, longBreakEvery}` (minutes 1..180, `longBreakEvery` 2..8, default 4). Tasks MUST reject a plan without an estimated duration or with `focusMinutes` above it; lowering the duration below `focusMinutes` MUST set `focusMinutes` to the duration and clearing the duration MUST remove the plan. Focus MUST read the plan and the duration only through its Tasks port and MUST derive the schedule with a pure helper: the number of focus sessions, the length of the next focus session (the last is only the remaining minutes), the break that follows it (short, long after every `longBreakEvery`-th, none after the last) and done (focused minutes at or above the duration), where focused minutes are the completed focus sessions linked to the task. For a task with a plan FR-053 and FR-054 MUST use the plan's focus length in place of the timer's. Account isolation, idempotent sync and XP MUST NOT change (owner, 2026-12-13).
- **FR-056**: The task sheet MUST offer «إعداد التركيز» under the estimated duration: a switch that is disabled with «حدّد المدة الأول» while there is no duration and turns off when the duration is cleared; on, four number steppers (focus time with its maximum at the duration, short break, long break, a long break after every 2..8 sessions) that start from the user's current Focus lengths and 4, and a note «اتظبط وقت التركيز على مدة المهمة» when lowering the duration lowered the focus time. Focus MUST apply a linked task's plan while the timer is idle: the focus length is the next session (the last is only the remainder) and the breaks are the plan's; it MUST show «جلسة X من N», the plan summary and «تعديل الإعداد», or «ظبّط إعداد التركيز للمهمة» for a task with a duration and no plan, saving through a Tasks-owned write port whose rules refuse a focus length above the duration; a task without a duration works as before. The custom lengths of a linked task MUST NOT pass its duration. When a focused session of a planned task ends, the next mode (short break, or a long break after every N-th session) MUST be prepared and wait for Start; after the final session no break is prepared, the user's own lengths come back and «المهمة خلصت؟» is asked: «أيوه، خلصت» completes the task through the Tasks completion path and «لسه» keeps it open (no further question while the duration stays reached). How a session is recorded, XP and sync MUST NOT change (owner, 2026-12-13).
- **FR-057**: A note MUST be drawn as a small card stuck beside its parent idea (on the trailing side), with no parent line and no status mark; several notes of one parent MUST stack beside it, oldest first, and MUST move with the parent. Arrangements MUST NOT give a note a slot and MUST reserve room beside the parent for its notes. A note MUST NOT be dragged by itself; tapping it MUST open its sheet, which MUST NOT show status controls. A note MUST NOT have ideas under it: the editor MUST hide «add» for a selected note, and adding under a note or moving an idea under it MUST be rejected (a drop shows «لا يمكن نقل فكرة تحت ملاحظة»); an old note that already has ideas keeps them and is drawn as an ordinary idea. Notes MUST NOT count in any progress or completion count (map progress, library card, the «إنجاز» overview). A note's stored status MUST be kept and ignored; no schema or server change (owner, 2026-12-13).
- **FR-058**: Turning a task into a map MUST put each step under the central idea as an idea of kind task; a task that already has groups and notes (FR-059) MUST become a tree: a group a branch holding the ideas of its steps, a note a note beside its owner. The map MUST be marked as sharing its steps with the task (`stepsLinked` in its settings JSON; a missing value means off; maps made earlier with step-linked ideas count as on). Unchanged: one local write, arranged, linked to the task (owner, 2026-12-13).
- **FR-059**: A checklist item MAY be a step (default), a group or a note (`kind`), and MAY sit under a group, or under a step for a note (`parentId`; none is the top level). A group MUST be done exactly when it holds at least one step and all steps under it, at any depth, are done; this MUST be derived, never stored, and a group or note MUST NOT be ticked. Notes MUST NOT count. The task's counter MUST count steps only. Removing an item MUST remove everything under it. The payload keys are written only when not default, so older clients read a flat list and a missing key means a step with no parent. Tasks MUST NOT import Mind Maps (owner, 2026-12-13).
- **FR-060**: A map MUST offer «حوّلها لمهمة» at the top of the editor while its central idea has no task; it MUST create one task (FR-059's tree: branch and main idea a group, task idea a step, a task idea with ideas under it a group, note a note; ideas already linked to a task left out with their ideas going up) in one write, then link the central idea to the task, each idea to its step and mark the map `stepsLinked`, and show a message; a failure MUST show a message. Once the map has a task the button MUST be replaced by a «مرتبطة بمهمة» mark. While `stepsLinked`, the editor MUST keep both sides in line: renaming, ticking a step, adding an idea (its step is added with the same id, under the step of the idea's parent), deleting an idea (its step goes with what is under it) and moving an idea under another group (its step moves) MUST change the task, and a step renamed, added or deleted in the task MUST change the map the same way when the editor next compares them. These changes MUST NOT be undoable. A change coming from the other side MUST NOT be sent back (owner, 2026-12-13).
- **FR-061**: The Tasks list and the task sheet MUST show the tree: top-level steps first; a group as a chevron, its name, a count «N مهام» and a check when done, opening and closing with a short height animation (no animation for reduced motion), nested groups indented one level each, closed by default; a note as a «ملاحظة» mark next to its owner (notes of the task itself first) that opens its text in a small dialog. The sheet MUST NOT create groups or notes and MUST keep them when saved (owner, 2026-12-13).
- **FR-062**: Every completed focus session linked to a task MUST count for that task. The Tasks list row (and the matrix row, which is the same row) MUST show «N جلسات · M د» when N is at least 1 and nothing when 0; the task sheet MUST show a read-only Focus line with the sessions, the focused minutes and the last session's day and time. Focus MUST provide the numbers read only from the stored sessions (sessions, minutes, last end per task; no schema change), and Tasks MUST receive them through a watcher passed by the app and MUST NOT import Focus (owner, 2026-12-13).
- **FR-063**: After each completed focus session of a linked task with no estimated duration, the app MUST ask «المهمة خلصت؟» through the same pending question and window as FR-055's last session, with the same answers; a task with an estimated duration MUST keep the current rule (asked only when the duration is reached). Session running, XP and sync MUST NOT change (owner, 2026-12-13).
- **FR-064**: When a task that has an estimated duration and no focus plan is linked in Focus, the app MUST save a focus plan on it once, through the same Tasks write and validation as FR-055, exactly as if «إعداد التركيز» were switched on: the user's own current Focus lengths (focus minutes not above the duration), short and long break from those lengths, a long break every 4 sessions. From then on FR-055's planned-task flow applies. A failed save MUST NOT be retried; the timer keeps the user's lengths. The Focus page MUST NOT offer a «ظبّط إعداد التركيز للمهمة» button; «تعديل الإعداد» stays, and the plan can be edited or turned off later. A task with no duration is unchanged (FR-063) (owner, 2026-12-13).

### Key Entities

- **Focus session (completed)**: one finished focus period of one account. It has:
  - its length in minutes;
  - an optional linked task id and the task title at completion;
  - the local completion date and time;
  - the XP it awarded (after the daily cap).

  It is owned by the Focus domain, synced per account, and read-only once recorded.
- **Focus timer state (device)**: the current mode, the lengths, the selected preset, the planned end time or the remaining time while paused, the selected task, the mute choice and the floating-timer choice. It stays on the device only, and is not account data.
- **XP award (Focus)**: the shared XP authority's one-time award for one completed session.
- **Mind Map Node (Phase 7d)**: as in 005. It adds:
  - its level, derived from its position in the hierarchy (the main idea is level 0);
  - a shape mode: either "follows level" or one user-chosen shape.
- **Level Look (Phase 7d)**: the default shape and relative size for each level (main idea, first-level branch, deeper node). It is fixed by the approved design and not edited by the user.
- **Map Settings (Phase 7d)**: as in 005. It adds the connector line style: curved, straight or elbow.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user can start a focus session from the «إنجاز» world in 2 taps or fewer.
- **SC-002**: After 25 minutes with the app in the background, the timer is accurate to within 1 second when the user returns.
- **SC-003**: Across 100 repeated completion or sync retries of the same session, the history shows 1 session and the XP total grows once.
- **SC-004**: Sessions completed offline appear on the user's other device within one sync after reconnecting, with no duplicates.
- **SC-005**: Every Focus screen passes the RTL and LTR checks at phone (390 px) and desktop (1440 px) widths, and at 320 px with 200% text, with nothing clipped.
- **SC-006**: With notification permission granted, a session that ends while the app is in the background shows its notification within 5 seconds of the end time on Android, iOS and Windows.
- **SC-007**: For a reference map (1 main idea, 6 first-level branches, 3–8 children each, one detached node), every automatic layout places all nodes with zero overlaps and every child adjacent to its own parent's subtree. This holds in Arabic and English at 390 px and 1440 px (Phase 7d, owner 2026-12-08).
- **SC-008**: In a first-use check, the owner identifies the main idea, the first-level branches and the deeper nodes of a new map from their look alone, with no labels, in under 5 seconds.
- **SC-009**: Switching the line style redraws every parent-child line of a 50-node map in the chosen style within 1 second, and the choice appears on a second device after one sync.
- **SC-010**: Every existing map opened after the update keeps 100% of its nodes, connections, statuses and Task links, and the stored shape values stay in the data.
- **SC-011**: Line-style changes undo and redo correctly in the same editing session, and survive an offline restart.

## Assumptions

- The behavior follows the local prototype's Focus page, except where the owner decides otherwise in clarification.
- The prototype's "between prayers" styling and literal colors are replaced by the «نماء» theme. The page is designed in Claude Design before it is built.
- The planned end time of a running session is kept on the device. If the app is closed and the end passes before it opens again, the session is recorded as completed at its end time when the app opens (see Edge Cases). Reset, skip, choosing another mode or preset, sign-out and account switch discard a running or paused session without recording it.
- Showing Focus on the Home/Today page is out of scope.
- Focus statistics cover all time. Per-day or per-week charts are not in the plan and are out of scope; the Analytics feature will consume Focus data later.
- XP uses the existing shared XP authority and its idempotent award contract, like Tasks and Prayer.
- Sync uses the project's existing versioned, idempotent operations. The server rejects reused operation ids that carry different content.
- Sounds use one short bundled chime. There is no sound picker.
- **Out of scope (owner decision 2026-11-24):** the prototype's session type (work / study / personal).
- **Out of scope (owner decision 2026-11-24):** the prototype's prayer awareness (the current prayer window label, «fit to the next prayer», and recording the prayer window). Focus has no dependency on Prayer.
- The completion notification uses the local-notification capability the constitution already lists. It is the first use of it in the app, so it must be verified on the affected targets.

**Mind Maps (Phase 7d, owner 2026-12-08)**
- The five layouts stay the same: radial, tree, horizontal, vertical and freeform. Phase 7d fixes how the automatic ones branch and adds no new layout.
- The exact shape and relative size of each level are decided in the Claude Design board. The owner's examples (circle, rectangle, a third distinct shape) are guidance, not final.
- The available per-node shapes are the ones the map already offers, plus any the approved design adds.
- **Existing nodes:** nodes still at the old default shape are treated as "follows level" and take their level's look. Nodes with any other saved shape count as user-chosen. The owner can confirm this at the design review.
- **Existing maps' line style:** maps made before Phase 7d get the style that matches today's look as their default. The style for new maps is decided in the design.
- Node color and line color stay as they are and remain independent of shape and line style; the line pattern follows the child idea's kind and the width is fixed at 2.5 (2026-12-11, FR-049). The stored icon is kept in the data but no icon is drawn (2026-12-11).
- Sync, account isolation and conflict behavior follow the existing Mind Maps (005) rules. The new fields live inside the existing JSON payloads (the map's settings and the node's appearance), so no local schema change and no server migration are expected; tasks.md T111 confirms this before anything is built.
- Phase 7d is built in this feature's branch and PR #13 (owner decision, 2026-12-08), after the owner approves the design boards.
