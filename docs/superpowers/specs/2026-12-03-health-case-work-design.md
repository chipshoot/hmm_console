# Health step 5: case work — design

Status: the owner asked to "just dive in" (2026-12-03), so every decision
below is **my call** unless marked as the owner's. Tracker: #114. The
glucose doctor report was split out to #116 (done); PDF share is #115.

## Intent

A health case, such as "Annual exam 2026", should hold the whole matter in
one place, so the owner can open it before, during and after a visit. It
should hold what the case is about, the doctor, the glucose readings that
belong to it, the documents (lab results, referrals), and the notes and
appointments it already shows. Step 2 left "doctor, results and the
report" to this step.

## Today

- A case is one note in catalog `Hmm.HealthMan.Case`.
  - It holds a title (the note subject) and an optional date in
    `{"note":{"content":{"HealthCase":{...}}}}`.
  - Unknown keys are kept in `extraFields`.
- The case screen shows the title and date, the appointments, a New note
  button and the notes attached to the case.
- Notes already carry photos and PDFs. Sensitive items need Face ID or the
  PIN, and the note screen handles that.
- The glucose report (#116) takes any period. Its screen has a
  test-only `initialWindow`.

## Goals, non-goals, anti-goals

- **Goals:**
  1. **Case details:**
     - a short summary ("what it's about");
     - the doctor, linked to a contact on the Health hub;
     - open or closed.
  2. **Readings:** a case can have a glucose readings period. The case
     shows that period's summary and opens the doctor report for exactly
     that period.
  3. **Documents:** the case shows every photo and PDF on its notes in one
     place.
  4. **Cases list:** open cases first, then closed ones. The hub preview
     shows open cases only.
- **Non-goals:**
  - linking individual readings one by one;
  - a separate document store;
  - case PDF export (#115);
  - Cloud API mode, which cases don't support today;
  - case templates.
- **Anti-goals:**
  - A document view that shows a sensitive photo without Face ID or the
    PIN.
  - Case readings numbers that disagree with the report for the same days.
  - Losing case fields written by a newer build. Unknown keys stay
    preserved.

## Approaches

- **A. Extend the case note** (chosen).
  - New typed fields go in the existing `HealthCase` JSON.
  - Documents are read from the case's notes.
  - Readings are a date period that reuses the report state.
  - No new storage, and everything already syncs.
- **B. Link records to the case.**
  - Readings and document notes would point at the case, through a
    reading's parent note or a link table.
  - It is precise, but tedious: the owner would link dozens of readings by
    hand.
  - It also changes the glucose storage.
  - Rejected for now, though the period can still be narrowed later.
- **C. Copy files into a case document list** on the case note itself.
  - Rejected: it duplicates the vault handling the note editor already
    does, and splits documents across two places.

## The design

### Data (`HealthCase` + codec)

New optional keys in the `HealthCase` map. All are additive; older builds
keep them as unknown keys.

| Key | Type | Meaning |
|---|---|---|
| `summary` | string | What the case is about; blank is dropped |
| `doctorContactId` | string | Contact id of the doctor |
| `status` | `"open"` \| `"closed"` | Missing or unknown means open |
| `closedOn` | `yyyy-MM-dd` | Set when the case is closed, cleared when it reopens |
| `readingsFrom`, `readingsTo` | `yyyy-MM-dd` | Glucose period; both or neither |

- A period with only one end, or with the ends swapped, is read leniently:
  - one end only: no period;
  - swapped: sorted.

### Case form

- Fields, in this order:
  1. title;
  2. date;
  3. summary (multi-line);
  4. doctor;
  5. readings period;
  6. a Closed switch.
- **The doctor** is a row that opens a picker of contacts on the Health
  hub, with "None" to clear it.
  - It uses an action sheet on iOS and a bottom sheet elsewhere.
- **The readings period** is a row that opens the date-range picker, plus
  a clear button.
  - The range ends today at the latest and spans at most 365 days, using
    the report's rules (`customReportWindow`).
- **The Closed switch** is a Cupertino or Material switch by platform.
  - Closing the case sets `closedOn` to today; reopening clears it.

### Case screen (top to bottom)

1. **Header:**
   - title;
   - date;
   - a "Closed" label when closed;
   - summary;
   - the doctor row, which opens the contact. It is hidden if the contact
     is gone.
2. **Glucose readings card:**
   - **With a period:**
     - the period;
     - readings, average and % in range, from `glucoseReportProvider` for
       that window, so it matches the report exactly;
     - an Open report button that goes to
       `/glucose/report?from=yyyy-MM-dd&to=yyyy-MM-dd`.
   - **Without a period:** a "Set readings period" button, which opens the
     form.
   - **In Cloud API glucose mode:** the card is hidden.
3. **Appointments:** as today.
4. **Documents:**
   - every image and PDF on the case's notes, newest note first;
   - each shows a thumbnail (an image that isn't sensitive), or a lock
     icon (sensitive) or a PDF icon, plus the file name and the note's
     title;
   - a tap opens the note, which handles Face ID or the PIN and viewing;
   - with nothing yet, a hint says to add photos or PDFs to a case note.
5. **New note + Notes:** as today.

### Glucose report route

- `/glucose/report` accepts `from` and `to` query parameters
  (`yyyy-MM-dd`).
  - When both parse, the screen opens on that custom window, clamped by
    `customReportWindow`.
  - Otherwise it opens on 1 month as before.
- `initialWindow` stops being test-only.

### Cases list and hub

- **All cases:** open cases (newest first), then a "Closed" header and the
  closed cases.
- **Hub preview:** the 3 newest open cases. Each closed case row shows a
  "Closed" label.

### Copy and help

- New ARB keys in en and zh. zh quotes use “”.
- Help:
  - the case form help gains entries for summary, doctor, readings period
    and closed;
  - the case screen help gains entries for readings and documents;
  - each entry uses its control's icon.
- Icon buttons use `HmmIconButton` with localized tooltips.

## Left to the builder

- Exact layout and spacing; use existing card and section styles.
- Whether the readings card and documents are their own widgets in
  `health/presentation/widgets/`.
- How the doctor picker is shared with `hub_contact_picker.dart`, if at
  all.
