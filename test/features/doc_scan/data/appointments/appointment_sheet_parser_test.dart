import 'package:flutter_test/flutter_test.dart';
import 'package:hmm_console/features/calendar/domain/calendar_event.dart';
import 'package:hmm_console/features/doc_scan/data/appointments/appointment_sheet_parser.dart';

void main() {
  test('a full in-person letter', () {
    final d = parseAppointmentSheet([
      'Toronto General Hospital',
      'November 28, 2026',
      'Dear Patient,',
      'Clinic: Fracture Clinic',
      'Date: Monday, March 14, 2026',
      'Time: 9:30 AM',
      'Dr. Sarah Wong',
      '1 Hospital Rd, Toronto ON M5G 1X5',
      'Building B, 3rd Floor, Room 312',
      'Please arrive 15 minutes early.',
      'Do not eat after midnight.',
      'Questions? Tel: (416) 555-0100',
      'Fax: (416) 555-0199',
    ]);
    expect(d.start, DateTime(2026, 3, 14, 9, 30));
    expect(d.title, 'Fracture Clinic');
    expect(d.doctor, 'Dr. Sarah Wong');
    expect(d.phone, '(416) 555-0100');
    expect(d.address, '1 Hospital Rd, Toronto ON M5G 1X5');
    expect(d.whereInside, 'Building B, 3rd Floor, Room 312');
    expect(d.arriveEarlyMinutes, 15);
    expect(d.instructions, contains('Do not eat after midnight.'));
    expect(d.mode, isNull);
    expect(d.isEmpty, isFalse);
  });

  test('the labelled appointment date wins over the letter date', () {
    final d = parseAppointmentSheet([
      'November 28, 2026',
      'Appointment Date: 2026-12-10 14:00',
    ]);
    expect(d.start, DateTime(2026, 12, 10, 14, 0));
  });

  test('other date and time forms', () {
    expect(
      parseAppointmentSheet(['Date: 14/03/2026', 'Time: 09h30']).start,
      DateTime(2026, 3, 14, 9, 30),
    );
    expect(
      parseAppointmentSheet(['Appointment: Mar 14, 2026 at 14:30']).start,
      DateTime(2026, 3, 14, 14, 30),
    );
    expect(
      parseAppointmentSheet(['Date: 14 March 2026', 'Time: 2 PM']).start,
      DateTime(2026, 3, 14, 14, 0),
    );
  });

  test('arrive by a time gives minutes early', () {
    final d = parseAppointmentSheet([
      'Date: 2026-12-10',
      'Time: 9:30 AM',
      'Please arrive by 9:15 AM to register.',
    ]);
    expect(d.start, DateTime(2026, 12, 10, 9, 30));
    expect(d.arriveEarlyMinutes, 15);
  });

  test('a telephone appointment', () {
    final d = parseAppointmentSheet([
      'This is a telephone appointment. We will call you at your number.',
      'Date: 2026-12-10 10:00',
    ]);
    expect(d.mode, AppointmentMode.phone);
  });

  test('a virtual visit with a link', () {
    final d = parseAppointmentSheet([
      'Virtual visit: https://zoom.us/j/123456?pwd=abc',
      'Date: 2026-12-10 10:00',
    ]);
    expect(d.mode, AppointmentMode.video);
    expect(d.meetingLink, 'https://zoom.us/j/123456?pwd=abc');
  });

  test('unrelated text gives an empty draft', () {
    final d = parseAppointmentSheet([
      'Grocery list',
      'apples, bread',
      'thanks',
    ]);
    expect(d.isEmpty, isTrue);
  });
}
