import '../../../core/data/local/local_tag_repository.dart';
import '../../calendar/contract/i_calendar_repository.dart';
import '../../calendar/domain/appointment.dart';
import '../data/i_contact_repository.dart';
import '../domain/contact_duplicates.dart';
import '../domain/entities/contact.dart';

/// Folds [dropped] into [merged] (built with `buildMerged`, carrying the kept
/// id): marks [dropped] as merging, saves the merged contact, gives it both contacts' tags, points
/// calendar appointments at it, then marks [dropped] as merged and removes
/// it (soft delete). Every step can run again, so a merge cut short can be
/// finished by running it once more. [calendar] is null when the calendar
/// is unavailable; appointments are then left as they are.
Future<void> mergeContacts({
  required IContactRepository contacts,
  required ITagRepository tags,
  required ICalendarRepository? calendar,
  required Contact merged,
  required Contact dropped,
}) async {
  // First mark the dropped contact while it is still active: if anything
  // below fails, the pair stays offered (as an unfinished merge) until done.
  final raw = {for (final c in await contacts.getContactsRaw()) c.id: c};
  final before = raw[dropped.id];
  if (before != null && before.mergedInto != merged.id) {
    await contacts.saveContact(before.withMergedInto(merged.id));
  }

  await contacts.saveContact(merged);

  final keptNote = await contacts.noteIdFor(merged.id);
  final droppedNote = await contacts.noteIdFor(dropped.id);
  if (keptNote != null && droppedNote != null) {
    final have = {for (final t in await tags.getTagsForNote(keptNote)) t.id};
    final all = {
      ...have,
      for (final t in await tags.getTagsForNote(droppedNote)) t.id,
    };
    if (all.length != have.length) await tags.setNoteTags(keptNote, all);
  }

  if (calendar != null) {
    for (final e in await calendar.eventsWithContact(dropped.id)) {
      final c = e.contact!;
      await calendar.saveEvent(
        e.copyWith(
          contact: AppointmentContact(
            contactId: merged.id,
            name: c.name,
            phone: c.phone,
            extraFields: c.extraFields,
          ),
        ),
      );
    }
  }

  final stored = await contacts.getContact(dropped.id) ?? dropped;
  if (stored.isActivated || stored.mergedInto != merged.id) {
    await contacts.saveContact(
      stored
          .withMergedInto(merged.id)
          .copyWith(isActivated: false, isSelf: false),
    );
  }
}

/// "Not the same person": each contact remembers the other, so the pair is
/// never offered again, on any device.
Future<void> markNotDuplicates(
  IContactRepository contacts,
  Contact a,
  Contact b,
) async {
  final raw = {for (final c in await contacts.getContactsRaw()) c.id: c};
  final sa = raw[a.id] ?? a;
  final sb = raw[b.id] ?? b;
  await contacts.saveContact(
    sa.withNotDuplicateOf([...sa.notDuplicateOf, sb.id]),
  );
  await contacts.saveContact(
    sb.withNotDuplicateOf([...sb.notDuplicateOf, sa.id]),
  );
}
