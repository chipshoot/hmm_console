# Health on wide screens (iPad) — short design

Owner request 2026-12-02: the Health hub, and especially the glucose list, look
messy on iPad — the reading and the time sit at opposite edges with empty space
between. Redesign for wide screens. **The phone layout works perfectly and must
not change.**

Demo approved 2026-12-03: https://claude.ai/artifact/NmZm1F39Vy2ZVKLk7uKcMB
(owner: "keep glucose summary panel in landscape"; no other changes asked).

## Goals / non-goals

- Goal: wide screens use their width on purpose — aligned columns, cards,
  a readable centred column — instead of stretched phone rows.
- Non-goal: any change below 720 pt wide (every iPhone, iPad Slide Over,
  narrow Split View). Widget tests pin the narrow layout as it is today.
- Non-goal: new data, new features or new settings. Android tablets get the
  same layouts by width (no platform branch), but they are not a target.

## Approaches

- A. Centred column everywhere — cheap, but the glucose list still reads as a
  stretched phone row inside it.
- B. Table rows for glucose + centred column for the other health screens.
- C. B plus a live summary panel beside the glucose list.
- **Chosen: C for glucose (panel only when wide enough), A for the simple
  lists, and a two-column card layout for the hub** — as in the demo.

## Breakpoints (from the available width, `LayoutBuilder`)

| Width | Hub | Glucose list | Other health screens |
|---|---|---|---|
| < 720 pt | today's layout, unchanged | today's rows, unchanged | unchanged |
| 720–999 pt (iPad portrait) | two card columns | table rows + 3 summary tiles on top | centred 720 pt column |
| ≥ 1000 pt (iPad landscape) | two card columns (max 1100 pt) | table rows (max 760 pt) + summary panel 340 pt on the right | centred 720 pt column |

## Hub (≥ 720)

Two columns of rounded cards on the grouped background, max 1100 pt wide,
centred. Left: health card row, Logs (existing tiles; their own 2/3-column rule
stays), Providers. Right: Appointments, Notes & cases. Same sections, same
actions and keys as today — only placement and card chrome change.

## Glucose list (≥ 720)

- A header row: Time · Reading · Tag · Range · source; columns line up across
  rows (fixed widths for time, reading, range and source; the tag fills).
- Each reading keeps: the tag-colour leading strip, coloured tag name, band dot
  + label, Health/typed icon, tap = open, long press = menu, swipe left = delete
  with Undo.
- Day headers as today. The target-range line (or Set range link) sits above.
- Portrait (720–999): three tiles above the table — 7-day average with change,
  % in range with change, and Trends ›.
- Landscape (≥ 1000): a 340 pt panel on the right: 1W / 1M / 3M switch, a small
  chart (same series and colours as Trends), Average, In range, tag averages,
  Readings, and Trends ›. It reuses the trends state (`glucoseTrendsProvider`)
  — no new calculations. Empty or no-range cases show what Trends shows.
- The whole content block is centred; no table wider than 760 pt.

## Other health screens (≥ 720)

Appointments, Cases, a case, Health notes, health card (show/edit), glucose
edit and range screens: content in a centred column, max 720 pt. Trends keeps
its own wide rule (taller chart) inside the same column cap.

## Builder's calls (mine)

- One shared widget in `lib/core/widgets/` for "centred, max width N" so every
  screen uses the same rule; breakpoint constants live beside it
  (`kWideBreakpoint = 720`, `kWidePanelBreakpoint = 1000`).
- Width is measured from the screen body (`LayoutBuilder`), not the device, so
  Split View and Stage Manager follow the space actually given.
- Narrow-layout widget tests run at a phone size and assert today's widgets
  (ListTile rows, no table header, no panel) to guarantee no phone change.
