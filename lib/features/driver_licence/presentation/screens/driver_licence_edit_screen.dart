import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/attachments/attachment_ref.dart';
import '../../../../core/data/attachments/picker/image_byte_source.dart';
import '../../../../core/data/vault/ensure_vault_unlocked.dart';
import '../../../../core/data/vault/vault_session.dart';
import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/widgets/screen_scaffold.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../doc_scan/domain/doc_ai_policy.dart';
import '../../../doc_scan/domain/ids/driver_licence_type.dart';
import '../../../doc_scan/domain/scan_input.dart';
import '../../../doc_scan/domain/scan_outcome.dart';
import '../../../doc_scan/providers/doc_scan_providers.dart';
import '../../../id_card/capture_id_card_side.dart';
import '../../../id_card/presentation/id_card_fields.dart';
import '../../../id_card/presentation/id_card_scan_slot.dart';
import '../../domain/apply_licence_scan.dart';
import '../../domain/driver_licence.dart';
import '../../states/driver_licence_state.dart';

const _k = 'licence';

/// Add, edit or renew the licence, like the health card: tap Front or Back
/// to scan that side. The back's barcode gives the number; the front's text
/// gives the dates, class and province. Renewing replaces those; anything
/// the scan couldn't read keeps the old value, marked.
class DriverLicenceEditScreen extends ConsumerStatefulWidget {
  const DriverLicenceEditScreen({super.key, this.renew = false});

  final bool renew;

  @override
  ConsumerState<DriverLicenceEditScreen> createState() =>
      _DriverLicenceEditScreenState();
}

class _DriverLicenceEditScreenState
    extends ConsumerState<DriverLicenceEditScreen> {
  final _number = TextEditingController();
  final _class = TextEditingController();
  final _province = TextEditingController();
  DateTime? _issued;
  DateTime? _expiry;

  /// The licence as loaded; renewing compares the expiry against it.
  DriverLicence? _loaded;
  bool _seeded = false;
  bool _scanning = false;
  PickedImageBytes? _newFront;
  PickedImageBytes? _newBack;
  bool _removeFront = false;
  bool _removeBack = false;
  Set<String> _notRead = const {};

  /// What every side scanned so far has read; renewing marks the fields
  /// none of them read. The barcode's number, read first, outranks a
  /// number-like string in the front's text.
  LicenceDraft _sessionRead = const LicenceDraft();

  /// The number from a barcode this session, and the number a scan last put
  /// in the field (so the barcode can replace it, but not a typed one).
  String? _barcodeNumber;
  String? _scannedNumber;

  LicenceDraft _withNumber(LicenceDraft d, String? number) => LicenceDraft(
    number: number,
    licenceClass: d.licenceClass,
    jurisdiction: d.jurisdiction,
    issuedDate: d.issuedDate,
    expiryDate: d.expiryDate,
    rawText: d.rawText,
    draftSource: d.draftSource,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(vaultSessionProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _number.dispose();
    _class.dispose();
    _province.dispose();
    super.dispose();
  }

  void _seed(DriverLicence? c) {
    if (_seeded) return;
    _seeded = true;
    _loaded = c;
    _number.text = c?.number ?? '';
    _class.text = c?.licenceClass ?? '';
    // Only a new licence starts with Ontario; a saved one is left as it is.
    _province.text = c == null ? 'Ontario' : (c.jurisdiction ?? '');
    _issued = c?.issuedDate;
    _expiry = c?.expiryDate;
  }

  String? _orNull(String v) => v.trim().isEmpty ? null : v.trim();

  DriverLicence _form() => (_loaded ?? const DriverLicence()).copyWith(
    number: _orNull(_number.text),
    licenceClass: _orNull(_class.text),
    jurisdiction: _orNull(_province.text),
    issuedDate: _issued,
    expiryDate: _expiry,
  );

  bool get _expiryUnchanged =>
      widget.renew &&
      _loaded?.expiryDate != null &&
      _expiry != null &&
      DateUtils.isSameDay(_loaded!.expiryDate, _expiry);

  /// Tap Front or Back: scan that side, keep it as that side's photo, and
  /// fill the form from what it shows.
  Future<void> _scanSide({required bool front}) async {
    final l = AppLocalizations.of(context);
    if (!await ensureVaultUnlocked(context, ref)) return;
    if (!mounted) return;
    setState(() => _scanning = true);
    try {
      final page = await captureIdCardSide(ref);
      if (!mounted || page == null) return;
      final type = ref.read(driverLicenceTypeProvider);
      final outcome = await ref
          .read(scanPipelineProvider)
          .run(
            type,
            ScanInput(
              bytes: page.bytes,
              contentType: page.contentType ?? 'image/jpeg',
              sensitive: true,
            ),
          );
      if (!mounted) return;
      final read =
          switch (outcome) {
            ScanChecked<LicenceDraft>(:final draft) => draft,
            ScanUnchecked<LicenceDraft>(:final bestPartial) => bestPartial,
            ScanEmpty<LicenceDraft>() => null,
          } ??
          const LicenceDraft();
      // The barcode's number is exact: it outranks the text's, whichever
      // side was scanned first.
      if (read.draftSource == DraftSource.machineReadable &&
          read.number != null) {
        _barcodeNumber = read.number;
      }
      _sessionRead = type.merge(_sessionRead, read);
      // Fill from this scan only, so a later scan never undoes a hand fix;
      // the session is only for marking what nothing has read.
      final r = applyLicenceScan(
        current: _form(),
        draft: _withNumber(read, _barcodeNumber ?? read.number),
        renew: widget.renew,
      );
      final all = applyLicenceScan(
        current: _form(),
        draft: _withNumber(_sessionRead, _barcodeNumber ?? _sessionRead.number),
        renew: widget.renew,
      );
      var number = r.licence.number ?? '';
      // A number a scan put in (or none) gives way to the barcode's.
      if (_barcodeNumber != null &&
          (_number.text.trim().isEmpty || _number.text == _scannedNumber)) {
        number = _barcodeNumber!;
      }
      if (number != _number.text) _scannedNumber = number;
      setState(() {
        if (front) {
          _newFront = page;
          _removeFront = false;
        } else {
          _newBack = page;
          _removeBack = false;
        }
        _number.text = number;
        _class.text = r.licence.licenceClass ?? '';
        _province.text = r.licence.jurisdiction ?? '';
        _issued = r.licence.issuedDate;
        _expiry = r.licence.expiryDate;
        _notRead = all.notRead;
      });
      final message = read.isEmpty
          ? l.licenceScanNothing
          : r.filled > 0
          ? l.licenceScanFilled(r.filled)
          : l.licenceScanMatches;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      debugPrint('Licence scan failed: ${e.runtimeType}');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.licenceScanNothing)));
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  void _removePhoto({required bool front}) => setState(() {
    if (front) {
      _newFront = null;
      _removeFront = true;
    } else {
      _newBack = null;
      _removeBack = true;
    }
  });

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    // New photos are encrypted with the vault key: make sure it is open (it
    // relocks while the app is paused, e.g. for the camera).
    if (_newFront != null || _newBack != null) {
      if (!await ensureVaultUnlocked(context, ref)) return;
      if (!mounted) return;
    }
    final old = _loaded;
    final dropFront = _newFront != null || _removeFront;
    // Renewing: the old licence isn't kept, so a back that wasn't rescanned
    // goes too.
    final dropBack =
        _newBack != null ||
        _removeBack ||
        (widget.renew && _newFront != null && old?.backImage != null);
    final removed = <VaultRef>[
      if (dropFront && old?.frontImage != null) old!.frontImage!,
      if (dropBack && old?.backImage != null) old!.backImage!,
    ];
    var licence = _form();
    if (_removeFront && _newFront == null) {
      licence = licence.copyWith(frontImage: null);
    }
    if (dropBack && _newBack == null) {
      licence = licence.copyWith(backImage: null);
    }
    await ref
        .read(driverLicenceStateProvider.notifier)
        .save(
          licence,
          newFront: _newFront,
          newBack: _newBack,
          removed: removed,
        );
    if (!mounted) return;
    if (ref.read(driverLicenceStateProvider).hasError) {
      messenger.showSnackBar(SnackBar(content: Text(l.licenceSaveFailed)));
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(l.licenceSaved)));
    if (router.canPop()) router.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(driverLicenceStateProvider);
    if (async.hasValue) _seed(async.value);

    return CommonScreenScaffold(
      title: widget.renew ? l.licenceRenew : l.licenceEdit,
      actions: const [HelpButton(helpId: HelpId.licenceEdit)],
      child: ListView(
        children: [
          Row(
            children: [
              Expanded(child: _slot(l.licenceFront, _newFront, true)),
              const SizedBox(width: 12),
              Expanded(child: _slot(l.licenceBack, _newBack, false)),
            ],
          ),
          const SizedBox(height: 16),
          _field(l.licenceNumber, _number, 'number'),
          _field(l.licenceClass, _class, 'licenceClass'),
          _field(l.licenceJurisdiction, _province, 'jurisdiction'),
          _date(
            l.licenceIssued,
            _issued,
            'issuedDate',
            (d) => setState(() => _issued = d),
          ),
          _date(
            l.licenceExpires,
            _expiry,
            'expiryDate',
            (d) => setState(() => _expiry = d),
          ),
          if (_expiryUnchanged)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l.licenceExpiryUnchanged,
                key: const Key('$_k-expiry-unchanged-warning'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('$_k-save'),
            onPressed: async.isLoading ? null : _save,
            child: Text(MaterialLocalizations.of(context).saveButtonLabel),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController c, String field) =>
      IdCardTextField(
        keyPrefix: _k,
        field: field,
        label: label,
        controller: c,
        notRead: _notRead.contains(field),
        notReadLabel: AppLocalizations.of(context).licenceNotRead,
      );

  Widget _date(
    String label,
    DateTime? value,
    String field,
    ValueChanged<DateTime> onChanged,
  ) => IdCardDateField(
    keyPrefix: _k,
    field: field,
    label: label,
    notSetLabel: AppLocalizations.of(context).licenceNotSet,
    value: value,
    notRead: _notRead.contains(field),
    notReadLabel: AppLocalizations.of(context).licenceNotRead,
    onChanged: onChanged,
  );

  Widget _slot(String label, PickedImageBytes? pending, bool front) {
    final removed = front ? _removeFront : _removeBack;
    return IdCardScanSlot(
      keyPrefix: _k,
      front: front,
      label: label,
      removeTooltip: AppLocalizations.of(context).licenceRemovePhoto,
      pending: pending,
      saved: removed
          ? null
          : (front ? _loaded?.frontImage : _loaded?.backImage),
      busy: _scanning,
      onScan: () => _scanSide(front: front),
      onRemove: () => _removePhoto(front: front),
    );
  }
}
