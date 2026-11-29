import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/calendar/contract/dated_note.dart';
import 'package:hmm_console/features/calendar/data/calendar_event_codec.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/calendar/domain/linked_event.dart';
import 'package:hmm_console/features/calendar/states/event_edit_state.dart';

final _now = DateTime.utc(2030);

CalendarEvent _appt({
  Map<String, Object?> locationExtras = const {},
  Map<String, Object?> contactExtras = const {},
}) => CalendarEvent(
  id: 'a',
  title: 'Dentist',
  start: const FloatingTime(2030, 1, 7, 10, 30),
  end: const FloatingTime(2030, 1, 7, 11, 30),
  kind: EventKind.appointment,
  location: AppointmentLocation(text: 'Clinic', extraFields: locationExtras),
  contact: AppointmentContact(
    contactId: 'c1',
    name: 'Dr Lee',
    phone: '555',
    extraFields: contactExtras,
  ),
  updatedAt: DateTime.utc(2020),
);

EventForm _form({
  EventKind kind = EventKind.general,
  String locationText = '',
  String contactName = '',
  String contactPhone = '',
}) => EventForm(
  title: 'Dentist',
  start: DateTime(2030, 1, 7, 10, 30),
  end: DateTime(2030, 1, 7, 11, 30),
  kind: kind,
  locationText: locationText,
  contactName: contactName,
  contactPhone: contactPhone,
);

CalendarEvent _linkedBirthday() => CalendarEvent(
  id: 'l',
  title: 'stored title',
  start: const AllDay(2030, 3, 5),
  rrule: 'RSCALE=GREGORIAN;FREQ=YEARLY;SKIP=BACKWARD',
  owner: const EventOwner(subsystem: 'contacts', noteUuid: 'c1'),
  source: EventSource.subsystem,
  extraFields: {
    'linked': linkedToJson(LinkedKind.birthday, {'name': 'Ann'}),
  },
  updatedAt: DateTime.utc(2020),
);

void main() {
  test('fromEvent reads the appointment fields', () {
    final f = EventForm.fromEvent(_appt());
    expect(f.kind, EventKind.appointment);
    expect(f.locationText, 'Clinic');
    expect(
      (f.contactId, f.contactName, f.contactPhone),
      ('c1', 'Dr Lee', '555'),
    );
  });

  test('new appointment saves trimmed fields; blanks become null', () {
    final e = buildEvent(
      _form(
        kind: EventKind.appointment,
        locationText: '  Clinic ',
        contactName: ' ',
      ),
      now: _now,
    );
    expect(e.kind, EventKind.appointment);
    expect(e.location, const AppointmentLocation(text: 'Clinic'));
    expect(e.contact, isNull);
  });

  test('phone only keeps an empty name', () {
    final e = buildEvent(
      _form(kind: EventKind.appointment, contactPhone: '555'),
      now: _now,
    );
    expect(e.contact, const AppointmentContact(name: '', phone: '555'));
  });

  test('a new general event has no location or contact', () {
    final e = buildEvent(_form(locationText: 'Clinic'), now: _now);
    expect(e.kind, EventKind.general);
    expect(e.location, isNull);
    expect(e.contact, isNull);
  });

  test('switching to General drops location and contact', () {
    final base = _appt();
    final initial = EventForm.fromEvent(base);
    final e = buildEvent(
      initial.copyWith(kind: EventKind.general),
      base: base,
      initial: initial,
      now: _now,
    );
    expect(e.kind, EventKind.general);
    expect(e.location, isNull);
    expect(e.contact, isNull);
  });

  test('editing keeps unknown keys inside location and contact', () {
    final base = _appt(
      locationExtras: {'lat': 43.6},
      contactExtras: {'role': 'x'},
    );
    final initial = EventForm.fromEvent(base);
    final e = buildEvent(
      initial.copyWith(locationText: 'New place'),
      base: base,
      initial: initial,
      now: _now,
    );
    expect(e.location!.text, 'New place');
    expect(e.location!.extraFields, {'lat': 43.6});
    expect(e.contact!.extraFields, {'role': 'x'});
  });

  test('a linked event keeps its kind, location and contact', () {
    final base = _linkedBirthday().copyWith(
      kind: EventKind.appointment,
      location: const AppointmentLocation(text: 'Home'),
    );
    final initial = EventForm.fromEvent(base);
    final e = buildEvent(
      initial.copyWith(kind: EventKind.general, locationText: ''),
      base: base,
      initial: initial,
      now: _now,
    );
    expect(e.kind, EventKind.appointment);
    expect(e.location, const AppointmentLocation(text: 'Home'));
  });

  test('appointment fields are series fields', () {
    final f = EventForm.fromEvent(_appt());
    expect(
      f.copyWith(locationText: 'Clinic ').appointmentChangedFrom(f),
      isFalse,
    );
    expect(f.copyWith(locationText: 'Other').appointmentChangedFrom(f), isTrue);
    expect(f.copyWith(clearContactId: true).appointmentChangedFrom(f), isTrue);
    expect(
      f.copyWith(kind: EventKind.general).appointmentChangedFrom(f),
      isTrue,
    );
  });

  test('editing a newer build\'s unknown kind keeps its place and contact', () {
    final stored = CalendarEventCodec.decode('t', {
      'title': 'Fix sink',
      'start': {'floating': '2030-01-07T10:30'},
      'updatedAt': '2030-01-01T00:00:00Z',
      'kind': 'task',
      'location': {'text': 'Kitchen'},
      'contact': {'name': 'Plumber', 'phone': '555'},
    });
    final initial = EventForm.fromEvent(stored);
    final e = buildEvent(
      initial.copyWith(title: 'Fix the sink'),
      base: stored,
      initial: initial,
      now: _now,
    );
    final out = CalendarEventCodec.encode(e);
    expect(out['kind'], 'task');
    expect(out['location'], {'text': 'Kitchen'});
    expect(out['contact'], {'name': 'Plumber', 'phone': '555'});
  });
}
