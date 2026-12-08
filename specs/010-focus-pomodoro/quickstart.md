# Quickstart: validating Focus (Pomodoro)

This guide is for after implementation. The commands assume the file names planned in [plan.md](plan.md), and they only become runnable once tasks.md is implemented. Record every result, with its command, target, date and run URL, in `verification.md`. Never record a pass that was not observed.

## Prerequisites

- The owner approved the new packages (research D1) and they are in `pubspec.yaml`; otherwise the notification and chime steps are skipped and marked "blocked on D1".
- Docker Desktop running, then `supabase start -x mailpit`. `supabase db reset` applies 0001…0018 **on the local stack only**. Pushing 0018 to staging needs the owner's approval first; production is never touched.
- `python .github/scripts/pub-get-with-retry.py` (or `flutter pub get`). After the v12 schema change, regenerate Drift code with `dart run build_runner build --delete-conflicting-outputs`.
- On Windows, kill any stuck `namma_project.exe` before an integration run.

## Fast local gate (before every push)

```bash
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
supabase test db
python -m unittest discover -s .github/scripts/tests -p "test_*.py"
```

What each step must show:
- **`flutter test`**:
  - the domain: `FocusTimer` transitions with a fake clock (start, pause, resume, nudge limits, reset, skip, mode and preset changes, completion at the planned end, break completion), the XP vectors (1 → 5, 25 → 15, 50 → 30, 180 → 108) and the cap (eight 25-minute sessions → 120, the ninth → 0, a partial award);
  - the commands and the service: `CompleteFocusSession` exactly once under 100 repeated calls; restore of running, paused and due states; the owner guard; the permission asked once; the alert scheduled, rescheduled and cancelled per the data-model table (fake `FocusAlertPort`); the chime only for live, unmuted completions (fake `FocusChimePort`);
  - the data: the completion unit of work (session + award + outbox + timer state in one transaction, and the rollback), the repository totals and pages, the preference store's invalid-value handling, the dispatcher settlement and the inbound reader;
  - the migration: v1…v11 → v12 with historical fixtures, fresh v12, restart and failure recovery (`test/unit/core/data/local/focus_migration_test.dart`);
  - the widgets: the Focus page, the floating timer and the overview card in Arabic and English, at 320, 390, 1024 and 1440 px, at 100% and 200% text;
  - the architecture: `focus_boundaries_test.dart` and the updated `achieve_overview_boundaries_test.dart`; `client_secret_scan_test.dart` still green.
- **`supabase test db`**: every proof in [contracts/focus-sync.md](contracts/focus-sync.md) (the four `focus_*_test.sql` files), and every earlier test unchanged.

## Scenarios to validate

| # | Scenario | Expected result | Spec |
|---|---|---|---|
| 1 | From the «إنجاز» overview, open «التركيز» and tap Start | A 25:00 focus countdown is running after 2 taps | SC-001, US1 AS1 |
| 2 | Start 25/5 with a fake clock; advance 25 min | One session of 25 min with +15 XP; the timer is on a 5:00 short break, idle; the chime played once | US1 AS3, FR-008 |
| 3 | Pause at 20:00 for 3 min, then resume | It resumes from 20:00; the planned end moved 3 min | US1 AS2 |
| 4 | Complete a session, then restart the app 10 times and replay its sync 100 times | One history row; the Focus XP total grew once | SC-003, US1 AS4 |
| 5 | Choose 50/10; then +1 on a running focus at 40:00 | 50 / 10 / 20; then 41:00 remaining, length 51, preset «مخصص»; completing records 51 min and 31 XP | US2 AS1–AS2, FR-004 |
| 6 | −1 at 1:30 remaining; +1 at a length of 180 | Both buttons are disabled; nothing changes | FR-004, research R8 |
| 7 | Reset a running focus; skip a focus; skip a break; let a break finish | Nothing recorded; reset returns to the full length; skip goes to short break or focus; a finished break moves to focus | US2 AS3–AS5 |
| 8 | Link an open task, complete; then complete one with no task | The first row shows the task title, the second none; the task is unchanged and has no new XP | US3 AS1–AS2, AS4 |
| 9 | Link a task, then complete and delete the task | The session keeps the title; the picker never lists completed tasks | US3 AS1, AS3 |
| 10 | No sessions; then several | Empty state with a start button; then newest first, with totals equal to the count, the minutes and the XP | US4 AS1–AS2 |
| 11 | Complete nine 25-minute sessions on one day; one more after midnight | 8 × 15 = 120, the ninth +0 and still listed; the next day starts again | FR-010 cap |
| 12 | Start a 25-minute focus, background the app (or lock the phone) for 25 min, return | The timer is correct within 1 s; the session is recorded at its planned end; no second record | SC-002, FR-005 |
| 13 | Start a focus, close the app, reopen after its end | The session is recorded once at its planned end; the timer is on a short break, idle; no chime | Edge Cases, research R4 |
| 14 | Start a focus, sign out (or switch account) | The timer stops; nothing is recorded; the notification is cancelled; the other account sees no state | Edge Cases |
| 15 | Device A offline completes 2 sessions; reconnect; open device B | B shows the same 2 sessions and XP after one sync, no duplicates | SC-004, US4 AS3 |
| 16 | A and B both offline earn 90 XP each on the same day; reconnect both | The day totals 120 on both; the later-synced sessions show the server's lower amounts | FR-010, research R5 (D3) |
| 17 | Turn the floating timer on, start a focus, visit Tasks, Prayer, Home, the Adhkar reader, the map editor and Focus | Visible on Tasks, Prayer and Home; hidden in the reader, the editor and on Focus; never over the bars; tapping it opens Focus | FR-023 |
| 18 | The overview card: idle with no session; after two sessions; with a running timer | «لا جلسات تركيز اليوم»; «2 جلسات · 50 دقيقة اليوم»; the mode and the live remaining time; a tap opens Focus | FR-022 |
| 19 | Mute, then complete a session; restart | No chime; the mute choice is kept | FR-007 |
| 20 | Every Focus screen in Arabic and English at 390 and 1440 px, and at 320 px with 200% text | Nothing clipped; RTL and LTR correct; `mm:ss` not mirrored | SC-005, FR-019 |
| 21 | TalkBack or Narrator on the running timer for 2 minutes | No per-second speech; the state changes are announced once | FR-020 |
| 22 | Notification permission granted: start a 1-minute focus, background the app until the end (Android emulator, iPhone, Windows) | The notification «انتهت جلسة التركيز» shows within 5 s of the end | SC-006, FR-021 |
| 23 | Notification permission refused | The timer and recording work the same; no in-app error | FR-021 |
| 24 | Pause, reset or skip a running timer before its end | No notification arrives | FR-021 |
| 25 | Tap «مخصص», set 90 / 15 / 30 and save; then start focus | The countdown starts at 1:30:00 (h:mm:ss from an hour up); after skip the short break is 15:00; the preset shows «مخصص»; an entry of 0 or 181 disables Save | FR-024 |
| 26 | Windows: with a focus running, tap «ملء الشاشة»; wait 5 s; move the mouse; pause and resume; press Esc | The app window itself goes full screen with the ring and countdown filling it, the hint «اضغط Esc للخروج» shows then fades; the controls fade after 5 s and return on the mouse move; pause and resume work; Esc restores the window and the Focus page with the timer running and the entry button focused | FR-025 |
| 27 | Phone: with a focus running, tap «ملء الشاشة»; rotate; leave it past the end; exit with the button and with device back | The system bars are hidden and the screen stays awake; the page follows the rotation (ring beside the controls on its side); at 00:00 it stays in full screen on the stopped break with «ابدأ»; both exits restore the bars and the normal screen timeout | FR-025 |

## Device integration (planned files)

```bash
flutter test integration_test/focus_flow_test.dart -d windows
flutter test integration_test/focus_offline_sync_test.dart -d windows
flutter test integration_test/focus_localized_route_test.dart -d windows
```

- These files join the Android `tasks` suite (`run-android-integration.sh`), the iOS `tasks` group (`run-ios-integration-group.sh`) and the Windows, macOS and Linux lists in `foundation-ci.yml`; the workflow's `paths` gain `specs/010-focus-pomodoro/**`.
- `focus_flow_test.dart` drives the timer through the real service with an injected clock (scenarios 2–7, 13, 17, 18, 25, and 26 with a recording display, so CI never takes its window full screen).
- `focus_offline_sync_test.dart` uses the local Supabase stack, two devices of one owner simulated by two local databases, run-tagged session and operation IDs and random past days (scenarios 4, 15, 16).
- `focus_localized_route_test.dart` covers the route, the gate, the overview card and RTL/LTR (scenarios 1, 20).
- The full gate on the final head must pass ("Foundation and feature five-target gate"), and its run URL and SHA go into `verification.md`.

## Notification checks per target (SC-006)

The notification cannot be observed reliably by CI. Evidence per target:
- **Android emulator** (agent): after scenario 22, `adb shell dumpsys notification --noredact` lists the Focus notification with its post time; record it with the end instant. Exact timing depends on D2.
- **iPhone and Windows** (owner): scenario 22 on the owner's devices; the owner reports the result.
- **macOS**: checked on the hosted macOS runner only for scheduling without error; display is not claimed.
- **Linux**: only the in-process notification while the app runs unfocused; nothing is claimed for a closed app.

## Human checks (the product owner reports these)

- The approved Claude Design canvas matches the built Focus page, floating timer and overview card.
- On iPhone and Windows: a full focus and break cycle by touch and keyboard; the chime; the notification while away; the floating timer over other worlds.
- The full-screen timer (scenarios 26 and 27): the real window going full screen and back on Windows, and the wake lock, immersive bars and rotation on the phone. Widget tests use a fake display, so these are not proven by CI.
- The owner's answers to D1–D5 are recorded in `research.md` before the affected tasks start.
