import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/data/attachments/attachment_providers.dart';
import '../../../../core/data/attachments/widgets/attachment_image.dart';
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
                Row(
                  children: [
                    Expanded(child: _photo(card, front: true)),
                    const SizedBox(width: 12),
                    Expanded(child: _photo(card, front: false)),
                  ],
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

  Widget _photo(HealthCard card, {required bool front}) {
    final l = AppLocalizations.of(context);
    final label = front ? l.healthCardFront : l.healthCardBack;
    final photo = front ? card.frontImage : card.backImage;
    final cs = Theme.of(context).colorScheme;
    final vault = ref.watch(vaultSessionProvider);
    final resolver = ref.watch(attachmentResolverProvider).value;
    final Widget body;
    if (photo == null) {
      body = Center(
        child: Text(
          l.healthCardNoPhoto,
          style: TextStyle(color: cs.onSurfaceVariant),
        ),
      );
    } else if (vault != VaultStatus.unlocked) {
      // The full notice above the photos carries the Unlock button.
      body = Center(
        child: Icon(Icons.lock_outline, color: cs.onSurfaceVariant),
      );
    } else if (resolver == null) {
      body = Container(color: cs.surfaceContainerHighest);
    } else {
      body = AttachmentImage(
        ref: photo,
        resolver: resolver,
        fit: BoxFit.contain,
        loadingPlaceholder: Container(color: cs.surfaceContainerHighest),
        errorPlaceholder: Center(
          child: Icon(Icons.broken_image_outlined, color: cs.onSurfaceVariant),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        InkWell(
          key: Key('health-card-view-${front ? 'front' : 'back'}'),
          borderRadius: BorderRadius.circular(8),
          onTap: photo == null ? null : () => _show(card, front: front),
          child: Container(
            height: 120,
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
