import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/data/vault/ensure_vault_unlocked.dart';
import '../../../../core/data/vault/vault_session.dart';
import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../core/widgets/screen_scaffold.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../id_card/id_card_mask.dart';
import '../../../id_card/presentation/id_card_photo_thumbs.dart';
import '../../domain/driver_licence.dart';
import '../../states/driver_licence_state.dart';
import '../widgets/vault_locked_notice.dart';
import 'licence_show_screen.dart';

/// The licence, read only, like the health card: photos (protected), the
/// number with Copy, class, province and dates. Edit and Renew open the
/// editor; tapping a photo shows it full screen.
class DriverLicenceScreen extends ConsumerStatefulWidget {
  const DriverLicenceScreen({super.key});

  @override
  ConsumerState<DriverLicenceScreen> createState() =>
      _DriverLicenceScreenState();
}

class _DriverLicenceScreenState extends ConsumerState<DriverLicenceScreen> {
  @override
  void initState() {
    super.initState();
    // Resolve the real vault state: it starts at "locked" until refreshed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(vaultSessionProvider.notifier).refresh();
    });
  }

  String _day(DateTime d) => DateFormat.yMMMd().format(d);

  Future<void> _show(DriverLicence licence, {required bool front}) async {
    // The photos are encrypted: opening them needs the vault, nothing more.
    if (!await ensureVaultUnlocked(context, ref)) return;
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            LicenceShowScreen(licence: licence, showBackFirst: !front),
      ),
    );
  }

  Future<void> _copy(String number) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: number));
    messenger.showSnackBar(SnackBar(content: Text(l.licenceNumberCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(driverLicenceStateProvider);
    final licence = async.value;
    final vault = ref.watch(vaultSessionProvider);

    return CommonScreenScaffold(
      title: l.licenceTitle,
      actions: [
        if (licence != null) ...[
          HmmIconButton(
            key: const Key('licence-renew'),
            icon: Icons.autorenew,
            tooltip: l.licenceRenew,
            onPressed: () => context.push('/licence/edit?renew=1'),
          ),
          HmmIconButton(
            key: const Key('licence-edit'),
            icon: Icons.edit_outlined,
            tooltip: l.licenceEdit,
            onPressed: () => context.push('/licence/edit'),
          ),
        ],
        const HelpButton(helpId: HelpId.licence),
      ],
      // Three states, and only one means "no licence": while loading or
      // after a failed read the licence may well exist.
      child: async.isLoading && !async.hasValue
          ? const Center(
              key: Key('licence-loading'),
              child: CircularProgressIndicator.adaptive(),
            )
          : async.hasError && licence == null
          ? Center(
              child: Text(
                l.licenceLoadFailed,
                key: const Key('licence-load-failed'),
              ),
            )
          : licence == null
          ? Center(
              child: FilledButton.icon(
                key: const Key('licence-add'),
                icon: const Icon(Icons.add),
                label: Text(l.licenceAdd),
                onPressed: () => context.push('/licence/edit'),
              ),
            )
          : ListView(
              children: [
                // One full notice with a working Unlock; the photos only
                // show a lock.
                if (licence.hasImages && vault != VaultStatus.unlocked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: VaultLockedNotice(status: vault),
                  ),
                IdCardPhotoThumbs(
                  keyPrefix: 'licence',
                  frontLabel: l.licenceFront,
                  backLabel: l.licenceBack,
                  noPhotoLabel: l.licenceNoImages,
                  front: licence.frontImage,
                  back: licence.backImage,
                  onOpen: (front) => _show(licence, front: front),
                ),
                const SizedBox(height: 16),
                if ((licence.number ?? '').isNotEmpty)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.licenceNumber),
                    subtitle: Text(
                      maskIdNumber(licence.number!),
                      key: const Key('licence-number'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    trailing: HmmIconButton(
                      key: const Key('licence-copy-number'),
                      icon: Icons.copy,
                      tooltip: l.licenceCopyNumber,
                      onPressed: () => _copy(licence.number!),
                    ),
                  ),
                if ((licence.licenceClass ?? '').isNotEmpty)
                  _row(l.licenceClass, licence.licenceClass!),
                if ((licence.jurisdiction ?? '').isNotEmpty)
                  _row(l.licenceJurisdiction, licence.jurisdiction!),
                if (licence.issuedDate != null)
                  _row(l.licenceIssued, _day(licence.issuedDate!)),
                if (licence.expiryDate != null) _expiryRow(l, licence),
              ],
            ),
    );
  }

  Widget _row(String label, String value) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(value),
  );

  Widget _expiryRow(AppLocalizations l, DriverLicence licence) {
    final expiry = licence.expiryDate!;
    final expired = expiry.isBefore(DateUtils.dateOnly(DateTime.now()));
    return ListTile(
      key: const Key('licence-expiry'),
      contentPadding: EdgeInsets.zero,
      title: Text(l.licenceExpires),
      subtitle: Text(
        expired ? '${_day(expiry)} · ${l.licenceExpired}' : _day(expiry),
        style: expired
            ? TextStyle(color: Theme.of(context).colorScheme.error)
            : null,
      ),
    );
  }
}
