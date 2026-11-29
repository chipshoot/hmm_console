# Calendar: appointment events

Status: **draft for owner review** (2026-11-28). This is a small change, so
it has a short design.

## Intent

A calendar event in Hmm today has a title, notes, a time, repeats and
reminders. An appointment needs two more things when it comes up: **where**
it is and **who** it's with. You should be able to open directions or call
the office straight from the event, without searching for them.

This is the first piece of "typed reminders". Events get a **type**:
- **General**: today's event, e.g. "Check your blood sugar".
- **Appointment**: new in this design.
- **Task**: comes later. It overlaps with the smart reminder draft (#95) and
  will be decided when that draft is reviewed.

## Goals / non-goals / anti-goals

- **Goals:**
  - An appointment has a place and a contact.
  - One tap from the event screen opens Maps, starts a call or starts a
    message.
  - The reminder notification says where the appointment is.
- **Non-goals (this round):**
  - Call or Directions buttons on the notification itself (stage 2).
  - The Task type.
  - Travel time or "leave now" alerts.
  - A map preview, or turning addresses into coordinates. The app's address
    lookup needs a Hmm sign-in.
  - Cloud API mode. The calendar isn't available there.
- **Anti-goals:**
  - Breaking events on a device that runs an older build.
  - Losing what you typed when a linked contact is deleted.

## Approaches

1. **A type field on the event, plus optional appointment fields**, stored
   in the event note's JSON. *Recommended.*
   - It is one model and one editor, and synced events just carry the new
     fields.
   - Older builds keep fields they don't recognise (`extraFields`), so
     nothing is lost when an older device edits the event.
2. **An appointment as its own note linked to an event.**
   - This keeps events lean.
   - But it doubles the editing and syncing for two fields. Linked notes
     exist for things that already live elsewhere, like birthdays and
     insurance.
3. **No structure: detect addresses and phone numbers in the notes text.**
   - It is cheap.
   - But it can't fill the notification reliably or offer a contact picker,
     and it does nothing toward the Task type.

The owner chose typed events (option 1) in conversation on 2026-11-28.

## Design

### Data (event JSON, schema stays compatible)

- `kind`: `"general"` or `"appointment"`.
  - A missing or unknown value reads as **general**. An unknown value is
    kept as it is, so a future `"task"` survives an older build.
- `location` (appointment only, optional):
  - `{ "text": "Dr Lee Dental, 123 Main St, Toronto" }`. Free text, exactly
    as typed or picked.
- `contact` (appointment only, optional):
  - `{ "contactId": "…"?, "name": "Dr Lee", "phone": "+1 416…"? }`.
  - `contactId` links to someone in Hmm Contacts.
  - `name` and `phone` are a copy taken when you pick the contact (or what
    you type), so the event still shows them if the contact is deleted or
    hasn't synced to this device yet.
  - If the linked contact exists, the event screen shows the contact's
    current name and first phone number. *(my call)*
- **Switching an event back to General** drops `location` and `contact` when
  you save. *(my call: hidden data that comes back later is surprising)*
- **A repeating appointment** has one place and one contact for the whole
  series. You can't set a different place for a single date this round.

### Editor (event edit screen)

- **Type control** at the top: General / Appointment. The default is
  General.
  - It is a segmented control: Cupertino on iOS, Material
    `SegmentedButton` on Android.
  - It is hidden for linked events (birthdays, insurance, …), which keep
    their own type.
- **Appointment shows two more rows:**
  - **Location:** a text field. If a contact is linked and has addresses, a
    "Use contact's address" choice fills it in.
  - **Contact:** "Choose from Contacts" opens a picker over Hmm Contacts, or
    you can type a name and phone number. Linked contacts can be cleared.

### Event screen

- **Location row:** tap opens Maps with the text as the search.
  - iOS: Apple Maps (`https://maps.apple.com/?q=…`).
  - Android: `geo:0,0?q=…`.
  - This uses `url_launcher`, which the app already has.
- **Contact row:** shows the name, with **Call** (`tel:`) and **Message**
  (`sms:`) buttons when there's a phone number. Tapping the name opens the
  contact if one is linked.

### Notification and agenda

- **Notification body** for an appointment: `"<location> · <contact name>"`,
  either part omitted when empty.
  - An existing `reminderBody` set by a subsystem still wins.
  - The title stays "10:30 · Dentist".
- **Agenda row:** an appointment shows its location as the second line,
  shortened to fit.

### House rules

- Help entries for the new controls (type control, Location, Contact) go in
  the event editor and event screen help.
- Strings are in en and zh. The zh strings are unreviewed, as usual.
- Icon buttons use `HmmIconButton`.

## Left to the builder

- Exact layouts and icons.
- The contact picker's look (reuse the Contacts list where possible).
- How to shorten a long location in the agenda.
- Test structure.

## Stage 2 (not in this build)

**Call** and **Directions** buttons on the reminder notification itself:
- iOS uses notification categories and Android uses notification actions.
- The app sets up neither yet.
