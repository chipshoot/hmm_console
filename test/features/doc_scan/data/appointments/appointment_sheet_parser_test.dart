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

  group('review fixes', () {
    test('a "Date:" letter header loses to the appointment line', () {
      final d = parseAppointmentSheet([
        'Date: February 20, 2026',
        'Dear Patient,',
        'Your appointment: March 14, 2026 at 9:30 AM',
      ]);
      expect(d.start, DateTime(2026, 3, 14, 9, 30));
    });

    test('a date of birth is never the appointment', () {
      final d = parseAppointmentSheet([
        'Date of Birth: 05/06/1960',
        'Appointment Date: 14/03/2026',
        'Time: 10:15',
      ]);
      expect(d.start, DateTime(2026, 3, 14, 10, 15));
    });

    test('the appointment time beats the arrival time', () {
      final d = parseAppointmentSheet([
        'Date: 2026-12-10',
        'Arrival time: 9:00 AM',
        'Appointment time: 9:30 AM',
      ]);
      expect(d.start, DateTime(2026, 12, 10, 9, 30));
    });

    test('a sentence with "Dr." is not the address', () {
      final d = parseAppointmentSheet([
        'You are booked on March 14, 2026 at 9:30 with Dr. Li',
        '200 Elizabeth St',
        'Toronto ON M5G 2C4',
      ]);
      expect(d.address, '200 Elizabeth St, Toronto ON M5G 2C4');
    });

    test('everyday words do not change the type', () {
      expect(
        parseAppointmentSheet([
          'Date: 2026-12-10 10:00',
          'Our care teams will see you in the clinic.',
          'Please let us know by phone if you need to cancel.',
        ]).mode,
        isNull,
      );
      expect(
        parseAppointmentSheet([
          'Date: 2026-12-10 10:00',
          'Join on Microsoft Teams',
        ]).mode,
        AppointmentMode.video,
      );
    });
  });
  group("the patient's address is never the appointment place", () {
    test('mailing block under the letterhead', () {
      final d = parseAppointmentSheet([
        'Sunnybrook Health Sciences Centre',
        '2075 Bayview Ave, Toronto ON M4N 3M5',
        'November 28, 2026',
        'Mr. John Smith',
        '45 Maple Cres',
        'Markham ON L3R 1A1',
        'Dear Mr. Smith,',
        'Appointment Date: 2026-12-10 14:00',
      ]);
      expect(d.address, '2075 Bayview Ave, Toronto ON M4N 3M5');
    });

    test('a labelled location wins over an earlier patient address', () {
      final d = parseAppointmentSheet([
        'Patient: Jane Doe',
        'Address: 12 Oak St, Toronto ON M4C 1B2',
        'DOB: 1970-05-01',
        'Appointment: 2026-12-10 9:30 AM',
        'Location: Women’s College Hospital',
        '76 Grenville St',
        'Toronto ON M5S 1B2',
      ]);
      expect(d.address, '76 Grenville St, Toronto ON M5S 1B2');
    });

    test('a patient name in the window, then the clinic further down', () {
      final d = parseAppointmentSheet([
        'Re: Jane Doe',
        '12 Oak St',
        'Toronto ON M4C 1B2',
        'Your appointment is on March 14, 2026 at 9:30 AM',
        'Please come to:',
        'Fracture Clinic, 1 Hospital Rd, Toronto ON M5G 1X5',
      ]);
      expect(d.address, 'Fracture Clinic, 1 Hospital Rd, Toronto ON M5G 1X5');
    });

    test("the patient's phone is not the clinic's", () {
      final d = parseAppointmentSheet([
        'Patient: Jane Doe',
        'Phone: 905-555-0111',
        'Appointment: 2026-12-10 9:30 AM',
        'Questions? Call the clinic at 416-555-0100',
      ]);
      expect(d.phone, '416-555-0100');
    });

    test('a patient name with no title, in capitals or not', () {
      for (final name in ['JOHN SMITH', 'John A. Smith']) {
        final d = parseAppointmentSheet([
          'Sunnybrook Health Sciences Centre',
          '2075 Bayview Ave, Toronto ON M4N 3M5',
          name,
          '45 Maple Cres',
          'Markham ON L3R 1A1',
          'Appointment Date: 2026-12-10 14:00',
        ]);
        expect(d.address, '2075 Bayview Ave, Toronto ON M4N 3M5', reason: name);
      }
      // Patient block first, clinic after it with no label.
      final d = parseAppointmentSheet([
        'JANE DOE',
        '12 Oak St',
        'Toronto ON M4C 1B2',
        'Appointment Date: 2026-12-10 14:00',
        'Mount Sinai Hospital',
        '600 University Ave, Toronto ON M5G 1X5',
      ]);
      expect(d.address, '600 University Ave, Toronto ON M5G 1X5');
    });

    test('only a title-less patient address: the place is left empty', () {
      for (final name in ['JOHN SMITH', 'John A. Smith', 'Smith, John']) {
        final d = parseAppointmentSheet([
          'Diagnostic Imaging',
          name,
          '45 Maple Cres',
          'Markham ON L3R 1A1',
          'Appointment Date: 2026-12-10 14:00',
        ]);
        expect(d.address, isNull, reason: name);
      }
    });

    test('only the patient address: the place is left empty', () {
      final d = parseAppointmentSheet([
        'Mrs. Mary Chan',
        '8 Pine Rd',
        'Richmond Hill ON L4C 2B3',
        'Dear Mrs. Chan,',
        'Appointment Date: 2026-12-10 14:00',
      ]);
      expect(d.address, isNull);
      expect(d.start, DateTime(2026, 12, 10, 14));
    });
  });
  // Shaped after the owner's real letter (masked readout, 2026-12-01).
  test('the owner letter layout', () {
    final d = parseAppointmentSheet([
      'NORTH YORK HOSPITAL',
      'Referral',
      "Health Services DIAGNOSTIC IMAGING: MAMMOGRAPHY (WOMEN'S IMAGING AND",
      'BREASTCARE CENTRE)',
      'Breast Services',
      '2075 BAYVIEW AVENUE EAST',
      'TORONTO ON M4N 3M5',
      '416-555-0100',
      'Via email',
      'Jane Doe',
      '123-4567 Maple Street',
      'Markham, ON L3R 1A1',
      'APPOINTMENT LETTER',
      "Sent on 28 November 2026 Diagnostic Imaging: Mammography (Women's and",
      'Breastcare Centre)',
      '2075 Bayview Avenue East Toronto, ON 416-555-0100.',
      'Dear Ms. Doe,',
      'MRN: 1234567890',
      "Dr. Mark Lee, MD has referred you to Diagnostic Imaging: Mammography (Women's",
      'Imaging and Breastcare Centre) for a Screening Mammogram Procedure.',
      'The details of your appointment are as follows:',
      'Procedure: Appointment',
      'START Time:',
      'Wednesday Mammogram 9:30 AM (Arrive by 9:15 AM)',
      'Procedure',
      'Date:',
      '10 December 2026',
      'Directions and Location Information:',
      'The hospital is located at the corner of Bayview Avenue and Lawrence Avenue East.',
      'RE: Doe, Jane -- MR#: 1234567890 Page 1',
      'North York Hospital Scarborough Hospital Etobicoke Hospital',
      '2075 Bayview Avenue East 100 Lawrence Road 200 Finch Drive',
      'Toronto ON M4N 3M5 Toronto ON M1A 1A1 Toronto ON M9A 1A1',
      'T: (416) 555-0100 T: (416) 555-0101 T: (416)-555-0102',
    ]);
    expect(d.start, DateTime(2026, 12, 10, 9, 30));
    expect(d.arriveEarlyMinutes, 15);
    expect(d.address, '2075 BAYVIEW AVENUE EAST, TORONTO ON M4N 3M5');
    expect(d.phone, '416-555-0100');
  });

  test('an address with the city after the direction, phone trimmed', () {
    final d = parseAppointmentSheet([
      'Breastcare Centre',
      '2075 Bayview Avenue East Toronto, ON 416-555-0100.',
    ]);
    expect(d.address, '2075 Bayview Avenue East Toronto, ON');
  });
}
