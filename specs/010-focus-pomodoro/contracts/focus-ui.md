# Focus UI and navigation contract

References: [spec](../spec.md) FR-001…007, FR-013, FR-017…023; the prototype's `PomodoroView.tsx`; the «نماء» theme (`AppColors.of(context)`, `lib/app/theme/`) and the shared widgets in `lib/app/widgets/`.

**Approved canvas (2026-11-24).** The owner approved the «التركيز» page of the Claude Design canvas (https://claude.ai/artifact/Bh9u6Ubk4DPduJcj18kdVV, boards `FocusBody`, `FocusComps`, `FocusPill`, `FocusAround`, `FocusOverlay`, `FocusIntro`, `FocusLarge`, `FocusAccess`, `FocusPhones*`, `FocusNotes`, `FocusCopy`). Layout, sizes and visual details follow it, and its copy board (`FocusCopy`) is the source of the ARB strings below where they differ. Four owner-confirmed adjustments to the canvas:
1. The long break of the 50/10 preset is **20** minutes (spec), not the canvas's 30.
2. The load-error text drops the connection hint (sessions load from the device): «تعذّر تحميل جلساتك. حاول مرة أخرى.» / "Could not load your sessions. Try again."
3. While the floating timer shows, the frame reserves a strip at the bottom of the page area (the pill's height plus its inset: 16 px below 600 px, 24 px from 600 px) and the pill sits in it, so the pill never hides a page's last item (Phase 7: a reserved strip in `_PageArea`'s layout rather than padding added to each page).
4. The canvas's light-theme variants are ignored; the app has the one «نماء» theme.

## Route and frame

- **Route.** `kFocusRoute` (`/focus`) stays the «التركيز» tab of «إنجاز» in `app_router.dart`, behind the same authenticated gate as the other tabs (`_GateKind.focus`, `AuthenticatedFocusBuilder`, keys `kFocusRouteLoadingKey` and `kFocusRouteSignedOutKey`). It replaces the «قريبًا» page (FR-001).
- **Destinations.** The Focus tab in `app_frame_destinations.dart` drops `soon: true`; the tab no longer shows the «قريبًا» label.
- **Navigation.** Tabs switch with `go`; nothing stacks; there is no app-bar back arrow; device back returns Home, after closing the topmost sheet first (the task picker).
- **Intro.** The «إنجاز» welcome lists Focus with its line, and the Focus tab gets a card like the other built tabs (`app_intro_content.dart`).
- **Leaving the page never stops the timer.**

## Focus page (`FocusScreen`, `lib/features/focus/presentation/`)

Sections, in the prototype's order (final arrangement from the canvas):

1. **Timer card.**
   - **Mode selector** (segmented: «تركيز» / «استراحة قصيرة» / «استراحة طويلة»). Choosing a mode while a timer runs or is paused stops it like reset (nothing recorded).
   - **Progress ring** with the countdown (`AppCountdownText`) and the mode name; a paused mark when paused.
   - **Linked task** title under the timer when one is linked (one line, ellipsized, direction from the text).
   - **Controls:** −1 min, start / pause / resume (the primary button), +1 min, reset, skip. ±1 is disabled at its limit (research R8); reset is disabled when idle.
   - **Chime toggle** (sound on / muted), remembered on the device.
2. **Presets.** «25/5» and «50/10» chips; «مخصص» shows as selected after a nudge or a saved custom-lengths sheet. Choosing a preset while a timer runs or is paused stops it like reset. Tapping «مخصص» (enabled whenever the presets are) opens the custom-lengths sheet (FR-024, below).
3. **Task link.** A field showing the linked task or «بدون مهمة»; it opens a picker (bottom sheet on phone, dialog on desktop) listing «بدون مهمة» and the open tasks only (AS3.1). An empty state in the picker when there are no open tasks. Changing the link never changes the timer.
   - **Picker rows** (canvas, owner decision 2026-12-02): the title and, under it, a meta line in caption size. The meta is the time («10:00») for a task scheduled today with a time, «اليوم» for today without a time, «غدًا» for tomorrow, and the Tasks day format for any other day; « · افعل أولاً» is added for a task in that quadrant. «بدون مهمة» has no meta line. In the picker, titles wrap (at 200% text too); only the line under the timer stays one line.
4. **Floating timer option.** A switch «عرض المؤقت فوق الصفحات» (default off), remembered on the device (FR-023).
5. **Statistics.** Three totals over all sessions: sessions, focus minutes, Focus XP (FR-018). Latin digits, as everywhere in the app. Hidden while the history loads or has failed (the totals are unknown then).
6. **History.** Completed sessions, newest first (FR-017): each row shows the length («25 دقيقة»), the linked task's stored title (or «بدون مهمة» in the muted color, as the canvas draws it), the local completion day and time from the stored `local_date` and offset («اليوم · 17:50», «أمس · 21:40», «17 نوفمبر · 18:10», with the year for another year), and «+15 نقطة» (or «+0 نقطة» when the day's cap was reached). More rows load as the list scrolls (pages of 50). No edit or delete (FR-012).
7. **Empty state** (no sessions): the Achieve «empty» scene, one sentence and a «ابدأ جلسة تركيز» button that starts focus (FR-017, AS4.1).
8. **History error**: the canvas card «تعذّر تحميل جلساتك» with «حاول مرة أخرى»; the timer keeps working.

States:
- **Loading** (skeleton), **error** (retry), **ready**.
- **Completion feedback** (one-shot, not stored): «اكتملت جلسة التركيز · +15 نقطة», or «اكتملت جلسة التركيز · بلغت حد نقاط التركيز اليوم» when the award is 0. A break's end shows «انتهت الاستراحة».
- **Permission refused**: no message beyond the OS's own; the timer works the same (FR-021).

Layout: one column on phone; on desktop (≥ 1024 px) the timer card and the history sit in two columns, with the readable-width caps of the other «إنجاز» pages. RTL and LTR from ARB strings; 320 px with 200% text and nothing clipped (SC-005).

## Custom-lengths sheet (`FocusCustomLengthsSheet`, FR-024)

Layout and copy follow the approved boards `FocusCustom` (states and behavior notes) and `FocusCustomSheet` (the component), owner-approved 2026-12-07 on the same canvas. The sheet is the task picker's sheet: a bottom sheet on the phone, a 480 px centered dialog from tablet width. Its two open assumptions are adopted: the range error shows at once for 0 or above 180, and for an empty field only when the field loses focus; «مخصص» stays selected after Save even when the values equal a preset.
- Close, Cancel, the scrim and Escape close it with no change and no confirmation; focus starts on the first field, is trapped in the sheet and returns to the «مخصص» chip on close. Order: close → (− field +) per row → Save → Cancel.
- At 320 px with 200% text each row wraps: the value on a full line, − and + side by side at 56 px under it; the title and buttons stay fixed and the body scrolls.
- Semantics: the field's name is «{mode}، {n} دقيقة» with Arabic number agreement (دقيقة واحدة، دقيقتان، 3 دقائق، 11 دقيقة); ± carry the mode name («إنقاص دقيقة · تركيز»); the error is an alert and the field is marked invalid.
- An `AppSheet` with three rows: focus, short break, long break. Each row: the label, a whole-minutes field (digits only, LTR) and −/+ buttons; 1–180; filled with the current lengths.
- An empty value, 0 or more than 180 shows an error line under that row and disables Save.
- While a timer runs or is paused, a note above the buttons says the current timer will stop.
- Save calls `setCustomLengths` and closes; Cancel and the scrim close with no change.
- Keys: `kFocusCustomSheetKey`, `kFocusCustomFocusFieldKey`, `kFocusCustomShortFieldKey`, `kFocusCustomLongFieldKey`, `kFocusCustomSaveKey`, `kFocusCustomCancelKey`.

## Full-screen timer (`FocusFullscreenPage`, FR-025)

Layout and copy follow the approved boards `FocusFullscreenEntry` (the entry button) and `FocusFullscreen` (the page), and the `focusFullscreen*` rows of `FocusCopy`, owner-approved 2026-12-07. The designer's assumptions are adopted: «استئناف» stays (the page's word, not «متابعة»), and the 00:00 moment is shown as the stopped break the page already switches to. The boards' light variants are ignored.

- **Entry** (`FocusFullscreenEntryButton`): 48×48, `surfaceSecondary` with the `border` outline, radius 12, the four-corners icon (`AppIcons.fullscreen`). It sits at the end corner of the ring row inside the timer card (a `PositionedDirectional` in the ring's row: left in Arabic, right in English), clear of the mode chips (which keep the full width the 390 px one-line test needs) and of the ring. It is always enabled, so tapping it never changes the timer. The tooltip and the screen-reader name are «ملء الشاشة». In the keyboard order it comes after the mode chips and before the −1 control; its focus ring is `AppColors.focusRing` (2 px surface, then 2 px accent), as on the page's buttons. Its `FocusNode` belongs to `FocusScreen`, which gives the focus back to it on exit.
- **Route and frame.** The reader's mechanism, not a new route: the page is a layer of `FocusScreen` (like the Adhkar reader), wrapped in `AppFullScreen`, so the frame hides its navigation and the floating timer while it is open. The Focus page stays mounted underneath (offstage, focus excluded, tickers off) so its scroll position and sheets come back. Device back (`BackButtonListener`) closes the layer first. The background is `AppWorldAtmosphere(world: AppWorld.achieve)` over the world's background, since the frame draws no atmosphere in full screen.
- **Ring and countdown.** The page's `AppProgressRing` (same colors; grey when paused), scaled to the largest square the window allows (cap 720). The stroke scales from the page's 12 px at 220 px (10 px minimum). The countdown is `AppCountdownFormat` text (`mm:ss`, `h:mm:ss` from an hour), always LTR with Latin digits and tabular figures, at 0.25 of the ring (0.84 of that from an hour), inside a `FittedBox(scaleDown)` so hours and 200% text shrink instead of overflowing; the mode icon and name sit under the digits. The linked task's title sits under the ring: one line, ellipsized, direction from the text, only when a task is linked (the page's rule: focus mode, running or paused).
- **Layout.** Below 480 px of height (a phone on its side, 844×390) the ring is at the start and the task and controls beside it; otherwise the ring fills the space above the task line and the controls.
- **Controls** (`kFocusFullscreenControlsKey`): the primary `AppButton` (the page's size and look: pause, resume, start when idle; retry when a save failed, as the page's) and the secondary text button «خروج من ملء الشاشة». No reset, skip or mute. They fade (`AnimatedOpacity`, 250 ms) after 5 s without a pointer move, tap or key and return on any of them; while hidden they ignore pointers, so the first tap only brings them back. The ring and countdown never fade. With `MediaQuery.disableAnimations` the duration is zero.
- **Esc hint** (`kFocusFullscreenEscHintKey`): desktop only (Windows, macOS, Linux), a pill at the top centre showing «اضغط Esc للخروج» for 4 s from entry, then fading. Esc exits on any platform.
- **Completion.** The page reads the same Cubit, so at 00:00 it shows the stopped break with «ابدأ» and the page's completion toast (the page keeps its `Scaffold` registered with the messenger, and the layer has its own, so the snack bar shows over the full-screen page).
- **Display.** Entering calls `FocusCubit.enterFullscreen()`, leaving calls `exitFullscreen()` (also when the Cubit closes), both through `FocusDisplayPort` ([focus-application.md](focus-application.md)).
- **Accessibility.** The countdown is one container node with `SemanticsRole.status` and the label «{mode}، {time} متبقية» (`focusFullscreenSemantics`), where `{time}` is the whole minutes remaining («25 دقيقة»), so it changes once a minute like the page's. Flutter 3.41 has no `timer` role; `status` is the nearest. Focus lands on the primary control on entry (`autofocus` inside a `FocusScope`) and on the entry button on exit; the controls stay in the semantics tree while faded.
- **Keys:** `kFocusFullscreenEntryKey`, `kFocusFullscreenPageKey`, `kFocusFullscreenCountdownKey`, `kFocusFullscreenTaskKey`, `kFocusFullscreenControlsKey`, `kFocusFullscreenPrimaryKey`, `kFocusFullscreenExitKey`, `kFocusFullscreenEscHintKey`.
- **Strings:** `focusFullscreenEnter` «ملء الشاشة» / "Full screen"; `focusFullscreenExit` «خروج من ملء الشاشة» / "Exit full screen"; `focusFullscreenEscHint` «اضغط Esc للخروج» / "Press Esc to exit"; `focusFullscreenSemantics` «{mode}، {time} متبقية» / "{mode}, {time} left". The primary control reuses `focusStart`, `focusPause` and `focusResume`.

## Floating timer (`FocusFloatingTimer`)

- Built by composition and passed to the frame as `AppFrameServices.focusOverlay`; the frame places it in `_PageArea`'s stack at the bottom **end** corner of the page area (research R11).
- **Visible** only when the option is on and a focus or break timer is running or paused; **hidden** on `kFocusRoute`, while any `AppFullScreen` is active (the Adhkar reader, the map editor), and when idle.
- Content: the mode icon, the remaining time (ticking while visible), a paused mark. Tap: `go(kFocusRoute)`.
- It sits inside the page area, so it never covers the bottom bar, the rail, the side bar, the world header or the tabs; main actions are pinned at the top of pages.
- Semantics: one button with the copy board's wording, «تركيز · 12:34 متبقية. افتح التركيز» (paused: «تركيز · متوقف مؤقتًا، 12:34 متبقية. افتح التركيز»), not a live region. Phase 7 follows the copy board here: the label carries `mm:ss` instead of the minute-granularity sentence planned earlier.

## Overview Focus card (`OverviewFocusCard`)

Replaces the «قريبًا» card (FR-022):
- **No timer, no session today:** «لا جلسات تركيز اليوم» with the Focus icon.
- **Sessions today:** «3 جلسات · 75 دقيقة اليوم». The Arabic dual uses the plural form («2 جلسات · 50 دقيقة اليوم», quickstart scenario 18).
- **Timer running or paused:** the mode and the remaining time («تركيز · 12:34 متبقية», paused mark when paused), above today's totals.
- The whole card is one tappable surface that opens `kFocusRoute` with `go`.
- Data comes only from `OverviewFocusPort`; the card uses the shared countdown (`AppCountdownBuilder`) for the live time.
- If the Focus source fails, the card shows the «no sessions today» line instead of an error.
- A new account that sees the «خطوتك الأولى» overview (no tasks, habits or maps yet) has no Focus card, as on the canvas.

## Device notification (FR-021)

- Titles: «انتهت جلسة التركيز» / "Focus session finished"; «انتهت الاستراحة» / "Break finished". No body, no actions.
- Tapping it opens the app on `kFocusRoute`.
- Permission is asked the first time a timer starts on the device; nothing is shown in the app if it is refused.

## Keys (for widget and integration tests)

`kFocusScreenKey`, `kFocusModeSelectorKey`, `kFocusModeFocusKey`, `kFocusModeShortBreakKey`, `kFocusModeLongBreakKey`, `kFocusCountdownKey`, `kFocusStartPauseKey`, `kFocusResetKey`, `kFocusSkipKey`, `kFocusMinusMinuteKey`, `kFocusPlusMinuteKey`, `kFocusChimeToggleKey`, `kFocusPreset25Key`, `kFocusPreset50Key`, `kFocusPresetCustomKey`, `kFocusTaskFieldKey`, `kFocusTaskPickerKey`, `kFocusNoTaskOptionKey`, `kFocusFloatingSwitchKey`, `kFocusFullscreenEntryKey` (and the full-screen keys listed under Full-screen timer), `kFocusStatsKey`, `kFocusHistoryListKey`, `kFocusEmptyStateKey`, `kFocusEmptyStartKey`, `kFocusFloatingTimerKey`, and the existing `kOverviewFocusCardKey`.

## Strings (ARB keys, `app_ar.arb` and `app_en.arb`, line-by-line edits)

| Key | Arabic | English |
|---|---|---|
| focusModeFocus | تركيز | Focus |
| focusModeShortBreak | استراحة قصيرة | Short break |
| focusModeLongBreak | استراحة طويلة | Long break |
| focusStart / focusPause / focusResume | ابدأ / إيقاف مؤقت / متابعة | Start / Pause / Resume |
| focusReset / focusSkip | إعادة / تخطٍّ | Reset / Skip |
| focusMinusMinute / focusPlusMinute | إنقاص دقيقة / إضافة دقيقة | One minute less / One minute more |
| focusChimeOn / focusChimeOff | الصوت مفعّل / الصوت مكتوم | Sound on / Sound muted |
| focusPreset25 / focusPreset50 / focusPresetCustom | 25/5 / 50/10 / مخصص | 25/5 / 50/10 / Custom |
| focusTaskLabel / focusNoTask / focusNoOpenTasks | المهمة المرتبطة / بدون مهمة / لا مهام مفتوحة | Linked task / No task / No open tasks |
| focusNoOpenTasksHint | أضف مهمة من «المهام» وستظهر هنا لتربطها بجلسة التركيز. | Add a task in Tasks and it will show up here to link to a focus session. |
| focusTaskPickerTitle / focusClose | اختيار مهمة / إغلاق | Choose a task / Close |
| focusFullscreenEnter / focusFullscreenExit / focusFullscreenEscHint | ملء الشاشة / خروج من ملء الشاشة / اضغط Esc للخروج | Full screen / Exit full screen / Press Esc to exit |
| focusFullscreenSemantics | {mode}، {time} متبقية | {mode}, {time} left |
| focusTaskToday / focusTaskTomorrow | اليوم / غدًا | Today / Tomorrow |
| focusFloatingTimer | عرض المؤقت فوق الصفحات | Show the timer over pages |
| focusStatsLabel | الإجمالي | All time |
| focusStatsSessions / focusStatsMinutes / focusStatsXp | جلسة / دقيقة تركيز / نقطة تركيز | sessions / focus minutes / Focus points |
| focusHistoryTitle | الجلسات المكتملة | Completed sessions |
| focusMinutes (plural) | {n} دقيقة | {n} min |
| focusXpAwarded | +{n} نقطة | +{n} points |
| focusHistoryYesterday, focusHistoryDayPattern, focusHistoryDayYearPattern | أمس, `d MMMM`, `d MMMM y` | Yesterday, `d MMMM`, `d MMMM y` |
| focusLoadingMore | جارٍ تحميل المزيد | Loading more |
| focusEmptyTitle / focusEmptyStart | ستظهر هنا جلسات التركيز التي تكملها. / ابدأ جلسة تركيز | The focus sessions you finish will show up here. / Start a focus session |
| focusHistoryErrorTitle / focusHistoryErrorBody | تعذّر تحميل جلساتك / المؤقت يعمل كالمعتاد. تحقق من الاتصال ثم حاول مرة أخرى. | Could not load your sessions / The timer still works. Check your connection and try again. |
| focusCompleted / focusCompletedCapped | اكتملت جلسة التركيز · +{n} نقطة / اكتملت جلسة التركيز · بلغت حد نقاط التركيز اليوم | Focus session complete · +{n} points / Focus session complete · today's Focus points limit reached |
| focusNotifyFocusEnded / focusNotifyBreakEnded | انتهت جلسة التركيز / انتهت الاستراحة | Focus session finished / Break finished |
| focusSemanticsRemaining (plural) | متبقٍ {n} دقيقة | {n} minutes left |
| focusSemanticsUnderMinute | متبقٍ أقل من دقيقة | Less than a minute left |
| focusAnnounceStarted / Paused / Resumed / ModeChanged | بدأ المؤقت / توقف المؤقت مؤقتًا / استُؤنف المؤقت / الوضع: {mode} | Timer started / Timer paused / Timer resumed / Mode: {mode} |
| focusCustomTitle / focusCustomLead | مدد مخصصة / اختر مدة كل وضع بالدقائق. | Custom lengths / Choose each mode's length in minutes. |
| focusCustomUnit / focusCustomRangeError | دقيقة / أدخل رقمًا من 1 إلى 180 | min / Enter a number from 1 to 180 |
| focusCustomStopNote | سيتوقف المؤقت الحالي عند الحفظ. | The current timer will stop when you save. |
| focusCustomSave / focusCustomCancel | حفظ / إلغاء | Save / Cancel |
| focusCustomMinus / focusCustomPlus | إنقاص دقيقة · {mode} / إضافة دقيقة · {mode} | Subtract one minute · {mode} / Add one minute · {mode} |
| focusCustomFieldSemantics (plural) | {mode}، {n} دقيقة (one: دقيقة واحدة, two: دقيقتان, few: {n} دقائق) | {mode}, {n} minutes (one: 1 minute) |
| focusFloatingTimerHint | يبقى مؤقت صغير ظاهرًا في زاوية الصفحة أثناء الجلسة. | A small timer stays in the page corner during a session. |
| focusFloatingSemantics / focusFloatingSemanticsPaused | {mode} · {time} متبقية. افتح التركيز / {mode} · متوقف مؤقتًا، {time} متبقية. افتح التركيز | {mode} · {time} left. Open Focus / {mode} · paused, {time} left. Open Focus |
| overviewFocus | التركيز | Focus |
| overviewFocusNone / overviewFocusToday (two plurals) / overviewFocusLive / overviewFocusPaused | لا جلسات تركيز اليوم / {sessions} جلسات · {minutes} دقيقة اليوم / {mode} · {time} متبقية / {mode} · متوقف مؤقتًا · {time} | No focus sessions today / {sessions} sessions · {minutes} minutes today / {mode} · {time} left / {mode} · paused · {time} |
| overviewFocusSemantics / overviewFocusSemanticsLive | التركيز: {summary}. فتح التركيز / التركيز: {live}، {summary}. فتح التركيز | Focus: {summary}. Open Focus / Focus: {live}, {summary}. Open Focus |
| introAchieveLineFocus, introFocusLead, introFocusPoint1…3 | (from the canvas) | (from the canvas) |

The exact wording is confirmed with the canvas; plurals use ICU `plural` in both files. **Removed:** `soonFocusTitle` and `soonFocusBody` (replaced page), and the overview's `soon` getter in `OverviewStrings` (its ARB key `dashboardComingSoon` stays: other pages use it).

## Accessibility and layout

- **Screen readers** (FR-020): the countdown's value changes per minute and is not a live region; one announcement per state change (started, paused, resumed, mode changed, completed). Every control has a label; the ring is decorative.
- **Keyboard:** every control is reachable in reading order; Space and Enter activate the focused control; the task picker closes with Escape.
- **Digits:** Latin digits in both languages (owner decision 2026-11-18, `app_digits.dart`); the countdown stays left-to-right inside RTL text (`mm:ss` never mirrors). From 60 minutes the countdown shows `h:mm:ss` (`1:15:30`, `3:00:00`), not the canvas's `180:00` (owner decision 2026-12-02).
- **Widths:** 320, 390, 768, 1024 and 1440 px; text scale 100–200%; nothing clipped (SC-005).

## Mind Maps structure and look (Phase 7d, FR-026…FR-044)

**Approved boards (2026-12-08).** The owner approved the Claude Design boards in conversation on 2026-12-08: `MapLevelLooks`, `MapShapePicker`, `MapLineStyle`, `MapArrangements` and `MapStructCopy` (local copies in `docs/explainers/claude-design/mindmaps-design/structure/`, not tracked). No widget is built from anything else (FR-044). Colors come from `AppColors`, never from the boards' literals.

**Changed 2026-12-09 (owner).** The shape follows the node's KIND, not its level, and there is no per-node shape picker. The level still decides size, title size, fill strength and border width. The table below gives the level numbers; the shape column there is superseded by the kind table that follows it. Stored `appearance.shape` and `shapeFollowsLevel` values stay in the data (no migration) but the canvas and layout ignore them.

**Idea colors (owner, 2026-12-09).** Six distinct colors, in this order: blue `0xFF4DA3FF`, purple `0xFFA57BFF`, red `0xFFFF5C5C`, orange `0xFFFF9F43`, yellow `0xFFFFD43B`, green `0xFF3DDC84`. Saved values are never rewritten; the old ten positions now draw as blue, purple, yellow, orange, green, blue, red, green, purple, orange (the default emerald and the old slate connection color draw as blue).

**Level looks** (size grows with the title, then the title ellipsizes at the line limit):

| Level | Shape | Size (min → max width) | Title | Fill and border |
|---|---|---|---|---|
| 0, central idea | circle | diameter 148 → 214 px | 20 / 700, max 3 lines | full accent fill, on-accent text; no status, no link |
| 1 | rectangle, radius 4 | min height 48, width 96 → 180 | 15 / 700, max 2 lines | 14% of the idea color, 2 px border in the idea color |
| 2 and deeper | pill | min height 36, width 72 → 150 | 13 / 600, max 2 lines | 7% fill, 1.5 px border; touch target expanded transparently to 48 px |

The central circle grows to keep text readable (148 → 214 px), then ellipsizes. Every other kind uses its level's box limits.

**Shape by kind (2026-12-09, fixed, no picker):**

| Kind | Shape |
|---|---|
| central | circle, full accent fill |
| mainIdea | sharp rectangle, radius 4 |
| branch | pill |
| task | rounded rectangle, radius 12 (token `kindRoundedRadius`), keeps the status circle |
| note | rounded rectangle with a dashed border (tokens `noteDashLength`, `noteDashGap`) |

**Line shape (per map):** منحنية (curved, today's look and the default), مستقيمة (straight), زوايا (elbow). One choice restyles every parent line of the map at once.

**Strings (ARB keys, line-by-line edits)**

| Key | Arabic | English |
|---|---|---|
| mapLineShape | شكل الخطوط | Line shape |
| mapLineShapeCurved | منحنية | Curved |
| mapLineShapeStraight | مستقيمة | Straight |
| mapLineShapeElbow | زوايا | Elbow |
| mapLineShapeHint | يتغير شكل كل خطوط الخريطة | Changes every line in this map |

**Arrangement spacing rules (verbatim from `MapArrangements`).**
- **Tree:** rows 56 edge-to-edge, siblings 14, between the central idea's branches 36; a parent is centered between the centers of its first and last child; children are ordered from the right in Arabic; the detached idea sits 90 below the tree at the last end.
- **Horizontal:** the center in the middle; the first level 70 from its edge; columns 46 edge-to-edge; a column's width is its widest idea; main ideas split across two sides, balancing (1 + descendants) counts; the first group goes on the LEFT in Arabic and on the RIGHT in English; siblings 10 vertical; between main branches 22.
- **Vertical:** an indented tree, parent above children; 44 px indent per level from the line start; rows 10; 18 above each main idea; 26 under the central idea; the line leaves from a column 22 inside the parent's edge (30 from the central idea's center) to the child's edge.
- **Radial:** each main idea gets a sector proportional to its leaf count (minimum 1.5); its descendants stay inside the sector with a 4% margin on each side; radii 210 / 360 / 500 for levels 1 / 2 / 3, with the horizontal axis 1.5 times longer; the layout grows in 5% steps until nothing overlaps, with a margin of 8; the detached idea sits outside the circle, below the last end.
- **Overlap check (all four):** no two ideas overlap, and no point of a parent line lies inside an idea that is not its endpoint.

**Assumptions**
1. The square shape is added by this design; it is stored as a new last value of the shape enum, so saved maps stay valid.
2. «رأسي» (vertical) is an indented tree, not a column of centered rows.
3. The line shape applies to parent lines only; side links keep their own look.
4. Storage: the map's `lineStyle` and the node's `shapeFollowsLevel` are new JSON keys (no schema, migration or pgTAP change). A node saved without the new key whose shape is the old default (`roundedRectangle`) follows its level; any other saved shape counts as chosen.
