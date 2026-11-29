# Insurance Renewal + Pink Slip Scan Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Renew a car insurance policy with one tap. The new term is a new
policy, filled in from the old one and optionally from a scanned pink slip.
It keeps the card photo, and the expiry reminder moves to the new term with
the user's reminder times.

**Architecture:**
- The policy JSON gains a `renewal` object (`from` = the old policy's note
  uuid, plus the old event's reminder minutes and Time Sensitive setting).
  The local repository keeps unknown keys.
- The dated source skips renewed policies and hands the carried reminders
  to the matcher, which uses them only when it creates the new event.
- A new doc_scan type `insuranceCard` reads pink slips: AI provider (in
  provider mode) and then a phone parser.
- The existing policy form gains Renew mode, Scan pink slip and Keep card.

**Tech Stack:** Flutter, Riverpod, Drift notes (local/cloudStorage),
google_mlkit_text_recognition (Latin), the LLM module (`LlmClient`), GoRouter.

**Spec:** `docs/superpowers/specs/2026-11-29-insurance-renewal-design.md`

## Global Constraints

- **Data model:**
  - A new policy per term. The old policy keeps its `isActive` flag;
    "current" stays date-based (`isCurrentlyActive`).
    `getActivePolicy` is unchanged.
  - The renewal link is the old policy's **note uuid**, stored in the app's
    policy JSON only. No server change. In Cloud API mode, Renew creates the
    new policy without a link and switches the old one off on Save.
  - `LocalInsuranceRepository` must keep unknown JSON keys through
    read → update.
- **Renew rules:**
  - Renew is offered when no other policy's `renewal.from` names the policy,
    and its expiry is after (today − 90 days), whatever `isActive` is.
  - The renewed expiry keeps the old term's length: whole months when the
    old effective day-of-month equals the old expiry day-of-month, otherwise
    days.
  - The car's `insurancePolicyNumber` / `insuranceExpiryDate` are updated
    only when each was empty or equal to the old policy's value. Undo
    restores them.
- **Scan:**
  - Type id `insuranceCard`, 1 page, `sensitiveImages: false`, AI policy
    allowed.
  - LLM purpose `insuranceCards`, receipt consent.
  - Readers: AI (provider mode only) → phone parser. Hmm cloud AI uses the
    phone parser.
  - Check passes on policy number **and** expiry date.
  - Fills only empty fields. In Renew mode, provider, policy number,
    effective date and expiry date that still equal the values copied from
    the old policy count as empty.
- **Keep card:** device-only pref `docScan.keepCard`, default true. Hidden
  in Cloud API mode.
- **Wrong-car warning:** when both VINs are 17 characters and differ.
  Saving is still allowed.
- **House rules:**
  - Strings in en and zh. Append ARB keys as text; never re-dump the JSON.
  - Icon buttons use `HmmIconButton`. Platform widgets are Cupertino on iOS,
    Material elsewhere.
  - Help entries for every new control.
  - Never `dart format` a directory.
- **Commits:** every commit message ends with:
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`
  `Claude-Session: https://claude.ai/code/session_01ViGghZ3CB5NCKjJEJK7tuN`

## Review Focus

1. **Renewing early:** both terms exist, and the old one is still
   `isCurrentlyActive`. The list must show the old term as current, the new
   one as "Starts ‹date›", and only one calendar entry (the new one's).
   Test in Task 3 and Task 4.
2. **Ambiguous numeric card dates** like `01/12/2026 – 01/12/2027`. Both
   readings give a 12-month term, so the parser must pick one by a fixed
   rule, not leave the dates blank. Truly unresolvable dates must stay
   blank, never be guessed. Test in Task 5.
3. **Undo after renewal:** the new policy is deleted, the car fields are
   restored, and the old policy's calendar entry comes back on the next
   linked-dates sync. Test in Task 3 and Task 4.
4. **A renewed policy edited again** (e.g. premium corrected). The edit must
   keep `renewal` and any unknown keys. Test in Task 1.
5. **A term ending on the 31st:** Jan 31 → Jul 31 renews to Jan 31, and
   Aug 31 → Feb 28 renews by days (to Aug 28), not by months. Test in
   Task 2.

---

### Task 1: Policy storage keeps the renewal link and unknown keys

**Files:**
- Modify: `lib/features/automobile_records/domain/entities/auto_insurance_policy.dart`
- Create: `lib/features/automobile_records/domain/entities/policy_renewal.dart`
- Modify: `lib/core/data/local/local_insurance_repository.dart`
- Test: `test/core/data/local/local_insurance_repository_renewal_test.dart`

**Interfaces:**
- Produces:
  - `class PolicyRenewal { const PolicyRenewal({required String fromUuid, List<int> reminderMinutes = const [], bool? timeSensitive}); Map<String, Object?> toJson(); static PolicyRenewal? fromJson(Object? j); }`
    - JSON: `{"from": uuid, "reminderMinutes": [..], "timeSensitive": bool?}`
    - `fromJson` returns null when `from` isn't a non-empty string.
  - `AutoInsurancePolicy` gains:
    - `final String? noteUuid` (read from `note.uuid`);
    - `final PolicyRenewal? renewal`;
    - `final Map<String, Object?> extraFields` (unknown body keys).
    - Also `AutoInsurancePolicy copyWith({bool? isActive, PolicyRenewal? renewal})`.
      It is deliberately narrow; it keeps every other field, including
      `noteUuid` and `extraFields`.

- [ ] **Step 1: Write failing tests**
  - Use the in-memory Drift setup from
    `local_insurance_repository_contacts_test.dart`.
  - `renewal round-trips`: create with
    `renewal: PolicyRenewal(fromUuid: 'u-old', reminderMinutes: [43200, 1440], timeSensitive: false)`,
    read back, and expect equal fields.
  - `noteUuid is the note's uuid`: compare with `noteRepo.getNoteById(id)!.uuid`.
  - `unknown body keys survive an update`:
    - Write the note content directly with an extra key
      `"futureField": {"a": 1}` inside the `AutoInsurancePolicy` body.
    - Call `updatePolicy` with a changed premium.
    - Expect the stored JSON to still contain `futureField` equal to
      `{"a": 1}`, and the new premium.
  - `no renewal key when unset`: a plain policy's stored body has no
    `renewal` key.
  - `renewal survives a later edit` (Review Focus 4).

- [ ] **Step 2: Run, expect FAIL**
  Run: `flutter test test/core/data/local/local_insurance_repository_renewal_test.dart`
  Expected: compile errors (`PolicyRenewal` / `renewal` undefined).

- [ ] **Step 3: Implement**
  - `_serialize` writes `extraFields` first, then the known keys over them,
    and `renewal` only when non-null.
  - `_deserialize` collects every body key not in the known set into
    `extraFields`, sets `noteUuid: note.uuid`, and reads `renewal` via
    `PolicyRenewal.fromJson`.
  - `createPolicy` / `updatePolicy` copy `renewal` and `extraFields` into
    the entity they rebuild.

- [ ] **Step 4: Run tests, expect PASS**, plus the existing
  `test/core/data/local/local_insurance_repository_*_test.dart` files.

- [ ] **Step 5: Commit** — `feat(insurance): store the renewal link and keep unknown policy keys`

### Task 2: Renewal rules (pure)

**Files:**
- Create: `lib/features/automobile_records/domain/policy_renewal_rules.dart`
- Test: `test/features/automobile_records/domain/policy_renewal_rules_test.dart`

**Interfaces:**
- Consumes: Task 1's `PolicyRenewal`, `AutoInsurancePolicy.noteUuid/renewal`.
- Produces:
  - `DateTime renewedExpiry(DateTime oldEffective, DateTime oldExpiry)`
    - Compares local calendar dates.
    - Whole months: add the month count to `oldExpiry`, clamped to the
      month's end.
    - Otherwise: `oldExpiry + (oldExpiry − oldEffective)` in days.
    - Returns local midnight converted `.toUtc()`, matching how the form
      stores pickers.
  - `AutoInsurancePolicy renewalDraft(AutoInsurancePolicy old, {PolicyRenewal? renewal})`
    - id 0, `isActive` true, notes null, attachments empty.
    - Copies provider, policyNumber, premium, currency, deductible, coverage
      and contacts.
    - effective = old expiry; expiry = `renewedExpiry`.
  - `Set<String> renewedUuids(Iterable<AutoInsurancePolicy> ps)` — every
    `renewal.fromUuid`.
  - `bool canRenew(AutoInsurancePolicy p, Set<String> renewed, DateTime now)`
    - `noteUuid` not in `renewed`, and expiry after local
      `today − 90 days`.
    - A null `noteUuid` (Cloud API mode) uses only the date rule.
  - `class PolicyTerms { final AutoInsurancePolicy current; final List<AutoInsurancePolicy> previous; }`
    and `List<PolicyTerms> groupTerms(List<AutoInsurancePolicy> ps)`:
    - A chain's head is a policy no one renews.
    - `previous` follows `renewal.fromUuid` back, newest first, and stops
      at a cycle or a missing link.
    - Heads are sorted by effectiveDate descending.
  - `({String? policyNumber, DateTime? expiry})? carInsuranceUpdate({String? carNumber, DateTime? carExpiry, required AutoInsurancePolicy old, required AutoInsurancePolicy next})`
    - Each field is set only when the car value is null or empty, or equals
      the old policy's value (dates compared by local day).
    - Returns null when neither changes.

- [ ] **Step 1: Write failing tests**
  - `renewedExpiry`:
    - (2026-01-15, 2027-01-15) → 2028-01-15;
    - (2026-01-31, 2026-07-31) → 2027-01-31;
    - (2025-08-31, 2026-02-28) → 2026-08-28, by days: 181 days (Review
      Focus 5);
    - (2026-03-01, 2026-08-29) → 2027-02-26, by days: 181 days.
  - `renewalDraft`:
    - copies the listed fields;
    - has empty attachments, null notes, `isActive` true;
    - effective == old expiry.
  - `canRenew`:
    - false when renewed;
    - false at 91 days past expiry;
    - true at 89 days;
    - true for an inactive, unrenewed policy within the window.
  - `groupTerms`: three terms A←B←C plus an unlinked D gives
    `[C: previous [B, A]]` and `[D]`, ordered by effective date; a cycle
    A↔B doesn't loop.
  - `carInsuranceUpdate`:
    - car number equal to old → updated;
    - car number "OTHER" → untouched;
    - both untouched → null.

- [ ] **Step 2: Run, expect FAIL** (file missing).
- [ ] **Step 3: Implement the functions above.**
- [ ] **Step 4: Run, expect PASS.**
- [ ] **Step 5: Commit** — `feat(insurance): renewal rules for terms, dates and car fields`

### Task 3: Calendar carries reminders to the renewed term

**Files:**
- Modify: `lib/features/calendar/contract/dated_note.dart` (DatedItem)
- Modify: `lib/features/calendar/linked/linked_dates_matcher.dart` (`_fresh`)
- Modify: `lib/features/automobile_records/data/automobile_dated_source.dart`
- Test: `test/features/calendar/linked/linked_dates_matcher_initial_test.dart`, `test/features/automobile_records/data/automobile_dated_source_renewal_test.dart`

**Interfaces:**
- Consumes: Task 1 entity fields, Task 2 `renewedUuids`.
- Produces:
  - `DatedItem` gains `final List<Reminder>? initialReminders` and
    `final bool? initialTimeSensitive`.
    - Both are included in `==` / `hashCode`.
    - Neither is compared in the matcher's `_matches`, because they only
      shape creation.
  - The dated source:
    - skips policies whose `noteUuid` is in `renewedUuids(policies of that car)`;
    - sets `initialReminders: renewal.reminderMinutes.map((m) => Reminder(minutesBefore: m))`
      when the list is non-empty;
    - sets `initialTimeSensitive: renewal.timeSensitive`.

- [ ] **Step 1: Write failing tests**
  - Matcher:
    - A new item with `initialReminders: [Reminder(minutesBefore: 1440)]`
      and `initialTimeSensitive: false` creates an event with exactly those
      reminders and `timeSensitive == false`.
    - An existing live event with user reminders `[10080]` keeps `[10080]`
      after a run with different `initialReminders`.
    - Without initial values, the reminders are
      `defaultLinkedReminders(kind)` and `timeSensitive` is true.
  - Dated source (fake repos as in the existing dated-source tests):
    - Car with A (expiring in 20 days) and B (renewal.from = A.uuid,
      reminderMinutes [43200, 1440]) yields exactly one insurance item, keyed
      `insurance:<B.uuid>:expiry`, with those two initial reminders
      (Review Focus 1).
    - Removing B yields A's item again (Review Focus 3).

- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement.** `_fresh` uses `item.initialReminders ?? defaultLinkedReminders(item.kind)` and `item.initialTimeSensitive ?? true`.
- [ ] **Step 4: Run, expect PASS**, plus `flutter test test/features/calendar`.
- [ ] **Step 5: Commit** — `feat(calendar): renewed insurance terms inherit the old reminder settings`

### Task 4: Renew on the policy screens

**Files:**
- Create: `lib/features/automobile_records/states/insurance_renewal_service.dart`
- Modify: `lib/features/automobile_records/presentation/screens/insurance_policy_form_screen.dart`
- Modify: `lib/features/automobile_records/presentation/screens/insurance_policies_screen.dart`
- Modify: `lib/core/navigation/router_config.dart`, `lib/core/navigation/route_names.dart`
- Modify: `lib/core/help/help_registry.dart`, `lib/l10n/app_en.arb`, `lib/l10n/app_zh.arb` (append)
- Modify: `lib/features/gas_log/domain/entities/automobile.dart` (add `Automobile withInsurance({String? policyNumber, DateTime? expiry})`, which sets only the non-null arguments)
- Test: `test/features/automobile_records/presentation/insurance_renew_test.dart`, `test/features/automobile_records/states/insurance_renewal_service_test.dart`

**Interfaces:**
- Consumes: Tasks 1–3.
- Produces:
  - Route `insurancePolicyRenew` at `:policyId/renew` under
    `:id/insurance`, giving
    `InsurancePolicyFormScreen(automobileId:, renewFromId:)`.
    `bool get isRenew => renewFromId != null`.
  - `class InsuranceRenewalService` (Provider `insuranceRenewalServiceProvider`):
    - `Future<PolicyRenewal?> carryOver(AutoInsurancePolicy old)`:
      - reads the calendar event `linkedEventId('insurance:${old.noteUuid}:expiry')`;
      - returns `PolicyRenewal(fromUuid:, reminderMinutes:, timeSensitive:)`
        from it, or `PolicyRenewal(fromUuid:)` when there is no event;
      - returns null in Cloud API mode or when `noteUuid` is null.
    - `Future<RenewalUndo> afterCreate({required int autoId, required AutoInsurancePolicy old, required AutoInsurancePolicy created})`:
      - applies `carInsuranceUpdate` via
        `automobileRepositoryModeProvider.updateAutomobile`;
      - in Cloud API mode, also updates the old policy to `isActive: false`;
      - returns what undo needs.
    - `Future<void> undo(RenewalUndo u)`: deletes the created policy,
      restores the car fields, and in Cloud API mode re-activates the old
      policy.
  - Widget keys:
    - `policy-renew` (HmmIconButton in the edit form's top bar, shown when
      `canRenew`);
    - `policy-renew-<id>` (list row action);
    - `policy-renewed-<id>` (list row "Renewed" label);
    - `policy-previous-terms-<headId>` (fold toggle);
    - `policy-renewing-line` (form subtitle).

- [ ] **Step 1: Write failing tests**
  - Service, with fake repos and a fake calendar repo:
    - `carryOver` copies `[43200, 1440]` and `timeSensitive: false` from
      the old event; with no event it returns `fromUuid` only.
    - `afterCreate` then `undo` restores car fields and deletes the
      created policy (Review Focus 3).
    - Cloud API mode: `afterCreate` switches the old policy off, and `undo`
      switches it back on.
  - Widget, list screen:
    - An active unrenewed policy shows `policy-renew-<id>`.
    - The renewed old term shows `policy-renewed-<id>` under the fold, and
      the head shows the new term.
    - Renewing early (Review Focus 1): the old term shows the Active badge,
      and the new term shows "Starts ‹date›".
  - Widget, form in Renew mode:
    - Fields are filled from `renewalDraft`.
    - The title is "Renew policy".
    - `policy-renewing-line` names the old term.
    - Save creates a policy whose `renewal.fromUuid` is the old uuid.
    - The old policy's `isActive` is unchanged (local mode).
    - The snackbar shows "Policy renewed" with Undo.

- [ ] **Step 2: Run, expect FAIL.**

- [ ] **Step 3: Implement.**
  - In Renew mode, the form's `ref.listen` "Policy added" snackbar is
    skipped. Save runs through `showUndoableAction`:
    - **run:** `create` (throw when it returns null), then `afterCreate`;
    - **undo:** `service.undo`.
    - Capture the messenger before popping.
  - The list uses `groupTerms` and `canRenew`. Previous terms show their
    dates and premium.
  - ARB keys (en / zh):
    - `insuranceRenew` Renew / 续保
    - `insuranceRenewed` Renewed / 已续保
    - `insuranceRenewTitle` Renew policy / 续保保单
    - `insuranceRenewingLine` "Renewing {provider} {from} – {to}" / "续保 {provider} {from} – {to}"
    - `insuranceStarts` "Starts {date}" / "{date} 生效"
    - `insurancePreviousTerms` "Previous terms ({count})" / "以往保期（{count}）"
    - `insuranceRenewDone` Policy renewed / 保单已续保
    - `insuranceRenewFailed` Couldn't renew the policy / 续保失败
    - `insuranceRenewUndone` Renewal undone / 已撤销续保
    - `insuranceRenewUndoFailed` Couldn't undo the renewal / 无法撤销续保
  - Help:
    - New `HelpId.insurancePolicies` and `HelpId.insurancePolicyForm`, each
      with a `HelpButton` in its screen's top bar.
    - Entries for Renew and Previous terms (list), and Renew (form).
    - ARB keys `helpInsurancePolicies*` / `helpInsurancePolicyForm*`.

- [ ] **Step 4: Run, expect PASS**, plus `flutter test test/features/automobile_records test/core/help`.
- [ ] **Step 5: Commit** — `feat(insurance): renew a policy into a new linked term`

### Task 5: Pink slip draft, parser and checks

**Files:**
- Create: `lib/features/doc_scan/domain/insurance/insurance_card_draft.dart`
- Create: `lib/features/doc_scan/domain/insurance/insurance_card_checks.dart`
- Create: `lib/features/doc_scan/data/insurance/insurance_card_parser.dart`
- Create: `lib/features/doc_scan/data/insurance/insurance_card_parser_reader.dart`
- Test: `test/features/doc_scan/data/insurance/insurance_card_parser_test.dart`, `test/features/doc_scan/domain/insurance/insurance_card_checks_test.dart`

**Interfaces:**
- Produces:
  - `final class InsuranceCardDraft implements DocDraft`:
    - fields `insurer`, `policyNumber`, `vin`, `vehicleYear`,
      `vehicleMake`, `vehicleModel`, `namedInsured` (String?), plus
      `effectiveDate`, `expiryDate` (DateTime?, local dates);
    - also `source`, `rawText` and `isEmpty`.
  - `CheckResult insuranceCardCheck(InsuranceCardDraft d)` — problems
    `noPolicyNumber`, `noExpiryDate`.
  - `InsuranceCardDraft mergeInsuranceCards(InsuranceCardDraft primary, InsuranceCardDraft fallback)`
    — field-wise, primary wins.
  - `InsuranceCardDraft? parseInsuranceCardText(List<String> lines)`.
  - `class InsuranceCardParserReader implements DocReader<InsuranceCardDraft>`
    (onDevice; uses `ctx.ocr()`).

**Numeric date rule** (this decides what the spec leaves to "requiring
expiry after effective, term 1–13 months"):
1. If any numeric date on the card has a first number > 12, the card is
   DD/MM. If any has a second number > 12, it is MM/DD.
2. Otherwise, try both readings for the effective/expiry pair. Keep the
   readings where expiry is after effective and the term is 1–13 months.
3. If exactly one reading survives, use it. If both survive, use DD/MM when
   the card has a French label (`Date d'effet`, `Date d'expiration`,
   `N° de police`, `Assureur`), otherwise MM/DD.
4. If neither survives, both dates are null.
- ISO `YYYY-MM-DD` and month-name dates are unambiguous and are used as
  read.

- [ ] **Step 1: Write failing parser tests**, with synthetic card texts.
  - English card: lines
    `ONTARIO LIABILITY INSURANCE CARD`, `Insurer: Maple Mutual Insurance`,
    `Policy No: MM-123456-01`, `Effective Date: 2026-12-01`,
    `Expiry Date: 2027-12-01`, `2019 TOYOTA RAV4`, `VIN 2T3BFREV5KW123456`
    → all fields, year 2019, make TOYOTA, model RAV4.
  - Bilingual labels: `N° de police / Policy No. 998877`,
    `Date d'effet / Effective 01/12/2026`,
    `Date d'expiration / Expiry 01/12/2027` → effective 2026-12-01, expiry
    2027-12-01 (rule 3, French label → DD/MM; Review Focus 2).
  - The same dates with English-only labels → 2026-01-12 and 2027-01-12
    (rule 3, MM/DD).
  - Rule 1: `Effective 13/06/2026`, `Expiry 13/06/2027` → June 13.
  - Month names: `Effective Jan 15 2027`, `Expiry Jan 15, 2028`.
  - Unresolvable: effective `05/06/2027`, expiry `06/05/2027` → both dates
    null, and the policy number is still read.
  - The VIN rejects I/O/Q and anything not 17 characters.
  - A policy number on the line after a bare label (`Policy Number` then
    `PN-55`).
  - Empty or unrelated text → null.

- [ ] **Step 2: Write failing checks / merge tests**
  - Passes with policy number + expiry.
  - Fails with `[noExpiryDate]` when the expiry is missing.
  - Merge takes a missing VIN from the fallback.

- [ ] **Step 3: Run, expect FAIL.**
- [ ] **Step 4: Implement.** Labels per spec: Policy No / Policy Number / N° de police; Effective (Date) / Date d'effet; Expiry / Expiration (Date) / Date d'expiration; Insurer / Insurance Company / Assureur. VIN regex `\b[A-HJ-NPR-Z0-9]{17}\b`. Year / make / model come from a line starting with a 4-digit year 1980–2035 followed by two or more words.
- [ ] **Step 5: Run, expect PASS.**
- [ ] **Step 6: Commit** — `feat(doc_scan): read a pink slip on the phone`

### Task 6: AI reader, document type and wiring

**Files:**
- Create: `lib/features/doc_scan/data/insurance/insurance_card_llm_schema.dart`
- Create: `lib/features/doc_scan/data/insurance/llm_insurance_card_reader.dart`
- Create: `lib/features/doc_scan/domain/insurance/insurance_card_type.dart`
- Modify: `lib/features/doc_scan/providers/doc_scan_providers.dart`
- Test: `test/features/doc_scan/data/insurance/llm_insurance_card_reader_test.dart`, `test/features/doc_scan/domain/insurance/insurance_card_type_test.dart`

**Interfaces:**
- Consumes: Task 5.
- Produces:
  - `LlmInsuranceCardReader(LlmClient, {compress})`:
    - purpose `'insuranceCards'`; dates come as `YYYY-MM-DD` strings in the
      schema;
    - throws `LlmSensitiveRefused` on sensitive input, as
      `LlmCardReader` does.
  - `final class InsuranceCardType implements DocumentType<InsuranceCardDraft>`:
    - id `insuranceCard`, `PagePlan(minPages: 1, maxPages: 1)`,
      `sensitiveImages` false, `DocAiPolicy.allowed`;
    - readers
      `[if (ctx.mode == ReceiptExtractorMode.provider) LlmInsuranceCardReader, const InsuranceCardParserReader()]`.
  - `insuranceCardTypeProvider`. Scans run through the existing
    `scanPipelineProvider` (Latin recognizer).

- [ ] **Step 1: Write failing tests**
  - The reader maps a fake JSON response to a draft and sends purpose
    `insuranceCards`.
  - Malformed dates → null fields.
  - The type gives an AI + parser reader list in provider mode, and the
    parser only in the on-device and Hmm cloud modes.
  - `check` / `merge` delegate to Task 5.

- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement**, following `LlmCardReader` / `BusinessCardType`.
- [ ] **Step 4: Run, expect PASS.**
- [ ] **Step 5: Commit** — `feat(doc_scan): pink slip document type with AI provider reading`

### Task 7: Scan pink slip and Keep card on the policy form

**Files:**
- Create: `lib/features/automobile_records/domain/apply_insurance_card.dart`
- Create: `lib/features/doc_scan/providers/keep_card_provider.dart`
- Modify: `lib/features/automobile_records/presentation/screens/insurance_policy_form_screen.dart`
- Modify: `lib/core/help/help_registry.dart`, ARBs (append), `receiptScanSectionHint` (en / zh)
- Test: `test/features/automobile_records/domain/apply_insurance_card_test.dart`, `test/features/automobile_records/presentation/insurance_scan_card_test.dart`

**Interfaces:**
- Consumes: Tasks 4–6.
- Produces:
  - `class InsuranceFormValues { final String provider, policyNumber; final DateTime? effective, expiry; }`
  - `({InsuranceFormValues values, int filled}) applyInsuranceCard({required InsuranceFormValues current, InsuranceFormValues? copied, required InsuranceCardDraft draft})`
    - A field is fillable when it is empty, or when `copied != null` and
      the field still equals `copied`'s value (dates by local day).
  - `bool vinMismatch(String? cardVin, String? carVin)` — uppercase, both
    17 characters, and different.
  - `keepCardProvider`: a `Notifier<bool>` over SharedPreferences key
    `docScan.keepCard`, default true, not synced.
  - Widget keys:
    - `policy-scan-card` (OutlinedButton under the dates);
    - `policy-keep-card` (adaptive switch);
    - `policy-vin-warning` (banner).

- [ ] **Step 1: Write failing tests**
  - `applyInsuranceCard`:
    - Empty form → all four fields filled, `filled == 4`.
    - A typed provider is kept.
    - Renew mode with copied values unchanged → the card's new expiry
      replaces the copied expiry.
    - Renew mode with the user's edited expiry → kept.
  - `vinMismatch`: same VIN false; different true; a short or null VIN false.
  - Widget (fake image source, fake pipeline returning a checked draft):
    - Tapping `policy-scan-card` fills the fields and shows
      "Filled 4 fields from the card".
    - With Keep card on, Save attaches one image to the created policy.
    - With it off, no image is attached.
    - A card VIN that differs from the car's VIN shows `policy-vin-warning`,
      and Save still works.
    - In Cloud API mode, `policy-keep-card` is absent.

- [ ] **Step 2: Run, expect FAIL.**

- [ ] **Step 3: Implement.**
  - Scan via `runScanWithConsent(..., purpose: 'insuranceCards')` with
    `scanPipelineProvider` and `insuranceCardTypeProvider`, sources from
    `showScanSourceSheet(context, pdfEnabled: false)`.
  - Keep the picked bytes, and add them to `_pendingImages` at Save when
    `keepCardProvider` is on and the mode isn't Cloud API.
  - ARB keys (en / zh):
    - `insuranceScanCard` Scan pink slip / 扫描保险卡
    - `insuranceKeepCard` Keep card / 保留保险卡
    - `insuranceScanFilled` "Filled {count} fields from the card" / "已从保险卡填写 {count} 项"
    - `insuranceScanNothing` "Couldn't read the card" / "无法识别保险卡"
    - `insuranceVinWarning` "This card is for VIN {vin}, not this car" / "此保险卡的车架号为 {vin}，与本车不符"
  - `receiptScanSectionHint` adds that pink slips, like business cards,
    are read on this device in Hmm cloud AI mode (en and zh).
  - Help entries on the form: Scan pink slip, Keep card, wrong-car
    warning.

- [ ] **Step 4: Run, expect PASS**, plus the full `flutter test` and `flutter analyze`.
- [ ] **Step 5: Commit** — `feat(insurance): scan a pink slip into the policy form and keep the card`
