import 'dart:async';
import 'dart:convert';

import '../../../core/data/hmm_note_input.dart';
import '../../../core/data/local/local_hmm_note_repository.dart';
import '../../../core/data/local/local_note_catalog_repository.dart';
import '../../notes/data/models/hmm_note.dart';
import '../contract/calendar_errors.dart';
import '../contract/i_calendar_repository.dart';
import '../domain/calendar_event.dart';
import '../domain/recurrence_expander.dart';
import 'calendar_event_codec.dart';

const calendarCatalogName = 'Hmm.CalendarMan.Event';
const _catalogSchema = '{"type":"calendarEvent"}';

/// The subject is identity: the title lives only in the JSON.
String calendarSubjectFor(String eventId) => 'Event:$eventId';

/// One stored event, or the id of a note that could not be decoded.
sealed class CalendarEventReadResult {
  const CalendarEventReadResult();
}

class CalendarEventReadable extends CalendarEventReadResult {
  const CalendarEventReadable(this.event);
  final CalendarEvent event;
}

class CalendarEventUnreadableResult extends CalendarEventReadResult {
  const CalendarEventUnreadableResult(this.id);
  final String id;
}

/// Stores each event as the JSON content of a note in the
/// `Hmm.CalendarMan.Event` catalog; the note uuid is the event id.
class LocalCalendarRepository implements ICalendarRepository {
  LocalCalendarRepository(
    this._notes,
    this._catalogs, {
    DateTime Function()? now,
    Duration changesRetryDelay = const Duration(seconds: 1),
  }) : _now = now ?? DateTime.now,
       _changesRetryDelay = changesRetryDelay;

  final IHmmNoteRepository _notes;
  final INoteCatalogRepository _catalogs;
  final DateTime Function() _now;

  /// Wait before re-subscribing when the notes watch fails or ends.
  final Duration _changesRetryDelay;

  static const _pageSize = 100;

  /// The calendar catalog's id, created on first use. Two first-run callers
  /// can race the select-then-insert (the name is UNIQUE); the loser
  /// re-reads the winner's row instead of failing.
  Future<int> _catalogId() async {
    try {
      return (await _catalogs.getOrCreateCatalog(
        calendarCatalogName,
        _catalogSchema,
      )).id;
    } catch (_) {
      final existing = await _catalogs.getCatalogByName(calendarCatalogName);
      if (existing == null) rethrow;
      return existing.id;
    }
  }

  CalendarEvent _decode(HmmNote note) {
    try {
      final json = jsonDecode(note.content ?? '');
      if (json is! Map) throw CalendarEventUnreadable(note.uuid);
      return CalendarEventCodec.decode(note.uuid, json.cast<String, Object?>());
    } on CalendarEventUnreadable {
      rethrow;
    } catch (_) {
      throw CalendarEventUnreadable(note.uuid);
    }
  }

  Future<List<HmmNote>> _allNotes() async {
    final catalogId = await _catalogId();
    final out = <HmmNote>[];
    var page = 1;
    while (true) {
      final res = await _notes.getNotes(
        catalogId: catalogId,
        page: page,
        pageSize: _pageSize,
      );
      out.addAll(res.items);
      if (res.items.isEmpty || page >= res.meta.totalPages) break;
      page++;
    }
    return out;
  }

  /// A live note of this catalog under [id]; soft-deleted rows are absent.
  Future<HmmNote?> _liveNote(String id) async {
    if (id.isEmpty) return null;
    final note = await _notes.getNoteByUuid(id);
    if (note == null || note.deletedAt != null) return null;
    if (note.catalogId != await _catalogId()) return null;
    return note;
  }

  /// Every readable or unreadable event, so screens can skip bad notes.
  Future<List<CalendarEventReadResult>> readAll() async => [
    for (final n in await _allNotes())
      () {
        try {
          return CalendarEventReadable(_decode(n));
        } on CalendarEventUnreadable {
          return CalendarEventUnreadableResult(n.uuid);
        }
      }(),
  ];

  Future<List<CalendarEvent>> _readable() async => [
    for (final r in await readAll())
      if (r is CalendarEventReadable) r.event,
  ];

  @override
  Future<List<CalendarEvent>> eventsBetween(DateTime from, DateTime to) async =>
      [
        for (final e in await _readable())
          if (expandOccurrences(e, from, to).isNotEmpty) e,
      ];

  @override
  Future<CalendarEvent?> getEvent(String id) async {
    final note = await _liveNote(id);
    return note == null ? null : _decode(note);
  }

  @override
  Future<CalendarEvent?> getEventIncludingDeleted(String id) async {
    if (id.isEmpty) return null;
    final note = await _notes.getNoteByUuid(id);
    if (note == null || note.catalogId != await _catalogId()) return null;
    return _decode(note);
  }

  @override
  Future<List<CalendarEvent>> eventsWithContact(String contactId) async => [
    for (final e in await _readable())
      if (contactId.isNotEmpty && e.contact?.contactId == contactId) e,
  ];

  @override
  Future<List<CalendarEvent>> eventsOwnedBySubsystems(
    Set<String> subsystems,
  ) async => [
    for (final e in await _readable())
      if (subsystems.contains(e.owner?.subsystem)) e,
  ];

  @override
  Future<List<CalendarEvent>> eventsOwnedBy(EventOwner owner) async => [
    for (final e in await _readable())
      if (e.owner?.subsystem == owner.subsystem &&
          e.owner?.noteUuid == owner.noteUuid)
        e,
  ];

  @override
  Future<CalendarEvent> saveEvent(CalendarEvent event) async {
    if (event.id.isEmpty) {
      throw ArgumentError.value(event.id, 'id', 'a stored event needs an id');
    }
    // Whole seconds: the stored ISO string has no sub-second part, so the
    // returned event must equal what a later read gives back.
    final n = _now();
    final saved = event.copyWith(
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        n.millisecondsSinceEpoch ~/ 1000 * 1000,
        isUtc: n.isUtc,
      ),
    );
    final content = jsonEncode(CalendarEventCodec.encode(saved));
    final subject = calendarSubjectFor(saved.id);

    // getNoteByUuid also returns soft-deleted rows: restore and update that
    // note instead of creating a second one with a clashing uuid.
    final existing = await _notes.getNoteByUuid(saved.id);
    final catalogId = await _catalogId();
    if (existing != null && existing.catalogId != catalogId) {
      // Some other note (a subsystem's own, say) owns this uuid.
      throw CalendarIdCollision(saved.id);
    }
    if (existing == null) {
      await _notes.createNote(
        HmmNoteCreate(
          subject: subject,
          catalogId: catalogId,
          content: content,
          uuid: saved.id,
        ),
      );
    } else {
      if (existing.deletedAt != null) await _notes.restoreNote(existing.id);
      await _notes.updateNote(
        existing.id,
        HmmNoteUpdate(subject: subject, content: content),
      );
    }
    return saved;
  }

  @override
  Future<void> deleteEvent(String id) async {
    final note = await _liveNote(id);
    if (note == null) return;
    await _notes.deleteNote(note.id);
  }

  @override
  Future<CalendarEvent> setOccurrence(
    String eventId,
    OccurrenceOverride o,
  ) async {
    final event = await getEvent(eventId);
    if (event == null) throw CalendarEventNotFound(eventId);
    final key = o.originalStart.wireKey;
    final list = [...event.occurrences];
    final i = list.indexWhere((x) => x.originalStart.wireKey == key);
    if (i >= 0) {
      list[i] = o;
    } else {
      list.add(o);
    }
    return saveEvent(event.copyWith(occurrences: list));
  }

  @override
  Stream<void> changes() {
    late final StreamController<void> out;
    StreamSubscription<List<HmmNote>>? sub;
    Timer? retry;
    String? last;

    // The notes watch can fail or end, e.g. at start-up when the current
    // author is still in an error state: the error is passed on and the
    // watch is re-attached after [_changesRetryDelay], so the calendar never
    // goes silent for the rest of the session.
    void attach() {
      if (out.isClosed || !out.hasListener) return;
      void again() {
        sub = null;
        retry?.cancel();
        retry = Timer(_changesRetryDelay, attach);
      }

      sub = _notes.watchNotes().listen(
        (notes) async {
          final int catalogId;
          try {
            catalogId = await _catalogId();
          } catch (e, st) {
            // Never let it escape to the zone; subscribers log it and the
            // next notes change tries again.
            if (!out.isClosed) out.addError(e, st);
            return;
          }
          // Content is part of the key: stamps are whole seconds, so two
          // edits in one second must still emit. The parent is too: sync sets
          // it in a second pass without a new stamp, and a health case link
          // lives there.
          final key = [
            for (final n in notes)
              if (n.catalogId == catalogId)
                '${n.uuid}|${n.lastModifiedDate?.toIso8601String()}|'
                    '${n.content.hashCode}|${n.parentNoteId}',
          ].join('\n');
          // The first snapshot is the baseline, not a change: a listener
          // that reloads on every emission (the calendar screen) would
          // otherwise loop. After a re-attach, a snapshot that differs from
          // the last one seen reports what changed during the gap.
          final first = last == null;
          if (key == last || out.isClosed) return;
          last = key;
          if (!first) out.add(null);
        },
        onError: (Object e, StackTrace st) {
          if (!out.isClosed) out.addError(e, st);
          unawaited(sub?.cancel());
          again();
        },
        onDone: again,
        cancelOnError: true,
      );
    }

    out = StreamController<void>(
      onListen: attach,
      onCancel: () {
        retry?.cancel();
        retry = null;
        return sub?.cancel();
      },
    );
    return out.stream;
  }
}
