# Health Appointments Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Doctor appointments in Health:
- rule B decides which calendar appointments are health ones;
- a case link through the event note's parent;
- the hub's Appointments section and the All appointments screen;
- case screen appointments;
- and New appointment from the hub, a case or a provider contact.

**Architecture:**
- **Appointments stay calendar events.** An event's id is its note's uuid,
  so the case link is that note's `parentNoteId`, set with
  `IHmmNoteRepository.setParentNote`.
- **One Health provider** reads the events, applies rule B and expands
  occurrences with `expandOccurrences`.
- **The event editor** gains presets (kind, contact, case) and a Case row.

**Tech Stack:** Flutter, Riverpod 3, Drift, GoRouter, gen-l10n.

**Spec:** `docs/superpowers/specs/2026-12-01-health-appointments-design.md`

## Global Constraints

- **Rule B:** `kind == EventKind.appointment` AND (the event note's
  parent is a health case OR `contact.contactId` names a contact with
  `isHealthRole(category) || isOnHub(c, 'health')`).
- **The case link** is the event note's `parentNoteId` (the case's note
  id). No new event JSON.
- **Windows:**
  - the hub shows the next 3 upcoming occurrences;
  - All appointments shows every upcoming occurrence within the next 400
    days and the past 12 months;
  - the case screen shows all of the case's occurrences in that same
    window.
- **The new-appointment route** is `/calendar/event/new?kind=appointment`,
  with optional `&case=<caseNoteId>` and `&contact=<contactId>`. A
  contact preset fills the name, first phone, and first address as the
  place.
- **Switching an event to General drops the case link** on save, as it
  already does place and contact.
- **Cloud API mode:** the calendar throws `CalendarCloudApiUnavailable`,
  and the Health sections read unavailable.
- **House rules:**
  - HelpId and `HelpButton` on new screens;
  - `HmmIconButton` for icon buttons;
  - en and zh ARB keys appended as text, with “” in zh;
  - `dart format` on files only.
- **The trailer, and what never to stage, are as in earlier plans.**

## Review Focus

1. **An appointment linked to a case that was later deleted:** its note
   is re-parented to the Health anchor. It shows in Health only if its
   contact qualifies, and must never crash. *(Task 1)*
2. **A repeating appointment:** each occurrence is listed in time order,
   and a cancelled or moved occurrence follows the calendar's overrides.
   *(Task 1)*
3. **Editing an existing linked appointment** without touching the Case
   row keeps the link. *(Task 2)*
4. **A contact preset for a contact with no phone or address** fills just
   the name. *(Task 2)*
5. **Cloud API mode:** the hub's other sections still render, and
   Appointments says unavailable. *(Task 3)*

---

### Task 1: Health appointment rule, case link and providers

**Files:**
- Create:
  - `lib/features/health/domain/health_appointment.dart`
  - `lib/features/health/states/health_appointments_state.dart`
- Test: `test/features/health/states/health_appointments_test.dart`

**Interfaces (produces):**
- `class HealthAppointment { final CalendarEvent event; final Occurrence occurrence; final HealthCase? healthCase; }`
- `bool isHealthAppointment(CalendarEvent e, {required int? parentNoteId, required Set<int> caseIds, required Map<String, Contact> contactsById})`
- `final healthAppointmentsProvider = FutureProvider.autoDispose<List<HealthAppointment>>`:
  - every health appointment occurrence from now minus 365 days to now
    plus 400 days, sorted by start;
  - it reads `calendarRepositoryProvider`, `hmmNoteRepositoryProvider`
    (`getNoteByUuid(event.id)?.parentNoteId`), `healthCasesStateProvider`
    and `contactsStateProvider`;
  - contacts or cases that fail to load count as empty;
  - the calendar's Cloud API error propagates.
- `List<HealthAppointment> upcomingOf(List<HealthAppointment> all, DateTime now)`
  and `List<HealthAppointment> pastOf(List<HealthAppointment> all, DateTime now)`:
  upcoming means start ≥ now, soonest first; past means start < now,
  newest first.
- `final caseAppointmentsProvider = Provider.autoDispose.family<AsyncValue<List<HealthAppointment>>, int>`,
  which filters by `healthCase?.id == caseId`.
- `Future<void> setEventCase(IHmmNoteRepository notes, String eventId, int? caseId)`:
  sets the event note's parent to `caseId`, or detaches with null. When
  the note doesn't exist, it does nothing.

- [ ] **Step 1: Write failing tests**
  - **`isHealthAppointment`:**
    - a general event is false;
    - an appointment with no contact and no case is false;
    - an appointment whose parent is case 7 (in `caseIds`) is true;
    - one with `contactId` of a dentist is true;
    - one whose contact is a friend with `hubs: ['health']` is true;
    - one whose contact is a plain friend is false;
    - one whose parent is the Health anchor (not a case) with a friend
      contact is false (Review Focus 1).
  - **Provider (fake calendar, note, case and contact repositories):**
    - a weekly appointment for a dentist over 3 weeks yields 3
      occurrences in start order (Review Focus 2);
    - `upcomingOf` and `pastOf` split around `now`;
    - `healthCase` is filled for a linked event.
  - **`setEventCase`:** it sets and clears `parentNoteId` on the event's
    note, and an unknown event id is a no-op.

- [ ] **Step 2: Run them and confirm they fail.** Then implement, and run
  `flutter test test/features/health/states/health_appointments_test.dart`.
  Expected: PASS.

- [ ] **Step 3: Format the changed files and commit**

  `feat(health): which appointments are health ones, and case links`

### Task 2: Event editor presets and the Case row

**Files:**
- Modify:
  - `lib/features/calendar/presentation/screens/event_edit_screen.dart`:
    add `presetKind`, `presetContactId` and `presetCaseId` parameters,
    and the Case row for appointments;
  - `lib/core/navigation/calendar_routes.dart`: read the `kind`,
    `contact` and `case` query parameters;
  - help: an editor Case entry;
  - the ARB files.
- Test: `test/features/calendar/presentation/event_edit_case_test.dart`.

**Interfaces:**
- **Consumes:** Task 1's `setEventCase`, plus `healthCasesStateProvider`
  and `contactsStateProvider`.
- **Keys:** `event-case-row`, and `event-case-option-<id|none>` in the
  picker.
- **On save:** the event saves as today. Then, when the event is an
  appointment and the case was preset or touched, `setEventCase(id,
  caseId)` runs. When it is General and had a case, the link is cleared.

- [ ] **Step 1: Write failing tests**
  - **Contact preset:**
    `EventEditScreen(presetKind: appointment, presetContactId: 'li')`
    opens as an Appointment with contact "Amy Li", phone and place filled
    from the contact's first phone and address.
  - **Case preset:** saving with `presetCaseId: 7` links the event note
    to 7.
  - **Bare contact (Review Focus 4):** a contact with no phone or address
    fills only the name.
  - **Existing linked event (Review Focus 3):** editing the title and
    saving keeps parent 7. The Case row shows the case's title.
  - **Picking None:** detaches the event.
  - **Switching to General:** clears the link on save.
  - **Route:** `/calendar/event/new?kind=appointment&case=7&contact=li`
    builds the screen with those presets.

- [ ] **Step 2: Implement, then run the editor tests and all calendar
  tests.** Expected: PASS.

- [ ] **Step 3: Format the changed files and commit**

  `feat(calendar): appointment presets and a Case row`

### Task 3: Hub Appointments section and All appointments screen

**Files:**
- Create:
  - `lib/features/health/presentation/widgets/health_appointments_section.dart`
  - `lib/features/health/presentation/screens/health_appointments_screen.dart`
- Modify:
  - `health_hub_screen.dart`: the section goes after Providers;
  - `health_routes.dart` and `route_names.dart`: add
    `/health/appointments` (`RouterNames.healthAppointments`);
  - help: add `HelpId.healthAppointments` and a hub entry;
  - the ARB files.
- Test: `test/features/health/presentation/health_appointments_test.dart`,
  and update the hub test overrides.

**Interfaces:**
- **Keys:**
  - `health-appointments-new`, which pushes
    `/calendar/event/new?kind=appointment`;
  - `health-appointments-all`;
  - `health-appointment-<eventId>-<wireKey>`;
  - `health-appointments-empty`;
  - `health-appointments-unavailable`.
- **A row** shows the date and time, the title, and the contact name or
  place. It is marked "Today" when the occurrence is today. It pushes
  `/calendar/event/<id>?at=<originalStart.wireKey>`.
- **The screen** has an Upcoming section and a Past section (with headers
  only when they have rows). Each row shows its case title when linked.
  "＋" is keyed `health-appointments-screen-new`.

- [ ] **Step 1: Write failing tests**
  - **Hub:** with 5 upcoming appointments, 3 show soonest first, and "All"
    visits `/health/appointments`.
  - **New:** visits `/calendar/event/new?kind=appointment`.
  - **Empty state:** shows the empty row.
  - **Cloud API mode (Review Focus 5):** the provider throws
    `CalendarCloudApiUnavailable`, the section says unavailable, and the
    other hub sections still show.
  - **Screen:** upcoming come first, then past (newest first). A linked
    row shows its case title, and tapping a row visits the event route
    with `at=`.

- [ ] **Step 2: Implement, then run the health tests and
  `test/core/help/`.** Expected: PASS.

- [ ] **Step 3: Format the changed files and commit**

  `feat(health): appointments on the Health hub and an All appointments screen`

### Task 4: Case screen appointments, the contact action, and full verification

**Files:**
- Modify:
  - `health_case_screen.dart`: an Appointments block above its notes,
    with `health-case-new-appointment` pushing
    `/calendar/event/new?kind=appointment&case=<id>`;
  - `contact_detail_screen.dart`: a New appointment action
    (`contact-new-appointment`) for contacts with
    `isHealthRole || isOnHub(c, 'health')`, which pushes
    `/calendar/event/new?kind=appointment&contact=<id>`;
  - help entries;
  - the ARB files.
- Test:
  - `test/features/health/presentation/health_case_appointments_test.dart`;
  - `test/features/contacts/presentation/contact_new_appointment_test.dart`.

- [ ] **Step 1: Write failing tests**
  - **Case screen:** it lists the case's appointments (upcoming, then
    past), and "New appointment" visits the route with `case=<id>`.
  - **Contact page:** a dentist shows the New appointment action, which
    visits `…&contact=<id>`. A plain friend not on the hub doesn't show
    it.

- [ ] **Step 2: Implement, then run `flutter analyze && flutter test`.**
  Expected: all pass.

- [ ] **Step 3: Format the changed files and commit**

  `feat(health): case appointments and New appointment from a provider`
