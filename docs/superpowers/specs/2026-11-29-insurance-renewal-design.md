# Automobile insurance: renew a policy and scan the pink slip

Status: **draft for owner review** (2026-11-29).

## Intent

Each year the insurer sends a new pink slip (the proof-of-insurance card).
Renewing in Hmm today means typing a whole new policy, or editing the old
one and losing last year's term. Renewal should take one tap plus a scan:

- The new term starts from the old policy.
- The pink slip fills in what changed.
- The card photo is kept on the policy.
- The expiry reminder moves to the new term, keeping the reminder times
  you set.

## Decisions made (owner, 2026-11-29)

| # | Decision |
|---|---|
| D1 | **A new policy per term.** Renewing creates a new policy record. The old one is kept as history and marked ended. |
| D2 | **Approach A.** A **Renew** button on the policy opens a new-policy form filled in from the old one. **Scan pink slip** lives inside the form. |
| D3 | The thing scanned is the **pink slip** (proof-of-insurance card). |
| D4 | The card photo is kept on the policy the same way the gas log keeps a receipt (a "Keep card" switch). |

## Goals / non-goals / anti-goals

- **Goals:**
  - Renewing a policy takes one tap plus an optional scan, then Save.
  - The scan fills insurer, policy number, effective date and expiry date.
  - The renewed term's reminder keeps the old term's reminder times and Time
    Sensitive setting.
  - Old terms stay viewable, with their premium.
- **Non-goals:**
  - Matching a scanned card to a policy automatically (approach B). You
    always pick the policy you renew.
  - Reading the premium or coverage from the card. Pink slips don't carry
    them.
  - Renewal in Cloud API mode beyond what the policy form already supports
    there. Attachments and calendar reminders are not available in that
    mode today.
  - Vehicle registration renewal.
  - Hmm cloud AI reading pink slips. The Hmm server has no reader for them,
    so in that mode the phone reads, as it does for business cards.
- **Anti-goals:**
  - Two expiry reminders for the same car after a renewal.
  - Losing the reminder times you set on the old policy.
  - A scan that overwrites what you have already typed.
  - Renewing the wrong car without warning.

## Approaches

- **A. Renew button on the policy, scan inside the form.** *Chosen.* You
  always say which policy is being renewed, so a misread or changed policy
  number can't attach the renewal to the wrong policy. The Scan button
  also comes for free on the plain new-policy form.
- **B. Scan first from the vehicle's policy list.** The app matches the
  scanned policy number to a policy, or creates a new one if none matches.
  It is one tap shorter, but it guesses wrong when the insurer changes the
  number at renewal.
- **C. Both.** More surface for little gain. B can be added later on top of
  A.

## Design

### Renew

- **Where:**
  - A **Renew** action on each policy, on the policy's edit screen and in
    the policy list row.
  - Offered for any policy that is active or ended within the calendar's
    90-day grace window.
  - Policies already renewed show "Renewed" instead (see *Linking terms*).
- **The form:** Renew opens the existing policy form in create mode,
  filled in from the old policy:

  | Field | Copied from the old policy? |
  |---|---|
  | provider, policy number | copied |
  | coverage, deductible | copied |
  | currency | copied |
  | agent contacts | copied |
  | premium | copied (you correct it; most renewals change it) |
  | effective date | old policy's expiry date |
  | expiry date | new effective date plus the old term's length, in whole months when the old term was whole months (12 → 12), otherwise in days |
  | notes, attachments | not copied |
  | active | on |

- The form's title says "Renew policy". A line under it names the old term
  ("Renewing ‹provider› ‹old effective› – ‹old expiry›").
- **On Save:**
  1. The new policy is created, linked to the old one (see *Linking
     terms*).
  2. The old policy keeps its `isActive` flag. The car is still insured
     under it until its expiry date. It counts as **renewed** because a
     newer term links to it.
  3. A renewed policy no longer puts an expiry entry on the calendar. The
     dated source skips any policy that a newer term links to, so the
     existing linked dates rule removes the old entry.
  4. The new policy's calendar entry is created with the old entry's
     reminders and Time Sensitive setting (see *Reminder carry-over*).
  - Cancel changes nothing.
- **Which term is "current"** *(my call)*:
  - It stays date-based, as today (`isCurrentlyActive`). Between the
    renewal and the old expiry date, the old term shows as current and the
    new one as "Starts ‹date›".
  - On the effective date, the new term becomes current. Nothing has to run
    for that to happen.
  - `getActivePolicy` is unchanged.
- **Renew is offered** on a policy that no newer term links to and whose
  expiry is in the future or within the 90-day grace window, whatever its
  `isActive` flag. A policy switched off by hand can still be renewed.
  *(my call)*
- **The car's own insurance fields** *(my call)*:
  - The vehicle record also has `insurancePolicyNumber` and
    `insuranceExpiryDate`. Save updates each of them to the new term's
    value when it was empty or equal to the old policy's value.
  - A value you set to something else is left alone.
- **Undo:** a snackbar ("Policy renewed", Undo).
  - Undo deletes the new policy and restores the car fields it changed.
  - The old policy, no longer renewed, gets its calendar entry back through
    the same rule.
  - Follow the app's `showUndoableAction` rule.

### Linking terms

- The new policy stores `renewedFrom`: the old policy's **note uuid**,
  as an optional field written only when set. *(my call)*
  - Local note ids differ between devices; sync matches notes by uuid.
  - The old policy itself is not changed.
- The link lives in the app's policy JSON only *(my call)*. No server
  change, so the hmm backend repo is untouched.
- **In Cloud API mode:**
  - Renew still opens the filled-in form and creates the new policy.
  - There is no link, no grouping and no reminder carry-over (calendar
    isn't available there).
  - The old policy is switched off on Save there, so the list doesn't show
    two current policies.
- **The policy list:**
  - Groups each chain of terms: the current term first, with older terms
    folded under "Previous terms (N)".
  - Each older term shows its dates and premium.
  - Policies without a link show as they do today.
- The field must survive older builds editing the policy. The local
  repository's JSON must keep unknown keys, as the contact and calendar
  codecs do.
  - `LocalInsuranceRepository` drops unknown keys today, so fixing that is
    part of this work.
  - Builds older than this one will still drop the link if they edit a
    renewed policy. That's accepted: both devices are updated together.

### Reminder carry-over

- Today the expiry reminder is a linked calendar event keyed by the
  policy's note:
  - Its start date belongs to the policy.
  - Its reminders and Time Sensitive setting belong to you.
  - A new policy's event starts with the default (30 days before).
- At renewal, the new policy's linked event starts with the old event's
  `reminders` and `timeSensitive`, if the old event exists. Otherwise it
  starts with the default.
- After that, the linked dates rules are unchanged:
  - The event follows the new policy's expiry date.
  - The renewed policy's event goes away (see *On Save*, step 3).
- This must work when the renewal is made on one device and the matcher
  first runs on another. The copied settings travel with the synced
  policy, not in one device's memory.
  - Suggested *(builder may choose otherwise within this rule)*: the new
    policy's JSON carries the copied `reminders` and `timeSensitive`.
  - The matcher uses them only when it first creates the event, in place
    of the default.

### Scan pink slip

- **Where:** a **Scan pink slip** button on the policy form, in Renew, new
  and edit modes. Sources: take a photo or choose a photo.
- **Document type:**
  - Type id `insuranceCard`, one page.
  - `sensitiveImages: false` *(my call)*. Like receipts, it has a name and
    possibly an address but no ID number.
  - AI policy: allowed.
- **Draft fields:**
  - insurer, policy number, effective date, expiry date;
  - vehicle year, make, model and VIN;
  - named insured (shown only, not stored);
  - raw text.
- **Readers, in order**, following Settings → Receipt scanning:

  | Mode | Readers |
  |---|---|
  | On-device | phone pink-slip parser |
  | My AI provider | AI reader → phone pink-slip parser |
  | Hmm cloud AI | phone pink-slip parser |

  - **AI reader:** the user's own AI provider, through purpose
    `insuranceCards`. It uses the same consent as receipts.
  - **Phone parser:** label-led rules over the recognised text:
    - "Policy No / Policy Number / N° de police";
    - "Effective Date / Date d'effet", "Expiry Date / Expiration Date /
      Date d'expiration";
    - "Insurer / Insurance Company / Assureur";
    - a 17-character VIN pattern (no I/O/Q);
    - "Year / Make / Model".
  - Cards are often bilingual English/French (Canada). The parser handles
    both labels.
  - Dates on cards come as YYYY-MM-DD, MM/DD/YYYY, DD/MM/YYYY or
    "Jan 15 2027". An ambiguous numeric date is resolved by requiring
    expiry after effective, with a term of 1 to 13 months. If it is still
    ambiguous, the date is left blank.
- **Check:** passes when a policy number and an expiry date were found.
  Otherwise the next reader runs, as for receipts.
- **Filling the form:**
  - Fills empty fields only.
  - In Renew mode, the fields copied from the old policy count as empty for
    the scan: provider, policy number, effective date and expiry date.
    That is the point of scanning at renewal. Anything you typed after
    opening the form is never overwritten.
  - Snackbar: "Filled N fields from the card".
- **Wrong car warning:** when the card has a VIN and the policy's car has a
  VIN, and they differ, the form shows a warning banner ("This card is for
  VIN …, not this car"). Saving is still allowed.
- **Keep card:**
  - A "Keep card" switch under the scan button, on by default and
    remembered per device, like "Keep receipt".
  - When on, the photo is attached to the policy on Save, through the
    policy's existing attachments.
  - The switch is hidden in Cloud API mode, where policies have no
    attachments.

### House rules

- Help entries:
  - On the policy form: Renew, Scan pink slip, Keep card, and the wrong-car
    warning.
  - On the policy list: Renew, Previous terms.
- Strings in en and zh.
- Icon buttons use `HmmIconButton`.
- Platform widgets are Cupertino on iOS and Material elsewhere.
- The Settings → Receipt scanning hint mentions pink slips.

## Left to the builder

- Exact parser word lists beyond the examples.
- Layout and icons.
- How the list folds previous terms.
- How the reminder carry-over is carried, within the sync constraint above.
- Test structure.
