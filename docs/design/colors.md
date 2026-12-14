# Namaa colors, the theme and the worlds

Approved in Claude Design on 2026-11-19 (the "Worlds" canvas) and finished on
2026-11-21 (the «نماء» theme and the atmosphere canvas). The owner decided on
2026-11-21 that the app shows **one active theme with fixed colors**, the
default «نماء». It does not follow the device's light or dark appearance and
has no appearance setting; the old stored value is ignored.

Every color lives in one place and nowhere else:

- `lib/app/theme/namaa_theme.dart`: `NamaaTheme`, the theme as a constant
  object. For every world it holds the page base and the accent family; plus
  the semantic colors, the elevations, the ten map node colors and the
  atmosphere parameters.
- `lib/app/theme/app_colors.dart`: `AppColors`, the tokens of the active theme
  for one world. It resolves a `NamaaTheme` and a world.

Widgets read `AppColors.of(context)` and use a token by name. A page inside
`AppWorldTheme(world: …)` gets its world's base and accent automatically, in
the `App*` widgets and in Material's own controls. Never write a hex value, a
`Colors.*` constant or an alpha in a feature or shared widget, and never branch
on `Brightness`: Material's own brightness follows the theme's base
(`NamaaTheme.materialBrightness`, read only in `AppTheme`).

A second theme (a season, a special day, the «ليالي» proof on the canvas) is one
more `NamaaTheme` object. It changes no screen. Themes are swapped, never
blended.

## The worlds

Each world is a place with its own deep color and light. Changing world glides
the base over 300 ms (not with reduced motion). Screens outside the worlds
(startup, checking the account) use Home's base.

| World | Arabic | English | Holds |
|---|---|---|---|
| Home | «الرئيسية» | Home | the day across every world; Namaa's own green |
| Achieve | «إنجاز» | Achieve | the overview, Tasks, the Eisenhower matrix, Habits, Mind maps; later Focus |
| Serenity | «سكينة» | Serenity | Prayer, Quran, Adhkar, Qiyam, Counters |
| Balance | «ميزان» | Balance | Finance (coming soon) |
| Wellbeing | «عافية» | Wellbeing | Fitness (later; joins through «المزيد») |

## «نماء»: the base of each world

Four steps in each world, with the same lightness steps in every world (OKLCH
0.235 / 0.275 / 0.315 / 0.36), so no world stands out from another.

| World | Page | Surface 1 | Surface 2 | Surface 3 | Text | Text 2 | Text 3 |
|---|---|---|---|---|---|---|---|
| Home | `#0D2318` | `#162D21` | `#1F382B` | `#294436` | `#F4F8F5` | `#C8D4CD` | `#AEBBB3` |
| Achieve | `#0B212D` | `#132B38` | `#1C3543` | `#274150` | `#F3F7FA` | `#C7D3DA` | `#ADBAC1` |
| Serenity | `#261829` | `#302233` | `#3B2B3E` | `#47364B` | `#F8F6F9` | `#D6CED8` | `#BDB4BF` |
| Balance | `#221E14` | `#2C271D` | `#363126` | `#423D31` | `#F8F7F3` | `#D6D0C5` | `#BDB7AB` |
| Wellbeing | `#2D1812` | `#38211B` | `#432A24` | `#51352E` | `#FAF6F4` | `#DBCDCA` | `#C3B4B0` |

Borders are white 11%, strong borders white 20%. Every text token reads at 4.5:1
or better on every surface of every world (the lowest is 4.7:1); a test
(`test/unit/app/theme/namaa_theme_test.dart`) checks this for all five worlds.

### Accent families

| World | Accent | Strong | Text on the base |
|---|---|---|---|
| Home | `#97CCAE` | `#C5E8D4` | `#ACDAC0` |
| Achieve | `#92C6E5` | `#C2E4F8` | `#A8D5F0` |
| Serenity | `#D2B0DA` | `#ECD5F1` | `#E0C2E7` |
| Balance | `#D3BB8A` | `#ECDCBD` | `#E0CBA1` |
| Wellbeing | `#E7AEA0` | `#FAD4CA` | `#F2C1B4` |

Soft fills are the accent at 16%; progress tracks at 20%. Text on a filled
accent is `#050805`. The accents share one lightness and a calm saturation so
no world shouts. The semantic colors stay saturated (error red, warning amber)
so they never read as a world; information is a neutral slate for the same
reason.

## Semantic colors (shared by every world)

| Role | Value |
|---|---|
| Warning / warning text / soft | `#F59E0B` / `#FBBF24` / amber 14% |
| Error fill / error text / soft | `#DC2626` / `#FCA5A5` / red 14% |
| Text on an error fill | `#FFFFFF` |
| Information / information text / soft | `#94A3B8` / `#CBD5E1` / slate 14% |
| Scrim | black 66% |
| Skeleton | white 8% |

## Map node colors

One value per color, the ten idea colors in their fixed order: sea `#92C6E5`,
plum `#D2B0DA`, sand `#D3BB8A`, clay `#E7AEA0`, green `#97CCAE`, slate
`#A9B8C6`, rose `#E3A9BB`, moss `#BFCB8F`, indigo `#AEB4E6`, umber `#CDBBA3`.
What a map saves for a color is unchanged (`AppMapColors.stored`); the theme
decides how it is drawn.

## Priority colors

A task's priority (the Eisenhower quadrant) has a color, an icon and an edge,
all from one theme value, `NamaaTheme.priorities` (`app_priority_palette.dart`),
read through `AppColors.priority(AppPriority.…)`. Widgets use the tone's tokens
and never write a hex or an alpha. A priority is told apart by color, icon and
edge together, never by color alone. The Tasks feature maps its quadrant to a
priority and an icon in one place, `TaskPriorityLook`.

| Priority | Color | Icon | Fill | Border | Edge (inline-start) | Icon tile |
|---|---|---|---|---|---|---|
| Do first (`doFirst`) | `#E7AEA0` | bolt | 14% | 50% | 4 px solid | 20% |
| Plan (`schedule`) | `#92C6E5` | target | 10% | 30% | 3 px solid | 20% |
| Delegate (`delegate`) | `#D3BB8A` | outgoing arrow | 7% | 25% | 3 px dashed, 80% | 20% |
| Ignore (`eliminate`) | `#A9B8C6` | archive | 2.5% | 18% | 1 px solid, 45% | 10% |

Every tone also holds the strengths of the parts built on it: the «+» fill 14%,
the drop message 28%, a part under a drag 34%, the dock slot 22% (45% when
hovered), the 2 px wake ring 35%, the empty box's dashed outline 40% and the
glow behind an open part 16% fading to nothing. The color itself is the text
and the icon on the dark surfaces (all above 4.5:1).

## Elevation

Neutral shadows, no accent glow. A resting card carries none: the border does.

| Token | Value |
|---|---|
| `cardShadow` (e1, resting) | none |
| `raisedShadow` (e2, menus, dragged card) | 0 4 16, black 50% |
| `overlayShadow` (e3, sheets, dialogs) | 0 12 32, black 60% |

`focusRing` is a 2 px surface gap and a 4 px ring in the world accent.

## The atmosphere

The world is felt, not only seen. The frame draws, behind every world page:

- **A light from above** in the world's accent: 22% at the top edge, 9% half
  way down, none at the end of its reach.
- **A pattern of the world's symbols** at 14% at its strongest, fading out
  about 96 px below the header and tabs, so it is gone before the list. Achieve
  scatters a check, a flag, a calendar and steps; the other worlds have their
  own four symbols. It mirrors in right-to-left.
- **A touch of the world's scene** at the end of the header, fading toward the
  title (55%).

The three layers are drawn once by `AppWorldAtmosphere`; the page's `Scaffold`
uses `AppColors.clear` so they show through. Lists, sheets, menus, dialogs and
the map editor stay plain. Empty states and celebrations show the full scene
(`AppWorldScene`); with reduced motion the entrance and the celebration are
replaced by their final state.

## Contrast rules

- Text, icons that carry meaning and the keyboard focus ring: 4.5:1 or better
  against the surface they sit on.
- The atmosphere is decoration: it is hidden from screen readers and is never
  under text at a strength that lowers a text token below 4.5:1 (the worst
  case on the canvas, Text 2 over the pattern at its peak with the glow, is
  5.0:1).
- Touch targets are 48 px.
