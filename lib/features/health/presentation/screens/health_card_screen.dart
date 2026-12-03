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
import '../../../driver_licence/presentation/widgets/vault_locked_notice.dart';
import '../../domain/health_card.dart';
import '../../../id_card/id_card_mask.dart';
import '../../../id_card/presentation/id_card_photo_thumbs.dart';
import '../../states/health_card_state.dart';
import 'health_card_show_screen.dart';

/// The health card: photos (protected), the number with copy, the dates.
class HealthCardScreen extends ConsumerStatefulWidget {
  const HealthCardScreen({super.key});

  @override
  ConsumerState<HealthCardScreen> createState() => _HealthCardScreenState();
}

class _HealthCardScreenState extends ConsumerState<HealthCardScreen> {
  @override
  void initState() {
    super.initState();
    // Resolve the real vault state, as the licence screens do.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(vaultSessionProvider.notifier).refresh();
    });
  }

  String _day(DateTime d) => DateFormat.yMMMd().format(d);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(healthCardStateProvider);
    final card = async.value;

    return CommonScreenScaffold(
      maxContentWidth: 720,
      title: l.healthCardTitle,
      actions: [
        if (card != null) ...[
          HmmIconButton(
            key: const Key('health-card-renew'),
            icon: Icons.autorenew,
            tooltip: l.healthCardRenew,
            onPressed: () => context.push('/health/card/edit?renew=1'),
          ),
          HmmIconButton(
            key: const Key('health-card-edit'),
            icon: Icons.edit_outlined,
            tooltip: l.healthCardEdit,
            onPressed: () => context.push('/health/card/edit'),
          ),
        ],
        const HelpButton(helpId: HelpId.healthCard),
      ],
      child: async.isLoading && !async.hasValue
          ? const Center(child: CircularProgressIndicator.adaptive())
          : async.hasError && card == null
          ? Center(
              child: Text(
                l.healthCardLoadFailed,
                key: const Key('health-card-load-failed'),
              ),
            )
          : card == null
          ? Center(
              child: FilledButton.icon(
                key: const Key('health-card-add'),
                icon: const Icon(Icons.add),
                label: Text(l.healthCardAdd),
                onPressed: () => context.push('/health/card/edit'),
              ),
            )
          : ListView(
              children: [
                // One full notice with a working Unlock; the slots only
                // show a lock.
                if (card.hasImages &&
                    ref.watch(vaultSessionProvider) != VaultStatus.unlocked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: VaultLockedNotice(
                      status: ref.watch(vaultSessionProvider),
                    ),
                  ),
                IdCardPhotoThumbs(
                  keyPrefix: 'health-card',
                  frontLabel: l.healthCardFront,
                  backLabel: l.healthCardBack,
                  noPhotoLabel: l.healthCardNoPhoto,
                  front: card.frontImage,
                  back: card.backImage,
                  onOpen: (front) => _show(card, front: front),
                ),
                const SizedBox(height: 16),
                if ((card.number ?? '').isNotEmpty)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.healthCardNumber),
                    subtitle: Text(
                      [
                        maskIdNumber(card.number!),
                        if ((card.versionCode ?? '').isNotEmpty)
                          card.versionCode!,
                      ].join('  '),
                      key: const Key('health-card-number'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    trailing: HmmIconButton(
                      key: const Key('health-card-copy-number'),
                      icon: Icons.copy,
                      tooltip: l.healthCardCopyNumber,
                      onPressed: () => _copy(card.number!),
                    ),
                  ),
                if ((card.province ?? '').isNotEmpty)
                  _row(l.healthCardProvince, card.province!),
                if (card.issuedDate != null)
                  _row(l.healthCardIssued, _day(card.issuedDate!)),
                if (card.expiryDate != null) _expiryRow(l, card),
              ],
            ),
    );
  }

  Widget _row(String label, String value) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(value),
  );

  Widget _expiryRow(AppLocalizations l, HealthCard card) {
    final expiry = card.expiryDate!;
    final today = DateUtils.dateOnly(DateTime.now());
    final expired = expiry.isBefore(today);
    return ListTile(
      key: const Key('health-card-expiry'),
      contentPadding: EdgeInsets.zero,
      title: Text(l.healthCardExpiry),
      subtitle: Text(
        expired ? '${_day(expiry)} · ${l.healthCardExpired}' : _day(expiry),
        style: expired
            ? TextStyle(color: Theme.of(context).colorScheme.error)
            : null,
      ),
    );
  }

  Future<void> _copy(String number) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: number));
    messenger.showSnackBar(SnackBar(content: Text(l.healthCardNumberCopied)));
  }

  /// Full screen, as the licence does; the vault opens first.
  Future<void> _show(HealthCard card, {required bool front}) async {
    if (!await ensureVaultUnlocked(context, ref)) return;
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HealthCardShowScreen(card: card, showBackFirst: !front),
      ),
    );
  }
}
