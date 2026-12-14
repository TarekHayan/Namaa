# Contract: UI

Approved design: the owner's Claude Design canvas
(https://claude.ai/artifact/Bh9u6Ubk4DPduJcj18kdVV), artboard `TasksApp`, Page 21, round 2, approved
2026-12-13. Colors only through `AppColors.of(context)`; shared `App*` widgets first.

## Where the app's own parts stay

- The task sheet (pickers, duration stepper, focus rules), the map editor with its idea shapes and
  colors, and the app frame. The prototype shows simplified versions of them.
- Nothing the Tasks page does today is removed, except the map link and steps.

## «المهام» tab

- A two-part switch «مهام | مشاريع» beside the add button. The add button follows the side.
- «مهام»: quick add, filters, late tasks, the day card with its ring, rows. Project tasks appear
  only under «اليوم», with «المشروع › المهمة الفرعية» on the row; tapping the name opens the project.
- «مشاريع»: a card per project with one progress display, count and deadline; finished projects
  under their own heading; an empty state with «مشروع جديد».
- The sound switch is in «التفضيلات», not in the tab (owner, 2026-12-14).

## Project page

- Header: back, name, «⋮» (edit, map, delete), description, count, deadline, one
  progress display.
- Branch: name, count, thin progress line, arrow, «⋮». No check. Tapping opens or closes it. Deep
  levels are indented little.
- Task: check, title, meta line, «⋮». Same sheet as a standalone task; the date may be empty.
- Under each open branch one quiet «+ أضف مهمة» line (48 px) that becomes the field in place. Enter
  adds and stays ready; leaving it empty closes it. One field open at a time. Three small buttons at
  the end: مهمة، مهمة فرعية، ملاحظة.
- Long press lifts a row to move it; «نقل إلى مهمة فرعية» in the menu is the way without dragging.
- Deleting a project or a non-empty branch asks with the number of tasks, and for a linked project
  says that the map stays. A single task or note has an undo toast.

## Differences from the prototype (told to the owner with the approval)

1. On 390 px the task's meta line runs under the whole row, not in the narrow column.
2. One progress display in the project header, not a ring and a bar.
3. The branch's progress line reaches both ends of its card.
4. No steps in tasks: not in the row, the menu or the sheet (owner, 2026-12-13).
5. No small map in the project. Opening or converting goes to the Mind Maps editor, and back returns
   to the project (owner, 2026-12-13).

## Maps

- «خريطة جديدة»: empty, or from a project with no map.
- Map menu: «تحويل لمشروع», or «فتح المشروع» when linked. A linked map shows a strip «مرتبطة بمشروع»
  with a button to open it.
- On a linked map a branch has no tick and shows its worked-out state; a task or note takes no ideas
  under it; deleting a branch asks with the count.
- Idea sheets lose every task link control.

## Focus and Home

- Focus picker: standalone tasks, then each project's open tasks under its name. The name is a
  heading, not a choice.
- Home «اليوم»: the project's name on the row.

## Motion (reduced motion: a 100 ms fade, or nothing)

| Moment | Time |
|---|---|
| switching sides | out 80 ms, in 140 ms after 90 ms |
| opening a project: the card grows into the header | 280 ms; back 220 ms to the same card and scroll |
| branch open / close, arrow | 200 ms / 160 ms, 160 ms |
| row added / removed | 200 ms / 240 ms |
| check: fill, stroke, ring | 160 ms, 160 ms after 60 ms, 360 ms |
| finishing chain | task, then branch, then project, one after another; never blocks a tap |
| lift a row | after a 380 ms press |

Any other value is in the approved artboard and is matched when building.

## Sounds

Marimba: a triangle wave at the note (0.7) and a sine two octaves up (0.22), 4 ms attack, faded by
about 0.3 s. Times are milliseconds from the tick.

| Sound | Notes | Length |
|---|---|---|
| task | C5 0, E5 70, G5 140 | 330 |
| branch | E5 0, G5 80, B5 160, D6 240, G6 340 | 640 |
| project | C5 0, E5 80, G5 160, C6 240, E6 320, G6 400, chord C5 G5 C6 E6 at 560, G6 700, E6 800, G6 880, C7 980, G6 1080, E6 1160, C7 1240 | 1480 |

## Access

- Every drag has a menu way. Checks, arrows and menus are at least 48 px. A branch reads its name,
  "n of m", and open or closed. Finishing a branch or project is announced once.
- Arabic and English, 320 to 1440 px, text to 200%.
- Strings go in both ARB files line by line, with full Arabic plurals for counts of tasks.
