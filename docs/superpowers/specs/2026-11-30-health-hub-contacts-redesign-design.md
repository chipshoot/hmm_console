# Health hub redesign and Contacts sidebar

Status: **draft for owner review, 2026-11-30.** Builder-check question answered: Make current swaps only for family doctor and dentist (owner chose A). The owner approved the
demo ("looks great, yes write this up as you suggested"). The demo is a
private artifact: "Health Hub Redesign" (five linked screens).

The work follows health step 2, "health notes and cases" (branch
`feat/health-notes`), and builds on it. It also absorbs step 3, "health
contacts".

## Intent

- **The hub grew as a flat list, and it won't scale.** More cases are
  coming, and so are more health logs (blood pressure and others). "New
  case" is an action, but today it sits as a row among the cases.
- **The owner wants:**
  - logs presented so more of them fit, with a way to show and hide the
    built-in ones;
  - cases that stay tidy as they grow;
  - a Providers section (family doctor, dentist, hospital…). A previous
    family doctor is replaced by the new one but stays in the contact
    list.
- **Providers are people already in Contacts.** Contacts should get a
  filter sidebar like Notes, with tags, so a user can organize business
  partners, co-workers and so on. Health providers are just one group.
  The hub only previews providers and jumps into Contacts with the
  health filter on.

## Goals, non-goals, anti-goals

- **Goals:**
  - A Health hub with four sections in this order:
    1. the health card;
    2. **Logs** as tiles;
    3. **Providers** as a preview;
    4. **Notes & cases**.
  - **Edit logs:** show, hide and reorder the built-in logs.
  - **All cases:** search, year filter, grouped newest first.
  - **Contacts sidebar** (a drawer on phones, docked on wide screens,
    like Notes) with All contacts, Groups and Tags.
  - **Tags on contacts**, reusing note tags.
  - **Health roles** on contacts, plus current/former and "show on Health
    hub". "Make current" swaps the provider for a role, and nobody is
    deleted.
  - The hub's "All ›" and press-and-hold open Contacts with Health
    providers selected.
- **Non-goals:**
  - New log types (blood pressure, weight, medication, sleep). Each is
    its own later step and joins the Edit logs list when built.
  - A person with two health roles at once.
  - A separate provider address book or provider detail screen.
  - Contact groups other than those from the relationship field. Users
    make their own groups with tags.
  - Cloud API mode for any of this. Contacts and health are local and
    cloudStorage only today.
- **Anti-goals:**
  - Duplicating contact details (phones, addresses) anywhere outside
    Contacts.
  - Losing a former provider's contact.
  - Any health data sent to AI.

## Approaches considered

- **Where providers live:**
  - **A. A role on the contact (chosen).** The existing relationship
    field is extended with health roles, and the health extras are
    stored on the contact.
  - B. A separate provider record that links to a contact. Rejected:
    Contacts already owns relationships, and two records per provider
    is more to keep in step.
  - C. A plain tag. Rejected: a tag can't say which provider is
    *current* for a role.
- **How Contacts is filtered:**
  - **A sidebar like Notes, with Groups and Tags (chosen).**
  - Rejected: a screen of providers inside the hub. It is a second
    contacts list.
- **Tags:**
  - **Reuse note tags (chosen).** A contact is a note, so storage, sync
    and Manage tags already exist.
  - Rejected: a separate contact tag system.

## Design

### Build 1: Contacts

**Relationship and groups**
- **New relationship categories:** `dentist`, `specialist`, `hospital`
  and `physio`. `doctor`, `pharmacy` and `insurer` already exist.
- **`doctor` is relabelled "Family doctor"** (家庭医生) *(my call)*. Its
  stored value doesn't change, so existing doctor contacts become family
  doctors. A specialist can be re-set by hand.
- **Groups** come from the category:

  | Group | Categories |
  |---|---|
  | Family | self, spouse, parent, child, family |
  | Health providers | doctor (family doctor), dentist, specialist, hospital, pharmacy, physio |
  | Insurance | insurer |
  | Friends | friend |
  | Other | other |

  Insurer moves out of today's "Providers" group into Insurance.
- **Unknown stored categories keep their raw value,** as the codec
  already does, and are listed under Other.

**Health extras on a provider contact**
- Stored in the contact JSON as known keys. Unknown keys are still kept.
  - `healthCurrent` (bool). Missing means current.
  - `healthStatusSince` (`yyyy-MM-dd`, optional). It is set when the
    status changes and shown as "Current · since Sep 2025" or "Former ·
    until Aug 2025".
  - `showOnHealthHub` (bool). Missing means **on** when the contact is
    current (see "Settled after the builder check").
- **They are synced with the contact.** So the hub's provider choice is
  the same on every device.
- **One-at-a-time roles (owner, 2026-11-30, option A):** only **Family
  doctor** (`doctor`) and **Dentist** (`dentist`). Specialist, Hospital,
  Pharmacy and Physio can have several current providers at once.
- **"Make current" on a former provider:**
  - **For a one-at-a-time role,** it first marks every *current*
    provider of that role as former, stamping today's date and setting
    `showOnHealthHub` to off. It then makes this one current, shown on
    the hub, with today's date. The Undo restores all of them.
  - **For the other roles,** it only makes this one current, shown on
    the hub, with today's date. Others stay as they are and are retired
    with "Mark as former".
- **"Mark as former"** sets it former, off the hub, with today's date.
- **Changing a contact's category away from a health role** clears the
  three keys.

**Sidebar**
- It follows `NotesSidebar`:
  - a drawer on phones;
  - docked at ≥ 1000 pt, with a top-bar button to hide it (per device);
  - each entry shows its count.
- **All contacts.**
- **Groups**, in the table's order. Under Health providers are its roles
  (only those that have contacts), plus a **Show former** switch.
  - The switch is per device.
  - Without it, former providers are hidden from Health and role
    filters.
  - Former providers always show under All contacts and under tags.
- **Tags**: the tags used on contacts, with counts, then **Manage
  tags…**, which opens the existing `/notes/tags` screen.
- **The active filter shows as a bar above the list,** with Clear.
  Search applies within the filter.
- **Grouping:** with Health providers selected, the list is grouped by
  role. Otherwise it is grouped by group, as today.
- **Deep link:** `/contacts?group=health`, and also
  `?role=<category>` and `?tag=<name>`. It selects that filter on open.

**Tags on contacts**
- **The contact edit screen** gets the note editor's tag field (pick or
  create). It saves through the existing note-tags call, so a tag change
  bumps the note and syncs.
- **The contact screen** shows the tags as chips.
- **Tags are shared with Notes.** A contact-only tag also appears in the
  Notes sidebar, and tapping it there lists the tagged contacts (as
  entity rows). This is accepted.

**Contact screen**
- **For health roles, a "Health" card:**
  - the role;
  - the status with its date;
  - a "Show on Health hub" switch (when current);
  - Mark as former / Make current ‹role›.
- **Other contacts show nothing extra** *(my call)*. The demo showed "Set
  a health role" there, but the relationship picker in Edit already does
  that.

### Build 2: Health hub

**Order:** health card, Logs, Providers, Notes & cases. It's one
scrolling page. On wide screens, Logs and Providers sit side by side
*(my call; the builder may keep one column if it reads better)*.

**Health card:** a compact row with the photo thumbnail, province,
masked number and expiry ("Expired" in red). Tapping it opens the card
screen.

**Logs**
- Tiles in two columns on phones, more on wide screens. A tile shows:
  - an icon and the name;
  - the latest value and its unit;
  - when it was taken;
  - a "+" for a quick add.
- Tapping a tile opens that log. Tapping "+" opens its add screen.
- **The logs today:**
  - Glucose: the latest reading in the user's display unit.
  - Activity: the latest activity's kind and duration.
- **With no entries yet,** the tile reads "No entries" and keeps its "+".
- **"Edit" opens Edit logs:**
  - a sheet with "On the hub" and "More logs";
  - a switch and a drag handle for each;
  - hidden logs keep their data.
- **The logs' choice and order are saved per device,** like the Home
  tiles.
- **Default:** all built logs are shown.
- **A dashed "+ Add a log" tile** also opens Edit logs. It shows only
  when some log is hidden.
- **Edit logs lists only logs that exist** *(my call)*. The demo's "Not
  built yet" entries were for illustration. Showing switches for
  features that don't exist would mislead. Each new log type registers
  itself in a small log registry and appears here once built.

**Providers**
- **The preview** lists contacts with a health role that are current and
  have `showOnHealthHub`, in role order (family doctor first).
- **Each row** shows a photo or initials, the role, the name and the
  phone, with Call and Directions buttons. Directions follows the
  contact's address and the existing maps split.
- **Tapping a row** opens the contact screen.
- **"All ›" in the header,** and press-and-hold on any row, open
  `/contacts?group=health`.
- **Empty state:** "Choose providers in Contacts", with a button to
  `/contacts?group=health`.
- **Cloud API mode:** the section reads unavailable, like the card.

**Notes & cases**
- **Header:** "Notes & cases", with a **+ New case** text button. It's
  no longer a row.
- **Health notes row:** unchanged, with its count.
- **The 3 newest cases,** then "All cases (N) ›" when there are more
  than 3.
- **All cases (`/health/cases`):**
  - search by title;
  - year chips (All, then each year that has cases);
  - grouped by year, newest first;
  - each row shows the date and note count;
  - "＋" in the top bar for a new case;
  - help entry.
  - Undated cases sit in a final "No date" group.

### House rules
- **Help:**
  - New HelpIds and entries: the Contacts sidebar, Edit logs, All cases.
  - Updated entries: the Health hub, the contact screen (Health card,
    tags) and the contact edit screen (tags).
- **Strings:** en and zh, appended as text, with “” in zh.
- **Controls:** `HmmIconButton` for icon buttons, and platform-branched
  sheets and dialogs.
- **Undo:** "Mark as former" and "Make current" move data, so they use
  `showUndoableAction` with an Undo.

## Settled after the builder check

- **Tags are not added to the `Contact` entity or codec** *(my call)*.
  - They stay on the contact's note, through the note-tags repository.
  - A side provider joins contacts to their tags. It feeds the contact
    screen's chips, the sidebar's tag counts (counting only contact
    notes) and the tag filter.
  - The edit screen saves tags with the existing note-tags call, which
    bumps the note so it syncs.
- **Contact notes already appear in the Notes list.** They show as
  entity rows under the Contacts domain (G7: `managePlaceFor` maps them
  to Contacts). So a tag shared with Notes listing contacts needs no new
  Notes work.
- **After the upgrade, existing providers show on the hub** *(my call)*.
  A missing `showOnHealthHub` reads as **on** for a current contact with
  a health role, so the Providers preview isn't empty. Switching it off
  writes `false`.
- **Show former also controls the sidebar counts.** When it's off, the
  Health providers and role counts exclude former providers. When it's
  on, they include them.
- **The demo's details are all written above.** Nothing visual is left
  that the text doesn't state.

## What's left to the builder
- Widget structure and how the drawer and docked sidebar code is shared
  with Notes (reuse it or copy its pattern).
- How the latest glucose and activity values are fetched for the tiles.
- Test layout.

## Revision 1 (owner, 2026-12-01): "On hubs" replaces current/former

The owner tried the build and simplified it. Approved: "yes go ahead, any
contact can be added".

- **A contact has an "On hubs" list** (`hubs`, a top-level key in the
  contact JSON, e.g. `["health"]`, synced).
  - Missing means never set. It reads as `["health"]` when the old rule
    would have shown the contact on the Health hub: a health role, not
    `healthCurrent: false`, and not `showOnHealthHub: false`. Otherwise it
    reads as empty.
  - Once a hub is switched, the list is written explicitly.
- **Any contact can be on any hub.** Health is the only hub today. Family
  and Work hubs later just add their id, and Contacts needs no other
  change.
- **The contact page** shows an "On hubs" card for every contact, with a
  switch per hub. It replaces the Health card.
- **Current/former is removed:**
  - Make current, Mark as former, the status line, the Current/Former
    labels and the sidebar's Show former switch all go.
  - The relationship's `healthCurrent`, `healthStatusSince` and
    `showOnHealthHub` stop being known keys, so they are kept untouched as
    unknown keys.
  - A former provider is noted in the contact's Notes field.
- **The roles stay:** Family doctor, Dentist, Specialist, Hospital,
  Pharmacy, Physio. They still drive the Health providers group, the role
  filters and the hub row label.
- **The Health hub's Providers section:**
  - It lists contacts on the `health` hub: health roles first in role
    order, then everyone else by name.
  - **+ Add** opens a picker of contacts not yet on the hub, with health
    providers first, then others.
  - The empty state opens the same picker.
  - "All" and press-and-hold still open `/contacts?group=health`.
