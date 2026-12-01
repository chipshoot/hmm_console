# Appointment Type, Location Details and Sheet Scan Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Calendar appointments get:
- a type (In person, Phone or Video) with a meeting link and note;
- Where inside and Arrive early;
- a main button that fits the type;
- type icons in Health lists;
- an on-device Scan sheet that fills an appointment from a hospital form.

**Spec:** `docs/superpowers/specs/2026-12-01-health-appointments-design.md`,
section "Revision 1".

## Global Constraints

- **Event JSON:**
  - `appointmentMode` is `inPerson`, `phone` or `video`. Missing or
    unknown reads as `inPerson`, and an unknown value is kept.
  - `location` gains `detail` (String) and `arriveEarlyMinutes` (int).
  - A new `meeting` holds `{"link": "...", "note": "..."}`.
  - Unknown keys are kept everywhere.
- **Arrive early options:** 0, 10, 15, 20, 30, 45 and 60 minutes. Display
  only.
- **On save, fields that don't fit the type are dropped:**
  - Phone drops `location` and `meeting`;
  - In person drops `meeting`;
  - Video drops `location`;
  - General drops all of them, as today.
- **Scan:** `DocAiPolicy.never`, on-device OCR only. It fills empty fields
  only, and nothing is sent to any AI.
- **House rules as in earlier plans:**
  - HelpId and `HelpButton`;
  - `HmmIconButton`;
  - en and zh ARB keys appended as text, with “” in zh;
  - `dart format` on files only;
  - the trailer, and the files never to stage.

## Review Focus

1. **An event JSON from before this build** (no `appointmentMode`,
   `location` with `text` only) reads as In person and round-trips
   unchanged. *(Task 1)*
2. **Switching Video to In person and back before saving** keeps the link
   typed. Saving as In person drops it. *(Task 2)*
3. **A Video appointment whose link isn't http(s):** Join is hidden
   instead of launching nonsense. *(Task 2)*
4. **A sheet with two dates** (e.g. a letter date and an appointment
   date): the date next to Appointment, Date or Time labels wins over the
   letter date. *(Task 3)*
5. **A sheet with no recognisable fields:** the snackbar says nothing was
   read, and the form is untouched. *(Task 3)*

---

### Task 1: Model, codec and reminder text

**Files:**
- Modify:
  - `lib/features/calendar/domain/appointment.dart`: add
    `enum AppointmentMode { inPerson, phone, video }`; `detail` and
    `arriveEarlyMinutes` on `AppointmentLocation`; and
    `class AppointmentMeeting { link, note, extraFields }`;
  - `calendar_event.dart`: `appointmentMode` (default `inPerson`) and
    `meeting` fields, with copyWith;
  - `calendar_event_codec.dart`;
  - `event_edit_state.dart`: `EventForm` gains `mode`, `locationDetail`,
    `arriveEarlyMinutes`, `meetingLink` and `meetingNote`. `buildEvent`
    applies the drop rules, and `fromEvent` reads them;
  - `appointmentReminderBody`.
- Test: `test/features/calendar/domain/appointment_mode_test.dart`.

**Reminder body rules:** there is no l10n in the reminder plan, so it uses
no new words.
- In person: `place · where inside`.
- Phone: `contact · phone`.
- Video: `contact · meeting link`.
- Empty parts are skipped.

- [ ] **Step 1: Write failing tests**
  - **Old JSON (Review Focus 1):** it round-trips unchanged and reads as
    `inPerson`.
  - **Video round trip:** a video event with a meeting link and note
    round-trips.
  - **Unknown mode:** `appointmentMode: "hologram"` is kept on encode.
  - **Location details:** `location.detail` and `arriveEarlyMinutes`
    round-trip.
  - **`buildEvent` drop rules:**
    - phone drops location and meeting;
    - video drops location;
    - in person drops meeting.
  - **Reminder body:** the text for each mode.

- [ ] **Step 2: Implement, then run the calendar tests.** Expected: PASS.

- [ ] **Step 3: Format the changed files and commit**

  `feat(calendar): appointment type, meeting link and location details`

### Task 2: Editor, event screen and Health list icons

**Files:**
- Modify:
  - `lib/features/calendar/presentation/widgets/appointment_editor.dart`:
    - type buttons `appointment-mode-<mode>`;
    - In person: Where inside `appointment-where-inside` and Arrive early
      `appointment-arrive-early`;
    - Video: link `appointment-meeting-link` and note
      `appointment-meeting-note`;
    - Phone: no place fields;
  - `event_detail_screen.dart`: the main action fits the type.
    - Join is keyed `event-join` and is shown only for an http or https
      link.
    - Where inside and Arrive early show on the screen.
  - `HealthAppointmentRow`: a type icon;
  - help entries for the editor and detail screens;
  - the ARB files.
- Test:
  - `test/features/calendar/presentation/appointment_mode_editor_test.dart`;
  - `test/features/calendar/presentation/event_detail_join_test.dart`.

- [ ] **Step 1: Write failing tests**
  - **Editor:**
    - choosing Video shows the link and note fields, and hides the
      address;
    - choosing Phone hides both;
    - switching Video, then In person, then Video keeps the typed link
      (Review Focus 2);
    - saving as In person drops it;
    - Where inside and Arrive early 15 save.
  - **Detail screen:**
    - a video event with an https link shows Join, which launches it;
    - a non-http link shows no Join (Review Focus 3);
    - an in-person event shows Where inside and Arrive early.
  - **Row icon:** the row shows the videocam icon for a video appointment.

- [ ] **Step 2: Implement, then run the calendar and health tests.**
  Expected: PASS.

- [ ] **Step 3: Format the changed files and commit**

  `feat(calendar): pick the appointment type; Join, Call or Directions`

### Task 3: Appointment sheet scan (on device)

**Files:**
- Create:
  - `lib/features/doc_scan/domain/appointments/appointment_sheet_type.dart`:
    `AppointmentSheetDraft` and `AppointmentSheetType` (`aiPolicy:
    never`, `sensitiveImages: true`, one page);
  - `lib/features/doc_scan/data/appointments/appointment_sheet_parser.dart`:
    `AppointmentSheetDraft parseAppointmentSheet(List<String> lines)` and
    `AppointmentSheetParserReader`.
- Modify:
  - `doc_scan_providers.dart`: `appointmentSheetTypeProvider`;
  - the event edit screen: a **Scan sheet** button
    (`appointment-scan-sheet`), Appointment kind only. It captures with
    `captureIdCardSide`, runs the pipeline, then fills only empty form
    fields and shows a snackbar;
  - help;
  - the ARB files.
- Test:
  - `test/features/doc_scan/data/appointments/appointment_sheet_parser_test.dart`;
  - the editor scan test.

**Draft fields:**
- `start` (DateTime)
- `title`
- `doctor`
- `phone`
- `address`
- `whereInside`
- `arriveEarlyMinutes`
- `mode`
- `meetingLink`
- `instructions`

The draft is empty when none of these are set.

- [ ] **Step 1: Write failing parser tests:**
  - **Full in-person letter:**
    - "Date: Monday, March 14, 2026" and "Time: 9:30 AM" give
      2026-03-14 09:30;
    - "Clinic: Fracture Clinic" gives the title;
    - "Dr. Sarah Wong" gives the doctor;
    - "Tel: (416) 555-0100" gives the phone;
    - "1 Hospital Rd, Toronto ON M5G 1X5" gives the address;
    - "Building B, 3rd Floor, Room 312" gives Where inside;
    - "Please arrive 15 minutes early" gives 15;
    - "Do not eat after midnight" goes into the instructions.
  - **Two dates (Review Focus 4):** a letter dated "November 28, 2026"
    and "Appointment Date: 2026-12-10 14:00" give 2026-12-10 14:00.
  - **Other date and time forms:** "14/03/2026" with "09h30", and "Mar 14,
    2026" with "14:30".
  - **Arrive by:** "arrive by 9:15" with a 9:30 start gives 15.
  - **Phone:** "telephone appointment" gives phone.
  - **Video:** "Virtual visit: https://zoom.us/j/123" gives video and the
    link.
  - **No fields (Review Focus 5):** unrelated text gives an empty draft.
- [ ] **Step 2: Write failing editor tests:**
  - a faked scan fills the empty fields, and the snackbar shows the count;
  - a field already typed is kept;
  - an empty draft shows "Couldn't read the sheet".

- [ ] **Step 3: Implement, then run `flutter analyze && flutter test`.**
  Expected: all pass.

- [ ] **Step 4: Format the changed files and commit**

  `feat(calendar): scan an appointment sheet on the phone`
