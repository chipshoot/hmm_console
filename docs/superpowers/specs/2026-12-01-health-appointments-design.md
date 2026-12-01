# Health appointments

Status: **approved by owner 2026-12-01** ("go ahead with the plan"). The owner chose rule B
("go with B").

This is step 4 of the health work. Built so far:
1. Hub + card
2. Notes and cases
3. Providers (Contacts and On hubs)

Next comes step 5, the case log and doctor report.

## Intent

- Doctor appointments should be easy to make and see from Health.
- **They are ordinary calendar appointments.** The calendar already has a
  place, a linked contact, Directions, Call, Message and reminders (since
  2026-11-29).
- Health adds three things:
  - which appointments are health ones;
  - a quick way to make one for a provider or a case;
  - a view of them on the hub and on the case.
- **Linking an appointment to a case** lets one "Attached to: ‹case›"
  filter find its notes and appointments together. Step 5 builds on this.

## Rule B: what counts as a health appointment (owner's choice)

An event is a health appointment when it is kind `appointment` and **one**
of these holds:
- it is linked to a health case; or
- its contact (`contact.contactId`) is a contact with a health role, or
  one on the Health hub.

Appointments without a linked contact or case don't show in Health.

## Approaches considered

- **Link to a case through the event note's parent** (chosen *(my call)*).
  - Calendar events are notes. Attaching the event note to the case
    (`parentNoteId`) is the same link notes use, so the "Attached to"
    filter and the Notes list's Health domain just work.
  - The event JSON doesn't change.
- **Store a case id in the event JSON.** Rejected: it's a second kind of
  link that the filter doesn't understand.
- **Event owners** (`EventOwner`, used by subsystem events such as
  insurance renewals). Rejected: owned events are managed by their
  subsystem, but a doctor appointment is the user's own event.

## Design

### Making one
- **+ New appointment** on the Health hub and on a case screen opens the
  existing event editor with kind Appointment already set:
  - **from a case:** linked to that case;
  - **from the hub:** no case. A **Case** row in the editor lets you pick
    one or none.
- **A Case row in the event editor** (appointments only):
  - it shows the linked case, or "None";
  - tapping it lists your cases, newest first, plus None;
  - it saves by re-parenting the event note.
  - Switching the event to General removes the case link on save, as it
    already removes place and contact.
- **Route:** `/calendar/event/new?kind=appointment&case=<caseId>`, and
  also `&contact=<contactId>`, which fills the contact (name and first
  phone), plus the place from the contact's first address when the place
  is empty.

### Health hub: Appointments section
- It sits after Providers. On wide screens, Logs, Providers and
  Appointments flow in the existing side-by-side layout *(builder's
  call)*.
- **Upcoming:** the next 3 health appointment occurrences (repeats
  expanded), from now on. Each row shows:
  - the date and time, the title, and the contact or place;
  - an "Upcoming" or "Today" mark.
- Tapping a row opens the event (`/calendar/event/<id>?at=…`).
- **Header:** "+ New" and "All ›", which opens `/health/appointments`.
- **Empty state:** "No upcoming appointments", plus a + New button.
- **Cloud API mode:** reads unavailable (the calendar isn't available
  there).

### All appointments screen (`/health/appointments`)
- **Upcoming:** all, soonest first.
- **Past:** the last 12 months, newest first.
- Each row shows the case name when the appointment is linked to one.
- "＋" for a new appointment, and a help entry.

### Case screen
- An **Appointments** block above its notes, with the case's linked
  appointments: upcoming first, then past. Each row opens the event.
- It has its own **+ New appointment**, which pre-links the case.

### Provider contact
- The contact page's existing actions stay.
- A new **New appointment** action shows on contacts with a health role,
  or ones on the Health hub. It opens the editor with that contact filled
  in *(my call)*.

### Data and sync
- No new fields. The case link is the event note's `parentNoteId`, which
  syncs with the note.
- Deleting a case already moves its children (including linked events) to
  the Health anchor. So an appointment whose case is deleted still counts
  as a health appointment when its contact qualifies, and otherwise drops
  out of Health. It is still in the calendar.

### House rules
- Help entries for the new section, the screen, the editor's Case row and
  the contact action.
- en and zh strings.
- `HmmIconButton` for icon buttons.

## Non-goals

- Booking with a provider.
- Visit summaries or results. Those are step 5.
- Notification Call and Directions buttons. That is calendar stage 2.

## Left to the builder

- How occurrences are computed: reuse `expandOccurrences`, with a 400-day
  window.
- Row layout and test structure.
