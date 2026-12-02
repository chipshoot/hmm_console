import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/local/local_hmm_note_repository.dart';
import '../../../core/data/repository_providers.dart';
import '../../calendar/domain/recurrence_expander.dart';
import '../../calendar/states/calendar_providers.dart';
import '../../contacts/domain/entities/contact.dart';
import '../../contacts/domain/contact_duplicates.dart';
import '../../contacts/states/contact_duplicates_state.dart';
import '../../contacts/states/contacts_state.dart';
import '../domain/health_appointment.dart';
import '../domain/health_case.dart';
import 'health_cases_state.dart';

/// Every health appointment occurrence from a year ago to 400 days ahead,
/// in time order. Contacts or cases that can't load count as none; the
/// calendar's own failure (e.g. Cloud API mode) is the provider's error.
final healthAppointmentsProvider =
    FutureProvider.autoDispose<List<HealthAppointment>>((ref) async {
      final calendar = ref.watch(calendarRepositoryProvider);
      final notes = ref.watch(hmmNoteRepositoryProvider);
      // Screens under the editor stay alive, so re-read on every change; a
      // failed change stream only stops refreshing.
      final sub = calendar.changes().listen(
        (_) => ref.invalidateSelf(),
        onError: (Object _) {},
      );
      ref.onDispose(sub.cancel);
      List<HealthCase> cases;
      try {
        cases = await ref.watch(healthCasesStateProvider.future);
      } catch (_) {
        cases = const [];
      }
      List<Contact> contacts;
      try {
        contacts = await ref.watch(contactsStateProvider.future);
      } catch (_) {
        contacts = const [];
      }
      final casesById = {for (final c in cases) c.id!: c};
      final contactsById = {for (final c in contacts) c.id: c};
      // Links to a contact merged into another count as the kept one.
      Map<String, String> aliases;
      try {
        aliases = await ref.watch(contactMergeAliasesProvider.future);
      } catch (_) {
        aliases = const {};
      }
      for (final old in aliases.keys) {
        final kept = contactsById[followMerges(old, aliases)];
        if (kept != null) contactsById[old] = kept;
      }
      final now = DateTime.now();
      final from = now.subtract(const Duration(days: 365)).toUtc();
      final to = now.add(const Duration(days: 400)).toUtc();
      final out = <HealthAppointment>[];
      for (final e in await calendar.eventsBetween(from, to)) {
        final parent = (await notes.getNoteByUuid(e.id))?.parentNoteId;
        if (!isHealthAppointment(
          e,
          parentNoteId: parent,
          caseIds: casesById.keys.toSet(),
          contactsById: contactsById,
        )) {
          continue;
        }
        for (final o in expandOccurrences(e, from, to)) {
          out.add(
            HealthAppointment(
              event: e,
              occurrence: o,
              healthCase: casesById[parent],
            ),
          );
        }
      }
      out.sort((a, b) => a.occurrence.start.compareTo(b.occurrence.start));
      return out;
    });

/// The appointments linked to case [caseId].
final caseAppointmentsProvider = Provider.autoDispose
    .family<AsyncValue<List<HealthAppointment>>, int>(
      (ref, caseId) => ref
          .watch(healthAppointmentsProvider)
          .whenData(
            (all) => [
              for (final a in all)
                if (a.healthCase?.id == caseId) a,
            ],
          ),
    );

/// Attaches the event's note to case [caseId] (null detaches it). An event
/// with no note yet is left alone.
Future<void> setEventCase(
  IHmmNoteRepository notes,
  String eventId,
  int? caseId,
) async {
  final note = await notes.getNoteByUuid(eventId);
  if (note == null || note.parentNoteId == caseId) return;
  await notes.setParentNote(note.id, caseId);
}
