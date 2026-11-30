# Driver's licence follows the health card (shared ID card part)

Status: approved by the owner 2026-11-30 ("looks okay, go ahead").
Tracker: #45 reusable photo-ID component (the licence half of it).

## Why

The health card shipped (main 1878ad9) with a flow the owner likes. It has a read view, then Edit. You tap Front or Back to scan that side. The phone fills the fields, and Renew replaces the old card. The driver's licence still has the older one-screen flow:
- view and edit are one screen;
- one Scan button takes both sides at once;
- tapping a slot takes a plain photo;
- nothing is read from the card.

The owner wants the licence to work the same way as the health card. Building it once as a shared part keeps the two cards from drifting apart, and the vehicle ownership scan (#105, on hold) can reuse it later.

## What the card carries (probe, 2026-11-30)

The owner scanned the back of their Ontario licence with the DEV probe.
- The probe found **one barcode, Code 39, 15 characters**, shaped `A99999999999999`. That is the licence number: 1 letter + 14 digits, printed `A1234-56789-01234`. The barcode holds no dates and no class.
- So the **number comes from the barcode** on the back. That read is exact, with no guessing.
- **Dates, class and province come from the printed text on the front**, read the same way as the health card. Ontario prints them next to labels: `4a ISS/DÉL`, `4b EXP`, `9 CLASS/CATÉGORIE`. Dates are usually `YYYY/MM/DD`, either below the label or beside it. A birth date (`3 DOB/DDN`) can sit in the same row as the others.

## Goals

**Read view** (`/licence`), built like the health card screen:
- the photos (a lock when protected photos are locked; tap a photo to see it full screen);
- the number with only the last 3 characters showing, and Copy;
- class, province, issue date and expiry date, with Expired in red;
- top bar buttons: Renew, Edit, Help;
- when there is no licence: an Add licence button;
- when loading or after an error, say so. Never show "no licence" in those cases.

**Edit** (`/licence/edit`, and Renew at `/licence/edit?renew=1`):
- Tap **Front** or **Back** to scan that side. The document scanner is used where there is one, otherwise the camera. The scan becomes that side's photo, and what it reads fills the form.
- Adding or editing fills only empty fields. Renewing replaces the number, class and dates. A field the scan couldn't read keeps its old value and is marked "Not read". It is never cleared, so the calendar reminder is never lost.
- A bin button removes a side's photo.
- A warning shows when Renew leaves the expiry date unchanged.
- A failed save says so. In Renew, scanning a new front drops the old back.
- **Removed:** the one-shot Scan button, the plain-photo path, and the **DEV probe** button (its file goes too; the barcode package stays, because the reader now uses it).

**Unchanged:**
- read on the phone only, never by AI (`DocAiPolicy.never`);
- photos are protected, and Face ID then PIN opens them;
- `/licence/show` (the hub opens it), and expiry on the calendar (`LicenceDatedSource`);
- the stored licence format (`DriverLicenceCodec`), so saved data is untouched.

**Shared ID card part** (`lib/features/id_card/`), used by both the licence and the health card. The health card keeps its behaviour, its keys and its tests:
- photo thumbnails for a read view (lock or image, tap to open);
- the full-screen viewer;
- the edit slot (tap to scan, bin to remove);
- form fields with the "Not read" hint;
- capturing one side;
- saving and deleting sensitive photos;
- masking the number;
- reading dates from card text (the health card's date reading moves here, with its tests).

## Non-goals

- Reading other provinces' or states' licences. The text reader is Ontario first, as the health card is; other cards just fill less.
- AI reading, or reading a name, address or birth date. These are deliberately not stored.
- A cloud API version of the licence (it is unavailable in cloudApi today; that stays).
- The vehicle ownership scan (#105).

## Anti-goals

- Losing or rewriting a saved licence. Old notes must load and save exactly as before.
- A scan that clears a field it couldn't read.
- Showing licence details anywhere but the phone's own screen. Nothing goes to a server, a log or AI.

## Approaches considered

1. **Shared ID card part** (chosen by the owner). Shared widgets and helpers, with thin licence and health card screens on top. It costs more now, but one fix serves both cards, and #105 can reuse it.
2. **Copy the health card screens for the licence.** Quicker now, but two copies to keep in step, which is how the two cards drifted apart in the first place.

## Decisions left to the builder

- Shared widget names and file split under `lib/features/id_card/`.
- A stable key scheme. The health card keeps its current keys; the licence gets new keys in the same pattern (`licence-…`), and the licence tests move to them.
- How the number is formatted when stored. A 15-character Ontario number is saved in the printed form `A1234-56789-01234`. Any other form is kept as read.
- Help entries for the new and changed screens, following the CLAUDE.md help rule.
