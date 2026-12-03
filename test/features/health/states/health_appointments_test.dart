import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/core/data/local/local_hmm_note_repository.dart';
import 'package:hmm_console/core/data/repository_providers.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/calendar/domain/occurrence.dart';
import 'package:hmm_console/features/calendar/contract/i_calendar_repository.dart';
import 'package:hmm_console/features/calendar/states/calendar_providers.dart';
import 'package:hmm_console/features/contacts/domain/contact_duplicates.dart';
import 'package:hmm_console/features/contacts/domain/entities/contact.dart';
import 'package:hmm_console/features/health/data/i_health_case_repository.dart';
import 'package:hmm_console/features/health/domain/health_appointment.dart';
import 'package:hmm_console/features/health/domain/health_case.dart';
import 'package:hmm_console/features/health/states/health_appointments_state.dart';
import 'package:hmm_console/features/notes/data/models/hmm_note.dart';

import '../../contacts/data/contact_repository_fakes.dart';

class _Calendar implements ICalendarRepository {
  _Calendar(this.events);
  final List<CalendarEvent> events;
  @override
  Future<List<CalendarEvent>> eventsBetween(DateTime from, DateTime to) async =>
      events;
  @override
  Stream<void> changes() => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Notes implements IHmmNoteRepository {
  _Notes(this.parents);
  final Map<String, int?> parents;
  final setCalls = <(int, int?)>[];
  HmmNote _note(String uuid) => HmmNote(
    id: uuid.hashCode.abs(),
    uuid: uuid,
    subject: 'Event:$uuid',
    authorId: 1,
    parentNoteId: parents[uuid],
    createDate: DateTime(2026),
  );
  @override
  Future<HmmNote?> getNoteByUuid(String uuid) async =>
      parents.containsKey(uuid) ? _note(uuid) : null;
  @override
  Future<HmmNote> setParentNote(int id, int? parentNoteId) async {
    setCalls.add((id, parentNoteId));
    final uuid = parents.keys.firstWhere((u) => u.hashCode.abs() == id);
    parents[uuid] = parentNoteId;
    return _note(uuid);
  }

  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Cases implements IHealthCaseRepository {
  _Cases(this.cases);
  final List<HealthCase> cases;
  @override
  Future<List<HealthCase>> listCases() async => cases;
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

final _now = DateTime.now();

CalendarEvent _appt(
  String id, {
  String? contactId,
  EventKind kind = EventKind.appointment,
  DateTime? start,
  String? rrule,
}) => CalendarEvent(
  id: id,
  title: 'Visit $id',
  start: FixedTime(
    (start ?? _now.add(const Duration(days: 2))).toUtc(),
    Duration.zero,
  ),
  updatedAt: DateTime.utc(2026),
  rrule: rrule,
  kind: kind,
  contact: contactId == null
      ? null
      : AppointmentContact(contactId: contactId, name: 'Contact $contactId'),
);

Contact _contact(String id, RelationshipCategory cat, {List<String>? hubs}) =>
    Contact(
      id: id,
      contactType: ContactType.person,
      firstName: id,
      hubs: hubs,
      relationship: ContactRelationship(category: cat),
    );

void main() {
  final contacts = {
    'dent': _contact('dent', RelationshipCategory.dentist),
    'nurse': _contact('nurse', RelationshipCategory.friend, hubs: ['health']),
    'pal': _contact('pal', RelationshipCategory.friend),
  };

  bool check(CalendarEvent e, {int? parent}) => isHealthAppointment(
    e,
    parentNoteId: parent,
    caseIds: const {7},
    contactsById: contacts,
  );

  test('rule B: linked to a case, or a provider or hub contact', () {
    expect(
      check(_appt('a', kind: EventKind.general, contactId: 'dent')),
      isFalse,
    );
    expect(check(_appt('a')), isFalse);
    expect(check(_appt('a'), parent: 7), isTrue);
    expect(check(_appt('a', contactId: 'dent')), isTrue);
    expect(check(_appt('a', contactId: 'nurse')), isTrue);
    expect(check(_appt('a', contactId: 'pal')), isFalse);
    // Parent is the Health anchor (its case was deleted), not a case.
    expect(check(_appt('a', contactId: 'pal'), parent: 50), isFalse);
    expect(check(_appt('a', contactId: 'gone')), isFalse);
  });

  test('an appointment linked to a merged-away dentist stays in Health '
      '(I5)', () async {
    final repo = InMemoryContactRepository()
      ..seed(contacts['dent']!)
      ..seed(
        _contact(
          'dent-old',
          RelationshipCategory.friend,
        ).withMergedInto('dent').copyWith(isActivated: false),
      );
    final container = ProviderContainer(
      overrides: [
        calendarRepositoryProvider.overrideWithValue(
          _Calendar([_appt('m', contactId: 'dent-old')]),
        ),
        hmmNoteRepositoryProvider.overrideWithValue(_Notes({'m': null})),
        healthCaseRepositoryModeProvider.overrideWithValue(_Cases(const [])),
        contactRepositoryModeProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    final all = await container.read(healthAppointmentsProvider.future);
    expect(all.map((a) => a.event.id), ['m']);
  });

  test(
    'the provider expands repeats, fills the case, splits past/upcoming',
    () async {
      final weekly = _appt(
        'w',
        contactId: 'dent',
        start: _now.subtract(const Duration(days: 8)),
        rrule: 'FREQ=WEEKLY;COUNT=3',
      );
      final linked = _appt('l', start: _now.add(const Duration(days: 1)));
      final general = _appt('g', kind: EventKind.general, contactId: 'dent');
      final repo = InMemoryContactRepository();
      for (final c in contacts.values) {
        repo.seed(c);
      }
      final container = ProviderContainer(
        overrides: [
          calendarRepositoryProvider.overrideWithValue(
            _Calendar([weekly, linked, general]),
          ),
          hmmNoteRepositoryProvider.overrideWithValue(
            _Notes({'w': null, 'l': 7, 'g': null}),
          ),
          healthCaseRepositoryModeProvider.overrideWithValue(
            _Cases([
              HealthCase(
                id: 7,
                title: 'Annual exam 2026',
                date: DateTime(2026),
              ),
            ]),
          ),
          contactRepositoryModeProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);
      final all = await container.read(healthAppointmentsProvider.future);
      expect(all.where((a) => a.event.id == 'w'), hasLength(3));
      expect(all.where((a) => a.event.id == 'g'), isEmpty);
      final starts = [for (final a in all) a.occurrence.start];
      expect(starts, [...starts]..sort());
      expect(
        all.firstWhere((a) => a.event.id == 'l').healthCase?.title,
        'Annual exam 2026',
      );
      final up = upcomingOf(all, _now);
      final past = pastOf(all, _now);
      expect(up.every((a) => !a.occurrence.start.isBefore(_now)), isTrue);
      expect(past.every((a) => a.occurrence.start.isBefore(_now)), isTrue);
      expect(up.length + past.length, all.length);
      expect(
        past.first.occurrence.start.isAfter(past.last.occurrence.start) ||
            past.length == 1,
        isTrue,
      );
    },
  );

  test(
    'setEventCase sets and clears the parent; unknown events are a no-op',
    () async {
      final notes = _Notes({'e': null});
      await setEventCase(notes, 'e', 7);
      expect(notes.parents['e'], 7);
      await setEventCase(notes, 'e', null);
      expect(notes.parents['e'], isNull);
      await setEventCase(notes, 'nope', 7);
      expect(notes.setCalls, hasLength(2));
    },
  );

  group('upcoming and past', () {
    HealthAppointment occ(
      String id,
      DateTime start, {
      DateTime? end,
      OccurrenceStatus? status,
    }) => HealthAppointment(
      event: _appt(id, start: start),
      occurrence: Occurrence(
        eventId: id,
        originalStart: FixedTime(start.toUtc(), Duration.zero),
        start: start,
        end: end,
        status: status,
      ),
    );
    final h = const Duration(hours: 1);
    final all = [
      occ('next', _now.add(h * 24)),
      occ('done', _now.add(h * 48), status: OccurrenceStatus.done),
      occ('skipped', _now.add(h * 72), status: OccurrenceStatus.skipped),
      occ('now', _now.subtract(h ~/ 2), end: _now.add(h ~/ 2)),
      occ('ended', _now.subtract(h * 2), end: _now.subtract(h)),
    ];
    List<String> ids(List<HealthAppointment> l) => [
      for (final a in l) a.event.id,
    ];

    test('done and skipped ones are not upcoming', () {
      expect(ids(upcomingOf(all, _now)), isNot(contains('done')));
      expect(ids(upcomingOf(all, _now)), isNot(contains('skipped')));
      expect(ids(pastOf(all, _now)), containsAll(['done', 'skipped']));
    });

    test('one in progress stays upcoming until it ends', () {
      expect(ids(upcomingOf(all, _now)), ['now', 'next']);
      expect(ids(pastOf(all, _now)), contains('ended'));
    });

    test('every appointment is in exactly one list', () {
      final up = ids(upcomingOf(all, _now));
      final past = ids(pastOf(all, _now));
      expect({...up, ...past}, hasLength(all.length));
      expect(up.length + past.length, all.length);
    });
  });
}
