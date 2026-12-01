import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/calendar/data/calendar_event_codec.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/calendar/domain/event_time.dart';
import 'package:hmm_console/features/calendar/states/event_edit_state.dart';

Map<String, Object?> _json(Map<String, Object?> extra) => {
  'schemaVersion': 1,
  'title': 'Visit',
  'start': {'fixed': '2030-01-20T10:00:00-05:00'},
  'updatedAt': '2026-01-01T00:00:00-05:00',
  'kind': 'appointment',
  ...extra,
};

EventForm _form(AppointmentMode mode) =>
    EventForm.newOn(DateTime(2030, 1, 20), DateTime(2026)).copyWith(
      title: 'Visit',
      kind: EventKind.appointment,
      mode: mode,
      locationText: '1 Main St',
      locationDetail: 'Room 312',
      arriveEarlyMinutes: 15,
      meetingLink: 'https://zoom.us/j/1',
      meetingNote: 'ID 1',
      contactName: 'Dr. Li',
      contactPhone: '416-555-0142',
    );

void main() {
  test(
    'an appointment from before this build reads as in person, unchanged',
    () {
      final json = _json({
        'location': {'text': '1 Main St'},
      });
      final e = CalendarEventCodec.decode('a', json);
      expect(e.appointmentMode, AppointmentMode.inPerson);
      final out = CalendarEventCodec.encode(e);
      expect(out.containsKey('appointmentMode'), isFalse);
      expect(out.containsKey('meeting'), isFalse);
      expect(out['location'], {'text': '1 Main St'});
    },
  );

  test('video, meeting and location details round-trip', () {
    final json = _json({
      'appointmentMode': 'video',
      'meeting': {'link': 'https://zoom.us/j/1', 'note': 'ID 1', 'x': 1},
    });
    final e = CalendarEventCodec.decode('a', json);
    expect(e.appointmentMode, AppointmentMode.video);
    expect(e.meeting?.link, 'https://zoom.us/j/1');
    expect(e.meeting?.note, 'ID 1');
    final out = CalendarEventCodec.encode(e);
    expect(out['appointmentMode'], 'video');
    expect(out['meeting'], {
      'x': 1,
      'link': 'https://zoom.us/j/1',
      'note': 'ID 1',
    });

    final inPerson = CalendarEventCodec.decode(
      'b',
      _json({
        'location': {
          'text': '1 Main St',
          'detail': 'Room 312',
          'arriveEarlyMinutes': 15,
        },
      }),
    );
    expect(inPerson.location?.detail, 'Room 312');
    expect(inPerson.location?.arriveEarlyMinutes, 15);
    expect(CalendarEventCodec.encode(inPerson)['location'], {
      'text': '1 Main St',
      'detail': 'Room 312',
      'arriveEarlyMinutes': 15,
    });
  });

  test('an unknown mode is kept', () {
    final e = CalendarEventCodec.decode(
      'a',
      _json({'appointmentMode': 'hologram'}),
    );
    expect(e.appointmentMode, AppointmentMode.inPerson);
    expect(CalendarEventCodec.encode(e)['appointmentMode'], 'hologram');
  });

  test('buildEvent keeps only what fits the type', () {
    final now = DateTime(2026);
    final phone = buildEvent(_form(AppointmentMode.phone), now: now);
    expect(phone.appointmentMode, AppointmentMode.phone);
    expect(phone.location, isNull);
    expect(phone.meeting, isNull);
    expect(phone.contact?.phone, '416-555-0142');

    final video = buildEvent(_form(AppointmentMode.video), now: now);
    expect(video.location, isNull);
    expect(video.meeting?.link, 'https://zoom.us/j/1');

    final inPerson = buildEvent(_form(AppointmentMode.inPerson), now: now);
    expect(inPerson.meeting, isNull);
    expect(inPerson.location?.detail, 'Room 312');
    expect(inPerson.location?.arriveEarlyMinutes, 15);
  });

  test('EventForm.fromEvent reads the new fields back', () {
    final e = buildEvent(_form(AppointmentMode.video), now: DateTime(2026));
    final f = EventForm.fromEvent(e);
    expect(f.mode, AppointmentMode.video);
    expect(f.meetingLink, 'https://zoom.us/j/1');
    expect(f.meetingNote, 'ID 1');
  });

  test('reminder text fits the type, with no new words', () {
    CalendarEvent ev(AppointmentMode m) =>
        buildEvent(_form(m), now: DateTime(2026));
    expect(
      appointmentReminderBody(ev(AppointmentMode.inPerson)),
      '1 Main St · Room 312 · Dr. Li',
    );
    expect(
      appointmentReminderBody(ev(AppointmentMode.phone)),
      'Dr. Li · 416-555-0142',
    );
    expect(
      appointmentReminderBody(ev(AppointmentMode.video)),
      'Dr. Li · https://zoom.us/j/1',
    );
  });
}
