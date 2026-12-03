# Glucose Report Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A read-only, document-style glucose report screen, opened from the glucose list beside Trends, for showing to a doctor.

**Architecture:**
- A pure `buildGlucoseReport` turns readings and a window into a
  `GlucoseReport` value. It reuses the Trends helpers (`readingsIn`,
  `trendStats`, `trendPoints`).
- A Riverpod family keyed by `TrendWindow` loads readings and builds the
  report plus chart data.
- `GlucoseReportScreen` draws a white "paper" sheet with a period picker
  above it.

**Tech Stack:** Flutter, Riverpod 3, GoRouter, gen-l10n (en/zh), fl_chart 1.3.2 (pinned).

**Spec:** `docs/superpowers/specs/2026-12-03-glucose-report-design.md`

## Global Constraints

- **Nothing is sent anywhere.** The report is built and shown on the device
  only.
- **Same numbers as Trends.** Average, % in range and tag averages must
  equal Trends' for the same window. Use `trendStats`; never recompute them.
- **Read-only document.** Nothing inside the sheet reacts to touch: no
  InkWell, GestureDetector, Dismissible or chart tooltips.
- **Presets:** 2 weeks = 14 days, 1 month = 30, 3 months = 91. Custom is at
  most 365 days and ends no later than today. The default is 1 month and is
  not remembered.
- **What the document shows:**
  - Drafts, reading notes and reading source are never shown.
  - The health card number is not shown.
  - The name comes from `selfContactProvider`'s `displayName`; the line is
    left out when that is null.
- **Sheet:** white with dark text in light and dark mode. On wide screens
  it is centred, at most 720 wide (`WideColumn(maxWidth: 720)`).
- **Report button:** in the glucose list top bar, right after Trends.
  - `adaptiveIcon(material: Icons.description_outlined, apple:
    CupertinoIcons.doc_text)`, tooltip `l.glucoseReportOpen`.
  - Hidden when `cloudUnavailable`.
  - Route `/glucose/report`, `RouterNames.glucoseReport`.
- **House rules:**
  - Icon buttons are `HmmIconButton`.
  - The new screen has a `HelpId` and a `HelpButton`.
  - ARB keys are appended as text to both `app_en.arb` and `app_zh.arb`;
    zh quotes are “”. Run `flutter gen-l10n`.
  - `dart format` takes file paths only, never directories.
- **Commit trailer:**
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`
  `Claude-Session: https://claude.ai/code/session_01ViGghZ3CB5NCKjJEJK7tuN`

## Review Focus

1. **Large text (1.5×) on a 390-wide iPhone.** The summary and the
   five-column table wrap or shrink with no RenderFlex overflow. Task 3
   test.
2. **Dark mode.** The sheet stays white, the text is dark and readable, and
   the chart is drawn with light colours. Task 3 test.
3. **Readings near midnight or after travel.** A row's day and the window
   both use `takenAt.wallDate`. A reading at 23:30 local belongs to that
   local day. Task 1 test.
4. **No target range set.** No % in range and no band counts; the Range
   column shows "—". mg/dL values are whole numbers. Task 1 and Task 3
   tests.
5. **A year of readings (about 2,000).** The screen builds only the visible
   rows (lazy), so opening a 365-day custom report stays smooth. Task 3
   test.

---

### Task 1: Report domain

**Files:**
- Modify: `lib/features/glucose/domain/glucose_trends.dart`. Add `==` and
  `hashCode` to `TrendWindow` (on `firstDay` and `lastDay`).
- Create: `lib/features/glucose/domain/glucose_report.dart`
- Test: `test/features/glucose/domain/glucose_report_test.dart`

**Interfaces:**
- Produces:
  - `enum GlucoseReportPreset { twoWeeks(14), month(30), quarter(91); final int days; }`
  - `TrendWindow reportPresetWindow(GlucoseReportPreset p, DateTime today)`:
    the last day is today's wall date, and the window is `p.days` long.
  - `TrendWindow customReportWindow(DateTime first, DateTime last, DateTime today)`:
    - dates are made wall days (`DateTime.utc(y, m, d)`);
    - `last` is clamped to today;
    - `first` is swapped with `last` when it comes after it;
    - a span over 365 days moves `first` to `last` − 364 days.
  - `TrendPeriod reportChartPeriod(int days)`: ≤ 14 → `week`, ≤ 30 →
    `month`, ≤ 91 → `quarter`, otherwise `year`. Only the chart's axis and
    grain use it.
  - `class GlucoseReportRow { final String id; final OffsetDateTime takenAt; final GlucoseValue glucose; final GlucoseContext? tag; final GlucoseBand? band; final bool firstOfDay; }`
  - `class GlucoseReport`, with fields:
    - `final TrendWindow window;`
    - `final GlucoseUnit unit;`
    - `final GlucoseRange? range;`
    - `final String? patientName;`
    - `final DateTime preparedAt;`
    - `final TrendStats stats;`
    - `final num? lowest, highest;`, display-rounded;
    - `final Map<GlucoseBand, int> bandCounts;`, empty without a range;
    - `final Map<GlucoseContext, int> tagCounts;`, in
      `GlucoseContext.values` order, only tags that occur;
    - `final List<GlucoseReportRow> rows;`, newest first;
    - `bool get isEmpty => stats.count == 0;`
  - `GlucoseReport buildGlucoseReport({required List<GlucoseReading> readings, required TrendWindow window, required GlucoseRange? range, required GlucoseUnit unit, String? patientName, required DateTime preparedAt})`

- [ ] **Step 1: Write the failing tests** in `glucose_report_test.dart`:
  - `presets end today and cover 14, 30 and 91 days`: `reportPresetWindow(GlucoseReportPreset.month, DateTime(2026,12,3,15))` has `firstDay == DateTime.utc(2026,11,4)`, `lastDay == DateTime.utc(2026,12,3)` and `days == 30`.
  - `custom window clamps to today, swaps, and caps at 365 days`:
    - `customReportWindow(DateTime(2026,12,10), DateTime(2026,12,20), today: DateTime(2026,12,3))` has `lastDay == DateTime.utc(2026,12,3)`;
    - first after last swaps them;
    - `customReportWindow(DateTime(2024,1,1), DateTime(2026,12,3), …)` has `days == 365`.
  - `TrendWindow equality`: two windows with the same days are `==` and have equal `hashCode`.
  - `report numbers equal trendStats`. For six readings in mmol/L with range 4.0–7.0:
    - `report.stats.average == trendStats(readingsIn(rs, w), range, unit).average`;
    - the same for `inRangePct` and `tagAverages`.
  - `lowest, highest, band and tag counts`:
    - readings 3.9, 5.0, 6.0, 8.2 (mmol/L, range 4–7) give `lowest == 3.9`, `highest == 8.2`, and `bandCounts == {below: 1, inRange: 2, above: 1}`;
    - with tags fasting ×2 and afterMeal ×1, `tagCounts == {fasting: 2, afterMeal: 1}`.
  - `drafts are left out; rows newest first with firstOfDay`. Two readings on Dec 2 and one on Dec 3, plus a draft:
    - `rows.map(id)` is `[dec3, dec2late, dec2early]`;
    - `firstOfDay` is `[true, true, false]`;
    - the draft id is absent.
  - `no range: no band counts, rows have null band` (Review Focus 4). `range: null` gives `bandCounts` empty, `stats.inRangePct == null`, and every `row.band == null`.
  - `mg/dL rounds lowest and highest to whole numbers` (Review Focus 4). Values 101.6 and 140.2 mg/dL give `lowest == 102` and `highest == 140`.
  - `a reading late in the local evening belongs to its local day` (Review Focus 3). A reading at 23:30 with offset −05:00 on Nov 30 is outside `TrendWindow(Dec 1 … Dec 3)` and inside `(Nov 30 … Nov 30)`.
  - `empty window: isEmpty and no rows`.
  - `reportChartPeriod`: 14 → week, 30 → month, 91 → quarter, 365 → year.

- [ ] **Step 2: Run** `flutter test test/features/glucose/domain/glucose_report_test.dart`.
  Expected: FAIL, because `glucose_report.dart` doesn't exist yet.

- [ ] **Step 3: Implement** the Interfaces above.
  - Rows use `readingsIn` (oldest first) reversed.
  - Values for lowest and highest are `displayRound(r.glucose.inUnit(unit).toDouble(), unit)`.
  - The band is `bandFor(r.glucose, range)`.

- [ ] **Step 4: Run** the same test, then `flutter test test/features/glucose`.
  Expected: PASS. The Trends tests still pass with the new `==`.

- [ ] **Step 5: Commit.** Run `dart format` on the three files, then:
  `git commit -m "feat(glucose): report domain (window, stats, rows)"`

### Task 2: Report state

**Files:**
- Create: `lib/features/glucose/states/glucose_report_state.dart`
- Test: `test/features/glucose/states/glucose_report_state_test.dart`

**Interfaces:**
- Consumes: Task 1, `glucoseRepositoryProvider`, `glucoseRangeProvider`,
  `glucoseDisplayUnitProvider`, `glucoseClockProvider`,
  `selfContactProvider`, `trendGrain` and `trendPoints`.
- Produces:
  - `class GlucoseReportData { final GlucoseReport report; final GlucoseTrendsData chart; }`
    - `chart.period = reportChartPeriod(window.days)`;
    - `chart.grain = trendGrain(chart.period, count, window.days)`;
    - `chart.previous = null`.
  - `final glucoseReportProvider = AsyncNotifierProvider.autoDispose.family<GlucoseReportNotifier, GlucoseReportData, TrendWindow>(GlucoseReportNotifier.new);`
  - `class GlucoseReportNotifier extends AsyncNotifier<GlucoseReportData> { GlucoseReportNotifier(this.window); final TrendWindow window; }`
    - Reload on `repo.changes()` like `GlucoseTrendsNotifier`, with the
      same generation and burst guard.
    - Fetch `readingsBetween(window.firstDay − 1 day, window.lastDay + 2 days)`.
    - `patientName` is `ref.watch(selfContactProvider)?.displayName`.
    - `preparedAt` is `glucoseClockProvider()`.

- [ ] **Step 1: Write the failing tests.** Use `FakeGlucoseRepository` and
  overrides as in `glucose_trends_state_test.dart`, with
  `selfContactProvider.overrideWithValue(...)`.
  - `builds the report and chart for the window`: 3 readings in a 30-day window give `report.stats.count == 3`, `chart.period == TrendPeriod.month` and `chart.points` not empty.
  - `matches Trends for the same 30 days`: `report.stats.average`, `inRangePct` and `tagAverages` equal `glucoseTrendsProvider(TrendPeriod.month)`'s `stats` with the same clock.
  - `name from the me contact, or null`: a self contact with displayName "Alex Chen" gives `report.patientName == 'Alex Chen'`; with no contact it is `null`.
  - `reloads when a reading is added`: add a reading through the fake repo, pump, and `stats.count` goes up by 1.

- [ ] **Step 2: Run** `flutter test test/features/glucose/states/glucose_report_state_test.dart`.
  Expected: FAIL, because the file doesn't exist yet.

- [ ] **Step 3: Implement** the Interfaces above.

- [ ] **Step 4: Run** the same test.
  Expected: PASS.

- [ ] **Step 5: Commit.** `git commit -m "feat(glucose): report state"`

### Task 3: Report screen (the document)

**Files:**
- Create: `lib/features/glucose/presentation/screens/glucose_report_screen.dart`
- Modify: `lib/features/glucose/presentation/widgets/glucose_trend_widgets.dart`.
  Add `final bool interactive` (default `true`) to `GlucoseTrendChart`.
  When false, set `LineTouchData(enabled: false)`.
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_zh.arb`
- Test: `test/features/glucose/presentation/glucose_report_screen_test.dart`

**Interfaces:**
- Consumes: Task 2 `glucoseReportProvider`, Task 1 windows and presets,
  `glucoseBandLabel`, `glucoseContextLabel`, `WideColumn`, and
  `isGlucoseCloudApiUnavailable` plus `GlucoseCloudApiMessage`.
- Produces: `class GlucoseReportScreen extends ConsumerStatefulWidget`.
  Later tasks rely on these keys:
  - `glucose-report-period-<twoWeeks|month|quarter|custom>`
  - `glucose-report-sheet`
  - `glucose-report-name`
  - `glucose-report-period`
  - `glucose-report-summary`
  - `glucose-report-chart`
  - `glucose-report-row-<id>`
  - `glucose-report-empty`
- **ARB keys** (English given; zh written by the implementer):
  - Title and periods:
    - `glucoseReportOpen` "Report"
    - `glucoseReportTitle` "Blood glucose report"
    - `glucoseReportPeriodTwoWeeks` "2 weeks"
    - `glucoseReportPeriodMonth` "1 month"
    - `glucoseReportPeriodQuarter` "3 months"
    - `glucoseReportPeriodCustom` "Custom"
    - `glucoseReportPeriodRange` "{first} – {last} ({days} days)", with `days` an int
  - Header lines:
    - `glucoseReportPrepared` "Prepared {date}"
    - `glucoseReportUnit` "Unit: {unit}"
    - `glucoseReportTarget` "Target range: {low}–{high} {unit}"
    - `glucoseReportNoTarget` "No target range set"
  - Summary:
    - `glucoseReportSummary` "Summary"
    - `glucoseReportCount` "Readings"
    - `glucoseReportAverage` "Average"
    - `glucoseReportInRange` "In range"
    - `glucoseReportLowest` "Lowest"
    - `glucoseReportHighest` "Highest"
    - `glucoseReportBands` "Below {below} · In range {inRange} · Above {above}", ints
    - `glucoseReportByTag` "By tag"
    - `glucoseReportTagLine` "{tag}: average {average} ({count})", with `count` an int
  - Table and empty state:
    - `glucoseReportReadings` "Readings"
    - `glucoseReportDate` "Date"
    - `glucoseReportEmpty` "No readings in this period"
  - Reuse the existing `glucoseTableTime`, `glucoseTableTag` and
    `glucoseTableRange`. The reading column is headed with `unit.wire`.

- [ ] **Step 1: Write the failing widget tests.** Mount `GlucoseReportScreen`
  with a `FakeGlucoseRepository`, a clock fixed at 2026-12-03 and a
  390×844 surface unless stated otherwise.
  - `opens on 1 month`: the `glucose-report-period` text contains "(30 days)", and the month segment is selected.
  - `2 weeks and 3 months change the period`: tap each; the period text shows "(14 days)", then "(91 days)".
  - `header shows name, unit and target`: with self contact "Alex Chen" and range 4.0–7.0 mmol/L, "Alex Chen", "Unit: mmol/L" and "Target range: 4.0–7.0 mmol/L" are all found.
  - `no me contact: no name line`: `glucose-report-name` findsNothing.
  - `summary and rows`: with three readings, the summary shows "Readings" and "3", plus the lowest and highest values. `glucose-report-row-<id>` is found for each, the newest first by dy.
  - `nothing in the sheet reacts to touch`:
    - InkWell, GestureDetector (excluding the scroll view's own) and Dismissible as descendants of `glucose-report-sheet` find nothing;
    - tapping a row leaves the route unchanged.
  - `chart is not interactive`: the `GlucoseTrendChart` under `glucose-report-chart` has `interactive == false`.
  - `no range: Range column shows — and no band line` (Review Focus 4).
  - `empty period`: `glucose-report-empty` is found, and the chart and rows find nothing.
  - `drafts never appear`: a draft reading's row key finds nothing.
  - `dark mode keeps a white sheet` (Review Focus 2). With `ThemeData(brightness: Brightness.dark)`, the sheet's decoration colour is `Colors.white` and a header Text's effective colour has luminance < 0.3.
  - `large text does not overflow` (Review Focus 1). With `MediaQuery` text scale 1.5 at 390 wide and five readings, `tester.takeException()` is null.
  - `a year of readings builds only visible rows` (Review Focus 5). Give 2,000 readings over 365 days through a custom window, set directly via a test hook or by overriding the provider. After the first pump, fewer than 100 `glucose-report-row-` widgets exist.
  - `iPad: sheet is centred and at most 720 wide`: at 1194×834 the `glucose-report-sheet` width is ≤ 720 and its centre x is about 597.
  - `Cloud API mode shows the unavailable message`.

- [ ] **Step 2: Run** `flutter test test/features/glucose/presentation/glucose_report_screen_test.dart`.
  Expected: FAIL, because the screen doesn't exist yet.

- [ ] **Step 3: Implement.**
  - **Layout:** `Scaffold(appBar: AppBar(title: l.glucoseReportOpen, actions: [HelpButton(helpId: HelpId.glucoseReport)]))`.
    - The body is `WideColumn(maxWidth: 720)` › `SafeArea(top: false)` ›
      a lazily built list: the picker, then the sheet's top (header,
      summary, chart, table header), then one item per row, then the
      sheet's bottom edge.
    - Each sheet item paints the white background and side borders, so
      together they read as one page.
  - **Period picker:**
    - Cupertino on iOS and macOS, SegmentedButton elsewhere, as in `GlucoseTrendsScreen._periodPicker`.
    - Custom opens `showDateRangePicker` with `lastDate` today and `firstDate` today − 5 years, then `customReportWindow`.
  - **Chart:** wrap it in `Theme(data: ThemeData.light(), …)` and call `GlucoseTrendChart(data: chart, interactive: false)` about 160 high.
  - **Times:** use `MaterialLocalizations.formatTimeOfDay` with `alwaysUse24HourFormatOf`. Dates use `DateFormat.MMMd` / `yMMMd` for the locale.
  - Add `HelpId.glucoseReport` to the enum now so this compiles. Its
    registry entry is added in Task 4.

- [ ] **Step 4: Run** the same test, then `flutter test test/features/glucose`.
  Expected: PASS.

- [ ] **Step 5: Commit.** Run `flutter gen-l10n`, `dart format` on the
  changed files and `flutter analyze` on them (clean), then:
  `git commit -m "feat(glucose): report screen"`

### Task 4: Entry button, route and help

**Files:**
- Modify: `lib/core/navigation/route_names.dart`. Add `glucoseReport`
  after `glucoseTrends`.
- Modify: `lib/core/navigation/glucose_routes.dart`. Add a
  `GoRoute(path: 'report', name: RouterNames.glucoseReport.name)` before
  `':id'`.
- Modify: `lib/features/glucose/presentation/screens/glucose_list_screen.dart`.
  Add the Report button right after the Trends `HmmIconButton`, under the
  same `!cloudUnavailable` condition.
- Modify: `lib/core/help/help_registry.dart`. Add a `HelpId.glucoseReport`
  case: title, summary, and entries Period (`Icons.date_range`) and
  Document (`Icons.description_outlined`).
- Modify: the ARB files. Add `helpGlucoseReportTitle`,
  `helpGlucoseReportSummary`, `helpGlucoseReportPeriodTitle` /
  `Body` and `helpGlucoseReportDocumentTitle` / `Body`. The bodies say:
  - the report is read-only;
  - it stays on this device;
  - it matches Trends.
- Test: `test/features/glucose/presentation/glucose_list_screen_test.dart`
  and `test/core/navigation/glucose_routes_test.dart`. If that routes test
  doesn't exist, add the route test to the list screen test.

**Interfaces:**
- Consumes: Task 3 `GlucoseReportScreen` and the `HelpId.glucoseReport`
  enum value.

- [ ] **Step 1: Write the failing tests:**
  - `Report button sits right after Trends and opens the report`:
    - on the glucose list (phone), the Report tooltip button's x is greater than Trends' and less than the next action's;
    - tapping it shows `glucose-report-sheet`.
  - `Report button is hidden in Cloud API mode`.
  - `report help lists Period and Document`: build `screenHelp(HelpId.glucoseReport, l)`; it has 2 entries with icons `Icons.date_range` and `Icons.description_outlined`.

- [ ] **Step 2: Run** the tests.
  Expected: FAIL.

- [ ] **Step 3: Implement** the edits listed under Files.

- [ ] **Step 4: Run** the tests, then the full `flutter test` (redirect the
  output to a file and read the tail) and `flutter analyze`.
  Expected: all pass, analyzer clean, and `icon_button_guard_test` passes.

- [ ] **Step 5: Commit.** `git commit -m "feat(glucose): Report button, route and help"`
