# Health notes and health cases

Status: **approved by owner 2026-11-30** ("use Case, go ahead"). Approach A was chosen by
the owner in conversation ("yes go with A").

This is step 2 of 5 in the health work:

1. Hub + health card (shipped)
2. **Health notes**
3. Contacts
4. Doctor appointments
5. Record log + doctor report

## Intent

The owner groups health activity by an id. Each health note belongs to
exactly one of two places:

- **A health case**, such as "Annual exam 2026". Everything about that
  check-up should be findable with one filter.
- **Health in general**, such as "Changed family doctor".

This goes further than car notes, which only attach to a car. Step 5
builds on the same cases. Appointments and the doctor report will
attach to a case, so one filter finds the whole visit.

## Goals, non-goals, anti-goals

- **Goals:**
  - Write a health note, either general or for a case, from the Health
    hub.
  - Create, rename, re-date and delete health cases.
  - A case's screen lists its notes.
  - In the Notes list, all health notes appear under the Health domain.
  - The existing "Attached to: ‹case›" search token finds one case's
    notes, and can be saved as a smart filter.
  - Move a note between Health and a case from the note editor.
- **Non-goals (later steps):**
  - Case fields beyond title and date. Doctor, results and the report
    arrive in step 5.
  - Appointments attached to cases (step 4).
  - Contacts (step 3).
  - A note in two cases at once.
  - Cloud API mode. This works in local and cloudStorage modes only. In
    Cloud API mode the hub shows the section as unavailable, the same as
    the health card.
- **Anti-goals:**
  - A second note editor. Health notes are ordinary notes, with photos,
    PDFs, tags and protected items.
  - Health notes sent to any AI.

## Approaches considered

- **A. A case is a note, and health notes attach to it (chosen).**
  - The app's existing "a note attaches to one other note" link carries
    the grouping.
  - The Notes list already files an attached note under its parent's
    domain.
  - Search already has an "Attached to" token.
  - Cost: it brings a slice of step 5 forward.
- **B. A tag per activity.**
  - Rejected. A tag has no date, typos split a visit in two, and nothing
    enforces exactly one activity per note.
  - Step 5 would have to replace it.
- **C. A case-id field in each note's JSON with a new filter.**
  - Rejected. It duplicates the attach link and needs new query-engine
    support.

## Design

### Naming (owner, 2026-11-30)

- The app already has an **Activity** log, stored in catalog
  `Hmm.ActivityMan.Activity` and shown on the hub. Calling these
  "activities" too would put two different "Activity" items on the
  Health hub.
- So the thing a note belongs to is a **health case**:
  - stored in catalog `Hmm.HealthMan.Case`;
  - labelled "Case" in English and "事项" in Chinese (owner chose "Case", 2026-11-30);
  - step 5's "record log" and "record id" become the case log and case id.

### Data

- **The Health anchor:**
  - A new subsystem anchor note with key `health`. Its uuid is
    `hmm-subsystem-health` and its persisted subject is the English
    literal `Health`.
  - It is created by the existing `ensureSubsystemAnchor`, through a new
    `healthAnchorProvider` that `subsystemAnchorsProvider` also awaits.
  - The `subsystemLabel` mapping translates it to the Health label.
- **The domain link:**
  - The Notes list maps an anchor to a domain only when a catalog of that
    domain exists.
  - So whenever the Health anchor is created, the `Hmm.HealthMan.Case`
    catalog must exist too. Ensure it in the same call.
  - Without that, a general health note written before any health card
    or case would list under General.
- **A health case:**
  - One note in catalog `Hmm.HealthMan.Case`.
  - The note subject is the title.
  - The content is JSON `{"date":"yyyy-MM-dd"}`. Unknown keys are kept,
    as the licence codec does, so step 5 can add fields.
  - The case's `parentNoteId` is the Health anchor, so cases
    themselves list under Health.
- **A health note:**
  - An ordinary General note.
  - Its `parentNoteId` is either the Health anchor (a general health
    note) or a health case.
  - Both resolve to the HealthMan domain through the existing
    `effectiveDomain` logic: the anchor through `anchorDomainById`, a
    case through `targetsById`, because its catalog is HealthMan.
- **Repository:**
  - The usual interface plus a local implementation for health cases:
    list newest first by date, get, create, update and delete.
  - `repository_providers.dart` picks it by mode. Cloud API mode gets
    "unavailable", like the health card.

### Health hub

A new section below the existing rows, titled **Notes & cases**:

```
Notes & cases
  Health notes                 3  ›     (general notes: those attached
                                         to the anchor)
  + New case
  Annual exam 2026   2026-03-14   4 ›
  Knee physio        2025-11-02   2 ›
```

- **Health notes** opens a screen listing the anchor's notes, with "New
  health note". It reuses `AttachedNotesSection` and
  `/notes/new?parent=<anchorId>`, the same way `VehicleNotesScreen`
  works.
- Cases are listed newest date first. Each row shows its title, date
  and note count.
- **+ New case** opens the case form: a title (required) and a date
  (default today).

### Case screen (`/health/cases/:id`)

- The title and date at the top.
- In the top bar:
  - **Edit**, which opens the same form;
  - **Delete**;
  - Help.
- Below: the case's notes (`AttachedNotesSection`), with **New note for
  this case**.
- **Delete** *(my call)*:
  - It asks to confirm, because it is a permanent delete.
  - The case's notes are **not** deleted. They move to Health in
    general (re-parented to the anchor), and the confirmation says so:
    "Its 4 notes stay, under Health."

### Note editor

- The "Attach to subsystem" strip lists:
  - None;
  - Automobile;
  - Health;
  - each health case, shown as "Health › ‹title›", newest first.
- A note attached to a case shows that case as its current value.
  (Today a note attached to anything other than an anchor shows "None".)
- The strip's label "Attach to subsystem" is hard-coded English today.
  It gets localized while touching it *(my call)*.

### Notes list and search

- No query-engine changes. Health notes, cases and case notes all
  count and filter under Health.
- The existing ParentToken suggestions already offer parents. Cases
  appear there with their title, so "Attached to: Annual exam 2026" lists
  that case's notes.
- Saving that search makes a smart filter.

### House rules

- **Help:**
  - New HelpIds and entries for the Health notes screen, the case
    screen and the case form.
  - The Health hub's help gains the new section.
- **Strings:**
  - en and zh ARB keys, appended as text.
  - Chinese strings use “” quotes.
- **Controls:**
  - `HmmIconButton` for icon buttons.
  - Platform-branched dialogs.

## Settled after the builder check

- **Where a case can be deleted.** Cases are entity notes (G7):
  - `canDeleteFromNotes` is false for any non-General catalog, so the
    Notes list cannot delete a case.
  - `managePlaceFor` must route `Hmm.HealthMan.Case` to its own screen,
    the case screen. It never opens in the note editor.
  - So the case screen is the only place a case is deleted.
- **How a case is deleted** *(my call)*:
  - First its notes are re-parented to the Health anchor.
  - Then the case note is deleted the same way the repository deletes
    other entity notes. If that is the soft delete, a restored case
    comes back empty, and its notes stay under Health. That is accepted.
- **No case in the "Attach to subsystem" strip as a target of itself.**
  The strip lists only the anchors and cases. Cases never open in the
  editor, so a case can't be attached anywhere by hand.
- **The domain key matches.** `_normalizeDomainKey('HealthMan')` strips
  "Man" and lower-cases, giving `health`, which matches
  `hmm-subsystem-health`. A test pins it.
- **Cloud API mode** *(my call)*:
  - The Health anchor is created the same way the Automobile anchor
    already is in every mode, and Health shows in the strip like
    Automobile.
  - Only the hub's Notes & cases section reads "unavailable" there, as
    the health card does.
  - The generic Subsystems screen keeps showing anchors as it does now.
    No redirect.
- **The "Health notes" screen and count show General notes only:**
  - Cases are also children of the anchor, so this screen filters to
    General-catalog children.
  - In the Notes list, cases appear as entity rows under Health, like
    other entity notes.
- **A plain dropdown is fine for the strip** at personal scale.
- **A saved "Attached to" filter for a deleted case** shows the
  existing "removed" token label. That is accepted.

## What's left to the builder

- Widget layout details, route names, and test structure.
- How note counts are fetched for the case rows. The existing
  `attachedNotesProvider(id)` works per case and is fine at personal
  scale.
