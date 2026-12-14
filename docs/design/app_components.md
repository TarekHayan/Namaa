# Namaa UI components

Shared presentation code lives in `lib/app/theme/` and `lib/app/widgets/`.
Feature logic and localization stay with each feature; callers pass translated
labels and messages into the components.
The architecture check classifies these shared theme and widget files, plus
generated localization resources under `lib/app/l10n/generated/`, as
presentation resources. Feature views may import them; app composition,
navigation wiring, and data adapters remain outside feature presentation.

## The rule

Anything generic goes in `lib/app/widgets/` (or `lib/app/theme/` for tokens
and helpers), with an `App` prefix, and every feature uses it. A feature keeps
only what is specific to it, such as a reader's page layout or how a dhikr is
drawn. Shared components:

- take their colors, radii, shadows and type from the theme tokens, never from
  feature code, so a redesign changes them in one place;
- take every visible text from the caller (translated), and hold no strings;
- carry a short doc comment saying what they are and when to use them;
- have a widget test in `test/widget/app/widgets/`, run in both text
  directions (the app has one theme with fixed colors, so there is no light
  and dark pass).

Before writing a card, pill, sheet, toast, menu, button or empty state in a
feature, check the lists below. Other features still use their own older
widgets; they move to these components when they are redesigned.

## Tokens: one place for every value

Every design value is defined once in `lib/app/theme/` and used by name. A
widget never writes a hex color, `Colors.*`, a literal radius, font size,
duration or a Material/Lucide glyph.

| File | Holds |
|---|---|
| `namaa_theme.dart` | `NamaaTheme`: the one active theme as a constant object (the default is «نماء»). For every world it holds the page base (page, three surfaces, borders, texts) and the accent family; plus the semantic colors, the elevations, the ten map node colors, the four priority colors with their tints and edges (`app_priority_palette.dart`) and the atmosphere (symbols, strengths, reach). A second theme is one more object of this class. See `docs/design/colors.md`. |
| `app_colors.dart` | `AppColors`: the active theme's tokens for one world. Read with `AppColors.of(context)` (`AppColors.inWorld(context, world)` for another world's accent, `AppColors.home` outside any world). It travels in `ThemeData` as an extension and glides between worlds. `colors.clear` is the page color that lets the atmosphere show through. |
| `app_world.dart` | `AppWorld` (home, achieve, serenity, balance, wellbeing) and the shape of an accent family (`AppWorldPalette`). |
| `app_atmosphere.dart` | `AppAtmosphereMetrics`: the sizes of the atmosphere (symbol cells, glow reach, the header scene). |
| `app_world_theme.dart` | `AppWorldTheme(world:)`: wraps a world's pages once, at the shell, so every widget below takes the world's base and accent. Changing the world glides the base over `AppMotion.worldBase` (300 ms, not with reduced motion). `AppWorldTheme.of(context)` gives the world. |
| `app_typography.dart` | The type scale as `AppTextRole`: display 32/40, title 24/32, heading 20/28, body and bodyStrong 16/24, label and labelStrong 14/20, caption and captionStrong 12/16. Use `AppTypography.role(role, color)`. |
| `app_shape.dart` | `AppRadii` (sm 8, md 12, lg 16, xl 24, full), `AppSpacing` (4 px steps), `AppSizes` (touch target 48, buttons 48/52/58, icons 16/20/24/28, tiles, nav pill, tab indicator, fields, completion mark and step box, tags, menus, the matrix (the tile, icon tiles 40/44/32, the add button, the row card, the axis tracks, the glow), dashed and drop outlines, outline widths, the habit row and its counter ring, `+1` button and day toggles, the history strip's cell and legend swatch). |
| `app_layout.dart` | Breakpoints: bottom bar below 600, rail 600 to 1099, side bar from 1100; widths (side bar 280, rail 72, side panel 440, form sheet dialog 560); world header 56 and tabs 48; page padding 20/24/40. |
| `app_motion.dart` | Each world's motion (`AppMotion.of(world)`: Achieve crisp 160 ms, Serenity soft 320 ms, Balance precise 200 ms, Wellbeing springy 240 ms, Home 200 ms) and shared timings (world base 300 ms, the scene's entrance 0/160/420 ms, the celebration 300/900 ms, cover fade, stagger, undo toast 5 s, swipe 112 px, drag long-press 500 ms and tilt -1.5 degrees). The matrix tab's motion (Claude Design, 2026-12-14) is all `AppMotion.matrix*`: entrance (axis lines 160 ms, parts 180 ms x a speed factor of 0.9 / 1 / 1.06 / 1.12, delay 60 + 40 x index), a tile becoming its page (280 ms, back 220 ms, flights in `task_matrix_flight.dart` and `task_matrix_open.dart`), the drag states (160 ms), a dropped, cancelled or moved row flying to its place (160 ms) with a 320 ms ring on the part, counts rolling (200 ms), a finished row folding (200 ms after the completion moment), and the reward ring and quiet line of a part just emptied (560 ms, 900 ms for «do first»; 2400 ms). The Habits tab's motion (Direction A, step 2) is all `AppMotion.habit*` alongside shared `standard` / `accelerate` curves and `itemEntrance` / `tabSlide` / `matrixHover`: tab entrance once per visit (300 ms Today bar, 160 ms + 36 ms stagger capped at 4 cards), check-in (600 ms chain: 160 ms fill, 140 ms check at +40 ms, 200 ms streak roll at +220 ms, 240 ms bar at +360 ms), `+1` counter sweep (160 ms ring + 120 ms count roll; reaching target +140 ms delay for 740 ms total), milestone ring & scale (900 ms at 7/30/100), full-day face settle (480 ms at +420 ms), silent undo (`100/140/160 ms`), sheet open (200 ms + phone summary ring/title flight), 5-week calendar stagger (`90 ms` per cell at `7 ms`), weekday/stepper press (`80/120/140 ms`), field failure flash (`240 ms`), and press compression (`0.995` card / `0.98` button / `0.94` toggle). Mind Maps v2 motion (`AppMotion.map*`): library card grow (240 ms, opacity 0.4->1, radius 24->0), map open once level-by-level (central 190 ms, ideas 190 ms staggered 105*min(level,4)+9*(ord%6), lines 260 ms, <= 655 ms total), add idea (line 240 ms, card 260 ms at +120 ms, slide 340 ms), add note (220 ms, -14 px, 1.08->1), delete subtree (fold 200 ms -> 0.6, close gap 260 ms; undo restore 300 ms), task check mark (240 ms) + ring/counter (320 ms) + one-time green branch halo (600 ms, 6->14 px, 0->0.28->0), drag (lift 1.04, settle/refused return 240 ms), arrangement glide (420 ms), spacing slider glide (140 ms), selection/tools/panel open (160 ms, 8 px rise; close 120 ms fade on `accelerate`), fit (320 ms) / zoom (200 ms), hover/press (120 ms), and quiet sync position glide with 100 ms reduced fades. `AppMotion.reduced(context)` skips motion. |
| `app_icons.dart` | `AppIcons`: every icon by role (Lucide, 2 px stroke). `AppIcons.world(world)` gives a world's icon. Directional icons mirror in RTL. |
| `app_map_tokens.dart` | The mind map canvas and editor chrome: `AppMapColors` (the six idea colors' stored identities, and how earlier/legacy colors resolve to the theme's `mapNodes`), `AppMapKindMetrics`, and `AppMapSizes` (the five kind specs, central ring, counters, note tail, rings, line widths, manual and fit zoom bounds, floating top bar, tools capsule, zoom corner controls, 300 px arrange panel, 320 px idea popover, 400 px quick-add, spacing 70%..160% slider, 4/2/1 library columns, 160/96 thumbnail scale cap and 236 px new-map menu). |

`AppTheme` maps these tokens onto Material's themes; `AppLayout.isWide`
(720 px) still decides sheet versus dialog. `AppTypography.fixed(...)` is
legacy: older feature screens still use it and move to roles when redesigned.

## Reusable controls

- `AppButton` has primary, secondary, outline, text, and danger variants; small,
  medium, and large sizes; optional icon, loading state, and full-width layout.
  Use it for feature actions unless the prototype calls for a distinct control.
  `look: AppButtonLook.refined` is the approved design (the world's accent
  fill, quiet buttons on the secondary surface, 48/52/58 px heights, wrapping
  labels, an optional `trailingIcon`). `classic` is the default and is what
  the older screens use; it goes away with the last of them. `tuning: AppButtonTuning(...)` is
  for a one-off radius, height, padding, font size, weight or line height; every use is an
  exception to the system.
- `AppSelectField` is the shared read-only selector button (56 px min height, 14 px corners, `borderStrong` border, `surfaceSecondary` fill, leading icon, single-line ellipsized value/placeholder, and directional trailing chevron); popup menus inherit `AppMenuDesign` through the app theme.
- `AppStatusView.loading`, `.error`, and `.success` render consistent feedback.
  Error and success views can expose an action. Callers supply localized text.
- Buttons inherit animated hover/focus feedback from `AppTheme`; `AppButton`
  keeps the same behavior for its intent variants. Use `AppHoverSurface` for
  interactive cards that need a hover edge in the world's accent and
  elevation 2. Its decoration must not change the card's bounds, so nearby content
  stays still. A touch does not activate hover; disabled actions stay quiet.

## Shared components

| Component | Use it for |
| --- | --- |
| `AppCard` | Any boxed block. Tones: surface, secondary, accent, warning, error; optional elevation 1; `dropTarget` shows it as the place a dragged item would land (soft accent fill, dashed accent outline). |
| `HabitCard`, `HabitTodayCard`, `HabitRingMark`, `HabitStreakBadge` | Feature cards in `lib/features/habits/presentation/widgets/` built from the shared `AppColors` (including `streak`, `streakSoft`, `streakBorder`, `habitDoneSurface`, `habitDoneBorder`, `accentBorderStrong`, `habitSelectedSurface`, `habitHoverSurface`), `AppRadii.habitCard` (22 px), `AppSizes.habit*`, and `AppMotion.habit*` tokens: due cards have a 56 px `HabitRingMark`, status line, 4-tier `HabitStreakBadge`, and 52 px full-width action button; not-due cards are flat and quiet without a button. Today and Achieve overview keep using `HabitRow`. |
| `AppIconBadge` | A round icon: an empty, finished or error mark, or a leading list icon. |
| `AppPill` | A small rounded label (a count, a tag, a "deleted" mark, a notice chip), with an optional icon. Tones: accent, neutral, filled, error, warning; `iconColor` and `radius` for a chip whose label wraps. |
| `AppFilterChip` | One selectable choice in a multi-select group. |
| `AppChipButton` | A filter pill (36 px in a 48 px tap area) for a row of filters: soft accent fill and outline when selected, an optional count badge, a `leading` mark (an icon), a caret for a chip that opens a menu or a × for a chip that holds a choice, `dropTarget` (soft fill and dashed outline while a dragged item hovers it), and the world's focus ring. Tasks' filters use it. |
| `AppDashedBorder`, `AppDragGap` | A dashed rounded outline painted over its child (never resizes it or takes a tap), and the dashed gap a dragged row leaves behind. The drop-target looks of `AppCard` and `AppChipButton` use it. |
| `AppChoiceChip` | One choice of a single-select group (a 56 x 48 px pill, the selected one soft accent with an accent outline); `showCheckmark` draws a leading check when selected, `radioGroup` adds mutually exclusive radio semantics, `textDirection` overrides label direction, `compact` uses 14 px label typography (700/600 weight) with a 6 px check gap, `outlined` uses a transparent unselected fill with `borderStrong` and `accentText` selected text, and a null callback disables and dims it; the rak'ah choices of Qiyam and Focus presets. |
| `AppSwitchTile` | A label, optional `subtitle`, and an on/off switch in the theme's colors (at least 48 px tall, or 56 px with `subtitle` using 16 px semibold title and caption `textSecondary` hint). |
| `AppTimeField` | A 24-hour time the user never types: the whole field is a read-only tap target (a tap, Enter or Space) that opens the Material clock dial, dial only with no keyboard entry, and shows the choice as `HH:mm` in the active locale's digits (`DateFormat.Hm`, so Arabic shows Arabic-Indic digits like the rest of the app), always left to right. The caller passes the `value`, `onPicked`, the translated name, hint and placeholder, and an optional `validator`: a message refuses the pick, which is then not passed on and shows under the field. `AppTimeWindow` (start, end, may cross midnight) gives the caller `contains`, `offsetOf` and `shifted` to build that validator. |
| `AppSegmentedControl` | The page-level tab switch (a tray of equal choices, or vertical via `direction`); sheets use it too for status, priority, size and line style; nullable `onChanged` disables all segments, `semanticLabel` / `radioGroup` expose a labelled radio group, and `compact` switches to 14 px labels (700 selected / 600 unselected) at 1.3 line height, `accentText` when selected, `AppRadii.md` corners, and `cardShadow`. |
| `AppNewButton` | The full-width «جديد» button pinned under a world's tabs (a plus tile and an accent label on a bordered surface). Habits' «عادة جديدة» and the maps' «خريطة جديدة» use it. |
| `AppNumberStepper` | A whole number set with a − and a + button or typed in the editable box between them (`min`, `max`, `step`, unit label, spoken names, `error` outline); the caller owns the controller. `firstValue` lets the box be empty (shows `emptyHint`, + starts at `firstValue`), `clearLabel` adds a × that empties it. From the large text scale the buttons go under the box. Focus' custom lengths and the task's estimated duration use it. |
| `AppSearchField` | A search field pinned above a list: search icon, hint, a clear button once something is typed, the world's focus outline. |
| `AppSwatchPicker`, `AppSwatch` | A wrapping row of round color choices with a 48 px tap area, a ring on the chosen one and a spoken name for each; the mind maps' idea and map colors. |
| `AppInkSurface` | The base of a tappable rounded row, tab or tile. |
| `AppActionTile` | A bordered tappable row with an icon, a label and a chevron. |
| `AppBackLink` | The text link that goes back one level inside a page (there is no app-bar back arrow). |
| `AppSurfaceIconButton` | A square or round icon button (or custom `face` widget, e.g. `±1`) on a bordered surface (`borderColor` overrides the hairline); `raised` puts it on the page surface with elevation 1. |
| `AppMenuButton` | The three-dot overflow menu with the shared menu design; an `AppMenuEntry` can carry a `key`. |
| `AppProgressRing`, `AppLinearProgress` | Circular and thin linear progress from the progress tokens; the ring takes an optional `fill` for a quieter arc (a counter that is not due). |
| `AppCountdownText`, `AppCountdownBuilder` | Live (`.running`) or paused (`.still`) countdown builder and single-line `mm:ss` / `h:mm:ss` display in tabular Latin digits (`TextDirection.ltr`); schedules exact next-second ticks only while visible via `TickerMode` and exposes a single non-live semantic label. |
| `AppCheckMark` | The round completion circle of a list row in its 52 px tap area: it fills with the world's accent in the world's motion, a second tap undoes it, `emphasized` outlines it in the accent, `accent` gives the ring and the fill another color (the matrix rows take their priority's), `quiet` mutes a settled row, `glow` is the halo of a row just checked. Task rows and habit rows use it. |
| `AppListHeading` | A list's title line with an optional `note` (the syncing note) and a thin progress meter (`meter`, `meterLabel`) on the other side. Tasks' heading and Habits' summary use it. |
| `AppInlineNote` | A line of warning or error text with an icon (limits, field errors). |
| `AppSyncingNote` | «جارٍ المزامنة…»: the small live-region note a page shows only once a sync has lasted `AppMotion.syncNoteDelay`; it sits in `AppListHeading`'s `note`. |
| `AppBanner` | A tinted notice with an icon, a message and an optional action button. Tones: warning, accent (an informative state). |
| `AppConflictsPage`, `AppConflictEntryCard`, `AppConflictVersionCard`, `appConflictStamp` | The read-only "Sync differences" page: back link, title, one card per entry with the active and the saved version (stacked on a phone, side by side when wide), the footer; Adhkar and Qiyam compose it with their own version content. |
| `AppEmptyState` | A centered empty state: badge (or scaled `illustration`), title, optional `bodyMaxWidth`-constrained body, action, with configurable `padding` and `spacing`. |
| `AppEmptyCard` | An empty list in a card: `AppEmptyState` inside a card, with `motif` for the first-use state (the world's atmosphere behind it, a primary action) and without it for the quiet state of an empty filter. `illustration` replaces the icon badge with a scene (Tasks shows the Achieve «empty» scene). Tasks, Habits and Mind Maps use it. |
| `AppListSkeleton` | Skeleton rows in the shape of a list row (round mark, two lines; `showTag` adds a third bar, `showTrailing` a button-sized block) while a list loads; the caller passes what a screen reader hears. |
| `AppToast` | A short toast. Capture with `AppToast.of(context)` before an `await`. Plain it stays 2 s; pass `actionLabel` and `onAction` (an undo) with `duration: AppMotion.undoToast`, and `icon` for a notice. It has a fixed width so its transparent snack bar never covers what sits beside it. The pill waits 120 ms, then rises 24 px and fades in over 200 ms (reduced motion: a 100 ms fade). |
| `showAppAdaptiveSheet` | Opens a form or picker as a bottom sheet on phones and a dialog from 720 px (`dialogMaxWidth` defaults to 520 px, e.g. 480 px for pickers). Build its content with `AppFormSheet` or `AppSheetFrame`. |
| `showAppBottomSheet`, `showAppDialog`, `AppSheetPanel`, `AppSheetHandle` | The sheet and dialog hosts and their surface, for content that is not a form. The bottom sheet is `AppBottomSheetRoute` (`app_sheet_route.dart`): it rises over 280 ms on the standard curve and falls over 200 ms on the accelerate curve, its scrim fades over 200 / 160 ms; with reduced motion the panel and scrim only fade over 100 ms. |
| `AppSidePanelSlot` | The place of a desktop side panel beside its page: the panel slides in from the end edge (280 ms) and out (200 ms), and stays on screen until it has left. Reduced motion fades it over 100 ms. |
| `AppAnimatedRows`, `AppRowItem`, `AppRowEntry` | A list whose rows animate when the user adds or deletes one: the gap opens (200 ms) and the row fades in, or the row fades (100 ms) and the gap closes (160 ms). Nothing animates on first build or when `scope` (a filter, a search) changes. The caller lays the entries out (a column with dividers, a grid) in `builder`. Tasks, habits and the maps library use it. |
| `showAppSheetHost`, `AppSheetPlacement`, `AppSheetController` | Where a form sheet sits: a bottom sheet on a phone (fixed `heightFactor`, or `sizeToContent` hugging up to `heightFactor`), a 560 px dialog from 720 px, and (drawn by the page itself, not a route) a 440 px panel beside the list from 1100 px. The builder gets the placement and a `close`; the page keeps an `AppSheetController` to ask the open panel whether it holds unsaved changes and to close it politely. Tasks, Habits and Mind Maps sheets use it. |
| `AppSheetFrame`, `AppSheetFooter` | The chrome every form or picker sheet shares: title and × (with a pull-down handle on a phone), a scrolling body (with optional `bodyPadding`, `sizeToContent` to hug its content up to available bounds, and `compact` header/footer density for the desktop idea popover), and an optional fixed `footer` (e.g. `AppSheetFooter` with «حفظ» / «إلغاء», optional `compact`/`buttonMinHeight`, and discard check; `null` draws no footer). Esc, ×, back and a pull down all call one `onRequestClose`. |
| `showAppConfirmDialog` | A confirmation dialog with a destructive confirm button. |
| `AppInlineConfirmation` | A delete confirmation that replaces a row in place: a title, an optional subtitle (the user's text) and optional body, and the destructive and cancel buttons. |
| `AppButtonPair` | Two actions side by side, stacked when narrow. |
| `AppLabeledField`, `appCountedFieldDecoration` | A form field with its label above it, and the filled input look with a counter. |
| `appFilledFieldDecoration`, `AppFieldLabel`, `AppFieldError`, `AppFieldHelp` | The sheet form's input look (secondary fill, hairline border, thick accent border while focused, thick error border when wrong), a label with an optional required mark, a rejected input's message and a quiet help line. |
| `AppValueRow`, `AppValueGroup` | A line of a form sheet's bordered group: icon, label, value and an optional clear button, the whole line opening a picker (the task's date and time, the habit's reminder). |
| `AppTextScaleClamp` | Caps the text scale for a banner or chip so it wraps instead of clipping. |
| `AppWorldAtmosphere` | The world's light from above (a soft accent glow) and its pattern of symbols (for Achieve a check, a flag, a calendar and steps), fading out `fade` pixels from the top; `scene` adds a touch of the world's scene at the end of the top edge. The frame draws it behind every world page (header, tabs and 96 px below them), so a page's `Scaffold` uses `colors.clear` as its background. It fills its parent, takes no pointers, is hidden from screen readers and mirrors in RTL. Sheets, menus, dialogs and the map editor stay plain: they do not use it. |
| `AppWorldScene` | A flat vector scene in the theme's colors (the accent mixed into the world's base): `cover` (the Achieve overview, the flag climbs with `done` of `total`), `empty` (the first steps, a flag and an empty card), `done` (the steps reached, the flag raised, a sparkle), `thumb` (one small scene per world, for covers and the header) and `intro` (the flat band along the top of an intro pop-up: hills and a crescent, no character, drawn one unit to one pixel). `motion: entrance` plays the world-opening phases (sky and hills, then steps rising 8 px, then the flag and cards, 420 ms, again each time a kept-alive world is reopened); `motion: celebration` plays the small sparkle (300 ms peak, settled by 900 ms). Reduced motion shows the final state and announces `announcement` once. Painted from SVG path data by `AppSvgPath`, a small parser of the design's path strings; the shapes (`SceneShape`, `ScenePaths` in `app_scene_shapes.dart`) are the path helpers the scenes are built from. |
| `AppWorldCover` | The cover of a world's «coming soon» pages: soft tint, the atmosphere with a scene touch, icon tile, world name, greeting and summary; fades in once. The Achieve overview has its own cover (`OverviewCover`, in `lib/features/achieve_overview/`) built on `AppWorldScene`. |
| `AppWorldHeader`, `AppWorldTabs` | A world's 56 px header and its 48 px tab strip (active tab in the accent with a 3 px indicator; "coming soon" tabs). |
| `AppNamaaMark` | The Namaa mark: a «ن» shaped like a bowl with a leaf growing above it. Flat and in one color, the theme's primary text color unless a color is given, so it follows every theme. It sits at the top of the side bar (`AppSizes.brandMark`, 40 px) and is the same shape as the app icon on the device; its source and the generator of every platform's icon are in `tool/app_icon/`. It is symmetric, so it never mirrors. Never outline, stretch, shade or put it on a colored tile. |
| `showAppIntro`, `AppIntroPage`, `AppIntroRow`, `AppIntroPoint`, `AppIntroLabels`, `AppIntroHandle` | The intro pop-up: a card in the middle of the window (358 px at most on a phone, 540 px from 600 px up; never a bottom sheet) with the world's flat scene band across its top, a title, a sentence, then rows, a tip or points. One page is a card (**«فهمت»**); several are a walk-through (**«التالي»**, **«السابق»**, **«تخطٍّ»** before the last page, **«ابدأ»** on it) with a step indicator and the «لا تعرض هذا مرة أخرى» box on every page. It is a dialog route: focus starts on the primary button, stays inside while it is open and returns to the opener; the dialog is named by its title; the content scrolls inside the card while the buttons and the box stay fixed. It rises and fades in over 360 ms (reduced motion shows the final state at once). `handle.closed` says whether the box was ticked, whichever way it closed (the button, ✕, Esc, the scrim, device back, «تخطٍّ»). The callers pass the translated text. |
| `AppStepIndicator` | The progress of a short walk-through: one dot a step (the current one longer, in the accent) and the position as text; a screen reader hears the label «الخطوة 1 من 3» instead. |
| `AppCheckboxRow` | A full-width row with a check box and a label; the whole row toggles, it is at least 48 px tall, shows the focus ring and is announced as a check box with its state. |
| `AppRadioRow` | A single-choice picker row (min height 60 px, 14 px corners, soft accent background when selected) with a 24 px radio ring, wrapping body title, optional caption meta line beneath it, focus ring, and mutually exclusive radio semantics. |
| `AppSelectField` | A 56 px bordered button field (`surfaceSecondary` fill, `borderStrong` outline, leading icon, single-line ellipsized value or secondary placeholder, directional trailing chevron) that opens a picker dialog/sheet and supports disabled (`onTap: null`) state. |
| `AppBottomBar`, `AppNavRail`, `AppSideBar` (`AppSideBarGroup`, `AppSideBarItem`, `AppSideBarPoints`), `AppNavItem`, `AppSoonMarker` | The navigation pieces the app frame composes: a destination belongs to a world and takes that world's color when active; the side bar collapses to the rail. |
| `AppFullScreen` | Hides the app frame's navigation while it is in the tree (a full-screen reader). |
| `AppKeyCap` | A keyboard key cap for shortcut hints on desktop. |

Keep existing widget keys when replacing a control so navigation and action
tests continue to locate the same behavior. Check narrow Arabic and English
screens at enlarged text sizes before adopting a new shared component broadly.

## The app frame (`lib/app/frame/`)

`AppFrame` puts every page inside the navigation; `app_frame_destinations.dart`
lists each world's tabs once; `app_frame_pages.dart` holds the frame's own
pages (`AppWorldSoonPage` for anything not built yet, `AppFrameChecking`,
`AppFrameMessage` for signed out, not found and unavailable); and
`app_frame_transitions.dart` holds the motion (`AppWorldSwitcher` fades
worlds through, `AppTabPage` slides a tab in the reading direction). The page
area also draws the world's atmosphere behind the header, the tabs and the top
of the page.

`app_intro_content.dart` holds what each world says in its intros, in one
table: the welcome shown when a world is entered and the card of each tab.
`AppIntroHost` watches the frame's location and shows the intro that belongs
to a navigation (see below); a world with no entry shows nothing, so adding a
world's intros is one table entry.

### Intros

- Entering a world through the navigation shows its welcome; opening a tab
  shows its card. «نظرة عامة» and the tabs not built yet have no card. Never
  two at once: when the welcome shows, the landing tab's card waits for the
  next visit.
- Nothing shows when the same page comes back (a sheet closing, the map editor
  closing), when the frame rebuilds, on the first location of a session, or
  while a full-screen page is up; a card that is open gives way when one
  opens.
- Each intro shows every time until its own «لا تعرض هذا مرة أخرى» was ticked
  when it closed. The flags are kept on the device (`IntroStorePort`, kept by
  `LocalIntroStore` in the local preferences table under `intros.dismissed`:
  no schema change, never synced). The welcome's flag covers all its steps.
- «التفضيلات» has «إعادة عرض التعريفات», which forgets every flag, closes the
  sheet and shows the toast «ستظهر التعريفات مرة أخرى»; it opens no intro by
  itself.
- `AppFrameServices.introStore` is how a build turns intros on: without it
  nothing shows, so a test that builds the router without a store is never
  blocked by an intro. `test/support/intro_test_support.dart` has a
  `MemoryIntroStore` for the tests that are about intros.

## Content-first sizing

User-authored primary text must remain readable in full. Measure it with the
active font, locale, and text scale, then let its card or custom shape grow or
wrap the text inside a sensible maximum width. Do not use a fixed height or
ellipsis to hide a title, description, or other content the user entered.
Decorative controls need their own space and must not overlap the text. When a
custom shape changes size, use the same measured bounds for hit testing,
connections, and canvas layout. Verify short and long Arabic and English text
at enlarged accessibility text sizes.
