import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/gen/app_localizations.dart';
import '../../../calendar/contract/calendar_errors.dart';
import '../../../calendar/domain/calendar_event.dart';
import '../../domain/health_appointment.dart';
import '../../states/health_appointments_state.dart';

const _newAppointment = '/calendar/event/new?kind=appointment';

/// The hub's Appointments section: the next few health appointments, with
/// "+ New" and "All".
class HealthAppointmentsSection extends ConsumerWidget {
  const HealthAppointmentsSection({super.key});

  static const _shown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(healthAppointmentsProvider);
    var error = async.error;
    if (error is ProviderException) error = error.exception;
    final unavailable = error != null && isCalendarCloudApiUnavailable(error);
    final upcoming = upcomingOf(async.value ?? const [], DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l.healthAppointmentsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (!unavailable) ...[
                TextButton(
                  key: const Key('health-appointments-new'),
                  onPressed: () => context.push(_newAppointment),
                  child: Text('+ ${l.healthAppointmentsNew}'),
                ),
                TextButton(
                  key: const Key('health-appointments-all'),
                  onPressed: () => context.push('/health/appointments'),
                  child: Text(l.healthProvidersAll),
                ),
              ],
            ],
          ),
        ),
        if (unavailable)
          ListTile(
            key: const Key('health-appointments-unavailable'),
            leading: const Icon(Icons.event_busy),
            title: Text(l.healthAppointmentsUnavailable),
          )
        else if (error != null && !async.hasValue)
          ListTile(
            title: Text(l.healthAppointmentsLoadFailed),
            onTap: () => ref.invalidate(healthAppointmentsProvider),
          )
        else if (async.hasValue && upcoming.isEmpty)
          ListTile(
            key: const Key('health-appointments-empty'),
            leading: const Icon(Icons.event_available),
            title: Text(l.healthAppointmentsNone),
            onTap: () => context.push(_newAppointment),
          )
        else
          for (final a in upcoming.take(_shown)) HealthAppointmentRow(a),
      ],
    );
  }
}

/// One appointment occurrence: when, what, with whom or where; opens it.
class HealthAppointmentRow extends StatelessWidget {
  const HealthAppointmentRow(this.a, {super.key, this.showCase = false});

  final HealthAppointment a;
  final bool showCase;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final start = a.occurrence.start.toLocal();
    final today = DateUtils.isSameDay(start, DateTime.now());
    final when = today
        ? '${l.healthAppointmentsToday} · ${DateFormat.jm().format(start)}'
        : DateFormat.MMMEd().add_jm().format(start);
    final who = a.event.contact?.name ?? a.event.location?.text;
    final detail = [
      ?who,
      if (showCase && a.healthCase != null) a.healthCase!.title,
    ].join(' · ');
    final key = a.occurrence.originalStart.wireKey;
    return ListTile(
      key: Key('health-appointment-${a.event.id}-$key'),
      leading: Icon(switch (a.event.appointmentMode) {
        AppointmentMode.phone => Icons.phone_outlined,
        AppointmentMode.video => Icons.videocam_outlined,
        AppointmentMode.inPerson => Icons.place_outlined,
      }),
      title: Text(a.occurrence.titleOverride ?? a.event.title),
      subtitle: Text(detail.isEmpty ? when : '$when\n$detail'),
      isThreeLine: detail.isNotEmpty,
      onTap: () => context.push(
        Uri(
          path: '/calendar/event/${a.event.id}',
          queryParameters: {'at': key},
        ).toString(),
      ),
    );
  }
}
