import 'package:flutter/material.dart';

import '../../../../l10n/gen/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/dio_error_message.dart';
import '../../../../core/widgets/button.dart';
import '../../../../core/widgets/screen_scaffold.dart';
import '../../../../core/widgets/text_field.dart';
import '../../../../core/data/data_mode.dart';
import '../../../../core/data/repository_providers.dart';
import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/help/undoable_action.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../domain/policy_renewal_rules.dart';
import '../../states/insurance_policies_state.dart';
import '../../states/insurance_renewal_service.dart';
import '../../../../core/data/attachments/attachment_providers.dart';
import '../../../../core/data/attachments/attachment_ref.dart';
import '../../../../core/data/attachments/open_attachment.dart';
import '../../../../core/data/attachments/picker/file_byte_source.dart';
import '../../../../core/data/attachments/picker/image_attachment_picker.dart';
import '../../../../core/data/attachments/picker/image_byte_source.dart';
import '../../../../core/data/attachments/scanner/document_scanner.dart';
import '../../../../core/data/attachments/resolver/attachment_resolver.dart';
import '../../../../core/data/attachments/widgets/attachments_section.dart';
import '../../../../core/contact_block/contact_info.dart';
import '../../../../core/contact_block/widgets/contact_info_editor.dart';
import '../../../doc_scan/domain/insurance/insurance_card_draft.dart';
import '../../../doc_scan/domain/scan_input.dart';
import '../../../doc_scan/domain/scan_outcome.dart';
import '../../../doc_scan/presentation/run_scan_with_consent.dart';
import '../../../doc_scan/presentation/scan_source_sheet.dart';
import '../../../doc_scan/providers/doc_scan_providers.dart';
import '../../../doc_scan/providers/keep_card_provider.dart';
import '../../../gas_log/states/automobiles_state.dart';
import '../../domain/apply_insurance_card.dart';
import '../../domain/entities/auto_insurance_policy.dart';
import '../../states/_records_automobile_id_provider.dart';
import '../../states/mutate_insurance_policy_state.dart';
import '../widgets/optional_date_picker.dart';

class InsurancePolicyFormScreen extends ConsumerStatefulWidget {
  const InsurancePolicyFormScreen({
    super.key,
    required this.automobileId,
    this.policyId,
    this.renewFromId,
  });

  final int automobileId;
  final int? policyId;

  /// Renew mode: a new policy for the term after this one.
  final int? renewFromId;

  bool get isEdit => policyId != null;
  bool get isRenew => renewFromId != null;

  @override
  ConsumerState<InsurancePolicyFormScreen> createState() =>
      _InsurancePolicyFormScreenState();
}

class _InsurancePolicyFormScreenState
    extends ConsumerState<InsurancePolicyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _providerCtrl = TextEditingController();
  final _policyNumberCtrl = TextEditingController();

  /// Embedded contact blocks, edited in place. The form owns the list; each
  /// editor reports changes rather than holding its own copy.
  List<ContactInfo> _contacts = [];

  final List<PickedImageBytes> _pendingImages = [];
  final List<PickedFileBytes> _pendingFiles = [];
  final List<VaultRef> _savedRefs = [];
  final List<VaultRef> _removedRefs = [];
  final _premiumCtrl = TextEditingController();
  final _deductibleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _currency = 'CAD';
  DateTime? _effective;
  DateTime? _expiry;
  bool _isActive = true;

  bool _loading = false;
  AutoInsurancePolicy? _existing;

  /// Renew mode: the policy being renewed, what the new term carries from
  /// it, and the draft the form was filled from.
  AutoInsurancePolicy? _renewOld;
  PolicyRenewal? _renewal;
  AutoInsurancePolicy? _renewDraft;

  /// Renew mode: the form values copied from the old policy; a scan may
  /// replace any that are still unchanged.
  InsuranceFormValues? _copied;

  bool _scanning = false;

  /// A renewal is being saved: Save stays off until it settles, so a second
  /// tap can't renew twice.
  bool _renewing = false;

  /// The last scanned pink slip photo, attached on save when Keep card is on.
  PickedImageBytes? _cardImage;
  String? _cardVin;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(recordsAutomobileIdProvider.notifier).set(widget.automobileId);
      if (widget.isEdit) _loadExisting();
      if (widget.isRenew) _loadRenewal();
    });
  }

  Future<void> _loadRenewal() async {
    setState(() => _loading = true);
    try {
      final old = await ref
          .read(insuranceRepositoryModeProvider)
          .getPolicyById(widget.automobileId, widget.renewFromId!);
      final carried = await ref
          .read(insuranceRenewalServiceProvider)
          .carryOver(old);
      final draft = renewalDraft(old, renewal: carried);
      _renewOld = old;
      _renewal = carried;
      _renewDraft = draft;
      _providerCtrl.text = draft.provider;
      _policyNumberCtrl.text = draft.policyNumber;
      _premiumCtrl.text = draft.premium.toStringAsFixed(2);
      _deductibleCtrl.text = draft.deductible?.toStringAsFixed(2) ?? '';
      _currency = draft.currency;
      _effective = draft.effectiveDate;
      _expiry = draft.expiryDate;
      _isActive = true;
      _contacts = List.of(draft.contacts);
      _copied = InsuranceFormValues(
        provider: draft.provider,
        policyNumber: draft.policyNumber,
        effective: draft.effectiveDate,
        expiry: draft.expiryDate,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadExisting() async {
    setState(() => _loading = true);
    try {
      final policy = await ref
          .read(insuranceRepositoryModeProvider)
          .getPolicyById(widget.automobileId, widget.policyId!);
      _existing = policy;
      _providerCtrl.text = policy.provider;
      _policyNumberCtrl.text = policy.policyNumber;
      _premiumCtrl.text = policy.premium.toStringAsFixed(2);
      _deductibleCtrl.text = policy.deductible?.toStringAsFixed(2) ?? '';
      _notesCtrl.text = policy.notes ?? '';
      _currency = policy.currency;
      _effective = policy.effectiveDate;
      _expiry = policy.expiryDate;
      _isActive = policy.isActive;
      _contacts = List.of(policy.contacts);
      _savedRefs
        ..clear()
        ..addAll([
          ...policy.attachments.images.whereType<VaultRef>(),
          ...policy.attachments.files.whereType<VaultRef>(),
        ]);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _providerCtrl.dispose();
    _policyNumberCtrl.dispose();
    _premiumCtrl.dispose();
    _deductibleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mutationState = ref.watch(mutateInsurancePolicyStateProvider);
    final saving = mutationState.isLoading;

    ref.listen<AsyncValue<void>>(mutateInsurancePolicyStateProvider, (_, next) {
      // Renew mode reports through its own undoable snackbar.
      if (widget.isRenew) return;
      if (next.hasValue && !next.isLoading && !next.isRefreshing) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.isEdit ? 'Policy updated' : 'Policy added'),
          ),
        );
        if (mounted) context.pop();
      }
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(dioErrorMessage(next.error!)),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });

    final existing = _existing;
    final allPolicies =
        ref.watch(insurancePoliciesStateProvider).value ?? const [];
    final showRenew =
        existing != null &&
        canRenew(existing, renewedUuids(allPolicies), DateTime.now());
    final renewOld = _renewOld;
    final df = DateFormat.yMMMd();
    final isCloudApi = ref.watch(dataModeProvider) == DataMode.cloudApi;
    final cardVin = _cardVin;
    final carVin = ref
        .watch(automobilesStateProvider)
        .value
        ?.where((a) => a.id == widget.automobileId)
        .firstOrNull
        ?.vin;

    return CommonScreenScaffold(
      title: widget.isRenew
          ? l.insuranceRenewTitle
          : (widget.isEdit ? 'Edit Insurance Policy' : 'Add Insurance Policy'),
      actions: [
        if (showRenew)
          HmmIconButton(
            key: const Key('policy-renew'),
            icon: Icons.autorenew,
            tooltip: l.insuranceRenew,
            onPressed: () => context.push(
              '/automobiles/manage/${widget.automobileId}/insurance/'
              '${existing.id}/renew',
            ),
          ),
        const HelpButton(helpId: HelpId.insurancePolicyForm),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator.adaptive())
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (renewOld != null) ...[
                      Text(
                        key: const Key('policy-renewing-line'),
                        l.insuranceRenewingLine(
                          renewOld.provider,
                          df.format(renewOld.effectiveDate.toLocal()),
                          df.format(renewOld.expiryDate.toLocal()),
                        ),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 16),
                    ],
                    AppTextFormField(
                      fieldController: _providerCtrl,
                      fieldValidator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                      label: l.recordsProvider,
                    ),
                    const SizedBox(height: 16),
                    AppTextFormField(
                      fieldController: _policyNumberCtrl,
                      fieldValidator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                      label: l.recordsPolicyNumberLabel,
                    ),
                    const SizedBox(height: 16),
                    OptionalDatePicker(
                      label: l.recordsEffectiveDate,
                      date: _effective,
                      onChanged: (d) => setState(() => _effective = d),
                    ),
                    const SizedBox(height: 16),
                    OptionalDatePicker(
                      label: l.recordsExpiryDate,
                      date: _expiry,
                      onChanged: (d) => setState(() => _expiry = d),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        key: const Key('policy-scan-card'),
                        icon: const Icon(Icons.document_scanner_outlined),
                        label: Text(l.insuranceScanCard),
                        onPressed: _scanning ? null : _scanCard,
                      ),
                    ),
                    if (!isCloudApi)
                      SwitchListTile.adaptive(
                        key: const Key('policy-keep-card'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.insuranceKeepCard),
                        value: ref.watch(keepCardProvider),
                        onChanged: (v) =>
                            ref.read(keepCardProvider.notifier).set(v),
                      ),
                    if (cardVin != null && vinMismatch(cardVin, carVin))
                      Container(
                        key: const Key('policy-vin-warning'),
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_outlined,
                              color: Theme.of(
                                context,
                              ).colorScheme.onErrorContainer,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l.insuranceVinWarning(cardVin),
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: AppTextFormField(
                            fieldController: _premiumCtrl,
                            fieldValidator: _validateAmount,
                            label: l.recordsPremium,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [_decimalFormatter],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: AppTextFormField(
                            fieldController: TextEditingController(
                              text: _currency,
                            ),
                            fieldValidator: (_) => null,
                            label: l.recordsCurrencyShort,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AppTextFormField(
                      fieldController: _deductibleCtrl,
                      fieldValidator: (v) =>
                          (v == null || v.isEmpty) ? null : _validateAmount(v),
                      label: l.recordsDeductible,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [_decimalFormatter],
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: Text(l.recordsActive),
                      value: _isActive,
                      onChanged: (v) => setState(() => _isActive = v),
                    ),
                    const SizedBox(height: 16),
                    AppTextFormField(
                      fieldController: _notesCtrl,
                      fieldValidator: (_) => null,
                      label: l.recordsNotes,
                    ),
                    // Neither contacts nor attachments reach the API yet, so
                    // in cloudApi mode offering them would take input, report
                    // success, and discard it. Same guard the service-record
                    // form uses.
                    if (ref.watch(dataModeProvider) != DataMode.cloudApi) ...[
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            l.contactBlockTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          TextButton.icon(
                            key: const Key('addContactButton'),
                            icon: const Icon(Icons.add),
                            label: Text(l.contactBlockAdd),
                            onPressed: () => setState(
                              () => _contacts = [
                                ..._contacts,
                                const ContactInfo(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (var i = 0; i < _contacts.length; i++)
                        Padding(
                          // Keyed by index so removing one does not carry the
                          // next block's controllers into the removed slot.
                          key: ValueKey('contactBlock_$i'),
                          padding: const EdgeInsets.only(bottom: 16),
                          child: ContactInfoEditor(
                            value: _contacts[i],
                            onChanged: (c) {
                              final next = List.of(_contacts);
                              next[i] = c;
                              _contacts = next;
                            },
                            onRemove: () => setState(() {
                              final next = List.of(_contacts);
                              next.removeAt(i);
                              _contacts = next;
                            }),
                          ),
                        ),
                      const SizedBox(height: 24),
                      AttachmentsSection(
                        items: _attachmentItems,
                        resolver:
                            ref.watch(attachmentResolverProvider).value ??
                            const _NullResolver(),
                        editable: true,
                        onAddImage: _addImage,
                        onAddPdf: _addPdf,
                        onRemove: _removeItem,
                        onTap: _openItem,
                      ),
                    ],
                    const SizedBox(height: 24),
                    HighlightButton(
                      text: saving
                          ? 'Saving...'
                          : widget.isRenew
                          ? l.insuranceRenew
                          : (widget.isEdit ? 'Save Changes' : 'Add Policy'),
                      onPressed: saving || _renewing ? () {} : _submit,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  List<AttachmentItem> get _attachmentItems => [
    for (final p in _pendingImages) PendingImageItem(p),
    for (final r in _savedRefs)
      if (r.contentType.startsWith('image/')) SavedAttachmentItem(r),
    for (final p in _pendingFiles) PendingFileItem(p),
    for (final r in _savedRefs)
      if (!r.contentType.startsWith('image/')) SavedAttachmentItem(r),
  ];

  Future<void> _addImage() async {
    final pick = await ref
        .read(imageByteSourceProvider)
        .pick(AttachmentPickSource.gallery);
    // The picker is an OS sheet; the user can leave the form while it is open.
    if (pick == null || !mounted) return;
    setState(() => _pendingImages.add(pick));
  }

  Future<void> _addPdf() async {
    final pick = await ref.read(fileByteSourceProvider).pickPdf();
    if (pick == null || !mounted) return;
    setState(() => _pendingFiles.add(pick));
  }

  void _removeItem(AttachmentItem item) {
    setState(() {
      switch (item) {
        case PendingImageItem(:final pick):
          _pendingImages.remove(pick);
        case PendingFileItem(:final pick):
          _pendingFiles.remove(pick);
        case SavedAttachmentItem(:final ref):
          // Removed from the policy now, deleted from the vault on save -
          // cancelling the form must not destroy bytes.
          _savedRefs.remove(ref);
          _removedRefs.add(ref);
      }
    });
  }

  Future<void> _openItem(AttachmentItem item) async {
    // A pending pick has no vault path yet; openable once saved.
    if (item is! SavedAttachmentItem) return;
    final err = await openAttachment(ref, item.ref);
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  String? _validateAmount(String? v) {
    if (v == null || v.trim().isEmpty) return 'Required';
    final n = double.tryParse(v);
    if (n == null) return 'Invalid number';
    if (n < 0) return 'Cannot be negative';
    return null;
  }

  static final _decimalFormatter = FilteringTextInputFormatter.allow(
    RegExp(r'[0-9.]'),
  );

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_effective == null || _expiry == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.recordsDatesRequired)));
      return;
    }
    if (!_effective!.isBefore(_expiry!)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.recordsDateOrderInvalid)));
      return;
    }

    final policy = AutoInsurancePolicy(
      id: _existing?.id ?? 0,
      automobileId: widget.automobileId,
      provider: _providerCtrl.text.trim(),
      policyNumber: _policyNumberCtrl.text.trim(),
      effectiveDate: _effective!,
      expiryDate: _expiry!,
      premium: double.parse(_premiumCtrl.text),
      currency: _currency,
      deductible: _deductibleCtrl.text.trim().isEmpty
          ? null
          : double.parse(_deductibleCtrl.text),
      coverage: (_existing ?? _renewDraft)?.coverage ?? const [],
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      isActive: _isActive,
      contacts: _contacts,
      noteUuid: _existing?.noteUuid,
      // An edit keeps the renewal link and keys a newer build wrote.
      renewal: widget.isRenew ? _renewal : _existing?.renewal,
      extraFields: _existing?.extraFields ?? const {},
      // Retained refs only; newly picked bytes have no vault path until the
      // state writes them against the saved note id.
      attachments: (_existing?.attachments ?? NoteAttachments.empty).copyWith(
        clearPrimaryImage: true,
        images: _savedRefs
            .where((r) => r.contentType.startsWith('image/'))
            .toList(),
        files: _savedRefs
            .where((r) => !r.contentType.startsWith('image/'))
            .toList(),
      ),
    );

    if (widget.isRenew) {
      await _submitRenewal(policy);
      return;
    }

    final notifier = ref.read(mutateInsurancePolicyStateProvider.notifier);
    if (widget.isEdit) {
      await notifier.edit(
        widget.automobileId,
        _existing!.id,
        policy,
        pendingImages: _imagesToSave,
        pendingFiles: _pendingFiles,
        removed: _removedRefs,
      );
    } else {
      await notifier.create(
        widget.automobileId,
        policy,
        pendingImages: _imagesToSave,
        pendingFiles: _pendingFiles,
      );
    }
  }

  /// Picked images plus the scanned card when Keep card is on (never in
  /// Cloud API mode, which has no attachments).
  List<PickedImageBytes> get _imagesToSave {
    final card = _cardImage;
    final keep =
        card != null &&
        ref.read(keepCardProvider) &&
        ref.read(dataModeProvider) != DataMode.cloudApi;
    return [..._pendingImages, if (keep) card];
  }

  /// What a scan did: filled fields, read a card the form already matches,
  /// or found nothing readable.
  String _scanMessage(
    AppLocalizations l,
    InsuranceCardDraft? draft,
    int? filled,
  ) {
    if (draft == null || draft.isEmpty) return l.insuranceScanNothing;
    if ((filled ?? 0) > 0) return l.insuranceScanFilled(filled!);
    final number = draft.policyNumber?.trim();
    final expiry = draft.expiryDate;
    if (number == null || number.isEmpty || expiry == null) {
      return l.insuranceScanMatchesPlain;
    }
    return l.insuranceScanMatches(number, DateFormat.yMMMd().format(expiry));
  }

  /// Reads a pink slip and fills the empty (or, renewing, still copied)
  /// fields. Messages are shown here.
  Future<void> _scanCard() async {
    final l = AppLocalizations.of(context);
    final source = await showScanSourceSheet(context, pdfEnabled: false);
    if (source == null || !mounted) return;
    final pick = source == ScanSource.camera
        ? AttachmentPickSource.camera
        : AttachmentPickSource.gallery;
    PickedImageBytes? picked;
    if (source == ScanSource.camera) {
      // Like the driver's licence: the OS document scanner finds the card's
      // edges, crops, straightens and removes shadows, so both the reading
      // and the kept image are of the card itself.
      final scanner = ref.read(documentScannerProvider);
      if (await scanner.isAvailable()) {
        final pages = await scanner.scan();
        if (!mounted || pages.isEmpty) return;
        picked = pages.first;
      }
    }
    picked ??= await ref.read(imageByteSourceProvider).pick(pick);
    final card = picked;
    if (card == null || !mounted) return;
    setState(() {
      _scanning = true;
      _cardImage = card;
    });
    try {
      final pipeline = ref.read(scanPipelineProvider);
      final type = ref.read(insuranceCardTypeProvider);
      final attempt = await runScanWithConsent<InsuranceCardDraft>(
        context,
        ref,
        () => pipeline.run(
          type,
          ScanInput(
            bytes: card.bytes,
            contentType: card.contentType ?? 'image/jpeg',
          ),
        ),
        purpose: 'insuranceCards',
      );
      if (attempt == null || !mounted) return;
      final InsuranceCardDraft? draft;
      switch (attempt) {
        case ScanAttemptMessage<InsuranceCardDraft>(:final message):
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(message)));
          return;
        case ScanAttemptOutcome<InsuranceCardDraft>(:final outcome):
          draft = switch (outcome) {
            ScanChecked<InsuranceCardDraft>(:final draft) => draft,
            ScanUnchecked<InsuranceCardDraft>(:final bestPartial) =>
              bestPartial,
            ScanEmpty<InsuranceCardDraft>() => null,
          };
      }
      final r = draft == null
          ? null
          : applyInsuranceCard(
              current: InsuranceFormValues(
                provider: _providerCtrl.text,
                policyNumber: _policyNumberCtrl.text,
                effective: _effective,
                expiry: _expiry,
              ),
              copied: _copied,
              draft: draft,
            );
      setState(() {
        _cardVin = draft?.vin;
        if (r == null) return;
        if (_providerCtrl.text != r.values.provider) {
          _providerCtrl.text = r.values.provider;
        }
        if (_policyNumberCtrl.text != r.values.policyNumber) {
          _policyNumberCtrl.text = r.values.policyNumber;
        }
        _effective = r.values.effective;
        _expiry = r.values.expiry;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_scanMessage(l, draft, r?.filled))),
      );
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  /// Saves the new term, then moves the car's insurance fields; one Undo
  /// reverses both. The old policy is left as it is (locally).
  Future<void> _submitRenewal(AutoInsurancePolicy policy) async {
    final l = AppLocalizations.of(context);
    final old = _renewOld;
    if (old == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.insuranceRenewFailed)));
      return;
    }
    final notifier = ref.read(mutateInsurancePolicyStateProvider.notifier);
    final service = ref.read(insuranceRenewalServiceProvider);
    final router = GoRouter.of(context);
    final autoId = widget.automobileId;
    final images = _imagesToSave;
    RenewalUndo? undo;
    setState(() => _renewing = true);
    await showUndoableAction(
      context,
      busyKey: 'insurance-renew-${old.id}',
      run: () async {
        final created = await notifier.create(
          autoId,
          policy,
          pendingImages: images,
          pendingFiles: List.of(_pendingFiles),
        );
        if (created == null) throw StateError('renewal not saved');
        try {
          undo = await service.afterCreate(
            autoId: autoId,
            old: old,
            created: created,
          );
        } catch (_) {
          // Don't leave a half-made renewal behind to be renewed again.
          await service.undo(
            RenewalUndo(autoId: autoId, createdId: created.id),
          );
          rethrow;
        }
      },
      undo: () async {
        final u = undo;
        if (u != null) await service.undo(u);
      },
      done: l.insuranceRenewDone,
      failed: l.insuranceRenewFailed,
      undone: l.insuranceRenewUndone,
      undoFailed: l.insuranceRenewUndoFailed,
    );
    if (!mounted) return;
    setState(() => _renewing = false);
    if (undo != null) router.pop();
  }
}

class _NullResolver implements IAttachmentResolver {
  const _NullResolver();
  @override
  Future<Uint8List?> resolve(AttachmentRef ref) async => null;
}
