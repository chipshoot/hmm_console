# Glucose Trends Chart Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Glucose trends screen: a chart of readings over 1W/1M/3M/1Y/All with the target band, plus a summary compared with the previous period.

**Architecture:** A pure domain file computes windows, points and stats from readings; a Riverpod family notifier per period loads readings from the existing repository and recomputes on reading, range and unit changes; the screen draws it with `fl_chart`.

**Tech Stack:** Flutter, Riverpod 3, `fl_chart` (new), GoRouter, gen-l10n.

**Spec:** `docs/superpowers/specs/2026-12-03-glucose-trends-chart-design.md`

## Global Constraints

- `fl_chart` is the only new dependency; pin the exact version `flutter pub add fl_chart` resolves.
- No new stored data, no repository changes: use `IGlucoseRepository.readingsBetween(from, to)` and `changes()`.
- Day rule = the reading's own `takenAt.wallDate` (as the list uses). Drafts (`draft == true`) excluded everywhere.
- Periods: 1W = 7 days, 1M = 30, 3M = 91, 1Y = 365, each ending today inclusive; All = first reading's day to today. Previous period = same number of days immediately before; none for All.
- Grain: 1W/1M every reading, but daily when the window has > 300 readings; 3M/1Y daily; All daily when span ≤ 400 days, else weekly (Monday start).
- Line breaks: reading grain where neighbours are > 2 days apart; day/week grain at any missing day/week.
- Values in the display unit (`glucoseDisplayUnitProvider`); display precision mmol/L 1 decimal, mg/dL whole. Changes = difference of the displayed (rounded) values; 0 → "no change"; previous empty → "—".
- In range = share of readings with `bandFor(...) == GlucoseBand.inRange`, whole %; null when no range.
- Arrows and differences use muted text colour (never good/bad colours). Tag colours from `glucoseTagColor`; untagged dots `colorScheme.onSurface`.
- CLAUDE.md UI rules: `HmmIconButton` with localized tooltip, `HelpId` + `HelpButton`, Cupertino sliding segmented control on iOS, `SegmentedButton` on Android.
- ARB keys appended as text to `app_en.arb` and `app_zh.arb` (zh uses “”), then `flutter gen-l10n`. `dart format` on files only.

## Review Focus

1. A reading at 23:30 −05:00 (04:30 UTC next day) belongs to its wall date, both for the window edge and daily grouping — test in Task 1.
2. A range stored in mmol/L while the display unit is mg/dL: band and In range must agree with the list's `bandFor` — test in Task 1.
3. Current period has readings but the previous has none (and the reverse): change shows "—", no crash — test in Task 1.
4. Switching the display unit or target range while the screen is open recomputes the chart and summary — test in Task 2.
5. Draft readings never count in points or stats — test in Task 1.

---

### Task 1: Trend maths (pure)

**Files:**
- Create: `lib/features/glucose/domain/glucose_trends.dart`
- Test: `test/features/glucose/domain/glucose_trends_test.dart`

**Interfaces:**
- Consumes: `GlucoseReading`, `GlucoseContext`, `GlucoseValue.inUnit`, `GlucoseUnit`, `GlucoseRange`, `bandFor`, `OffsetDateTime.wallDate/wall`.
- Produces:
  - `enum TrendPeriod { week, month, quarter, year, all }` with `int? get days` (7, 30, 91, 365, null).
  - `class TrendWindow { final DateTime firstDay; final DateTime lastDay; int get days; }` — dates are `DateTime.utc(y, m, d)`, both inclusive.
  - `TrendWindow trendWindow(TrendPeriod p, DateTime today, {DateTime? firstReadingDay})` — for `all`, `firstDay = firstReadingDay ?? today`.
  - `TrendWindow? previousWindow(TrendPeriod p, TrendWindow w)` — null for `all`.
  - `List<GlucoseReading> readingsIn(List<GlucoseReading> rs, TrendWindow w)` — non-draft, wallDate inside, oldest first.
  - `enum TrendGrain { reading, day, week }`; `TrendGrain trendGrain(TrendPeriod p, int readingCount, int spanDays)`.
  - `class TrendPoint { final DateTime x; final double value; final double? low; final double? high; final int count; final GlucoseContext? context; final bool startsSegment; }` — `x` is the reading's `wall` time (reading grain) or the day / Monday wall date; low/high null at reading grain; context null except reading grain.
  - `List<TrendPoint> trendPoints(List<GlucoseReading> inWindow, TrendGrain g, GlucoseUnit unit)`.
  - `class TrendStats { final int count; final num? average; final int? inRangePct; final Map<GlucoseContext, num> tagAverages; }` — averages already rounded to display precision; `tagAverages` iteration order = `GlucoseContext.values` order, only tags present.
  - `TrendStats trendStats(List<GlucoseReading> inWindow, GlucoseRange? range, GlucoseUnit unit)`.
  - `num? shownChange(num? current, num? previous, GlucoseUnit unit)` — null when either is null; else `current - previous` rounded to display precision.

- [ ] **Step 1: Write the failing tests** (`glucose_trends_test.dart`), each a `test(...)`:
  - `windows end today and previous is the same length before`: `trendWindow(TrendPeriod.week, DateTime.utc(2026,12,3))` → firstDay 2026-11-27, lastDay 2026-12-03, days 7; `previousWindow` → 2026-11-20..2026-11-26. `month` → firstDay 2026-11-04. `all` with firstReadingDay 2025-01-10 → that..today, `previousWindow` null.
  - `readings belong to their wall date` (Review Focus 1): reading at `OffsetDateTime(DateTime.utc(2026,11,28,4,30), Duration(hours:-5))` is in a window whose lastDay is 2026-11-27 and not in one starting 2026-11-28.
  - `drafts are left out` (Review Focus 5): `readingsIn` drops `draft: true`; `trendStats` count excludes it.
  - `grain rules`: (week, 300, 7) → reading; (week, 301, 7) → day; (quarter, 10, 91) → day; (all, 10, 400) → day; (all, 10, 401) → week.
  - `reading grain breaks after a gap over 2 days`: readings on Nov 1, Nov 3, Nov 6 → startsSegment [true, false, true]; values in mg/dL when unit mgdl (6.2 mmol/L → 111.7 within 0.1).
  - `daily points average with low and high, missing day breaks`: Nov 1: 5.0, 7.0; Nov 2: 6.0; Nov 4: 8.0 (mmol/L) → 3 points: (avg 6.0, low 5.0, high 7.0, count 2, startsSegment true), (6.0, count 1, false), (8.0, true).
  - `weekly points start on Monday`: readings on Wed 2026-11-04 and Sun 2026-11-08 → one point, x 2026-11-02.
  - `stats`: readings 5.0 fasting, 7.0 fasting, 9.0 afterMeal, 3.0 untagged with range 4–7 mmol/L → count 4, average 6.0, inRangePct 50, tagAverages {fasting: 6.0, afterMeal: 9.0} in that order.
  - `in range agrees with bandFor across units` (Review Focus 2): range 4.0–7.0 mmol/L, display mg/dL, reading 72.062352 mg/dL counts in range (as `bandFor` says); average shown as whole mg/dL.
  - `no range: inRangePct null; no readings: average null, count 0`.
  - `shown change uses displayed values` (Review Focus 3): mmol: `shownChange(6.8, 6.4, mmoll)` == 0.4 (closeTo 1e-9); `shownChange(6.8, null, mmoll)` null; `shownChange(null, 6.4, mmoll)` null; mg/dL `shownChange(120, 120, mgdl)` == 0.

- [ ] **Step 2: Run** `flutter test test/features/glucose/domain/glucose_trends_test.dart` — Expected: FAIL (file/symbols not found).

- [ ] **Step 3: Implement** `lib/features/glucose/domain/glucose_trends.dart` with the Produces signatures. Display rounding: mmol/L `(v * 10).round() / 10`, mg/dL `v.round()`; averages are computed from raw values in the display unit, then rounded.

- [ ] **Step 4: Run** the same command — Expected: all pass.

- [ ] **Step 5: Commit** `feat(glucose): trend windows, points and stats`.

### Task 2: Trends state

**Files:**
- Create: `lib/features/glucose/states/glucose_trends_state.dart`
- Test: `test/features/glucose/states/glucose_trends_state_test.dart`

**Interfaces:**
- Consumes: Task 1; `glucoseRepositoryProvider`, `glucoseClockProvider`, `glucoseRangeProvider`, `glucoseDisplayUnitProvider`; `FakeGlucoseRepository` (test support).
- Produces:
  - `class GlucoseTrendsData { final TrendPeriod period; final TrendWindow window; final TrendGrain grain; final List<TrendPoint> points; final TrendStats stats; final TrendStats? previous; final GlucoseUnit unit; final GlucoseRange? range; bool get isEmpty => stats.count == 0; }`
  - `final glucoseTrendsProvider = AsyncNotifierProvider.autoDispose.family<GlucoseTrendsNotifier, GlucoseTrendsData, TrendPeriod>(...)`.

- [ ] **Step 1: Write the failing tests** (ProviderContainer with overrides, as in `glucose_list_screen_test.dart`; clock pinned to local 2026-12-03 10:00):
  - `month: stats for the last 30 days and the 30 before`: readings on Nov 20 (6.0) and Oct 20 (8.0) → `stats.count` 1, `previous!.average` 8.0.
  - `all: starts at the first reading and has no previous`: readings 2025-03-01 and 2026-12-01 → window.firstDay 2025-03-01, `previous` null.
  - `re-reads when readings change`: save a reading in today's window → provider emits count +1.
  - `recomputes when the display unit or range changes` (Review Focus 4): switching unit to mg/dL changes `stats.average` from 6.0 to 108; setting a range changes `stats.inRangePct` from null to a number.
  - `cloud API mode fails with the repository error`: repository override throws `GlucoseCloudApiUnavailable` → `AsyncError` where `isGlucoseCloudApiUnavailable` holds.

- [ ] **Step 2: Run** `flutter test test/features/glucose/states/glucose_trends_state_test.dart` — Expected: FAIL.

- [ ] **Step 3: Implement** the notifier: watch repo, range, unit, clock; listen to `repo.changes()` and reload (ignore stale loads with a generation counter as `GlucoseListNotifier` does). Fetch `readingsBetween(DateTime.utc(2000), nowUtc + 1 day)` for `all`, else the current + previous window as UTC padded by one day each side; then `readingsIn` per window.

- [ ] **Step 4: Run** — Expected: all pass.

- [ ] **Step 5: Commit** `feat(glucose): trends state per period`.

### Task 3: Trends screen, route, entry and help

**Files:**
- Modify: `pubspec.yaml` (add `fl_chart`), `lib/core/navigation/route_names.dart` (`glucoseTrends`), `lib/core/navigation/glucose_routes.dart` (`trends` child before `:id`), `lib/features/glucose/presentation/screens/glucose_list_screen.dart` (top-bar button), `lib/core/help/help_registry.dart` (`HelpId.glucoseTrends`), `lib/l10n/app_en.arb`, `lib/l10n/app_zh.arb`, `lib/l10n/gen/*`
- Create: `lib/features/glucose/presentation/screens/glucose_trends_screen.dart`
- Test: `test/features/glucose/presentation/glucose_trends_screen_test.dart`

**Interfaces:**
- Consumes: Task 2 provider and data; `glucoseTagColor`, `glucoseContextLabel` (`glucose_row.dart`); the cloud-API message widget the list uses.
- Produces: `class GlucoseTrendsScreen extends ConsumerStatefulWidget`; route `/glucose/trends` named `RouterNames.glucoseTrends`.

ARB keys (en; zh equivalents): `glucoseTrendsTitle` "Glucose trends", `glucoseTrendsOpen` "Trends", `glucoseTrendsPeriodWeek` "1W", `glucoseTrendsPeriodMonth` "1M", `glucoseTrendsPeriodQuarter` "3M", `glucoseTrendsPeriodYear` "1Y", `glucoseTrendsPeriodAll` "All", `glucoseTrendsLastDays` "Last {days} days", `glucoseTrendsVsPrevious` "vs previous {days}", `glucoseTrendsAllSince` "All readings · since {date}", `glucoseTrendsAverage` "Average", `glucoseTrendsInRange` "In range", `glucoseTrendsTagAverage` "{tag} avg", `glucoseTrendsReadings` "Readings", `glucoseTrendsNoChange` "no change", `glucoseTrendsEmpty` "No readings in this period", `glucoseTrendsSetRange` "Set a target range", `glucoseTrendsDayTip` "Average {average}\n{low}–{high} · {count} readings", `glucoseTrendsChartLabel` "{period}: {count} readings, average {average}"; help: `helpGlucoseTrendsTitle`, `helpGlucoseTrendsSummary`, `helpGlucoseTrendsPeriodTitle`/`Body`, `helpGlucoseTrendsChartTitle`/`Body` (tap a point; tag colours; daily points for long periods), `helpGlucoseTrendsStatsTitle`/`Body` (compared with the period before; arrows show direction, not good or bad), and a glucose list help entry for the new Trends button (`helpGlucoseTrendsOpenTitle`/`Body`).

- [ ] **Step 1: Write the failing widget tests** (mount like `glucose_list_screen_test.dart`, Android theme unless stated; keys below are required):
  - `opens on 1M with a summary`: readings in the last 30 days → `find.text('Last 30 days')`, `find.text('Average')`, `find.byKey(Key('glucose-trends-chart'))` found.
  - `period buttons switch the window`: tap `Key('glucose-trends-period-week')` → `find.text('Last 7 days')`.
  - `changes show direction and amount`: current avg 6.4, previous 6.8 → text `▼ 0.4` under `Key('glucose-trends-change-average')`; previous empty → `—`.
  - `per-tag rows in tag order and colour`: fasting and after-meal readings → `Fasting avg` above `After meal avg`; the `Fasting avg` Text colour == `glucoseTagColor(GlucoseContext.fasting)`.
  - `no range shows a link that opens the range screen`: tap `Key('glucose-trends-set-range')` → `range screen` route text.
  - `empty period`: no readings → `No readings in this period`, no `Average`.
  - `All has no comparison`: tap `Key('glucose-trends-period-all')` → text starting `All readings · since`, no `vs previous`.
  - `iOS uses the sliding segmented control`: iOS theme → `find.byType(CupertinoSlidingSegmentedControl<TrendPeriod>)` found.
  - `list top bar opens trends`: on `GlucoseListScreen`, tap tooltip `Trends` → `GlucoseTrendsScreen` shown.
  - `has a help button`.

- [ ] **Step 2: Run** `flutter test test/features/glucose/presentation/glucose_trends_screen_test.dart` — Expected: FAIL.

- [ ] **Step 3: Implement.** `flutter pub add fl_chart`. Screen: period control (state field, default `TrendPeriod.month`), header row, `LineChart` in a `Semantics(label: glucoseTrendsChartLabel)` with key `glucose-trends-chart` — reading grain: dots coloured per point context, line split into one `LineChartBarData` per segment; day/week grain: average line plus low/high lines joined by `BetweenBarsData` (transparent low/high lines); target band: two horizontal transparent lines at range low/high (converted to unit) with `BetweenBarsData`, drawn first. Touch tooltips: reading → value, tag, date and time; day/week → `glucoseTrendsDayTip`. Summary rows keyed `glucose-trends-change-<average|inRange|tag-<wire>>`; In range row is the `glucose-trends-set-range` link when `range == null`. Chart height 240, 360 when width ≥ 720. Loading spinner; cloud API message as the list does.

- [ ] **Step 4: Run** the screen tests, then `flutter test test/features/glucose/` and `flutter test test/core/help/` — Expected: all pass. Run `flutter analyze` on changed files — no issues.

- [ ] **Step 5: Commit** `feat(glucose): trends chart screen`.
