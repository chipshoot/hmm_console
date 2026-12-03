import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/help/help_button.dart';
import '../../../../core/help/help_registry.dart';
import '../../../../core/widgets/hmm_icon_button.dart';
import '../../../../core/widgets/screen_scaffold.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/health_appointment.dart';
import '../../states/health_appointments_state.dart';
import '../widgets/health_appointments_section.dart' show HealthAppointmentRow;

/// Every health appointment: upcoming (soonest first), then the past year
/// (newest first). Linked ones show their case.
class HealthAppointmentsScreen extends ConsumerWidget {
  const HealthAppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(healthAppointmentsProvider);
    final now = DateTime.now();
    final all = async.value ?? const <HealthAppointment>[];
    final upcoming = upcomingOf(all, now);
    final past = pastOf(all, now);
    final theme = Theme.of(context);
    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
    return CommonScreenScaffold(
      maxContentWidth: 720,
      title: l.healthAppointmentsTitle,
      actions: [
        HmmIconButton(
          key: const Key('health-appointments-screen-new'),
          icon: Icons.add,
          tooltip: l.healthAppointmentsNew,
          onPressed: () => context.push('/calendar/event/new?kind=appointment'),
        ),
        const HelpButton(helpId: HelpId.healthAppointments),
      ],
      child: !async.hasValue
          ? Center(
              child: async.hasError
                  ? Text(l.healthAppointmentsLoadFailed)
                  : const CircularProgressIndicator.adaptive(),
            )
          : ListView(
              children: [
                if (all.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(child: Text(l.healthAppointmentsNone)),
                  ),
                if (upcoming.isNotEmpty) ...[
                  header(l.healthAppointmentsUpcoming),
                  for (final a in upcoming)
                    HealthAppointmentRow(a, showCase: true),
                ],
                if (past.isNotEmpty) ...[
                  header(l.healthAppointmentsPast),
                  for (final a in past) HealthAppointmentRow(a, showCase: true),
                ],
              ],
            ),
    );
  }
}
