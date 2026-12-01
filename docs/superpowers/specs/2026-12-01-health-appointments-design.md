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

## Revision 1 (owner, 2026-12-01): type, location details, scanning a sheet

Approved by owner 2026-12-01 ("Yes"). The owner asked for appointment types, a richer location, and scanning a
hospital appointment sheet, read **on the phone only (option A)**. This is
calendar-wide (any appointment), built on this branch before merge.

### Appointment type
- **A new optional event JSON key, `appointmentMode`:** `inPerson`,
  `phone` or `video`.
  - Missing or unknown reads as `inPerson`. An unknown value is kept, as
    `kind` already is.
- **Editor:** three buttons under Appointment: In person, Phone, Video.
  - **In person:** the address, with Where inside and Arrive early (see
    below).
  - **Phone:** no address fields. The contact's phone is the one to call.
  - **Video:** a **Meeting link** (any https URL) and a **Meeting note**
    (meeting ID, passcode, dial-in number) *(my call: a dial-in number
    goes in the note, not its own field)*.
  - Switching type keeps what was typed until save. Then fields that don't
    belong to the chosen type are dropped, as switching to General already
    does.
- **Event screen, main button:** In person gives Directions, Phone gives
  Call, Video gives **Join** (opens the link). The others stay as today.
- **Reminder text** leads with the type, e.g. "Phone appointment · Dr. Li"
  or "Video appointment · tap to join". The place is used only for
  In person.
- **Health hub and list rows** show a type icon: a place pin, a phone or a
  camera.

### Location details (In person)
- **`location.detail`** (optional free text) is shown as **Where inside**,
  e.g. "Building B, 3rd floor, Fracture Clinic, Room 312".
- **`location.arriveEarlyMinutes`** (optional int: 0, 10, 15, 20, 30, 45
  or 60) is shown as "Arrive 15 min early". It is display only and doesn't
  move reminders *(my call)*.
- Both show on the event screen and in the reminder body.
- Unknown location keys are kept.

### Scanning an appointment sheet (on device only)
- **Appointment editor (Appointment kind):** **Scan sheet**, which uses the
  camera, document scanner or a picked image *(PDF only if the existing
  on-device path supports it; otherwise images only)*.
- **A doc_scan type, `appointmentSheet`:** on-device OCR plus a
  pattern-based parser.
  - Its AI policy is **never** (nothing leaves the device), like the
    health card.
- **It reads:**
  - **Date and time:**
    - forms such as "Monday, March 14, 2026", "Mar 14, 2026", "2026-03-14"
      and "14/03/2026";
    - with time "9:30 AM", "09:30" or "9h30";
    - near labels: Date, Time, Appointment, Arrival.
  - **Title** comes from Clinic, Department, Service or Program (falling
    back to "Appointment").
  - **Doctor** comes from Dr., Physician, Provider or Practitioner. It
    fills the contact name when no contact is set.
  - **Phone:** the first phone number near Phone, Tel, Call or Questions.
  - **Address:** lines with a street pattern or a postal or ZIP code.
  - **Where inside:** Building, Floor, Level, Room, Suite, Wing, Clinic or
    Unit lines.
  - **Arrive early:** "arrive N minutes early" or "arrive by HH:MM"
    (converted to minutes before the start).
  - **Type:**
    - "telephone appointment" or "we will call you" gives Phone;
    - "virtual", "video", or a Zoom, Teams, Meet or Webex link gives
      Video, and the link fills Meeting link.
  - **Instructions:** lines with fasting, "do not eat", "bring", "wear",
    "parking" or "please arrive" are appended to the notes.
- **It fills empty fields only.** A snackbar says how many fields were
  filled, as other scans do. Everything is shown for review before save.
- **Keeping the scan** with the appointment is **not** in this revision:
  events have no attachments today *(my call; a later step)*.
- **Tuning:** the first build goes to the owner's devices. The owner scans
  real sheets, and patterns are tuned from what is missed, as with the
  health card's dates.

### House rules
- Help entries for the type buttons, Where inside, Arrive early and Scan
  sheet.
- en and zh strings.
- Nothing sent to any AI.
