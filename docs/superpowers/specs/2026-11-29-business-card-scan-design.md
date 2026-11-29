# Contacts: scan a business card (stage 1)

Status: **draft for owner review** (2026-11-29).

## Intent

Typing a business card into Contacts is slow, and Chinese cards are the
slowest. Scanning a card should fill in the new contact the way scanning a
receipt fills in the gas log. You then check and correct it before saving.

This covers person cards and company cards, and English, Chinese and
two-language cards. Contacts also gain three optional fields that cards
carry: **job title**, **department** and **website**.

Stage 2, not in this build, uses the card photo to crop the company logo as
the contact photo.

## Decisions made (owner, 2026-11-29)

| # | Decision |
|---|---|
| D1 | Two stages. This design covers stage 1. The logo crop is stage 2. |
| D2 | **Privacy follows the receipt rule.** The phone reads first. AI reads the card only in the AI modes, after the one-time consent for that AI provider. |
| D3 | Contacts gain optional **job title**, **department** and **website**. Existing contacts are unchanged. |
| D4 | Both person and organization cards are covered, and English and Chinese at least. |

## Goals / non-goals / anti-goals

- **Goals:**
  - One scan fills name, company, job title, department, phones, emails,
    website and address.
  - It works on English, Chinese and mixed cards, and on two-sided cards.
  - A card's QR contact code is read exactly.
- **Non-goals (stage 1):**
  - The logo as the contact photo (stage 2).
  - Keeping the card photo on the contact.
  - Scanning a stack of cards at once.
  - Hmm cloud AI reading cards. The Hmm server has no card reader, so in
    that mode the phone reads, as it does for fuel receipts.
  - Cloud API mode. Contacts aren't available there.
- **Anti-goals:**
  - A scan that overwrites what you already typed.
  - Card text sent to AI without consent, or in On-device mode.
  - Breaking contacts on a device that runs an older build.

## Approaches

1. **A new document type in the scanning module (`doc_scan`).** It has the
   same reader chain, checks and consent as fuel receipts. *Recommended.*
   - It reuses the pipeline, the AI reader pattern, the consent sheet and
     the scan settings.
2. **A separate contacts-only scanner.**
   - It is simpler at first.
   - But it duplicates OCR, AI and consent, and the stage 2 logo crop would
     have no shared place.
3. **AI only.**
   - It reads cards best.
   - But it fails in On-device mode, and that goes against D2 ("phone
     first").

## Design

### Contacts: three optional fields

- `jobTitle`, `department` and `website`: optional strings on `Contact`,
  stored as top-level keys in the contact note's JSON.
- They are written only when non-empty, so existing contacts stay
  byte-identical. The contact codec already keeps unknown keys, so older
  builds keep the new fields when they edit a contact.
- **Editor:** three text fields shown with Company. The website field uses
  the URL keyboard.
- **Detail screen:** job title and department show under the name and
  company (e.g. "Sales Manager · Sales, Acme Inc."). The website is a
  tappable row that opens the browser; `https://` is added when no scheme
  was typed.
- These fields aren't added to the contacts list search in stage 1. *(my
  call)*

### The business card document type

- Type id `businessCard`. One or two pages: front and back.
  `sensitiveImages: false`. AI policy: allowed.
- **Draft fields:**
  - names: full name as printed, family name, given name, and English name
    (from a Chinese card's Latin name);
  - organization, job title, department;
  - phones, each with a label (mobile / work / fax / other);
  - emails, website, address;
  - raw text.
- **Readers, in order:**

  | Mode | Readers |
  |---|---|
  | On-device | QR contact reader → phone card parser |
  | My AI provider | QR contact reader → AI reader → phone card parser |
  | Hmm cloud AI | QR contact reader → phone card parser |

  - **QR contact reader:** the barcode library the app already has
    (`google_mlkit_barcode_scanning`) returns a vCard/MECARD QR code as
    structured contact fields. When present, it's exact.
  - **AI reader:** the user's own AI provider. It uses the receipt AI
    reader's pattern: JSON schema, compressed photo, and the per-provider
    consent. It is asked to keep names in their printed script, and to
    split a Chinese name into family and given name.
  - **Phone card parser:** rules over the recognised text.
    - Phones are labelled by markers: M / Mobile / Cell / 手机 → mobile;
      T / Tel / Office / 电话 → work; F / Fax / 传真 → fax.
    - Emails and websites (www., http, 网址) are found by pattern.
    - Company lines contain Inc / Ltd / LLC / Corp / Co. / Company /
      有限公司 / 公司 / 集团.
    - Job titles contain words like Manager, Director, Engineer, CEO,
      President, VP, Consultant, 经理, 总监, 工程师, 主任, 总裁, 董事.
    - Departments contain Dept / Department / 部.
    - Addresses: a line with a street number and a street word, or with
      地址 / 省 / 市 / 区 / 路 / 号.
    - The name is the remaining short line: 2–4 Han characters, or 2–3
      capitalised words.
- **Check:** passes when a name **or** an organization was found **and** at
  least one phone, email or website. Otherwise the next reader runs, as for
  receipts.
- **Merge:** field by field, first reader wins; phone and email lists are
  merged without duplicates.
- **Two-sided cards:**
  - After the front is read, "Scan the back?" is offered (Skip / Scan).
  - Each side runs the chain, and the two drafts are merged.
  - A Chinese front and English back give the Chinese name as the name and
    the Latin name as English name.

### Chinese reading on the phone

- The phone reads Latin script only today. Cards use ML Kit's Chinese
  model, which also reads Latin letters (to be confirmed on real cards).
  If it doesn't, the phone runs both models and joins the text.
- Receipts keep the Latin model, so they don't get slower.
- Adding the model makes the app bigger by several MB, on both iOS and
  Android.

### Filling the contact

- **Fills empty fields only.** A non-empty field is never overwritten.
  Phones, emails and the address are added unless an equal one is already
  there (phones compared by digits, emails case-insensitively).
- **Person or organization:**
  - With a person's name, the contact becomes a person, and the company
    goes into the organization field.
  - With no name, it becomes an organization.
  - This applies only to a new contact whose type you haven't changed. On
    an existing contact the type is never changed.
- **Chinese names:**
  - Family name = first character, or the first two for common two-character
    surnames (欧阳, 司马, 诸葛, 上官, 东方, 皇甫, 尉迟, 公孙, 慕容, 令狐,
    长孙, 宇文, 司徒, 夏侯).
  - Name order is family name first, using the existing name-order support.
  - A Latin name on the card goes into **English name**.
- **Afterwards:** a snackbar says how many fields were filled, and the
  filled fields are highlighted until edited, as on the gas log form.

### Where you start it

- A **Scan business card** button on the new-contact screen, and in the
  edit screen's top bar.
- Sources: take a photo or choose a photo. PDFs aren't offered: cards are
  photos.
- **Settings:** cards follow Settings → Receipt scanning (On-device / My AI
  provider / Hmm cloud AI). The section's hint text is updated to say it
  covers receipts and business cards. The AI provider is picked through a
  new purpose, `cards`; with no `cards` route, the default provider is
  used.

### House rules

- Help entries go on the contact editor (scan button and the three new
  fields) and on the detail screen (website).
- Strings are in en and zh.
- Icon buttons use `HmmIconButton`.
- Platform widgets are Cupertino on iOS and Material elsewhere.

## Left to the builder

- Exact parser word lists, beyond the examples above.
- Layout and icons.
- How filled fields are highlighted, matching the gas log form.
- Where in the editor the three fields sit.
- Test structure.

## Stage 2 (later)

After a scan, the card photo is offered for "Use logo as photo": you drag a
box over the logo, and the crop becomes the contact photo. This needs a crop
screen, which the app doesn't have yet.
