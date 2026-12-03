# Glucose report for the doctor — design

Status: approved by owner 2026-12-03. Tracker: new row (split out of
#114, health step 5). Future PDF share: #115.

## Intent

The owner shows their blood glucose to their doctor on the phone or iPad.
Trends (#89) is an interactive chart. The doctor needs something else: a
read-only page that looks like a professional document. It has a summary of
the readings and the list of reading numbers, with nothing to tap.

The owner's words (2026-12-03): "a summary of glucose reading and list of
reading number, read only no link just ready to show doctor as a
professional document". No printout or export is needed now. Sharing or
emailing the report as a PDF to a contact is a future feature, logged as #115.

The report is its own step, separate from health step 5. Step 5 (#114) keeps
the case work: case details, and linking readings and documents to a case.
The report is opened from the glucose list's top bar, beside the chart
(Trends) button.

## Goals, non-goals, anti-goals

- **Goals:**
  - A Report button on the glucose list, next to Trends.
  - A period the owner picks on the report screen: 2 weeks, 1 month,
    3 months, or custom dates.
  - A document-style page with a header, a summary, a small chart and every
    reading in the period.
  - It reads well on an iPhone held out to a doctor, and on an iPad.
- **Non-goals (later):**
  - PDF, print, share or email (#115).
  - A Report button on a health case, or a period tied to a visit. The owner
    chose a free period (option A).
  - Health step 5 case work (#114).
  - Cloud API mode. The button is hidden there, as Trends is.
- **Anti-goals (a failure even if it works):**
  - Numbers that disagree with Trends for the same days.
  - Anything in the document that reacts to a tap: links, swipes, menus,
    or chart tooltips.
  - The report sending data anywhere. It is built and shown on the device
    only.

## Approaches

- **A. A normal screen drawn as a document page.** This is the owner's
  choice (2026-12-03). It is an ordinary scrolling Flutter screen styled as
  a white sheet. It reuses the Trends calculations and chart. No new
  packages.
- **B. Build a real PDF now and show it in a viewer.** Rejected. It adds a
  PDF builder and a viewer package, and a fixed page that has to be pinched
  and zoomed on an iPhone. It also builds export work the owner doesn't need
  yet.
- **C. HTML in a web view.** Not considered further. It would duplicate the
  chart and not match the app.

Under A, the report's content is kept apart from how it is drawn. A pure
`GlucoseReport` value holds the content, and the screen draws it. #115 can
later turn the same value into a PDF.

## The design

### Where it opens

- The glucose list top bar gets a Report button, placed right after Trends.
  - Icon: `adaptiveIcon(material: Icons.description_outlined, apple:
    CupertinoIcons.doc_text)`.
  - Tooltip: "Report".
  - Hidden in Cloud API mode, like Trends.
- It opens the route `/glucose/report`, named `RouterNames.glucoseReport`.

### The screen

- **Top bar (app chrome, outside the document):**
  - title "Report";
  - a `HelpButton(HelpId.glucoseReport)`.
- **Period picker (app chrome, above the document):** 2 weeks | 1 month |
  3 months | Custom.
  - CupertinoSlidingSegmentedControl on iOS, SegmentedButton elsewhere, as
    on Trends.
  - Custom opens the platform date-range picker.
  - Default: 1 month (my call: it matches the default on Trends).
  - The choice is not remembered. Each visit starts at 1 month.
- **Document sheet:**
  - A white page with dark text in light and dark mode alike, because it
    stands in for paper. It has a thin border or shadow, and sits on the
    normal page background.
  - On wide screens it is a centred column, at most 720 wide (`WideColumn`).
  - Nothing inside it reacts to touch.

### The document

1. **Header:**
   - title: "Blood glucose report";
   - the owner's name, the display name of the "me" contact
     (`selfContactProvider`); the line is left out when there is no "me";
   - the period, e.g. "Nov 4 – Dec 3, 2026 (30 days)";
   - "Prepared Dec 3, 2026";
   - the unit;
   - the target range, or "No target range set".
2. **Summary:**
   - readings in the period;
   - average;
   - % in range (only with a range);
   - lowest and highest;
   - counts below, in and above the range (only with a range);
   - average and count for each tag that occurs.
   - Every value is in the display unit, at display precision.
3. **Chart:**
   - the Trends chart for the same window, about 160 high;
   - touch turned off, with no tooltips.
4. **Readings table:**
   - Columns: Date, Time, reading (headed by the unit), Tag, Range. The tag
     is "—" when there is none; the range is the band label ("Below", "In
     range", "Above"), or "—" without a range.
   - Newest first, with the date shown on the first row of each day.
   - Drafts are left out, as Trends leaves them out.
   - Source (Health or typed) is left out, because the doctor doesn't need
     it.
   - Reading notes are left out (owner, 2026-12-03: they are personal).
   - Times follow the device's 24-hour setting.
5. **Empty period:** the summary says "No readings in this period", and the
   chart and table are left out.

### Data

- **Pure function** in `lib/features/glucose/domain/glucose_report.dart`:
  `buildGlucoseReport({readings, window, range, unit, patientName,
  preparedAt}) → GlucoseReport`.
  - It reuses `TrendWindow`, `readingsIn` and `trendStats`, so the average,
    % in range and tag averages match Trends exactly.
  - It adds lowest and highest, per-tag counts, band counts, and the rows.
- **The window** is whole wall-clock days, as on Trends.
  - A preset ends today and covers 14, 30 or 91 days.
  - Custom covers any first and last day up to today, at most 365 days
    apart (my call: it keeps the table a sensible length).
- **State:** a provider family keyed by window, like `glucoseTrendsProvider`.
  - It reads `readingsBetween` with a day of padding, then filters by wall
    date.
  - It reloads when the repository changes.
  - It watches the range, unit and "me" contact.

### Copy, help, platform rules

- **ARB:** new keys in en and zh. zh quotes use “”.
- **Help:** `HelpId.glucoseReport` with a summary, plus entries for the
  period picker and the document, each using its own icon.
- **Icon buttons:** `HmmIconButton` with localized tooltips.

### Builder's calls (from the design review)

- **Chart data:** the report state builds a `GlucoseTrendsData` for its own
  window, with the grain picked from the reading count and day span as
  Trends does. A custom window has no `TrendPeriod`, so the grain function
  takes the day count. The numbers still match Trends; only the chart's
  grouping is chosen per window.
- **Provider key:** the family is keyed on a value type with equality, by
  adding `==` and `hashCode` to `TrendWindow` or with a small record.
- **Dark mode:** the chart sits inside a light `Theme`, so it stays
  readable on the white sheet.
- **Presets** are exactly Trends' day counts: 2 weeks = 14, 1 month = 30,
  3 months = 91 (`TrendPeriod.quarter`).

## Left to the builder

- Exact typography and spacing of the sheet, within "professional document".
  Use the app's text theme sizes; no new fonts.
- Whether the table is one lazily built list or a column. It must stay smooth
  with a year of readings: about 2,000 rows if the owner tests 6 times a day.
- How the chart's touch is switched off. Add a flag to `GlucoseTrendChart`,
  or wrap it in `IgnorePointer`.
