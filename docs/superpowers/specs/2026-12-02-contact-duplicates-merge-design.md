# Duplicate Contacts: Review and Merge

**Status:** approved in conversation 2026-12-02 (owner: "apply same logic to
all duplicates contact, and go ahead with plan").

## Intent

Sync can leave two copies of one person. The owner hit this with two "me"
contacts (one made on Android, one on iPhone). The fix in 3a68d85 silently
treats the newest one as "me". The owner wants the app to say so instead,
and to let them merge the two copies the way git merges a conflict:
choose per field, keep one contact, and drop the extra. The same applies to
every duplicate, not only "me".

## Goals

- Tell the user when duplicate contacts exist, on every device.
- A merge screen that shows two contacts side by side. Fields that match
  show once, different values let the user pick, and a field only one side
  has is kept.
- After a merge: one contact, and links to the dropped one (calendar
  appointments, tags) move to the kept one.
- "Not the same person" dismisses a pair for good, on every device.

## Non-goals

- Automatic merging. The user always decides.
- Merging more than two at once. A group of three is merged pair by pair.
- Duplicate detection in Cloud API mode. Contacts are unavailable there.

## Anti-goals

- Losing data: no value disappears unless the user unticks it.
- A link that points at a contact that no longer shows.
- Nagging: a dismissed pair never comes back.

## Approaches

1. **Silent rule (today, 3a68d85).** The newest "me" wins on read. This
   is safe but invisible, and it never removes the duplicate. It stays as
   the fallback until the user merges.
2. **Review and merge (chosen).** Detect duplicates, show a notice, and
   offer a two-column merge screen. This is more work but puts the user in
   charge, and it's what the owner asked for.
3. **Auto-merge by rule.** No UI, but it can't know which value is right,
   which is the owner's objection to approach 1.

## Design

### Which contacts count as duplicates (my call)

Only active contacts are compared. Two contacts are a candidate pair when
any of these holds:
- both are marked "me";
- they share a phone number: compare digits only, the last 10 digits when
  longer;
- they share an email, compared trimmed and case-insensitively;
- they have the same display name, trimmed, case-insensitive, with
  whitespace collapsed, and the name isn't empty.

A pair is skipped when either contact lists the other in `notDuplicateOf`.

### Storage (contact JSON, synced, unknown keys kept as today)

- `notDuplicateOf`: a list of contact ids, written to both contacts on
  "Not the same person".
- `mergedInto`: the kept contact's id, written on the dropped contact as
  it is deactivated. Contact detail for a merged id opens the kept
  contact, so an old link made on another device before the merge synced
  still lands on the right person.

### Where the user sees it

- **Contacts list:** a banner at the top, "N possible duplicates ·
  Review", opens Duplicates (`/contacts/duplicates`).
- **Settings profile row:** when two contacts are "me", it reads "Two
  contacts are marked as you · Review" and opens the merge screen for that
  pair.
- **Duplicates screen:** one row per pair, showing both names and why they
  matched (same phone, same email, same name, both "me"). Tapping a row
  opens Merge.
- **Merge screen** (`/contacts/duplicates/merge?a=<id>&b=<id>`):
  - A Keep switch at the top picks which contact survives, i.e. whose id
    stays. The default is the "me" one, else the one changed most
    recently.
  - Scalar fields (name parts, company, job title, department, website,
    birthday, relationship, notes, photo): a single row when equal or
    present on only one side. When they differ, there are two choices with
    a radio, defaulting to the kept side.
  - Phones, emails and addresses: the union, de-duplicated by the same
    normalisation as detection. Each has a checkbox, all ticked.
  - Hubs and tags: the union.
  - "Me": kept if either side was "me".
  - Actions: **Merge** and **Not the same person**.

### What Merge does, in order

1. Save the kept contact with the chosen values.
2. Union the tags onto the kept contact's note.
3. Re-point every calendar event whose `contact.contactId` is the dropped
   id to the kept id, keeping the stored name and phone.
4. Write `mergedInto` on the dropped contact and deactivate it (soft
   delete, as today).

Each step can be retried. When a step fails, the screen says the merge was
partly done, and the pair still shows in Duplicates so it can be re-run.

### What stays from 3a68d85

The read-time rule that keeps one "me" stays, so the app never shows two
"me" contacts before the user merges.

## Left to the builder

- Widget layout details, within the house rules (HelpId and HelpButton,
  HmmIconButton, platform-adaptive dialogs, en and zh ARB).
- Photo choice: when both have photos, pick one, and the other's vault
  file is left to the existing GC.
