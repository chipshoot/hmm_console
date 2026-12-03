# Health on Wide Screens Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** iPad-width layouts for the Health hub, the glucose list (table + summary) and the other health screens, with the phone layout untouched.

**Architecture:** One shared width rule in `lib/core/widgets/wide_layout.dart` (breakpoints + a centred max-width column that is a no-op below 720). Screens branch on `LayoutBuilder` width; below 720 they build exactly today's tree. The glucose summary reuses the Trends widgets and `glucoseTrendsProvider`.

**Tech Stack:** Flutter, Riverpod 3, fl_chart 1.3.2 (already pinned), gen-l10n (en/zh).

**Spec:** `docs/superpowers/specs/2026-12-03-health-wide-layout-design.md` (demo https://claude.ai/artifact/NmZm1F39Vy2ZVKLk7uKcMB)

## Global Constraints

- Below 720 pt available width nothing changes: same widgets, same keys, same padding (spec: "The phone layout works perfectly and must not change").
- Breakpoints: `kWideBreakpoint = 720`, `kWidePanelBreakpoint = 1000`, measured with `LayoutBuilder` (not device type).
- Max widths: hub 1100, glucose table 760, glucose panel 340 (gap 24), other health screens 720.
- Keep every existing key, action, swipe-to-delete with Undo, long-press menu and tap on glucose rows.
- Tag colours (`glucoseTagColor`) and band colours (`glucoseBandColor`) unchanged.
- New ARB keys appended as text to `app_en.arb` and `app_zh.arb`; zh strings use “”; regenerate l10n.
- Icon buttons only via `HmmIconButton`; screen help updated for any new control.
- Commit trailer exactly: `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>` / `Claude-Session: https://claude.ai/code/session_01ViGghZ3CB5NCKjJEJK7tuN`.

## Review Focus

1. Width exactly 719 / 720 / 999 / 1000 (Split View, Stage Manager) — each side of the line builds the right layout, no overflow. Test in Tasks 3 and 4.
2. Large text (textScaler 1.5) at 834 pt — table rows wrap or shrink, no RenderFlex overflow. Test in Task 3.
3. Empty glucose log and no target range on a wide screen — empty state shown centred, no panel or tiles; Range column shows "—". Test in Task 3.
4. Cloud API mode on a wide screen — the existing unavailable message, no summary provider errors surfacing. Test in Task 3.
5. Wide glucose row keeps swipe-left delete (Undo) and long-press menu. Test in Task 3.

---

### Task 1: Shared wide rule + centred column on the simple health screens

**Files:**
- Create: `lib/core/widgets/wide_layout.dart`
- Modify: `lib/core/widgets/screen_scaffold.dart` (optional `maxContentWidth`)
- Modify: `lib/features/health/presentation/screens/{health_appointments,health_cases,health_case,health_case_form,health_notes,health_card,health_card_edit}_screen.dart`, `lib/features/glucose/presentation/screens/{glucose_edit,glucose_range,glucose_trends}_screen.dart`
- Test: `test/core/widgets/wide_layout_test.dart`, one wide/narrow test added to `test/features/health/presentation/health_appointments_test.dart`

**Interfaces:**
- Produces: `const double kWideBreakpoint = 720; const double kWidePanelBreakpoint = 1000;` `bool isWideWidth(double w) => w >= kWideBreakpoint;` `class WideColumn extends StatelessWidget { const WideColumn({super.key, required this.child, this.maxWidth = 720}); }` — below 720 returns `child` itself; at 720+ returns `Align(alignment: Alignment.topCenter, child: SizedBox(key: const Key('wide-column'), width: min(maxWidth, available), child: child))`.
- `CommonScreenScaffold(maxContentWidth: double?)` — when set, wraps the (padded) body in `WideColumn(maxWidth: maxContentWidth!)`; null = today.

- [ ] **Step 1: Failing tests** — `wide_layout_test.dart`: `WideColumn` at width 719 has no `Key('wide-column')` and the child's width is 719; at 720 and 1194 the `wide-column` box is 720 wide and centred (left offset (1194-720)/2). `health_appointments_test.dart`: at 390×844 no `wide-column`; at 1194×834 a `wide-column` of width 720.
- [ ] **Step 2: Run** `flutter test test/core/widgets/wide_layout_test.dart test/features/health/presentation/health_appointments_test.dart` — Expected: FAIL (file/key missing).
- [ ] **Step 3: Implement** `wide_layout.dart`, the scaffold parameter, and pass `maxContentWidth: 720` from each listed health screen; wrap the three glucose screens' `body` in `WideColumn`. Trends keeps its own ≥720 chart-height rule (it sees exactly 720 inside the column). If `health_card_show_screen` is a full-screen photo viewer, leave it (ledger a ruling).
- [ ] **Step 4: Run** the same tests plus `flutter test test/features/health test/features/glucose` — Expected: PASS, no existing test changed.
- [ ] **Step 5: Commit** `feat(health): centred column for health screens on wide screens`

### Task 2: Make the Trends chart and summary reusable

**Files:**
- Create: `lib/features/glucose/presentation/widgets/glucose_trend_widgets.dart`
- Modify: `lib/features/glucose/presentation/screens/glucose_trends_screen.dart`
- Test: existing `test/features/glucose/presentation/glucose_trends_screen_test.dart` (must stay green unchanged)

**Interfaces:**
- Produces: `class GlucoseTrendChart extends StatelessWidget { const GlucoseTrendChart({super.key, required this.data, this.height = 240}); final GlucoseTrendsData data; }` and `class GlucoseTrendSummary extends StatelessWidget { const GlucoseTrendSummary({super.key, required this.data, this.onSetRange}); }` — moved from `_Chart` / `_Summary` with their helpers, same keys (`glucose-trends-chart` stays on the screen's wrapper, `glucose-trends-change-*` inside the summary).

- [ ] **Step 1:** Move the code; the screen uses the public widgets. Pure refactor, no behaviour change.
- [ ] **Step 2: Run** `flutter test test/features/glucose` — Expected: PASS (11 trends screen tests unchanged).
- [ ] **Step 3: Commit** `refactor(glucose): trends chart and summary as shared widgets`

### Task 3: Glucose list — table rows, portrait tiles, landscape panel

**Files:**
- Create: `lib/features/glucose/presentation/widgets/glucose_table_row.dart` (`GlucoseTableHeader`, `GlucoseTableRow`)
- Create: `lib/features/glucose/presentation/widgets/glucose_summary.dart` (`GlucoseSummaryTiles`, `GlucoseSummaryPanel`)
- Modify: `lib/features/glucose/presentation/screens/glucose_list_screen.dart` (`_content`)
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_zh.arb`, `lib/core/help/help_registry.dart`
- Test: `test/features/glucose/presentation/glucose_wide_layout_test.dart`

**Interfaces:**
- Consumes: `kWideBreakpoint`, `kWidePanelBreakpoint` (Task 1); `GlucoseTrendChart`, `GlucoseTrendSummary` (Task 2); `glucoseTrendsProvider(TrendPeriod)`.
- Produces: `GlucoseTableRow({required GlucoseReading reading, required GlucoseUnit unit, required GlucoseRange? range, required VoidCallback onTap, onMenu, onDelete})` — same callbacks/Dismissible behaviour as `GlucoseRow`, key `ValueKey('glucose-${id}')` from the caller, strip key `Key('glucose-tag-strip-<id>')`; columns: time 84, reading 150, tag flex, range 130, source 40, gap 12, min height 48; no range → "—" in the Range column.
- `GlucoseTableHeader()` key `Key('glucose-table-header')`.
- `GlucoseSummaryTiles()` key `Key('glucose-summary-tiles')`: week data — average with change, in-range % with change, Trends tile (pushes `RouterNames.glucoseTrends`).
- `GlucoseSummaryPanel()` key `Key('glucose-summary-panel')`, width 340: own period state 1W/1M/3M (keys `glucose-summary-period-<name>`, Cupertino segmented on iOS, SegmentedButton elsewhere), `GlucoseTrendChart(height: 160)`, `GlucoseTrendSummary`, Trends › link.
- ARB keys: `glucoseTableTime` "Time", `glucoseTableReading` "Reading", `glucoseTableTag` "Tag", `glucoseTableRange` "Range", `glucoseSummaryAverage` "{days}-day average", `glucoseSummaryInRange` "In range", `glucoseSummaryTrends` "Trends", `helpGlucoseSummaryTitle` "Summary (iPad)", `helpGlucoseSummaryBody` (one sentence: on wide screens the list shows a summary of recent readings; tap Trends for the full chart). Reuse existing keys where an identical string exists.

Layout in `_content` (data not empty): `LayoutBuilder` → `< 720` today's ListView exactly; `720–999` ListView inside `WideColumn(maxWidth: 760)`: range line, `GlucoseSummaryTiles`, header, day headers + `GlucoseTableRow`s; `≥ 1000` centred Row: table ListView (max 760) + 24 gap + `GlucoseSummaryPanel` (scrolls on its own). Empty data: today's empty ListView inside `WideColumn`, no tiles/panel.

- [ ] **Step 1: Failing tests** (`glucose_wide_layout_test.dart`, fake repo + 3 readings, one untagged, no range in one case):
  - `phone 390x844 keeps rows`: `find.byType(GlucoseRow)` 3, no `glucose-table-header`, no tiles, no panel.
  - `719 wide is still phone`: same as above.
  - `portrait 834x1194`: header 1, `GlucoseTableRow` 3, tiles 1, panel 0.
  - `landscape 1194x834`: header 1, panel 1, tiles 0; `glucose-summary-period-month` tap switches period (panel shows 30-day text).
  - `1000 wide shows panel`, `999 wide shows tiles`.
  - `no range shows dash`: Range column text "—".
  - `large text at 834 no overflow`: `MediaQuery(textScaler: TextScaler.linear(1.5))`, `tester.takeException()` is null.
  - `empty log wide`: empty text shown, no panel, no tiles.
  - `cloud api wide`: `GlucoseCloudApiMessage` shown, no panel.
  - `wide row swipe deletes with undo` and `wide row long press opens menu`.
- [ ] **Step 2: Run** `flutter test test/features/glucose/presentation/glucose_wide_layout_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** widgets, ARB keys (`flutter gen-l10n`), help entry under `HelpId.glucose`, `_content` branching.
- [ ] **Step 4: Run** `flutter test test/features/glucose` — Expected: PASS, existing list tests unchanged.
- [ ] **Step 5: Commit** `feat(glucose): table rows and summary on wide screens`

### Task 4: Health hub — two card columns

**Files:**
- Modify: `lib/features/health/presentation/screens/health_hub_screen.dart`
- Test: `test/features/health/presentation/health_hub_screen_test.dart`

**Interfaces:**
- Consumes: `kWideBreakpoint` (Task 1).
- Wide (≥ 720): `Key('health-hub-wide')` — centred, max 1100, a Row of two Expanded columns (gap 24) of cards (`Card` radius 14, zero elevation, surface colour, padding 4): left = `_CardRow`, `HealthLogsSection`, `HealthProvidersSection`; right = `HealthAppointmentsSection`, `HealthCasesSection`. No Dividers in the wide layout. Narrow: today's ListView exactly (the existing ≥720 side-by-side Row is replaced by the wide layout).

- [ ] **Step 1: Failing tests:** `phone keeps list` at 390×844: no `health-hub-wide`, the four Dividers present as today; `ipad landscape` 1194×834 and `ipad portrait` 834×1194: `health-hub-wide` present, `health-hub-card`, logs, providers, appointments and cases sections each found once, card's left edge < appointments section's left edge (two columns), no overflow; `719 is phone`.
- [ ] **Step 2: Run** `flutter test test/features/health/presentation/health_hub_screen_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** the wide branch.
- [ ] **Step 4: Run** `flutter test test/features/health` — Expected: PASS.
- [ ] **Step 5: Commit** `feat(health): two-column hub on wide screens`

### Finish

- [ ] `flutter analyze` clean; full `flutter test` green; `dart format` on changed files only.
