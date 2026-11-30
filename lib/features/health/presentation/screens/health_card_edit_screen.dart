import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/data/attachments/attachment_ref.dart';
import '../../../../core/data/attachments/picker/image_attachment_picker.dart';
import '../../../../core/data/attachments/picker/image_byte_source.dart';
import '../../../../core/data/attachments/scanner/document_scanner.dart';
import '../../../../core/data/vault/ensure_vault_unlocked.dart';
import '../../../../core/data/vault/vault_session.dart';
import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../core/widgets/screen_scaffold.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../doc_scan/domain/ids/health_card_type.dart';
import '../../../doc_scan/domain/scan_input.dart';
import '../../../doc_scan/domain/scan_outcome.dart';
import '../../../doc_scan/providers/doc_scan_providers.dart';
import '../../domain/apply_health_card_scan.dart';
import '../../domain/health_card.dart';
import '../../states/health_card_state.dart';

/// Add, edit or renew the health card. In [renew] mode the scanner opens
/// straight away and the scanned card replaces the old one's dates, version
/// code and photos; anything it couldn't read keeps the old value, marked.
class HealthCardEditScreen extends ConsumerStatefulWidget {
  const HealthCardEditScreen({super.key, this.renew = false});

  final bool renew;

  @override
  ConsumerState<HealthCardEditScreen> createState() =>
      _HealthCardEditScreenState();
}

class _HealthCardEditScreenState extends ConsumerState<HealthCardEditScreen> {
  final _province = TextEditingController();
  final _number = TextEditingController();
  final _version = TextEditingController();
  DateTime? _issued;
  DateTime? _expiry;

  /// The card as loaded; renewing compares the expiry against it.
  HealthCard? _loaded;
  bool _seeded = false;
  bool _scanning = false;
  PickedImageBytes? _newFront;
  PickedImageBytes? _newBack;
  bool _removeFront = false;
  bool _removeBack = false;
  Set<String> _notRead = const {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      ref.read(vaultSessionProvider.notifier).refresh();
      if (widget.renew) {
        final card = await ref.read(healthCardStateProvider.future);
        if (!mounted) return;
        _seed(card);
        await _scan();
      }
    });
  }

  @override
  void dispose() {
    _province.dispose();
    _number.dispose();
    _version.dispose();
    super.dispose();
  }

  void _seed(HealthCard? c) {
    if (_seeded) return;
    _seeded = true;
    _loaded = c;
    _province.text = c?.province ?? 'Ontario';
    _number.text = c?.number ?? '';
    _version.text = c?.versionCode ?? '';
    _issued = c?.issuedDate;
    _expiry = c?.expiryDate;
  }

  String? _orNull(String v) => v.trim().isEmpty ? null : v.trim();

  HealthCard _formCard() => (_loaded ?? const HealthCard()).copyWith(
    province: _orNull(_province.text),
    number: _orNull(_number.text.replaceAll(RegExp(r'[\s-]'), '')),
    versionCode: _orNull(_version.text.toUpperCase()),
    issuedDate: _issued,
    expiryDate: _expiry,
  );

  bool get _expiryUnchanged =>
      widget.renew &&
      _loaded?.expiryDate != null &&
      _expiry != null &&
      DateUtils.isSameDay(_loaded!.expiryDate, _expiry);

  /// Front and back: the document scanner where there is one, otherwise the
  /// camera twice (front, then back; the back may be skipped).
  Future<List<PickedImageBytes>> _capture() async {
    final scanner = ref.read(documentScannerProvider);
    if (await scanner.isAvailable()) {
      final pages = await scanner.scan();
      return pages.take(2).toList();
    }
    final source = ref.read(imageByteSourceProvider);
    final front = await source.pick(AttachmentPickSource.camera);
    if (front == null) return const [];
    final back = await source.pick(AttachmentPickSource.camera);
    return [front, ?back];
  }

  Future<void> _scan() async {
    final l = AppLocalizations.of(context);
    if (!await ensureVaultUnlocked(context, ref)) return;
    if (!mounted) return;
    setState(() => _scanning = true);
    try {
      final pages = await _capture();
      if (!mounted || pages.isEmpty) return;
      final pipeline = ref.read(scanPipelineProvider);
      final type = ref.read(healthCardTypeProvider);
      HealthCardDraft draft = const HealthCardDraft();
      for (final p in pages) {
        final outcome = await pipeline.run(
          type,
          ScanInput(
            bytes: p.bytes,
            contentType: p.contentType ?? 'image/jpeg',
            sensitive: true,
          ),
        );
        final read = switch (outcome) {
          ScanChecked<HealthCardDraft>(:final draft) => draft,
          ScanUnchecked<HealthCardDraft>(:final bestPartial) => bestPartial,
          ScanEmpty<HealthCardDraft>() => null,
        };
        if (read != null) draft = type.merge(draft, read);
      }
      if (!mounted) return;
      // Renewing replaces the photos; otherwise ask before replacing saved
      // ones (the scan may only have been for a missing field).
      final hasSaved =
          _loaded?.frontImage != null || _loaded?.backImage != null;
      final usePhotos = widget.renew || !hasSaved || await _confirmReplace();
      if (!mounted) return;
      final r = applyHealthCardScan(
        current: _formCard(),
        draft: draft,
        renew: widget.renew,
      );
      setState(() {
        if (usePhotos) {
          _newFront = pages.first;
          _removeFront = false;
          if (pages.length > 1) {
            _newBack = pages[1];
            _removeBack = false;
          } else if (widget.renew && _loaded?.backImage != null) {
            // The old card isn't kept: a front-only renewal drops its back.
            _removeBack = true;
          }
        }
        _province.text = r.card.province ?? '';
        _number.text = r.card.number ?? '';
        _version.text = r.card.versionCode ?? '';
        _issued = r.card.issuedDate;
        _expiry = r.card.expiryDate;
        _notRead = r.notRead;
      });
      final message = draft.isEmpty
          ? l.healthCardScanNothing
          : r.filled > 0
          ? l.healthCardScanFilled(r.filled)
          : l.healthCardScanMatches;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      debugPrint('Health card scan failed: ${e.runtimeType}');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.healthCardScanNothing)));
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<bool> _confirmReplace() async {
    final l = AppLocalizations.of(context);
    final apple =
        Theme.of(context).platform == TargetPlatform.iOS ||
        Theme.of(context).platform == TargetPlatform.macOS;
    final title = Text(l.healthCardReplacePhotosTitle);
    final body = Text(l.healthCardReplacePhotosBody);
    final Future<bool?> dialog = apple
        ? showCupertinoDialog<bool>(
            context: context,
            builder: (ctx) => CupertinoAlertDialog(
              title: title,
              content: body,
              actions: [
                CupertinoDialogAction(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(l.healthCardKeepPhotos),
                ),
                CupertinoDialogAction(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(l.healthCardUseScanned),
                ),
              ],
            ),
          )
        : showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: title,
              content: body,
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(l.healthCardKeepPhotos),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(l.healthCardUseScanned),
                ),
              ],
            ),
          );
    return await dialog ?? false;
  }

  Future<void> _takePhoto({required bool front}) async {
    if (!await ensureVaultUnlocked(context, ref)) return;
    if (!mounted) return;
    final pick = await ref
        .read(imageByteSourceProvider)
        .pick(AttachmentPickSource.camera);
    if (pick == null || !mounted) return;
    setState(() {
      if (front) {
        _newFront = pick;
        _removeFront = false;
      } else {
        _newBack = pick;
        _removeBack = false;
      }
    });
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
    // New photos are encrypted with the vault key: make sure it is open
    // (it relocks while the app is paused, e.g. for the camera).
    if (_newFront != null || _newBack != null) {
      if (!await ensureVaultUnlocked(context, ref)) return;
      if (!mounted) return;
    }
    final old = _loaded;
    final dropFront = _newFront != null || _removeFront;
    final dropBack = _newBack != null || _removeBack;
    final removed = <VaultRef>[
      if (dropFront && old?.frontImage != null) old!.frontImage!,
      if (dropBack && old?.backImage != null) old!.backImage!,
    ];
    var card = _formCard();
    if (_removeFront && _newFront == null) {
      card = card.copyWith(frontImage: null);
    }
    if (_removeBack && _newBack == null) {
      card = card.copyWith(backImage: null);
    }
    final notifier = ref.read(healthCardStateProvider.notifier);
    await notifier.save(
      card,
      newFront: _newFront,
      newBack: _newBack,
      removed: removed,
    );
    if (!mounted) return;
    if (ref.read(healthCardStateProvider).hasError) {
      messenger.showSnackBar(SnackBar(content: Text(l.healthCardSaveFailed)));
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(l.healthCardSaved)));
    if (router.canPop()) router.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(healthCardStateProvider);
    if (async.hasValue) _seed(async.value);

    return CommonScreenScaffold(
      title: widget.renew ? l.healthCardRenew : l.healthCardTitle,
      actions: const [HelpButton(helpId: HelpId.healthCardEdit)],
      child: ListView(
        children: [
          OutlinedButton.icon(
            key: const Key('health-card-scan'),
            icon: const Icon(Icons.document_scanner_outlined),
            label: Text(l.healthCardScan),
            onPressed: _scanning ? null : _scan,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _slot(l.healthCardFront, _newFront, true)),
              const SizedBox(width: 12),
              Expanded(child: _slot(l.healthCardBack, _newBack, false)),
            ],
          ),
          const SizedBox(height: 16),
          _field(l.healthCardProvince, _province, 'province'),
          _field(l.healthCardNumber, _number, 'number', number: true),
          _field(l.healthCardVersion, _version, 'versionCode'),
          _dateRow(
            l.healthCardIssued,
            _issued,
            'issuedDate',
            (d) => setState(() => _issued = d),
          ),
          _dateRow(
            l.healthCardExpiry,
            _expiry,
            'expiryDate',
            (d) => setState(() => _expiry = d),
          ),
          if (_expiryUnchanged)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l.healthCardExpiryUnchanged,
                key: const Key('health-card-expiry-unchanged-warning'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('health-card-save'),
            onPressed: async.isLoading ? null : _save,
            child: Text(MaterialLocalizations.of(context).saveButtonLabel),
          ),
        ],
      ),
    );
  }

  Widget? _notReadHint(String field) => _notRead.contains(field)
      ? Text(
          AppLocalizations.of(context).healthCardNotRead,
          key: Key('health-card-not-read-$field'),
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        )
      : null;

  Widget _field(
    String label,
    TextEditingController c,
    String field, {
    bool number = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      key: Key('health-card-field-$field'),
      controller: c,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        helper: _notReadHint(field),
      ),
    ),
  );

  Widget _dateRow(
    String label,
    DateTime? value,
    String field,
    ValueChanged<DateTime> onChanged,
  ) {
    final l = AppLocalizations.of(context);
    final hint = _notReadHint(field);
    return ListTile(
      key: Key('health-card-field-$field'),
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value == null
                ? l.healthCardNotSet
                : DateFormat.yMMMd().format(value),
          ),
          ?hint,
        ],
      ),
      trailing: const Icon(Icons.calendar_today_outlined),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? DateTime.now(),
          firstDate: DateTime(1950),
          lastDate: DateTime(2100),
        );
        if (picked != null) onChanged(picked);
      },
    );
  }

  Widget _slot(String label, PickedImageBytes? pending, bool front) {
    final cs = Theme.of(context).colorScheme;
    final removed = front ? _removeFront : _removeBack;
    final saved = removed
        ? null
        : (front ? _loaded?.frontImage : _loaded?.backImage);
    final Widget body = pending != null
        ? Image.memory(pending.bytes, fit: BoxFit.cover)
        : Center(
            child: Icon(
              saved != null ? Icons.lock_outline : Icons.add_a_photo_outlined,
              color: cs.onSurfaceVariant,
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.labelLarge),
            ),
            if (pending != null || saved != null)
              HmmIconButton(
                key: Key('health-card-remove-${front ? 'front' : 'back'}'),
                icon: Icons.delete_outline,
                tooltip: AppLocalizations.of(context).healthCardRemovePhoto,
                onPressed: () => _removePhoto(front: front),
              ),
          ],
        ),
        const SizedBox(height: 4),
        InkWell(
          key: Key('health-card-photo-${front ? 'front' : 'back'}'),
          onTap: () => _takePhoto(front: front),
          child: Container(
            height: 100,
            decoration: BoxDecoration(
              border: Border.all(color: cs.outlineVariant),
              borderRadius: BorderRadius.circular(8),
            ),
            clipBehavior: Clip.antiAlias,
            child: body,
          ),
        ),
      ],
    );
  }
}
