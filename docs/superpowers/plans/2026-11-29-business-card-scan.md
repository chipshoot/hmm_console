# Business Card Scan (Stage 1) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Scan a business card (person or organization; English, Chinese or
both; one or two sides) to fill a contact. Contacts gain optional
`jobTitle`, `department` and `website`.

**Architecture:**
- A new `doc_scan` document type, `BusinessCardType`, with readers in order:
  QR contact code → user's AI provider (provider mode only) → phone card
  parser.
- A pure `applyCardDraft` fills empty contact fields only.
- Cards read on the phone with ML Kit's Chinese script through a second
  pipeline instance. Receipts keep the Latin model.

**Tech Stack:**
- Flutter and Riverpod.
- `google_mlkit_text_recognition` (Chinese script) and
  `google_mlkit_barcode_scanning`, both already dependencies.
- `LlmClient` (purpose `cards`).

**Spec:** `docs/superpowers/specs/2026-11-29-business-card-scan-design.md`

## Global Constraints

- **New contact keys:** `jobTitle`, `department`, `website` are optional
  strings, written only when non-empty. Unknown-key preservation in
  `ContactCodec` is unchanged.
- **Privacy (D2):**
  - AI reads a card only in `ReceiptExtractorMode.provider`, after the
    per-provider consent (`runScanWithConsent`, purpose `cards`).
  - The `onDevice` and `cloudAi` modes never call AI or the Hmm API for
    cards.
- **Filling never overwrites a non-empty field.** Phones dedupe by digits,
  emails case-insensitively, addresses by trimmed `value`.
- **Contact type:** set only for a new contact whose type wasn't changed by
  the user. A name gives a person; no name gives an organization.
- **Chinese names:**
  - family = first Han character, or the first two for 欧阳 司马 诸葛 上官 东方
    皇甫 尉迟 公孙 慕容 令狐 长孙 宇文 司徒 夏侯;
  - name order is family first;
  - a Latin name goes to `englishName`.
- **Check:** (name or organization) and (phone or email or website).
- **Pages:** front plus optional back. The back is offered after the
  front; the two drafts are merged with `BusinessCardType.merge`.
- **Sources:** camera or photo only, no PDF.
- **House rules:**
  - `HmmIconButton` with a localized tooltip.
  - Help entries in `help_registry.dart`.
  - en and zh ARB strings, then `flutter gen-l10n`. Append keys as text;
    never re-dump the ARB JSON.
  - Cupertino on iOS/macOS, Material elsewhere.
- **Repo rules:**
  - Never `dart format` a directory.
  - Never stage `CLAUDE.md` or the smart reminder spec.
  - Commit trailer, exactly:
    ```
    Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
    Claude-Session: https://claude.ai/code/session_01ViGghZ3CB5NCKjJEJK7tuN
    ```

## Review Focus

1. **Scanning onto a contact that already has a phone, email or company.**
   Nothing typed is replaced, and no duplicate numbers appear (`+1 (416)
   555-0199` vs `4165550199`). Test: Task 2, `fills only empty fields and
   dedupes`.
2. **Chinese card with a Latin name and a compound surname** (`欧阳明 / Ming
   Ouyang`). Family 欧阳, given 明, english "Ming Ouyang", family-first
   order. Test: Task 2, `chinese name with compound surname`.
3. **A card with only a company and a switchboard number.** It becomes an
   organization and is not left as a nameless person. Test: Task 2,
   `no name makes an organization`.
4. **On-device or Hmm cloud AI mode.** The AI reader is never in the chain.
   Test: Task 6, `readers by mode`.
5. **A website typed without a scheme** (`acme.com`). It opens as
   `https://acme.com`. Test: Task 1, `websiteUri adds https`.

---

### Task 1: Contact fields: job title, department, website

**Files:**
- Modify: `lib/features/contacts/domain/entities/contact.dart`
  - constructor, fields, `copyWith` (sentinel pattern like `englishName`);
  - the reconstruction near line 272 that copies `next`'s fields;
  - `_sameContent`, `==`, `hashCode`.
- Modify: `lib/features/contacts/data/contact_codec.dart`
  - `_knownKeys`;
  - `toMap` via `_putOptional`;
  - `fromMap` via `r.str`.
- Modify: `lib/features/contacts/states/contact_edit_state.dart`
  - setters `setJobTitle`, `setDepartment`, `setWebsite`;
  - the save-normalisation `_part(...)` block.
- Modify: `lib/features/contacts/presentation/screens/contact_edit_screen.dart`
  (three fields under Company).
- Modify: `lib/features/contacts/presentation/screens/contact_detail_screen.dart`
  (title/department line, website row).
- Create: `lib/features/contacts/domain/contact_links.dart`
  (`Uri? websiteUri(String? text)`).
- Modify: `help_registry.dart`, the ARBs and gen.
- Tests:
  - `test/features/contacts/data/contact_codec_test.dart` (extend);
  - `test/features/contacts/domain/contact_links_test.dart` (new);
  - `test/features/contacts/presentation/contact_work_fields_test.dart` (new).

**Interfaces:**
- Produces:
  - `Contact.jobTitle`, `Contact.department`, `Contact.website` (`String?`).
  - `copyWith(jobTitle:, department:, website:)` with the sentinel pattern.
  - `Uri? websiteUri(String? text)`: null for blank. It keeps an
    `http`/`https` scheme as typed and otherwise prefixes `https://`.
- Widget keys:
  - `contact-edit-job-title`, `contact-edit-department`,
    `contact-edit-website`;
  - detail `contact-work-line`, `contact-website`.
- Strings:

  | Key | en | zh |
  |---|---|---|
  | `contactJobTitleLabel` | Job title | 职位 |
  | `contactDepartmentLabel` | Department | 部门 |
  | `contactWebsiteLabel` | Website | 网站 |
  | `helpContactEditWorkTitle` | Job title, department, website | 职位、部门、网站 |
  | `helpContactEditWorkBody` | Optional work details, often filled by scanning a business card. | 可选的工作信息，扫描名片时会自动填写。 |
  | `helpContactWebsiteTitle` | Website | 网站 |
  | `helpContactWebsiteBody` | Tap the website to open it in the browser. | 点按网站即可在浏览器中打开。 |

- [ ] **Step 1: Failing tests**
  - Codec: `work fields round-trip` (the three keys in, the same out).
  - Codec: `empty work fields are not written` (a contact without them has
    no such keys).
  - Codec: `older-build map keeps work fields` (decode, edit `firstName`,
    encode: keys kept).
  - Links: `websiteUri adds https`:
    - `acme.com` → `https://acme.com`;
    - `http://x.cn` kept;
    - `HTTPS://A.com` kept;
    - `''` → null;
    - `' '` → null.
  - Widget: typing the three fields and saving stores them.
  - Widget: the detail screen shows the work line and the website row, and
    tapping the website calls the launcher. Inject it through a provider,
    `contactLauncherProvider` (`Provider<Future<bool> Function(Uri)>`) in
    `contact_links.dart`.
- [ ] **Step 2:** Run, expect FAIL.
  `flutter test test/features/contacts`
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `flutter test test/features/contacts test/core/help`,
  expect PASS.
- [ ] **Step 5:** Commit `feat(contacts): optional job title, department and website`.

---

### Task 2: Card draft, type rules, and filling a contact

**Files:**
- Create: `lib/features/doc_scan/domain/cards/business_card_draft.dart`
- Create: `lib/features/doc_scan/domain/cards/card_checks.dart` (`check`,
  `merge`)
- Create: `lib/features/doc_scan/domain/cards/apply_card_draft.dart`
- Test: `test/features/doc_scan/domain/cards/apply_card_draft_test.dart`,
  `card_checks_test.dart`

**Interfaces:**
- `enum CardPhoneKind { mobile, work, fax, other }`
- `class CardPhone { const CardPhone(this.number, [this.kind = CardPhoneKind.other]); }`
- `final class BusinessCardDraft implements DocDraft`:
  - fields `source`, `fullName`, `familyName`, `givenName`, `englishName`,
    `organization`, `jobTitle`, `department`, `List<CardPhone> phones`,
    `List<String> emails`, `website`, `address`, `rawText`;
  - all optional;
  - `isEmpty` is true when no field is set.
- `CheckResult cardCheck(BusinessCardDraft d)`: problems are `noNameOrOrg`
  and `noWayToReach`.
- `BusinessCardDraft mergeCards(BusinessCardDraft primary, BusinessCardDraft fallback)`:
  - scalars come from primary when set;
  - lists are unioned, phones deduped by digits and emails by lowercase.
- `({String family, String given})? splitChineseName(String name)`: null
  when the name isn't 2–4 Han characters.
- `class CardApplyResult { final Contact contact; final Set<String> filled; }`
  - `filled` holds field ids: `name`, `organization`, `jobTitle`,
    `department`, `phones`, `emails`, `website`, `address`, `englishName`.
- `CardApplyResult applyCardDraft(Contact c, BusinessCardDraft d, {required bool mayChangeType})`

- [ ] **Step 1: Failing tests**
  - **`fills only empty fields and dedupes`:**
    - contact `firstName: 'Ann'`, phone `416-555-0199`, email `a@x.com`;
    - draft name `Bob Lee`, phones `+1 (416) 555-0199` and `647 555 0100`
      (mobile), emails `A@X.com` and `b@x.com`;
    - expect: name still Ann; phones `[416-555-0199, 647 555 0100]`, the
      new one labelled mobile; emails `[a@x.com, b@x.com]`; `filled`
      contains `phones` and `emails`, not `name`.
  - **`person card sets person and organization`:** a new contact with
    `mayChangeType: true`, draft `Bob Lee` / `Acme Inc.` → person, first
    Bob, last Lee, organization Acme Inc.
  - **`no name makes an organization`:** draft organization `Acme Inc.`
    plus a phone → organization type, `organizationName` Acme Inc.
  - **`existing contact keeps its type`:** `mayChangeType: false` → type
    unchanged.
  - **`chinese name with compound surname`:** draft fullName `欧阳明`,
    englishName `Ming Ouyang` → lastName 欧阳, firstName 明, englishName
    `Ming Ouyang`, nameOrder family-first.
  - **`splitChineseName`:**
    - `王小明` → (王, 小明);
    - `司马光` → (司马, 光);
    - `Bob` → null;
    - `王` → null.
  - **`cardCheck`:**
    - name plus email passes;
    - organization plus website passes;
    - name only fails `noWayToReach`;
    - phone only fails `noNameOrOrg`.
  - **`mergeCards`:** a front (Chinese name, phone A) and a back (English
    name, phone A formatted differently, email) give one phone, the email,
    and both names.
- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement.
  - Read the existing `ContactNameOrder` enum and use its family-first
    value.
  - Phone labels: mobile → `mobile`, work → `work`, fax → `fax`, other →
    `other`. Check `labeled_field_editor.dart` for the label strings the
    editor uses and match them.
- [ ] **Step 4:** Run `flutter test test/features/doc_scan`, expect PASS.
- [ ] **Step 5:** Commit `feat(doc_scan): business card draft and filling a contact`.

---

### Task 3: Phone card parser (English and Chinese)

**Files:**
- Create: `lib/features/doc_scan/data/cards/card_text_parser.dart`
- Create: `lib/features/doc_scan/data/cards/card_parser_reader.dart`
  - `CardParserReader` (`ReaderKind.onDevice`) reads `ctx.ocr()` and returns
    `parse(lines)`, or null when empty.
- Test: `test/features/doc_scan/data/cards/card_text_parser_test.dart`

**Interfaces:**
- `BusinessCardDraft? parseCardText(List<String> lines)`, with source
  `DraftSource.onDevice`.

- [ ] **Step 1: Failing tests** (fixtures as line lists):
  - **English person:** `Bob Lee` / `Senior Engineer` / `Acme Inc.` /
    `M: 647-555-0100` / `T: 416.555.0199` / `F: 416 555 0198` /
    `bob@acme.com` / `www.acme.com` / `123 King St W, Toronto, ON M5H 1A1`.
    - Expect: name Bob Lee, title Senior Engineer, organization Acme Inc.;
      phones mobile, work and fax; email, website and address as given.
  - **Chinese person:** `王小明` / `销售经理` / `市场部` /
    `北京某某科技有限公司` / `手机：138 0013 8000` / `电话：010-6253 1234` /
    `邮箱：wang@example.cn` / `地址：北京市海淀区中关村大街1号`.
    - Expect: name 王小明, title 销售经理, department 市场部, the
      organization line, mobile and work phones, the email, and the address
      without the `地址：` prefix.
  - **Two-language:** `王小明 Ming Wang` on one line.
    - Expect: fullName 王小明, englishName Ming Wang.
  - **Organization only:** `Acme Plumbing Ltd.` / `Tel 416 555 0000` /
    `info@acmeplumbing.ca`.
    - Expect: no name, organization set.
  - **Empty or garbage** (`['', '***']`) → null.
- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement the rules from the spec (markers, patterns,
  company/title/department words, address cues). The name is picked last
  from the remaining short lines.
- [ ] **Step 4:** Run, expect PASS.
- [ ] **Step 5:** Commit `feat(doc_scan): read business card text on the phone`.

---

### Task 4: QR contact code reader

**Files:**
- Create: `lib/features/doc_scan/data/cards/contact_code_scanner.dart`
  - `abstract interface class ContactCodeScanner { Future<BusinessCardDraft?> scan(ScanInput input); }`
  - `MlKitContactCodeScanner` maps ML Kit `BarcodeType.contactInfo`
    (`BarcodeContactInfo`: name, organization, title, phones with type,
    emails, urls, addresses) to a draft with source `DraftSource.onDevice`.
    Read `lib/features/driver_licence/dev/id_probe_screen.dart` for how the
    app calls `BarcodeScanner`.
  - Also parses a `MECARD:` / `BEGIN:VCARD` raw value when ML Kit returns
    it as text.
- Create: `lib/features/doc_scan/data/cards/qr_card_reader.dart`
  (`QrCardReader(ContactCodeScanner)`, `ReaderKind.onDevice`).
- Test: `test/features/doc_scan/data/cards/qr_card_reader_test.dart`
  - Pure tests of `draftFromVCardText(String)` and `draftFromMeCard(String)`.
  - The reader with a fake scanner.

- [ ] **Step 1: Failing tests**
  - vCard with `FN:Bob Lee`, `ORG:Acme Inc.`, `TITLE:CTO`,
    `TEL;TYPE=CELL:+1 647 555 0100`, `EMAIL:bob@acme.com`,
    `URL:https://acme.com` → the matching draft, with the phone kind mobile.
  - `MECARD:N:Lee,Bob;TEL:4165550199;EMAIL:bob@acme.com;;` → name `Bob
    Lee`, phone, email.
  - Non-contact text → null.
  - The reader returns the scanner's draft, and null when it has none.
- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run, expect PASS.
- [ ] **Step 5:** Commit `feat(doc_scan): read a business card's QR contact code`.

---

### Task 5: AI card reader

**Files:**
- Create: `lib/features/doc_scan/data/cards/card_llm_schema.dart`
  (`cardLlmPrompt`, `cardLlmSchema`)
- Create: `lib/features/doc_scan/data/cards/llm_card_reader.dart`
  - `LlmCardReader(LlmClient, {compress})`, `ReaderKind.ai`.
  - Follows `LlmFuelReader`: an image part, `purpose: 'cards'`,
    `LlmBadResponse` when there's no json.
- Test: `test/features/doc_scan/data/cards/llm_card_reader_test.dart` with a
  fake `LlmClient` (see the existing fuel reader test for the fake).

**Schema:** an object with optional strings `fullName`, `familyName`,
`givenName`, `englishName`, `organization`, `jobTitle`, `department`,
`website`, `address`, plus arrays `phones` (`{number, kind:
mobile|work|fax|other}`) and `emails`.

**Prompt:**
- Read one business card.
- Keep names in the script printed.
- Split a Chinese name into family and given name.
- Put a Latin-script name on a Chinese card in `englishName`.
- Omit what isn't on the card.

- [ ] **Step 1: Failing tests**
  - The JSON reply maps to a draft with source `DraftSource.provider`.
  - The request carries `purpose: 'cards'` and an image part.
  - A null json throws `LlmBadResponse`.
- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run, expect PASS.
- [ ] **Step 5:** Commit `feat(doc_scan): read a business card with the user's AI provider`.

---

### Task 6: BusinessCardType, Chinese OCR, providers

**Files:**
- Create: `lib/features/doc_scan/domain/cards/business_card_type.dart`
  - id `businessCard`;
  - `PagePlan(minPages: 1, maxPages: 2, pageLabels: ['front','back'])`;
  - `sensitiveImages: false`;
  - `DocAiPolicy.allowed`;
  - `check` = `cardCheck`, `merge` = `mergeCards`.
- Modify: `lib/features/doc_scan/data/mlkit_text_recognizer.dart`
  (`const MlKitTextRecognizer({this.script = TextRecognitionScript.latin})`).
- Modify: `lib/features/doc_scan/providers/doc_scan_providers.dart`
  (`cardTextRecognizerProvider` (Chinese), `cardScanPipelineProvider`,
  `contactCodeScannerProvider`, `businessCardTypeProvider`).
- Modify: native deps for the Chinese model:
  - `ios/Podfile`: `pod 'GoogleMLKit/TextRecognitionChinese'` if the plugin
    needs it;
  - `android/app/build.gradle`:
    `com.google.mlkit:text-recognition-chinese`.
  - Follow the plugin README, under `~/.pub-cache` for the version in
    `pubspec.lock`.
- Test: `test/features/doc_scan/domain/cards/business_card_type_test.dart`

**Readers:**
- `onDevice`: `[QrCardReader, CardParserReader]`
- `provider`: `[QrCardReader, LlmCardReader, CardParserReader]`
- `cloudAi`: `[QrCardReader, CardParserReader]`

- [ ] **Step 1: Failing tests**
  - `readers by mode`: kinds and order as above. No `ReaderKind.ai` reader
    in onDevice or cloudAi.
  - The pipeline with fakes: a QR draft that passes the check wins, and the
    AI reader isn't called.
  - A parser-only draft that fails the check gives `ScanUnchecked`.
- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `flutter test test/features/doc_scan`, expect PASS.
  Also run `flutter build ios --no-codesign --debug` and expect it to build.
  If the Android build is fast, run it too.
- [ ] **Step 5:** Commit `feat(doc_scan): business card type with Chinese on-device reading`.

---

### Task 7: Scan from the contact screen

**Files:**
- Create: `lib/features/contacts/presentation/widgets/scan_card_button.dart`
  (or a method in the edit screen, whichever fits its structure)
- Modify: `lib/features/contacts/presentation/screens/contact_edit_screen.dart`
- Modify: `lib/features/contacts/states/contact_edit_state.dart`
  (`applyScan(BusinessCardDraft d)`: it calls `applyCardDraft` with
  `mayChangeType` = new contact and type not touched, and returns the
  `filled` set)
- Modify: `lib/features/doc_scan/presentation/receipt_extraction_settings_section.dart`
  hint (ARB text only: `receiptScanSectionHint` mentions business cards)
- Modify: `help_registry.dart` (contact edit: scan entry), ARBs, gen
- Test: `test/features/contacts/presentation/contact_scan_card_test.dart`

**Behaviour:**
- **Button:** a "Scan business card" button (key `contact-scan-card`) at
  the top of the new-contact form. On an existing contact, a `HmmIconButton`
  in the top bar (`Icons.document_scanner_outlined`).
- **Sources:** camera or photo, through `showScanSourceSheet` with
  `pdfEnabled: false`.
- **Reading:** `runScanWithConsent(..., purpose: 'cards')` around
  `cardScanPipeline.run(businessCardType, input)`.
- **Back side:** after the front, a dialog "Scan the back?" (Skip / Scan;
  adaptive on iOS). Scanning the back merges its draft with
  `mergeCards(front, back)`.
- **Result:**
  - A checked or unchecked outcome is applied.
  - `ScanEmpty`, or a draft with nothing filled, shows "Nothing readable on
    this card".
  - A snackbar says "Filled N fields from the card".
  - The fields that were filled are highlighted until edited. Copy the gas
    log form's scan-filled highlight approach, or use a simple tinted
    `InputDecoration.fillColor`.
- **Text fields:** they refresh from state after the scan, since the screen
  uses `TextEditingController`s. Set their text from the new contact.

**Strings:**

| Key | en | zh |
|---|---|---|
| `contactScanCard` | Scan business card | 扫描名片 |
| `contactScanBackTitle` | Scan the back? | 扫描背面？ |
| `contactScanBackBody` | Two-sided cards: the back often has the other language or more numbers. | 双面名片的背面通常有另一种语言或更多号码。 |
| `contactScanBackSkip` | Skip | 跳过 |
| `contactScanBackScan` | Scan | 扫描 |
| `contactScanFilled` | Filled {count} fields from the card | 已从名片填写 {count} 项 |
| `contactScanNothing` | Nothing readable on this card | 名片上没有可识别的内容 |
| `helpContactEditScanTitle` | Scan business card | 扫描名片 |
| `helpContactEditScanBody` | Fills empty fields from a card's QR code and text. In "My AI provider" mode your AI provider may read it, after you agree once. | 根据名片的二维码和文字填写空白项。在“我的 AI 服务”模式下，经你同意一次后可由你的 AI 服务读取。 |

(`contactScanFilled` takes an int placeholder `count`.)

- [ ] **Step 1: Failing widget tests** (override `cardScanPipelineProvider`
  with a fake returning a fixed outcome, and `imageByteSourceProvider` with
  a fake picker):
  - **`scan fills a new contact as a person`:** name, organization, phone
    and email appear in the fields and are saved.
  - **`scan never overwrites typed text`:** type a first name, scan → the
    typed name is kept.
  - **`back side merges`:** answer Scan → the second draft's email is added.
  - **`empty scan says so`:** the "Nothing readable" snackbar shows.
- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `flutter analyze` and `flutter test`, expect a clean
  analyzer and all tests passing (baseline 4784 + 1 skipped, plus the new
  ones).
- [ ] **Step 5:** Commit `feat(contacts): scan a business card to fill a contact`.
