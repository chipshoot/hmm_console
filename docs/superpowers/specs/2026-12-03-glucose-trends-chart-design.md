# Glucose trends chart — design

Tracker #89. Owner decisions 2026-12-02/03.

## Intent

The owner wants to **see trends and check improvement** in their blood
glucose, and **show it to their doctor on the phone screen** (hand over the
phone). The chart answers "am I getting better?", not only "what were my
readings?".

## Goals

- A Glucose trends screen: a line chart of readings over a chosen period,
  with the target range shaded, and a summary under it that compares the
  period with the one before.
- Readable by a doctor glancing at the phone: plain numbers, clear labels.
- Reuses what exists: the glucose repository, display unit, target range
  and the tag colours from #93 (`glucoseTagColor`).

## Non-goals

- No export, PDF, image or share (owner chose phone screen; a one-page
  report may come later as its own feature).
- No pinch-to-zoom or pan (period buttons do the zooming). This drops the
  tracker row's pinch/pan idea; owner accepted it with approach A.
- No estimated A1c / GMI (a lab test; finger-prick estimates mislead).
- No time-of-day pattern view (all days overlaid on 24 h). Possible later.
- No new stored data or sync changes.

## Anti-goals

- A summary that judges: arrows show direction only, never good/bad
  colours, because lower is not always better (lows are dangerous).
- A chart unreadable over a year (hundreds of overlapping dots).

## Approaches considered

- **A. `fl_chart` package (chosen by owner).** MIT, widely used; line
  chart, coloured dots, shaded bands between lines, touch tooltips.
  ~1 MB, one new dependency.
- B. Draw with `CustomPainter`. No dependency, full control, but 2–3× the
  work (axes, date labels, hit-testing, bands) and more bugs.
- Paid kits (Syncfusion etc.) dropped: licence terms.

## The screen

Route `/glucose/trends` (name `glucoseTrends`), opened from a new chart
button in the Glucose log top bar (`HmmIconButton`, `Icons.show_chart`,
localized tooltip). New `HelpId.glucoseTrends` + `HelpButton` in its top
bar, help entries for the period buttons, the chart (tap a point) and the
summary.

```
 Glucose trends                        [?]
 [1W] [1M] [3M] [1Y] [All]
 ┌────────────────────────────────────┐
 │ 10 ┤      •                        │
 │  7 ┤▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒│ ← target band
 │  4 ┤▒▒•▒▒▒•▒▒▒▒•▒▒▒•▒▒▒•▒▒▒•▒▒•▒▒▒▒│
 └────────────────────────────────────┘
 Last 30 days          vs previous 30
 Average        6.8 mmol/L   ▼ 0.4
 In range       72 %         ▲ 9 %
 Fasting avg    6.1          ▼ 0.3
 After meal avg 8.4          ▼ 0.6
 Readings       84
```

### Periods

Buttons 1W, 1M, 3M, 1Y, All (segmented control: Cupertino sliding
segmented control on iOS, Material `SegmentedButton` on Android). Default
1M each time the screen opens (not remembered). 1D is dropped (my call:
one day shows no trend; the list already shows a day).

A period is the last 7 / 30 / 91 / 365 days ending now, by the reading's
own recorded wall date (`takenAt.wall`), the same day rule the list uses:
1W = today and the 6 days before, and so on. All = from the first reading
to now.

The **previous period** is the same number of days immediately before.
All has no previous period (no comparison column).

### Chart

- Values in the **display unit** (`glucoseDisplayUnitProvider`).
- **1W, 1M:** every reading is a dot, coloured by its tag
  (`glucoseTagColor`); untagged dots use the theme's on-surface colour.
  Dots joined by a thin neutral line in time order.
- **3M, 1Y:** one point per day = that day's average, with a light shaded
  strip from the day's lowest to highest reading. Neutral colour (days mix
  tags). Days with no reading are gaps, not zero.
- **All:** daily as above when the span is ≤ 400 days, otherwise one point
  per week (Monday-start, by wall date) with the week's low–high strip.
- **Target band:** the target range shaded behind everything, converted to
  the display unit. No range set → no band, and the summary's In range row
  becomes a "Set a target range" link to `/glucose/range`.
- X axis: date labels suited to the period (weekday for 1W, day-month for
  1M/3M, month for 1Y/All). Y axis: auto-scaled to include all values and
  the band, with a little headroom.
- **Tap a point:** tooltip. A reading: value, tag (if any), date and time.
  A day/week: average, low–high, number of readings, the date or week.
- Drafts are excluded everywhere (chart and summary).

### Summary

For the chosen period, each row with the change versus the previous period
(▲/▼ and the absolute difference; "—" when the previous period has no
readings; no column for All):

1. **Average** — mean of all readings, display unit (mmol/L 1 decimal,
   mg/dL whole).
2. **In range** — share of readings inside the target range, whole %,
   using `bandFor` (same rule as the list). Change in percentage points.
3. **Per-tag averages** — one row per tag that has at least one reading in
   the chosen period, in the tag order fasting, before meal, after meal,
   bedtime, other; label in the tag colour.
4. **Readings** — count (no change arrow).

Arrows and differences use the normal muted text colour (anti-goal: no
judging). A difference that rounds to 0 shows "no change".

### States

- Loading: progress indicator.
- No readings in the period: the chart area says "No readings in this
  period"; summary hidden; buttons still work.
- Cloud API mode: the existing glucose not-available message.
- The screen re-reads when readings change (repository `changes()`), e.g.
  after an import.
- Screen reader: the chart has a semantics label summarising the period
  ("30 days, 84 readings, average 6.8 mmol/L"); the summary is plain text.
- iPad / landscape: the chart gets more height; layout otherwise the same.

## Decisions from the builder check (my calls)

1. **Dense data (e.g. a CGM writing to Apple Health).** The owner uses a
   finger-prick meter, but a period can hold many readings if a CGM is
   ever connected. Rule: when a 1W or 1M period has more than 300
   readings, it is drawn as daily points (average + low–high strip) like
   3M. Stats stay reading-based (each reading counts once); acceptable for
   a meter user, noted for a future CGM feature.
2. **Fetching.** Use the existing `readingsBetween(from, to)`; no new
   repository method. Query the UTC window padded by one day on each side
   and keep readings whose `takenAt.wall` date is inside the period. All
   queries from 2000-01-01 UTC to now and keeps everything in memory
   (fine for meter volumes: a few thousand readings a year).
3. **Changes use the displayed values.** The difference is computed from
   the two values as shown (rounded to display precision), so "▼ 0.4"
   always matches 6.8 vs 6.4 on screen. Zero after rounding shows
   "no change".
4. **All.** Header reads "All readings · since <first reading date>"; no
   comparison column; Average, In range, per-tag averages and Readings all
   still show.
5. **Gaps.** Reading-level lines (1W/1M) break where two neighbouring
   readings are more than 2 days apart. Daily/weekly lines break at any
   missing day/week. Dots and strips are never drawn for empty days.
6. **Live updates.** The screen re-computes when readings change, and
   also when the target range or display unit changes (watch their
   providers).

## Constraints

- Riverpod for state; the period aggregation is a pure function (testable
  without widgets).
- `fl_chart` is the only new dependency; pin a current stable version.
- Platform rules from CLAUDE.md (HmmIconButton, HelpId + HelpButton,
  Cupertino vs Material controls).
- ARB keys appended as text in en and zh (zh uses “” quotes).

## Left to the builder

- `fl_chart` version and exact widget set (`LineChart` with
  `BetweenBarsData` for bands is expected).
- File layout under `lib/features/glucose/` (e.g. `domain/glucose_trends.dart`
  for aggregation and stats, `presentation/screens/glucose_trends_screen.dart`).
- Exact colours for the line, low–high strip and band, readable in light
  and dark.
- Axis label density.
