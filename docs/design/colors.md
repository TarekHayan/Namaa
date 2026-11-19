# Namaa colors and the worlds

Approved in Claude Design on 2026-11-19 (the "Worlds" canvas). Every color
lives in two files and nowhere else:

- `lib/app/theme/app_colors.dart`: the neutral base shared by every world
  (backgrounds, surfaces, text, borders, semantic colors, elevation).
- `lib/app/theme/app_world.dart`: each world's accent palette.

Widgets read `AppColors.of(context)` and use a token by name. A page inside
`AppWorldTheme(world: …)` gets its world's accent automatically, in the
`App*` widgets and in Material's own controls. Never write a hex value, a
`Colors.*` constant or an alpha in a feature or shared widget.

## The worlds

Each world feels like its own app inside Namaa. The base stays the same;
only the accent set, the motif, the motion and the voice change.

| World | Arabic | English | Holds |
|---|---|---|---|
| Home | «الرئيسية» | Home | the day across every world; Namaa's own green |
| Achieve | «إنجاز» | Achieve | Tasks, the Eisenhower matrix, Habits, Mind maps; later Focus |
| Serenity | «سكينة» | Serenity | Prayer, Quran, Adhkar, Qiyam, Counters |
| Balance | «ميزان» | Balance | Finance (coming soon) |
| Wellbeing | «عافية» | Wellbeing | Fitness (later; joins through «المزيد») |

### Accent palettes

| World | Light accent / text | Dark accent / text |
|---|---|---|
| Home | `#397054` / `#2E6148` | `#97CCAE` / `#ACDAC0` |
| Achieve | `#336A88` / `#295B77` | `#92C6E5` / `#A8D5F0` |
| Serenity | `#76557E` / `#67486D` | `#D2B0DA` / `#E0C2E7` |
| Balance | `#77602D` / `#675223` | `#D3BB8A` / `#E0CBA1` |
| Wellbeing | `#885346` / `#77473A` | `#E7AEA0` / `#F2C1B4` |

Soft fills are the accent at 12% (light) or 16% (dark); progress tracks at 16%
or 20%. Text on a filled accent is white in light and `#050805` in dark. Every
accent passes 4.5:1 on its surface and against its on-accent color.

The accents share one lightness and a calm saturation so no world shouts. The
semantic colors stay saturated (error red, warning amber) so they never read as
a world; information is a neutral slate for the same reason.

## Neutral base

| Role | Light | Dark |
| --- | --- | --- |
| Background | `#F8FAF8` | `#050805` |
| Surface | `#FFFFFF` | `#0A0F0C` |
| Surface 2 / 3 | `#F0F4F1` / `#E7EDE9` | `#111A14` / `#16211A` |
| Text | `#0D1410` | `#FFFFFF` |
| Text 2 | `#374151` | white 72% |
| Text 3 (muted) | `#4B5563` | white 56% |
| Border / strong border | black 8% / 16% | white 10% / 18% |
| Warning / warning text | `#D97706` / `#B45309` | `#F59E0B` / `#FBBF24` |
| Error / error text | `#DC2626` / `#B91C1C` | `#EF4444` / `#F87171` |
| Information | `#475569` | `#94A3B8` |
| Scrim | `#0D1410` 42% | black 66% |

## Elevation

Neutral shadows, no accent glow:

| Token | Light | Dark |
|---|---|---|
| `cardShadow` (e1, resting) | 0 1 2, `#0D1410` 6% | none: the border carries it |
| `raisedShadow` (e2, menus, dragged card) | 0 4 16, `#0D1410` 10% | 0 4 16, black 50% |
| `overlayShadow` (e3, sheets, dialogs) | 0 12 32, `#0D1410` 16% | 0 12 32, black 60% |

`focusRing` is a 2 px surface gap and a 4 px ring in the world accent.
