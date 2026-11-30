# Health hub, health card, and Face ID for protected photos

Status: **approved by owner 2026-11-30** (short design approved in
conversation; written up here).

Step 1 of 5 in the health work. The agreed order:

1. Health hub + health card (this design)
2. Health notes
3. Health contacts
4. Doctor appointments
5. Health record log + doctor report

Step 5 groups everything about one visit or check-up under a record id
(e.g. "Annual exam 2026") so it can be found with one filter.

## Intent

- The health side of the app has no home today. Glucose and Activity sit
  on the dashboard, and nothing holds the health card.
- The owner wants a Health hub like the Automobile hub, starting with the
  health card. The card gets:
  - its details and photos;
  - a scan that fills them in;
  - an expiry reminder;
  - renewal.
- Protected (sensitive) photos, such as the driver's licence and now the
  health card, ask for the vault PIN every time. The owner wants Face ID
  (or fingerprint) first, with the PIN only when that fails.

## Decisions (owner, 2026-11-30)

| # | Decision |
|---|---|
| D1 | A **Health hub** screen, reached from a Health tile on the dashboard, like the Automobile hub. |
| D2 | **One health card.** The app has one owner per workspace (settled 2026-09-11; not re-raised). |
| D3 | The card follows the **driver's licence** pattern: details, front/back photos in the protected (encrypted) vault, expiry on the calendar. |
| D4 | **Scan card** fills empty fields. It reads **on the phone only, never by AI**, because it is an ID card. |
| D5 | **Renew** = scan the new card. It replaces the old card's dates, version code and photos. **The old card is not kept.** The expiry reminder moves to the new date. |
| D6 | **Face ID / fingerprint first, then the vault PIN** whenever protected photos are locked. This applies everywhere protected photos are used, not only the health card. |

## Goals / non-goals / anti-goals

- **Goals:**
  - One place for health.
  - The card number and version code at hand, with photos.
  - A reminder before the card expires.
  - Quick renewal.
  - No PIN typing when Face ID works.
- **Non-goals (later steps):**
  - Health notes, contacts, appointments and the record log: their hub
    sections arrive with steps 2–5.
  - Family members' cards.
  - History of old cards.
  - Reading the card with AI.
  - Cloud API mode. The licence and vault are local/cloudStorage only;
    the hub shows the card section as unavailable there, the same as the
    licence.
- **Anti-goals:**
  - The card image or number sent to any AI or server outside the
    owner's own sync.
  - A scan overwriting typed values.
  - The device passcode appearing instead of the app PIN.
  - Losing the expiry reminder's custom times at renewal.

## Approaches

- **A. Follow the driver's licence (chosen).** There is one sensible way:
  the licence already solves storage, protected photos, the scanner and
  the linked expiry date. The card reuses each.
- **B. A generic "ID documents" module** for licence, health card and
  passport. It is more general, but it means reworking the licence, which
  works. It can be extracted later if more ID types arrive.

## Design

### Health hub

- **Route:** `/health`.
- **Dashboard:** a Health tile opens it. It is included in the home-tiles
  show/hide list (#94).
  - The Glucose and Activity tiles **stay** on the dashboard *(my call)*.
  - Glucose is a daily glance.
  - Activity covers more than health (reading, development), so hiding
    it behind Health would be wrong.
  - So no tile is removed, and no synced hidden-tile ids need migrating.
- **Help:** the hub has a HelpButton and a `HelpId`.
- **Sections, top to bottom:**
  - **Health card:** a summary row (province, number masked except the
    last 3 digits, "Expires ‹date›" or "Expired" in red). Tap opens the
    card screen. With no card yet, the row reads "Add health card".
  - **Glucose log:** opens the existing glucose list.
  - **Activity:** opens the existing activity log, filtered to health
    when the activity log supports that; otherwise the plain log *(my
    call)*.
- Later steps add Notes, Contacts, Appointments and Records sections.

### Health card

- **Stored like the licence:**
  - One note in its own catalog, `Hmm.HealthMan.HealthCard`, created on
    first save, never a second.
  - JSON keeps unknown keys, the same way the licence codec does.
- **Fields:**
  - province (defaults to Ontario, free text like the licence's
    jurisdiction);
  - health number;
  - version code;
  - issued date;
  - expiry date;
  - front photo and back photo (protected vault refs, sensitive).
- **Screens:**
  - **Card screen:** a read view like `licence_show_screen`. It shows the
    photos once unlocked, the number with copy, and the dates.
    - Top bar: Edit, Renew and Help.
  - **Edit screen:** like `driver_licence_screen`. It has the fields,
    Scan card, and photo replace/remove.
- **Expiry on the calendar:**
  - A new linked kind, `healthCardExpiry`, is supplied by a dated source
    like `licence_dated_source`.
  - Title "Health card expires".
  - Default reminder 30 days before, as for every linked date.
  - The user's reminder changes are kept when the date moves (the
    existing linked-dates rule).

### Scan card (on-device only)

- **Where:**
  - "Scan card" on the edit screen;
  - Renew (below);
  - Add when there is no card.
- **Capture:**
  - On iPhone/iPad it uses the document scanner (front, then back,
    like the licence).
  - On Android it uses the plain camera, front then back.
- **Reading:**
  - A new doc_scan type `healthCard`: `sensitiveImages: true`, AI policy
    never.
  - It uses the on-device parser only, over the Latin text recogniser.
- **Parser (Ontario first):**
  - Health number: 10 digits, often printed `1234-567-890` or
    `1234 567 890`.
  - Version code: 1–2 capital letters printed next to the number.
  - Dates: labels like "ISS"/"DÉL" (issued) and "EXP" (expiry), and
    `YYYY-MM-DD` or `DD-MMM-YYYY`.
  - Other provinces: whatever matches the same shapes; anything else is
    typed by hand.
- **Fill:** only empty fields. A snackbar says how many were filled, or
  "Couldn't read the card" (with "the form already matches" when it read
  values equal to the form, the lesson from the pink slip).
- **Photos:** the scanned front/back become the card photos (replacing
  empty ones; asking before replacing existing ones, except in Renew).

### Renew

- "Renew" on the card screen opens the scanner for the new card.
- The scanned values replace the old card's:
  - version code;
  - issued date;
  - expiry date;
  - number, if different;
  - front and back photos.
- The edit screen then opens prefilled for review. Save commits.
- **Fields the scan didn't read** *(my call)*:
  - They keep the old card's value, highlighted with "Not read from the
    card, check this".
  - If the expiry is still the old card's date at Save, the edit screen
    warns "The expiry date is still the old card's" (Save stays allowed:
    the user may know better).
  - Values are never cleared, so the expiry event and its reminder
    times are never lost.
  - If the scan reads nothing at all, the edit screen still opens with
    the new photos in place and the message "Couldn't read the card;
    check the details".
- **On save:**
  - The old photos are deleted from the vault after the write succeeds
    (the existing "delete after write" rule).
  - The linked expiry event moves to the new date and keeps its
    reminders.
- **Undo:** none (it's a review-then-save edit). Cancel leaves the old
  card untouched.

### Face ID / fingerprint, then PIN (all protected photos)

- **iOS:** add `NSFaceIDUsageDescription` to `ios/Runner/Info.plist`
  ("Hmm uses Face ID to unlock your protected photos, such as your
  driver's licence and health card."). Without it, iOS refuses Face ID
  and the app silently falls back to the PIN. That is the bug the owner
  sees today.
- **Biometric only:**
  - `LocalAuthBiometricGate` asks with `biometricOnly: true`, so a failed
    or cancelled Face ID returns to the app, which shows the vault PIN
    dialog (the existing fallback). It never shows the device passcode.
  - On Android this gives fingerprint, then PIN. `USE_BIOMETRIC` and
    `FlutterFragmentActivity` are already in place.
- **Prompt reason:** localized (en/zh), e.g. "Unlock your protected
  photos".
- **Unchanged:**
  - The vault still needs its PIN once after setup or reset, before
    Face ID can unlock it (the cached key).
  - Every unlock entry point already tries biometrics first:
    sensitive image, `ensure_vault_unlocked`, settings secure vault and
    the note editor.

### House rules

- Help entries on:
  - the hub;
  - the card screen (Renew, copy number);
  - the edit screen (Scan card, photos).
- en + zh strings.
- `HmmIconButton` for icon buttons.
- Cupertino on iOS, Material elsewhere.

## Left to the builder

- Hub layout and icons.
- Parser word lists beyond the shapes above.
- The exact masked number format.
- Test structure.
