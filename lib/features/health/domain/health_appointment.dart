import '../../calendar/domain/appointment.dart';
import '../../calendar/domain/calendar_event.dart';
import '../../calendar/domain/occurrence.dart';
import '../../contacts/domain/contact_groups.dart';
import '../../contacts/domain/contact_hubs.dart';
import '../../contacts/domain/entities/contact.dart';
import 'health_case.dart';

/// One occurrence of a health appointment, with the case it's linked to.
class HealthAppointment {
  const HealthAppointment({
    required this.event,
    required this.occurrence,
    this.healthCase,
  });

  final CalendarEvent event;
  final Occurrence occurrence;
  final HealthCase? healthCase;
}

/// Rule B (owner, 2026-12-01): an appointment is a health one when its note
/// is attached to a health case, or its contact has a health role or is on
/// the Health hub.
bool isHealthAppointment(
  CalendarEvent e, {
  required int? parentNoteId,
  required Set<int> caseIds,
  required Map<String, Contact> contactsById,
}) {
  if (e.kind != EventKind.appointment) return false;
  if (parentNoteId != null && caseIds.contains(parentNoteId)) return true;
  final id = e.contact?.contactId;
  final c = id == null ? null : contactsById[id];
  if (c == null) return false;
  return isHealthRole(c.relationship.category) || isOnHub(c, 'health');
}

/// From [now] on, soonest first.
List<HealthAppointment> upcomingOf(List<HealthAppointment> all, DateTime now) =>
    [
      for (final a in all)
        if (!a.occurrence.start.isBefore(now)) a,
    ]..sort((a, b) => a.occurrence.start.compareTo(b.occurrence.start));

/// Before [now], newest first.
List<HealthAppointment> pastOf(List<HealthAppointment> all, DateTime now) => [
  for (final a in all)
    if (a.occurrence.start.isBefore(now)) a,
]..sort((a, b) => b.occurrence.start.compareTo(a.occurrence.start));
