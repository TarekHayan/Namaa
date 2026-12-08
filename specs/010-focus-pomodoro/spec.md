# Feature Specification: Focus (Pomodoro) in «إنجاز»

**Feature Branch**: `namaa/ui-worlds-foundation` (owner decision 2026-11-24: Focus is built on top of the UI-worlds work so the whole «إنجاز» world closes together)

**Created**: 2026-11-24

**Status**: Draft

**Input**: User description: "Focus (Pomodoro) for the «إنجاز» (Achieve) world — spec 010. The «التركيز» tab in Achieve currently opens a "coming soon" page; this feature builds it. From namaa_plan.md section 12: Pomodoro is a focus feature that provides focus sessions, break sessions, a history of completed sessions, focus statistics, an optional association with a Task (a session can exist without a Task), and XP integration. It follows the project constitution (local-first, per-account sync, idempotent XP, Arabic RTL first). Screens are designed in Claude Design before implementation; no features beyond the plan."

**Behavioral reference**: the local prototype's Focus page (`prototype/src/views/PomodoroView.tsx`), which the constitution names as the behavioral source of truth, read together with `namaa_plan.md` section 12.

## Clarifications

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

### Key Entities

- **Focus session (completed)**: one finished focus period of one account. It has:
  - its length in minutes;
  - an optional linked task id and the task title at completion;
  - the local completion date and time;
  - the XP it awarded (after the daily cap).

  It is owned by the Focus domain, synced per account, and read-only once recorded.
- **Focus timer state (device)**: the current mode, the lengths, the selected preset, the planned end time or the remaining time while paused, the selected task, the mute choice and the floating-timer choice. It stays on the device only, and is not account data.
- **XP award (Focus)**: the shared XP authority's one-time award for one completed session.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user can start a focus session from the «إنجاز» world in 2 taps or fewer.
- **SC-002**: After 25 minutes with the app in the background, the timer is accurate to within 1 second when the user returns.
- **SC-003**: Across 100 repeated completion or sync retries of the same session, the history shows 1 session and the XP total grows once.
- **SC-004**: Sessions completed offline appear on the user's other device within one sync after reconnecting, with no duplicates.
- **SC-005**: Every Focus screen passes the RTL and LTR checks at phone (390 px) and desktop (1440 px) widths, and at 320 px with 200% text, with nothing clipped.
- **SC-006**: With notification permission granted, a session that ends while the app is in the background shows its notification within 5 seconds of the end time on Android, iOS and Windows.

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
