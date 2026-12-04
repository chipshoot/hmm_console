# Health Case Work (Step 5) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a health case gains details (summary, doctor, open/closed), a
glucose readings period with a summary and a report link, and a Documents
view of its notes' photos and PDFs.

**Architecture:**
- New optional keys go in the existing `HealthCase` note JSON.
- The case screen reads three existing sources:
  - readings through `glucoseReportProvider(window)`;
  - the doctor through `contactsStateProvider`;
  - documents through `attachedNotesProvider(caseId)`.
- No new storage and no new packages.

**Tech Stack:** Flutter, Riverpod 3, GoRouter, gen-l10n (en/zh).

**Spec:** `docs/superpowers/specs/2026-12-03-health-case-work-design.md`

## Global Constraints

- **Storage:**
  - New keys are `summary`, `doctorContactId`, `status` (`open`|`closed`),
    `closedOn`, `readingsFrom` and `readingsTo`. Dates are `yyyy-MM-dd`.
  - Unknown keys are still preserved.
- **Readings:**
  - A period must have both ends, or it is ignored. Swapped ends are
    sorted.
  - It is clamped with `customReportWindow` (ends today at the latest,
    spans at most 365 days).
  - The case numbers come from `glucoseReportProvider` for the same
    window, so they equal the report.
- **Documents:**
  - Sensitive refs (`AttachmentRef.sensitive`) never show a thumbnail.
  - A tap opens `/notes/<id>`.
- **UI rules:**
  - Icon buttons are `HmmIconButton` with a localized tooltip.
  - Switches, sheets and pickers branch on `Theme.of(context).platform`.
  - zh quotes use “”.
  - New ARB keys are appended as text, with the matching en and zh entries
    added together.
  - Help entries use the control's own `Icons.*`.

## Review Focus

1. **Deleted or merged doctor contact:** the case still opens, and the
   doctor row is hidden. Covered by a test in Task 4.
2. **A stored period older than a year, or in the future** (written by
   another device): the card shows the clamped window, and its numbers
   equal the report for that window. Covered by a test in Task 1 (clamp
   helper) and Task 4.
3. **A sensitive photo on a case note:** the Documents section shows a
   lock icon, not the image. Covered by a test in Task 4.
4. **Closing, editing while closed, then reopening:** editing keeps
   `closedOn`, and reopening clears it. Covered by a test in Task 1 and
   Task 3.
5. **Cloud API glucose mode with a period set:** the readings card is
   hidden, and nothing else on the case breaks. Covered by a test in
   Task 4.

---

### Task 1: Case details in the model and codec

**Files:**
- Modify: `lib/features/health/domain/health_case.dart`
- Modify: `lib/features/health/data/health_case_codec.dart`
- Modify: `lib/features/glucose/domain/glucose_report.dart` (add
  `caseReadingsWindow`)
- Test: `test/features/health/data/health_case_codec_test.dart`
- Test: `test/features/glucose/domain/glucose_report_test.dart`

**Interfaces:**
- Produces `HealthCase` fields, all optional, with defaults:
  - `String? summary`
  - `String? doctorContactId`
  - `bool closed` (default false)
  - `DateTime? closedOn`
  - `DateTime? readingsFrom`
  - `DateTime? readingsTo`
- `copyWith` takes:
  - an `Object?` sentinel for each nullable field;
  - `bool? closed`.
- Produces `HealthCase withClosed(bool closed, DateTime today)`:
  - closing an open case sets `closedOn` to the date of `today`;
  - an already-closed case keeps its `closedOn`;
  - reopening clears it.
- Produces, in `glucose_report.dart`:
  `TrendWindow? caseReadingsWindow(DateTime? from, DateTime? to, DateTime today)`.
  - It returns null unless both ends are set.
  - Otherwise it returns `customReportWindow(from, to, today)`, which
    already sorts and clamps.

- [ ] **Step 1: Failing tests**
  - In `health_case_codec_test.dart`:
    - `'case details round-trip'`: encode, then `fromNote`, keeps summary,
      doctorContactId, closed, closedOn (2026-11-30), readingsFrom
      (2026-11-01) and readingsTo (2026-11-30). The status written is
      `'closed'`.
    - `'missing or unknown status is open'`: `{"status":"archived"}` gives
      `closed == false`, and `extraFields` has no `status`.
    - `'one-ended period is no period'`: only `readingsFrom` gives both
      ends null.
    - `'swapped period is sorted'`: from 2026-11-30 and to 2026-11-01 give
      from 2026-11-01.
    - `'blank summary is dropped'`: summary `'  '` encodes without a
      `summary` key.
    - `'known keys never leak into extraFields'`.
    - `'withClosed sets, keeps and clears closedOn'`:
      - closing on 2026-12-03 15:00 gives closedOn 2026-12-03;
      - closing again on 2026-12-05 keeps 2026-12-03;
      - `withClosed(false, …)` gives `closedOn == null`.
  - In `glucose_report_test.dart`, `'caseReadingsWindow'`:
    - null with one end;
    - Nov 1 to Nov 30 gives 30 days;
    - a future end clamps to today;
    - 2024-01-01 to today gives 365 days.
- [ ] **Step 2:** Run
  `flutter test test/features/health/data/health_case_codec_test.dart test/features/glucose/domain/glucose_report_test.dart`.
  Expected: they fail to compile because the fields and function are
  missing.
- [ ] **Step 3:** Implement the fields, the codec keys and
  `caseReadingsWindow`.
- [ ] **Step 4:** Run the same command. Expected: PASS.
- [ ] **Step 5:** Commit: `feat(health): case details in the case note`.

### Task 2: Report opens on a given period

**Files:**
- Modify: `lib/core/navigation/glucose_routes.dart`
- Modify: `lib/features/glucose/presentation/screens/glucose_report_screen.dart`
  (drop `@visibleForTesting` from `initialWindow`)
- Modify: `lib/features/glucose/domain/glucose_report.dart`
- Test: `test/features/glucose/domain/glucose_report_test.dart`
- Test: `test/features/glucose/presentation/glucose_report_screen_test.dart`

**Interfaces:**
- Produces
  `TrendWindow? reportWindowFromQuery(Map<String, String> q, DateTime today)`.
  - It parses `from` and `to` as `yyyy-MM-dd` and goes through
    `caseReadingsWindow`.
  - A missing or bad value gives null.
- Produces `String reportQuery(TrendWindow w)`, which returns
  `'from=2026-11-01&to=2026-11-30'`.
- The route builder calls
  `GlucoseReportScreen(initialWindow: reportWindowFromQuery(state.uri.queryParameters, DateTime.now()))`.

- [ ] **Step 1: Failing tests**
  - `'reportWindowFromQuery'`:
    - `{from: 2026-11-01, to: 2026-11-30}` gives a 30-day window;
    - `{from: bad, to: 2026-11-30}` gives null;
    - `{}` gives null.
  - `'reportQuery round-trips'` through `reportWindowFromQuery`.
  - In the screen test, `'route with from/to opens on that period'`: a
    router using the same builder expression at
    `/report?from=2026-11-01&to=2026-11-30` shows a period text containing
    `(30 days)`.
- [ ] **Step 2:** Run the two test files. Expected: compile failure.
- [ ] **Step 3:** Implement the two functions and the route.
- [ ] **Step 4:** Run the tests. Expected: PASS.
- [ ] **Step 5:** Commit: `feat(glucose): report opens on a period from the route`.

### Task 3: Case form fields

**Files:**
- Modify: `lib/features/health/presentation/screens/health_case_form_screen.dart`
- Create: `lib/features/health/presentation/widgets/health_doctor_picker.dart`
- Modify: `lib/features/health/states/health_cases_state.dart` (`create`
  takes the full `HealthCase`)
- Modify: `lib/core/help/help_registry.dart` (case form help entries)
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_zh.arb`
- Test: `test/features/health/presentation/health_case_screens_test.dart`

**Interfaces:**
- Consumes Task 1's fields and `withClosed`.
- Produces
  `Future<String?> showHealthDoctorPicker(BuildContext context, List<Contact> doctors, {String? current})`.
  - The caller passes contacts with `isOnHub(c, 'health')`, sorted by
    `displayName`.
  - The picker adds "None".
  - It returns the picked id, `''` for None, and null when cancelled.
- Produces `HealthCasesState.create(HealthCase c)`, which replaces
  `create(String title, DateTime date)`. Callers are updated.
- Keys: `health-case-form-summary`, `-doctor`, `-period`, `-period-clear`
  and `-closed`.

- [ ] **Step 1: Failing tests** (extend `_mount` with an override of
  `contactsStateProvider`):
  - `'form: summary and doctor save'`: type a summary, pick "Dr Li" from
    the doctor sheet, and save. The repo receives both.
  - `'form edit: shows the stored period and clearing it saves none'`.
  - `'form: Closed switch closes with today and reopening clears'`.
  - `'form: editing a closed case keeps closedOn'` (Review Focus 4).
  - `'form: the doctor picker lists only Health hub contacts'`.
  - The help registry test for the case form lists the new entries'
    icons:
    - `Icons.notes` for the summary;
    - `Icons.medical_services_outlined` for the doctor;
    - `Icons.date_range` for the period;
    - `Icons.check_circle_outline` for Closed.
- [ ] **Step 2:** Run
  `flutter test test/features/health/presentation/health_case_screens_test.dart`.
  Expected: FAIL.
- [ ] **Step 3:** Implement the form rows, the picker, the ARB keys
  (en+zh) and the help entries.
- [ ] **Step 4:** Run the file. Expected: PASS.
- [ ] **Step 5:** Commit: `feat(health): case form with summary, doctor, readings period and closed`.

### Task 4: Case screen details, readings card and documents

**Files:**
- Modify: `lib/features/health/presentation/screens/health_case_screen.dart`
- Create: `lib/features/health/presentation/widgets/health_case_readings_card.dart`
- Create: `lib/features/health/presentation/widgets/health_case_documents.dart`
- Modify: `lib/core/help/help_registry.dart` (case screen entries)
- Modify: the ARB files
- Test: `test/features/health/presentation/health_case_screens_test.dart`
- Test: `test/features/health/presentation/health_case_documents_test.dart`
  (new)

**Interfaces:**
- Consumes:
  - `caseReadingsWindow` and `reportQuery` (Tasks 1–2);
  - `glucoseReportProvider`, `isGlucoseCloudApiUnavailable`;
  - `contactsStateProvider`;
  - `attachedNotesProvider`;
  - `AttachmentImage`;
  - `HmmNote.attachments`, `AttachmentRef.sensitive`.
- Produces `HealthCaseReadingsCard(caseId, window)` and
  `HealthCaseDocuments(caseId)`.
- Produces the pure helper
  `List<CaseDocument> caseDocuments(List<HmmNote> notes)`.
  - `CaseDocument` is `{HmmNote note, VaultRef ref}`.
  - It includes the primaryImage, images and files that are a `VaultRef`.
  - Notes are ordered newest `lastModifiedDate ?? createDate` first, and
    each note's refs stay in order.
- Keys:
  - `health-case-closed`, `-summary`, `-doctor`;
  - `health-case-readings`, `health-case-readings-report`,
    `health-case-readings-set`;
  - `health-case-documents`, `health-case-doc-<i>`, `health-case-doc-lock`.

- [ ] **Step 1: Failing tests**
  - `'case screen shows Closed, summary and doctor; doctor opens the contact'`
    (route `/contacts/:id` recorded).
  - `'a missing doctor contact hides the row'` (Review Focus 1).
  - `'readings card matches the report for the same window'`: override
    the glucose providers as the report tests do. The count, average and
    % equal the report's. Open report pushes `/glucose/report?from=…&to=…`.
  - `'a period older than a year shows the clamped window'` (Review
    Focus 2).
  - `'no period: Set readings period opens the form'`.
  - `'Cloud API glucose mode hides the card'` (Review Focus 5).
  - `caseDocuments` unit tests:
    - order: newest note first;
    - includes the primaryImage, images and PDFs;
    - skips non-vault refs.
  - `'documents: a sensitive image shows a lock, not a thumbnail'` (Review
    Focus 3).
  - `'documents: tap opens the note'`; `'documents: empty shows the hint'`.
  - Help for `HelpId.healthCase` gains entries for readings
    (`Icons.show_chart`) and documents (`Icons.folder_outlined`).
- [ ] **Step 2:** Run the two test files. Expected: FAIL.
- [ ] **Step 3:** Implement the screen sections, widgets, ARB keys and
  help.
- [ ] **Step 4:** Run the two test files. Expected: PASS.
- [ ] **Step 5:** Commit: `feat(health): case screen with readings, documents and details`.

### Task 5: Open cases first; hub shows open cases

**Files:**
- Modify: `lib/features/health/presentation/screens/health_cases_screen.dart`
- Modify: `lib/features/health/presentation/widgets/health_cases_section.dart`
- Modify: the ARB files
- Test: `test/features/health/presentation/health_cases_screen_test.dart`

**Interfaces:**
- Produces the pure helper
  `({List<HealthCase> open, List<HealthCase> closed}) splitCases(List<HealthCase> cases)`,
  which keeps the input order.
- The `HealthCaseRow` shows a "Closed" label (key
  `health-case-row-closed-<id>`) for closed cases.

- [ ] **Step 1: Failing tests**
  - `'hub shows only open cases'`: 4 open and 2 closed newer cases give
    the 3 newest open cases.
  - `'All cases: closed ones under a Closed header after open ones'`.
  - `'a closed row shows Closed'`.
  - The existing year grouping and search tests stay green.
- [ ] **Step 2:** Run the file. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run the file, then the full `flutter test` and
  `flutter analyze`. Expected: all pass, with no analyzer issues.
- [ ] **Step 5:** Commit: `feat(health): open cases first, closed grouped`.
