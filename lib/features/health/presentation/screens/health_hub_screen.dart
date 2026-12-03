import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/screen_scaffold.dart';
import '../../../../core/widgets/wide_layout.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../data/i_health_card_repository.dart';
import '../../domain/health_card.dart';
import '../../../id_card/id_card_mask.dart';
import '../../states/health_card_state.dart';
import '../widgets/health_appointments_section.dart';
import '../widgets/health_cases_section.dart';
import '../widgets/health_log_tiles.dart';
import '../widgets/health_providers_section.dart';

/// The home for health: the health card, then Logs, Providers, and Notes &
/// cases. On wide screens the sections sit in two columns of cards.
class HealthHubScreen extends ConsumerWidget {
  const HealthHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return CommonScreenScaffold(
      title: l.healthTitle,
      actions: const [HelpButton(helpId: HelpId.healthHub)],
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (isWideLayout(context, constraints.maxWidth)) {
            return _WideHub(width: constraints.maxWidth);
          }
          return ListView(
            children: [
              _CardRow(),
              const Divider(),
              const HealthLogsSection(),
              const HealthProvidersSection(),
              const Divider(),
              const HealthAppointmentsSection(),
              const Divider(),
              const HealthCasesSection(),
            ],
          );
        },
      ),
    );
  }
}

/// Wide screens: two columns of cards, at most 1100 wide, centred.
/// Left: card, Logs, Providers. Right: Appointments, Notes & cases.
class _WideHub extends StatelessWidget {
  const _WideHub({required this.width});

  final double width;

  static const double _maxWidth = 1100;

  // White cards on the grey page (dark grey on black in dark mode), the
  // iOS grouped look; the sections bring their own 16 pt side padding.
  Widget _card(BuildContext context, Widget child) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 20),
    color:
        Theme.of(context).extension<AppColors>()?.secondaryGroupedBackground ??
        Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      Center(
        child: SizedBox(
          key: const Key('health-hub-wide'),
          width: width < _maxWidth ? width : _maxWidth,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    _card(context, _CardRow()),
                    _card(context, const HealthLogsSection(wide: true)),
                    _card(context, const HealthProvidersSection()),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  children: [
                    _card(context, const HealthAppointmentsSection()),
                    _card(context, const HealthCasesSection()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _CardRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(healthCardStateProvider);
    var error = async.error;
    // A failure in the repository provider reaches us wrapped.
    if (error is ProviderException) error = error.exception;
    if (error is HealthCardCloudApiUnavailable) {
      return ListTile(
        key: const Key('health-hub-card'),
        leading: const Icon(Icons.badge_outlined),
        title: Text(l.healthCardTitle),
        subtitle: Text(l.healthHubCardUnavailable),
      );
    }
    final card = async.value;
    if (error != null && card == null) {
      return ListTile(
        key: const Key('health-hub-card'),
        leading: const Icon(Icons.badge_outlined),
        title: Text(l.healthCardTitle),
        subtitle: Text(l.healthCardLoadFailed),
        onTap: () => ref.invalidate(healthCardStateProvider),
      );
    }
    return ListTile(
      key: const Key('health-hub-card'),
      leading: const Icon(Icons.badge_outlined),
      title: Text(card == null ? l.healthCardAdd : l.healthCardTitle),
      subtitle: card == null ? null : _summary(context, l, card),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/health/card'),
    );
  }

  Widget _summary(BuildContext context, AppLocalizations l, HealthCard card) {
    final parts = [
      if ((card.province ?? '').isNotEmpty) card.province!,
      if ((card.number ?? '').isNotEmpty) maskIdNumber(card.number!),
    ];
    final expiry = card.expiryDate;
    final expired =
        expiry != null && expiry.isBefore(DateUtils.dateOnly(DateTime.now()));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (parts.isNotEmpty) Text(parts.join(' · ')),
        if (expiry != null)
          Text(
            expired
                ? l.healthCardExpired
                : l.healthCardExpires(DateFormat.yMMMd().format(expiry)),
            style: expired
                ? TextStyle(color: Theme.of(context).colorScheme.error)
                : null,
          ),
      ],
    );
  }
}
