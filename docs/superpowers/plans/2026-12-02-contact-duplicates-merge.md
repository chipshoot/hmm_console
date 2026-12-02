# Duplicate Contacts: Review and Merge — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** The app finds duplicate contacts, including two "me" contacts,
tells the user, and lets them merge field by field or mark a pair as not
the same person.

**Architecture:**
- A pure detector and a pure merge builder in `contacts/domain`.
- A merge service that saves the kept contact, unions tags, re-points
  calendar events and deactivates the dropped contact.
- Two new screens under `/contacts/duplicates`, plus a banner on the list
  and a note on the profile row.

**Tech Stack:** Flutter, Riverpod 3, GoRouter, gen-l10n.

**Spec:** `docs/superpowers/specs/2026-12-02-contact-duplicates-merge-design.md`

## Global Constraints

- **Contact JSON:** gains `notDuplicateOf` (a list of contact ids) and
  `mergedInto` (a contact id). Each is written only when set. Unknown keys
  are kept as today.
- **Matching:**
  - phones compare digits only, the last 10 when longer;
  - emails compare trimmed and lower-cased;
  - names compare the display name trimmed, lower-cased, with whitespace
    collapsed, and only when it isn't empty;
  - both contacts marked "me" always match.
- **Only active contacts are compared.** A pair is skipped when either
  contact lists the other in `notDuplicateOf`.
- **The read-time single "me" rule from 3a68d85 stays.** The detector
  reads the raw stored self flags (see Task 1).
- **House rules:**
  - HelpId and `HelpButton` on new screens;
  - `HmmIconButton`;
  - en and zh ARB keys appended as text, with “” in zh;
  - `dart format` on files only;
  - the trailer, and the files never to stage.

## Review Focus

1. **Three copies of one person:** Duplicates lists every pair. After one
   merge, the pairs with the dropped contact disappear and the rest
   remain. *(Task 1)*
2. **A merge interrupted after step 1:** re-running it from Duplicates
   finishes it without duplicating phones or tags. *(Task 2)*
3. **A link to a merged contact arriving later by sync:** contact detail
   for the dropped id shows the kept contact. *(Task 3)*
4. **Keep switched to the other side:** the kept id is the chosen side's,
   and the chosen values still apply. *(Task 2)*
5. **Two "me" contacts:** the merged contact is "me", and the profile row
   notice is gone afterwards. *(Tasks 2 and 3)*

---

### Task 1: Model, codec and detector

**Files:**
- Modify:
  - `lib/features/contacts/domain/entities/contact.dart`: add
    `notDuplicateOf` (`List<String>`, default const []) and `mergedInto`
    (`String?`), with copyWith;
  - `lib/features/contacts/data/contact_codec.dart`: known keys, encode
    when non-empty, decode;
  - `lib/core/data/local/local_contact_repository.dart`: add
    `Future<List<Contact>> getContactsRaw()` to the interface and local
    impl. It returns active contacts **without** the single-self
    resolution, so the detector can see both "me" flags. The repository
    test fakes get it too.
- Create: `lib/features/contacts/domain/contact_duplicates.dart`:
  - `enum DuplicateReason { bothMe, phone, email, name }`
  - `class DuplicatePair { final Contact a; final Contact b; final Set<DuplicateReason> reasons; }`
  - `String normalizePhone(String)`, `String normalizeEmail(String)` and
    `String normalizeName(String)`
  - `List<DuplicatePair> findDuplicatePairs(List<Contact> contacts)`:
    - it uses index maps, so it isn't O(n²) for big address books;
    - each unordered pair appears once;
    - pairs are ordered with bothMe first, then by `a.displayName`.
  - `duplicatePairsProvider` (a FutureProvider in
    `contacts/states/contact_duplicates_state.dart`) reads
    `getContactsRaw()` and re-reads when `contactsStateProvider` changes.
- Test:
  - `test/features/contacts/domain/contact_duplicates_test.dart`
  - the codec test.

- [ ] **Step 1: Write failing tests**
  - **Codec:** `notDuplicateOf` and `mergedInto` round-trip, and are
    absent when unset.
  - **Matching:**
    - "+1 (416) 555-0100" matches "416-555-0100";
    - " Amy@X.com" matches "amy@x.com";
    - "amy  li" matches "Amy Li";
    - two "me" contacts give a pair with `bothMe`;
    - two contacts sharing phone and name give one pair with both
      reasons.
  - **Skipped:**
    - a pair where one lists the other in `notDuplicateOf`;
    - a deactivated contact;
    - empty names.
  - **Three copies (Review Focus 1):** three pairs.
  - **Raw read:** `getContactsRaw` returns both self flags after a sync
    duplicate; `getContacts` still returns one.
- [ ] **Step 2: Implement, then run the contacts tests.** Expected: PASS.
- [ ] **Step 3: Format and commit**
  `feat(contacts): find duplicate contacts`

### Task 2: Merge builder, merge service and dismissal

**Files:**
- Modify:
  - `lib/features/calendar/contract/i_calendar_repository.dart`: add
    `Future<List<CalendarEvent>> eventsWithContact(String contactId)`
    (live events whose `contact.contactId` matches). Implement it in
    `LocalCalendarRepository` over `_readable()`, and add it to every
    test fake that implements the interface.
- Create:
  - `lib/features/contacts/domain/contact_merge.dart`:
    - `enum MergeField { firstName, lastName, organizationName, englishName, company, jobTitle, department, website, birthday, relationship, notes, photo }`
    - `class MergeDraft { Contact kept; Contact dropped; Map<MergeField, bool> useDropped; Set<String> droppedPhones; Set<String> droppedEmails; Set<String> droppedAddresses; }`.
      The sets hold normalised keys of unticked items.
    - `List<MergeField> conflicts(Contact a, Contact b)` lists fields
      where both sides have values that differ.
    - `Contact buildMerged(MergeDraft d)`:
      - it keeps the kept id;
      - per field, the kept value unless `useDropped`, and a value only
        the dropped side has is taken;
      - phones, emails and addresses are a union de-duplicated by the
        normaliser, minus the unticked ones;
      - `hubs` is the union (null only when both are null);
      - `isSelf` is a || b;
      - `notDuplicateOf` is the union minus both ids;
      - `extraFields` from the dropped side, overlaid by the kept side;
      - `remindBirthday` is a || b.
    - `Contact defaultKept(Contact a, Contact b)`: the "me" one, else the
      newer `updatedAt`/stored date when available, else `a`.
  - `lib/features/contacts/states/contact_merge_service.dart`:
    - `Future<void> mergeContacts({required IContactRepository contacts, required ITagRepository tags, required ICalendarRepository? calendar, required Contact merged, required Contact dropped})`
      runs steps 1–4 of the spec in order. When `calendar` is null
      (unavailable), step 3 is skipped. Each step can run again safely.
    - `Future<void> markNotDuplicates(IContactRepository contacts, Contact a, Contact b)`
      adds each id to the other's `notDuplicateOf` and saves both.
- Test:
  - `test/features/contacts/domain/contact_merge_test.dart`
  - `test/features/contacts/states/contact_merge_service_test.dart`

- [ ] **Step 1: Write failing tests**
  - **`buildMerged`:**
    - equal fields stay as they are;
    - with `useDropped[company]` the dropped company is used;
    - a field only the dropped side has is filled;
    - phones "416-555-0100" and "+14165550100" give one;
    - an unticked dropped email is gone;
    - two "me" give `isSelf`;
    - hubs union.
  - **Keep switched (Review Focus 4):** with kept = b, the id is b's.
  - **Service, local repos with fakes:**
    - after a merge, `getContacts` has the merged contact and not the
      dropped one;
    - the dropped contact's `mergedInto` is the kept id;
    - an event with `contactId` of the dropped contact now names the kept
      id;
    - the tags of both are on the kept contact's note.
  - **Re-run (Review Focus 2):** the same merge run twice gives the same
    result, with no duplicate tags or phones.
  - **`markNotDuplicates`:** `findDuplicatePairs` no longer lists the
    pair.
- [ ] **Step 2: Implement, then run the contacts and calendar tests.**
  Expected: PASS.
- [ ] **Step 3: Format and commit**
  `feat(contacts): merge two contacts, or mark them not the same`

### Task 3: Screens, banner, profile row and redirect

**Files:**
- Create:
  - `lib/features/contacts/presentation/screens/contact_duplicates_screen.dart`:
    - rows `contact-dup-<aId>-<bId>` with both names and the reason text;
    - an empty state `contact-dup-empty`;
  - `lib/features/contacts/presentation/screens/contact_merge_screen.dart`:
    - Keep switch `contact-merge-keep-<id>`;
    - conflict rows `contact-merge-field-<field>` with radios
      `…-kept`/`…-dropped`;
    - list items with checkboxes `contact-merge-item-<kind>-<key>`;
    - `contact-merge-do` (Merge);
    - `contact-merge-not-same`.
    - After success it pops back to Duplicates with a snackbar. A failure
      shows "Merge partly done — try again".
- Modify:
  - `contact_routes.dart` and `route_names.dart`:
    - `duplicates` (`/contacts/duplicates`);
    - `duplicates/merge?a=&b=`;
    - both declared before `:id`.
  - `contacts_list_screen.dart`: a banner `contacts-dup-banner` when
    there is at least one pair, "N possible duplicates · Review".
  - `profile_row.dart`: when a `bothMe` pair exists, the subtitle "Two
    contacts are marked as you · Review", tapping into Merge for that
    pair.
  - `contact_detail_screen.dart`: when the loaded contact has `mergedInto`
    and the target exists, show the target instead (Review Focus 3).
  - help:
    - `HelpId.contactDuplicates` and `HelpId.contactMerge` with entries;
    - the list entry gains the banner.
  - the en and zh ARB files.
- Test:
  - `test/features/contacts/presentation/contact_duplicates_test.dart`
  - `test/features/contacts/presentation/contact_merge_screen_test.dart`
  - updates to the list, profile row and detail tests as needed.

- [ ] **Step 1: Write failing tests**
  - **Banner:**
    - the list with two "Amy Li" shows `contacts-dup-banner`, and tapping
      it opens Duplicates with one row;
    - no banner without duplicates.
  - **Merge screen:**
    - for differing companies, picking the dropped side then Merge saves
      that company;
    - the dropped contact is gone from the list, and Duplicates shows
      `contact-dup-empty`.
  - **Not the same person:** the row is gone, and stays gone after a
    reload.
  - **Profile row (Review Focus 5):** two "me" show the notice. After a
    merge the notice is gone and the merged contact is "me".
  - **Detail redirect:** `/contacts/<droppedId>` shows the kept
    contact's name.
  - **Help:** both new HelpIds resolve (existing help registry test).
- [ ] **Step 2: Implement, then run `flutter analyze && flutter test`.**
  Expected: all pass.
- [ ] **Step 3: Format and commit**
  `feat(contacts): review and merge duplicate contacts`
